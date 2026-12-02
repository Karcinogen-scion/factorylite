--- The chest menu (A on a chest with an empty hand). Pauses the game (D33).
-- Playtest #7 (D107): tabs like the player menu, L1/R1 to switch.
--   Contents  what's inside: up/down a stack, A sends it to the Core, Y sends all.
--   Put in    what the Core holds: up/down an item, left/right how many
--             (1, 10, 50, All), A puts them in.
-- A machine pulls what it needs from a chest touching its back, the same as from
-- a belt (src/sim/machines.lua), so a chest behind a Pebble Thrower keeps it stocked.

local Factory = require("src.sim.factory")
local Belts = require("src.sim.belts")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local TabFrame = require("src.ui.tabframe")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local ITEMS = require("data.items")
local BUILDINGS = require("data.buildings")
local C = P.C

local M = {}

M.TABS = { "Contents", "Put in" }
M.AMOUNTS = { 1, 10, 50, "All" }
M.ROW = 22
M.lastTab = 1

function M.new(e, f)
  e.store = e.store or {}
  return { e = e, f = f, tab = M.lastTab, hold = {}, list = { sel = 1 }, core = { sel = 1 }, amt = 2 }
end

local function itemName(id)
  local kit = id:match("^kit:(.+)$")
  if kit then return BUILDINGS[kit].name end
  return ITEMS[id] and ITEMS[id].name or (id:gsub("_", " "):gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end))
end

--- Stacks in the chest, sorted by name.
function M.stacks(e)
  local out = {}
  for id, n in pairs(e.store or {}) do if n > 0 then out[#out + 1] = id end end
  table.sort(out, function(a, b) return itemName(a) < itemName(b) end)
  return out
end

--- What the Core holds that could go in a chest (items, not kits), sorted by name.
function M.coreItems(f)
  local out = {}
  for id, n in pairs(f.items or {}) do if n > 0 and ITEMS[id] then out[#out + 1] = id end end
  table.sort(out, function(a, b) return itemName(a) < itemName(b) end)
  return out
end

function M.total(e)
  local n = 0
  for _, c in pairs(e.store or {}) do n = n + c end
  return n
end

--- Move all of `id` from the chest to the Core. Returns how many moved.
function M.takeOut(f, e, id)
  local n = (e.store and e.store[id]) or 0
  for _ = 1, n do Factory.receive(f, id, true) end         -- (by hand: may go over the cap, D112)
  if e.store then e.store[id] = nil end
  return n
end

--- Move up to `n` `id` from the Core into the chest (nil: as many as fit). Returns how many.
function M.putIn(f, e, id, n)
  local k = math.max(0, math.min(n or math.huge, Belts.CHEST_CAP - M.total(e), Factory.count(f, id)))
  if k > 0 then
    Factory.takeItem(f, id, k)
    e.store = e.store or {}
    e.store[id] = (e.store[id] or 0) + k
  end
  return k
end

local function say(m, text, sound)
  m.msg, m.msgT = text, 1.6
  if sound then Menu.play(sound) end
end

local function move(m, l, n, input, dt)
  if n == 0 then return end
  if Menu.repeating(m, input, "up", dt) then l.sel = (l.sel - 2) % n + 1; Menu.play("ui_move") end
  if Menu.repeating(m, input, "down", dt) then l.sel = l.sel % n + 1; Menu.play("ui_move") end
  l.sel = math.max(1, math.min(l.sel, n))
end

--- Returns "close" when done.
function M.update(m, input, dt)
  dt = dt or 1 / 60
  m.dt = dt
  m.msgT = math.max(0, (m.msgT or 0) - dt)
  if m.msgT <= 0 then m.msg = nil end
  if input:pressed("cancel") or input:pressed("pause") then Menu.play("ui_back"); return "close" end
  if TabFrame.update(m, input, #M.TABS) then M.lastTab = m.tab; return nil end
  if m.tab == 1 then
    local list = M.stacks(m.e)
    if #list == 0 then
      if input:pressed("confirm") then Menu.play("ui_back"); return "close" end
      return nil
    end
    move(m, m.list, #list, input, dt)
    local hit = TabFrame.tapped(m.list, input)
    if hit then m.list.sel = hit end
    if input:pressed("confirm") or hit then
      local n = M.takeOut(m.f, m.e, list[m.list.sel])
      say(m, ("%d sent to the Core"):format(n), "ui_select")
    elseif input:pressed("rotate") then
      local n = 0
      for _, id in ipairs(list) do n = n + M.takeOut(m.f, m.e, id) end
      say(m, ("All %d sent to the Core"):format(n), "kit")
    end
  else
    local list = M.coreItems(m.f)
    if #list == 0 then return nil end
    move(m, m.core, #list, input, dt)
    local hit = TabFrame.tapped(m.core, input)
    if hit then m.core.sel = hit end
    local lr = (input:pressed("right") and 1 or 0) - (input:pressed("left") and 1 or 0)
    if lr ~= 0 then m.amt = (m.amt - 1 + lr) % #M.AMOUNTS + 1; Menu.play("ui_move") end
    if input:pressed("confirm") or hit then
      local id = list[m.core.sel]
      local a = M.AMOUNTS[m.amt]
      local n = M.putIn(m.f, m.e, id, a ~= "All" and a or nil)
      if n > 0 then say(m, ("Put in %d %s"):format(n, itemName(id)), "kit")
      else say(m, "The chest is full", "error") end
    end
  end
  return nil
end

function M.draw(m, fonts, L)
  local txt = fonts.text
  local vw, vh = L.viewW, L.viewH                -- (the caller dims the game)
  local cap = ("%d / %d"):format(M.total(m.e), Belts.CHEST_CAP)
  local full = M.total(m.e) >= Belts.CHEST_CAP
  local x, y, w, h = TabFrame.draw(m, fonts, vw, vh, M.TABS, "Chest", "chest", cap, full and "red" or "stone")
  if m.tab == 1 then
    local list = M.stacks(m.e)
    if #list == 0 then
      U.text(txt, "Empty.", x + 8, y + 8, C("ink", 1))
      U.text(txt, "Belt things in, or use the Put in tab.", x + 8, y + 18, C("ink", 2))
      TabFrame.hint(fonts, "L/R tabs  B close", x, y, w, h, m.msg)
      return
    end
    TabFrame.rows(m.list, #list, M.ROW, x + 2, y + 4, w - 4, y + h - 16, m.dt, function(i, ry)
      local id, on = list[i], i == m.list.sel
      U.rect(x + 4, ry, w - 8, M.ROW - 2, on and C("leaf", 4) or C("cream", 1))
      Icons.item(id, x + 8, ry + 2, 2)
      U.text(txt, itemName(id), x + 28, ry + 6, C("ink", 0))
      local s = tostring(m.e.store[id])
      U.text(txt, s, x + w - 10 - txt:getWidth(s), ry + 6, C("ink", 0))
    end)
    TabFrame.hint(fonts, "A to Core  Y all to Core  B close", x, y, w, h, m.msg)
  else
    local list = M.coreItems(m.f)
    if #list == 0 then
      U.text(txt, "The Core is empty.", x + 8, y + 8, C("ink", 1))
      TabFrame.hint(fonts, "L/R tabs  B close", x, y, w, h, m.msg)
      return
    end
    TabFrame.rows(m.core, #list, M.ROW, x + 2, y + 4, w - 4, y + h - 16, m.dt, function(i, ry)
      local id, on = list[i], i == m.core.sel
      U.rect(x + 4, ry, w - 8, M.ROW - 2, on and C("leaf", 4) or C("cream", 1))
      Icons.item(id, x + 8, ry + 2, 2)
      U.text(txt, itemName(id), x + 28, ry + 1, C("ink", 0))
      U.text(txt, ("Core %d · chest %d"):format(Factory.count(m.f, id), m.e.store[id] or 0), x + 28, ry + 10, C("ink", 2))
      if on then TabFrame.stepper(txt, x + w - 8, ry + 6, tostring(M.AMOUNTS[m.amt]), true) end
    end)
    TabFrame.hint(fonts, "Left/right how many  A put in", x, y, w, h, m.msg)
  end
end

return M
