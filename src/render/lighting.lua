--- Night lighting (ART.md §6): the world is multiplied by an ambient colour,
-- and light sources add back warm pools with a *dithered* (Bayer) falloff
-- instead of smooth gradients, so it stays pixel-art.

local Lighting = {}
Lighting.__index = Lighting

local BAYER = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }

local function makeLightImage(r)
  local size = r * 2
  local data = love.image.newImageData(size, size)
  for y = 0, size - 1 do
    for x = 0, size - 1 do
      local d = math.sqrt((x + 0.5 - r) ^ 2 + (y + 0.5 - r) ^ 2) / r
      local v = 0
      if d < 1 then
        local b = BAYER[y % 4 + 1][x % 4 + 1] / 16
        -- three stepped, dithered rings
        local raw = (1 - d) * 3
        v = math.floor(raw + b) / 3
        v = math.min(1, v)
      end
      data:setPixel(x, y, v, v, v, 1)
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  return img
end

function Lighting.new()
  return setmetatable({ cache = {} }, Lighting)
end

--- One pre-dithered light image per radius, drawn unscaled so the pattern stays crisp.
function Lighting:image(r)
  r = math.floor(r)
  local img = self.cache[r]
  if not img then img = makeLightImage(r); self.cache[r] = img end
  return img
end

function Lighting:resize(w, h)
  self.canvas = love.graphics.newCanvas(w, h)
  self.canvas:setFilter("nearest", "nearest")
end

--- Apply lighting to the view's world canvas.
-- @param ambient  {r,g,b} multiplier for unlit areas
-- @param strength 0..1 how visible lights are (darkness)
-- @param lights   list of {x, y, radius, r, g, b} in world pixels
function Lighting:apply(view, ambient, strength, lights)
  if ambient[1] > 0.995 and ambient[2] > 0.995 and ambient[3] > 0.995 then return end
  local cw, ch = view.world:getDimensions()
  if not self.canvas or self.canvas:getWidth() ~= cw or self.canvas:getHeight() ~= ch then
    self:resize(cw, ch)
  end
  love.graphics.push("all")
  love.graphics.setCanvas(self.canvas)
  love.graphics.origin()
  love.graphics.clear(ambient[1], ambient[2], ambient[3], 1)
  love.graphics.translate(-view.ix + 1, -view.iy + 1)
  love.graphics.setBlendMode("add")
  for _, l in ipairs(lights) do
    local r = math.floor(l[3])
    love.graphics.setColor(l[4] * strength, l[5] * strength, l[6] * strength, 1)
    love.graphics.draw(self:image(r), math.floor(l[1]) - r, math.floor(l[2]) - r)
  end
  love.graphics.setCanvas(view.world)
  love.graphics.origin()
  love.graphics.setBlendMode("multiply", "premultiplied")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.canvas, 0, 0)
  love.graphics.pop()
end

return Lighting
