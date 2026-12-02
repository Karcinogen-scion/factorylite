--- The building menu (A on a machine with an empty hand). Pauses the game (D33).
-- Playtest #7 (D107): tabs like the player menu, L1/R1 to switch.
--   Overview  what it makes, how fast ("every 1.6 s · 37 a minute"), progress,
--             what's inside with counts, fuel or power. A closes.
--   Load      put things in from the Core: up/down an item, left/right how many
--             (1, 5, Fill), A puts them in. The output row takes it all out.
--             Long Suction's Reach (D36) is a row here too.
--   Recipe    what it makes (furnace, Greenhouse, Crusher: a list, each with its
--             time; the Fabricator: the Crafting grid). A picks.
-- On any tab: Y fills it from the Core, X takes the output out (D64). B closes.

local Machines = require("src.sim.machines")
local Factory = require("src.sim.factory")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local TabFrame = require("src.ui.tabframe")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local R = require("data.recipes")
local ITEMS = require("data.items")
local BUILDINGS = require("data.buildings")
local Crafting = require("src.ui.crafting")
local Dialogue = require("src.ui.dialogue")
local Line = require("src.ui.recipeline")
local C = P.C

local M = {}

local STATUS = {
  working = { "Working", "leaf" }, starved = { "Waiting for input", "sun" },
  blocked = { "Output full", "red" }, nofuel = { "No Coal in the Core", "red" },
  nopower = { "No power", "red" },
  corefull = { "Resting: Core full", "teal" },   -- D112: the Core holds 100 of each
  noore = { "No ore under it", "red" }, idle = { "Idle", "stone" },
  noresearch = { "No research queued", "sun" },
  norecipe = { "Pick what to make", "sun" },
}

M.AMOUNTS = { 1, 5, "Fill" }
M.ROW = 24
M.FAB_TIME = 2.0      -- seconds per kit in a Fabricator (data/recipes.lua)
M.last = {}           -- the tab you used last, per building type

local function itemName(id)
  local kit = id:match("^kit:(.+)$")
  if kit then return BUILDINGS[kit].name end
  return ITEMS[id] and ITEMS[id].name or Line.name(id)
end

local function fmtTime(t)
  if t >= 10 or t == math.floor(t) then return ("%d s"):format(math.floor(t + 0.5)) end
  return ("%.1f s"):format(t)
end

--- "Every 1.6 s", "37 a minute" for a cycle of `time` s making `n`, at `speed`.
function M.rate(time, n, speed)
  if not time or not speed or speed <= 0 then return nil end
  local t = time / speed
  local per = (n or 1) * 60 / t
  local pm = per >= 10 and ("%d a minute"):format(math.floor(per + 0.5))
          or (per >= 1 and ("%.1f a minute"):format(per):gsub("%.0 ", " ") or ("1 every %s"):format(fmtTime(t / (n or 1))))
  return "Every " .. fmtTime(t), pm
end

local function hasLoad(e) return e.type ~= "lamp" end
local function makesOutput(e)
  return not (e.type == "pebble_thrower" or e.type == "bloom_sprinkler" or e.type == "lamp")
end

--- `level` lets the Fabricator list the level's buildings.
function M.new(e, f, level)
  Machines.init(e)
  local m = { e = e, f = f, hold = {}, load = { sel = 1 }, amt = #M.AMOUNTS, tabs = { "Overview" } }
  if hasLoad(e) then m.tabs[#m.tabs + 1] = "Load" end
  if BUILDINGS[e.type].selector then
    m.choices = Machines.choices(f, e)
    m.list = { sel = 1 }
    for i, id in ipairs(m.choices) do if id == (e.recipe or (Machines.recipe(e) or {}).id) then m.list.sel = i end end
  end
  if e.type == "fabricator" and level then
    local r = Machines.recipe(e)
    local current = r and (r.part and r.id or r.output:match("^kit:(.+)$"))
    m.picker = Crafting.new(level, f.unlocked or {}, { fabricator = { current = current, time = M.FAB_TIME } })
  end
  if m.choices or m.picker then m.tabs[#m.tabs + 1] = "Recipe" end
  -- open on the tab you used last, or on Recipe if it hasn't been told what to make
  local want = (m.choices and not Machines.recipe(e)) and "Recipe" or M.last[e.type] or "Overview"
  m.tab = 1
  for i, t in ipairs(m.tabs) do if t == want then m.tab = i end end
  return m
end

function M.tabName(m) return m.tabs[m.tab] end

--- Open tab `name` (if this building has it).
function M.open(m, name)
  for i, t in ipairs(m.tabs) do if t == name then m.tab = i; return true end end
  return false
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

--- The Load tab's rows: {kind = "in", id} for each input, "out", "reach", or "none".
function M.loadRows(m)
  local e, rows = m.e, {}
  local caps = Machines.handLoadable(e)
  if caps then
    local ids = {}
    for id in pairs(caps) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return itemName(a) < itemName(b) end)
    for _, id in ipairs(ids) do rows[#rows + 1] = { kind = "in", id = id } end
  elseif m.choices then
    rows[#rows + 1] = { kind = "none" }
  end
  if makesOutput(e) then rows[#rows + 1] = { kind = "out" } end
  if m.f.unlocked and m.f.unlocked.long_suction and not Machines.isDrill(e) and caps then
    rows[#rows + 1] = { kind = "reach" }
  end
  return rows
end

local function say(m, text, sound)
  m.msg, m.msgT = text, 1.6
  if sound then Menu.play(sound) end
end

local function amountOf(m)
  local a = M.AMOUNTS[m.amt]
  return a ~= "Fill" and a or nil
end

local function fillAll(m)
  if m.choices and not Machines.recipe(m.e) then return say(m, "Pick what to make first", "error") end
  if not Machines.handLoadable(m.e) then return say(m, "It doesn't take anything", "error") end
  local n = Machines.loadFromCore(m.f, m.e)
  say(m, n > 0 and ("Loaded %d from the Core"):format(n) or "Nothing to load in the Core", n > 0 and "kit" or "error")
end

local function takeOut(m)
  local n = Machines.takeOutput(m.f, m.e)
  say(m, n > 0 and ("%d sent to the Core"):format(n) or "Nothing to take out", n > 0 and "ui_select" or "error")
end

local function toggleReach(m)
  m.e.reach = (m.e.reach or 1) == 1 and 2 or 1
  say(m, ("Reach %d: %s"):format(m.e.reach, m.e.reach == 2 and "two belts deep" or "the belt touching it"), "rotate")
end

local function updateLoad(m, input, dt)
  local rows = M.loadRows(m)
  local l = m.load
  l.sel = math.max(1, math.min(l.sel, #rows))
  if #rows == 0 then return end
  if Menu.repeating(m, input, "up", dt) then l.sel = (l.sel - 2) % #rows + 1; Menu.play("ui_move") end
  if Menu.repeating(m, input, "down", dt) then l.sel = l.sel % #rows + 1; Menu.play("ui_move") end
  local hit = TabFrame.tapped(l, input)
  if hit then l.sel = hit end
  local row = rows[l.sel]
  local lr = (input:pressed("right") and 1 or 0) - (input:pressed("left") and 1 or 0)
  if lr ~= 0 then
    if row.kind == "in" then m.amt = (m.amt - 1 + lr) % #M.AMOUNTS + 1; Menu.play("ui_move")
    elseif row.kind == "reach" then toggleReach(m) end
  end
  if input:pressed("confirm") or hit then
    if row.kind == "in" then
      local n = Machines.loadItem(m.f, m.e, row.id, amountOf(m))
      if n > 0 then say(m, ("Put in %d %s"):format(n, itemName(row.id)), "kit")
      elseif Machines.room(m.e, row.id) <= 0 then say(m, "It's full", "error")
      else say(m, "None in the Core", "error") end
    elseif row.kind == "out" then takeOut(m)
    elseif row.kind == "reach" then toggleReach(m)
    elseif row.kind == "none" then M.open(m, "Recipe"); Menu.play("ui_move") end
  end
end

local function updateRecipe(m, input, dt)
  local e = m.e
  if m.choices then
    local l, n = m.list, #m.choices
    if Menu.repeating(m, input, "up", dt) then l.sel = (l.sel - 2) % n + 1; Menu.play("ui_move") end
    if Menu.repeating(m, input, "down", dt) then l.sel = l.sel % n + 1; Menu.play("ui_move") end
    local hit = TabFrame.tapped(l, input)
    if hit then l.sel = hit end
    if input:pressed("confirm") or hit then
      local id = m.choices[l.sel]
      if Machines.setRecipe(m.f, e, id) then
        say(m, id == "none" and "Stopped" or ("Making " .. itemName(id)), "kit")
      end
    end
  elseif m.picker then
    local r = Crafting.update(m.picker, m.f, input, dt)
    if r and r.pick and m.picker.fab.current ~= r.pick then
      e.recipe = m.picker.isPart[r.pick] and r.pick or ("kit_" .. r.pick)
      m.picker.fab.current = r.pick
      -- switching recipe hands any queued inputs back to the Core
      for id, n in pairs(e.inbuf or {}) do Factory.addItem(m.f, id, n); e.inbuf[id] = 0 end
      e.progress = 0
      say(m, "Making " .. itemName(Machines.recipe(e).output))
    end
  end
end

--- Returns "close" when done.
function M.update(m, input, dt)
  dt = dt or 1 / 60
  m.dt = dt
  m.msgT = math.max(0, (m.msgT or 0) - dt)
  if (m.msgT or 0) <= 0 then m.msg = nil end
  if input:pressed("cancel") or input:pressed("pause") then Menu.play("ui_back"); return "close" end
  if TabFrame.update(m, input, #m.tabs) then M.last[m.e.type] = M.tabName(m); return nil end
  if input:pressed("rotate") then fillAll(m); return nil end
  if input:pressed("menu") then takeOut(m); return nil end
  local tab = M.tabName(m)
  if tab == "Load" then updateLoad(m, input, dt)
  elseif tab == "Recipe" then updateRecipe(m, input, dt)
  elseif input:pressed("confirm") then Menu.play("ui_back"); return "close" end
  return nil
end

-- drawing ----------------------------------------------------------------------------

local function sortedIds(t)
  local ids = {}
  for id in pairs(t or {}) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b) return itemName(a) < itemName(b) end)
  return ids
end

local function bar(x, y, w, frac)
  U.rect(x, y, w, 6, C("ink", 0))
  U.rect(x + 1, y + 1, math.floor((w - 2) * math.max(0, math.min(1, frac))), 4, C("leaf", 3))
end

local function drawOverview(m, f, fonts, x, y, w, h)
  local e, txt = m.e, fonts.text
  local def = BUILDINGS[e.type]
  local ry = y + 5
  local time, out, outN, inputs = Machines.cycle(f, e)
  if out then
    U.text(txt, "Making", x + 6, ry, C("ink", 2))
    ry = ry + 10
    -- the recipe: what goes in -> what comes out
    local ids = sortedIds(inputs)
    local big = #ids <= 1
    local sc, step = big and 2 or 1, big and 16 or 8
    local cx = x + 8
    for _, id in ipairs(ids) do
      Icons.item(id, cx, ry + (big and 0 or 4), sc)
      U.text(txt, tostring(inputs[id]), cx + step + 2, ry + 8, C("ink", 0))
      cx = cx + step + 6 + txt:getWidth(tostring(inputs[id])) + 4
    end
    if #ids > 0 then U.text(txt, "->", cx, ry + 4, C("ink", 1)); cx = cx + 14 end
    Icons.item(out, cx, ry + (big and 0 or 4), sc)
    U.text(txt, tostring(outN), cx + step + 2, ry + 8, C("ink", 0))
    -- how fast
    local a, b = M.rate(time, outN, Machines.speed(f, e))
    local rx = x + w - 8 - math.max(txt:getWidth(a or "No power"), txt:getWidth(b or ""))
    if a then
      U.text(txt, a, rx, ry, C("ink", 0))
      U.text(txt, b, rx, ry + 10, C("leaf", 1))
    else
      U.text(txt, "No power", rx, ry + 4, C("red", 1))
    end
    ry = ry + 22
    bar(x + 8, ry, w - 16, (e.progress or 0) / time)
    ry = ry + 10
    U.text(txt, itemName(out), x + 8, ry, C("ink", 1))
    ry = ry + 12
  else
    local lines
    if m.choices and not Machines.recipe(e) then lines = { "Nothing yet. Pick what to make on the Recipe tab." }
    elseif Machines.isDrill(e) then lines = { "No ore under it." }
    elseif e.type == "harvester" then
      lines = { "Picks ripe plants within 2 tiles, replants one seed, and spits out the rest.",
                ("1 plant every %s."):format(fmtTime(Machines.HARVEST_EVERY)) }
    elseif e.type == "pebble_thrower" then
      lines = { "Throws pebbles at Smoglings. Feed it Stone or plates from behind: a belt, or a chest." }
    elseif e.type == "bloom_sprinkler" then
      lines = { "Waters and fertilizes within 3 tiles: withered ground and sprouts. Uses Minerals." }
    else
      lines = { def.desc or "" }
    end
    for _, s in ipairs(lines) do
      for _, l in ipairs(Dialogue.wrap(txt, s, w - 16)) do U.text(txt, l, x + 8, ry, C("ink", 0)); ry = ry + 10 end
      ry = ry + 2
    end
    ry = ry + 4
  end
  -- a drill's ore (D69)
  if Machines.isDrill(e) and out then
    local _, rate, n, rich = Machines.drillRate(f, e.x, e.y, e.w, e.h)
    -- D112: ore starts rich and wears down as it's mined
    U.text(txt, ("On %d of %d tiles · ore at %d%%"):format(n, e.w * e.h, math.floor(rich * 100 + 0.5)),
           x + 8, ry, rich >= 1 and C("leaf", 1) or C("ink", 2))
    ry = ry + 12
  end
  -- what's inside
  local caps = Machines.handLoadable(e) or {}
  local slots = {}
  for _, id in ipairs(sortedIds(caps)) do slots[#slots + 1] = { id, e.inbuf[id] or 0,
    e.type == "pebble_thrower" and Machines.AMMO_CAP or caps[id] } end
  local nIn = #slots
  if makesOutput(e) then
    local any = false
    for _, id in ipairs(sortedIds(e.outbuf)) do
      if (e.outbuf[id] or 0) > 0 then slots[#slots + 1] = { id, e.outbuf[id], Machines.OUT_CAP }; any = true end
    end
    if not any and out then slots[#slots + 1] = { out, 0, Machines.OUT_CAP } end
  end
  if #slots > 0 then
    U.text(txt, "Inside", x + 6, ry, C("ink", 2))
    ry = ry + 10
    local sx = x + 8
    for i, s in ipairs(slots) do
      if i == nIn + 1 and nIn > 0 then U.text(txt, "->", sx, ry + 9, C("ink", 1)); sx = sx + 14 end
      if sx + 26 <= x + w - 4 then TabFrame.slot(fonts, s[1], s[2], s[3], sx, ry) end
      sx = sx + 30
    end
    ry = ry + 32
  end
  -- fuel or power
  if def.smog then
    local coal = Factory.count(f, "coal")
    Icons.item("coal", x + 8, ry, 1)
    U.text(txt, ("1 Coal every %s"):format(fmtTime(def.fuelPerCoal or R.FUEL_PER_COAL)), x + 20, ry, C("ink", 1))
    local s = ("Core has %d"):format(coal)
    U.text(txt, s, x + w - 8 - txt:getWidth(s), ry, coal > 0 and C("ink", 2) or C("red", 1))
  elseif def.power then
    local pr = math.floor((e.powerRatio or 0) * 100 + 0.5)
    U.text(txt, pr > 0 and ("Power %d%%"):format(pr) or "No power: link it with Power Poles", x + 8, ry,
           pr >= 100 and C("ink", 1) or C("red", 1))
  end
  local hint = "L/R tabs  B close"
  if Machines.handLoadable(e) then hint = "Y fill  " .. hint end
  TabFrame.hint(fonts, hint, x, y, w, h, m.msg)
end

local function drawLoad(m, f, fonts, x, y, w, h)
  local e, txt = m.e, fonts.text
  local rows = M.loadRows(m)
  local l = m.load
  l.sel = math.max(1, math.min(l.sel, math.max(1, #rows)))
  TabFrame.rows(l, #rows, M.ROW, x + 2, y + 4, w - 4, y + h - 16, m.dt, function(i, ry)
    local r, on = rows[i], i == l.sel
    U.rect(x + 4, ry, w - 8, M.ROW - 2, on and C("leaf", 4) or C("cream", 1))
    local ty = ry + 2
    if r.kind == "in" then
      Icons.item(r.id, x + 8, ty + 1, 2)
      U.text(txt, "Put in " .. itemName(r.id), x + 28, ty, C("ink", 0))
      local cap = e.type == "pebble_thrower" and Machines.AMMO_CAP or Machines.handLoadable(e)[r.id]
      U.text(txt, ("Inside %d/%d · Core %d"):format(e.inbuf[r.id] or 0, cap, Factory.count(f, r.id)),
             x + 28, ty + 9, C("ink", 2))
      local a = M.AMOUNTS[m.amt]
      TabFrame.stepper(txt, x + w - 8, ty + 5, tostring(a), on)
    elseif r.kind == "out" then
      local ids, n = {}, 0
      for _, id in ipairs(sortedIds(e.outbuf)) do if e.outbuf[id] > 0 then ids[#ids + 1] = id; n = n + e.outbuf[id] end end
      if ids[1] then Icons.item(ids[1], x + 8, ty + 1, 2) end
      U.text(txt, "Take out to the Core", x + 28, ty, C("ink", 0))
      U.text(txt, n > 0 and ("%d %s inside"):format(n, itemName(ids[1]) .. (#ids > 1 and " and more" or ""))
             or "Nothing made yet", x + 28, ty + 9, C("ink", 2))
      if on or n > 0 then
        local s = on and "A or X" or "X"
        U.text(txt, s, x + w - 10 - txt:getWidth(s), ty + 5, C("ink", 1))
      end
    elseif r.kind == "reach" then
      U.text(txt, "Reach (Long Suction)", x + 8, ty, C("ink", 0))
      U.text(txt, (e.reach or 1) == 2 and "Two belts deep" or "The belt touching it", x + 8, ty + 9, C("ink", 2))
      TabFrame.stepper(txt, x + w - 8, ty + 5, tostring(e.reach or 1), on)
    else
      U.text(txt, "Pick what to make first.", x + 8, ty, C("ink", 0))
      U.text(txt, "A: go to the Recipe tab", x + 8, ty + 9, C("ink", 2))
    end
  end)
  local row = rows[l.sel]
  local hint = (row and row.kind == "in") and "Left/right how many  A put in" or "Up/down  A choose"
  TabFrame.hint(fonts, hint, x, y, w, h, m.msg)
end

local function drawRecipe(m, f, fonts, x, y, w, h)
  local e, txt = m.e, fonts.text
  if m.picker then
    Crafting.draw(m.picker, f, fonts, x, y, w, h)
    if m.msg then TabFrame.hint(fonts, "", x, y, w, h, m.msg) end
    return
  end
  local l = m.list
  local speed = Machines.speed(f, e)
  if speed <= 0 then speed = 1 end
  local cur = Machines.recipe(e)
  TabFrame.rows(l, #m.choices, M.ROW, x + 2, y + 4, w - 4, y + h - 16, m.dt, function(i, ry)
    local id, on = m.choices[i], i == l.sel
    U.rect(x + 4, ry, w - 8, M.ROW - 2, on and C("leaf", 4) or C("cream", 1))
    local ty = ry + 2
    if id == "none" then
      U.text(txt, "Nothing", x + 28, ty, C("ink", 0))
      U.text(txt, "Stop. What's inside goes back", x + 28, ty + 9, C("ink", 2))
    else
      local r
      for _, rr in ipairs(R[e.type]) do if rr.id == id then r = rr end end
      Icons.item(r.output, x + 8, ty + 1, 2)
      U.text(txt, itemName(r.output) .. ((r.outputN or 1) > 1 and (" x%d"):format(r.outputN) or ""), x + 28, ty, C("ink", 0))
      U.text(txt, Line.inputs(r.inputs, r.time / speed), x + 28, ty + 9, C("ink", 2))
    end
    local now = (id == "none" and not cur) or (cur and cur.id == id)
    if now then U.text(txt, "Now", x + w - 10 - txt:getWidth("Now"), ty + 5, C("leaf", 1)) end
  end)
  TabFrame.hint(fonts, "Up/down  A make this  B close", x, y, w, h, m.msg)
end

function M.draw(m, f, fonts, L)
  local e = m.e
  Machines.init(e)
  local vw, vh = L.viewW, L.viewH                -- (the caller dims the game)
  local st = STATUS[e.status] or STATUS.idle
  local name = BUILDINGS[e.kitType or e.type].name      -- a Brick Furnace, not "Stone Furnace"
  local x, y, w, h = TabFrame.draw(m, fonts, vw, vh, m.tabs, name, e.kitType or e.type, st[1], st[2])
  local tab = M.tabName(m)
  if tab == "Load" then drawLoad(m, f, fonts, x, y, w, h)
  elseif tab == "Recipe" then drawRecipe(m, f, fonts, x, y, w, h)
  else drawOverview(m, f, fonts, x, y, w, h) end
end

return M
