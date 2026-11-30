-- Level 2 redone the new way (D85): Victory Points (with Greening), its own
-- Endless Research, ruins (the new Old Pump House).
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Sim = require("src.sim.sim")
local Research = require("src.sim.research")
local Ruins = require("src.sim.ruins")
local Victory = require("src.game.victory")
local Farm = require("src.sim.farm")
local Gen = require("src.gen.worldgen")
local L2 = require("data.levels.level02")

local T = {}

T["Level 2 is won with Victory Points, not research"] = function(t)
  t.ok(L2.noVictory and L2.victory)
  local r = Research.new(2, nil, { noVictory = true })
  local function has(id) for _, v in ipairs(Research.visible(r)) do if v == id then return true end end end
  t.ok(not has("victory_2") and not has("endless_2") and not has("endless_1"))
  for _, id in ipairs(Research.visible(r)) do r.done[id] = true end
  t.ok(has("endless_2"), "Level 2's Endless Research once the tree is done")
  t.ok(not has("endless_1"), "not Level 1's")
  t.eq(Research.def("endless_2").seed, "riverbank_sample")
end

T["Greening: a point at 50, 150 and 300 regrown tiles"] = function(t)
  local v = Victory.new(L2.victory)
  t.eq(Victory.tickGreening(v, 49), nil)
  t.ok(Victory.tickGreening(v, 50))
  t.eq(Victory.tickGreening(v, 120), nil)
  t.ok(Victory.tickGreening(v, 150)); t.ok(Victory.tickGreening(v, 300))
  t.eq(v.pts.greening, 3); t.eq(Victory.nextGreening(v), nil)
end

T["Level 2's map has its three ruins, the Pump House near the Core"] = function(t)
  for seed = 1, 6 do
    local w = Gen.generate(L2, seed)
    t.eq(#w.ruins, 3)
    t.eq(w.ruins[1].kind, "pump_house"); t.ok(w.ruins[1].visible)
    for _, r in ipairs(w.ruins) do
      for y = r.y, r.y + 2 do for x = r.x, r.x + 2 do t.ok(not World.withered(w, x, y), "footprint cleared") end end
    end
  end
end

T["a restored Pump House keeps nearby farmland wet"] = function(t)
  local w = World.new(30, 30)
  w.core = { x = 20, y = 20 }
  local f = Factory.new(w, {})
  local e = Factory.add(f, "ruin", 5, 5, 0)
  e.ruin, e.stage, e.got = "pump_house", 2, {}
  Farm.till(f, 9, 6); Farm.till(f, 18, 6)
  local function run(s) for _ = 1, s * 60 do Sim.advance(f, 1 / 60) end end
  run(3)
  t.ok(Farm.tile(f, 9, 6).wet, "in range")
  t.ok(not Farm.tile(f, 18, 6).wet, "out of range")
end

return T
