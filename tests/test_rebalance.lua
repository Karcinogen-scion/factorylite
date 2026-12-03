-- Playtest #8 (D112): slower drills and furnaces (fuel per item made, so an item costs
-- the Coal it did before), Level 0 keeps the old speeds, and ore that wears down.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Machines = require("src.sim.machines")
local Sim = require("src.sim.sim")
local T = {}

local function setup(items, ore)
  local w = World.new(40, 30)
  w.core = { x = 12, y = 8 }
  for y = 2, 5 do for x = 2, 5 do World.setOre(w, x, y, ore or World.IRON) end end
  local f = Factory.new(w, { startingKits = { burner_drill = 2, electric_drill = 1, stone_furnace = 2, chest = 2 },
                             startingItems = items or { coal = 100 } })
  return f, w
end
local function run(f, s) for _ = 1, math.floor(s * 60 + 0.5) do Sim.advance(f, 1 / 60) end end

T["drill speeds per ore: iron 6.7x slower, stone 2.7x, coal the same (playtest #9)"] = function(t)
  local f = setup()
  t.near(Machines.mineTime(f, "iron_ore"), 13.333, 0.01); t.near(Machines.mineTime(f, "copper_ore"), 13.333, 0.01)
  t.near(Machines.mineTime(f, "salt_rock"), 13.333, 0.01); t.near(Machines.mineTime(f, "stone"), 5.333, 0.01)
  t.eq(Machines.mineTime(f, "coal"), 2)
  f.classic = true
  t.eq(Machines.mineTime(f, "iron_ore"), 2, "Level 0 keeps the old speed")
end

T["25% per ore tile, times its richness: an Electric Drill on 9 fresh tiles runs at 281%"] = function(t)
  local f = setup()
  local _, rate = Machines.drillRate(f, 2, 2, 2)
  t.near(rate, 4 * 0.25 * 1.25, 1e-9, "a Burner Drill on 4 fresh tiles: 125%")
  for y = 2, 6 do for x = 2, 6 do World.setOre(f.world, x, y, World.IRON) end end
  _, rate = Machines.drillRate(f, 2, 2, 3)
  t.near(rate, 9 * 0.25 * 1.25, 1e-9)
  -- the user's example: tiles at 1.5, 1.0 and 0.75 (as richness) give 0.8125
  f.world.richFlat = nil
  local w = World.new(10, 10)
  w.richFlat = nil
  local g = Factory.new(w, { startingItems = {} })
  World.setOre(w, 1, 1, World.IRON); World.setOre(w, 2, 1, World.IRON); World.setOre(w, 1, 2, World.IRON)
  local old = World.richness
  World.richness = function(_, x, y) return (x == 1 and y == 1) and 1.5 or (x == 2 and 1.0 or 0.75) end
  local _, r = Machines.drillRate(g, 1, 1, 2)
  World.richness = old
  t.near(r, 0.8125, 1e-9)
end

T["a furnace takes 6.7 s a plate; a furnace kit costs 6 Stone"] = function(t)
  t.eq(require("data.buildings").stone_furnace.kit.stone, 6)
  local f = setup({ coal = 100, iron_ore = 10 })
  local fur = Build.place(f, "stone_furnace", 20, 10, 1)
  local chest = Build.place(f, "chest", 22, 10, 0)
  Machines.setRecipe(f, fur, "iron_plate"); Machines.loadFromCore(f, fur)
  run(f, 6.4); t.eq(chest.store.iron_plate, nil, "not yet")
  run(f, 0.6); t.eq(chest.store.iron_plate, 1)
end

T["fuel is used per item: a plate costs the Coal it did before (about 0.4)"] = function(t)
  local f = setup({ coal = 100, iron_ore = 40 })
  f.world.richFlat = 1
  local fur = Build.place(f, "stone_furnace", 20, 10, 1)
  local chest = Build.place(f, "chest", 22, 10, 0)
  Machines.setRecipe(f, fur, "iron_plate"); Machines.loadFromCore(f, fur)
  local coal0 = Factory.count(f, "coal")
  run(f, 67)
  local plates = chest.store.iron_plate or 0
  local used = coal0 - Factory.count(f, "coal")
  t.eq(plates, 10, "10 plates in 67 s")
  t.ok(used >= 2 and used <= 3, ("furnace: about 0.2 Coal a plate, %d Coal for %d"):format(used, plates))
  -- a drill: 0.2 Coal an ore at 100%
  local g = setup({ coal = 100 })
  g.world.richFlat = 1
  Build.place(g, "burner_drill", 2, 2, 1)
  local ch = Build.place(g, "chest", 4, 2, 0)
  local c0 = Factory.count(g, "coal")
  run(g, 134)
  t.eq(ch.store.iron_ore, 10, "1 ore every 13.3 s at 100%")
  local u = c0 - Factory.count(g, "coal")
  t.ok(u >= 2 and u <= 3, "drill: about 0.2 Coal an ore, used " .. u)
end

T["Level 0 keeps the old speeds"] = function(t)
  local level = require("data.levels.level00")
  t.eq(level.classicSpeeds, true)
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  local f = Factory.new(w, level)
  t.eq(f.classic, true)
  f.items.iron_ore, f.items.coal = 5, 50
  f.kits.stone_furnace, f.kits.chest = 1, 1
  local fur = Build.place(f, "stone_furnace", 10, 10, 1)
  local chest = Build.place(f, "chest", 12, 10, 0)
  Machines.setRecipe(f, fur, "iron_plate"); Machines.loadFromCore(f, fur)
  run(f, 2.2)
  t.eq(chest.store.iron_plate, 1, "a plate in 2 s")
end

T["ore wears down: 1.25 to 0.75 over 30 ± 7 items (far: 1.5 to 1.0), and stays there"] = function(t)
  local w = World.new(80, 80)
  w.core = { x = 10, y = 10 }
  local lim = World.wearLimit(w, 12, 12)
  t.ok(lim >= 23 and lim <= 37, "limit " .. lim)
  local seen = {}
  for x = 0, 40 do seen[World.wearLimit(w, x, 3)] = true end
  local kinds = 0; for _ in pairs(seen) do kinds = kinds + 1 end
  t.ok(kinds >= 5, "the limit varies from tile to tile")
  t.near(World.richness(w, 12, 12), 1.25, 1e-9)
  for _ = 1, math.floor(lim / 2) do World.mine(w, 12, 12) end
  t.ok(World.richness(w, 12, 12) < 1.05 and World.richness(w, 12, 12) > 0.95, "halfway: about 1.0")
  for _ = 1, lim * 2 do World.mine(w, 12, 12) end
  t.near(World.richness(w, 12, 12), 0.75, 1e-9, "the floor, for good")
  t.near(World.richness(w, 60, 60), 1.5, 1e-9, "far from the Core: richer")
  for _ = 1, 100 do World.mine(w, 60, 60) end
  t.near(World.richness(w, 60, 60), 1.0, 1e-9)
end

T["a drill wears its richest tile first, and the wear is saved"] = function(t)
  local f = setup()
  local d = Build.place(f, "burner_drill", 2, 2, 1)
  local ch = Build.place(f, "chest", 4, 2, 0)
  run(f, 4 * 11)                                            -- about 4 ore at 125%
  local n = ch.store.iron_ore or 0
  t.ok(n >= 3, "mined " .. n)
  local worn = 0
  for y = 2, 3 do for x = 2, 3 do if World.minedAt(f.world, x, y) > 0 then worn = worn + 1 end end end
  t.eq(worn, math.min(4, n), "each ore came from the richest tile, so they wear evenly")
  local data = Factory.serialize(f)
  local g = Factory.restore(World.new(40, 30), data)
  t.eq(World.minedAt(g.world, 2, 2), World.minedAt(f.world, 2, 2))
end

T["the Core holds 100 of each: a full Core backs the belt up and the machine rests"] = function(t)
  local Belts = require("src.sim.belts")
  local f = setup({ coal = 100, iron_plate = 99, iron_ore = 30 })
  t.eq(Factory.CAP, 100)
  t.ok(Factory.coreAccepts(f, "iron_plate")); t.eq(Factory.room(f, "iron_plate"), 1)
  local fur = Build.place(f, "stone_furnace", 10, 9, 1)     -- spout east into the Core at x = 12
  Machines.setRecipe(f, fur, "iron_plate"); Machines.loadFromCore(f, fur)
  run(f, 60)
  t.eq(Factory.count(f, "iron_plate"), 100, "stops at 100")
  t.eq(fur.status, "corefull", "resting, not broken")
  local coal = Factory.count(f, "coal")
  run(f, 30)
  t.eq(Factory.count(f, "coal"), coal, "a resting machine burns no Coal")
  -- spend some: it starts again
  Factory.takeItem(f, "iron_plate", 30)
  run(f, 25)
  t.ok(Factory.count(f, "iron_plate") > 70, "back to work")
  -- building kits aren't capped; things put back by hand may go over
  for _ = 1, 150 do Factory.receive(f, "kit:conveyor") end
  t.eq(f.kits.conveyor, 150)
  Factory.addItem(f, "stone", 100)
  Factory.receive(f, "stone", true)
  t.eq(Factory.count(f, "stone"), 101, "by hand: over the cap")
  t.eq(Factory.coreAccepts(f, "stone"), false)
end

T["an accepted Request's item is still taken when the Core is full (the Archivist has it)"] = function(t)
  local f = setup({ iron_plate = 100 })
  t.eq(Factory.coreAccepts(f, "iron_plate"), false)
  f.reqWant = { iron_plate = 2 }
  t.ok(Factory.coreAccepts(f, "iron_plate"))
  Factory.receive(f, "iron_plate"); Factory.receive(f, "iron_plate")
  t.eq(Factory.count(f, "iron_plate"), 100, "not stored")
  t.eq(f.delivered.iron_plate, 2, "but counted for the Request")
  t.eq(Factory.coreAccepts(f, "iron_plate"), false, "the Request has what it needs")
end

return T
