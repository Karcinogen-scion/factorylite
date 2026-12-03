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
local Blight = require("src.sim.blight")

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

T["Level 2's map: the World Tree, the Fountain, the Apothecary and one drawn ruin (D113)"] = function(t)
  local RuinPool = require("src.game.ruinpool")
  local Rng = require("src.gen.rng")
  for seed = 1, 6 do
    local rng = Rng.new(seed)
    local drawn = RuinPool.draw(2, { [1] = true }, { "old_fountain", "apothecary", "world_tree" }, 1,
                                function() return rng:random() end)
    t.eq(#drawn, 1)
    local w = Gen.generate(L2, seed, RuinPool.spec(L2, drawn))
    t.eq(#w.ruins, 4)
    local kinds = {}
    for _, r in ipairs(w.ruins) do kinds[r.kind] = r end
    t.ok(kinds.old_fountain and kinds.apothecary and kinds.world_tree and kinds[drawn[1]], "all four placed")
    t.ok(kinds.old_fountain.visible, "the Fountain is in view")
    t.eq(kinds.world_tree.scale, 1.5, "the World Tree costs more in Level 2")
    for _, r in ipairs(w.ruins) do
      for y = r.y, r.y + r.size - 1 do for x = r.x, r.x + r.size - 1 do t.ok(not World.withered(w, x, y), "footprint cleared") end end
    end
  end
end

T["the random draw only takes ruins from beaten, earlier levels (and the Pump House from Level 2 on)"] = function(t)
  local RuinPool = require("src.game.ruinpool")
  local fixed2 = { "old_fountain", "apothecary", "world_tree" }
  t.eq(table.concat(RuinPool.candidates(2, { [1] = true }, fixed2), ","), "observatory,old_greenhouse,pump_house,water_wheel")
  t.eq(table.concat(RuinPool.candidates(2, {}, fixed2), ","), "pump_house", "Level 1 not beaten: only the Pump House")
  t.eq(table.concat(RuinPool.candidates(1, { [1] = true, [2] = true }, {}), ","), "",
       "replaying Level 1 never draws a Level 2 ruin (it might need Salt or Copper)")
  local c3 = RuinPool.candidates(3, { [1] = true, [2] = true }, {})
  local set = {}
  for _, k in ipairs(c3) do set[k] = true end
  t.ok(set.apothecary and set.old_fountain and set.water_wheel and set.pump_house, "Level 3 may draw Level 2's ruins")
  t.ok(not set.world_tree, "the World Tree is never drawn: every level has its own")
end

T["a ruin costs more in a later level; the Fountain counts toward decorations"] = function(t)
  local RuinPool = require("src.game.ruinpool")
  local Ruins = require("src.sim.ruins")
  t.eq(RuinPool.scale("water_wheel", 1), 1); t.eq(RuinPool.scale("water_wheel", 2), 1.5); t.eq(RuinPool.scale("water_wheel", 3), 2)
  local w = World.new(30, 30)
  w.core = { x = 20, y = 20 }
  local f = Factory.new(w, {})
  local e = Factory.add(f, "ruin", 5, 5, 0)
  e.ruin, e.stage, e.got, e.scale = "water_wheel", 1, {}, 1.5
  t.eq(Ruins.need(e, "stone_brick"), 45, "30 Stone Bricks in Level 1, 45 in Level 2")
  local fo = Factory.add(f, "landmark", 10, 10, 0)
  fo.ruin, fo.stage, fo.got = "old_fountain", 2, {}
  t.eq(Ruins.isLandmark(fo), false, "the Fountain is a ruin now, not the Landmark")
  t.ok(Ruins.restored(fo))
  t.eq(require("src.game.decor").count(f), 10)
  -- Level 2's pages: the World Tree's is its own; a Level 1 ruin drawn here gives none
  local J = require("data.journal")
  t.eq(J.pageFor(2, "world_tree"), "gone_dark")
  t.eq(J.pageFor(2, "old_greenhouse"), "seed_trays", "its own Level 2 page, not Level 1's again")
  t.eq(J.pageFor(2, "observatory"), "thin_air")
  t.eq(J.pageFor(2, "water_wheel"), "smoke")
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

-- D86: Hearts and the Remedy
local function blightWorld()
  local w = World.new(30, 20)
  w.core = { x = 25, y = 10 }
  for y = 0, 19 do for x = 0, 4 do World.setBlight(w, x, y, true) end end      -- patch A, Hearts at (2,5) and (2,15)
  for y = 8, 12 do for x = 10, 13 do World.setBlight(w, x, y, true) end end    -- patch B, Heart at (11,10)
  w.hearts = { { x = 2, y = 5 }, { x = 2, y = 15 }, { x = 11, y = 10 } }
  return w
end

T["a Remedy cures a Heart's whole patch (and any Heart in it); a cure survives a save"] = function(t)
  local w = blightWorld()
  local b = Blight.new(w, 2, {}, 1)
  t.eq(Blight.cure(b, w, 8, 8), nil, "no Heart there")
  local cured, tiles = Blight.cure(b, w, 3, 6)          -- next to the first Heart
  t.eq(#cured, 2, "both Hearts in patch A")
  t.eq(#tiles, 100)
  t.ok(not World.blight(w, 0, 0) and not World.blight(w, 4, 19), "patch A is gone")
  t.ok(World.blight(w, 11, 10), "patch B is untouched")
  t.eq(#b.hearts, 1); t.eq(b.hearts[1].idx, 3)
  b.hearts[1].anger = 0.5
  local saved = Blight.serialize(b, w)
  local w2 = blightWorld()                               -- a fresh copy of the map, as on load
  local b2 = Blight.new(w2, 2, {}, 1, saved)
  t.eq(#b2.hearts, 1); t.eq(b2.hearts[1].idx, 3)
  t.eq(b2.hearts[1].anger, 0.5, "anger kept by the Heart's index")
  t.ok(not World.blight(w2, 2, 5), "cured ground stays cured")
end

T["Victory: a point per Heart killed"] = function(t)
  local v = Victory.new(L2.victory)
  local g = Victory.onHearts(v, 2)
  t.eq(g.n, 2); t.eq(v.pts.hearts, 2)
  t.eq(Victory.onHearts(v, 0), nil)
end

T["a restored Apothecary brews a Remedy into the Core from what it's given"] = function(t)
  local w = World.new(30, 30)
  w.core = { x = 20, y = 20 }
  local f = Factory.new(w, { startingItems = { salt = 30, minerals = 30, riverbank_sample = 12 } })
  local e = Factory.add(f, "ruin", 5, 5, 0)
  e.ruin, e.stage, e.got = "apothecary", 1, {}
  t.eq(Ruins.wantsForMaking(e, "salt"), 0, "not until it's restored")
  e.stage = 2
  t.ok(Ruins.accept(f, e, "salt"), "a belt can deliver")
  t.ok(not Ruins.accept(f, e, "iron_plate"), "only what it brews with")
  local moved = Ruins.giveFromCore(f, e)
  t.ok(moved > 0)
  t.eq(e.inbuf.salt, 20, "holds two batches")
  t.eq(e.inbuf.riverbank_sample, 10)
  -- improving needs 30 Riverbank Samples: the Core is now short, so Y gave none toward it
  for _ = 1, 41 * 60 do Sim.advance(f, 1 / 60) end
  t.eq(Factory.count(f, "remedy"), 1)
  t.eq(e.inbuf.salt, 10)
  local made = false
  for _, ev in ipairs(f.ruinEvents or {}) do if ev.kind == "made" and ev.item == "remedy" then made = true end end
  t.ok(made, "the play state hears about it")
end

return T
