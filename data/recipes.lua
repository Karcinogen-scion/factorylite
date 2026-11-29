--- Machine recipes (GDD §8). Times in seconds. Kits can also be crafted in a
-- Fabricator (D44); those recipes are generated from data/buildings.lua.
local BUILDINGS = require("data.buildings")

local R = {
  burner_drill = {
    -- drills don't take inputs: they mine the ore under them
    mine = { time = 2.0 },
  },
  stone_furnace = {
    { id = "iron_plate", inputs = { iron_ore = 1 }, output = "iron_plate", time = 2.0 },
  },
  fabricator = {},     -- kits only (D63: seeds grow now; see the greenhouse and farms)
  greenhouse = {
    { id = "pip_seed", inputs = {}, output = "pip_seed", time = 15.0 },   -- by day; twice as long at night
  },
  seed_library = {},   -- consumes Science Seeds (Stage 7)
}

-- Fabricator kit recipes: same ingredients as hand-crafting, 2 s each.
-- Kits for buildings that need research only show once they're researched
-- (src/ui/machinepanel.lua checks f.unlocked).
local kitOrder = { "conveyor", "junction", "chest", "burner_drill", "stone_furnace", "fabricator", "seed_library",
                   "bramble_hedge", "pebble_thrower", "lamp", "greenhouse", "water_pump", "pipe", "pipe_ug",
                   "irrigator", "harvester" }
for _, b in ipairs(kitOrder) do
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
