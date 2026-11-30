local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Sim = require("src.sim.sim")
local Smog = require("src.sim.smog")
local Blight = require("src.sim.blight")
local Enemies = require("src.sim.enemies")
local Threats = require("src.sim.threats")
local Laser = require("src.game.laser")
local Storage = require("src.platform.storage")

local T = {}

local CFG = { creepPerSmog = 1, creepGrowth = 0, anger = 10, attackCooldown = 5, attackSize = { 2, 2 },
              wave = { base = 2, perNight = 2, jitter = 0 } }

-- 40x24 grass world, Core at (30,10); a Blight patch in the west (x 0..4) with a Heart at (2,12)
local function setup(mode, kits)
  local w = World.new(40, 24)
  w.core = { x = 30, y = 10 }
  for y = 0, 23 do for x = 0, 4 do World.setBlight(w, x, y, true) end end
  w.hearts = { { x = 2, y = 12 } }
  local all = { conveyor = 99, burner_drill = 5, stone_furnace = 5, bramble_hedge = 99, pebble_thrower = 2, chest = 5 }
  for k, v in pairs(kits or {}) do all[k] = v end
  local f = Factory.new(w, { startingKits = all, startingItems = { coal = 500 } })
  f.threats = Threats.new(f, mode, CFG, 3)
  return f, w
end

local function run(f, seconds)
  local all = {}
  for _ = 1, math.floor(seconds * 60 + 0.5) do
    for _, e in ipairs((Sim.advance(f, 1 / 60))) do all[#all + 1] = e end
  end
  return all
end

local function count(events, kind)
  local n = 0
  for _, e in ipairs(events) do if e.kind == kind then n = n + 1 end end
  return n
end

local OPEN = { unlocked = { bramble_hedge = true, pebble_thrower = true } }

T["smog spreads to neighbouring cells and the land absorbs it"] = function(t)
  local w = World.new(40, 40)
  local s = Smog.new(w)
  Smog.emit(s, 20, 20, 100)
  Smog.step(s, w)
  t.ok(Smog.at(s, 24, 20) > 0, "a neighbour got some")
  local sum = 0
  for _, v in ipairs(s.v) do sum = sum + v end
  t.ok(sum < 100 and sum > 90, "a little absorbed: " .. sum)
  for _ = 1, 300 do Smog.step(s, w) end
  sum = 0
  for _, v in ipairs(s.v) do sum = sum + v end
  t.ok(sum < 5, "mostly gone after 5 minutes: " .. sum)
end

T["Peaceful: the Blight never grows, however smoggy"] = function(t)
  local f, w = setup(1)
  for _ = 1, 60 do Smog.emit(f.threats.smog, 8, 12, 20); run(f, 1) end
  t.eq(#f.threats.blight.added, 0)
  t.eq(#f.threats.enemies.list + #f.threats.enemies.pending, 0, "and sends nothing")
end

T["Creeping: the Blight grows toward the smog, under buildings (which wither), not onto water"] = function(t)
  local f, w = setup(2)
  f.threats.blight.cfg = { creepPerSmog = 1, creepGrowth = 0 }    -- no attacks in this test
  World.setTile(w, 5, 2, World.WATER)
  local chest = Build.place(f, "chest", 5, 12, 0)
  for _ = 1, 30 do Smog.emit(f.threats.smog, 8, 12, 5); run(f, 1) end
  local b = f.threats.blight
  t.ok(#b.added > 5, "it grew: " .. #b.added)
  local near = 0                                  -- the smog's cell spans rows 12..15
  for y = 12, 15 do for x = 5, 7 do if World.blight(w, x, y) then near = near + 1 end end end
  t.ok(near >= 3, "toward the smog: " .. near)
  t.ok(World.blight(w, 5, 12), "it creeps under the chest (D63)")
  t.ok(chest.hp and chest.hp < 8, "which slowly withers")
  t.eq(World.blight(w, 5, 2), false, "not onto water")
end

T["Bramble Hedges hold the Blight back"] = function(t)
  local f, w = setup(2)
  f.threats.blight.cfg = { creepPerSmog = 1, creepGrowth = 0 }    -- creep only, no attacks
  for y = 0, 23 do Build.place(f, "bramble_hedge", 5, y, 0, OPEN) end
  for _ = 1, 30 do Smog.emit(f.threats.smog, 8, 12, 5); run(f, 1) end
  for y = 0, 23 do t.eq(World.blight(w, 6, y), false, "row " .. y) end
end

T["an angry Heart sends Smoglings, then cools down"] = function(t)
  local f = setup(2)
  local events = {}
  for _ = 1, 4 do Smog.emit(f.threats.smog, 6, 12, 40); for _, e in ipairs(run(f, 1)) do events[#events + 1] = e end end
  t.eq(count(events, "attack"), 1, "one attack (cooldown)")
  for _, e in ipairs(run(f, 3)) do events[#events + 1] = e end
  t.eq(count(events, "spawn"), 2, "two Smoglings came out")
end

T["Smoglings walk to a working burner and chew on it until it's gone"] = function(t)
  local f, w = setup(2)
  World.setOre(w, 20, 12, World.IRON)
  local drill = Build.place(f, "burner_drill", 20, 12, 1)
  run(f, 1)
  t.eq(drill.status, "working")
  Enemies.spawn(f.threats.enemies, "smogling", 8 * 16, 12 * 16)
  local events = run(f, 20)
  t.ok(count(events, "hit") > 0, "it reached the drill and bit it")
  run(f, 20)
  t.eq(Factory.at(f, 20, 12), nil, "destroyed")
  t.eq(f.kits.burner_drill, 4, "its kit is lost (5 - 1 placed)")
end

T["Smoglings go around a hedge when they can, and through it when they can't"] = function(t)
  local f, w = setup(2)
  World.setOre(w, 20, 12, World.IRON)
  Build.place(f, "burner_drill", 20, 12, 1)
  for y = 10, 15 do Build.place(f, "bramble_hedge", 15, y, 0, OPEN) end      -- short wall
  local c = Enemies.spawn(f.threats.enemies, "smogling", 8 * 16, 12 * 16)
  run(f, 12)
  local hedgeHits = 0
  for _, e in ipairs(run(f, 10)) do if e.kind == "hit" and e.e.type == "bramble_hedge" then hedgeHits = hedgeHits + 1 end end
  t.eq(hedgeHits, 0, "walked around the short wall")
  -- now a full wall top to bottom
  local f2 = setup(2)
  World.setOre(f2.world, 20, 12, World.IRON)
  Build.place(f2, "burner_drill", 20, 12, 1)
  for y = 0, 23 do Build.place(f2, "bramble_hedge", 15, y, 0, OPEN) end
  Enemies.spawn(f2.threats.enemies, "smogling", 8 * 16, 12 * 16)
  local ev = run(f2, 15)
  local bit
  for _, e in ipairs(ev) do if e.kind == "hit" then bit = e.e.type end end
  t.eq(bit, "bramble_hedge", "has to chew through the hedge")
end

T["Smoglings walk around the Core to reach a polluter behind it"] = function(t)
  local w = World.new(40, 24); w.core = { x = 20, y = 10 }; w.hearts = {}
  local f = Factory.new(w, { startingKits = { burner_drill = 1 }, startingItems = { coal = 99 } })
  for y = 4, 5 do for x = 26, 27 do World.setOre(w, x, y, World.IRON) end end
  Build.place(f, "burner_drill", 26, 4, 0)
  f.threats = Threats.new(f, 2, {}, 1)
  Enemies.spawn(f.threats.enemies, "smogling", 21 * 16 + 8, 15 * 16 + 8)       -- just south of the Core
  local first
  for _, e in ipairs(run(f, 15)) do if e.kind == "hit" and not first then first = e.e.type end end
  t.eq(first, "burner_drill")
end

T["the Core falling is reported, not removed"] = function(t)
  local f = setup(2)
  f.core.hp = 2
  Enemies.spawn(f.threats.enemies, "smogling", 28 * 16 + 8, 11 * 16 + 8)
  local ev = run(f, 3)
  t.eq(count(ev, "corefall"), 1)
  t.ok(f.entities[f.core.id] ~= nil, "still there for the failure screen")
end

T["a Pebble Thrower takes ammo from its back and stops Smoglings"] = function(t)
  local f = setup(2)
  local pt = Build.place(f, "pebble_thrower", 20, 11, 3, OPEN)          -- faces west, back to the east
  local chest = Build.place(f, "chest", 22, 11, 0)
  chest.store.stone = 3
  run(f, 2)
  t.eq(chest.store.stone, 0, "vacuumed its ammo")
  local c = Enemies.spawn(f.threats.enemies, "smogling", 14 * 16, 12 * 16)
  local ev = run(f, 6)
  t.ok(count(ev, "throw") >= 2, "it threw pebbles")
  t.eq(count(ev, "killed"), 1, "the Smogling is gone")
  t.eq(#f.threats.enemies.list, 0)
end

T["Gold: each night's wave is bigger; Silver has none"] = function(t)
  local f = setup(3)
  t.eq(Threats.nightfall(f.threats, 1), 2)
  t.eq(Threats.nightfall(f.threats, 2), 4)
  local s = setup(2)
  t.eq(Threats.nightfall(s.threats, 1), 0)
end

T["the laser locks the nearest creature in range and B fires it"] = function(t)
  local f = setup(2)
  local en = f.threats.enemies
  local near = Enemies.spawn(en, "smogling", 100, 100)
  Enemies.spawn(en, "smogling", 140, 100)
  local far = Enemies.spawn(en, "smogling", 400, 100)
  local l = Laser.new()
  local held = {}
  local input = { down = function(_, a) return held[a] end, pressed = function(_, a) return held[a] == "p" end }
  local ev = {}
  t.eq(Laser.update(l, en, input, 1 / 60, 90, 100, false, 0, 0, ev), true, "B belongs to the laser")
  t.eq(l.target, near)
  held.cancel = "p"
  Laser.update(l, en, input, 1 / 60, 90, 100, false, 0, 0, ev)
  t.eq(near.hp, Enemies.KINDS.smogling.hp - Laser.DAMAGE, "one shot")
  held.cancel = true
  for _ = 1, 120 do Laser.update(l, en, input, 1 / 60, 90, 100, false, 0, 0, ev) end
  t.ok(near.dead, "held: keeps firing")
  t.eq(Laser.update(l, en, input, 1 / 60, 300, 300, false, 0, 0, ev), false, "nothing in range: B does its usual jobs")
  t.eq(Laser.update(l, en, input, 1 / 60, 90, 100, true, 30, 30, ev), false, "L2 breaks the lock")
  t.eq(Laser.update(l, en, input, 1 / 60, 90, 100, true, math.floor(far.x / 16), math.floor(far.y / 16), ev), true,
       "...but B shoots a creature under the cursor")
end

T["threats survive a save"] = function(t)
  local f, w = setup(3)
  for _ = 1, 10 do Smog.emit(f.threats.smog, 8, 12, 5); run(f, 1) end
  Enemies.spawn(f.threats.enemies, "smogling", 200, 150).hp = 2
  Threats.nightfall(f.threats, 2)
  local data = Storage.deserialize(Storage.serialize({ th = Threats.serialize(f.threats), f = Factory.serialize(f) }))
  -- a fresh world from the "seed" (the setup), then the save on top
  local f2, w2 = setup(3)
  f2 = Factory.restore(w2, data.f)
  f2.threats = Threats.new(f2, 3, CFG, 3, data.th)
  t.eq(#f2.threats.blight.added, #f.threats.blight.added)
  for _, idx in ipairs(f.threats.blight.added) do
    local x, y = (idx - 1) % w.w, math.floor((idx - 1) / w.w)
    t.ok(World.blight(w2, x, y), "blight restored")
  end
  t.eq(#f2.threats.enemies.list, 1); t.eq(f2.threats.enemies.list[1].hp, 2)
  t.eq(#f2.threats.enemies.pending, #f.threats.enemies.pending)
  t.eq(f2.threats.wave, 2)
end

T["crops the Blight reaches wither; Smoglings eat ripe plants"] = function(t)
  local Farm = require("src.sim.farm")
  local f, w = setup(2)
  f.threats.blight.cfg = { creepPerSmog = 1, creepGrowth = 0 }
  for y = 10, 14 do Farm.till(f, 5, y) end
  for _ = 1, 20 do Smog.emit(f.threats.smog, 8, 12, 5); run(f, 1) end
  local gone = 0
  for y = 10, 14 do if World.blight(w, 5, y) and not Farm.tile(f, 5, y) then gone = gone + 1 end end
  t.ok(gone > 0, "farmland under the Blight is lost")
  -- a Smogling crossing a ripe plant eats it
  local g = setup(2)
  g.farm.tiles[12 * g.world.w + 12 + 1] = { wet = true, crop = { id = "pip", t = 60 } }
  Enemies.spawn(g.threats.enemies, "smogling", 12 * 16 + 8, 12 * 16 + 8)
  run(g, 0.2)
  t.eq(Farm.tile(g, 12, 12).crop, nil, "eaten")
end

T["Bramble Hedges and the Core don't wither: the Blight can't creep under them"] = function(t)
  local f, w = setup(2)
  f.threats.blight.cfg = { creepPerSmog = 1, creepGrowth = 0 }
  local h = Build.place(f, "bramble_hedge", 5, 12, 0, OPEN)
  for _ = 1, 30 do Smog.emit(f.threats.smog, 8, 12, 5); run(f, 1) end
  t.eq(World.blight(w, 5, 12), false)
  t.eq(h.hp, nil, "untouched")
end


T["D68: Blight cut off from its Heart dies back into withered ground, a tile a second"] = function(t)
  local f, w = setup(1)                                          -- even in Peaceful
  for y = 0, 23 do World.setBlight(w, 3, y, false) end           -- cut the patch: x 4 is cut off
  World.setWithered(w, 3, 5, true)
  local died = 0
  for _ = 1, 10 do
    for _, e in ipairs(run(f, 1)) do if e.kind == "decay" then died = died + 1 end end
  end
  t.eq(died, 10, "one tile a second")
  run(f, 20)
  for y = 0, 23 do
    t.eq(World.blight(w, 4, y), false); t.ok(World.withered(w, 4, y), "withered, row " .. y)
  end
  t.ok(World.blight(w, 2, 12), "the part still joined to its Heart lives")
end

T["D68: the Blight never spreads onto withered ground, and likes farmland better than grass"] = function(t)
  local Farm = require("src.sim.farm")
  local f, w = setup(2)
  f.threats.blight.cfg = { creepPerSmog = 1, creepGrowth = 0 }
  for y = 0, 23 do if y ~= 12 then World.setWithered(w, 5, y, true) end end   -- one gap, at row 12
  for y = 10, 14 do Farm.till(f, 7, y) end
  t.eq(Blight.appetite(f, 12 * w.w + 7 + 1), 2, "farmland tastes better than grass")
  t.eq(Blight.appetite(f, 3 * w.w + 20 + 1), 1)
  f.farm.tiles[12 * w.w + 7 + 1].wet, f.farm.tiles[12 * w.w + 7 + 1].fert = true, true
  t.eq(Blight.appetite(f, 12 * w.w + 7 + 1), 3, "prepared ground tastes best")
  for _ = 1, 20 do Smog.emit(f.threats.smog, 8, 12, 5); run(f, 1) end
  for y = 0, 23 do if y ~= 12 then t.eq(World.blight(w, 5, y), false, "withered row " .. y) end end
  t.ok(World.blight(w, 5, 12), "through the gap")
  t.ok(World.blight(w, 7, 12), "and it went for the prepared ground")
end

T["D68: the Blight and withered ground are saved whole"] = function(t)
  local f, w = setup(2)
  World.setBlight(w, 10, 10, true)
  World.setWithered(w, 4, 4, true)
  local data = Storage.deserialize(Storage.serialize({ th = Threats.serialize(f.threats, w) }))
  local f2, w2 = setup(2)
  f2.threats = Threats.new(f2, 2, CFG, 3, data.th)
  t.ok(World.blight(w2, 10, 10)); t.ok(World.withered(w2, 4, 4)); t.eq(World.blight(w2, 4, 4), false)
end


T["Gold nights bring several waves, each a bunch of Smoglings (playtest #3)"] = function(t)
  local f = setup(3)
  local cfg = { wave = { waves = 3, wavesPerNight = 2, gap = 55, span = 165, base = 6, perNight = 3, perWave = 1,
                         jitter = 0 } }
  f.threats.cfg = cfg
  local n, size, waves = Threats.nightfall(f.threats, 2)
  t.eq(waves, 5, "night 2: 5 waves (3, 5, 7 ...)"); t.eq(size, 9)
  t.eq(n, 9 + 10 + 11 + 12 + 13, "each wave one bigger than the last")
  local ev = run(f, 3)
  t.eq(count(ev, "wave"), 1, "the first wave comes at once")
  ev = run(f, 33)
  t.eq(count(ev, "wave"), 1, "the next one ~33 s later (5 waves share the night)")
end


T["Level 2: prepared withered ground is the Blight's favourite food (D68)"] = function(t)
  local Regrow = require("src.sim.regrow")
  local f, w = setup(2)
  f.threats.blight.cfg = { creepPerSmog = 1, creepGrowth = 0 }
  for y = 0, 23 do World.setWithered(w, 5, y, true) end        -- a withered firebreak at x = 5...
  Factory.addItem(f, "minerals", 1)
  Regrow.water(f, 5, 20, function() return true end); Regrow.fertilize(f, 5, 20)   -- ...prepared at row 20
  for _ = 1, 15 do Smog.emit(f.threats.smog, 8, 12, 5); run(f, 1) end
  t.ok(World.blight(w, 5, 20), "it crossed where the ground was prepared")
  t.eq(World.blight(w, 5, 12), false, "but not through plain withered ground")
end
T["perf: the smog grid's Blight counts stay right without recounting the map; dying back still works"] = function(t)
  local Smog = require("src.sim.smog")
  local w = World.new(40, 24)
  w.core = { x = 30, y = 10 }
  for y = 0, 23 do for x = 0, 4 do World.setBlight(w, x, y, true) end end
  local s = Smog.new(w)
  Smog.step(s, w)                                   -- counts once
  World.setBlight(w, 5, 3, true); World.setBlight(w, 0, 0, false); World.setWithered(w, 1, 1, true)
  World.setBlight(w, 5, 3, true)                    -- (no change: no double count)
  local cached = {}
  for i, n in ipairs(s.cover.blight) do cached[i] = n end
  w.smogCover = nil
  Smog.step(s, w)                                   -- forced full recount
  for i, n in ipairs(s.cover.blight) do t.eq(cached[i], n, "cell " .. i) end
  -- decay: nothing cut off, so later checks skip; cutting a patch off makes it die back
  local b = Blight.new(w, 2, {}, 1)
  w.hearts = { { x = 2, y = 12 } }
  b = Blight.new(w, 2, {}, 1)
  t.eq(Blight.decay(b, w, 1.0, {}), 0)
  t.eq(Blight.decay(b, w, 1.0, {}), 0, "skipped: nothing changed")
  World.setBlight(w, 20, 20, true)                  -- a lone tile, cut off from the Heart
  t.eq(Blight.decay(b, w, 1.0, {}), 1, "it dies back")
end

return T
