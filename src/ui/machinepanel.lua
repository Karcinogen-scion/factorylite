--- Machine panel (A on a machine with an empty hand). Pauses the game (D33).
-- Every machine shows its recipe as a ratio line ("2 PLATE → 1 SEED · 4 S", D63).
-- The Fabricator's recipe picker is the Crafting grid (src/ui/crafting.lua):
--   UP/DOWN section · LEFT/RIGHT kit · A make this kit · B close
-- Any machine: Y loads it from the Core, X takes its output to the Core (D64:
-- you start with nothing, so the first machines are fed by hand).

local Machines = require("src.sim.machines")
local Factory = require("src.sim.factory")
local Icons = require("src.ui.icons")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local R = require("data.recipes")
local ITEMS = require("data.items")
local BUILDINGS = require("data.buildings")
local Crafting = require("src.ui.crafting")
local Line = require("src.ui.recipeline")
local C = P.C

local M = {}

local STATUS = {
  working = { "WORKING", "leaf" }, starved = { "WAITING FOR INPUT", "sun" },
  blocked = { "OUTPUT BLOCKED", "red" }, nofuel = { "NO COAL IN THE CORE", "red" },
  noore = { "NO ORE UNDER IT", "red" }, idle = { "IDLE", "stone" },
  noresearch = { "NO RESEARCH QUEUED", "sun" },
}

local function itemName(id)
  local kit = id:match("^kit:(.+)$")
  if kit then return BUILDINGS[kit].name .. " KIT" end
  return ITEMS[id] and ITEMS[id].name or id
end

M.FAB_TIME = 2.0      -- seconds per kit in a Fabricator (data/recipes.lua)

--- `level` lets the Fabricator list the level's buildings.
function M.new(e, f, level)
  local m = { e = e, f = f }
  if e.type == "fabricator" and level then
    local r = Machines.recipe(e)
    local current = r and r.output:match("^kit:(.+)$")
    m.picker = Crafting.new(level, f.unlocked or {}, { fabricator = { current = current, time = M.FAB_TIME } })
  end
  return m
end

--- Fabricator recipes you can pick: kits of unresearched buildings are hidden.
function M.recipes(f)
  local out = {}
  for _, r in ipairs(R.fabricator) do
    local kit = r.output:match("^kit:(.+)$")
    local def = kit and BUILDINGS[kit]
    if not (def and def.locked and not (f.unlocked and f.unlocked[kit])) then out[#out + 1] = r end
  end
  return out
end

--- Returns "close" when done, or "research" to open the research menu (Seed Library).
function M.update(m, input, dt)
  local e = m.e
  m.msgT = math.max(0, (m.msgT or 0) - (dt or 1 / 60))
  if e.type == "seed_library" and input:pressed("confirm") then return "research" end
  if input:pressed("cancel") or input:pressed("pause") then return "close" end
  -- hand-loading (D64)
  if input:pressed("rotate") and Machines.handLoadable(e) then
    local n = Machines.loadFromCore(m.f, e)
    m.msg, m.msgT = n > 0 and ("LOADED %d FROM THE CORE"):format(n) or "NOTHING TO LOAD IN THE CORE", 1.6
    require("src.ui.menu").play(n > 0 and "kit" or "error")
    return nil
  end
  if input:pressed("menu") then
    local n = Machines.takeOutput(m.f, e)
    m.msg, m.msgT = n > 0 and ("%d SENT TO THE CORE"):format(n) or "NOTHING TO TAKE OUT", 1.6
    require("src.ui.menu").play(n > 0 and "ui_select" or "error")
    return nil
  end
  if m.picker then
    local r = Crafting.update(m.picker, m.f, input, dt or 1 / 60)
    if r and r.pick and m.picker.fab.current ~= r.pick then
      e.recipe = "kit_" .. r.pick
      m.picker.fab.current = r.pick
      -- switching recipe hands any queued inputs back to the Core
      for id, n in pairs(e.inbuf or {}) do Factory.addItem(m.f, id, n); e.inbuf[id] = 0 end
      e.progress = 0
    end
    return nil
  end
  if input:pressed("confirm") then return "close" end
end

local function header(txt, name, x, y)
  U.rect(x + 8, y - 6, txt:getWidth(name) + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, txt:getWidth(name) + 8, 9, C("leaf", 2))
  U.text(txt, name, x + 13, y - 4, P.white, C("ink", 0))
end

--- The Fabricator: what it's making (with progress), then the recipe grid.
local function drawFabricator(m, f, fonts, L)
  local e, txt = m.e, fonts.text
  local vw, vh = L.viewW, L.viewH
  local x, y, w, h = 6, 10, vw - 12, vh - 16
  U.window(x, y, w, h)
  header(txt, "FABRICATOR", x, y)
  local st = STATUS[e.status] or STATUS.idle
  U.text(txt, st[1], x + w - 6 - txt:getWidth(st[1]), y + 6, C(st[2], 1))
  local r = Machines.recipe(e)
  if r then
    U.text(txt, "MAKING " .. itemName(r.output), x + 6, y + 6, C("ink", 0))
    U.rect(x + 6, y + 16, w - 12, 4, C("ink", 0))
    U.rect(x + 7, y + 17, math.floor((w - 14) * math.min(1, e.progress / r.time)), 2, C("leaf", 3))
  end
  local hint = (m.msgT or 0) > 0 and m.msg or "Y LOAD FROM CORE  X TAKE OUT"
  U.text(txt, hint, x + 6, y + 22, (m.msgT or 0) > 0 and C("sun", 0) or C("leaf", 1))
  Crafting.draw(m.picker, f, fonts, x, y + 32, w, h - 32)
end

function M.draw(m, f, fonts, L)
  local e = m.e
  Machines.init(e)
  if m.picker then
    local n0 = C("ink", 0)
    love.graphics.setColor(n0[1], n0[2], n0[3], 0.45)
    love.graphics.rectangle("fill", 0, 0, L.viewW, L.viewH)
    return drawFabricator(m, f, fonts, L)
  end
  local txt, mini = fonts.text, fonts.mini
  local vw, vh = L.viewW, L.viewH
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.45)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  local w, h = math.min(200, vw - 16), 104
  local x, y = math.floor((vw - w) / 2), math.floor((vh - h) / 2)
  U.window(x, y, w, h)
  local name = BUILDINGS[e.type].name
  U.rect(x + 8, y - 6, txt:getWidth(name) + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, txt:getWidth(name) + 8, 9, C("leaf", 2))
  U.text(txt, name, x + 13, y - 4, P.white, C("ink", 0))
  local st = STATUS[e.status] or STATUS.idle
  U.text(txt, st[1], x + 8, y + 8, C(st[2], st[2] == "stone" and 1 or 1))

  local ry = y + 22
  if e.type == "burner_drill" then
    U.text(txt, "MINES THE ORE UNDER IT", x + 8, ry, C("ink", 2))
    U.text(txt, (Line.line({}, "iron_ore", 1, R.burner_drill.mine.time):gsub("IRON ORE", "ORE")), x + 8, ry + 11, C("ink", 0))
  elseif e.type == "harvester" then
    U.text(txt, "PICKS RIPE PLANTS WITHIN 2 TILES,", x + 8, ry, C("ink", 0))
    U.text(txt, "REPLANTS ONE SEED, SPITS THE REST.", x + 8, ry + 10, C("ink", 2))
    U.text(txt, "1 RIPE PLANT → 2 SEED · 1 S", x + 8, ry + 21, C("ink", 0))
  elseif e.type == "lamp" or e.type == "pebble_thrower" then
    U.text(txt, BUILDINGS[e.type].desc or "", x + 8, ry, C("ink", 2))
  elseif e.type == "seed_library" then
    local Research = require("src.sim.research")
    local r = f.research
    Icons.item("pip_seed", x + 8, ry)
    U.text(txt, ("SEEDS %d/%d"):format(e.inbuf.pip_seed or 0, Machines.LIBRARY_CAP), x + 19, ry, C("ink", 0))
    local line = "1 SEED → RESEARCH · " .. math.floor(Research.SEED_TIME) .. " S"
    U.text(txt, line, x + w - 8 - txt:getWidth(line), ry, C("ink", 2))
    local cur = r and Research.current(r)
    if cur then
      local def = Research.def(cur)
      U.text(txt, "STUDYING FOR " .. def.name, x + 8, ry + 11, C("ink", 2))
      -- this seed, then the tech
      U.rect(x + 8, ry + 22, w - 16, 5, C("ink", 0))
      U.rect(x + 9, ry + 23, math.floor((w - 18) * math.min(1, e.progress / Research.SEED_TIME)), 3, C("sun", 2))
      U.rect(x + 8, ry + 29, w - 16, 5, C("ink", 0))
      U.rect(x + 9, ry + 30, math.floor((w - 18) * Research.fraction(r, cur)), 3, C("leaf", 3))
    else
      U.text(txt, "QUEUE A TECH IN RESEARCH", x + 8, ry + 11, C("ink", 2))
    end
  else
    local r = Machines.recipe(e)
    local label = Line.line(r.inputs, r.output, 1, r.time)
    if e.type == "greenhouse" then label = label .. " (" .. math.floor(r.time * 2) .. " S AT NIGHT)" end
    U.text(txt, label, x + 8, ry, C("ink", 0))
    -- inputs: have / need
    local ix = x + 8
    for id, need in pairs(r.inputs) do
      Icons.item(id, ix, ry + 11)
      local s = ("%d/%d"):format(e.inbuf[id] or 0, need)
      love.graphics.setFont(mini)
      love.graphics.setColor((e.inbuf[id] or 0) >= need and C("leaf", 1) or C("ink", 2))
      love.graphics.print(s, ix + 10, ry + 13)
      ix = ix + 14 + mini:getWidth(s) + 6
    end
    -- progress
    U.rect(x + 8, ry + 24, w - 16, 5, C("ink", 0))
    U.rect(x + 9, ry + 25, math.floor((w - 18) * math.min(1, e.progress / r.time)), 3, C("leaf", 3))
  end
  -- fuel
  if BUILDINGS[e.type].smog then
    Icons.item("coal", x + 8, y + h - 30)
    U.text(txt, ("FUEL %ds  CORE COAL %d"):format(math.max(0, math.floor(e.fuel)), Factory.count(f, "coal")),
           x + 20, y + h - 30, C("ink", 2))
  end
  local hint = e.type == "seed_library" and "A RESEARCH  B CLOSE" or "B CLOSE"
  local hand = {}
  if Machines.handLoadable(e) then hand[#hand + 1] = "Y LOAD" end
  if next(e.outbuf) then
    local any = false
    for _, n in pairs(e.outbuf) do if n > 0 then any = true end end
    if any then hand[#hand + 1] = "X TAKE OUT" end
  end
  if #hand > 0 then hint = table.concat(hand, "  ") .. "  " .. hint end
  if (m.msgT or 0) > 0 then hint = m.msg end
  U.text(txt, hint, x + 8, y + h - 14, (m.msgT or 0) > 0 and C("sun", 0) or C("leaf", 1))
end

return M
