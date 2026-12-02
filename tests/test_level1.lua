-- Level 1 rebuild (D80): Grassland Samples, research spent in the Core, ruins,
-- Victory Points.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Machines = require("src.sim.machines")
local Sim = require("src.sim.sim")
local Research = require("src.sim.research")
local Ruins = require("src.sim.ruins")
local Victory = require("src.game.victory")
local Gen = require("src.gen.worldgen")

local T = {}

local function run(f, seconds)
  local all = {}
  for _ = 1, math.floor(seconds * 60) do
    for _, ev in ipairs(Sim.advance(f, 1 / 60)) do all[#all + 1] = ev end
  end
  return all
end

local function setup()
  local w = World.new(40, 30)
  w.core = { x = 20, y = 12 }
  local f = Factory.new(w, { startingItems = { coal = 200 } })
  return f, w
end

T["a Grassland Sample: dirt from the crusher, a brick from the furnace, made in a Fabricator"] = function(t)
  local f = setup()
  Factory.addItem(f, "stone", 20)
  f.kits = { stone_crusher = 1, stone_furnace = 1, fabricator = 1 }
  local cr = Build.place(f, "stone_crusher", 2, 2, 1)
  Machines.setRecipe(f, cr, "dirt"); Machines.loadFromCore(f, cr)
  local fu = Build.place(f, "stone_furnace", 2, 6, 1)
  Machines.setRecipe(f, fu, "stone_brick"); Machines.loadFromCore(f, fu)
  run(f, 5)
  t.ok((cr.outbuf.dirt or 0) + (cr.inbuf.stone or 0) > 0, "the crusher works")
  t.eq(Machines.choices(f, fu)[3], "stone_brick")
  local fab = Build.place(f, "fabricator", 2, 10, 1)
  t.ok(Machines.setRecipe(f, fab, "grassland_sample"))
  Factory.addItem(f, "pip_seed", 3); Factory.addItem(f, "dirt", 3); Factory.addItem(f, "stone_brick", 3)
  Machines.loadFromCore(f, fab)
  run(f, 3)
  t.ok((fab.outbuf.grassland_sample or 0) >= 1, "a sample made")
end

T["research is spent in the Core, one sample a second (D80)"] = function(t)
  local f = setup()
  f.research = Research.new(1, nil, { noVictory = true })
  f.coreResearch = true
  Factory.addItem(f, "grassland_sample", 12)
  t.ok(Research.enqueue(f.research, "lamps"))
  local cost = Research.cost(f.research, "lamps")
  local evs = run(f, cost - 0.5)
  t.ok(not Research.has(f.research, "lamps"), "not yet")
  evs = run(f, 1)
  t.ok(Research.has(f.research, "lamps"), "done after " .. cost .. " s")
  t.eq(Factory.count(f, "grassland_sample"), 12 - cost)
  local got
  for _, e in ipairs(evs) do if e.kind == "research" then got = e.tech end end
  t.eq(got, "lamps")
end

T["research pauses without samples and doesn't touch Pip Seeds"] = function(t)
  local f = setup()
  f.research = Research.new(1, nil, { noVictory = true })
  f.coreResearch = true
  Factory.addItem(f, "pip_seed", 50)
  Research.enqueue(f.research, "lamps")
  run(f, 20)
  t.eq(f.research.progress.lamps, nil)
  t.eq(Factory.count(f, "pip_seed"), 50)
end

T["Level 1's tree: no Victory node; Endless Research appears once everything's done"] = function(t)
  local r = Research.new(1, nil, { noVictory = true })
  local function has(id) for _, v in ipairs(Research.visible(r)) do if v == id then return true end end end
  t.ok(not has("victory_1") and not has("victory_0") and not has("endless_1"))
  for _, id in ipairs(Research.visible(r)) do r.done[id] = true end
  t.ok(has("endless_1"), "endless now")
  t.eq(Research.costAt("endless_1", 1), 60); t.eq(Research.costAt("endless_1", 2), 90)
  t.ok(Research.enqueue(r, "endless_1")); t.ok(Research.enqueue(r, "endless_1"), "queue it again")
end

T["Level 1's map (D107): three ruins and the World Tree, spread out; the water wheel by water; 2+ ore patches"] = function(t)
  local L1 = require("data.levels.level01")
  for seed = 1, 8 do
    local w = Gen.generate(L1, seed)
    t.eq(#w.ruins, 4)
    t.eq(w.ruins[4].kind, "world_tree"); t.eq(w.ruins[4].size, 4)
    local f = Factory.new(w, L1)
    local r, n = Ruins.count(f)
    t.eq(r, 0); t.eq(n, 3)
    local ww = w.ruins[1]
    local d = math.sqrt((ww.x + 1.5 - w.core.x - 1.5) ^ 2 + (ww.y + 1.5 - w.core.y - 1.5) ^ 2)
    t.ok(d >= 12 and d <= 22, "water wheel not too near, not too far (D107): " .. d)
    t.ok(ww.visible)
    local wet = false                                    -- D107: always by water
    for y = ww.y - 3, ww.y + ww.size + 2 do
      for x = ww.x - 3, ww.x + ww.size + 2 do if World.tile(w, x, y) == World.WATER then wet = true end end
    end
    t.ok(wet, "the water wheel stands by water")
    for i, a in ipairs(w.ruins) do                       -- D107: spread out
      for j, b in ipairs(w.ruins) do
        if i < j then t.ok(math.max(math.abs(a.x - b.x), math.abs(a.y - b.y)) >= 14, "ruins apart") end
      end
    end
    for _, h in ipairs(w.hearts) do t.ok(World.tile(w, h.x, h.y) ~= World.WATER, "no Heart in water") end
    t.ok((w.patchCount[World.IRON] or 0) >= 2 and (w.patchCount[World.COAL] or 0) >= 2, "two or more of each ore")
  end
end

local function ruinAt(f, kind)
  local e = Factory.add(f, "ruin", 30, 2, 0)
  e.ruin, e.stage, e.got = kind, 0, {}
  return e
end

T["ruins: stages from the Core and by belt; a restored water wheel gives poles and a drill"] = function(t)
  local f = setup()
  local e = ruinAt(f, "water_wheel")
  t.eq(Ruins.nextStage(e).name, "Clear")
  Factory.addItem(f, "stone", 25)
  t.eq(Ruins.giveFromCore(f, e), 20)
  t.eq(e.stage, 1); t.eq(Factory.count(f, "stone"), 5)
  t.eq(#f.ruinEvents, 1)
  -- REBUILD: bricks by belt
  f.kits.conveyor = 2
  Build.place(f, "conveyor", 28, 3, 1); Build.place(f, "conveyor", 29, 3, 1)
  t.ok(Ruins.accept(f, e, "stone_brick"))
  t.ok(not Ruins.accept(f, e, "coal"), "only what it needs")
  Factory.addItem(f, "stone_brick", 40); Factory.addItem(f, "iron_plate", 40)
  Ruins.giveFromCore(f, e)
  t.eq(e.stage, 2); t.ok(Ruins.restored(e))
  -- D89: restoring it gives 4 Power Poles and an Electric Drill (Level 1's only electricity)
  t.eq(f.kits.power_pole, 4); t.eq(f.kits.electric_drill, 1)
end

T["ruins: the old greenhouse grows seeds; the observatory speeds research"] = function(t)
  local f = setup()
  f.research = Research.new(1, nil, { noVictory = true })
  local g = ruinAt(f, "old_greenhouse"); g.stage = 2
  local o = Factory.add(f, "ruin", 30, 10, 0); o.ruin, o.stage, o.got = "observatory", 2, {}
  run(f, 3.1)
  t.eq(Factory.count(f, "pip_seed"), 1)
  t.eq(f.research.coreRate, 2)
end

T["ruins survive a save"] = function(t)
  local f, w = setup()
  local e = ruinAt(f, "observatory"); e.stage = 1; e.got = { stone_brick = 7 }; e.found = true; e.met = true
  local f2 = Factory.restore(w, Factory.serialize(f))
  local back = Ruins.list(f2)[1]
  t.eq(back.ruin, "observatory"); t.eq(back.stage, 1); t.eq(back.got.stone_brick, 7); t.ok(back.found)
  t.ok(back.met, "Sprig remembers meeting it: no 'found a ruin' scene after loading (playtest #8)")
end

T["Victory Points: sources, medals as a score"] = function(t)
  local L1 = require("data.levels.level01")
  local v = Victory.new(L1.victory)
  t.eq(Victory.total(v), 0); t.eq(Victory.medalFor(v), 0)
  local g = Victory.onRuin(v, 1, 3)
  t.eq(#g, 1); t.eq(Victory.total(v), 1)
  g = Victory.onRuin(v, 3, 3)
  t.eq(#g, 2, "the last ruin gives a bonus point")
  t.eq(Victory.total(v), 3)
  for _ = 1, 2 do Victory.onEndless(v) end
  t.eq(Victory.total(v), 5)
  t.eq(Victory.medalFor(v), 0, "D107: no medal until the World Tree is restored")
  t.eq(Victory.onLandmark(v), nil, "the Landmark gives no points")
  t.eq(Victory.total(v), 5); t.eq(Victory.medalFor(v), 1, "Bronze at 5, with the Landmark")
  -- requests (D107): nothing counts until the request is accepted; then only what comes in after
  local delivered = { iron_plate = 100 }
  t.eq(Victory.tickRequests(v, delivered), nil)
  delivered.iron_plate = 200; t.eq(Victory.tickRequests(v, delivered), nil, "not accepted: nothing counts")
  t.ok(Victory.acceptRequest(v, delivered))
  delivered.iron_plate = 239; t.eq(Victory.tickRequests(v, delivered), nil)
  delivered.iron_plate = 240; t.ok(Victory.tickRequests(v, delivered))
  t.ok(not v.reqAccepted, "the next one waits to be accepted")
  t.eq(Victory.currentRequest(v).item, "stone_brick")
  -- clean factory: 5 minutes with no smog while 10 machines work
  local smog = 3
  for _ = 1, 300 do t.eq(Victory.tickClean(v, 1, 12, smog), nil) end   -- (the first tick just notes the smog)
  t.ok(Victory.tickClean(v, 1.1, 12, smog))
  t.eq(v.pts.clean, 2)
  -- hold the line
  Victory.onNightfall(v); Victory.onBuildingLost(v); Victory.onDaybreak(v)
  t.eq(v.streak, 0)
  for _ = 1, 2 do Victory.onNightfall(v); t.eq(Victory.onDaybreak(v), nil) end
  Victory.onNightfall(v); t.ok(Victory.onDaybreak(v))
  t.eq(Victory.medalFor(v), 2, "Silver at 8+: " .. Victory.total(v))
  local saved = Victory.new(L1.victory, Victory.serialize(v))
  t.eq(Victory.total(saved), Victory.total(v))
end

return T
