--- Small immediate-mode drawing helpers in the game's UI style (docs/ART.md §4).

local P = require("src.gfx.palette")
local C = P.C

local U = {}

function U.rect(x, y, w, h, col, mode)
  love.graphics.setColor(col)
  love.graphics.rectangle(mode or "fill", x, y, w, h)
end

--- Solarpunk window: green frame, ink line, cream paper, gold corner studs.
function U.window(x, y, w, h)
  U.rect(x - 2, y - 2, w + 4, h + 4, C("leaf", 1))
  U.rect(x - 1, y - 1, w + 2, h + 2, C("ink", 0))
  U.rect(x, y, w, h, C("cream", 3))
  U.rect(x + 1, y, w - 2, 1, P.white)
  for _, c in ipairs({ { x - 2, y - 2 }, { x + w - 2, y - 2 }, { x - 2, y + h - 2 }, { x + w - 2, y + h - 2 } }) do
    U.rect(c[1], c[2], 4, 4, C("sun", 2))
  end
end

function U.text(font, str, x, y, col, shadow)
  love.graphics.setFont(font)
  if shadow then
    love.graphics.setColor(shadow)
    love.graphics.print(str, x + 1, y + 1)
  end
  love.graphics.setColor(col)
  love.graphics.print(str, x, y)
end

--- Dark translucent strip, like the GBA blend unit (used for HUD bars).
function U.strip(x, y, w, h, alpha)
  local c = C("ink", 0)
  love.graphics.setColor(c[1], c[2], c[3], alpha or 0.72)
  love.graphics.rectangle("fill", x, y, w, h)
end

--- Corner brackets around a 16x16 tile at (x, y).
function U.brackets(x, y, col, size)
  size = size or 16
  local L = 4
  local ink = C("ink", 0)
  for pass = 1, 2 do
    local o = pass == 1 and 1 or 0
    love.graphics.setColor(pass == 1 and ink or col)
    for _, c in ipairs({ { x - 1, y - 1, 1, 1 }, { x + size, y - 1, -1, 1 },
                         { x - 1, y + size, 1, -1 }, { x + size, y + size, -1, -1 } }) do
      local cx, cy, sx, sy = c[1] + o, c[2] + o, c[3], c[4]
      love.graphics.rectangle("fill", sx > 0 and cx or cx - L + 1, cy, L, 1)
      love.graphics.rectangle("fill", cx, sy > 0 and cy or cy - L + 1, 1, L)
    end
  end
end

--- Smooth scrolling (playtest #7): ease `cur` toward `target` (rows or pixels).
function U.ease(cur, target, dt)
  local d = target - (cur or target)
  if math.abs(d) < 0.01 then return target end
  return (cur or target) + d * math.min(1, (dt or 0) * 14)
end

return U
