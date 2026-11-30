-- D84: every way to feed a 3-ingredient recipe (a Grassland Sample: Pip Seed +
-- Stone Brick + Dirt) into the 3x3 Fabricator works.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Belts = require("src.sim.belts")
local Machines = require("src.sim.machines")
local Sim = require("src.sim.sim")

local T = {}

local function setup()
  local w = World.new(40, 30)
  w.core = { x = 34, y = 2 }
  local f = Factory.new(w, { startingItems = { coal = 500 } })
  for _, k in ipairs({ "fabricator", "conveyor", "chest", "stone_furnace", "stone_crusher", "greenhouse" }) do
    f.kits[k] = 99
  end
  return f
end

local function run(f, seconds) for _ = 1, math.floor(seconds * 60) do Sim.advance(f, 1 / 60) end end

local function fab(f, x, y, rot)
  local e = Build.place(f, "fabricator", x, y, rot)
  assert(e, "fabricator placed")
  Machines.setRecipe(f, e, "grassland_sample")
  return e
end

local function made(e) return (e.outbuf.grassland_sample or 0) end

local ITEMS = { "pip_seed", "stone_brick", "dirt" }

T["1. three belts, one per ingredient, into the Fabricator's 3-wide back"] = function(t)
  local f = setup()
  local e = fab(f, 10, 10, 1)                        -- spout east, back west (x = 9, y = 10..12)
  local starts = {}
  for i = 0, 2 do
    for x = 5, 9 do Build.place(f, "conveyor", x, 10 + i, 1) end   -- three belts east into its back
    starts[i + 1] = Factory.at(f, 5, 10 + i)
  end
  for _ = 1, 20 * 60 do
    for i, item in ipairs(ITEMS) do Belts.accept(f, starts[i], item, 3, 0) end
    Sim.advance(f, 1 / 60)
  end
  t.ok(made(e) >= 1, "samples made: " .. made(e))
end

T["2. one mixed belt running along its back: it takes what it needs, the rest rolls on"] = function(t)
  local f = setup()
  local e = fab(f, 10, 10, 0)                        -- spout north, back south (y = 13, x = 10..12)
  for x = 7, 16 do Build.place(f, "conveyor", x, 13, 1) end   -- passes along the back, heading east
  local chest = Build.place(f, "chest", 17, 13, 0)    -- leftovers end up here
  local start = Factory.at(f, 7, 13)
  local k = 0
  for _ = 1, 30 * 60 do
    k = k + 1
    if k % 20 == 0 then Belts.accept(f, start, ITEMS[math.floor(k / 20) % 3 + 1], 3, 0) end
    Sim.advance(f, 1 / 60)
  end
  t.ok(made(e) >= 1, "samples made: " .. made(e))
  t.ok(chest.store ~= nil, "what it didn't need carried on")
end

T["3. machines spitting straight into it (any side)"] = function(t)
  local f = setup()
  local e = fab(f, 10, 10, 1)                        -- 3x3 at x 10..12, y 10..12
  -- a furnace above it baking bricks, spout south into the Fabricator's top
  local fu = Build.place(f, "stone_furnace", 10, 8, 2)
  Machines.setRecipe(f, fu, "stone_brick")
  -- a crusher below it grinding dirt, spout north into its bottom
  local cr = Build.place(f, "stone_crusher", 10, 13, 0)
  Machines.setRecipe(f, cr, "dirt")
  Factory.addItem(f, "stone", 60)
  Machines.loadFromCore(f, fu); Machines.loadFromCore(f, cr)
  -- Pip Seeds by hand from the Core (Y on the Fabricator would do this)
  Factory.addItem(f, "pip_seed", 10)
  e.inbuf.pip_seed = 10; Factory.takeItem(f, "pip_seed", 10)
  run(f, 25)
  t.ok(made(e) >= 1, "samples made: " .. made(e))
end

T["4. a chest behind it with everything mixed in"] = function(t)
  local f = setup()
  local e = fab(f, 10, 10, 1)                        -- back west: x = 9
  local chest = Build.place(f, "chest", 9, 11, 0)
  chest.store = { pip_seed = 5, stone_brick = 5, dirt = 5 }
  run(f, 15)
  t.ok(made(e) + Factory.count(f, "grassland_sample") >= 3, "samples made: " .. made(e))
end

T["5. loaded by hand from the Core"] = function(t)
  local f = setup()
  local e = fab(f, 10, 10, 1)
  for _, id in ipairs(ITEMS) do Factory.addItem(f, id, 5) end
  t.ok(Machines.loadFromCore(f, e) > 0)
  run(f, 12)
  t.ok(made(e) >= 3, "samples made: " .. made(e))
end

return T
