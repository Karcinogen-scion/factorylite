--- Camera: critically damped follow with look-ahead in the flight direction.
-- Pure Lua. (camera.x, camera.y) is the world point at the centre of the view.

local M = {}

M.DEFAULTS = {
  smoothTime = 0.12,   -- s: how tightly the camera follows
  lookAhead  = 2,      -- tiles of look-ahead at full speed
  lookTime   = 0.35,   -- s: how quickly the look-ahead grows/shrinks
}

function M.new(x, y, params)
  local p = {}
  for k, v in pairs(M.DEFAULTS) do p[k] = v end
  for k, v in pairs(params or {}) do p[k] = v end
  return { x = x, y = y, vx = 0, vy = 0, lookX = 0, lookY = 0, params = p, bounds = nil }
end

--- "SmoothDamp" (Game Programming Gems 4): critically damped spring, no overshoot.
function M.smoothDamp(current, target, vel, smoothTime, dt)
  smoothTime = math.max(0.0001, smoothTime)
  local omega = 2 / smoothTime
  local x = omega * dt
  local e = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
  local change = current - target
  local temp = (vel + omega * change) * dt
  vel = (vel - omega * temp) * e
  local out = target + (change + temp) * e
  -- never overshoot the target
  if (target - current > 0) == (out > target) then
    out, vel = target, 0
  end
  return out, vel
end

--- Follow a point moving with velocity (fvx, fvy); maxSpeed scales the look-ahead.
function M.update(c, dt, fx, fy, fvx, fvy, maxSpeed, viewW, viewH)
  local p = c.params
  local la = p.lookAhead * 16
  local wantX, wantY = 0, 0
  if maxSpeed > 0 then
    wantX = math.max(-la, math.min(la, fvx / maxSpeed * la))
    wantY = math.max(-la, math.min(la, fvy / maxSpeed * la))
  end
  local k = 1 - math.exp(-dt / math.max(0.0001, p.lookTime))
  c.lookX = c.lookX + (wantX - c.lookX) * k
  c.lookY = c.lookY + (wantY - c.lookY) * k

  local tx, ty = fx + c.lookX, fy + c.lookY
  c.x, c.vx = M.smoothDamp(c.x, tx, c.vx, p.smoothTime, dt)
  c.y, c.vy = M.smoothDamp(c.y, ty, c.vy, p.smoothTime, dt)

  -- keep the view inside the world (if the world is bigger than the view)
  local b = c.bounds
  if b and viewW then
    local hw, hh = viewW / 2, viewH / 2
    if b[3] - b[1] > viewW then c.x = math.max(b[1] + hw, math.min(b[3] - hw, c.x)) else c.x = (b[1] + b[3]) / 2 end
    if b[4] - b[2] > viewH then c.y = math.max(b[2] + hh, math.min(b[4] - hh, c.y)) else c.y = (b[2] + b[4]) / 2 end
  end
end

return M
