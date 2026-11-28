--- Machine panel (A on a machine with an empty hand). Pauses the game (D33).
--   LEFT/RIGHT: change recipe (Fabricator)   B / A: close

local Machines = require("src.sim.machines")
local Factory = require("src.sim.factory")
local Icons = require("src.ui.icons")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local R = require("data.recipes")
local ITEMS = require("data.items")
local BUILDINGS = require("data.buildings")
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

function M.new(e, f) return { e = e, f = f } end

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
function M.update(m, input)
  local e = m.e
  if e.type == "seed_library" and input:pressed("confirm") then return "research" end
  if input:pressed("cancel") or input:pressed("confirm") then return "close" end
  if e.type == "fabricator" then
    local list = M.recipes(m.f)
    local idx = 1
    for i, r in ipairs(list) do if r.id == (e.recipe or "pip_seed") then idx = i end end
    local dir = (input:pressed("right") and 1 or 0) - (input:pressed("left") and 1 or 0)
    if dir ~= 0 then
      idx = (idx - 1 + dir) % #list + 1
      e.recipe = list[idx].id
      -- switching recipe hands any queued inputs back to the Core
      for id, n in pairs(e.inbuf or {}) do Factory.addItem(m.f, id, n); e.inbuf[id] = 0 end
      e.progress = 0
    end
  end
end

function M.draw(m, f, fonts, L)
  local e = m.e
  Machines.init(e)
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
  elseif e.type == "harvester" then
    U.text(txt, "PICKS RIPE PLANTS WITHIN 2 TILES,", x + 8, ry, C("ink", 0))
    U.text(txt, "REPLANTS ONE SEED, SPITS THE REST.", x + 8, ry + 10, C("ink", 2))
  elseif e.type == "lamp" or e.type == "pebble_thrower" then
    U.text(txt, BUILDINGS[e.type].desc or "", x + 8, ry, C("ink", 2))
  elseif e.type == "seed_library" then
    local Research = require("src.sim.research")
    local r = f.research
    Icons.item("pip_seed", x + 8, ry)
    U.text(txt, ("SEEDS %d/%d"):format(e.inbuf.pip_seed or 0, Machines.LIBRARY_CAP), x + 19, ry, C("ink", 0))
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
    local label = "MAKES " .. itemName(r.output)
    if e.type == "fabricator" then label = "< " .. label .. " >" end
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
  local hint = e.type == "fabricator" and "L/R RECIPE  B CLOSE"
               or e.type == "seed_library" and "A RESEARCH  B CLOSE" or "B CLOSE"
  U.text(txt, hint, x + 8, y + h - 14, C("leaf", 1))
end

return M
