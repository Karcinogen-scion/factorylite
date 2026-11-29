--- Player menu → Inventory tab: what the Core holds, at a glance.
--   RAW MATERIALS   item icons with counts
--   BUILDING KITS   building icons with counts (and anything being hand-crafted)
--   RESEARCH        the current research's progress bar, and what's queued next

local Factory = require("src.sim.factory")
local Research = require("src.sim.research")
local BuildR = require("src.render.buildings")
local Icons = require("src.ui.icons")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local BUILDINGS = require("data.buildings")
local C = P.C

local M = {}

-- a stable order (anything else the Core holds is listed after)
local ITEM_ORDER = { "iron_ore", "iron_plate", "coal", "stone", "pip_seed", "copper_ore", "copper_plate", "gear",
                     "salt_rock" }
local KIT_ORDER = { "conveyor", "junction", "chest", "lamp", "burner_drill", "stone_furnace", "fabricator",
                    "seed_library", "greenhouse", "water_pump", "pipe", "pipe_ug", "irrigator", "harvester",
                    "bramble_hedge", "pebble_thrower" }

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

local function header(fonts, text, x, y, w)
  U.text(fonts.text, text, x, y, C("leaf", 1))
  U.rect(x + fonts.text:getWidth(text) + 4, y + 4, w - fonts.text:getWidth(text) - 8, 1, C("cream", 1))
end

--- A grid of icon + count cells. Returns the height used.
local function grid(fonts, list, x, y, w, drawIcon, count)
  local cellW, cellH = 44, 13
  local cols = math.max(1, math.floor(w / cellW))
  for i, id in ipairs(list) do
    local cx = x + ((i - 1) % cols) * cellW
    local cy = y + math.floor((i - 1) / cols) * cellH
    drawIcon(id, cx, cy)
    U.text(fonts.text, tostring(count(id)), cx + 13, cy + 1, C("ink", 0))
  end
  return math.max(1, math.ceil(#list / cols)) * cellH
end

function M.draw(f, research, fonts, x, y, w, h)
  local txt = fonts.text
  local yy = y + 2
  -- raw materials
  header(fonts, "RAW MATERIALS", x + 4, yy, w - 4)
  yy = yy + 12
  local items = ordered(ITEM_ORDER, f.items)
  if #items == 0 then U.text(txt, "NOTHING YET", x + 6, yy, C("ink", 2)); yy = yy + 13
  else
    yy = yy + grid(fonts, items, x + 6, yy, w - 10, function(id, cx, cy) Icons.item(id, cx + 1, cy + 1) end,
                   function(id) return Factory.count(f, id) end)
  end
  -- water in the Core's pipes (what the Water tool uses, D63)
  local net = require("src.sim.water").coreNet(f)
  if net then
    U.text(txt, ("WATER IN THE CORE'S PIPES  %d / %d"):format(math.floor(net.amount), net.cap), x + 6, yy, C("water", 2))
    yy = yy + 11
  end
  -- building kits
  yy = yy + 4
  header(fonts, "BUILDING KITS", x + 4, yy, w - 4)
  yy = yy + 12
  local kits = ordered(KIT_ORDER, f.kits)
  if #kits == 0 then U.text(txt, "NO KITS", x + 6, yy, C("ink", 2)); yy = yy + 13
  else
    yy = yy + grid(fonts, kits, x + 6, yy, w - 10, function(id, cx, cy)
      local img, q = BuildR.quad(id == "conveyor" and "conveyor_1_straight_0" or (id .. "_0"))
      if q then
        local _, _, qw = q:getViewport()
        local sc = 11 / qw
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, q, cx, cy, 0, sc, sc)
      end
    end, function(id) return Factory.kitCount(f, id) end)
  end
  if #f.queue > 0 then
    U.text(txt, ("CRAFTING %d: %s"):format(#f.queue, BUILDINGS[f.queue[1]].name), x + 6, yy + 1, C("sun", 0))
    yy = yy + 12
  end
  -- research progress
  yy = yy + 4
  header(fonts, "RESEARCH", x + 4, yy, w - 4)
  yy = yy + 12
  local cur = Research.current(research)
  if not cur then
    U.text(txt, "NOTHING QUEUED (L1: RESEARCH TAB)", x + 6, yy, C("ink", 2))
    return
  end
  local def = Research.def(cur)
  require("src.ui.research").icon(cur, x + 6, yy - 2)
  U.text(txt, def.name, x + 26, yy, C("ink", 0))
  local s = ("%d / %d"):format(research.progress[cur] or 0, def.cost)
  U.text(txt, s, x + w - 6 - txt:getWidth(s), yy, C("ink", 0))
  local bx, bw = x + 26, w - 32
  U.rect(bx, yy + 10, bw, 6, C("ink", 0))
  U.rect(bx + 1, yy + 11, math.floor((bw - 2) * Research.fraction(research, cur)), 4, C("leaf", 3))
  if #research.queue > 1 then
    local nx = x + 26
    U.text(txt, "NEXT:", nx, yy + 20, C("ink", 2))
    nx = nx + txt:getWidth("NEXT:") + 4
    for i = 2, math.min(#research.queue, 5) do
      require("src.ui.research").icon(research.queue[i], nx, yy + 16)
      nx = nx + 18
    end
  end
end

return M
