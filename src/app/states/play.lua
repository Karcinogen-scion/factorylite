--- Gameplay state. Stage 3: a generated Level 1 map with day/night, flown by Sprig.
--   D-pad fly · B boost · L2 precision cursor
--   SELECT+START tuning · SELECT+X input test
--   START pause menu · SELECT+L1/R1 skip time -/+30 s (debug, for now)

local Drone = require("src.sim.drone")
local Camera = require("src.game.camera")
local DayNight = require("src.sim.daynight")
local Gen = require("src.gen.worldgen")
local Terrain = require("src.render.terrain")
local Lighting = require("src.render.lighting")
local Tuning = require("src.ui.tuning")
local Menu = require("src.ui.menu")
local Goals = require("src.game.goals")
local Run = require("src.app.run")
local World = require("src.sim.world")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local T = 16
local AUTOSAVE_EVERY = 180   -- seconds (TECH.md §7)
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

local function loadImages()
  if S.img then return end
  S.img = {
    drone = love.graphics.newImage("assets/sprites/drone.png"),
    core = love.graphics.newImage("assets/sprites/core.png"),
    shadow = makeShadow(),
  }
  local d = S.img.drone
  local fw = d:getWidth() / 2
  S.droneFrames = {
    love.graphics.newQuad(0, 0, fw, d:getHeight(), d:getDimensions()),
    love.graphics.newQuad(fw, 0, fw, d:getHeight(), d:getDimensions()),
  }
  S.atlas, S.quads = Terrain.quads()
  S.lighting = Lighting.new()
end

--- Build the static, y-sorted list of tall things (trees, bushes, the Core).
local function buildProps(world)
  local props = {}
  for _, d in ipairs(world.decor) do
    if d.kind == "tree" then
      props[#props + 1] = { y = (d.y + 1) * T, kind = "tree", quad = S.quads["tree_" .. d.v],
                            x = d.x * T - 9, py = d.y * T - 22 }
    else
      props[#props + 1] = { y = (d.y + 1) * T, kind = "bush", quad = S.quads["bush_" .. d.v],
                            x = d.x * T, py = d.y * T + 3 }
    end
  end
  props[#props + 1] = { y = (world.core.y + 3) * T, kind = "core", x = world.core.x * T, py = world.core.y * T }
  table.sort(props, function(a, b) return a.y < b.y end)
  return props
end

--- Apply settings that affect play: build range and saved flight tuning.
function S.applySettings(app)
  local st, d = app.ctx.settings, S.drone
  if not d then return end
  for k, v in pairs(st.tuning.drone) do d.params[k] = v end
  for k, v in pairs(st.tuning.camera) do S.camera.params[k] = v end
  d.params.buildRange = st.buildRange
  if st.buildRangeScreen then
    local L = app.ctx.layout
    d.rangeRect = { math.floor(L.viewW / 32), math.floor(L.viewH / 32) }
  else
    d.rangeRect = nil
  end
end

--- Called by Settings -> Reset flight tuning.
function S.applyTuning(app)
  if not S.drone then return end
  for k, v in pairs(Drone.DEFAULTS) do S.drone.params[k] = v end
  for k, v in pairs(Camera.DEFAULTS) do S.camera.params[k] = v end
  S.applySettings(app)
end

--- Build the world for `run` (new or loaded from a save).
function S.startRun(app, run)
  local info = Run.LEVELS[run.level]
  local level = require(info.module)
  S.level, S.run = level, run
  run.seed = run.seed or love.math.random(0, 999999)
  S.world = Gen.generate(level, run.seed)
  S.terrain = Terrain.new(S.world)
  S.terrain:bakeAll()
  S.props = buildProps(S.world)
  local w = S.world
  local dx, dy = (w.core.x + 1) * T + T / 2, (w.core.y + 3) * T + T / 2   -- just below the Core
  if run.drone then dx, dy = run.drone.x, run.drone.y end
  S.drone = Drone.new(dx, dy)
  S.drone.bounds = { 8, 8, w.w * T - 8, w.h * T - 8 }
  S.camera = Camera.new(dx, dy)
  S.camera.bounds = { 0, 0, w.w * T, w.h * T }
  if run.daynight then
    S.daynight = DayNight.new(run.daynight.t)
    S.daynight.nights = run.daynight.nights or 0
  else
    S.daynight = DayNight.new(level.dayStart + (tonumber(os.getenv("FL_TIME") or "0")))
  end
  S.goals = Goals.new(level.goals, run.goalsDone)
  S.flown, S.lastX, S.lastY = 0, dx, dy
  S.saveTimer = AUTOSAVE_EVERY
  S.applySettings(app)
  S.tuning = Tuning.new({ drone = S.drone.params, camera = S.camera.params },
                        { drone = Drone.DEFAULTS, camera = Camera.DEFAULTS })
  S.pause = nil
  S.savedFlash = 0
  S.t, S.prop = 0, 0
end

--- Write the run to disk (autosave / suspend / quit).
function S.save(app)
  local run = S.run
  if not run or not app.ctx.fs then return end
  run.drone = { x = S.drone.x, y = S.drone.y }
  run.daynight = { t = S.daynight.t, nights = S.daynight.nights }
  run.goalsDone = {}
  for id in pairs(S.goals.done) do run.goalsDone[id] = true end
  Run.save(app.ctx.fs, run)
  S.savedFlash = 1.5
end

-- Lifecycle event from main.lua (focus lost, app hidden, quitting).
function S.suspend(app) S.save(app) end

local function openPause(app)
  S.save(app)                                    -- autosave whenever a menu opens
  S.pause = Menu.new({
    { label = "RESUME", action = function() S.pause = nil end },
    { label = "SETTINGS", action = function() S.pause = nil; app:switch(require("src.app.states.settings"), S) end },
    { label = "SAVE & QUIT", action = function() S.save(app); S.world = nil; app:switch(require("src.app.states.title")) end },
  })
end

local function saveTuning(app)
  local st = app.ctx.settings
  st.tuning = { drone = {}, camera = {} }
  for k, v in pairs(S.drone.params) do
    if Drone.DEFAULTS[k] ~= nil and Drone.DEFAULTS[k] ~= v and k ~= "buildRange" then st.tuning.drone[k] = v end
  end
  for k, v in pairs(S.camera.params) do
    if Camera.DEFAULTS[k] ~= nil and Camera.DEFAULTS[k] ~= v then st.tuning.camera[k] = v end
  end
  app.ctx.applySettings()
end

function S.enter(app, args)
  loadImages()
  if args and args.run then
    S.startRun(app, args.run)
  elseif not S.world then
    -- started directly (developer tools): a throwaway Bronze run
    S.startRun(app, Run.new(1, 1, tonumber(os.getenv("FL_SEED") or "")))
  else
    S.applySettings(app)                         -- back from Settings / input test
  end
end

-- Checks for the Goals panel (names used in the level file).
local function goalChecks()
  local d, w = S.drone, S.world
  return {
    flown = function(px) return S.flown >= px end,
    precision = function() return d.precision end,
    night = function() return DayNight.phase(S.daynight) == "night" end,
    nearOre = function(name)
      local kind
      for i, n in ipairs(World.ORE_NAMES) do if n == name then kind = i end end
      local tx, ty = Drone.tileOf(d.x), Drone.tileOf(d.y)
      for y = ty - 2, ty + 2 do
        for x = tx - 2, tx + 2 do
          if World.ore(w, x, y) == kind then return true end
        end
      end
      return false
    end,
  }
end

function S.update(app, dt)
  local input = app.ctx.input
  S.savedFlash = math.max(0, (S.savedFlash or 0) - dt)
  if S.pause then                                -- menus pause the game (D33)
    if input:pressed("cancel") or input:pressed("pause") then S.pause = nil; return end
    S.pause:update(input, dt)
    return
  end
  if input:down("map") then                      -- SELECT is a modifier for debug combos
    if input:pressed("pause") then
      S.tuning.open = not S.tuning.open
      if not S.tuning.open then saveTuning(app) end
    end
    if input:pressed("menu") then app:switch(require("src.app.states.devtest"), S) end
    if input:pressed("next") then S.daynight.t = S.daynight.t + 30 end
    if input:pressed("prev") then S.daynight.t = math.max(0, S.daynight.t - 30) end
    return
  end
  if S.tuning.open then
    Tuning.update(S.tuning, input, dt)
    if not S.tuning.open then saveTuning(app) end
    return
  end
  if input:pressed("pause") then openPause(app); return end

  S.t = S.t + dt
  S.run.playTime = (S.run.playTime or 0) + dt
  DayNight.update(S.daynight, dt)
  local ix, iy = input:dpad()
  local d = S.drone
  Drone.update(d, dt, ix, iy, input:down("cancel"), input:down("precision"))
  S.flown = S.flown + math.sqrt((d.x - S.lastX) ^ 2 + (d.y - S.lastY) ^ 2)
  S.lastX, S.lastY = d.x, d.y
  local L = app.ctx.layout
  Camera.update(S.camera, dt, d.x, d.y, d.vx, d.vy, d.params.maxSpeed, L.viewW, L.viewH)
  local rate = 8 + Drone.speed(d) / d.params.maxSpeed * 8 + (d.boosting and 8 or 0)
  S.prop = S.prop + dt * rate
  Goals.update(S.goals, dt, goalChecks())
  S.saveTimer = S.saveTimer - dt
  if S.saveTimer <= 0 then S.saveTimer = AUTOSAVE_EVERY; S.save(app) end
end

local function drawRange(d)
  local cx, cy = Drone.tileCenter(Drone.tileOf(d.x)), Drone.tileCenter(Drone.tileOf(d.y))
  if d.rangeRect then                            -- Settings -> Build range -> Screen
    local hw, hh = (d.rangeRect[1] + 0.5) * T, (d.rangeRect[2] + 0.5) * T
    U.rect(cx - hw, cy - hh, hw * 2, 1, C("teal", 3)); U.rect(cx - hw, cy + hh - 1, hw * 2, 1, C("teal", 3))
    U.rect(cx - hw, cy - hh, 1, hh * 2, C("teal", 3)); U.rect(cx + hw - 1, cy - hh, 1, hh * 2, C("teal", 3))
    return
  end
  local r = d.params.buildRange * T + T / 2
  love.graphics.stencil(function() love.graphics.circle("fill", cx, cy, r, 64) end, "replace", 1)
  love.graphics.setStencilTest("equal", 0)
  local n = C("night", 1)
  love.graphics.setColor(n[1], n[2], n[3], 0.45)
  love.graphics.rectangle("fill", cx - 2000, cy - 2000, 4000, 4000)
  love.graphics.setStencilTest()
  for a = 0, 359, 3 do
    if math.floor(a / 9) % 2 == 0 then
      local x = math.floor(cx + math.cos(math.rad(a)) * r)
      local y = math.floor(cy + math.sin(math.rad(a)) * r)
      U.rect(x + 1, y + 1, 1, 1, C("ink", 0))
      U.rect(x, y, 1, 1, C("teal", 3))
    end
  end
end

local function drawProps(view, L)
  local left, top = view.left - 48, view.top - 48
  local right, bottom = view.left + L.viewW + 48, view.top + L.viewH + 64
  local ink = C("ink", 0)
  for _, p in ipairs(S.props) do
    if p.x < right and p.x + 48 > left and p.py < bottom and p.py + 48 > top then
      if p.kind == "core" then
        love.graphics.setColor(ink[1], ink[2], ink[3], 0.35)
        love.graphics.draw(S.img.core, p.x + 2, p.py + 2)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(S.img.core, p.x, p.py)
      else
        local sx = p.kind == "tree" and 3 or 1
        love.graphics.setColor(ink[1], ink[2], ink[3], 0.35)
        love.graphics.draw(S.atlas, p.quad, p.x + sx, p.py + 2)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(S.atlas, p.quad, p.x, p.py)
      end
    end
  end
end

local function fmtTime(s)
  s = math.max(0, math.floor(s))
  return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

local function drawClock(fonts, L)
  local dn = S.daynight
  local name, p = DayNight.phase(dn)
  local label
  if name == "night" then
    label = "NIGHT " .. fmtTime(dn.cfg.night * (1 - p))
  elseif name == "day" then
    label = "NIGHT IN " .. fmtTime(DayNight.untilNight(dn))
  else
    label = name:upper()
  end
  local x = L.viewW - 3 - fonts.text:getWidth(label)
  U.text(fonts.text, label, x, 3, name == "night" and C("teal", 3) or C("sun", 3))
  -- tiny sun / moon icon
  local ix, iy = x - 10, 3
  if name == "night" or name == "dusk" then
    U.rect(ix + 1, iy, 4, 7, C("cream", 3)); U.rect(ix, iy + 1, 1, 5, C("cream", 3))
    U.rect(ix + 3, iy + 1, 3, 5, C("ink", 0))
  else
    U.rect(ix + 1, iy + 1, 5, 5, C("sun", 2)); U.rect(ix + 2, iy, 3, 7, C("sun", 2)); U.rect(ix, iy + 2, 7, 3, C("sun", 2))
    U.rect(ix + 2, iy + 2, 2, 2, C("sun", 4))
  end
end

--- Goals panel: up to 3 hints under the top bar; finished ones tick and fade.
function S.drawGoals(fonts, L)
  local list = Goals.visible(S.goals)
  if #list == 0 then return end
  local f = fonts.text
  local w = 0
  for _, g in ipairs(list) do w = math.max(w, f:getWidth(g.def.text)) end
  w = w + 16
  local x, y = 2, 14
  U.strip(x, y, w, #list * 10 + 3, 0.55)
  for i, g in ipairs(list) do
    local ry = y + 2 + (i - 1) * 10
    U.rect(x + 3, ry + 1, 6, 6, C("ink", 0))
    U.rect(x + 4, ry + 2, 4, 4, g.done and C("leaf", 3) or C("cream", 1))
    if g.done then U.rect(x + 5, ry + 3, 2, 2, C("leaf", 0)) end
    U.text(f, g.def.text, x + 12, ry, g.done and C("leaf", 4) or C("cream", 3))
  end
end

function S.drawPause(fonts, L)
  local vw, vh = L.viewW, L.viewH
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.55)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  local mw, mh = 140, S.pause:height() + 10
  local mx, my = math.floor((vw - mw) / 2), math.floor((vh - mh) / 2)
  U.window(mx, my, mw, mh)
  local title = "PAUSED"
  local tw = fonts.text:getWidth(title)
  U.rect(mx + 8, my - 6, tw + 10, 11, C("ink", 0))
  U.rect(mx + 9, my - 5, tw + 8, 9, C("leaf", 2))
  U.text(fonts.text, title, mx + 13, my - 4, P.white, C("ink", 0))
  S.pause:draw(fonts, mx + 2, my + 7, mw - 4)
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  local d = S.drone
  view:setCamera(S.camera.x, S.camera.y)

  view:beginWorld()
  S.terrain:draw(view.left - 1, view.top - 1, L.viewW + 2, L.viewH + 2)
  drawProps(view, L)
  if d.precision then drawRange(d) end
  local tx, ty = Drone.targetTile(d)
  local pulse = (math.floor(S.t * 4) % 2 == 0) and P.white or C("cream", 2)
  U.brackets(tx * T, ty * T, d.precision and C("sun", 3) or pulse)
  view:endWorld()

  -- night lighting: ambient multiply + warm light pools
  local amb = DayNight.ambient(S.daynight)
  local dark = DayNight.darkness(S.daynight)
  local w = S.world
  local warm, cool = C("sun", 3), C("cream", 3)
  local lights = {
    { (w.core.x + 1.5) * T, (w.core.y + 1.5) * T, 46, warm[1], warm[2], warm[3] },
    { d.x, d.y + 4, 20, cool[1] * 0.8, cool[2] * 0.8, cool[3] * 0.8 },
  }
  for _, h in ipairs(w.hearts) do
    local m = C("blight", 4)
    lights[#lights + 1] = { (h.x + 0.5) * T, (h.y + 0.5) * T, 28, m[1] * 0.7, m[2] * 0.7, m[3] * 0.7 }
  end
  S.lighting:apply(view, amb, dark, lights)

  -- Sprig: smooth screen-space mover, lit by its own little light at night
  local tint = { amb[1] + (1 - amb[1]) * 0.7, amb[2] + (1 - amb[2]) * 0.7, amb[3] + (1 - amb[3]) * 0.7, 1 }
  view:mover(S.img.shadow, nil, d.x - 5.5, d.y + 5)
  local bob = math.sin(S.t * 2 * math.pi * 1.1)
  view:mover(S.img.drone, S.droneFrames[(math.floor(S.prop) % 2) + 1], d.x - 9, d.y - 14 + bob, tint)

  view:beginHud()
  U.strip(0, 0, L.viewW, 12)
  local diff = Run.DIFFICULTY[S.run.difficulty].medal
  U.text(fonts.text, ("LV%d %s"):format(S.run.level, diff), 3, 3, C("leaf", 4))
  drawClock(fonts, L)
  if app.ctx.settings.goals and not S.pause and not S.tuning.open then S.drawGoals(fonts, L) end
  if S.tuning.open then
    Tuning.draw(S.tuning, fonts, L.viewW)
  elseif S.pause then
    S.drawPause(fonts, L)
  else
    local hint = "START MENU  B BOOST  L2 AIM"
    U.strip(0, L.viewH - 12, L.viewW, 12)
    U.text(fonts.text, hint, math.floor((L.viewW - fonts.text:getWidth(hint)) / 2), L.viewH - 10, C("cream", 3))
  end
  if S.savedFlash > 0 then
    U.text(fonts.text, "SAVED", L.viewW - 3 - fonts.text:getWidth("SAVED"), 15, C("leaf", 4), C("ink", 0))
  end
  view:endHud()
end

return S
