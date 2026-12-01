--- Draws the Blight's side of things: Hearts, creatures, pebbles in flight,
-- health bars, the smog haze, Sprig's laser and arrows to off-screen threats.

local BuildR = require("src.render.buildings")
local Enemies = require("src.sim.enemies")
local Smog = require("src.sim.smog")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

local haze
local function hazeImage()
  if haze then return haze end
  -- one smog cell (4x4 tiles), ordered-dithered so it reads as GBA haze
  local n = Smog.CELL * 16
  local d = love.image.newImageData(n, n)
  local bayer = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
  for y = 0, n - 1 do
    for x = 0, n - 1 do
      if bayer[y % 4 + 1][x % 4 + 1] < 6 then d:setPixel(x, y, 1, 1, 1, 1) end
    end
  end
  haze = love.graphics.newImage(d)
  haze:setFilter("nearest", "nearest")
  return haze
end

--- Smoggy cells get a violet-grey dithered haze (stronger with more smog).
function M.drawSmog(smog, left, top, right, bottom)
  local img = hazeImage()
  local cpx = Smog.CELL * 16
  local col = C("stone", 2)
  local tint = C("blight", 2)
  for cy = math.max(0, math.floor(top / cpx)), math.min(smog.ch - 1, math.floor(bottom / cpx)) do
    for cx = math.max(0, math.floor(left / cpx)), math.min(smog.cw - 1, math.floor(right / cpx)) do
      local v = smog.v[cy * smog.cw + cx + 1]
      if v > 2 then
        local a = math.min(0.4, (v - 2) / 40)
        love.graphics.setColor((col[1] + tint[1]) / 2, (col[2] + tint[2]) / 2, (col[3] + tint[3]) / 2, a)
        love.graphics.draw(img, cx * cpx, cy * cpx)
      end
    end
  end
end

--- Hearts and creatures for the y-sorted prop list.
function M.props(th, t, left, top, right, bottom, out, waveSoon)
  local img = BuildR.quad("heart_0")
  local ink = C("ink", 0)
  -- Hearts pulse; faster when a wave is coming (ART.md)
  local rate = waveSoon and 5 or 1.5
  for _, h in ipairs(th.blight.hearts) do
    local px, py = h.x * 16 + 8, h.y * 16 + 8
    if px + 24 > left and px - 24 < right and py + 24 > top and py - 24 < bottom then
      local _, q = BuildR.quad(("heart_%d"):format(math.floor(t * rate) % 2))
      out[#out + 1] = { y = py + 12, draw = function()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, q, px - 20, py - 20)
      end }
    end
  end
  for _, c in ipairs(th.enemies.list) do
    if c.x > left - 16 and c.x < right + 16 and c.y > top - 16 and c.y < bottom + 16 then
      local frame = math.floor(c.t * (c.biting and 8 or 5)) % 2
      local _, q = BuildR.quad("smogling_" .. frame)
      out[#out + 1] = { y = c.y + 6, draw = function()
        local x, y = math.floor(c.x), math.floor(c.y)
        love.graphics.setColor(ink[1], ink[2], ink[3], 0.3)
        love.graphics.ellipse("fill", x, y + 5, 6, 2)
        if c.flash > 0 then love.graphics.setColor(1, 0.55, 0.55, 1) else love.graphics.setColor(1, 1, 1, 1) end
        local sx = (c.face or 1) < 0 and -1 or 1
        love.graphics.draw(img, q, x, y - 8, 0, sx, 1, 9, 0)
        local max = Enemies.KINDS[c.kind].hp
        if c.hp < max then
          U.rect(x - 5, y - 11, 10, 3, C("ink", 0))
          U.rect(x - 4, y - 10, math.max(1, math.floor(8 * c.hp / max)), 1, C("red", 2))
        end
      end }
    end
  end
end

--- Pebbles in flight.
function M.drawShots(th)
  for _, s in ipairs(th.enemies.shots) do
    local x, y = math.floor(s.x), math.floor(s.y)
    U.rect(x, y + 3, 2, 1, C("ink", 0))
    U.rect(x - 1, y - 1, 3, 3, C("ink", 0))
    U.rect(x, y, 2, 2, C("stone", 3))
  end
end

--- Health bars over damaged buildings.
function M.drawHealth(f, left, top, right, bottom)
  for _, e in pairs(f.entities) do
    if e.hp and e.hp < Enemies.maxHp(e) then
      local px, py, s, sh = e.x * 16, e.y * 16, e.w * 16, e.h * 16
      if px + s > left and px < right and py + sh > top and py < bottom then
        local w = math.min(s - 4, 24)
        local x = px + math.floor((s - w) / 2)
        U.rect(x, py - 5, w, 3, C("ink", 0))
        local k = math.max(0, e.hp / Enemies.maxHp(e))
        U.rect(x + 1, py - 4, math.max(1, math.floor((w - 2) * k)), 1, k > 0.5 and C("leaf", 3) or (k > 0.25 and C("sun", 2) or C("red", 2)))
      end
    end
  end
end

--- Laser: red brackets on the locked creature, the beam when firing.
function M.drawLaser(l, d, t)
  local c = l.target
  if c and not c.dead then
    local x, y = math.floor(c.x) - 8, math.floor(c.y) - 9
    U.brackets(x, y, (math.floor(t * 6) % 2 == 0) and C("red", 2) or C("red", 1), 16)
    -- a small crosshair on the drone
    U.rect(d.x - 1, d.y - 18, 3, 1, C("red", 2)); U.rect(d.x, d.y - 19, 1, 3, C("red", 2))
  end
  if l.beamT > 0 then
    local x0, y0 = d.x, d.y - 6
    love.graphics.setLineWidth(1)
    love.graphics.setColor(C("red", 2))
    love.graphics.line(x0, y0, l.shotX, l.shotY - 2)
    love.graphics.setColor(P.white)
    love.graphics.line(x0, y0 + 0.5, l.shotX, l.shotY - 1.5)
    U.rect(l.shotX - 1, l.shotY - 3, 3, 3, P.white)
  end
end

--- HUD: red arrows at the screen edge toward creatures you can't see.
function M.drawArrows(th, camX, camY, vw, vh, t)
  if math.floor(t * 3) % 3 == 0 then return end           -- gentle blink
  local hw, hh = vw / 2, vh / 2
  local shown = 0
  for _, c in ipairs(th.enemies.list) do
    local dx, dy = c.x - camX, c.y - camY
    if math.abs(dx) > hw or math.abs(dy) > hh then
      local k = math.min((hw - 8) / math.max(1e-6, math.abs(dx)), (hh - 22) / math.max(1e-6, math.abs(dy)))
      local x, y = math.floor(hw + dx * k), math.floor(hh + dy * k + 4)
      local a = math.atan2(dy, dx)
      love.graphics.setColor(C("ink", 0))
      love.graphics.polygon("fill", x + math.cos(a) * 6, y + math.sin(a) * 6,
        x + math.cos(a + 2.4) * 6, y + math.sin(a + 2.4) * 6, x + math.cos(a - 2.4) * 6, y + math.sin(a - 2.4) * 6)
      love.graphics.setColor(C("red", 2))
      love.graphics.polygon("fill", x + math.cos(a) * 4, y + math.sin(a) * 4,
        x + math.cos(a + 2.4) * 4, y + math.sin(a + 2.4) * 4, x + math.cos(a - 2.4) * 4, y + math.sin(a - 2.4) * 4)
      shown = shown + 1
      if shown >= 8 then return end
    end
  end
end

return M
