local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Sim = require("src.sim.sim")
local Farm = require("src.sim.farm")
local Water = require("src.sim.water")
local Storage = require("src.platform.storage")

local T = {}

local OPEN = { unlocked = { water_pump = true, pipe = true, pipe_ug = true, irrigator = true, harvester = true } }

-- 30x20 grass world, Core at (20,8), a pond at x 0..2, y 0..5; sand at (10,15)
local function setup(items)
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  for y = 0, 5 do for x = 0, 2 do World.setTile(w, x, y, World.WATER) end end
  World.setTile(w, 10, 15, World.SAND)
  World.setOre(w, 12, 15, World.IRON)
  local kits = { greenhouse = 2, water_pump = 3, pipe = 99, pipe_ug = 6, irrigator = 2, harvester = 2, chest = 3, conveyor = 20 }
  local f = Factory.new(w, { startingKits = kits, startingItems = items or { pip_seed = 20 } })
  return f, w
end

local function run(f, seconds) for _ = 1, math.floor(seconds * 60 + 0.5) do Sim.advance(f, 1 / 60) end end

local function pipeLine(f, x0, y0, x1, y1)
  local s = Build.newStroke("pipe", nil)
  local x, y = x0, y0
  Build.strokeTo(f, s, x, y, OPEN)
  while x ~= x1 do x = x + (x1 > x and 1 or -1); Build.strokeTo(f, s, x, y, OPEN) end
  while y ~= y1 do y = y + (y1 > y and 1 or -1); Build.strokeTo(f, s, x, y, OPEN) end
end

T["till grass or sand; nothing gets built on farmland"] = function(t)
  local f = setup()
  t.ok(Farm.till(f, 5, 15)); t.ok(Farm.till(f, 10, 15), "sand too")
  local ok, why = Farm.till(f, 1, 1); t.eq(ok, false); t.eq(why, "Water")
  ok, why = Farm.till(f, 12, 15); t.eq(ok, false); t.eq(why, "Ore")
  local e, why2 = Build.place(f, "chest", 5, 15, 0)
  t.eq(e, nil); t.eq(why2, "Farmland")
  t.ok(Build.place(f, "chest", 6, 15, 0), "grass next to it is fine")
  t.ok(Farm.clear(f, 5, 15), "B turns it back to grass")
  t.ok(Build.place(f, "chest", 5, 15, 0))
end

T["a Pip plant grows only on wet farmland, ripens in 20 s and gives 3 seeds"] = function(t)
  local f = setup({ pip_seed = 1 })
  Farm.till(f, 5, 15)
  t.ok(Farm.plant(f, 5, 15, "pip")); t.eq(Factory.count(f, "pip_seed"), 0, "planting uses a seed")
  local ok, why = Farm.plant(f, 6, 15, "pip"); t.eq(ok, false); t.eq(why, "Till it first")
  run(f, 30)
  t.eq(Farm.tile(f, 5, 15).crop.t, 0, "dry: no growth")
  t.ok(Farm.water(f, 5, 15, function() return true end))
  run(f, 11); t.eq(Farm.stage(Farm.tile(f, 5, 15).crop), 1, "young at the halfway mark")
  run(f, 10); t.ok(Farm.ripe(Farm.tile(f, 5, 15).crop))
  local seed, n = Farm.harvest(f, 5, 15)
  t.eq(seed, "pip_seed"); t.eq(n, 3)
  t.eq(Farm.tile(f, 5, 15).wet, false, "harvesting dries the tile")
  t.eq(Farm.tile(f, 5, 15).crop, nil)
end

T["the Greenhouse grows a seed every 4 s by day, every 8 s at night (playtest #8)"] = function(t)
  local f = setup({})
  local g = Build.place(f, "greenhouse", 10, 10, 1)
  g.recipe = "pip_seed"
  f.dark = 0
  run(f, 4.2); t.eq(g.outbuf.pip_seed, 1)
  f.dark = 1
  run(f, 4); t.eq(g.outbuf.pip_seed, 1, "half speed at night")
  run(f, 4.2); t.eq(g.outbuf.pip_seed, 2)
end

T["a pump on the shore fills its pipes; the Core connected to them lets you water by hand"] = function(t)
  local f = setup()
  local pump = Build.place(f, "water_pump", 3, 3, 0, OPEN)
  t.ok(pump, "next to water")
  local e, why = Build.place(f, "water_pump", 8, 8, 0, OPEN)
  t.eq(e, nil); t.eq(why, "Needs water next to it")
  pipeLine(f, 4, 3, 4, 9)
  run(f, 2)
  local net = Water.netOf(f, pump)
  t.eq(net.cap, 7 * Water.CAP); t.near(net.amount, 40, 1, "20 a second")
  t.eq(Water.coreNet(f), nil, "the Core isn't connected yet")
  Farm.till(f, 5, 15)
  local ok, why2 = Farm.water(f, 5, 15, Water.coreSource(f)); t.eq(ok, false); t.eq(why2, "No water")
  pipeLine(f, 5, 9, 19, 9)                                  -- on to the Core's west side
  t.ok(Water.coreNet(f), "connected")
  run(f, 20)
  t.ok(Farm.water(f, 5, 15, Water.coreSource(f)), "watering by hand works now")
end

T["joining and splitting networks shares the water out"] = function(t)
  local f = setup()
  Build.place(f, "water_pump", 3, 3, 0, OPEN)
  pipeLine(f, 4, 3, 7, 3)
  run(f, 20)
  local a = Water.netOf(f, Factory.at(f, 4, 3))
  t.eq(a.amount, 4 * Water.CAP, "full")
  pipeLine(f, 9, 3, 12, 3)                                  -- a separate, dry line
  local b = Water.netOf(f, Factory.at(f, 10, 3))
  t.eq(b.amount, 0)
  Build.place(f, "pipe", 8, 3, 0, OPEN)                       -- join them
  local j = Water.netOf(f, Factory.at(f, 4, 3))
  t.eq(j, Water.netOf(f, Factory.at(f, 12, 3)), "one network")
  t.eq(j.amount, 4 * Water.CAP, "same water, more room")
  Build.deconstruct(f, Factory.at(f, 8, 3))                   -- split again
  local left, right = Water.netOf(f, Factory.at(f, 4, 3)), Water.netOf(f, Factory.at(f, 12, 3))
  t.ok(left ~= right)
  t.near(left.amount + right.amount, 4 * Water.CAP - Water.CAP * 4 / 9, 1, "the removed pipe's share is gone")
end

T["underground pipes pair up to 5 tiles apart, under anything, and join only at the back"] = function(t)
  local f = setup()
  Build.place(f, "water_pump", 3, 3, 0, OPEN)
  pipeLine(f, 4, 3, 5, 3)
  local a = Build.place(f, "pipe_ug", 6, 3, Build.autoFacing(f, "pipe_ug", 6, 3), OPEN)
  t.eq(a.rot, 1, "the entrance faces away from the pipe feeding it")
  for x = 7, 10 do Build.place(f, "chest", x, 3, 0) end      -- in the way above ground
  local b = Build.place(f, "pipe_ug", 11, 3, Build.autoFacing(f, "pipe_ug", 11, 3), OPEN)
  t.eq(b.rot, 3, "the exit faces back at the entrance")
  t.eq(Water.partner(f, a), b)
  pipeLine(f, 12, 3, 13, 3)
  t.eq(Water.netOf(f, Factory.at(f, 13, 3)), Water.netOf(f, Factory.at(f, 4, 3)), "connected under the chests")
  Build.place(f, "pipe", 11, 4, 0, OPEN)                       -- touching the side of the exit
  t.ok(Water.netOf(f, Factory.at(f, 11, 4)) ~= Water.netOf(f, b), "sides don't connect")
  -- too far: 7 tiles apart
  local c = Build.place(f, "pipe_ug", 3, 12, 1, OPEN)
  local d = Build.place(f, "pipe_ug", 10, 12, 3, OPEN)
  t.eq(Water.partner(f, c), nil)
end

T["an Irrigator keeps farmland within 2 tiles wet, using water"] = function(t)
  local f = setup()
  Build.place(f, "water_pump", 3, 3, 0, OPEN)
  pipeLine(f, 4, 3, 4, 12)
  local irr = Build.place(f, "irrigator", 5, 12, 0, OPEN)
  for x = 6, 7 do Farm.till(f, x, 12) end
  Farm.till(f, 8, 12)                                         -- 3 tiles away: out of range (playtest #2)
  run(f, 10)
  t.ok(Farm.tile(f, 6, 12).wet and Farm.tile(f, 7, 12).wet)
  t.eq(Farm.tile(f, 8, 12).wet, false, "out of reach")
  t.eq(irr.status, "idle", "nothing left to water")
end

T["the Harvester picks ripe plants, replants them and spits the seeds out"] = function(t)
  local f = setup({ pip_seed = 4 })
  local h = Build.place(f, "harvester", 10, 10, 1, OPEN)      -- spout east
  local chest = Build.place(f, "chest", 12, 10, 0)
  for x = 8, 9 do
    Farm.till(f, x, 13); Farm.plant(f, x, 13, "pip"); Farm.water(f, x, 13, function() return true end)
  end
  run(f, 61)
  run(f, 3)
  t.eq(chest.store.pip_seed, 4, "two plants x (3 - 1 replanted)")
  t.ok(Farm.tile(f, 8, 13).crop and Farm.tile(f, 8, 13).crop.t < 5, "replanted")
  t.eq(Farm.tile(f, 8, 13).wet, false, "and dry until watered again")
end

T["farms and pipe water survive a save"] = function(t)
  local f, w = setup()
  Build.place(f, "water_pump", 3, 3, 0, OPEN)
  pipeLine(f, 4, 3, 6, 3)
  run(f, 3)
  Farm.till(f, 5, 15); Farm.plant(f, 5, 15, "pip"); Farm.water(f, 5, 15, function() return true end)
  run(f, 10)
  local amount = Water.netOf(f, Factory.at(f, 4, 3)).amount
  local data = Storage.deserialize(Storage.serialize(Factory.serialize(f)))
  local g = Factory.restore(w, data)
  t.ok(Farm.tile(g, 5, 15).wet); t.near(Farm.tile(g, 5, 15).crop.t, 10, 0.2)
  t.near(Water.netOf(g, Factory.at(g, 4, 3)).amount, amount, 0.5)
end


T["Level 2: Sprouts grow only in wet, fertilized soil; harvesting uses the Minerals"] = function(t)
  local f = setup({ sprout_seed = 2, minerals = 2 })
  Farm.till(f, 5, 5)
  Farm.water(f, 5, 5, function() return true end)
  local ok, why = Farm.plant(f, 5, 5, "sprout")
  t.eq(ok, false); t.eq(why, "Fertilize it first")
  t.ok(Farm.fertilize(f, 5, 5))
  t.eq(Factory.count(f, "minerals"), 1)
  t.ok(Farm.plant(f, 5, 5, "sprout"))
  run(f, 20)
  t.eq(Farm.ripe(Farm.tile(f, 5, 5).crop), false, "not after 20 s")
  run(f, 11)
  local seed, n = Farm.harvest(f, 5, 5)
  t.eq(seed, "sprout_seed"); t.eq(n, 3)
  t.eq(Farm.tile(f, 5, 5).fert, nil, "the Minerals are used up")
end

T["Level 2: water + Minerals prepare withered ground; a Grass Seed spreads a tile a second"] = function(t)
  local Regrow = require("src.sim.regrow")
  local World = require("src.sim.world")
  local f = setup({ minerals = 30, grass_seed = 1, salt = 2 })
  local w = f.world
  for y = 3, 9 do for x = 3, 9 do World.setWithered(w, x, y, true) end end
  local water = function() return true end
  -- prepare a plus shape around (6, 6) plus one far tile (out of range)
  local tiles = { { 6, 6 }, { 5, 6 }, { 7, 6 }, { 6, 5 }, { 6, 7 }, { 8, 6 } }
  for _, p in ipairs(tiles) do
    t.ok(Regrow.water(f, p[1], p[2], water)); t.ok(Regrow.fertilize(f, p[1], p[2]))
  end
  t.eq(Build.place(f, "chest", 5, 6, 0), nil, "nothing builds on prepared ground")
  local ok, why = Regrow.plant(f, 3, 3)
  t.eq(ok, false); t.eq(why, "Water it first")
  local ev = {}
  t.ok(Regrow.plant(f, 6, 6, ev))
  t.eq(World.withered(w, 6, 6), false, "the seed's tile is grass at once")
  local grown = 0
  for _ = 1, 3 * 60 do Regrow.update(f, 1 / 60, ev) end
  for _, p in ipairs(tiles) do if not World.withered(w, p[1], p[2]) then grown = grown + 1 end end
  t.eq(grown, 4, "a tile a second: the seed + 3 more after 3 s")
  for _ = 1, 3 * 60 do Regrow.update(f, 1 / 60, ev) end
  for _, p in ipairs(tiles) do t.eq(World.withered(w, p[1], p[2]), false) end
  t.ok(World.withered(w, 4, 4), "unprepared ground stays withered")
  t.ok(Build.place(f, "chest", 5, 6, 0), "and it's ordinary grass now")
  -- salt makes a firebreak
  t.ok(Regrow.salt(f, 12, 12)); t.ok(World.withered(w, 12, 12))
end

T["Level 2: a Bloom Sprinkler waters and fertilizes withered ground near it"] = function(t)
  local Regrow = require("src.sim.regrow")
  local World = require("src.sim.world")
  local Machines = require("src.sim.machines")
  local f = setup()
  Build.place(f, "water_pump", 3, 3, 0, OPEN)
  pipeLine(f, 4, 3, 4, 12)
  f.kits.bloom_sprinkler = 1
  local b = Build.place(f, "bloom_sprinkler", 5, 12, 0, { unlocked = { bloom_sprinkler = true } })
  t.ok(b, "placed")
  b.inbuf = { minerals = 5 }
  World.setWithered(f.world, 7, 12, true)
  run(f, 10)
  local p = Regrow.prep(f, 7, 12)
  t.ok(p and p.wet and p.fert, "prepared")
  t.eq(b.inbuf.minerals, 4)
end
return T
