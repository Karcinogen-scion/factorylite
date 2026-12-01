--- Settings screen. Opened from the start-up screen or the pause menu; every
-- change applies immediately and is saved.

local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local S = {}

local ROTATIONS = { 0, 90, 180, 270 }
local RANGE_MIN, RANGE_MAX = 3, 12

local function cycle(list, cur, dir)
  local idx = 1
  for i, v in ipairs(list) do if v == cur then idx = i end end
  return list[(idx - 1 + dir) % #list + 1]
end

function S.enter(app, returnTo)
  if returnTo then S.returnTo = returnTo end
  local ctx = app.ctx
  local st = ctx.settings
  local function back() app:switch(S.returnTo or require("src.app.states.title")) end
  S.back = back
  S.menu = Menu.new({
    {
      label = "Screen rotation",
      value = function() return st.rotation .. " deg" end,
      change = function(dir) st.rotation = cycle(ROTATIONS, st.rotation, dir); ctx.applySettings() end,
      action = function() st.rotation = cycle(ROTATIONS, st.rotation, 1); ctx.applySettings() end,
    },
    {
      label = "Pixel scale",
      value = function() return st.scale and (st.scale .. "X") or ("Auto " .. ctx.layout.scale .. "X") end,
      change = function(dir)
        local scales = ctx.availableScales()
        local opts = { "auto" }
        for _, s in ipairs(scales) do opts[#opts + 1] = s end
        local cur = st.scale or "auto"
        local nxt = cycle(opts, cur, dir)
        st.scale = (nxt ~= "auto") and nxt or nil
        ctx.applySettings()
      end,
    },
    {
      label = "Swap A/B and X/Y",
      value = function() return st.swap_face and "On" or "Off" end,
      change = function() st.swap_face = not st.swap_face; ctx.applySettings() end,
      action = function() st.swap_face = not st.swap_face; ctx.applySettings() end,
    },
    {
      label = "Build range",
      value = function() return st.buildRangeScreen and "Screen" or (st.buildRange .. " tiles") end,
      change = function(dir)
        if st.buildRangeScreen then
          if dir < 0 then st.buildRangeScreen = false; st.buildRange = RANGE_MAX end
        elseif dir > 0 and st.buildRange >= RANGE_MAX then
          st.buildRangeScreen = true
        else
          st.buildRange = math.max(RANGE_MIN, math.min(RANGE_MAX, st.buildRange + dir))
        end
        ctx.applySettings()
      end,
    },
    {
      label = "Music volume",
      value = function() return tostring(st.musicVolume) end,
      change = function(dir) st.musicVolume = math.max(0, math.min(10, st.musicVolume + dir)); ctx.applySettings() end,
    },
    {
      label = "Music engine",                 -- prototype (D99): recorded loops, or played note by note
      value = function() return st.musicEngine == "seq" and "Sequenced" or "Recorded" end,
      change = function()
        st.musicEngine = st.musicEngine == "seq" and "loops" or "seq"
        ctx.applySettings()
        ctx.setMusic(ctx.musicSeed or 0)
      end,
    },
    {
      label = "Sound volume",
      value = function() return tostring(st.sfxVolume) end,
      change = function(dir) st.sfxVolume = math.max(0, math.min(10, st.sfxVolume + dir)); ctx.applySettings() end,
    },
    {
      label = "Goals panel",
      value = function() return st.goals and "On" or "Off" end,
      change = function() st.goals = not st.goals; ctx.applySettings() end,
      action = function() st.goals = not st.goals; ctx.applySettings() end,
    },
    {
      label = "Menu margin",
      value = function() return (st.menuMargin or 8) .. "%" end,
      change = function(dir) st.menuMargin = math.max(0, math.min(15, (st.menuMargin or 8) + dir)); ctx.applySettings() end,
    },
    {
      label = "Reset flight tuning",
      action = function()
        st.tuning = { drone = {}, camera = {} }
        ctx.applySettings()
        if S.returnTo and S.returnTo.applyTuning then S.returnTo.applyTuning(app) end
        S.flash = 1.2
      end,
    },
    { label = "Controls", action = function() app:switch(require("src.app.states.controls"), S) end },
    { label = "Input test", action = function() app:switch(require("src.app.states.devtest"), S) end },
    { label = "Back", action = back },
  })
  S.flash = 0
end

function S.update(app, dt)
  S.flash = math.max(0, (S.flash or 0) - dt)
  if app.ctx.input:pressed("cancel") then app.ctx.sfx("ui_back"); S.back(); return end
  app.ctx.updateMusic(dt, { core = 0.6 }, 0)
  S.menu:update(app.ctx.input, dt)
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  view:beginHud()
  local vw, vh = L.viewW, L.viewH
  U.rect(0, 0, vw, vh, C("ink", 1))
  -- faint tile grid so scale/rotation changes are easy to judge
  for y = 0, vh, 16 do U.rect(0, y, vw, 1, C("ink", 2)) end
  for x = 0, vw, 16 do U.rect(x, 0, 1, vh, C("ink", 2)) end
  local mw = math.min(212, vw - 16)
  local mh = S.menu:height() + 10
  local mx, my = math.floor((vw - mw) / 2), math.floor((vh - mh) / 2) + 4
  U.window(mx, my, mw, mh)
  -- title tab
  local title = "Settings"
  local tw = fonts.text:getWidth(title)
  U.rect(mx + 8, my - 6, tw + 10, 11, C("ink", 0))
  U.rect(mx + 9, my - 5, tw + 8, 9, C("leaf", 2))
  U.text(fonts.text, title, mx + 13, my - 4, P.white, C("ink", 0))
  S.menu:draw(fonts, mx + 2, my + 7, mw - 4)
  local hint = S.flash > 0 and "Flight tuning reset" or "L/R change  B back"
  U.text(fonts.text, hint, math.floor((vw - fonts.text:getWidth(hint)) / 2), my + mh + 6,
         S.flash > 0 and C("leaf", 4) or C("cream", 2))
  -- an arrow showing which way is "up", to make the rotation setting obvious
  U.text(fonts.text, "Up", 4, 4, C("sun", 3))
  view:endHud()
end

return S
