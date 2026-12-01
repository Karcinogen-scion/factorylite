-- The building menus (playtest #7, D107): tabs Overview / Load / Recipe; loading a
-- chosen amount from the Core; the speed the menu shows is the speed it works at;
-- chests take things from the Core, and a machine pulls from a chest behind it.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Machines = require("src.sim.machines")
local Sim = require("src.sim.sim")
local T = {}

local function setup(items)
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  local kits = { stone_furnace = 2, fabricator = 1, chest = 2, pebble_thrower = 1, burner_drill = 1 }
  local f = Factory.new(w, { startingKits = kits, startingItems = items or { coal = 50, iron_ore = 40, stone = 100 } })
  f.unlocked = { pebble_thrower = true }
  return f
end

local function fakeInput()
  local held, prev = {}, {}
  local inp = {}
  function inp:down(a) return held[a] end
  function inp:pressed(a) return held[a] and not prev[a] end
  return inp, function(a, update)
    held[a] = true; update(inp); prev = { [a] = true }
    held[a] = nil; update(inp); prev = {}
  end
end

T["tabs: a new furnace opens on Recipe; L1/R1 switch; the Fabricator has all three"] = function(t)
  package.loaded["src.ui.machinepanel"] = nil
  local MP = require("src.ui.machinepanel")
  local f = setup()
  local fur = Build.place(f, "stone_furnace", 10, 10, 1)
  local m = MP.new(fur, f, require("data.levels.level01"))
  t.eq(table.concat(m.tabs, ","), "Overview,Load,Recipe")
  t.eq(MP.tabName(m), "Recipe", "nothing picked yet: open on Recipe")
  local _, press = fakeInput()
  local function up(i) MP.update(m, i, 1 / 60) end
  press("down", up); press("confirm", up)                  -- Nothing -> Iron Plate
  t.eq(fur.recipe, "iron_plate")
  press("next", up)
  t.eq(MP.tabName(m), "Overview", "R1 wraps round")
  press("next", up)
  t.eq(MP.tabName(m), "Load")
  local lamp = Build.place(f, "lamp", 5, 5, 0)
  if lamp then t.eq(table.concat(MP.new(lamp, f).tabs, ","), "Overview", "a lamp only has the Overview") end
end

T["Load: left/right picks 1, 5 or Fill; A puts that many in from the Core"] = function(t)
  local MP = require("src.ui.machinepanel")
  local f = setup()
  local fur = Build.place(f, "stone_furnace", 10, 10, 1)
  Machines.setRecipe(f, fur, "iron_plate")
  local m = MP.new(fur, f)
  MP.open(m, "Load")
  local _, press = fakeInput()
  local function up(i) MP.update(m, i, 1 / 60) end
  t.eq(MP.AMOUNTS[m.amt], "Fill", "starts on Fill")
  press("right", up)                                       -- Fill -> 1
  t.eq(MP.AMOUNTS[m.amt], 1)
  press("confirm", up)
  t.eq(fur.inbuf.iron_ore, 1); t.eq(Factory.count(f, "iron_ore"), 39)
  press("right", up)                                       -- 1 -> 5
  press("confirm", up)
  t.eq(fur.inbuf.iron_ore, 6)
  press("right", up)                                       -- 5 -> Fill
  press("confirm", up)
  t.eq(fur.inbuf.iron_ore, Machines.HAND_LOAD_CRAFTS, "Fill: up to what it holds")
  press("confirm", up)
  t.eq(fur.inbuf.iron_ore, Machines.HAND_LOAD_CRAFTS, "no more than it holds")
  -- the output row takes it out
  fur.outbuf.iron_plate = 3
  press("down", up); press("confirm", up)
  t.eq(fur.outbuf.iron_plate, 0); t.eq(Factory.count(f, "iron_plate"), 3)
end

T["a Pebble Thrower's two ammo types share one magazine"] = function(t)
  local f = setup({ stone = 10, iron_plate = 10 })
  local e = Build.place(f, "pebble_thrower", 10, 10, 1)
  t.eq(Machines.loadItem(f, e, "stone", 4), 4)
  t.eq(Machines.room(e, "iron_plate"), Machines.AMMO_CAP - 4)
  t.eq(Machines.loadItem(f, e, "iron_plate"), Machines.AMMO_CAP - 4)
end

T["the speed the menu shows is how fast it really works"] = function(t)
  local MP = require("src.ui.machinepanel")
  local f = setup()
  local fur = Build.place(f, "stone_furnace", 10, 10, 1)
  Machines.setRecipe(f, fur, "iron_plate")
  Machines.loadFromCore(f, fur)
  local time, out, n = Machines.cycle(f, fur)
  t.eq(out, "iron_plate")
  local every = MP.rate(time, n, Machines.speed(f, fur))
  local secs = tonumber(every:match("Every ([%d%.]+) s"))
  local made, tick = 0, 1 / 60
  for _ = 1, 60 * 60 do                                     -- a minute
    Sim.advance(f, tick)
    if (fur.outbuf.iron_plate or 0) > 0 then made = made + fur.outbuf.iron_plate; fur.outbuf.iron_plate = 0 end
    if (fur.inbuf.iron_ore or 0) < 2 then Machines.loadFromCore(f, fur) end
  end
  local _, perMin = MP.rate(time, n, Machines.speed(f, fur))
  t.ok(math.abs(made - 60 / secs) <= 1.5, ("made %d in a minute; the menu says every %s s (%s)"):format(made, secs, perMin))
  f.furnaceMul = 2
  t.eq(MP.rate(time, n, Machines.speed(f, fur)), ("Every %s s"):format(secs / 2 == math.floor(secs / 2) and ("%d"):format(secs / 2) or ("%.1f"):format(secs / 2)),
       "upgrades show in the speed")
end

T["chests: put things in from the Core, and a machine behind pulls from them"] = function(t)
  local CP = require("src.ui.chestpanel")
  local Belts = require("src.sim.belts")
  local f = setup({ stone = 100, coal = 10 })
  local chest = Build.place(f, "chest", 9, 10, 0)
  t.eq(CP.putIn(f, chest, "stone", 10), 10)
  t.eq(Factory.count(f, "stone"), 90)
  t.eq(CP.putIn(f, chest, "stone"), Belts.CHEST_CAP - 10, "All: as much as fits")
  t.eq(CP.putIn(f, chest, "coal"), 0, "a full chest takes no more")
  -- the panel: Put in tab, left/right amount, A
  local m = CP.new(chest, f)
  CP.takeOut(f, chest, "stone")
  local _, press = fakeInput()
  local function up(i) CP.update(m, i, 1 / 60) end
  m.tab = 1
  press("next", up)
  t.eq(m.tab, 2, "R1: the Put in tab")
  local list = CP.coreItems(f)
  t.eq(table.concat(list, ","), "coal,stone")
  press("down", up)                                        -- Stone
  t.eq(CP.AMOUNTS[m.amt], 10)
  press("confirm", up)
  t.eq(chest.store.stone, 10)
  -- a Pebble Thrower with the chest touching its back fills itself from it
  local thrower = Build.place(f, "pebble_thrower", 10, 10, 1)   -- faces east, back to the west (x = 9)
  for _ = 1, 60 * 3 do Sim.advance(f, 1 / 60) end
  t.eq(thrower.inbuf.stone, Machines.AMMO_CAP, "stocked from the chest behind it")
  t.eq(chest.store.stone, 10 - Machines.AMMO_CAP)
end

return T
