--- Pixel fonts (generated from the concept-art source by tools/export_assets.py).

local glyphs = require("assets.fonts.glyphs")

local M = {}

function M.load()
  M.text = love.graphics.newImageFont("assets/fonts/font5x7.png", glyphs.font5x7, 1)
  M.text:setLineHeight(10 / 9)       -- 7 px capitals (+2 px of descenders) on a 10 px line
  M.mini = love.graphics.newImageFont("assets/fonts/mini3x5.png", glyphs.mini3x5, 1)
  M.mini:setLineHeight(7 / 5)
  return M
end

return M
