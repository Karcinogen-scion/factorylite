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

-- 30x20 world, Core at (20,8). D81: research is spent in the Core in every level.
local function setup()
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  local f = Factory.new(w, {})
  f.research = Research.new(1)
  return f
end

local function run(f, seconds)
  local all = {}
  for _ = 1, math.floor(seconds * 60 + 0.5) do
    local events = Sim.advance(f, 1 / 60)
    for _, e in ipairs(events) do all[#all + 1] = e end
  end
  return all
end

local function feed(f, n) Factory.addItem(f, "pip_seed", n) end

T["Level 1 tree: eight techs to research; Level 2 techs stay hidden"] = function(t)
  local r = Research.new(1)
  t.eq(Research.state(r, "pip_seed"), "done", "Pip Seed is known from the start")
  t.eq(Research.state(r, "bramble_hedge"), "available")
  t.eq(Research.state(r, "pebble_thrower"), "locked", "needs Hedges")
  t.eq(Research.state(r, "cultivation"), "available")
  t.eq(Research.state(r, "victory_1"), "locked", "Victory needs Cultivation (D63), not the side techs")
  t.eq(Research.state(r, "long_suction"), "capped")
  local ok, why = Research.enqueue(r, "long_suction")
  t.eq(ok, false); t.eq(why, "Level 2")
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
  t.eq(ok, false); t.eq(why, "Already queued")
end)

T["un-queueing a tech also drops what depends on it"] = function(t)
  local r = Research.new(1)
  Research.enqueue(r, "pebble_thrower"); Research.enqueue(r, "drone_tuneup")
  Research.dequeue(r, "bramble_hedge")
  t.eq(table.concat(r.queue, ","), "drone_tuneup")
end

T["the Core spends one Pip Seed a second and finishes the tech"] = oldCosts(function(t)
  local f = setup()
  feed(f, 10)
  run(f, 1)
  t.eq(Factory.count(f, "pip_seed"), 10, "nothing queued: nothing spent")
  Research.enqueue(f.research, "bramble_hedge")             -- 5 seeds
  local events = run(f, 4.8)
  t.eq(Research.state(f.research, "bramble_hedge"), "queued", "not quite: 5 seeds x 1 s")
  t.eq(f.research.progress.bramble_hedge, 4)
  events = run(f, 0.4)
  local got
  for _, e in ipairs(events) do if e.kind == "research" then got = e.tech end end
  t.eq(got, "bramble_hedge", "completion event")
  t.eq(Factory.count(f, "pip_seed"), 5, "used exactly 5 seeds")
  t.ok(Research.unlocked(f.research).bramble_hedge, "unlocks the building")
  run(f, 7)
  t.eq(Factory.count(f, "pip_seed"), 5, "stops when the queue is empty")
end)

T["research waits when the Core runs out, and un-queueing keeps what was put in"] = oldCosts(function(t)
  local f = setup()
  Research.enqueue(f.research, "drone_tuneup")              -- 8 seeds
  feed(f, 3)
  run(f, 5)
  t.eq(f.research.progress.drone_tuneup, 3, "spent all 3, then waits")
  Research.dequeue(f.research, "drone_tuneup")
  feed(f, 2); run(f, 3)
  t.eq(Factory.count(f, "pip_seed"), 2, "nothing queued, nothing spent")
  t.eq(f.research.progress.drone_tuneup, 3, "kept for later")
end)

T["Victory wins the level"] = oldCosts(function(t)
  local f = setup()
  t.eq(Research.won(f.research), false)
  Research.enqueue(f.research, "victory_1")
  feed(f, 70)
  run(f, 66)                                                -- Cultivation (5) + Victory (60)
  t.eq(Research.won(f.research), true)
end)

T["research state survives a save mid-way"] = oldCosts(function(t)
  local f = setup()
  Research.enqueue(f.research, "pebble_thrower")
  feed(f, 20)
  run(f, 6.5)                                               -- hedges done (5), 1 into the thrower
  local saved = Storage.deserialize(Storage.serialize({
    research = Research.serialize(f.research), factory = Factory.serialize(f) }))
  local f2 = Factory.restore(f.world, saved.factory)
  f2.research = Research.new(1, saved.research)
  t.eq(Research.state(f2.research, "bramble_hedge"), "done")
  t.eq(table.concat(f2.research.queue, ","), "pebble_thrower")
  t.eq(f2.research.progress.pebble_thrower, 1)
  run(f, 2); run(f2, 2)
  t.eq(f2.research.progress.pebble_thrower, f.research.progress.pebble_thrower, "same as never saving")
end)


T["Level 2's tree: everything can be reached, Victory costs 300 Riverbank Samples, Level 1's Victory is hidden"] = function(t)
  local r = Research.new(2)
  local vis = {}
  for _, id in ipairs(Research.visible(r)) do vis[id] = true end
  t.eq(vis.victory_1, nil, "Level 1's Victory isn't in Level 2")
  t.ok(vis.victory_2 and vis.logistics_2 and vis.drill_speed and vis.cultivation, "Level 1's techs come back too")
  t.ok(Research.enqueue(r, "victory_2"))
  t.eq(Research.def("victory_2").cost, 300); t.eq(Research.def("victory_2").seed, "riverbank_sample")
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
  t.eq(ok, false); t.eq(why, "All levels queued")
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
