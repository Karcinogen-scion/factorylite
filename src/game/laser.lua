--- Sprig's laser (D30, CONTROLS_UX §5). Pure Lua.
-- When a creature is within RANGE of the drone it auto-locks the nearest one
-- (keeping its lock while the target stays in range); R2 then fires instead of
-- deconstructing: tap = one shot, hold = keep firing. Weak but unlimited.
-- Holding L2 (precision) breaks the lock: R2 shoots a creature under the
-- cursor, otherwise it removes the building there as usual.

local Enemies = require("src.sim.enemies")

local M = {}

M.RANGE = 3 * 16 + 8   -- 3 tiles (from the drone's tile centre to the creature)
M.EVERY = 0.3          -- s between shots while held
M.DAMAGE = 1

function M.new() return { target = nil, cool = 0, beamT = 0, shotX = 0, shotY = 0 } end

local function alive(en, c)
  if not c or c.dead then return false end
  for _, e in ipairs(en.list) do if e == c then return true end end
  return false
end

--- Update the lock. Returns true when R2 belongs to the laser this frame
-- (so the builder shouldn't deconstruct).
-- input: down/pressed; dx, dy: drone position; precision: L2 held; ctx, cty: cursor tile.
function M.update(l, en, input, dt, dx, dy, precision, ctx, cty, events)
  l.cool = math.max(0, l.cool - dt)
  l.beamT = math.max(0, l.beamT - dt)
  local target
  if precision then
    l.target = nil
    for _, c in ipairs(en.list) do                -- a creature on the cursor tile
      if not c.dead and math.floor(c.x / 16) == ctx and math.floor(c.y / 16) == cty then target = c; break end
    end
  else
    if not (alive(en, l.target) and (l.target.x - dx) ^ 2 + (l.target.y - dy) ^ 2 <= M.RANGE ^ 2) then
      l.target = Enemies.nearest(en, dx, dy, M.RANGE)
    end
    target = l.target
  end
  if not target then return false end
  local fire = input:pressed("deconstruct") or (input:down("deconstruct") and l.cool <= 0)
  if fire and l.cool <= 0 then
    l.cool = M.EVERY
    l.beamT = 0.08
    l.shotX, l.shotY = target.x, target.y
    Enemies.damage(en, target, M.DAMAGE, events)
    events[#events + 1] = { kind = "laser", x = target.x, y = target.y }
  end
  return true
end

return M
