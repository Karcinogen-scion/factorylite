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

--- Draw item `id`'s 8x8 icon at (x, y). Kits ("kit:<building>") show a tiny
-- version of the building on a crate. `scale` shrinks it (flying items).
function M.item(id, x, y, scale)
  M.load()
  scale = scale or 1
  local kit = id:match("^kit:(.+)$")
  if kit then
    local BuildR = require("src.render.buildings")
    local img, q = BuildR.quad(BuildR.iconName(kit))
    local _, _, qw = q:getViewport()
    local s = 8 / qw * scale
    love.graphics.setColor(0.6, 0.4, 0.25, 1)
    love.graphics.rectangle("fill", x - 1, y - 1, 10 * scale, 10 * scale)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, q, x, y, 0, s, s)
    return
  end
  local q = quads[id]
  if q then
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image, q, x, y, 0, scale, scale)
  end
end

local toolImg, toolMeta, toolQuads
--- Draw a tool's 12x12 icon (assets/sprites/tools.png) at (x, y).
function M.tool(tool, x, y, alpha)
  if not toolImg then
    toolImg = love.graphics.newImage("assets/sprites/tools.png")
    toolMeta = require("assets.sprites.tools")
    toolQuads = {}
  end
  if tool == "plant" then tool = "plant_pip" elseif tool == "paint" then tool = "paint_red" end   -- (D91 defaults)
  local i = toolMeta[tool]
  if not i then return end
  toolQuads[tool] = toolQuads[tool] or love.graphics.newQuad(i * 12, 0, 12, 12, toolImg:getDimensions())
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(toolImg, toolQuads[tool], x, y)
end

--- Draw a building's sprite fitted into a 16x16 box at (x, y) (2x2s at half size).
function M.building(id, x, y, alpha)
  local BuildR = require("src.render.buildings")
  local img, q = BuildR.quad(BuildR.iconName(id))
  if not q then return end
  local _, _, qw = q:getViewport()
  local sc = qw > 16 and 0.5 or 1
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(img, q, x, y, 0, sc, sc)
end

return M
