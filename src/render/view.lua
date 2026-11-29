--- View renderer: pixel-perfect world + smooth sub-pixel scrolling (TECH.md §4).
--
-- Three layers per frame:
--   1. WORLD  drawn into a canvas 2 px larger than the view, at the *integer*
--             camera position. The canvas is then shifted by the fractional
--             remainder at *screen* scale, so the camera moves in 1/scale-pixel
--             steps (1/3 px at 3x) instead of juddering in whole game pixels.
--   2. MOVERS sprites that move smoothly (the drone): drawn straight to the
--             screen at their exact position, rounded to physical pixels.
--   3. HUD    drawn into a view-sized canvas at integer positions.

local Resolution = require("src.platform.resolution")

local View = {}
View.__index = View

function View.new()
  return setmetatable({ movers = {}, usedWorld = false }, View)
end

function View:resize(layout)
  self.layout = layout
  self.world = love.graphics.newCanvas(layout.viewW + 2, layout.viewH + 2)
  self.hud = love.graphics.newCanvas(layout.viewW, layout.viewH)
  self.world:setFilter("nearest", "nearest")
  self.hud:setFilter("nearest", "nearest")
end

--- Set the camera (world point at the centre of the view) for this frame.
function View:setCamera(cx, cy)
  local L = self.layout
  self.left = cx - L.viewW / 2
  self.top = cy - L.viewH / 2
  self.ix, self.iy = math.floor(self.left), math.floor(self.top)
  self.fx, self.fy = self.left - self.ix, self.top - self.iy
end

function View:beginWorld()
  self.usedWorld = true
  love.graphics.setCanvas({ self.world, stencil = true })
  love.graphics.clear(0, 0, 0, 1, true, true)
  love.graphics.push()
  love.graphics.origin()
  love.graphics.translate(-self.ix + 1, -self.iy + 1)
end

function View:endWorld()
  love.graphics.pop()
  love.graphics.setCanvas()
end

--- Queue a smoothly moving sprite at a world position (top-left of the image/quad).
-- Optional `rot` (radians) turns it about its pivot `ox, oy` (sprite pixels).
function View:mover(image, quad, wx, wy, color, rot, ox, oy)
  self.movers[#self.movers + 1] = { image, quad, wx, wy, color, rot, ox, oy }
end

function View:beginHud()
  love.graphics.setCanvas(self.hud)
  love.graphics.clear(0, 0, 0, 0)
end

function View:endHud()
  love.graphics.setCanvas()
end

--- World coordinates -> physical screen pixels (for movers and touch later).
function View:worldToScreen(wx, wy)
  local L = self.layout
  return L.offsetX + (wx - self.left) * L.scale, L.offsetY + (wy - self.top) * L.scale
end

function View:present()
  local L = self.layout
  local s = L.scale
  love.graphics.push()
  if (L.rotation or 0) ~= 0 then
    -- Settings -> Screen rotation: turn the whole picture about the screen centre
    love.graphics.translate(L.realW / 2, L.realH / 2)
    love.graphics.rotate(math.rad(L.rotation))
    love.graphics.translate(-L.screenW / 2, -L.screenH / 2)
  end
  love.graphics.setColor(1, 1, 1, 1)
  -- scissor rectangles ignore transforms, so map the view rect to the real screen
  love.graphics.setScissor(Resolution.rectToReal(L, L.offsetX, L.offsetY, L.viewW * s, L.viewH * s))
  if self.usedWorld then
    local sx = L.offsetX + math.floor((-1 - self.fx) * s + 0.5)
    local sy = L.offsetY + math.floor((-1 - self.fy) * s + 0.5)
    love.graphics.draw(self.world, sx, sy, 0, s, s)
    for i = 1, #self.movers do
      local m = self.movers[i]
      local px, py = self:worldToScreen(m[3], m[4])
      px, py = math.floor(px + 0.5), math.floor(py + 0.5)
      love.graphics.setColor(m[5] or { 1, 1, 1, 1 })
      if m[6] and m[6] ~= 0 then
        local ox, oy = m[7] or 0, m[8] or 0
        if m[2] then
          love.graphics.draw(m[1], m[2], px + ox * s, py + oy * s, m[6], s, s, ox, oy)
        else
          love.graphics.draw(m[1], px + ox * s, py + oy * s, m[6], s, s, ox, oy)
        end
      elseif m[2] then
        love.graphics.draw(m[1], m[2], px, py, 0, s, s)
      else
        love.graphics.draw(m[1], px, py, 0, s, s)
      end
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
  love.graphics.draw(self.hud, L.offsetX, L.offsetY, 0, s, s)
  love.graphics.setScissor()
  love.graphics.pop()
  self.movers = {}
  self.usedWorld = false
end

return View
