--- Vertical list menu with D-pad navigation and key repeat.
-- Item fields:
--   label   string or function() -> string
--   value   optional function() -> string (shown right-aligned, with < > when `change` exists)
--   action  optional function()       A pressed
--   change  optional function(dir)    left/right pressed (dir = -1 or 1)
--   enabled optional function() -> bool
--   sub     optional function() -> string  (second line, small)

local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local Menu = {}
Menu.__index = Menu

local REPEAT_DELAY, REPEAT_RATE = 0.3, 0.08

function Menu.new(items)
  return setmetatable({ items = items, sel = 1, hold = {} }, Menu)
end

local function isEnabled(it) return not it.enabled or it.enabled() end

--- Edge + auto-repeat for an action. Returns true on the press and on repeats.
local function repeating(m, input, action, dt)
  if input:pressed(action) then m.hold[action] = REPEAT_DELAY; return true end
  if input:down(action) and m.hold[action] then
    m.hold[action] = m.hold[action] - dt
    if m.hold[action] <= 0 then m.hold[action] = REPEAT_RATE; return true end
  else
    m.hold[action] = nil
  end
  return false
end
Menu.repeating = repeating

function Menu:move(dir)
  local n = #self.items
  for _ = 1, n do
    self.sel = (self.sel - 1 + dir) % n + 1
    if isEnabled(self.items[self.sel]) then return end
  end
end

local function sound(name) if Menu.sound then Menu.sound(name) end end
Menu.play = sound

function Menu:update(input, dt)
  -- touchscreen: tap a row to pick it (and press it)
  local tap = input.tap
  if tap and self.rects then
    for i, r in ipairs(self.rects) do
      if tap.x >= r[1] and tap.x < r[1] + r[3] and tap.y >= r[2] and tap.y < r[2] + r[4] then
        local it = self.items[i]
        if isEnabled(it) then
          self.sel = i
          sound("ui_select")
          if it.action then it.action() elseif it.change then it.change(1) end
        end
        return
      end
    end
  end
  if repeating(self, input, "up", dt) then self:move(-1); sound("ui_move") end
  if repeating(self, input, "down", dt) then self:move(1); sound("ui_move") end
  local it = self.items[self.sel]
  if not it or not isEnabled(it) then return end
  if it.change then
    if repeating(self, input, "left", dt) then it.change(-1); sound("ui_move") end
    if repeating(self, input, "right", dt) then it.change(1); sound("ui_move") end
  end
  if input:pressed("confirm") and it.action then sound("ui_select"); it.action() end
end

local function str(v) if type(v) == "function" then return v() end return v end

--- Height in pixels the menu needs.
function Menu:height()
  local h = 0
  for _, it in ipairs(self.items) do h = h + (it.sub and 20 or 11) end
  return h
end

function Menu:draw(fonts, x, y, w)
  local f = fonts.text
  self.rects = {}
  for i, it in ipairs(self.items) do
    local h = it.sub and 20 or 11
    self.rects[i] = { x, y - 2, w, h }
    local on = i == self.sel
    local enabled = isEnabled(it)
    if on then
      U.rect(x, y - 2, w, h, C("leaf", 4))
      U.rect(x, y - 2, w, 1, C("leaf", 5))
      U.text(f, ">", x + 3, y, C("leaf", 1))
    end
    local col = enabled and C("ink", 0) or C("cream", 0)
    U.text(f, str(it.label), x + 11, y, col)
    if it.value then
      local v = str(it.value)
      if it.change and on then v = "< " .. v .. " >" end
      U.text(f, v, x + w - 4 - f:getWidth(v), y, enabled and C("leaf", 1) or C("cream", 0))
    end
    if it.sub then U.text(f, str(it.sub), x + 11, y + 9, C("leaf", 1)) end
    y = y + h
  end
end

return Menu
