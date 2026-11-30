--- The research tree (GDD §13, D22, D37-D40). Each level caps how far you can
-- go (`level` <= the level's researchCap); the next level's techs show as
-- locked "LV N" teasers. Seeds are consumed one at a time by Seed Libraries.
--
--   cost     seeds needed            seed    which seed it consumes
--   needs    prerequisite tech ids   unlocks buildings it unlocks
--   tools    tool-bar tools it unlocks (D63)
--   effect   special effect id       victory wins the level (D37)
--   pos      {column, row} in the research menu's tree (layout per level)
--   icon     cell in assets/sprites/tech.png

return {
  -- Level 0 (the tutorial): one node, paid in Pip Seeds spent in the Core
  victory_0 = { name = "VICTORY", level = 0, cost = 30, seed = "pip_seed", core = true, victory = true,
                icon = "victory", pos = { 0, 1.5 }, big = true,
                desc = { "30 PIP SEEDS, SPENT IN THE", "CORE. FINISHES THE TUTORIAL." } },
  -- D80: research is spent in the Core, one Nature Sample a second. Level 1's is the
  -- Grassland Sample (Pip Seed + Dirt + Stone Brick, made in a Fabricator).
  pip_seed = { name = "GRASSLAND SAMPLE", level = 1, cost = 0, known = true, icon = "pip", iconItem = "grassland_sample",
               pos = { 0, 1.5 },
               desc = { "PIP SEED + DIRT + STONE BRICK,", "IN A FABRICATOR. BELT IT TO THE CORE." } },
  -- agriculture (D63)
  cultivation = { name = "CULTIVATION", level = 1, cost = 10, seed = "grassland_sample", needs = { "pip_seed" },
                  unlocks = { "water_pump", "pipe" }, tools = { "till", "water", "plant_pip" },
                  icon = "till", pos = { 1, 1 },
                  desc = { "TILL, WATER AND PLANT FARMS.", "PUMPS AND PIPES BRING WATER." } },
  irrigation = { name = "IRRIGATION", level = 1, cost = 24, seed = "grassland_sample", needs = { "cultivation" },
                 unlocks = { "irrigator", "pipe_ug" }, icon = "water", pos = { 2, 1 },
                 desc = { "IRRIGATORS WATER FARMLAND.", "UNDERGROUND PIPES TOO." } },
  harvesting = { name = "HARVESTER", level = 1, cost = 30, seed = "grassland_sample", needs = { "cultivation" },
                 unlocks = { "harvester" }, icon = "harvest", pos = { 2, 2 },
                 desc = { "PICKS AND REPLANTS RIPE", "PLANTS FOR YOU." } },
  lamps = { name = "LAMPS", level = 1, cost = 12, seed = "grassland_sample", needs = { "pip_seed" },
            unlocks = { "lamp" }, icon = "lamp", pos = { 1, 2 },
            desc = { "LAMPS. FREE TO RUN.", "THEY COUNT AS DECORATIONS." } },
  bramble_hedge = { name = "BRAMBLE HEDGES", level = 1, cost = 15, seed = "grassland_sample", needs = { "pip_seed" },
                    unlocks = { "bramble_hedge" }, icon = "hedge", pos = { 1, 0 },
                    desc = { "A THORNY WALL THE BLIGHT", "CAN'T CREEP THROUGH." } },
  pebble_thrower = { name = "PEBBLE THROWER", level = 1, cost = 30, seed = "grassland_sample", needs = { "bramble_hedge" },
                     unlocks = { "pebble_thrower" }, icon = "turret", pos = { 2, 0 },
                     desc = { "A LITTLE TURRET. BELT IT", "STONE TO KEEP IT THROWING." } },
  drone_tuneup = { name = "DRONE TUNE-UP", level = 1, cost = 24, seed = "grassland_sample", needs = { "pip_seed" },
                   effect = "drone_speed", icon = "drone", pos = { 1, 3 },
                   desc = { "SPRIG FLIES 20% FASTER.", "" } },
  -- D80: once everything else is researched, Endless Research appears: every level
  -- is worth a Victory Point, and each costs half as much again as the last
  endless_1 = { name = "ENDLESS RESEARCH", level = 1, cost = 60, levels = 999, growth = 1.5, endless = true,
                seed = "grassland_sample", needs = { "pip_seed" }, icon = "victory", iconItem = "grassland_sample",
                pos = { 3, 1.5 }, big = true,
                desc = { "EACH LEVEL: 1 VICTORY POINT.", "EACH COSTS 1.5X THE LAST." } },
  victory_1 = { name = "VICTORY", level = 1, cost = 180, seed = "grassland_sample", needs = { "cultivation" },
                victory = true, icon = "victory", pos = { 3, 1.5 }, big = true,
                desc = { "WINS THE LEVEL.", "" } },
  -- (playtest #4: Level 1 costs tripled, Cultivation doubled, so a few Greenhouses
-- aren't enough and farming pays off)
  -- Level 2 (teasers in Level 1). Layout and icons get their final pass in stage E.
  logistics_2 = { iconBuilding = "belt_ug", name = "LOGISTICS II", level = 2, cost = 40, seed = "grassland_sample", needs = { "pip_seed" },
                  unlocks = { "belt_ug", "splitter" }, icon = "suction", pos = { 4, 0 },
                  desc = { "UNDERGROUND BELTS (5 TILES)", "AND SPLITTERS." } },
  copper_gears = { iconItem = "gear", name = "COPPER AND GEARS", level = 2, cost = 50, seed = "grassland_sample", needs = { "pip_seed" },
                   unlocks = { "copper_plate", "gear" }, icon = "drone", pos = { 4, 2 },
                   desc = { "FURNACES SMELT COPPER. THE", "FABRICATOR MAKES GEARS." } },
  sprout_seed = { name = "SPROUT SEED", level = 2, cost = 0, known = true, icon = "sprout", pos = { 6, 0.5 },
                  desc = { "GROWS IN FERTILIZED SOIL. THE", "GREENHOUSE MAKES THE FIRST." } },
  -- (D81: the Stone Crusher itself is a Level 1 building; this tech teaches it Minerals)
  stone_crusher = { iconItem = "minerals", name = "MINERALS", level = 2, cost = 60, seed = "grassland_sample", needs = { "copper_gears" },
                    unlocks = { "minerals", "sprout_seed", "riverbank_sample" }, tools = { "fertilize", "plant_sprout" },
                    icon = "drone", pos = { 5, 2 },
                    desc = { "THE CRUSHER GRINDS MINERALS:", "SPROUTS GROW IN FERTILIZED SOIL." } },
  salting = { iconItem = "salt", name = "SALTING", level = 2, cost = 50, seed = "grassland_sample", needs = { "stone_crusher" },
              unlocks = { "salt" }, tools = { "salt" }, icon = "drone", pos = { 6, 3 },
              desc = { "THE SALT TOOL WITHERS A TILE:", "IT KILLS BLIGHT OR MAKES A FIREBREAK." } },
  regrowth = { iconItem = "grass_seed", name = "REGROWTH", level = 2, cost = 50, seed = "riverbank_sample", needs = { "stone_crusher" },
               unlocks = { "bloom_sprinkler", "grass_seed" }, tools = { "plant_grass" }, icon = "sprout", pos = { 7, 1.5 },
               desc = { "GRASS SEEDS REGROW WITHERED", "GROUND. AND THE BLOOM SPRINKLER." } },
  long_suction = { iconBuilding = "splitter", name = "LONG SUCTION", level = 2, cost = 30, seed = "riverbank_sample", needs = { "stone_crusher" },
                   unlocks = { "long_suction" },
                   icon = "suction", pos = { 6, 1.5 },
                   desc = { "MACHINES REACH TWO BELTS", "DEEP BEHIND THEM." } },
  -- D89: electricity (Level 1 only gets a taste, from the Old Water Wheel)
  electricity = { iconBuilding = "power_pole", name = "ELECTRICITY", level = 2, cost = 50, seed = "grassland_sample",
                  needs = { "copper_gears" }, unlocks = { "power_pole", "electric_drill" }, icon = "drone", pos = { 5, 4 },
                  desc = { "POWER POLES AND THE", "ELECTRIC DRILL." } },
  wind_power = { iconBuilding = "wind_turbine", name = "WIND POWER", level = 2, cost = 60, seed = "riverbank_sample",
                 needs = { "electricity" }, unlocks = { "wind_turbine", "battery" }, icon = "drone",
                 pos = { 7, 4 }, desc = { "WIND TURBINES AND", "BATTERIES." } },
  -- tier 4 (Sprout): the higher-tier buildings, each crafted from the one below (D70)
  fast_belt = { iconBuilding = "fast_belt", name = "FAST BELT", level = 2, cost = 80, seed = "riverbank_sample", needs = { "logistics_2", "regrowth" },
                unlocks = { "fast_belt" }, icon = "suction", pos = { 8, 0 },
                desc = { "BELTS TWICE AS FAST. PAINT", "THEM OVER YOUR OLD BELTS." } },
  geared_drill = { iconBuilding = "geared_drill", name = "GEARED DRILL", level = 2, cost = 60, seed = "riverbank_sample", needs = { "regrowth" },
                   unlocks = { "geared_drill" }, icon = "drone", pos = { 8, 1 },
                   desc = { "DRILLS TWICE AS FAST. BUILD", "ONE ON TOP OF A BURNER DRILL." } },
  brick_furnace = { iconBuilding = "brick_furnace", name = "BRICK FURNACE", level = 2, cost = 60, seed = "riverbank_sample", needs = { "regrowth" },
                    unlocks = { "brick_furnace" }, icon = "drone", pos = { 8, 2 },
                    desc = { "SMELTS TWICE AS FAST. BUILD", "ONE ON TOP OF A STONE FURNACE." } },
  -- stackable upgrades (D70, playtest #6): one node each, researched up to 3 times;
  -- each level costs twice the last (cost = level 1's)
  drill_speed = { name = "DRILL SPEED", level = 2, cost = 20, levels = 3, seed = "riverbank_sample", needs = { "geared_drill" },
                  upgrade = "drill", per = 0.25, iconBuilding = "geared_drill", iconUp = true, pos = { 9, 0 },
                  desc = { "DRILLS MINE 25% FASTER", "EACH LEVEL." } },
  furnace_speed = { name = "FURNACE SPEED", level = 2, cost = 20, levels = 3, seed = "riverbank_sample", needs = { "brick_furnace" },
                    upgrade = "furnace", per = 0.25, iconBuilding = "brick_furnace", iconUp = true, pos = { 9, 1 },
                    desc = { "FURNACES SMELT 25% FASTER", "EACH LEVEL." } },
  growth = { name = "GROWTH", level = 2, cost = 25, levels = 3, seed = "riverbank_sample", needs = { "regrowth" },
             upgrade = "grow", per = 0.2, iconBuilding = "greenhouse", iconUp = true, pos = { 9, 2 },
             desc = { "CROPS GROW 20% FASTER", "EACH LEVEL." } },
  library_speed = { name = "RESEARCH SPEED", level = 2, cost = 30, levels = 3, seed = "riverbank_sample", needs = { "regrowth" },
                    upgrade = "library", per = 0.2, iconItem = "grassland_sample", iconUp = true, pos = { 9, 3 },
                    desc = { "THE CORE RESEARCHES 20%", "FASTER EACH LEVEL." } },
  -- D85: Level 2's Endless Research (each level a Victory Point), once its tree is done
  endless_2 = { name = "ENDLESS RESEARCH", level = 2, cost = 80, levels = 999, growth = 1.5, endless = true,
                seed = "riverbank_sample", needs = { "regrowth" }, icon = "victory", iconItem = "riverbank_sample",
                pos = { 10.5, 1.5 }, big = true,
                desc = { "EACH LEVEL: 1 VICTORY POINT.", "EACH COSTS 1.5X THE LAST." } },
  victory_2 = { name = "VICTORY", level = 2, cost = 300, seed = "riverbank_sample", needs = { "regrowth" },
                victory = true, icon = "victory", pos = { 10.5, 1.5 }, big = true,
                desc = { "WINS THE LEVEL.", "" } },
}
