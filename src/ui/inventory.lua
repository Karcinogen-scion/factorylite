--- Inventory (Start → Inventory): everything in the Core. Pauses the game (D33).
--   Left: items (ore, plates, seeds...). Right: building kits, and what's being
--   hand-crafted. B / Start close.

local Factory = require("src.sim.factory")
local BuildR = require("src.render.buildings")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local ITEMS = require("data.items")
local BUILDINGS = require("data.buildings")
local C = P.C

local M = {}

-- a stable order for items (anything else the Core holds is listed after)
local ITEM_ORDER = { "iron_ore", "iron_plate", "coal", "stone", "pip_seed", "copper_ore" }
local KIT_ORDER = { "conveyor", "junction", "chest", "burner_drill", "stone_furnace", "fabricator",
                    "seed_library", "lamp", "bramble_hedge", "pebble_thrower" }

function M.new(f) return { f = f } end

--- Returns "close" when done.
function M.update(m, input)
  if input:pressed("cancel") or input:pressed("pause") or input:pressed("confirm") or input.tap then
    Menu.play("ui_back")
    return "close"
  end
end

local function ordered(order, have)
  local out, seen = {}, {}
  for _, id in ipairs(order) do
    if (have[id] or 0) > 0 then out[#out + 1] = id end
    seen[id] = true
  end
  local rest = {}
  for id, n in pairs(have) do if n > 0 and not seen[id] then rest[#rest + 1] = id end end
  table.sort(rest)
  for _, id in ipairs(rest) do out[#out + 1] = id end
  return out
end

function M.draw(m, fonts, L)
  local f = m.f
  local vw, vh = L.viewW, L.viewH
  local txt, mini = fonts.text, fonts.mini
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.55)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  local w, h = math.min(228, vw - 12), math.min(190, vh - 30)
  local x, y = math.floor((vw - w) / 2), math.floor((vh - h) / 2)
  U.window(x, y, w, h)
  local title = "INVENTORY"
  local tw = txt:getWidth(title)
  U.rect(x + 8, y - 6, tw + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, tw + 8, 9, C("leaf", 2))
  U.text(txt, title, x + 13, y - 4, P.white, C("ink", 0))

  local colW = math.floor((w - 12) / 2)
  -- items
  U.text(txt, "IN THE CORE", x + 6, y + 8, C("leaf", 1))
  local items = ordered(ITEM_ORDER, f.items)
  local ry = y + 19
  if #items == 0 then U.text(txt, "NOTHING YET", x + 6, ry, C("ink", 2)) end
  for _, id in ipairs(items) do
    if ry > y + h - 12 then break end
    Icons.item(id, x + 6, ry)
    local name = ITEMS[id] and ITEMS[id].name or id:upper()
    U.text(txt, name, x + 17, ry, C("ink", 0))
    local s = tostring(f.items[id])
    U.text(txt, s, x + 6 + colW - 4 - txt:getWidth(s), ry, C("ink", 0))
    ry = ry + 11
  end
  -- kits
  local kx = x + 6 + colW + 4
  U.rect(kx - 4, y + 8, 1, h - 16, C("cream", 1))
  U.text(txt, "KITS", kx, y + 8, C("leaf", 1))
  local kits = ordered(KIT_ORDER, f.kits)
  ry = y + 19
  if #kits == 0 then U.text(txt, "NO KITS", kx, ry, C("ink", 2)) end
  for _, id in ipairs(kits) do
    if ry > y + h - 12 then break end
    local img, q = BuildR.quad(id == "conveyor" and "conveyor_1_straight_0" or (id .. "_0"))
    if q then
      local _, _, qw = q:getViewport()
      local sc = 9 / qw
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, q, kx, ry - 1, 0, sc, sc)
    end
    local name = BUILDINGS[id].name
    if txt:getWidth(name) > colW - 30 then name = name:sub(1, 11) .. "." end
    U.text(txt, name, kx + 11, ry, C("ink", 0))
    local s = tostring(Factory.kitCount(f, id))
    U.text(txt, s, x + w - 6 - txt:getWidth(s), ry, C("ink", 0))
    ry = ry + 11
  end
  -- hand-craft queue
  if #f.queue > 0 then
    local s = ("CRAFTING %d: %s"):format(#f.queue, BUILDINGS[f.queue[1]].name)
    U.text(txt, s, x + 6, y + h - 22, C("sun", 0))
  end
  love.graphics.setFont(mini)
  U.text(txt, "B CLOSE", x + w - 6 - txt:getWidth("B CLOSE"), y + h - 11, C("leaf", 1))
end

return M
