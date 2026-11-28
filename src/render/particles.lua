--- Pooled pixel particles: strong suction streams, flying items, spit puffs,
-- smog (D35, concept/vacuum_particles.gif). All in world pixels.

local P = require("src.gfx.palette")
local C = P.C

local M = {}

M.MAX = 600

function M.new()
  return { list = {}, flying = {} }
end

local function add(ps, p)
  if #ps.list < M.MAX then ps.list[#ps.list + 1] = p end
end

--- A streak of white/teal pixels drawn from (x0, y0) toward (x1, y1).
function M.stream(ps, x0, y0, x1, y1)
  add(ps, { kind = "dot", x = x0, y = y0, tx = x1, ty = y1, t = 0, life = 0.28 + math.random() * 0.1,
            col = (math.random() < 0.6) and P.white or C("teal", 3) })
end

--- An item flying from a belt into a machine's intake (shrinks as it goes).
function M.fly(ps, item, x0, y0, x1, y1, life, arc)
  ps.flying[#ps.flying + 1] = { item = item, x0 = x0, y0 = y0, x1 = x1, y1 = y1, t = 0, life = life or 0.25, arc = arc or 0 }
end

--- A puff of white pixels (spit) or grey-violet smog.
function M.puff(ps, x, y, n, kind)
  for _ = 1, n do
    local a = math.random() * math.pi * 2
    local sp = (kind == "smog") and (4 + math.random() * 4) or (16 + math.random() * 20)
    add(ps, { kind = kind or "puff", x = x, y = y, vx = math.cos(a) * sp, vy = math.sin(a) * sp - (kind == "smog" and 10 or 0),
              t = 0, life = (kind == "smog") and (1.2 + math.random()) or (0.22 + math.random() * 0.12) })
  end
end

--- A teal glow arc over an intake (drawn for a moment after each pull).
function M.glow(ps, x, y, dirX, dirY)
  add(ps, { kind = "glow", x = x, y = y, dx = dirX, dy = dirY, t = 0, life = 0.22 })
end

function M.update(ps, dt)
  local keep = {}
  for _, p in ipairs(ps.list) do
    p.t = p.t + dt
    if p.t < p.life then
      if p.vx then
        p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        p.vx, p.vy = p.vx * (1 - 4 * dt), p.vy * (1 - 4 * dt)
      end
      keep[#keep + 1] = p
    end
  end
  ps.list = keep
  local fk = {}
  for _, f in ipairs(ps.flying) do
    f.t = f.t + dt
    if f.t < f.life then fk[#fk + 1] = f end
  end
  ps.flying = fk
end

local function px(x, y, col, a)
  love.graphics.setColor(col[1], col[2], col[3], a or 1)
  love.graphics.rectangle("fill", math.floor(x), math.floor(y), 1, 1)
end

--- Draw particles; `drawItem(id, x, y, scale)` draws an item icon.
function M.draw(ps, drawItem)
  local smog = { 0.55, 0.5, 0.62 }
  for _, p in ipairs(ps.list) do
    local k = p.t / p.life
    if p.kind == "dot" then
      -- converge toward the target, leaving a 2-pixel tail
      local e = k * k
      local x, y = p.x + (p.tx - p.x) * e, p.y + (p.ty - p.y) * e
      local e2 = math.max(0, k - 0.12) ^ 2
      px(x, y, p.col)
      px(p.x + (p.tx - p.x) * e2, p.y + (p.ty - p.y) * e2, C("teal", 3), 0.7)
    elseif p.kind == "puff" then
      px(p.x, p.y, P.white, 1 - k)
    elseif p.kind == "smog" then
      local r = 1 + k * 2
      love.graphics.setColor(smog[1], smog[2], smog[3], 0.55 * (1 - k))
      love.graphics.rectangle("fill", math.floor(p.x - r / 2), math.floor(p.y - r / 2), math.ceil(r), math.ceil(r))
    elseif p.kind == "glow" then
      local col = C("teal", 3)
      for a = 0, 180, 30 do
        local ang = math.rad(a)
        -- arc bulging away from the intake edge
        local ox, oy = math.cos(ang) * 6, -math.sin(ang) * 3
        if p.dx ~= 0 then ox, oy = -math.sin(ang) * 3 * p.dx, math.cos(ang) * 6 end
        if p.dy > 0 then oy = -oy end
        px(p.x + ox, p.y + oy, col, 1 - k)
      end
    end
  end
  for _, f in ipairs(ps.flying) do
    local k = f.t / f.life
    local x = f.x0 + (f.x1 - f.x0) * k
    local y = f.y0 + (f.y1 - f.y0) * k - math.sin(k * math.pi) * f.arc
    drawItem(f.item, x, y, k > 0.55 and 0.5 or 1)
  end
end

return M
