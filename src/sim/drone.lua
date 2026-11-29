--- Sprig the drone: flight model, soft snap and precision cursor (D7, D8, D29).
-- Pure Lua (no love.*), positions in world pixels, 16 px tiles.
-- See docs/CONTROLS_UX.md §3 for the numbers and why.

local T = 16

local M = {}

-- Tunables (exposed in the in-game tuning menu so we can dial them in on device).
M.DEFAULTS = {
  maxSpeed    = 112,   -- px/s (7 tiles/s)
  boostMul    = 1.7,   -- hold B
  accelTime   = 0.12,  -- s from 0 to max speed
  decelTime   = 0.18,  -- s from max speed to 0 (the glide)
  snapDelay   = 0.08,  -- s of no input before the soft snap starts
  snapSpeed   = 16,    -- px/s: only snap once slower than this (1 tile/s)
  snapTime    = 0.12,  -- s for the spring to settle on the tile centre
  repeatDelay = 0.18,  -- precision cursor: first repeat after holding
  repeatRate  = 0.06,  -- precision cursor: then every this many seconds
  buildRange  = 6,     -- tiles (circle around the drone, D29)
  stopTime    = 0.08,  -- s to brake to a stop when entering precision mode
}

local function len(x, y) return math.sqrt(x * x + y * y) end

function M.tileOf(px) return math.floor(px / T) end
function M.tileCenter(t) return t * T + T / 2 end

function M.new(x, y, params)
  local p = {}
  for k, v in pairs(M.DEFAULTS) do p[k] = v end
  for k, v in pairs(params or {}) do p[k] = v end
  return {
    x = x, y = y, vx = 0, vy = 0,
    params = p,
    idle = 0,                 -- seconds without directional input
    snapping = false,
    precision = false,
    cursorTx = nil, cursorTy = nil,
    rep = { dx = 0, dy = 0, timer = 0 },
    boosting = false,
    bounds = nil,             -- optional {x0, y0, x1, y1}
  }
end

--- Is tile (tx, ty) within build range of the drone's tile?
-- Default is a circle of `buildRange` tiles (D29). If `rangeRect` = {hw, hh} is
-- set (Settings -> Build range -> Screen), the range is that rectangle instead.
function M.inRange(d, tx, ty)
  local dtx, dty = M.tileOf(d.x), M.tileOf(d.y)
  local ddx, ddy = tx - dtx, ty - dty
  local rect = d.rangeRect
  if rect then return math.abs(ddx) <= rect[1] and math.abs(ddy) <= rect[2] end
  local r = d.params.buildRange
  return ddx * ddx + ddy * ddy <= r * r
end

--- The tile the player is targeting (under the drone, or the precision cursor).
-- The build cursor sits one tile down-right of Sprig (playtest #1, D61), so you
-- can see the building you're placing, and which way it faces, past the drone.
M.TARGET_OFFSET = { 1, 1 }

function M.targetTile(d)
  if d.precision and d.cursorTx then return d.cursorTx, d.cursorTy end
  return M.tileOf(d.x) + M.TARGET_OFFSET[1], M.tileOf(d.y) + M.TARGET_OFFSET[2]
end

local function approach(d, tvx, tvy, rate, dt)
  local dvx, dvy = tvx - d.vx, tvy - d.vy
  local dist = len(dvx, dvy)
  local step = rate * dt
  if dist <= step or dist == 0 then
    d.vx, d.vy = tvx, tvy
  else
    d.vx = d.vx + dvx / dist * step
    d.vy = d.vy + dvy / dist * step
  end
end

local function moveCursor(d, ix, iy)
  local nx, ny = d.cursorTx + ix, d.cursorTy + iy
  if M.inRange(d, nx, ny) then
    d.cursorTx, d.cursorTy = nx, ny
  elseif ix ~= 0 and iy ~= 0 then
    -- diagonal blocked by the range edge: slide along whichever axis still fits
    if M.inRange(d, d.cursorTx + ix, d.cursorTy) then d.cursorTx = d.cursorTx + ix
    elseif M.inRange(d, d.cursorTx, d.cursorTy + iy) then d.cursorTy = d.cursorTy + iy end
  end
end

local function updateCursor(d, ix, iy, dt)
  local r = d.rep
  if ix == 0 and iy == 0 then
    r.dx, r.dy, r.timer = 0, 0, 0
    return
  end
  if ix ~= r.dx or iy ~= r.dy then
    r.dx, r.dy = ix, iy
    r.timer = d.params.repeatDelay
    moveCursor(d, ix, iy)
    return
  end
  r.timer = r.timer - dt
  while r.timer <= 0 do
    moveCursor(d, ix, iy)
    r.timer = r.timer + d.params.repeatRate
  end
end

--- Advance the drone.
-- @param ix, iy  D-pad direction (-1, 0 or 1 each)
-- @param boost   B held
-- @param precision  precision mode on (L2 toggles it)
function M.update(d, dt, ix, iy, boost, precision)
  local p = d.params

  -- entering / leaving precision mode
  if precision and not d.precision then
    d.precision = true
    d.cursorTx, d.cursorTy = M.tileOf(d.x) + M.TARGET_OFFSET[1], M.tileOf(d.y) + M.TARGET_OFFSET[2]
    d.rep.dx, d.rep.dy, d.rep.timer = ix, iy, p.repeatDelay  -- don't jump on the press itself
  elseif not precision and d.precision then
    d.precision = false
    d.cursorTx, d.cursorTy = nil, nil
  end

  local flyX, flyY = ix, iy
  if d.precision then
    updateCursor(d, ix, iy, dt)
    flyX, flyY = 0, 0              -- the D-pad drives the cursor, not the drone
  end

  local hasInput = flyX ~= 0 or flyY ~= 0
  d.boosting = hasInput and boost
  if hasInput then
    d.idle = 0
    d.snapping = false
    local n = len(flyX, flyY)
    local speed = p.maxSpeed * (d.speedMul or 1) * (boost and p.boostMul or 1)   -- speedMul: Drone Tune-up
    approach(d, flyX / n * speed, flyY / n * speed, speed / p.accelTime, dt)
  else
    d.idle = d.idle + dt
    local brake = d.precision and (p.maxSpeed / p.stopTime) or (p.maxSpeed / p.decelTime)
    approach(d, 0, 0, brake, dt)
    if not d.snapping and d.idle >= p.snapDelay and len(d.vx, d.vy) <= p.snapSpeed then
      d.snapping = true
    end
  end

  d.x = d.x + d.vx * dt
  d.y = d.y + d.vy * dt

  if d.snapping then
    -- critically damped ease onto the centre of the tile under the drone
    d.vx, d.vy = 0, 0
    local cx, cy = M.tileCenter(M.tileOf(d.x)), M.tileCenter(M.tileOf(d.y))
    local k = 1 - math.exp(-dt * 4 / p.snapTime)   -- ~98% settled after snapTime
    d.x = d.x + (cx - d.x) * k
    d.y = d.y + (cy - d.y) * k
    if math.abs(cx - d.x) < 0.01 and math.abs(cy - d.y) < 0.01 then d.x, d.y = cx, cy end
  end

  local b = d.bounds
  if b then
    if d.x < b[1] then d.x, d.vx = b[1], 0 elseif d.x > b[3] then d.x, d.vx = b[3], 0 end
    if d.y < b[2] then d.y, d.vy = b[2], 0 elseif d.y > b[4] then d.y, d.vy = b[4], 0 end
  end
end

function M.speed(d) return len(d.vx, d.vy) end

return M
