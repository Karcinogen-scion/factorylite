--- Input action layer.
--
-- Game code only ever asks about *actions* ("confirm", "up", ...), never raw
-- buttons. Every physical input is a *source code* (a string), and bindings map
-- codes to actions. Players can rebind any action in Settings → Controls
-- (src/app/states/controls.lua); their bindings live in settings.bindings.
--
-- Source codes:
--   pad:<button>          SDL gamepad button (pad:a, pad:dpup, pad:leftshoulder...)
--   axis:<axis>+ / -      SDL gamepad axis past half-way (axis:triggerleft+, axis:leftx-)
--   joy:btn:<n>           raw joystick button SDL's gamepad mapping doesn't cover
--   joy:axis:<n>+ / -     raw joystick axis (triggers that rest at -1 are handled)
--   joy:hat:<n>:<u|d|l|r> raw joystick hat direction
--   key:<key>             keyboard
--
-- No love.* calls: events are pushed in by main.lua, which keeps this module
-- testable headless.

local M = {}

-- Logical actions, named after their default role (see docs/CONTROLS_UX.md).
M.ACTIONS = {
  "up", "down", "left", "right",     -- D-pad: flight / menu navigation
  "confirm",     -- A: place / interact / paint
  "cancel",      -- B: cancel / boost
  "menu",        -- X: build menu
  "rotate",      -- Y: rotate / pipette
  "prev",        -- L1: hotbar previous / tab left
  "next",        -- R1: hotbar next / tab right
  "precision",   -- L2: precision cursor
  "fast",        -- R2: toggle fast flight (D65)
  "select",      -- Select: flip BUILD/TOOLS hotbar; held: debug modifier (D65)
  "pause",       -- Start
}

-- Default bindings. Gamepad defaults assume the button the device reports as
-- "a" is the one labelled A (Nintendo layout on the RG Rotate, D20); the
-- swap_face setting swaps the A/B and X/Y defaults for devices that disagree.
-- Keyboard mirrors common emulator layouts: Z/X = B/A, A/S = Y/X.
M.DEFAULTS = {
  up = { "pad:dpup", "axis:lefty-", "key:up" },
  down = { "pad:dpdown", "axis:lefty+", "key:down" },
  left = { "pad:dpleft", "axis:leftx-", "key:left" },
  right = { "pad:dpright", "axis:leftx+", "key:right" },
  confirm = { "pad:a", "key:x" },
  cancel = { "pad:b", "key:z" },
  menu = { "pad:x", "key:s" },
  rotate = { "pad:y", "key:a" },
  prev = { "pad:leftshoulder", "key:q" },
  next = { "pad:rightshoulder", "key:w" },
  -- L2/R2: SDL's triggers, or buttons 16/17 where the RG Rotate reports them (playtest #2)
  precision = { "axis:triggerleft+", "joy:btn:16", "key:1" },
  fast = { "axis:triggerright+", "joy:btn:17", "key:2" },
  select = { "pad:back", "key:rshift", "key:backspace" },
  pause = { "pad:start", "pad:guide", "key:return", "key:escape" },
}
local FACE_SWAP = { ["pad:a"] = "pad:b", ["pad:b"] = "pad:a", ["pad:x"] = "pad:y", ["pad:y"] = "pad:x" }

local AXIS_ON, AXIS_OFF = 0.5, 0.35   -- hysteresis (fraction of full travel)

--- The codes bound to `action`: the player's own, else the defaults.
function M.bindingsFor(settings, action)
  local custom = settings and settings.bindings and settings.bindings[action]
  if custom then return custom end
  local out = {}
  for i, code in ipairs(M.DEFAULTS[action] or {}) do
    out[i] = (settings and settings.swap_face and FACE_SWAP[code]) or code
  end
  return out
end

function M.new(settings)
  local self = setmetatable({}, { __index = M })
  self.settings = settings or {}
  self.held = {}        -- action -> number of sources holding it
  self.pressedNow = {}  -- action -> true for this frame only
  self.releasedNow = {}
  self.sources = {}     -- source key -> action currently held by that source
  self.axisState = {}   -- axis code -> nil / "+" / "-"
  self.axisRest = {}    -- axis code -> resting value (raw triggers often rest at -1)
  self.hatState = {}    -- hat code -> set of directions
  self.lastRaw = nil    -- last raw input, for the input-test screen
  self.capture = nil    -- rebinding: waiting for the next input
  self:rebind()
  return self
end

--- Rebuild the code -> actions map (after bindings or swap_face change).
function M:rebind()
  self:releaseAll()
  self.map = {}
  for _, a in ipairs(M.ACTIONS) do
    for _, code in ipairs(M.bindingsFor(self.settings, a)) do
      self.map[code] = self.map[code] or {}
      table.insert(self.map[code], a)
    end
  end
end

function M:_press(source, action)
  if not action or self.sources[source] then return end
  self.sources[source] = action
  local n = (self.held[action] or 0) + 1
  self.held[action] = n
  if n == 1 then self.pressedNow[action] = true end
end

function M:_release(source)
  local action = self.sources[source]
  if not action then return end
  self.sources[source] = nil
  local n = (self.held[action] or 1) - 1
  self.held[action] = n > 0 and n or nil
  if n <= 0 then self.releasedNow[action] = true end
end

--- A source code went down / up.
function M:codeDown(code)
  self.lastRaw = code
  local c = self.capture
  if c and c.ready and not code:match("^key:escape") then
    c.got = code                         -- rebinding: this input is the new binding
    return
  end
  for _, a in ipairs(self.map[code] or {}) do self:_press(code .. ">" .. a, a) end
end

function M:codeUp(code)
  for _, a in ipairs(self.map[code] or {}) do self:_release(code .. ">" .. a) end
end

--- An analog value for axis `code` (without +/-). Pressed past half-way.
function M:axis(code, value)
  local rest = self.axisRest[code] or 0
  local v = value
  if rest < -0.5 then v = (value - rest) / 2            -- rests at -1: only "+" (0..1)
  elseif rest > 0.5 then v = (value - rest) / 2 end     -- rests at +1: only "-" (-1..0)
  local cur = self.axisState[code]
  local want = cur
  if v > AXIS_ON then want = "+" elseif v < -AXIS_ON then want = "-"
  elseif math.abs(v) < AXIS_OFF then want = nil end
  if want ~= cur then
    if cur then self:codeUp(code .. cur) end
    self.axisState[code] = want
    if want then self:codeDown(code .. want) end
  end
end

--- Tell the layer where an axis rests (when a controller connects), without pressing.
function M:axisInit(code, value)
  if math.abs(value) > 0.5 then self.axisRest[code] = value > 0 and 1 or -1 end
end

local HAT = { u = true, d = true, l = true, r = true }

--- A hat moved to `dir` ("c", "u", "lu", "rd", ...).
function M:hat(code, dir)
  local now = {}
  for ch in dir:gmatch(".") do if HAT[ch] then now[ch] = true end end
  local was = self.hatState[code] or {}
  for d in pairs(was) do if not now[d] then self:codeUp(code .. ":" .. d) end end
  for d in pairs(now) do if not was[d] then self:codeDown(code .. ":" .. d) end end
  self.hatState[code] = now
end

-- Event feeders (main.lua) ------------------------------------------------------

function M:gamepadPressed(button) self:codeDown("pad:" .. button) end
function M:gamepadReleased(button) self:codeUp("pad:" .. button) end
function M:gamepadAxis(axis, value) self:axis("axis:" .. axis, value) end
function M:keyPressed(key) self:codeDown("key:" .. key) end
function M:keyReleased(key) self:codeUp("key:" .. key) end
function M:joyButton(n, down)
  if down then self:codeDown("joy:btn:" .. n) else self:codeUp("joy:btn:" .. n) end
end
function M:joyAxis(n, value) self:axis("joy:axis:" .. n, value) end
function M:joyHat(n, dir) self:hat("joy:hat:" .. n, dir) end

--- Drop everything (e.g. when the app loses focus).
function M:releaseAll()
  for source in pairs(self.sources) do self:_release(source) end
end

-- Rebinding ----------------------------------------------------------------------

--- Wait for the next input (it won't trigger any action). It's accepted once
-- everything held when capture started has been let go.
function M:startCapture() self.capture = { ready = false } end
function M:cancelCapture() self.capture = nil end

--- Returns the captured code once there is one (and ends the capture).
function M:pollCapture()
  local c = self.capture
  if not c then return nil end
  if not c.ready and next(self.sources) == nil then c.ready = true end
  if c.got then self.capture = nil; return c.got end
  return nil
end

--- Bind `code` to `action` (replacing its gamepad bindings; keyboard keys stay).
-- The code is taken away from any other action so one button does one thing.
-- Returns the actions that lost their last non-keyboard binding.
function M.bind(settings, action, code)
  settings.bindings = settings.bindings or {}
  local orphaned = {}
  for _, a in ipairs(M.ACTIONS) do
    if a ~= action then
      local list, keep, had = M.bindingsFor(settings, a), {}, false
      for _, c in ipairs(list) do if c == code then had = true else keep[#keep + 1] = c end end
      if had then
        settings.bindings[a] = keep
        local pad = false
        for _, c in ipairs(keep) do if not c:match("^key:") then pad = true end end
        if not pad then orphaned[#orphaned + 1] = a end
      end
    end
  end
  local list = { code }
  for _, c in ipairs(M.bindingsFor(settings, action)) do
    if c:match("^key:") and c ~= code then list[#list + 1] = c end
  end
  settings.bindings[action] = list
  return orphaned
end

--- Short label for a code, for menus ("A", "L2", "BUTTON 7", "HAT 1 UP"...).
local PAD_NAMES = {
  a = "A", b = "B", x = "X", y = "Y", dpup = "D-PAD UP", dpdown = "D-PAD DOWN", dpleft = "D-PAD LEFT",
  dpright = "D-PAD RIGHT", leftshoulder = "L1", rightshoulder = "R1", back = "SELECT", start = "START",
  guide = "HOME", leftstick = "L3", rightstick = "R3",
}
local AXIS_NAMES = {
  ["triggerleft+"] = "L2", ["triggerright+"] = "R2", ["leftx-"] = "STICK LEFT", ["leftx+"] = "STICK RIGHT",
  ["lefty-"] = "STICK UP", ["lefty+"] = "STICK DOWN", ["rightx-"] = "R-STICK LEFT", ["rightx+"] = "R-STICK RIGHT",
  ["righty-"] = "R-STICK UP", ["righty+"] = "R-STICK DOWN",
}
local HAT_NAMES = { u = "UP", d = "DOWN", l = "LEFT", r = "RIGHT" }
function M.label(code)
  if not code then return "-" end
  local kind, rest = code:match("^(%a+):(.+)$")
  if kind == "pad" then return PAD_NAMES[rest] or rest:upper() end
  if kind == "axis" then return AXIS_NAMES[rest] or ("AXIS " .. rest:upper()) end
  if kind == "key" then return "KEY " .. rest:upper() end
  if kind == "joy" then
    local n = rest:match("^btn:(%d+)$")
    if n then return "BUTTON " .. n end
    local a, s = rest:match("^axis:(%d+)([+-])$")
    if a then return "AXIS " .. a .. s end
    local h, d = rest:match("^hat:(%d+):(%a)$")
    if h then return "HAT " .. h .. " " .. (HAT_NAMES[d] or d) end
  end
  return code:upper()
end

-- Queries -----------------------------------------------------------------------

function M:down(action) return self.held[action] ~= nil end
function M:pressed(action) return self.pressedNow[action] == true end
function M:released(action) return self.releasedNow[action] == true end

--- D-pad as a direction vector (not normalised; diagonals are (±1, ±1)).
function M:dpad()
  local x = (self:down("right") and 1 or 0) - (self:down("left") and 1 or 0)
  local y = (self:down("down") and 1 or 0) - (self:down("up") and 1 or 0)
  return x, y
end

--- A tap/click this frame, in view pixels (menus can be tapped on the touchscreen).
function M:setTap(x, y) self.tap = { x = x, y = y } end

--- Call once at the end of every frame.
function M:endFrame()
  self.pressedNow = {}
  self.releasedNow = {}
  self.tap = nil
end

return M
