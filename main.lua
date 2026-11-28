--- FactoryLite entry point.
-- Renders everything into a small "view" canvas (game pixels), then scales it
-- up by a whole number to the screen (src/platform/resolution.lua).

local Resolution = require("src.platform.resolution")
local Input = require("src.platform.input")
local Fonts = require("src.gfx.fonts")
local App = require("src.app.app")
local P = require("src.gfx.palette")

local ctx = {
  settings = { swap_face = false, scale = nil },   -- persisted in Stage 4 (Shell)
}
local app
local canvas

local function rebuildLayout()
  local w, h = love.graphics.getDimensions()
  ctx.layout = Resolution.compute(w, h, ctx.settings.scale)
  canvas = love.graphics.newCanvas(ctx.layout.viewW, ctx.layout.viewH)
  canvas:setFilter("nearest", "nearest")
end

--- Step the user scale through the scales this screen supports.
function ctx.changeScale(delta)
  local w, h = love.graphics.getDimensions()
  local scales = Resolution.availableScales(w, h)
  local cur = ctx.layout.scale
  local idx = 1
  for i, s in ipairs(scales) do if s == cur then idx = i end end
  idx = math.max(1, math.min(#scales, idx + delta))
  ctx.settings.scale = scales[idx]
  rebuildLayout()
  app:resize()
end

-- Headless helpers used by the developer tools (screenshots for progress updates):
--   FL_SCREENSHOT=path  capture the screen after FL_FRAMES frames (default 30), then quit
--   FL_HOLD=a,b         actions to hold from the start (e.g. "confirm,prev")
--   FL_WINDOW=WxH       open the desktop window at this size (e.g. 640x480)
local screenshotPath = os.getenv("FL_SCREENSHOT")
local screenshotFrames = tonumber(os.getenv("FL_FRAMES") or "30")
local frameCount = 0

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")
  love.graphics.setLineStyle("rough")
  if love.system.getOS() == "Android" then
    love.window.setFullscreen(true)
  elseif os.getenv("FL_WINDOW") then
    local w, h = os.getenv("FL_WINDOW"):match("(%d+)x(%d+)")
    love.window.setMode(tonumber(w), tonumber(h), { resizable = true, vsync = 1 })
  end
  ctx.fonts = Fonts.load()
  ctx.input = Input.new(ctx.settings)
  local hold = os.getenv("FL_HOLD")
  if hold then
    for action in hold:gmatch("[^,]+") do ctx.input:_press("debug:" .. action, action) end
  end
  rebuildLayout()
  app = App.new(ctx)
  app:switch(require("src.app.states.devtest"))
end

function love.update(dt)
  dt = math.min(dt, 1 / 20)   -- avoid huge steps after a stall or suspend
  app:update(dt)
  ctx.input:endFrame()
end

function love.draw()
  local L = ctx.layout
  love.graphics.setCanvas(canvas)
  love.graphics.clear(P.C("ink", 1))
  app:draw()
  love.graphics.setCanvas()

  love.graphics.clear(P.C("ink", 0))   -- border colour for leftover pixels
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(canvas, L.offsetX, L.offsetY, 0, L.scale, L.scale)

  frameCount = frameCount + 1
  if screenshotPath and frameCount == screenshotFrames then
    love.graphics.captureScreenshot(function(img)
      local f = assert(io.open(screenshotPath, "wb"))
      f:write(img:encode("png"):getString())
      f:close()
      love.event.quit()
    end)
  end
end

function love.resize()
  rebuildLayout()
  app:resize()
end

function love.focus(focused)
  if not focused then ctx.input:releaseAll() end
end

function love.keypressed(key) ctx.input:keyPressed(key) end
function love.keyreleased(key) ctx.input:keyReleased(key) end
function love.gamepadpressed(_, button) ctx.input:gamepadPressed(button) end
function love.gamepadreleased(_, button) ctx.input:gamepadReleased(button) end
function love.gamepadaxis(_, axis, value) ctx.input:gamepadAxis(axis, value) end
