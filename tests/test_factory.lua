local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Belts = require("src.sim.belts")
local Machines = require("src.sim.machines")
local Sim = require("src.sim.sim")
local Storage = require("src.platform.storage")

-- 30x20 grass world, Core at (20,8); iron ore at (2..5, 2..5); coal at (2..3, 12..13)
local function setup(items)
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  w.richBands = { 1000, 2000 }                             -- plain ore everywhere (richness: its own test)
  for y = 2, 5 do for x = 2, 5 do World.setOre(w, x, y, World.IRON) end end
  for y = 12, 13 do for x = 2, 3 do World.setOre(w, x, y, World.COAL) end end
  local kits = { conveyor = 99, burner_drill = 5, stone_furnace = 5, fabricator = 3, seed_library = 1, chest = 2, junction = 2 }
  local f = Factory.new(w, { startingKits = kits, startingItems = items or { coal = 50 } })
  return f, w
end

local function belt(f, x0, y0, x1, y1)
  local s = Build.newStroke("conveyor", x1 >= x0 and 1 or 3)
  local x, y = x0, y0
  Build.strokeTo(f, s, x, y)
  while x ~= x1 do x = x + (x1 > x and 1 or -1); Build.strokeTo(f, s, x, y) end
  while y ~= y1 do y = y + (y1 > y and 1 or -1); Build.strokeTo(f, s, x, y) end
end

local function run(f, seconds) for _ = 1, seconds * 60 do Sim.advance(f, 1 / 60) end end

local T = {}

T["a belt carries items into the Core at belt speed"] = function(t)
  local f = setup()
  belt(f, 10, 9, 19, 9)                                    -- 10 tiles ending at the Core's west side
  Belts.accept(f, Factory.at(f, 10, 9), "iron_plate", 3, 0)
  run(f, 10 / Belts.SPEED - 0.3)
  t.eq(Factory.count(f, "iron_plate"), 0, "not there yet")
  run(f, 0.6)
  t.eq(Factory.count(f, "iron_plate"), 1, "arrived after ~length / speed")
end

T["belt throughput is about 3 items per second"] = function(t)
  local f = setup()
  belt(f, 14, 9, 19, 9)
  local src = Factory.at(f, 14, 9)
  for _ = 1, 20 * 60 do
    Belts.accept(f, src, "stone", 3, 0)                      -- try to feed every tick
    Sim.advance(f, 1 / 60)
  end
  local n = Factory.count(f, "stone")
  -- 6 tiles take 4 s to cross, then ~3 items/s for the remaining ~16 s
  t.ok(n >= 45 and n <= 52, "~3 items/s once flowing, got " .. n)
end

T["drill -> belt -> Core, burning Core coal"] = function(t)
  local f = setup({ coal = 5 })
  local drill = Build.place(f, "burner_drill", 2, 2, 1)     -- spout east
  belt(f, 4, 2, 21, 7)                                     -- 23 tiles: east, then down into the Core
  run(f, 45)
  -- the belt takes ~15 s to cross, then 1 ore every 2 s arrives
  local ore = Factory.count(f, "iron_ore")
  t.ok(ore >= 13 and ore <= 17, "about 1 ore / 2 s after travel, got " .. ore)
  t.eq(drill.status, "working")
  t.eq(Factory.count(f, "coal"), 0, "5 coal = 50 s of work, 45 s used")
  t.ok(f.delivered.iron_ore >= 13, "deliveries are counted for goals")
end

T["no coal: burners stop with status nofuel"] = function(t)
  local f = setup({})
  local drill = Build.place(f, "burner_drill", 2, 2, 1)
  run(f, 3)
  t.eq(drill.status, "nofuel")
end

T["drill spits straight into a furnace in front (D46)"] = function(t)
  local f = setup()
  Build.place(f, "burner_drill", 2, 2, 1)                  -- spout east at x = 4
  local furnace = Build.place(f, "stone_furnace", 4, 2, 1) -- right in front, spout east
  furnace.recipe = "iron_plate"
  belt(f, 6, 2, 21, 7)
  run(f, 30)
  -- 21 belt tiles (~14 s) + first ore and plate (~4 s), then a plate every 2 s
  local plates = Factory.count(f, "iron_plate")
  t.ok(plates >= 5 and plates <= 8, "plates reached the Core: " .. plates)
  t.eq(Factory.count(f, "iron_ore"), 0, "ore went to the furnace, not the Core")
  t.ok(furnace.status == "working" or furnace.status == "starved")
end

T["furnaces vacuum ore from a belt behind them and share it along the row"] = function(t)
  local f = setup()
  -- ore belt running east along y = 10; two furnaces below it (backs face north = the belt)
  belt(f, 6, 10, 19, 10)
  local a = Build.place(f, "stone_furnace", 8, 11, 2)
  local b = Build.place(f, "stone_furnace", 10, 11, 2)
  a.recipe, b.recipe = "iron_plate", "iron_plate"
  belt(f, 8, 13, 19, 13)                                    -- output belt under them, into the Core? no: ends at x=19
  local src = Factory.at(f, 6, 10)
  local fed = 0
  for _ = 1, 30 * 60 do
    if Belts.accept(f, src, "iron_ore", 3, 0) then fed = fed + 1 end
    Sim.advance(f, 1 / 60)
  end
  t.ok((a.inbuf.iron_ore or 0) + a.progress > 0 or a.status == "working", "first furnace working")
  t.ok(b.status == "working" or (b.outbuf.iron_plate or 0) > 0, "second furnace also fed")
  t.ok(Factory.count(f, "iron_ore") > 0, "extra ore flows on past the row into the Core")
end

T["blocked when the spout has nowhere to go"] = function(t)
  local f = setup()
  local drill = Build.place(f, "burner_drill", 2, 2, 1)
  run(f, 15)
  t.eq(drill.status, "blocked")
end

T["fabricator: kits from plates become Core kits"] = function(t)
  local f = setup()
  belt(f, 6, 10, 15, 10)
  local fab = Build.place(f, "fabricator", 8, 11, 2)       -- back to the belt, spout south
  belt(f, 8, 14, 21, 11)                                   -- (3x3, D84) east along y=14, then up into the Core
  local before = Factory.kitCount(f, "conveyor")
  fab.recipe = "kit_conveyor"
  local src = Factory.at(f, 6, 10)
  for _ = 1, 20 * 60 do Belts.accept(f, src, "iron_plate", 3, 0); Sim.advance(f, 1 / 60) end
  t.ok(Factory.kitCount(f, "conveyor") > before, "kits arrived at the Core")
end

T["deconstructing returns contents to the Core"] = function(t)
  local f = setup()
  belt(f, 10, 9, 12, 9)
  local e = Factory.at(f, 11, 9)
  Belts.accept(f, e, "iron_plate", 3, 0)
  Build.deconstruct(f, e)
  t.eq(Factory.count(f, "iron_plate"), 1)
end

T["belt items and machine buffers survive save/load"] = function(t)
  local f, w = setup()
  belt(f, 10, 9, 12, 9)
  Belts.accept(f, Factory.at(f, 10, 9), "stone", 3, 0)
  local fur = Build.place(f, "stone_furnace", 2, 8, 1)
  fur.recipe = "iron_plate"
  Machines.init(fur); fur.inbuf.iron_ore = 2; fur.fuel = 4.5
  local data = Storage.deserialize(Storage.serialize(Factory.serialize(f)))
  local g = Factory.restore(w, data)
  t.eq(#Factory.at(g, 10, 9).items, 1)
  t.eq(Factory.at(g, 2, 8).inbuf.iron_ore, 2)
  t.eq(Factory.at(g, 2, 8).fuel, 4.5)
end

T["junction lets a belt cross another"] = function(t)
  local f = setup()
  belt(f, 10, 9, 13, 9)                       -- eastward, ends pointing at x=14
  Build.place(f, "junction", 14, 9, 0)
  belt(f, 15, 9, 19, 9)                       -- continues east into the Core
  belt(f, 14, 5, 14, 8)                       -- a north-south belt that would cross at (14,9)
  Belts.accept(f, Factory.at(f, 10, 9), "stone", 3, 0)
  run(f, 8)
  t.eq(Factory.count(f, "stone"), 1, "the item crossed the junction")
end

T["lamps light up in the dark for free (D79): no coal, no smog"] = function(t)
  local f = setup({ coal = 2 })
  f.kits.lamp = 1
  local lamp = Build.place(f, "lamp", 12, 12, 0, { unlocked = { lamp = true } })
  t.ok(lamp, "placed once researched")
  f.dark = 0
  run(f, 1)
  t.eq(lamp.status, "idle", "off by day")
  f.dark = 1
  local smog = f.smog
  run(f, 120)
  t.eq(lamp.status, "working"); t.eq(Factory.count(f, "coal"), 2, "burns nothing"); t.eq(f.smog, smog)
end

T["a chest's stacks can be sent to the Core, and deconstructing it empties it there too"] = function(t)
  local ChestPanel = require("src.ui.chestpanel")
  local f = setup()
  local chest = Build.place(f, "chest", 12, 12, 0)
  chest.store.iron_plate, chest.store.coal, chest.store["kit:conveyor"] = 7, 3, 2
  t.eq(table.concat(ChestPanel.stacks(chest), ","), "coal,kit:conveyor,iron_plate", "sorted by name")
  t.eq(ChestPanel.takeOut(f, chest, "iron_plate"), 7)
  t.eq(Factory.count(f, "iron_plate"), 7); t.eq(chest.store.iron_plate, nil)
  local kitsBefore = Factory.kitCount(f, "conveyor")
  ChestPanel.takeOut(f, chest, "kit:conveyor")
  t.eq(Factory.kitCount(f, "conveyor"), kitsBefore + 2, "kits go to the kit store")
  local coalBefore = Factory.count(f, "coal")
  Build.deconstruct(f, chest)
  t.eq(Factory.count(f, "coal"), coalBefore + 3, "deconstructing sends what's left to the Core")
end

T["a Fabricator can make defense kits once they're researched (playtest bug)"] = function(t)
  local MachinePanel = require("src.ui.machinepanel")
  local Line = require("src.ui.recipeline")
  local f = setup()
  f.unlocked = {}
  local fab = Build.place(f, "fabricator", 10, 10, 1)         -- spout east, back west
  local level = { researchCap = 1 }                          -- D81: from the one catalog
  local panel = MachinePanel.new(fab, f, level)
  local names = {}
  for _, sec in ipairs(panel.picker.sections) do names[#names + 1] = sec.name end
  t.eq(table.concat(names, ","), "Parts,Logistics,Production,Farming,Decor", "defense hidden before research")
  f.unlocked.bramble_hedge = true
  panel = MachinePanel.new(fab, f, level)
  names = {}
  for _, sec in ipairs(panel.picker.sections) do names[#names + 1] = sec.name end
  t.eq(table.concat(names, ","), "Parts,Logistics,Production,Farming,Defense,Decor")
  -- pick the hedge kit like a player would: DOWN to Defense, A
  local held, prev = {}, {}
  local inp = { tap = nil }
  function inp:down(a) return held[a] end
  function inp:pressed(a) return held[a] and not prev[a] end
  local function press(a)
    held[a] = true; MachinePanel.update(panel, inp, 1 / 60); prev = { [a] = true }
    held[a] = nil; MachinePanel.update(panel, inp, 1 / 60); prev = {}
  end
  t.eq(MachinePanel.tabName(panel), "Overview", "opens on the Overview (playtest #7 tabs)")
  press("prev")                                                    -- L1 wraps round to the Recipe tab
  t.eq(MachinePanel.tabName(panel), "Recipe")
  press("down"); press("down"); press("down"); press("confirm")   -- Logistics → Production → Farming → Defense
  t.eq(fab.recipe, "kit_bramble_hedge")
  local chest = Build.place(f, "chest", 9, 10, 0)
  chest.store.pip_seed = 4
  for _ = 1, 60 * 6 do Sim.advance(f, 1 / 60) end
  t.ok(Factory.kitCount(f, "bramble_hedge") >= 1 or (fab.outbuf["kit:bramble_hedge"] or 0) >= 1, "it made a hedge kit")
  t.eq(Line.line({ iron_plate = 2 }, "pip_seed", 1, 4), "2 Plate → 1 Seed · 4 s", "ratio line format")
end

T["from nothing but coal: hand-mined ore, a hand-crafted furnace loaded by hand makes the first plates (D64)"] = function(t)
  local Machines = require("src.sim.machines")
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  local level = require("data.levels.level01")
  local f = Factory.new(w, level)
  t.eq(next(f.kits), nil, "no starting kits")
  t.eq(Factory.count(f, "coal"), 20, "just a little coal")
  Factory.addItem(f, "stone", 10)                           -- (hand-mined: hold A on boulders)
  Factory.addItem(f, "iron_ore", 8)
  t.ok(Factory.queueCraft(f, "stone_furnace"), "10 stone crafts a furnace (D79)")
  run(f, 1.1)
  t.eq(Factory.kitCount(f, "stone_furnace"), 1)
  local fur = Build.place(f, "stone_furnace", 18, 9, 1)     -- spout east, against the Core
  t.ok(fur)
  t.eq(fur.status, nil); t.eq(Machines.loadFromCore(f, fur), 0, "a new furnace makes nothing until you pick (D70)")
  t.eq(Machines.choices(f, fur)[2], "iron_plate")
  t.ok(Machines.setRecipe(f, fur, "iron_plate"))
  t.eq(Machines.loadFromCore(f, fur), 8, "loaded by hand from the Core")
  run(f, 8 * 2 + 1)
  t.eq(Factory.count(f, "iron_plate"), 8, "plates went straight into the Core")
  t.ok(Factory.queueCraft(f, "burner_drill"), "and the first drill can be crafted")
end


T["selectors: a new furnace or Greenhouse waits on Nothing; old saves keep their recipe (D70)"] = function(t)
  local Machines = require("src.sim.machines")
  local f = setup()
  Factory.addItem(f, "iron_ore", 5)
  local fur = Build.place(f, "stone_furnace", 2, 8, 1)
  t.eq(fur.recipe, "none")
  run(f, 1)
  t.eq(fur.status, "norecipe")
  Machines.setRecipe(f, fur, "iron_plate")
  Machines.loadFromCore(f, fur)
  t.eq(fur.inbuf.iron_ore, 5)
  Machines.setRecipe(f, fur, "none")                         -- switching hands inputs back
  t.eq(fur.inbuf.iron_ore, 0); t.eq(Factory.count(f, "iron_ore"), 5)
  -- an old save: no recipe field at all
  local data = Factory.serialize(f)
  for _, r in ipairs(data.entities) do if r[1] == "stone_furnace" then r[5].recipe = nil end end
  local g = Factory.restore(f.world, data)
  for _, e in pairs(g.entities) do
    if e.type == "stone_furnace" then t.eq(Machines.recipe(e).id, "iron_plate", "keeps running iron") end
  end
end


T["a drill's speed comes from the ore under it and its richness (D69)"] = function(t)
  local Machines = require("src.sim.machines")
  local f, w = setup()
  local item, rate, n = Machines.drillRate(f, 2, 2, 2)
  t.eq(item, "iron_ore"); t.eq(rate, 1); t.eq(n, 4, "4 plain tiles: full speed")
  item, rate, n = Machines.drillRate(f, 5, 2, 2)
  t.eq(n, 2); t.eq(rate, 0.5, "half on the patch: half speed")
  item, rate = Machines.drillRate(f, 5, 5, 2)
  t.eq(rate, 0.25, "one tile: a quarter")
  t.eq(Machines.drillRate(f, 10, 10, 2), nil, "no ore")
  -- richness grows with distance from the Core
  w.richBands = { 10, 18 }
  t.eq(World.richness(w, 21, 9), 1, "by the Core: plain")
  t.eq(World.richness(w, 8, 9), 1.5, "farther: rich")
  t.eq(World.richness(w, 2, 2), 2, "far: very rich")
  item, rate = Machines.drillRate(f, 2, 2, 2)
  t.eq(rate, 2, "4 very rich tiles: double speed")
  -- and it really mines that fast
  local drill = Build.place(f, "burner_drill", 2, 2, 1)
  local chest = Build.place(f, "chest", 4, 2, 0)
  run(f, 10.1)
  t.eq(chest.store.iron_ore, 10, "1 ore a second at 200% (2 s at 100%)")
end


T["Level 2: an underground belt carries items under up to 5 tiles (D70)"] = function(t)
  local f = setup()
  f.kits.belt_ug = 2
  belt(f, 6, 9, 8, 9)                                       -- east, into the entrance at 9
  local inn = Build.place(f, "belt_ug", 9, 9, Build.autoFacing(f, "belt_ug", 9, 9), { unlocked = { belt_ug = true } })
  t.ok(inn, "entrance placed")
  t.eq(inn.rot, 1, "faces the way its belt goes")
  local out = Build.place(f, "belt_ug", 14, 9, Build.autoFacing(f, "belt_ug", 14, 9),
                          { unlocked = { belt_ug = true } })
  t.eq(out.rot, 3, "the exit faces back at it")
  t.eq(Belts.partner(f, inn), out)
  belt(f, 15, 9, 19, 9)                                     -- then on into the Core
  for _ = 1, 3 do Belts.accept(f, Factory.at(f, 6, 9), "iron_plate", 3, 0); run(f, 0.7) end
  run(f, 6)
  t.eq(Factory.count(f, "iron_plate"), 3, "all three came out the far side into the Core")
end

T["Level 2: a splitter sends a belt left and right in turn"] = function(t)
  local f = setup()
  f.kits.splitter = 1
  belt(f, 5, 9, 7, 9)                                       -- east into the splitter at 8
  Build.place(f, "splitter", 8, 9, 1, { unlocked = { splitter = true } })
  local up = Build.place(f, "chest", 8, 8, 0)
  local down = Build.place(f, "chest", 8, 10, 0)
  for _ = 1, 6 do Belts.accept(f, Factory.at(f, 5, 9), "stone", 3, 0); run(f, 0.7) end
  run(f, 4)
  t.eq(up.store.stone, 3); t.eq(down.store.stone, 3)
  -- one side full: everything goes the other way
  up.store.stone = Belts.CHEST_CAP
  for _ = 1, 2 do Belts.accept(f, Factory.at(f, 5, 9), "stone", 3, 0); run(f, 0.7) end
  run(f, 4)
  t.eq(down.store.stone, 5)
end

T["Level 2: Copper and Gears unlocks copper in the furnace and gears in the Fabricator"] = function(t)
  local Machines = require("src.sim.machines")
  local f = setup()
  local fur = Build.place(f, "stone_furnace", 2, 8, 1)
  t.eq(#Machines.choices(f, fur), 3, "nothing, iron, stone brick (D80)")
  f.unlocked = { copper_plate = true, gear = true }
  t.eq(Machines.choices(f, fur)[4], "copper_plate")
  Machines.setRecipe(f, fur, "copper_plate")
  Factory.addItem(f, "copper_ore", 3)
  Machines.loadFromCore(f, fur)
  local fab = Build.place(f, "fabricator", 10, 14, 0)
  t.eq(Machines.recipe(fab).id, "kit_conveyor", "a new Fabricator makes conveyor kits")
  fab.recipe = "gear"
  Factory.addItem(f, "iron_plate", 4)
  Machines.loadFromCore(f, fab)
  run(f, 8)
  t.eq(fur.outbuf.copper_plate, 3, "3 copper ore -> 3 copper plates")
  t.eq(fab.outbuf.gear, 2, "2 plates -> 1 gear, twice")
end


T["Level 2: the Stone Crusher makes Minerals from two ingredients, and Salt"] = function(t)
  local Machines = require("src.sim.machines")
  local f = setup()
  local c = Build.place(f, "stone_crusher", 2, 8, 1, { unlocked = { stone_crusher = true } })
  f.kits.stone_crusher = 1
  c = c or Build.place(f, "stone_crusher", 2, 8, 1, { unlocked = { stone_crusher = true } })
  t.ok(c, "placed")
  t.eq(c.recipe, "none", "it waits for you to pick")
  t.eq(table.concat(Machines.choices(f, c), ","), "none,dirt", "Minerals and Salt need research (D81)")
  f.unlocked = { minerals = true, salt = true }
  t.eq(table.concat(Machines.choices(f, c), ","), "none,dirt,minerals,salt")
  Machines.setRecipe(f, c, "minerals")
  Factory.addItem(f, "stone", 2); Factory.addItem(f, "iron_ore", 2)
  Machines.loadFromCore(f, c)
  run(f, 4.5)
  t.eq(c.outbuf.minerals, 4, "1 stone + 1 iron ore -> 2 Minerals, twice")
end

T["Long Suction: Reach 2 pulls from the belt two tiles behind as well (D36)"] = function(t)
  local Machines = require("src.sim.machines")
  local f = setup()
  local fur = Build.place(f, "stone_furnace", 10, 8, 1)       -- back edge faces west: x = 9
  fur.recipe = "iron_plate"
  belt(f, 8, 6, 8, 12)                                      -- a belt two tiles behind (x = 8), going south
  local far = Factory.at(f, 8, 8)
  Belts.accept(f, far, "iron_ore", 0, 0.4)
  run(f, 0.2)
  t.eq(fur.inbuf.iron_ore or 0, 0, "Reach 1: out of reach")
  fur.reach = 2
  Belts.accept(f, Factory.at(f, 8, 7), "iron_ore", 0, 0.4)
  run(f, 0.6)
  t.ok((fur.inbuf.iron_ore or 0) + (fur.progress > 0 and 1 or 0) >= 1, "Reach 2: it reached over")
end


T["Level 2: an upgrade kit is crafted from the tier below and built on top of it"] = function(t)
  local f = setup({ coal = 50, gear = 10, copper_plate = 10 })
  local open = { unlocked = { geared_drill = true, fast_belt = true } }
  local d = Build.place(f, "burner_drill", 2, 2, 1)
  t.eq(f.kits.burner_drill, 4)
  -- crafting the upgrade takes a Burner Drill kit as an ingredient
  t.ok(Factory.queueCraft(f, "geared_drill"))
  t.eq(f.kits.burner_drill, 3, "a drill kit went into it")
  run(f, 1.1)
  t.eq(Factory.kitCount(f, "geared_drill"), 1)
  local g = Build.place(f, "geared_drill", 2, 2, 3, open)
  t.ok(g, "built on top")
  t.eq(g.type, "burner_drill"); t.eq(g.tier, 2); t.eq(Factory.kind(g), "geared_drill")
  t.eq(g.rot, 1, "keeps the old one's facing")
  t.eq(f.kits.burner_drill, 4, "the old drill's kit came back")
  t.eq(Factory.at(f, 3, 3), g)
  -- it's saved as what it is
  local data = Factory.serialize(f)
  local f2 = Factory.restore(f.world, data)
  local back = Factory.at(f2, 2, 2)
  t.eq(back.tier, 2); t.eq(Factory.kind(back), "geared_drill")
  -- removing it gives back a Geared Drill kit
  t.ok(Build.deconstruct(f, g)); t.eq(Factory.kitCount(f, "geared_drill"), 1)
end

T["Level 2: Fast Belts move twice as fast; a Geared Drill mines twice as fast"] = function(t)
  local f = setup()
  belt(f, 10, 9, 19, 9)
  Belts.accept(f, Factory.at(f, 10, 9), "stone", 3, 0)
  run(f, 10 / Belts.SPEED + 0.3)
  t.eq(Factory.count(f, "stone"), 1, "conveyors: ~6.7 s")
  local g = setup()
  g.kits.fast_belt = 20
  local s = Build.newStroke("fast_belt", 1)
  for x = 10, 19 do Build.strokeTo(g, s, x, 9, { unlocked = { fast_belt = true } }) end
  Belts.accept(g, Factory.at(g, 10, 9), "stone", 3, 0)
  run(g, 10 / Belts.SPEED / 2 + 0.3)
  t.eq(Factory.count(g, "stone"), 1, "fast belts: half the time")
  -- drills
  local h = setup({ coal = 50 })
  h.kits.geared_drill = 1
  local d = Build.place(h, "geared_drill", 2, 2, 1, { unlocked = { geared_drill = true } })
  local chest = Build.place(h, "chest", 4, 2, 0)
  run(h, 10.1)
  t.eq(chest.store.iron_ore, 10, "1 ore a second (a Burner Drill: one every 2 s)")
end

T["Level 2: stackable upgrades add up"] = function(t)
  local Research = require("src.sim.research")
  local r = Research.new(2)
  r.levels.drill_speed, r.levels.growth = 2, 1
  local m = Research.multipliers(r)
  t.eq(m.drill, 1.5); t.near(m.grow, 1.2, 1e-9); t.eq(m.furnace, 1); t.eq(m.library, 1)
  t.eq(Research.costAt("drill_speed", 2), 2 * Research.costAt("drill_speed", 1), "each level costs twice the last")
end

return T
