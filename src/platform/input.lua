--- Input action layer.
--
-- Game code only ever asks about *actions* ("confirm", "fly_left", ...), never
-- raw buttons. Gamepad, keyboard and (later) touch all feed the same actions.
--
-- No love.* calls at load time: events are pushed in by main.lua, which keeps
-- this module testable headless.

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
  "deconstruct", -- R2: deconstruct / fire
  "map",         -- Select
  "pause",       -- Start
}

-- SDL gamepad button names -> actions. Default assumes the button the device
-- reports as "a" is the one labelled A (Nintendo layout on the RG Rotate, D20).
-- The "swap_face" setting swaps A<->B and X<->Y for devices that disagree.
local GAMEPAD = {
  dpup = "up", dpdown = "down", dpleft = "left", dpright = "right",
  a = "confirm", b = "cancel", x = "menu", y = "rotate",
  leftshoulder = "prev", rightshoulder = "next",
  back = "map", start = "pause", guide = "pause",
}
local FACE_SWAP = { confirm = "cancel", cancel = "confirm", menu = "rotate", rotate = "menu" }

-- Triggers arrive as analog axes on SDL gamepads.
local TRIGGERS = { triggerleft = "precision", triggerright = "deconstruct" }
local TRIGGER_ON, TRIGGER_OFF = 0.5, 0.35   -- hysteresis

-- Keyboard (desktop). Mirrors common emulator layouts: Z/X = B/A, A/S = Y/X.
local KEYS = {
  up = "up", down = "down", left = "left", right = "right",
  x = "confirm", z = "cancel", s = "menu", a = "rotate",
  q = "prev", w = "next", ["1"] = "precision", ["2"] = "deconstruct",
  rshift = "map", backspace = "map", ["return"] = "pause", escape = "pause",
}

-- Left analog stick (desktop gamepads only; the Rotate has none) -> D-pad.
local STICK_ON, STICK_OFF = 0.5, 0.3

function M.new(settings)
  local self = setmetatable({}, { __index = M })
  self.settings = settings or {}
  self.held = {}        -- action -> number of sources holding it
  self.pressedNow = {}  -- action -> true for this frame only
  self.releasedNow = {}
  self.sources = {}     -- "src:id" -> action currently held by that source
  self.axisState = {}
  self.lastRaw = nil    -- last raw event, for the input-test screen
  return self
end

function M:_mapFace(action)
  if action and self.settings.swap_face and FACE_SWAP[action] then
    return FACE_SWAP[action]
  end
  return action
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

-- Event feeders ---------------------------------------------------------------

function M:gamepadPressed(button)
  self.lastRaw = "PAD " .. button
  self:_press("pad:" .. button, self:_mapFace(GAMEPAD[button]))
end

function M:gamepadReleased(button)
  self:_release("pad:" .. button)
end

function M:gamepadAxis(axis, value)
  local trig = TRIGGERS[axis]
  if trig then
    local was = self.axisState[axis]
    if not was and value > TRIGGER_ON then
      self.axisState[axis] = true
      self.lastRaw = "PAD " .. axis
      self:_press("axis:" .. axis, trig)
    elseif was and value < TRIGGER_OFF then
      self.axisState[axis] = false
      self:_release("axis:" .. axis)
    end
    return
  end
  if axis == "leftx" or axis == "lefty" then
    local neg, pos = (axis == "leftx") and "left" or "up", (axis == "leftx") and "right" or "down"
    local key = "stick:" .. axis
    local cur = self.axisState[key]  -- nil, "neg" or "pos"
    local want = cur
    if value < -STICK_ON then want = "neg" elseif value > STICK_ON then want = "pos"
    elseif math.abs(value) < STICK_OFF then want = nil end
    if want ~= cur then
      if cur then self:_release(key) end
      if want then self:_press(key, want == "neg" and neg or pos) end
      self.axisState[key] = want
    end
  end
end

function M:keyPressed(key)
  self.lastRaw = "KEY " .. key
  self:_press("key:" .. key, self:_mapFace(KEYS[key]))
end

function M:keyReleased(key)
  self:_release("key:" .. key)
end

--- Drop everything (e.g. when the app loses focus).
function M:releaseAll()
  for source in pairs(self.sources) do self:_release(source) end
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

--- Call once at the end of every frame.
function M:endFrame()
  self.pressedNow = {}
  self.releasedNow = {}
end

return M
