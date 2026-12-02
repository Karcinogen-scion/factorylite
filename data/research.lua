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
  victory_0 = { name = "Victory", level = 0, cost = 15, seed = "pip_seed", core = true, victory = true,
                icon = "victory", pos = { 0, 1.5 }, big = true,
                desc = { "30 Pip Seeds, spent in the", "Core. Finishes the tutorial." } },
  -- D80: research is spent in the Core, one Nature Sample a second. Level 1's is the
  -- Grassland Sample (Pip Seed + Dirt + Stone Brick, made in a Fabricator).
  pip_seed = { name = "Grassland Sample", level = 1, cost = 0, known = true, icon = "pip", iconItem = "grassland_sample",
               pos = { 0, 1.5 },
               desc = { "Pip Seed + Dirt + Stone Brick,", "in a Fabricator. Belt it to the Core." } },
  -- agriculture (D63); playtest #8: farming is Level 2's (Level 1 never needed it)
  cultivation = { name = "Cultivation", level = 2, cost = 10, seed = "grassland_sample", needs = { "pip_seed" },
                  unlocks = { "water_pump", "pipe" }, tools = { "till", "water", "plant_pip" },
                  icon = "till", pos = { 4, 1 },
                  desc = { "Till, water and plant farms.", "Pumps and Pipes bring water." } },
  irrigation = { name = "Irrigation", level = 2, cost = 24, seed = "grassland_sample", needs = { "cultivation" },
                 unlocks = { "irrigator", "pipe_ug" }, icon = "water", pos = { 5, 1 },
                 desc = { "Irrigators water farmland.", "Underground Pipes too." } },
  harvesting = { name = "Harvester", level = 2, cost = 30, seed = "grassland_sample", needs = { "cultivation" },
                 unlocks = { "harvester" }, icon = "harvest", pos = { 5, 3 },
                 desc = { "Picks and replants ripe", "plants for you." } },
  lamps = { name = "Lamps", level = 1, cost = 12, seed = "grassland_sample", needs = { "pip_seed" },
            unlocks = { "lamp" }, icon = "lamp", pos = { 1, 2.5 },
            desc = { "Lamps. Free to run.", "They count as decorations." } },
  bramble_hedge = { name = "Bramble Hedges", level = 1, cost = 15, seed = "grassland_sample", needs = { "pip_seed" },
                    unlocks = { "bramble_hedge" }, icon = "hedge", pos = { 1, 0.5 },
                    desc = { "A thorny wall the Blight", "can't creep through." } },
  pebble_thrower = { name = "Pebble Thrower", level = 1, cost = 30, seed = "grassland_sample", needs = { "bramble_hedge" },
                     unlocks = { "pebble_thrower" }, icon = "turret", pos = { 2, 0.5 },
                     desc = { "A little turret. Belt it", "stone to keep it throwing." } },
  drone_tuneup = { name = "Drone Tune-up", level = 1, cost = 24, seed = "grassland_sample", needs = { "pip_seed" },
                   effect = "drone_speed", icon = "drone", pos = { 2, 2.5 },
                   desc = { "Sprig flies 20% faster.", "" } },
  -- D80: once everything else is researched, Endless Research appears: every level
  -- is worth a Victory Point, and each costs half as much again as the last
  endless_1 = { name = "Endless Research", level = 1, cost = 60, levels = 999, growth = 1.5, endless = true,
                seed = "grassland_sample", needs = { "pip_seed" }, icon = "victory", iconItem = "grassland_sample",
                pos = { 3, 1.5 }, big = true,
                desc = { "Each level: 1 Victory Point.", "Each costs 1.5x the last." } },
  victory_1 = { name = "Victory", level = 1, cost = 180, seed = "grassland_sample", needs = { "pip_seed" },
                victory = true, icon = "victory", pos = { 3, 1.5 }, big = true,
                desc = { "Wins the level.", "" } },
  -- (playtest #4: Level 1 costs tripled, Cultivation doubled, so a few Greenhouses
-- aren't enough and farming pays off)
  -- Level 2 (teasers in Level 1). Layout and icons get their final pass in stage E.
  logistics_2 = { iconBuilding = "belt_ug", name = "Logistics II", level = 2, cost = 40, seed = "grassland_sample", needs = { "pip_seed" },
                  unlocks = { "belt_ug", "splitter" }, icon = "suction", pos = { 4, 0 },
                  desc = { "Underground Belts (5 tiles)", "and splitters." } },
  copper_gears = { iconItem = "gear", name = "Copper and Gears", level = 2, cost = 50, seed = "grassland_sample", needs = { "pip_seed" },
                   unlocks = { "copper_plate", "gear" }, icon = "drone", pos = { 4, 2 },
                   desc = { "Furnaces smelt Copper. The", "Fabricator makes Gears." } },
  sprout_seed = { name = "Sprout Seed", level = 2, cost = 0, known = true, icon = "sprout", pos = { 6, 0.5 },
                  desc = { "Grows in fertilized soil. The", "Greenhouse makes the first." } },
  -- (D81: the Stone Crusher itself is a Level 1 building; this tech teaches it Minerals)
  stone_crusher = { iconItem = "minerals", name = "Minerals", level = 2, cost = 60, seed = "grassland_sample", needs = { "copper_gears" },
                    unlocks = { "minerals", "sprout_seed", "riverbank_sample" }, tools = { "fertilize", "plant_sprout" },
                    icon = "drone", pos = { 5, 2 },
                    desc = { "The crusher grinds Minerals:", "sprouts grow in fertilized soil." } },
  salting = { iconItem = "salt", name = "Salting", level = 2, cost = 50, seed = "grassland_sample", needs = { "stone_crusher" },
              unlocks = { "salt" }, tools = { "salt" }, icon = "drone", pos = { 6, 3 },
              desc = { "The Salt tool withers a tile:", "it kills Blight or makes a firebreak." } },
  regrowth = { iconItem = "grass_seed", name = "Regrowth", level = 2, cost = 50, seed = "riverbank_sample", needs = { "stone_crusher" },
               unlocks = { "bloom_sprinkler", "grass_seed" }, tools = { "plant_grass" }, icon = "sprout", pos = { 7, 1.5 },
               desc = { "Grass Seeds regrow withered", "ground. And the Bloom Sprinkler." } },
  long_suction = { iconBuilding = "splitter", name = "Long Suction", level = 2, cost = 30, seed = "riverbank_sample", needs = { "stone_crusher" },
                   unlocks = { "long_suction" },
                   icon = "suction", pos = { 6, 1.5 },
                   desc = { "Machines reach two belts", "deep behind them." } },
  -- D89: electricity (Level 1 only gets a taste, from the Old Water Wheel)
  electricity = { iconBuilding = "power_pole", name = "Electricity", level = 2, cost = 50, seed = "grassland_sample",
                  needs = { "copper_gears" }, unlocks = { "power_pole", "electric_drill" }, icon = "drone", pos = { 5, 4 },
                  desc = { "Power Poles and the", "Electric Drill." } },
  wind_power = { iconBuilding = "wind_turbine", name = "Wind Power", level = 2, cost = 60, seed = "riverbank_sample",
                 needs = { "electricity" }, unlocks = { "wind_turbine", "battery" }, icon = "drone",
                 pos = { 7, 4 }, desc = { "Wind Turbines and", "Batteries." } },
  -- tier 4 (Sprout): the higher-tier buildings, each crafted from the one below (D70)
  fast_belt = { iconBuilding = "fast_belt", name = "Fast Belt", level = 2, cost = 80, seed = "riverbank_sample", needs = { "logistics_2", "regrowth" },
                unlocks = { "fast_belt" }, icon = "suction", pos = { 8, 0 },
                desc = { "Belts twice as fast. Paint", "them over your old belts." } },
  geared_drill = { iconBuilding = "geared_drill", name = "Geared Drill", level = 2, cost = 60, seed = "riverbank_sample", needs = { "regrowth" },
                   unlocks = { "geared_drill" }, icon = "drone", pos = { 8, 1 },
                   desc = { "Drills twice as fast. Build", "one on top of a Burner Drill." } },
  brick_furnace = { iconBuilding = "brick_furnace", name = "Brick Furnace", level = 2, cost = 60, seed = "riverbank_sample", needs = { "regrowth" },
                    unlocks = { "brick_furnace" }, icon = "drone", pos = { 8, 2 },
                    desc = { "Smelts twice as fast. Build", "one on top of a Stone Furnace." } },
  -- stackable upgrades (D70, playtest #6): one node each, researched up to 3 times;
  -- each level costs twice the last (cost = level 1's)
  drill_speed = { name = "Drill Speed", level = 2, cost = 20, levels = 3, seed = "riverbank_sample", needs = { "geared_drill" },
                  upgrade = "drill", per = 0.25, iconBuilding = "geared_drill", iconUp = true, pos = { 9, 0 },
                  desc = { "Drills mine 25% faster", "each level." } },
  furnace_speed = { name = "Furnace Speed", level = 2, cost = 20, levels = 3, seed = "riverbank_sample", needs = { "brick_furnace" },
                    upgrade = "furnace", per = 0.25, iconBuilding = "brick_furnace", iconUp = true, pos = { 9, 1 },
                    desc = { "Furnaces smelt 25% faster", "each level." } },
  growth = { name = "Growth", level = 2, cost = 25, levels = 3, seed = "riverbank_sample", needs = { "regrowth" },
             upgrade = "grow", per = 0.2, iconBuilding = "greenhouse", iconUp = true, pos = { 9, 2 },
             desc = { "Crops grow 20% faster", "each level." } },
  library_speed = { name = "Research Speed", level = 2, cost = 30, levels = 3, seed = "riverbank_sample", needs = { "regrowth" },
                    upgrade = "library", per = 0.2, iconItem = "grassland_sample", iconUp = true, pos = { 9, 3 },
                    desc = { "The Core researches 20%", "faster each level." } },
  -- D85: Level 2's Endless Research (each level a Victory Point), once its tree is done
  endless_2 = { name = "Endless Research", level = 2, cost = 80, levels = 999, growth = 1.5, endless = true,
                seed = "riverbank_sample", needs = { "regrowth" }, icon = "victory", iconItem = "riverbank_sample",
                pos = { 10.5, 1.5 }, big = true,
                desc = { "Each level: 1 Victory Point.", "Each costs 1.5x the last." } },
  victory_2 = { name = "Victory", level = 2, cost = 300, seed = "riverbank_sample", needs = { "regrowth" },
                victory = true, icon = "victory", pos = { 10.5, 1.5 }, big = true,
                desc = { "Wins the level.", "" } },
}
