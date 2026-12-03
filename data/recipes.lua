--- Machine recipes (GDD §8). Times in seconds. Kits can also be crafted in a
-- Fabricator (D44); those recipes are generated from data/buildings.lua.
local BUILDINGS = require("data.buildings")

local R = {
  burner_drill = {
    -- drills don't take inputs: they mine the ore under them. Seconds per item at 100%
    -- (four ore tiles at richness 1). Playtest #8 (D112): iron, copper and salt 10x
    -- slower, stone 4x, coal the same; playtest #9: then 50% faster (not coal).
    -- Level 0 keeps the old 2 s for all (classicSpeeds).
    mine = { time = 2.0, byItem = { iron_ore = 40 / 3, copper_ore = 40 / 3, salt_rock = 40 / 3, stone = 16 / 3, coal = 2 } },
  },
  -- (playtest #8: 5x slower, was 2 s; playtest #9: 50% faster again, 6.7 s; Level 0 keeps 2 s)
  stone_furnace = {
    { id = "iron_plate", inputs = { iron_ore = 1 }, output = "iron_plate", time = 20 / 3 },
    { id = "stone_brick", inputs = { stone = 2 }, output = "stone_brick", time = 20 / 3 },   -- D80
    -- Level 2: once Copper and Gears is researched
    { id = "copper_plate", inputs = { copper_ore = 1 }, output = "copper_plate", time = 20 / 3,
      requires = function(f) return f.unlocked ~= nil and f.unlocked.copper_plate == true end },
  },
  -- Level 2 (D70): two ingredients for Minerals (the fertilizer), salt rock for Salt
  stone_crusher = {
    { id = "dirt", inputs = { stone = 1 }, output = "dirt", outputN = 2, time = 1.5 },   -- D80: for samples
    { id = "minerals", inputs = { stone = 1, iron_ore = 1 }, output = "minerals", outputN = 2, time = 2.0,
      requires = function(f) return f.unlocked ~= nil and f.unlocked.minerals == true end },
    { id = "salt", inputs = { salt_rock = 1 }, output = "salt", outputN = 2, time = 1.5,
      requires = function(f) return f.unlocked ~= nil and f.unlocked.salt == true end },
  },
  -- parts first (Level 2: gears), then kits (D63: seeds grow now; see the greenhouse and farms)
  fabricator = {
    -- D80: the first Nature Sample, Fabricator only (research is spent in the Core):
    -- Pip Seed (Level 1's need) + Stone Brick (the pot) + Dirt (Level 1's intermediate)
    { id = "grassland_sample", inputs = { pip_seed = 1, dirt = 1, stone_brick = 1 }, output = "grassland_sample",
      time = 2.0, part = true, always = true },
    { id = "gear", inputs = { iron_plate = 2 }, output = "gear", time = 1.0, part = true },
    -- Level 2's Nature Sample (D82, D83), unlocked by the Minerals research. Every sample is:
    -- the level's new need (its seed) + a Stone Brick (the pot) + the level's new intermediate
    { id = "riverbank_sample", inputs = { sprout_seed = 1, stone_brick = 1, minerals = 1 }, output = "riverbank_sample",
      time = 2.0, part = true },
    -- D91: a flower makes two of its colour's dye (always available, like the Grassland Sample)
    { id = "red_dye", inputs = { red_flower = 1 }, output = "red_dye", outputN = 2, time = 1.0, part = true, always = true },
    { id = "yellow_dye", inputs = { yellow_flower = 1 }, output = "yellow_dye", outputN = 2, time = 1.0, part = true, always = true },
    { id = "blue_dye", inputs = { blue_flower = 1 }, output = "blue_dye", outputN = 2, time = 1.0, part = true, always = true },
  },
  -- D91: a Flower Bed grows the colour you pick, slowly, from nothing
  flower_bed = {
    { id = "red_flower", inputs = {}, output = "red_flower", time = 20.0 },
    { id = "yellow_flower", inputs = {}, output = "yellow_flower", time = 20.0 },
    { id = "blue_flower", inputs = {}, output = "blue_flower", time = 20.0 },
  },
  greenhouse = {
    { id = "pip_seed", inputs = {}, output = "pip_seed", time = 4.0 },    -- by day; twice as long at night (playtest #8: was 15)
    -- Level 2 (D70): slowly, from Minerals; Grass Seeds from Pip Seeds
    { id = "sprout_seed", inputs = { minerals = 1 }, output = "sprout_seed", time = 4.0,    -- (playtest #8: was 40)
      requires = function(f) return f.unlocked ~= nil and f.unlocked.sprout_seed == true end },
    { id = "grass_seed", inputs = { pip_seed = 1 }, output = "grass_seed", time = 15.0,
      requires = function(f) return f.unlocked ~= nil and f.unlocked.grass_seed == true end },
  },
}

-- Parts the Fabricator can make (shown in its picker's PARTS row once unlocked).
R.PARTS = { gear = true, grassland_sample = true, riverbank_sample = true,
            red_dye = true, yellow_dye = true, blue_dye = true }

-- Fabricator kit recipes: same ingredients as hand-crafting, 2 s each.
-- Kits for buildings that need research only show once they're researched
-- (src/ui/machinepanel.lua checks f.unlocked).
for _, entry in ipairs(require("data.catalog")) do   -- D81: every building in the catalog, in its order
  local b = entry.id
  local def = BUILDINGS[b]
  if def and def.kit then
    R.fabricator[#R.fabricator + 1] = { id = "kit_" .. b, inputs = def.kit, output = "kit:" .. b, time = 2.0 }
  end
end

-- Fuel (D42): burners draw coal from the Core; one coal lasts this long while working.
R.FUEL_PER_COAL = 10.0

-- Drill output: which item each ore code yields
R.ORE_ITEM = { [1] = "iron_ore", [2] = "coal", [3] = "stone", [4] = "copper_ore", [5] = "salt_rock" }

return R
