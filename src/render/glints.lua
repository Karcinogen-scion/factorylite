--- Ore glints (D69, D112): richer ore sparkles. Drawn every frame (not baked into
-- the terrain) so they can twinkle, and so they fade as a tile is mined down:
-- 3 glints on far, fresh ore; 2 on fresh ore; 1 on half-worn; none once worn out.
-- Each glint has its own slow pulse, so a patch shimmers rather than sitting there
-- like a different ore.

local World = require("src.sim.world")

local M = {}

local function hash(x, y, k)
  local h = math.sin(x * 12.9898 + y * 78.233 + k * 37.719) * 43758.5453
  return h - math.floor(h)
end

--- How many glints a tile of richness `r` shows.
function M.count(r)
  if r >= 1.45 then return 3 elseif r >= 1.15 then return 2 elseif r >= 0.95 then return 1 end
  return 0
end

function M.draw(w, left, top, right, bottom, t)
  local x0, y0 = math.max(0, math.floor(left / 16)), math.max(0, math.floor(top / 16))
  local x1, y1 = math.min(w.w - 1, math.floor(right / 16)), math.min(w.h - 1, math.floor(bottom / 16))
  for ty = y0, y1 do
    for tx = x0, x1 do
      if World.ore(w, tx, ty) > 0 then
        local n = M.count(World.richness(w, tx, ty))
        for k = 1, n do
          local gx, gy = 2 + math.floor(hash(tx, ty, k) * 12), 2 + math.floor(hash(tx, ty, k + 10) * 12)
          local speed, phase = 1.2 + hash(tx, ty, k + 20) * 1.3, hash(tx, ty, k + 30) * 6.283
          local s = 0.5 + 0.5 * math.sin(t * speed + phase)            -- 0..1, slow
          local px, py = tx * 16 + gx, ty * 16 + gy
          love.graphics.setColor(1, 1, 0.85, 0.35 + 0.65 * s)
          love.graphics.rectangle("fill", px, py, 1, 1)
          if s > 0.55 then                                              -- the arms show near the peak
            love.graphics.setColor(1, 0.85, 0.35, (s - 0.55) / 0.45 * 0.85)
            love.graphics.rectangle("fill", px - 1, py, 1, 1); love.graphics.rectangle("fill", px + 1, py, 1, 1)
            love.graphics.rectangle("fill", px, py - 1, 1, 1); love.graphics.rectangle("fill", px, py + 1, 1, 1)
          end
          if s > 0.92 then                                              -- and a longer flash at the very top
            love.graphics.setColor(1, 1, 0.9, (s - 0.92) / 0.08 * 0.6)
            love.graphics.rectangle("fill", px - 2, py, 1, 1); love.graphics.rectangle("fill", px + 2, py, 1, 1)
            love.graphics.rectangle("fill", px, py - 2, 1, 1); love.graphics.rectangle("fill", px, py + 2, 1, 1)
          end
        end
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
