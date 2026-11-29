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
  pip_seed = { name = "PIP SEED", level = 1, cost = 0, known = true, icon = "pip", pos = { 0, 1.5 },
               desc = { "OUR FIRST RESEARCH SEED. THE", "GREENHOUSE GROWS THEM." } },
  -- agriculture (D63)
  cultivation = { name = "CULTIVATION", level = 1, cost = 10, seed = "pip_seed", needs = { "pip_seed" },
                  unlocks = { "water_pump", "pipe" }, tools = { "till", "water", "plant_pip" },
                  icon = "till", pos = { 1, 1 },
                  desc = { "TILL, WATER AND PLANT FARMS.", "PUMPS AND PIPES BRING WATER." } },
  irrigation = { name = "IRRIGATION", level = 1, cost = 24, seed = "pip_seed", needs = { "cultivation" },
                 unlocks = { "irrigator", "pipe_ug" }, icon = "water", pos = { 2, 1 },
                 desc = { "IRRIGATORS WATER FARMLAND.", "UNDERGROUND PIPES TOO." } },
  harvesting = { name = "HARVESTER", level = 1, cost = 30, seed = "pip_seed", needs = { "cultivation" },
                 unlocks = { "harvester" }, icon = "harvest", pos = { 2, 2 },
                 desc = { "PICKS AND REPLANTS RIPE", "PLANTS FOR YOU." } },
  lamps = { name = "LAMPS", level = 1, cost = 12, seed = "pip_seed", needs = { "pip_seed" },
            unlocks = { "lamp" }, icon = "lamp", pos = { 1, 2 },
            desc = { "LIGHT UP THE NIGHT. LAMPS", "BURN A LITTLE COAL WHILE LIT." } },
  bramble_hedge = { name = "BRAMBLE HEDGES", level = 1, cost = 15, seed = "pip_seed", needs = { "pip_seed" },
                    unlocks = { "bramble_hedge" }, icon = "hedge", pos = { 1, 0 },
                    desc = { "A THORNY WALL THE BLIGHT", "CAN'T CREEP THROUGH." } },
  pebble_thrower = { name = "PEBBLE THROWER", level = 1, cost = 30, seed = "pip_seed", needs = { "bramble_hedge" },
                     unlocks = { "pebble_thrower" }, icon = "turret", pos = { 2, 0 },
                     desc = { "A LITTLE TURRET. BELT IT", "STONE TO KEEP IT THROWING." } },
  drone_tuneup = { name = "DRONE TUNE-UP", level = 1, cost = 24, seed = "pip_seed", needs = { "pip_seed" },
                   effect = "drone_speed", icon = "drone", pos = { 1, 3 },
                   desc = { "SPRIG FLIES 20% FASTER.", "" } },
  victory_1 = { name = "VICTORY", level = 1, cost = 180, seed = "pip_seed", needs = { "cultivation" },
                victory = true, icon = "victory", pos = { 3, 1.5 }, big = true,
                desc = { "WINS THE LEVEL. THE ARCHIVIST", "WILL BE SO PROUD OF YOU." } },
  -- (playtest #4: Level 1 costs tripled, Cultivation doubled, so a few Greenhouses
-- aren't enough and farming pays off)
  -- Level 2 (teasers in Level 1). Layout and icons get their final pass in stage E.
  logistics_2 = { name = "LOGISTICS II", level = 2, cost = 20, seed = "pip_seed", needs = { "pip_seed" },
                  unlocks = { "belt_ug", "splitter" }, icon = "suction", pos = { 4, 0.5 },
                  desc = { "UNDERGROUND BELTS (5 TILES)", "AND SPLITTERS." } },
  copper_gears = { name = "COPPER AND GEARS", level = 2, cost = 25, seed = "pip_seed", needs = { "pip_seed" },
                   unlocks = { "copper_plate", "gear" }, icon = "drone", pos = { 4, 1.5 },
                   desc = { "FURNACES SMELT COPPER. THE", "FABRICATOR MAKES GEARS." } },
  sprout_seed = { name = "SPROUT SEED", level = 2, cost = 0, needs = { "stone_crusher" }, icon = "sprout", pos = { 3, 0.4 },
                  desc = { "GROWS IN FERTILIZED SOIL. THE", "GREENHOUSE MAKES THE FIRST." } },
  stone_crusher = { name = "STONE CRUSHER", level = 2, cost = 30, seed = "pip_seed", needs = { "copper_gears" },
                    unlocks = { "stone_crusher", "sprout_seed" }, tools = { "fertilize", "plant_sprout" },
                    icon = "drone", pos = { 4, 2.5 },
                    desc = { "MINERALS FERTILIZE SOIL: SPROUTS", "GROW IN IT. AND SALT ROCK." } },
  salting = { name = "SALTING", level = 2, cost = 25, seed = "pip_seed", needs = { "stone_crusher" },
              tools = { "salt" }, icon = "drone", pos = { 5, 3 },
              desc = { "THE SALT TOOL WITHERS A TILE:", "IT KILLS BLIGHT OR MAKES A FIREBREAK." } },
  regrowth = { name = "REGROWTH", level = 2, cost = 50, seed = "sprout_seed", needs = { "stone_crusher" },
               unlocks = { "bloom_sprinkler", "grass_seed" }, tools = { "plant_grass" }, icon = "sprout", pos = { 5, 2 },
               desc = { "GRASS SEEDS REGROW WITHERED", "GROUND. AND THE BLOOM SPRINKLER." } },
  long_suction = { name = "LONG SUCTION", level = 2, cost = 30, seed = "sprout_seed", needs = { "stone_crusher" },
                   unlocks = { "long_suction" },
                   icon = "suction", pos = { 3, 2.2 },
                   desc = { "MACHINES REACH TWO BELTS", "DEEP BEHIND THEM." } },
}
