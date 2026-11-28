--- 8x8 item icons (assets/sprites/items.png) and small number drawing.

local ITEMS = require("data.items")

local M = {}
local image, quads

function M.load()
  if image then return end
  image = love.graphics.newImage("assets/sprites/items.png")
  local offs = require("assets.sprites.items")
  quads = {}
  for id, item in pairs(ITEMS) do
    local x = offs[item.icon]
    if x then quads[id] = love.graphics.newQuad(x, 0, 8, 8, image:getDimensions()) end
  end
end

--- Draw item `id`'s icon at (x, y).
function M.item(id, x, y)
  M.load()
  local q = quads[id]
  if q then
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image, q, x, y)
  end
end

return M
