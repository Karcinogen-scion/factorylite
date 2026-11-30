local SB = require("data.levels.sandbox")
local Gen = require("src.gen.worldgen")
local World = require("src.sim.world")
local Research = require("src.sim.research")
local Run = require("src.app.run")
local Enemies = require("src.sim.enemies")
local Threats = require("src.sim.threats")
local Factory = require("src.sim.factory")

local T = {}

T["options: defaults, and bad values fall back to them"] = function(t)
  local d = SB.defaults()
  for _, o in ipairs(SB.OPTIONS) do t.eq(d[o.id], o.default, o.id) end
  local c = SB.clean({ size = 9, ore = 0, water = "x", trees = 3 })
  t.eq(c.size, 48); t.eq(c.ore, 2); t.eq(c.water, 2); t.eq(c.trees, 3)   -- size clamps to the minimum
  t.eq(SB.clean({ size = 5000 }).size, 1024)
  t.eq(SB.clean({ size = 300 }).size, 300)
  t.eq(SB.clean({}).size, 96)
  t.eq(SB.choice(SB.clean({ size = 200 }), "size"), "200")
end

T["saved options from before the size was a number still work"] = function(t)
  t.eq(SB.clean({ size = 1 }).size, 64); t.eq(SB.clean({ size = 3 }).size, 128)
end

T["a big map (400 tiles) generates, with Blight only at the edges"] = function(t)
  local w = Gen.generate(SB.level({ size = 400, blight = 3 }), 3)
  t.eq(w.w, 400)
  t.ok(#w.hearts >= 6)
end

T["map size option sets the map size"] = function(t)
  for _, n in ipairs({ 64, 96, 200 }) do
    local lv = SB.level({ size = n })
    t.eq(lv.map.width, n); t.eq(lv.map.height, n)
  end
end

T["every combination of extremes generates a valid map"] = function(t)
  local combos = {
    { size = 64, ore = 1, water = 1, trees = 1, withered = 3, blight = 3 },
    { size = 64, ore = 3, water = 3, trees = 3, withered = 1, blight = 1 },
    { size = 128, ore = 1, water = 3, trees = 3, withered = 3, blight = 3 },
    { size = 128, ore = 3, water = 1, trees = 1, withered = 1, blight = 1 },
    { size = 96, landscape = 5 }, { size = 96, landscape = 3, water = 3 },
  }
  for k, o in ipairs(combos) do
    local lv = SB.level(o)
    for seed = 1, 3 do
      local w = Gen.generate(lv, seed * 101 + k)
      local ok, why = Gen.validate(lv, w)
      t.ok(ok, why)
    end
  end
end

T["the open map has every ore, and no Blight when asked for none"] = function(t)
  local w = Gen.generate(SB.level({ blight = 1 }), 5)
  local have = {}
  for i = 1, w.w * w.h do have[w.ore[i]] = true end
  for _, o in ipairs({ World.IRON, World.COAL, World.STONE, World.COPPER, World.SALT }) do t.ok(have[o], "ore " .. o) end
  t.eq(#w.hearts, 0)
  local w2 = Gen.generate(SB.level({ blight = 3, size = 128 }), 5)
  t.ok(#w2.hearts >= 3, "many hearts")
end

T["landscape option picks the flavour"] = function(t)
  local w = Gen.generate(SB.level({ landscape = 4 }), 9)    -- FOREST
  t.eq(w.flavour, "forest")
end

T["more trees option makes more trees"] = function(t)
  local few = Gen.generate(SB.level({ trees = 1, landscape = 2 }), 12)
  local many = Gen.generate(SB.level({ trees = 3, landscape = 2 }), 12)
  local function trees(w) local n = 0; for _, d in ipairs(w.decor) do if d.kind == "tree" then n = n + 1 end end; return n end
  t.ok(trees(many) > trees(few) * 2, ("few %d many %d"):format(trees(few), trees(many)))
end

T["no Victory in Sandbox research, and All unlocked finishes the tree"] = function(t)
  local r = Research.new(2, nil, { noVictory = true })
  for _, id in ipairs(Research.visible(r)) do t.ok(not Research.def(id).victory, id .. " is a victory") end
  local ok = Research.enqueue(r, "victory_2")
  t.ok(not ok)
  Research.unlockAll(r)
  t.ok(Research.has(r, "regrowth") and Research.has(r, "cultivation") and Research.has(r, "fast_belt"))
  t.eq(Research.level(r, "drill_speed"), 3)
  t.ok(not Research.won(r))
  t.ok(Research.multipliers(r).drill > 1.5)
  t.ok(Research.unlocked(r).bloom_sprinkler)
end

T["threat sliders scale the Blight and the Smoglings"] = function(t)
  local Run = require("src.app.run")
  local wl, sl = SB.level({ threat = 3, enemies = 1, strength = 1, spread = 1 }), SB.level({ threat = 3, enemies = 4, strength = 3, spread = 3 })
  local weak = Run.threatConfig({ sandbox = {} }, wl)
  local strong = Run.threatConfig({ sandbox = {} }, sl)
  t.ok(strong.wave.base > weak.wave.base)
  t.ok(strong.creepPerSmog > weak.creepPerSmog)
  t.ok(strong.anger < weak.anger)
  local w = World.new(20, 20)
  w.core = { x = 8, y = 8 }
  local f = Factory.new(w, {})
  local th = Threats.new(f, 3, strong, 1)
  local e = Enemies.spawn(th.enemies, "smogling", 10, 10)
  t.near(e.hp, Enemies.KINDS.smogling.hp * 1.6, 1e-9)
end

T["day length options"] = function(t)
  t.eq(SB.level({ day = 2 }).daynight, nil)
  t.ok(SB.level({ day = 1 }).daynight.day < 420)
  t.ok(SB.level({ day = 3 }).daynight.day > 420)
  t.ok(SB.level({ day = 4 }).alwaysDay)
end

T["a Sandbox run remembers its options and describes itself"] = function(t)
  local o = SB.defaults(); o.size = 128; o.threat = 2
  local run = Run.new(0, SB.difficulty(o), 42, o)
  t.eq(run.difficulty, 2)
  local lv = Run.levelData(run)
  t.ok(lv.sandbox); t.eq(lv.map.width, 128)
  t.eq(Run.describe(run), "FREEPLAY - 128X128 - DAY 1")
  t.eq(#lv.goals, 0)
  t.eq(Run.levelData(Run.new(2, 1)).name, "COPPER CREEK")
end

return T
