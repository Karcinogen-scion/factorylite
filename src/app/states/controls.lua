--- Settings → Controls: bind any button to any action.
--   UP/DOWN choose · A (or tap) rebind: then press the button you want ·
--   Y reset that action · B / START back
-- Captures anything the device reports: gamepad buttons and triggers, raw
-- joystick buttons, axes and hats SDL doesn't map, and keys
-- (src/platform/input.lua). Rows can be tapped on the touchscreen, so a
-- broken button can never lock you out.

local Input = require("src.platform.input")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local S = {}

S.ROWS = {
  { "up", "Up" }, { "down", "Down" }, { "left", "Left" }, { "right", "Right" },
  { "confirm", "A  place / OK" }, { "cancel", "B  back / remove" },
  { "menu", "X  menu" }, { "rotate", "Y  rotate / copy" },
  { "prev", "L1  hotbar left" }, { "next", "R1  hotbar right" },
  { "precision", "L2  precision" }, { "fast", "R2  fast flight" },
  { "select", "Select  build/tools" }, { "pause", "Start  menu" },
}
local CAPTURE_TIME = 6
local NAMES = {}
for _, r in ipairs(S.ROWS) do NAMES[r[1]] = r[2] end

--- Gamepad (non-keyboard) bindings of an action, as a short label.
local function bound(settings, action)
  local out = {}
  for _, c in ipairs(Input.bindingsFor(settings, action)) do
    if not c:match("^key:") then out[#out + 1] = Input.label(c) end
  end
  if #out == 0 then return "None" end
  return out[1] .. (#out > 1 and (" +" .. (#out - 1)) or "")
end

function S.enter(app, returnTo)
  if returnTo then S.returnTo = returnTo end
  S.capturing, S.msg, S.msgT = nil, nil, 0
  local ctx = app.ctx
  local st = ctx.settings
  local items = {}
  for _, r in ipairs(S.ROWS) do
    local action = r[1]
    items[#items + 1] = {
      label = r[2],
      value = function() return bound(st, action) end,
      action = function() S.startCapture(app, action) end,
    }
  end
  items[#items + 1] = { label = "Reset all to defaults", action = function()
    st.bindings = {}
    ctx.applySettings()
    S.say("All controls reset")
  end }
  items[#items + 1] = { label = "Back", action = function() S.back(app) end }
  S.menu = Menu.new(items)
end

function S.say(text, t) S.msg, S.msgT = text, t or 2.5 end

function S.back(app)
  app:switch(S.returnTo or require("src.app.states.settings"))
end

function S.startCapture(app, action)
  S.capturing = { action = action, t = CAPTURE_TIME }
  app.ctx.input:startCapture()
end

function S.update(app, dt)
  local ctx, input = app.ctx, app.ctx.input
  ctx.updateMusic(dt, { core = 0.6 }, 0)
  S.msgT = math.max(0, S.msgT - dt)
  local cap = S.capturing
  if cap then
    cap.t = cap.t - dt
    local code = input:pollCapture()
    if code then
      local orphans = Input.bind(ctx.settings, cap.action, code)
      ctx.applySettings()                          -- rebind + save
      ctx.sfx("ui_select")
      S.capturing = nil
      if #orphans > 0 then
        S.say(("%s is now unbound"):format(NAMES[orphans[1]]), 3.5)
      else
        S.say(("%s = %s"):format(NAMES[cap.action], Input.label(code)))
      end
    elseif cap.t <= 0 or input.tap then
      input:cancelCapture()
      S.capturing = nil
      S.say("Nothing changed")
    end
    return
  end
  if input:pressed("cancel") or input:pressed("pause") then ctx.sfx("ui_back"); S.back(app); return end
  if input:pressed("rotate") then                  -- Y: this action back to its defaults
    local r = S.ROWS[S.menu.sel]
    if r then
      ctx.settings.bindings[r[1]] = nil
      ctx.applySettings()
      S.say(r[2] .. " reset")
    end
  end
  S.menu:update(input, dt)
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  view:beginHud()
  local vw, vh = L.viewW, L.viewH
  local f = fonts.text
  U.rect(0, 0, vw, vh, C("ink", 1))
  local mw = math.min(232, vw - 8)
  local mh = S.menu:height() + 10
  local mx, my = math.floor((vw - mw) / 2), math.max(10, math.floor((vh - mh - 14) / 2) + 4)
  U.window(mx, my, mw, mh)
  local title = "Controls"
  local tw = f:getWidth(title)
  U.rect(mx + 8, my - 6, tw + 10, 11, C("ink", 0))
  U.rect(mx + 9, my - 5, tw + 8, 9, C("leaf", 2))
  U.text(f, title, mx + 13, my - 4, P.white, C("ink", 0))
  S.menu:draw(fonts, mx + 2, my + 7, mw - 4)
  -- hint / message strip
  local hint = "A or tap: rebind   Y: reset   B: back"
  if S.msgT > 0 and S.msg then hint = S.msg end
  U.rect(0, vh - 12, vw, 12, C("ink", 0))
  U.text(f, hint, math.floor((vw - f:getWidth(hint)) / 2), vh - 10, S.msgT > 0 and C("sun", 3) or C("leaf", 4))
  -- waiting for a button
  local cap = S.capturing
  if cap then
    local n = C("ink", 0)
    love.graphics.setColor(n[1], n[2], n[3], 0.6)
    love.graphics.rectangle("fill", 0, 0, vw, vh)
    local w, h = math.min(200, vw - 16), 58
    local x, y = math.floor((vw - w) / 2), math.floor((vh - h) / 2)
    U.window(x, y, w, h)
    local l1 = "Press the button for"
    U.text(f, l1, x + math.floor((w - f:getWidth(l1)) / 2), y + 8, C("ink", 2))
    local l2 = NAMES[cap.action]
    U.text(f, l2, x + math.floor((w - f:getWidth(l2)) / 2), y + 20, C("ink", 0))
    local l3 = ("Waiting %d  (tap to cancel)"):format(math.ceil(cap.t))
    U.text(f, l3, x + math.floor((w - f:getWidth(l3)) / 2), y + 40, C("leaf", 1))
  end
  view:endHud()
end

return S
