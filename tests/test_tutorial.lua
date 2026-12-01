-- Level 0 (D79): the script can be played start to finish on its own map, with
-- the markers where the script says (furnace spout into the Core, drill on ore,
-- the belt into the furnace's back).
local Gen = require("src.gen.worldgen")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Machines = require("src.sim.machines")
local Sim = require("src.sim.sim")
local Script = require("src.game.script")
local API = require("src.game.scriptapi")
local Research = require("src.sim.research")

local T = {}

local function setup()
  local level = require("data.levels.level00")
  local w = Gen.generate(level, 1)
  local f = Factory.new(w, level)
  f.research = Research.new(level.researchCap, nil, { noVictory = level.noVictory })
  f.coreResearch, f.machineSpeed = level.coreResearch, level.machineSpeed
  local state = { factory = f, flown = 0, sucked = {}, fast = false }
  local G = API.new({ factory = f, research = f.research, sucked = state.sucked, flown = function() return state.flown end,
                      usedFast = function() return state.fast end,
                      fastFlown = function() return state.fast and 1000 or 0 end })
  local sc = Script.new(level.script)
  local said = {}
  local function step(secs)
    for _ = 1, math.max(1, math.floor((secs or 0) * 60)) do
      local evs = Sim.advance(f, 1 / 60)
      for _, ev in ipairs(evs) do
        if ev.kind == "suck" then state.sucked[ev.e.type] = (state.sucked[ev.e.type] or 0) + 1 end
      end
      Script.update(sc, G, 1 / 60)
      local d = Script.nextDialogue(sc, 1 / 60)
      while d do said[#said + 1] = d; d = Script.nextDialogue(sc, 1 / 60) end
    end
  end
  return level, w, f, state, sc, step, said
end

local function stepId(sc) local s = Script.current(sc); return s and s.id end

Script.PAUSE = 0          -- (the walk-throughs below skip the pause between steps; it has its own test)

T["a moment's pause before a new step's lines (D107)"] = function(t)
  local sc = Script.new({ steps = {
    { id = "a", say = { "first" }, check = function() return true end, done = { "done!" } },
    { id = "b", say = { "second" }, check = function() return false end } } })
  local old = Script.PAUSE
  Script.PAUSE = 1.6
  Script.update(sc, {}, 1 / 60)
  t.eq(Script.nextDialogue(sc, 1 / 60)[1], "first")
  Script.update(sc, {}, 1 / 60)                       -- step a is done
  t.eq(Script.nextDialogue(sc, 1 / 60)[1], "done!", "its own 'done' comes at once")
  t.eq(Script.nextDialogue(sc, 0.5), nil, "the next step waits")
  t.eq(Script.nextDialogue(sc, 0.5), nil)
  t.eq(Script.nextDialogue(sc, 0.7), nil)
  t.eq(Script.nextDialogue(sc, 0.1)[1], "second")
  Script.PAUSE = old
end

T["the hand-made map is the same every time"] = function(t)
  local level = require("data.levels.level00")
  local a, b = Gen.generate(level, 1), Gen.generate(level, 999)
  t.eq(a.w, 28); t.eq(a.h, 20)
  t.eq(a.core.x, 6); t.eq(a.core.y, 8)
  for i = 1, a.w * a.h do t.eq(a.ore[i], b.ore[i]) end
end

T["Level 0 plays through from flying to automation"] = function(t)
  local level, w, f, state, sc, step, said = setup()
  local hand = function(item, n) f.handMined = f.handMined or {}; f.handMined[item] = (f.handMined[item] or 0) + n; Factory.addItem(f, item, n) end
  step(0.1)
  t.eq(stepId(sc), "fly")
  state.flown = 300; step(0.1)
  t.eq(stepId(sc), "fast")
  state.fast = true; step(0.1)
  t.eq(stepId(sc), "stone")
  hand("stone", 10); step(0.1)
  t.eq(stepId(sc), "craft_furnace")
  t.ok(Factory.queueCraft(f, "stone_furnace")); step(1.0)
  t.eq(stepId(sc), "place_furnace")
  local fur = Build.place(f, "stone_furnace", 9, 8, 3)
  t.ok(fur, "furnace fits on its outline"); step(0.1)
  t.eq(stepId(sc), "iron", "its spout feeds the Core")
  hand("iron_ore", 20); step(0.1)
  t.eq(stepId(sc), "load")
  Machines.setRecipe(f, fur, "iron_plate"); Machines.loadFromCore(f, fur); step(0.2)
  t.eq(stepId(sc), "plates")
  for _ = 1, 3 do step(25); Machines.loadFromCore(f, fur) end
  t.ok(Factory.count(f, "iron_plate") >= 20, "20 plates by hand: " .. Factory.count(f, "iron_plate"))
  step(0.1)
  t.eq(stepId(sc), "craft_drill")
  t.ok(Factory.queueCraft(f, "burner_drill"))
  for _ = 1, 6 do t.ok(Factory.queueCraft(f, "conveyor")) end
  step(6)
  t.eq(stepId(sc), "place_drill")
  local drill = Build.place(f, "burner_drill", 16, 8, 3)
  t.ok(drill, "drill fits on its outline"); step(0.1)
  t.eq(stepId(sc), "belt")
  for _, p in ipairs({ { 15, 8 }, { 14, 8 }, { 13, 8 }, { 12, 8 }, { 11, 8 } }) do
    t.ok(Build.place(f, "conveyor", p[1], p[2], 3), "belt at " .. p[1])
  end
  step(20)
  t.ok(stepId(sc) == "automate" or stepId(sc) == "greenhouse", "ore reached the furnace's back by belt")
  step(30)
  t.eq(stepId(sc), "greenhouse", "automation done; plates " .. Factory.count(f, "iron_plate"))
  hand("stone", 12); Factory.addItem(f, "iron_plate", 20)        -- (the furnace keeps making plates)
  for _ = 1, 3 do t.ok(Factory.queueCraft(f, "greenhouse")) end
  step(3.0)
  local ghs = {}
  for i, g in ipairs({ { 5, 11, 0 }, { 8, 11, 0 }, { 3, 8, 1 } }) do
    ghs[i] = Build.place(f, "greenhouse", g[1], g[2], g[3])
    t.ok(ghs[i], "greenhouse " .. i .. " fits on its outline")
  end
  step(0.1)
  t.eq(stepId(sc), "seeds", "all three spouts feed the Core")
  for _, gh in ipairs(ghs) do Machines.setRecipe(f, gh, "pip_seed") end
  step(0.1)
  t.eq(stepId(sc), "queue")
  t.eq(#Research.visible(f.research), 1, "one node: Victory")
  t.ok(Research.enqueue(f.research, "victory_0")); step(0.1)
  t.eq(stepId(sc), "research")
  step(160)                                                  -- 3 Greenhouses: a seed every 5 s
  t.ok(Research.has(f.research, "victory_0"), "30 Pip Seeds spent in the Core; seeds left " .. Factory.count(f, "pip_seed"))
  step(0.2)
  t.ok(sc.finished, "the tutorial finished")
  t.ok(#said >= 14, "Sprig and the Directive talked")
end

T["a furnace placed facing away gets the Directive's hint"] = function(t)
  local level, w, f, state, sc, step, said = setup()
  state.flown = 300; step(0.1)
  state.fast = true; step(0.1)
  f.handMined = { stone = 10 }; Factory.addItem(f, "stone", 10); step(0.1)
  Factory.queueCraft(f, "stone_furnace"); step(1.0)
  local n = #said
  Build.place(f, "stone_furnace", 9, 8, 1)       -- spout east, away from the Core
  step(2)
  t.eq(stepId(sc), "place_furnace")
  local hint = table.concat(said[#said], " ")
  t.ok(#said > n and hint:find("rotate it"), "hint: " .. hint)
end

T["running out of Coal gets a nudge to automate it (playtest)"] = function(t)
  local level, w, f, state, sc, step, said = setup()
  state.flown = 300; step(0.1)
  state.fast = true; step(0.1)
  f.handMined = { stone = 10 }; Factory.addItem(f, "stone", 10); step(0.1)
  Factory.queueCraft(f, "stone_furnace"); step(1.0)
  local fur = Build.place(f, "stone_furnace", 9, 8, 3); step(0.1)
  t.eq(stepId(sc), "iron")
  f.handMined.iron_ore = 20; Factory.addItem(f, "iron_ore", 20); step(0.1)
  Machines.setRecipe(f, fur, "iron_plate"); Machines.loadFromCore(f, fur)
  f.items.coal = 0; fur.fuel = 0
  local n = #said
  step(3)
  local hint = table.concat(said[#said], " ")
  t.ok(#said > n and hint:find("Burner Drill on Coal"), "hint: " .. hint)
end

return T
