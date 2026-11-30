-- Flowers, dye, paint and decorations (D91).
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Machines = require("src.sim.machines")
local Sim = require("src.sim.sim")
local Decor = require("src.game.decor")
local Builder = require("src.game.builder")
local R = require("data.recipes")

local T = {}

local function run(f, s) for _ = 1, math.floor(s * 60) do Sim.advance(f, 1 / 60) end end

local function setup()
  local w = World.new(30, 20); w.core = { x = 24, y = 14 }
  return Factory.new(w, {})
end

T["a Flower Bed grows the colour you pick, from nothing, and waits when full"] = function(t)
  local f = setup()
  f.kits.flower_bed = 1
  local fb = Build.place(f, "flower_bed", 3, 3, 1)
  t.ok(fb, "from the start: no research")
  run(f, 3)
  t.eq(fb.status, "norecipe", "starts on Nothing, like every selector")
  Machines.setRecipe(f, fb, "blue_flower")
  run(f, 21)
  t.eq((fb.outbuf.blue_flower or 0) + Factory.count(f, "blue_flower"), 1)
  fb.outbuf.blue_flower = Machines.OUT_CAP
  run(f, 1)
  t.eq(fb.status, "idle", "full: no red 'blocked' on a decoration")
  t.eq(f.smog, 0, "no smog")
end

T["a flower makes two of its dye in the Fabricator, with no research"] = function(t)
  local found = {}
  for _, r in ipairs(R.fabricator) do
    if r.output:match("_dye$") then
      found[r.output] = true
      t.ok(r.always, "always available"); t.eq(r.outputN, 2)
      local n = 0
      for _ in pairs(r.inputs) do n = n + 1 end
      t.eq(n, 1)
    end
  end
  t.ok(found.red_dye and found.yellow_dye and found.blue_dye)
end

T["decorations count by their value; paint counts too, a little for belts, fences and paths"] = function(t)
  local f = setup()
  f.unlocked = { lamp = true }
  f.kits = { lamp = 1, flower_bed = 1, bench = 1, statue = 1, fountain = 1, fence = 4, stone_path = 4,
             conveyor = 4, stone_furnace = 1 }
  Build.place(f, "lamp", 1, 1, 0, { unlocked = f.unlocked })
  Build.place(f, "flower_bed", 3, 1, 0)
  Build.place(f, "bench", 5, 1, 0)
  Build.place(f, "statue", 7, 1, 0)
  Build.place(f, "fountain", 9, 1, 0)
  t.eq(Decor.count(f), 8)                         -- 1 + 1 + 1 + 2 + 3
  for x = 1, 4 do Build.place(f, "fence", x, 6, 0); Build.place(f, "stone_path", x, 8, 0) end
  t.eq(Decor.count(f), 10)                        -- + 8 x 1/4
  local fu = Build.place(f, "stone_furnace", 12, 4, 1)
  fu.paint = "red"
  t.eq(Decor.count(f), 11, "a painted building counts 1")
  for x = 1, 4 do Factory.at(f, x, 6).paint = "blue" end
  t.eq(Decor.count(f), 12, "four painted fences count 1")
  local path = Factory.at(f, 2, 8)
  t.ok(Factory.def(path.type).walkable, "paths are walkable")
end

T["Y switches the Plant tool's seed and the Paint tool's colour"] = function(t)
  local b = Builder.new({}, nil)
  local seeds = { "pip", "sprout" }
  b.opts.toolChoices = function(tool)
    if tool == "plant" then return seeds elseif tool == "paint" then return { "red", "yellow", "blue", "clean" } end
  end
  t.eq(Builder.toolChoice(b, "plant"), "pip")
  Builder.nextChoice(b, "plant"); t.eq(Builder.toolChoice(b, "plant"), "sprout")
  Builder.nextChoice(b, "plant"); t.eq(Builder.toolChoice(b, "plant"), "pip", "wraps")
  for _ = 1, 3 do Builder.nextChoice(b, "paint") end
  t.eq(Builder.toolChoice(b, "paint"), "clean")
  t.eq(Builder.toolChoice(b, "till"), nil, "Till has no choices")
  t.ok(#Builder.TOOLS <= 8, "every tool fits on the bar")
end

T["paint and decorations survive a save"] = function(t)
  local f = setup()
  f.kits.bench = 1
  local e = Build.place(f, "bench", 4, 4, 0)
  e.paint = "yellow"
  local f2 = Factory.restore(f.world, Factory.serialize(f))
  t.eq(Factory.at(f2, 4, 4).paint, "yellow")
end

return T
