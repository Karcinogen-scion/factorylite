--- Chest panel (A on a chest with an empty hand). Pauses the game (D33).
--   UP/DOWN: pick a stack · A: send it to the Core · Y: send everything · B: close

local Factory = require("src.sim.factory")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local ITEMS = require("data.items")
local BUILDINGS = require("data.buildings")
local C = P.C

local M = {}

function M.new(e, f) return { e = e, f = f, sel = 1, hold = {} } end

local function itemName(id)
  local kit = id:match("^kit:(.+)$")
  if kit then return BUILDINGS[kit].name .. " KIT" end
  return ITEMS[id] and ITEMS[id].name or id:upper()
end

--- Stacks in the chest, sorted by name.
function M.stacks(e)
  local out = {}
  for id, n in pairs(e.store or {}) do if n > 0 then out[#out + 1] = id end end
  table.sort(out, function(a, b) return itemName(a) < itemName(b) end)
  return out
end

--- Move all of `id` from the chest to the Core. Returns how many moved.
function M.takeOut(f, e, id)
  local n = (e.store and e.store[id]) or 0
  for _ = 1, n do Factory.receive(f, id) end
  if e.store then e.store[id] = nil end
  return n
end

--- Returns "close" when done.
function M.update(m, input, dt)
  if input:pressed("cancel") or input:pressed("pause") then Menu.play("ui_back"); return "close" end
  local list = M.stacks(m.e)
  if #list > 0 then
    if Menu.repeating(m, input, "up", dt) then m.sel = (m.sel - 2) % #list + 1; Menu.play("ui_move") end
    if Menu.repeating(m, input, "down", dt) then m.sel = m.sel % #list + 1; Menu.play("ui_move") end
    m.sel = math.max(1, math.min(m.sel, #list))
    if input.tap and m.rects then
      for i, r in ipairs(m.rects) do
        if input.tap.x >= r[1] and input.tap.x < r[1] + r[3] and input.tap.y >= r[2] and input.tap.y < r[2] + r[4] then
          m.sel = i
          M.takeOut(m.f, m.e, list[i]); Menu.play("ui_select")
          return nil
        end
      end
    end
    if input:pressed("confirm") then
      local n = M.takeOut(m.f, m.e, list[m.sel])
      m.msg = ("%d SENT TO THE CORE"):format(n)
      Menu.play("ui_select")
    elseif input:pressed("rotate") then
      local n = 0
      for _, id in ipairs(list) do n = n + M.takeOut(m.f, m.e, id) end
      m.msg = ("ALL %d SENT TO THE CORE"):format(n)
      Menu.play("kit")
    end
  elseif input:pressed("confirm") then
    return "close"
  end
  return nil
end

function M.draw(m, fonts, L)
  local txt = fonts.text
  local vw, vh = L.viewW, L.viewH
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.45)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  local list = M.stacks(m.e)
  local rows = math.max(1, math.min(#list, 8))
  local w, h = math.min(196, vw - 16), 46 + rows * 11
  local x, y = math.floor((vw - w) / 2), math.floor((vh - h) / 2)
  U.window(x, y, w, h)
  local title = "CHEST"
  U.rect(x + 8, y - 6, txt:getWidth(title) + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, txt:getWidth(title) + 8, 9, C("leaf", 2))
  U.text(txt, title, x + 13, y - 4, P.white, C("ink", 0))
  local total = 0
  for _, id in ipairs(list) do total = total + m.e.store[id] end
  local cap = ("%d / %d"):format(total, require("src.sim.belts").CHEST_CAP)
  U.text(txt, cap, x + w - 8 - txt:getWidth(cap), y + 6, C("ink", 2))
  m.rects = {}
  local ry = y + 18
  if #list == 0 then U.text(txt, "EMPTY", x + 8, ry, C("ink", 2)) end
  for i = 1, math.min(#list, 8) do
    local id = list[i]
    local on = i == m.sel
    if on then U.rect(x + 3, ry - 2, w - 6, 11, C("leaf", 4)) end
    Icons.item(id, x + 8, ry)
    U.text(txt, itemName(id), x + 20, ry, C("ink", 0))
    local s = tostring(m.e.store[id])
    U.text(txt, s, x + w - 8 - txt:getWidth(s), ry, C("ink", 0))
    m.rects[i] = { x + 3, ry - 2, w - 6, 11 }
    ry = ry + 11
  end
  local hint = m.msg or (#list > 0 and "A TO CORE  Y ALL  B CLOSE" or "B CLOSE")
  U.text(txt, hint, x + 8, y + h - 13, m.msg and C("sun", 0) or C("leaf", 1))
end

return M
