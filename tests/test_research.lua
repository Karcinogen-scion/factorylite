local Research = require("src.sim.research")
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Sim = require("src.sim.sim")
local Storage = require("src.platform.storage")

-- These tests check how research works, not the balance: run them on the
-- original Level 1 costs (playtest #4 tripled the real ones).
local OLD_COSTS = { cultivation = 5, irrigation = 8, harvesting = 10, lamps = 4, bramble_hedge = 5,
                    pebble_thrower = 10, drone_tuneup = 8, victory_1 = 60 }
-- D80 moved Level 1's research to Grassland Samples spent in the Core; Seed
-- Libraries (Level 2) still study seeds, so these tests run them on Pip Seeds.
local function oldCosts(fn)
  return function(t)
    local saved, seeds = {}, {}
    for id, c in pairs(OLD_COSTS) do
      local d = Research.def(id)
      saved[id], seeds[id] = d.cost, d.seed
      d.cost, d.seed = c, "pip_seed"
    end
    local ok, err = pcall(fn, t)
    for id, c in pairs(saved) do Research.def(id).cost = c; Research.def(id).seed = seeds[id] end
    if not ok then error(err, 0) end
  end
end

local T = {}

-- 30x20 world, Core at (20,8), with `n` Seed Libraries placed in a row
local function setup(n)
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  local f = Factory.new(w, { startingKits = { seed_library = n or 1 } })
  f.research = Research.new(1)
  local libs = {}
  for i = 1, n or 1 do libs[i] = Build.place(f, "seed_library", 2 + (i - 1) * 3, 2, 0) end
  return f, libs
end

local function run(f, seconds)
  local all = {}
  for _ = 1, math.floor(seconds * 60 + 0.5) do
    local events = Sim.advance(f, 1 / 60)
    for _, e in ipairs(events) do all[#all + 1] = e end
  end
  return all
end

local function feed(lib, n) lib.inbuf = lib.inbuf or {}; lib.inbuf.pip_seed = (lib.inbuf.pip_seed or 0) + n end

T["Level 1 tree: eight techs to research; Level 2 techs stay hidden"] = function(t)
  local r = Research.new(1)
  t.eq(Research.state(r, "pip_seed"), "done", "Pip Seed is known from the start")
  t.eq(Research.state(r, "bramble_hedge"), "available")
  t.eq(Research.state(r, "pebble_thrower"), "locked", "needs Hedges")
  t.eq(Research.state(r, "cultivation"), "available")
  t.eq(Research.state(r, "victory_1"), "locked", "Victory needs Cultivation (D63), not the side techs")
  t.eq(Research.state(r, "long_suction"), "capped")
  local ok, why = Research.enqueue(r, "long_suction")
  t.eq(ok, false); t.eq(why, "LEVEL 2")
  local vis = table.concat(Research.visible(r), ",")
  t.eq(vis, "bramble_hedge,cultivation,drone_tuneup,harvesting,irrigation,lamps,pebble_thrower,pip_seed,victory_1",
       "Level 2 techs don't show")
end

T["queueing a tech queues its missing prerequisites first"] = oldCosts(function(t)
  local r = Research.new(1)
  t.ok(Research.enqueue(r, "pebble_thrower"))
  t.eq(table.concat(r.queue, ","), "bramble_hedge,pebble_thrower")
  t.ok(Research.enqueue(r, "victory_1"))
  t.eq(Research.queuePos(r, "victory_1"), 4, "after Cultivation, which it needs")
  t.eq(Research.seedsNeeded(r), 5 + 10 + 5 + 60)
  local ok, why = Research.enqueue(r, "victory_1")
  t.eq(ok, false); t.eq(why, "ALREADY QUEUED")
end)

T["un-queueing a tech also drops what depends on it"] = function(t)
  local r = Research.new(1)
  Research.enqueue(r, "pebble_thrower"); Research.enqueue(r, "drone_tuneup")
  Research.dequeue(r, "bramble_hedge")
  t.eq(table.concat(r.queue, ","), "drone_tuneup")
end

T["a library studies one Pip Seed every 6 s and finishes the tech"] = oldCosts(function(t)
  local f, libs = setup(1)
  local lib = libs[1]
  run(f, 1)
  t.eq(lib.status, "noresearch", "nothing queued yet")
  Research.enqueue(f.research, "bramble_hedge")
  run(f, 0.1)
  t.eq(lib.status, "starved", "no seeds yet")
  feed(lib, 10)
  local events = run(f, 6 * 5 - 0.2)
  t.eq(Research.state(f.research, "bramble_hedge"), "queued", "not quite: 5 seeds x 6 s")
  t.eq(f.research.progress.bramble_hedge, 4)
  events = run(f, 0.4)
  local got
  for _, e in ipairs(events) do if e.kind == "research" then got = e.tech end end
  t.eq(got, "bramble_hedge", "completion event")
  t.eq(Research.state(f.research, "bramble_hedge"), "done")
  t.eq(lib.inbuf.pip_seed, 5, "used exactly 5 seeds")
  t.ok(Research.unlocked(f.research).bramble_hedge, "unlocks the building")
  run(f, 7)
  t.eq(lib.inbuf.pip_seed, 5, "stops when the queue is empty")
  t.eq(lib.status, "noresearch")
end)

T["two libraries work in parallel without wasting seeds"] = oldCosts(function(t)
  local f, libs = setup(2)
  Research.enqueue(f.research, "bramble_hedge")           -- 5 seeds
  feed(libs[1], 10); feed(libs[2], 10)
  run(f, 6 * 3 + 0.5)
  t.eq(Research.state(f.research, "bramble_hedge"), "done", "5 seeds across 2 libraries: 3 rounds")
  t.eq(libs[1].inbuf.pip_seed + libs[2].inbuf.pip_seed, 15, "only 5 seeds consumed in total")
end)

T["un-queueing mid-study hands the seed back"] = oldCosts(function(t)
  local f, libs = setup(1)
  Research.enqueue(f.research, "drone_tuneup")
  feed(libs[1], 1)
  run(f, 2)
  t.eq(libs[1].inbuf.pip_seed, 0, "studying it")
  Research.dequeue(f.research, "drone_tuneup")
  run(f, 5)
  t.eq(libs[1].inbuf.pip_seed, 1, "back in the library")
end)

T["Victory wins the level"] = oldCosts(function(t)
  local f, libs = setup(1)
  t.eq(Research.won(f.research), false)
  Research.enqueue(f.research, "victory_1")
  feed(libs[1], 10)
  for _ = 1, 7 do run(f, 6 * 10 + 1); feed(libs[1], 10) end       -- Cultivation (5) + Victory (60)
  t.eq(Research.won(f.research), true)
end)

T["research state survives a save and a library mid-study"] = oldCosts(function(t)
  local f, libs = setup(1)
  Research.enqueue(f.research, "pebble_thrower")
  feed(libs[1], 10)
  run(f, 6 * 6 + 3)                                         -- hedges done, 1 seed into the thrower, 1 mid-study
  local saved = Storage.deserialize(Storage.serialize({
    research = Research.serialize(f.research), factory = Factory.serialize(f) }))
  local f2 = Factory.restore(f.world, saved.factory)
  f2.research = Research.new(1, saved.research)
  t.eq(Research.state(f2.research, "bramble_hedge"), "done")
  t.eq(table.concat(f2.research.queue, ","), "pebble_thrower")
  t.eq(f2.research.progress.pebble_thrower, 1)
  run(f, 3.2); run(f2, 3.2)
  t.eq(f2.research.progress.pebble_thrower, f.research.progress.pebble_thrower, "same as never saving")
  t.eq(f2.research.progress.pebble_thrower, 2)
end)


T["Level 2's tree: everything can be reached, Victory costs 300 Sprout Seeds, Level 1's Victory is hidden"] = function(t)
  local r = Research.new(2)
  local vis = {}
  for _, id in ipairs(Research.visible(r)) do vis[id] = true end
  t.eq(vis.victory_1, nil, "Level 1's Victory isn't in Level 2")
  t.ok(vis.victory_2 and vis.logistics_2 and vis.drill_speed and vis.cultivation, "Level 1's techs come back too")
  t.ok(Research.enqueue(r, "victory_2"))
  t.eq(Research.def("victory_2").cost, 300); t.eq(Research.def("victory_2").seed, "sprout_seed")
  for _, id in ipairs(Research.visible(r)) do
    local r2 = Research.new(2)
    if not Research.def(id).known then t.ok(Research.enqueue(r2, id), "reachable: " .. id) end
  end
  -- Level 1 never sees Level 2's techs
  local r1 = Research.new(1)
  for _, id in ipairs(Research.visible(r1)) do t.eq(Research.def(id).level, 1, id) end
end

T["a stackable tech is one node: queue it up to three times, each level costs double"] = function(t)
  local r = Research.new(2)
  for _, id in ipairs({ "pip_seed", "cultivation", "copper_gears", "stone_crusher", "regrowth", "geared_drill" }) do
    r.done[id] = true
  end
  t.ok(Research.enqueue(r, "drill_speed")); t.ok(Research.enqueue(r, "drill_speed")); t.ok(Research.enqueue(r, "drill_speed"))
  local ok, why = Research.enqueue(r, "drill_speed")
  t.eq(ok, false); t.eq(why, "ALL LEVELS QUEUED")
  t.eq(Research.seedsNeeded(r), 20 + 40 + 80)
  for _ = 1, 20 do Research.startSeed(r); Research.finishSeed(r) end
  t.eq(Research.level(r, "drill_speed"), 1); t.eq(Research.state(r, "drill_speed"), "queued", "two more to go")
  t.eq(Research.multipliers(r).drill, 1.25)
  t.eq(Research.cost(r, "drill_speed"), 40)
  Research.dequeue(r, "drill_speed")
  t.eq(#r.queue, 1, "un-queues the last level only")
  for _ = 1, 40 do Research.startSeed(r); Research.finishSeed(r) end
  t.eq(Research.level(r, "drill_speed"), 2); t.eq(Research.state(r, "drill_speed"), "available")
  t.ok(Research.enqueue(r, "drill_speed"))
  for _ = 1, 80 do Research.startSeed(r); Research.finishSeed(r) end
  t.eq(Research.state(r, "drill_speed"), "done"); t.eq(Research.multipliers(r).drill, 1.75)
  -- saved and loaded
  local r2 = Research.new(2, Research.serialize(r))
  t.eq(Research.level(r2, "drill_speed"), 3)
end
return T
