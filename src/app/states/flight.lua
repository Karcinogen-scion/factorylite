--- Stage 2: flight test. Fly Sprig over a temporary test map.
--   D-pad: fly   B (hold): boost   L2 (hold): precision cursor
--   SELECT+START: tuning menu   SELECT+X: input tester

local Drone = require("src.sim.drone")
local Camera = require("src.game.camera")
local Tuning = require("src.ui.tuning")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local T = 16
local S = {}

local function makeShadow()
  local w, h = 11, 4
  local data = love.image.newImageData(w, h)
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local dx, dy = (x + 0.5 - w / 2) / (w / 2), (y + 0.5 - h / 2) / (h / 2)
      if dx * dx + dy * dy <= 1 then data:setPixel(x, y, 0.06, 0.09, 0.19, 0.38) end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  return img
end

function S.enter(app)
  if S.drone then return end   -- keep state when returning from the input tester
  S.map = love.graphics.newImage("assets/dev/testmap.png")
  S.droneImg = love.graphics.newImage("assets/sprites/drone.png")
  local fw = S.droneImg:getWidth() / 2
  S.frames = {
    love.graphics.newQuad(0, 0, fw, S.droneImg:getHeight(), S.droneImg:getDimensions()),
    love.graphics.newQuad(fw, 0, fw, S.droneImg:getHeight(), S.droneImg:getDimensions()),
  }
  S.shadow = makeShadow()
  local mw, mh = S.map:getDimensions()
  S.drone = Drone.new(Drone.tileCenter(20), Drone.tileCenter(17))
  S.drone.bounds = { 8, 8, mw - 8, mh - 8 }
  S.camera = Camera.new(S.drone.x, S.drone.y)
  S.camera.bounds = { 0, 0, mw, mh }
  S.tuning = Tuning.new({ drone = S.drone.params, camera = S.camera.params },
                        { drone = Drone.DEFAULTS, camera = Camera.DEFAULTS })
  S.t, S.prop = 0, 0
end

function S.update(app, dt)
  local input = app.ctx.input
  if input:down("map") and input:pressed("pause") then
    S.tuning.open = not S.tuning.open
    return
  end
  if input:down("map") and input:pressed("menu") then
    app:switch(require("src.app.states.devtest"), S)
    return
  end
  if S.tuning.open then           -- menus pause the game (D33)
    Tuning.update(S.tuning, input, dt)
    return
  end
  if input:down("map") then return end   -- SELECT is a modifier here

  S.t = S.t + dt
  local ix, iy = input:dpad()
  local d = S.drone
  Drone.update(d, dt, ix, iy, input:down("cancel"), input:down("precision"))
  local L = app.ctx.layout
  Camera.update(S.camera, dt, d.x, d.y, d.vx, d.vy, d.params.maxSpeed, L.viewW, L.viewH)
  -- propeller: faster when moving, faster still when boosting
  local rate = 8 + Drone.speed(d) / d.params.maxSpeed * 8 + (d.boosting and 8 or 0)
  S.prop = S.prop + dt * rate
end

local function drawRange(d)
  local cx, cy = Drone.tileCenter(Drone.tileOf(d.x)), Drone.tileCenter(Drone.tileOf(d.y))
  local r = d.params.buildRange * T + T / 2
  -- dim everything outside the build range
  love.graphics.stencil(function() love.graphics.circle("fill", cx, cy, r, 64) end, "replace", 1)
  love.graphics.setStencilTest("equal", 0)
  local n = C("night", 1)
  love.graphics.setColor(n[1], n[2], n[3], 0.45)
  love.graphics.rectangle("fill", cx - 1000, cy - 1000, 2000, 2000)
  love.graphics.setStencilTest()
  -- dashed teal ring
  local col = C("teal", 3)
  for a = 0, 359, 3 do
    if math.floor(a / 9) % 2 == 0 then
      local x = math.floor(cx + math.cos(math.rad(a)) * r)
      local y = math.floor(cy + math.sin(math.rad(a)) * r)
      U.rect(x + 1, y + 1, 1, 1, C("ink", 0))
      U.rect(x, y, 1, 1, col)
    end
  end
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  local d = S.drone
  view:setCamera(S.camera.x, S.camera.y)

  view:beginWorld(true)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(S.map, 0, 0)
  if d.precision then drawRange(d) end
  local tx, ty = Drone.targetTile(d)
  local pulse = (math.floor(S.t * 4) % 2 == 0) and P.white or C("cream", 2)
  U.brackets(tx * T, ty * T, d.precision and C("sun", 3) or pulse)
  view:endWorld()

  -- the drone and its shadow move smoothly (screen-space movers)
  view:mover(S.shadow, nil, d.x - 5.5, d.y + 5, { 1, 1, 1, 1 })
  local bob = math.sin(S.t * 2 * math.pi * 1.1) * 1
  local frame = (math.floor(S.prop) % 2) + 1
  view:mover(S.droneImg, S.frames[frame], d.x - 9, d.y - 14 + bob)

  view:beginHud()
  U.strip(0, 0, L.viewW, 12)
  U.text(fonts.text, "STAGE 2: FLIGHT", 3, 3, C("leaf", 4))
  local info = ("%s %3d"):format(d.precision and "AIM" or (d.boosting and "BOOST" or "SPEED"),
                                 math.floor(Drone.speed(d) + 0.5))
  U.text(fonts.text, info, L.viewW - 3 - fonts.text:getWidth(info), 3, C("cream", 3))
  if S.tuning.open then
    Tuning.draw(S.tuning, fonts, L.viewW)
  else
    local hint = "B BOOST  L2 AIM  SEL+START TUNE"
    U.strip(0, L.viewH - 12, L.viewW, 12)
    U.text(fonts.text, hint, math.floor((L.viewW - fonts.text:getWidth(hint)) / 2), L.viewH - 10, C("cream", 3))
  end
  view:endHud()
end

return S
