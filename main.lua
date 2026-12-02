--- Sprout & Sprocket entry point.
-- Renders everything into a small "view" canvas (game pixels), then scales it
-- up by a whole number to the screen (src/platform/resolution.lua).

local Resolution = require("src.platform.resolution")
local Input = require("src.platform.input")
local Fonts = require("src.gfx.fonts")
local App = require("src.app.app")
local View = require("src.render.view")
local P = require("src.gfx.palette")
local Settings = require("src.app.settings")
local Profile = require("src.app.profile")
local Music = require("src.audio.music")
local SFX = require("src.audio.sfx")
local Menu = require("src.ui.menu")

local ctx = {}
local app

local function rebuildLayout()
  local w, h = love.graphics.getDimensions()
  ctx.layout = Resolution.computeRotated(w, h, ctx.settings.scale, ctx.settings.rotation)
  ctx.view = ctx.view or View.new()
  ctx.view:resize(ctx.layout)
end

--- Re-apply settings that affect the screen (scale, rotation) and save them.
function ctx.applySettings()
  ctx.input:rebind()                    -- bindings / swap A-B may have changed
  rebuildLayout()
  if app then app:resize() end
  Settings.save(ctx.fs, ctx.settings)
end

--- Scales the current (rotated) screen supports.
function ctx.availableScales()
  return Resolution.availableScales(ctx.layout.screenW, ctx.layout.screenH)
end

--- Step the user scale through the scales this screen supports.
function ctx.changeScale(delta)
  local scales = ctx.availableScales()
  local cur = ctx.layout.scale
  local idx = 1
  for i, s in ipairs(scales) do if s == cur then idx = i end end
  idx = math.max(1, math.min(#scales, idx + delta))
  ctx.settings.scale = scales[idx]
  ctx.applySettings()
end

function ctx.saveProfile() Profile.save(ctx.fs, ctx.profile) end

--- Sound helpers (volumes from Settings, 0..10).
-- Every sound joins the music (D55): it waits for the next 16th note of the
-- soundtrack (111 ms: 6/8 at 270 eighths a minute) and pitched ones are transposed to the chord
-- playing then. With no music running, sounds play immediately.
local PITCHED = { place = true, remove = true, rotate = true, kit = true, note = true, research = true, pop = true,
                  ui_move = true, ui_select = true, ui_back = true }

local function snapped(name, vol, master)
  local b = ctx.music and Music.beats(ctx.music)
  if not b then return SFX.play(name, vol, 1, master) end
  SFX.queue(name, vol, b, Music.grid(), PITCHED[name], master)
end

function ctx.sfx(name, vol)
  snapped(name, vol or 1, ctx.settings.sfxVolume / 10)
end

--- A stinger (D99): a short phrase in the music for a big moment. With the music
-- off it falls back to the sound effect `fallback`.
function ctx.stinger(name, fallback, vol)
  if ctx.music and ctx.settings.musicVolume > 0 and Music.stinger(ctx.music, name) then return end
  if fallback then ctx.sfx(fallback, vol) end
end

--- A sound that lands on the music's beat (the dotted quarter of 6/8: 3 eighths,
-- 667 ms), not just the 16th-note grid: craft-complete and hand-mining
-- (playtest #2). Returns the beat it will play on (in eighths), or nil when no
-- music is running (then it plays at once), so callers can line up with it.
ctx.BEAT = 3
function ctx.sfxOnBeat(name, vol, every, semis)
  local master = ctx.settings.sfxVolume / 10
  local b = ctx.music and Music.beats(ctx.music)
  if not b then SFX.play(name, vol or 1, (semis and 2 ^ (semis / 12)) or 1, master); return nil end
  local step = every or ctx.BEAT
  -- the beat just passed (by a frame or two) still counts: something timed to land
  -- on the beat (a craft) plays on it, slightly late, instead of a whole beat later
  local into = b % step
  local target = (into < 0.15) and (b - into) or (b - into + step)
  SFX.queue(name, vol or 1, target - 1e-6, step, PITCHED[name], master, semis)
  return target
end
--- The music's position in eighths, or nil.
function ctx.musicBeat() return ctx.music and Music.beats(ctx.music) or nil end
ctx.sfxKey = ctx.sfx                  -- player actions: same grid as everything else

--- A world sound at pixel (x, y): quieter with distance from the camera.
function ctx.sfxBeat(name, x, y, vol)
  local att = 1
  if x and ctx.camX then
    local d = math.sqrt((x - ctx.camX) ^ 2 + (y - ctx.camY) ^ 2) / 16
    if d > 12 then return end
    att = (1 - d / 12) ^ 2
  end
  snapped(name, (vol or 1) * att, ctx.settings.sfxVolume / 10)
end
ctx.sfxAt = ctx.sfxBeat

--- Swap the soundtrack (new variants for a new run seed, D54).
function ctx.setMusic(seed)
  if ctx.music then Music.stop(ctx.music) end
  ctx.musicSeed = seed
  ctx.music = Music.new(seed)
  Music.start(ctx.music)
end
function ctx.updateMusic(dt, mix, night, minor)
  if ctx.music then
    Music.update(ctx.music, dt, mix, night, ctx.settings.musicVolume / 10, minor)
    local b = Music.beats(ctx.music)
    if b then SFX.flush(b, Music.bpmNow(ctx.music), Music.chordAt) end
  end
end

-- Headless helpers used by the developer tools (screenshots for progress updates):
--   FL_SCREENSHOT=path  capture the screen after FL_FRAMES frames (default 30), then quit
--   FL_HOLD=a,b         actions to hold from the start (e.g. "confirm,prev")
--   FL_WINDOW=WxH       open the desktop window at this size (e.g. 640x480)
--   FL_STATE=name       start in src/app/states/<name>.lua (default: title)
--   FL_FRESH=1          ignore saved settings/profile/run (nothing is read or written)
--   FL_SCRIPT=seg,...   scripted input at a fixed 60 Hz, each seg "action+action:seconds"
--                       ("none:0.5" holds nothing). Quits when the script ends.
--   FL_CAPTURE=dir      save every 2nd frame as dir/NNNN.png (for GIFs) while scripted
--   FL_RESEARCH=...     play: "id,+id,id=n" = research done, queued, seeds put in
--   FL_DIFF=1..3        play: difficulty when started directly (FL_STATE=play)
--   FL_SANDBOX=k=v,...  play: a Sandbox run with these options (data/levels/sandbox.lua ids)
--   FL_STEP=n           play, Level 0: start the tutorial script at step n
--   FL_PROFILE=path     write per-frame update/draw ms to path, and a profile to path.prof
--   FL_WEATHER=kind     play: jump to the first spell of clear/breezy/rain/storm
--   FL_RUINS=...        play: "kind=stage" sets ruin stages, "item:n" gives items, "+kind" opens its panel
--   FL_NOHUD=1          play: hide the hotbar and Goals panel (clean frames for mockups)
--   FL_DEMO_DEFENSE=1   with FL_DEMO: also a hedge wall and a stocked Pebble Thrower
--   FL_MUSICMIX=id=v,.. play: force these music layers' presence (0..1), e.g. "marimba=1,farm=1"
--   FL_QUIT_AFTER=s     quit after this many real seconds (for recording the audio)
--   FL_VISITOR=1        play: a Rare Visitor (golden butterfly) 3 tiles from Sprig
--   FL_CORPSE=n         play: start n tiles from the level's first lost Sprig Drone (D105)
--   FL_NOOPENING=1      play: skip the level's story opening (so time runs while recording)
--   FL_MUSICMINOR=0..1  play: force how far the music is toward the minor key
--   FL_STINGERS=n@s,..  play these music stingers at these real seconds (e.g. "ruin@4,medal_3@12")
local screenshotPath = os.getenv("FL_SCREENSHOT")
local script, scriptT, captureDir = nil, 0, os.getenv("FL_CAPTURE")
if os.getenv("FL_SCRIPT") then
  script = {}
  local t = 0
  for seg in os.getenv("FL_SCRIPT"):gmatch("[^,]+") do
    local acts, dur = seg:match("([^:]+):([%d%.]+)")
    t = t + tonumber(dur)
    local list = {}
    for a in acts:gmatch("[^+]+") do if a ~= "none" then list[#list + 1] = a end end
    script[#script + 1] = { t = t, actions = list }
  end
end

local function applyScript(dt)
  scriptT = scriptT + dt
  local seg
  for _, s in ipairs(script) do if scriptT <= s.t then seg = s; break end end
  if not seg then love.event.quit(); return end
  local want = {}
  for _, a in ipairs(seg.actions) do want[a] = true end
  for _, a in ipairs({ "up", "down", "left", "right", "confirm", "cancel", "menu", "rotate",
                       "prev", "next", "precision", "fast", "select", "pause" }) do
    local src = "script:" .. a
    if want[a] and not ctx.input.sources[src] then ctx.input:_press(src, a)
    elseif not want[a] and ctx.input.sources[src] then ctx.input:_release(src) end
  end
end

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
  -- FL_FRESH=1 starts with an empty save folder view (dev/screenshots): nothing is read or written
  if os.getenv("FL_FRESH") ~= "1" then ctx.fs = love.filesystem end
  ctx.settings = Settings.load(ctx.fs)
  ctx.profile = Profile.load(ctx.fs)
  ctx.fonts = Fonts.load()
  ctx.input = Input.new(ctx.settings)
  Menu.sound = function(name) ctx.sfx(name) end
  ctx.setMusic(0)
  ctx.startT = love.timer.getTime()
  local hold = os.getenv("FL_HOLD")
  if hold then
    for action in hold:gmatch("[^,]+") do ctx.input:_press("debug:" .. action, action) end
  end
  rebuildLayout()
  app = App.new(ctx)
  app:switch(require("src.app.states." .. (os.getenv("FL_STATE") or "title")))
end

-- Performance overlay (Select + Y, for playtests): FPS, update/draw time, memory.
local perf = { on = false, upd = 0, drw = 0, worst = 0, worstT = 0 }
-- dev: FL_PROFILE=path writes each frame's update/draw ms to path, and a LuaJIT
-- sampling profile (by function) to path.prof
local profPath = os.getenv("FL_PROFILE")
local profFrames = {}
if profPath then require("jit.p").start("Fi1", profPath .. ".prof") end

local quitAfter = tonumber(os.getenv("FL_QUIT_AFTER") or "")
local devStingers = {}
for name, at in (os.getenv("FL_STINGERS") or ""):gmatch("([%w_]+)@([%d%.]+)") do
  devStingers[#devStingers + 1] = { name = name, at = tonumber(at) }
end
function love.update(dt)
  if quitAfter and love.timer.getTime() >= quitAfter + (ctx.startT or 0) then love.event.quit() end
  for i = #devStingers, 1, -1 do
    if love.timer.getTime() - (ctx.startT or 0) >= devStingers[i].at then
      ctx.stinger(devStingers[i].name); table.remove(devStingers, i)
    end
  end
  dt = math.min(dt, 1 / 20)   -- avoid huge steps after a stall or suspend
  if script then dt = 1 / 60; applyScript(dt) end
  if ctx.input:down("select") and ctx.input:pressed("rotate") then perf.on = not perf.on end
  local t0 = love.timer.getTime()
  app:update(dt)
  local u = (love.timer.getTime() - t0) * 1000
  if profPath then profFrames[#profFrames + 1] = { u, 0 } end
  perf.upd = perf.upd * 0.9 + u * 0.1
  perf.worstT = perf.worstT - dt
  if u > perf.worst or perf.worstT <= 0 then perf.worst, perf.worstT = u, 3 end
  ctx.input:endFrame()
end

local function drawPerf()
  local lines = {
    ("FPS %d"):format(love.timer.getFPS()),
    ("Update %.1f ms (worst %.1f)"):format(perf.upd, perf.worst),
    ("Draw %.1f ms"):format(perf.drw),
    ("LUA %d KB"):format(collectgarbage("count")),
  }
  local f = ctx.fonts.text
  local s = ctx.layout.scale
  love.graphics.push()
  love.graphics.origin()
  love.graphics.scale(s, s)
  love.graphics.setColor(0, 0, 0, 0.7)
  love.graphics.rectangle("fill", 2, 40, 120, #lines * 9 + 4)
  love.graphics.setFont(f)
  love.graphics.setColor(1, 1, 0.6, 1)
  for i, l in ipairs(lines) do love.graphics.print(l, 4, 42 + (i - 1) * 9) end
  love.graphics.pop()
end

function love.draw()
  local t0 = love.timer.getTime()
  app:draw()                            -- states draw into ctx.view's layers
  love.graphics.clear(P.C("ink", 0))   -- border colour for leftover pixels
  ctx.view:present()
  perf.drw = perf.drw * 0.9 + (love.timer.getTime() - t0) * 1000 * 0.1
  if profPath and profFrames[#profFrames] then profFrames[#profFrames][2] = (love.timer.getTime() - t0) * 1000 end
  if perf.on then drawPerf() end

  frameCount = frameCount + 1
  if script and captureDir and frameCount % 2 == 0 then
    local n = frameCount / 2
    love.graphics.captureScreenshot(function(img)
      local f = assert(io.open(("%s/%04d.png"):format(captureDir, n), "wb"))
      f:write(img:encode("png"):getString())
      f:close()
    end)
  end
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

-- Suspend (Android home button, screen off, alt-tab): drop held input and autosave.
function love.focus(focused)
  if not focused then
    ctx.input:releaseAll()
    app:event("suspend")
  end
end

function love.visible(visible)
  if not visible then app:event("suspend") end
end

function love.quit()
  if profPath then
    require("jit.p").stop()
    local f = io.open(profPath, "w")
    for i, fr in ipairs(profFrames) do f:write(("%d %.2f %.2f\n"):format(i, fr[1], fr[2])) end
    f:close()
  end
  app:event("suspend")
  return false
end

-- Taps on the touchscreen (LÖVE turns touches into mouse presses): menus can
-- be tapped, so a button that doesn't work can't lock you out of Settings.
function love.mousepressed(x, y)
  local L = ctx.layout
  local vx, vy = Resolution.realToVirtual(L, x, y)
  ctx.input:setTap(Resolution.toView(L, vx, vy))
end

function love.keypressed(key) ctx.input:keyPressed(key) end
function love.keyreleased(key) ctx.input:keyReleased(key) end
function love.gamepadpressed(_, button) ctx.input:gamepadPressed(button) end
function love.gamepadreleased(_, button) ctx.input:gamepadReleased(button) end
function love.gamepadaxis(_, axis, value) ctx.input:gamepadAxis(axis, value) end

-- Raw joystick events. On a controller SDL knows as a gamepad, the inputs its
-- gamepad mapping covers arrive as gamepad events above; anything it *doesn't*
-- cover (often L2/R2 or extra buttons on handhelds) arrives only here, as raw
-- buttons, axes and hats. Those can be bound in Settings → Controls.
local GP_BUTTONS = { "a", "b", "x", "y", "back", "guide", "start", "leftstick", "rightstick",
                     "leftshoulder", "rightshoulder", "dpup", "dpdown", "dpleft", "dpright" }
local GP_AXES = { "leftx", "lefty", "rightx", "righty", "triggerleft", "triggerright" }
local covered = {}   -- joystick id -> {button = {}, axis = {}, hat = {}} used by its gamepad mapping

local function coveredBy(j)
  local id = j:getID()
  if covered[id] then return covered[id] end
  local c = { button = {}, axis = {}, hat = {} }
  if j:isGamepad() then
    for _, list in ipairs({ GP_BUTTONS, GP_AXES }) do
      for _, name in ipairs(list) do
        local ok, kind, index = pcall(j.getGamepadMapping, j, name)
        if ok and kind and c[kind] then c[kind][index] = true end
      end
    end
  end
  covered[id] = c
  return c
end

function love.joystickadded(j)
  covered[j:getID()] = nil
  local c = coveredBy(j)
  for i = 1, j:getAxisCount() do                          -- where each axis rests (triggers: often -1)
    if not c.axis[i] then ctx.input:axisInit("joy:axis:" .. i, j:getAxis(i)) end
  end
  if j:isGamepad() then
    for _, a in ipairs({ "triggerleft", "triggerright" }) do
      ctx.input:axisInit("axis:" .. a, j:getGamepadAxis(a))
    end
  end
end
function love.joystickremoved(j) covered[j:getID()] = nil; ctx.input:releaseAll() end

function love.joystickpressed(j, button)
  if not coveredBy(j).button[button] then ctx.input:joyButton(button, true) end
end
function love.joystickreleased(j, button)
  if not coveredBy(j).button[button] then ctx.input:joyButton(button, false) end
end
function love.joystickaxis(j, axis, value)
  if not coveredBy(j).axis[axis] then ctx.input:joyAxis(axis, value) end
end
function love.joystickhat(j, hat, dir)
  if not coveredBy(j).hat[hat] then ctx.input:joyHat(hat, dir) end
end

-- Headless dev runs (screenshots / scripts): print the error and quit instead
-- of showing LÖVE's error screen forever.
if os.getenv("FL_SCRIPT") or os.getenv("FL_SCREENSHOT") then
  function love.errorhandler(msg)
    io.stderr:write("Error: " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.stderr:flush()
    os.exit(3)
  end
end
