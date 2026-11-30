--- Buildings (GDD §11). Every building is placed from a *kit* (D32); `kit` is the
-- recipe to craft one (by hand at the Core, 1 s each, D44, or in a Fabricator).
--   size      footprint in tiles (square)
--   rotates   has a facing: machines' front spout / a belt's direction (D46)
--   paint     can be painted in a line by holding A while flying
--   needsOre  must sit on at least one ore tile (drills)
--   smog      burns coal and makes smog (D16, D42)
--   category  build menu tab
--   locked    needs research before it can be crafted/placed (Stage 7)
--   hp        health against the Blight's creatures (Stage 8)
--   walkable  creatures walk over it instead of attacking it (belts)
--   power     (D89) power an electric machine uses while it works (it burns no coal)
--   gen       power a generator makes (a Wind Turbine's goes up and down with the wind)
--   store     power a Battery holds (power x seconds)
--   decor     (D91) how much it counts toward the Decorations points
--   pole      a Power Pole: links to poles within `wire` tiles, powers what's within `reach`
--   placesAs  (Level 2 upgrades) the building it really is, a tier up: a Fast Belt is
--             a tier-2 conveyor, a Geared Drill a tier-2 Burner Drill. `upgrades`: the
--             building it can be built on top of (the old kit goes back to the Core)
return {
  core = { name = "SEED VAULT", size = 3, hp = 300, buildable = false },

  conveyor = { name = "CONVEYOR", size = 1, hp = 4, walkable = true, rotates = true, paint = true, category = "logistics",
               kit = { iron_plate = 1 }, desc = "MOVES ITEMS. HOLD A TO PAINT." },
  junction = { name = "JUNCTION", size = 1, hp = 6, walkable = true, category = "logistics",
               kit = { iron_plate = 3 }, desc = "LETS TWO BELTS CROSS." },
  chest    = { name = "CHEST", size = 1, hp = 8, category = "logistics",
               kit = { iron_plate = 4 }, desc = "STORES ITEMS." },
  -- Level 2 upgrades (D70): crafted from the tier below, built on top of it
  fast_belt = { name = "FAST BELT", size = 1, hp = 5, walkable = true, rotates = true, paint = true, category = "logistics",
                locked = true, placesAs = "conveyor", tier = 2, upgrades = "conveyor",
                kit = { ["kit:conveyor"] = 1, gear = 1 }, desc = "TWICE AS FAST. PAINT IT OVER BELTS." },
  -- Level 2 logistics (Logistics II research)
  belt_ug  = { name = "UNDERGROUND BELT", size = 1, hp = 6, walkable = true, rotates = true, category = "logistics",
               locked = true, kit = { iron_plate = 2, gear = 2 }, desc = "PAIRS UP TO 5 TILES AWAY." },
  splitter = { name = "SPLITTER", size = 1, hp = 6, walkable = true, rotates = true, category = "logistics",
               locked = true, kit = { iron_plate = 3, gear = 2 }, desc = "SENDS A BELT LEFT AND RIGHT." },

  burner_drill  = { name = "BURNER DRILL", size = 2, hp = 16, rotates = true, needsOre = true, smog = true,
                    category = "production", kit = { iron_plate = 8 }, desc = "MINES ORE. BURNS COAL." },
  geared_drill  = { name = "GEARED DRILL", size = 2, hp = 20, rotates = true, needsOre = true, smog = true,
                    category = "production", locked = true, placesAs = "burner_drill", tier = 2, upgrades = "burner_drill",
                    kit = { ["kit:burner_drill"] = 1, gear = 4, copper_plate = 4 }, desc = "MINES TWICE AS FAST." },
  brick_furnace = { name = "BRICK FURNACE", size = 2, hp = 20, rotates = true, smog = true, category = "production",
                    selector = true, locked = true, placesAs = "stone_furnace", tier = 2, upgrades = "stone_furnace",
                    kit = { ["kit:stone_furnace"] = 1, stone = 8, copper_plate = 4 }, desc = "SMELTS TWICE AS FAST." },
  stone_furnace = { name = "STONE FURNACE", size = 2, hp = 16, rotates = true, smog = true, category = "production", selector = true,
                    kit = { stone = 10 }, desc = "SMELTS ORE. BURNS COAL." },   -- stone again (D79)
  -- D84: 3x3, so its back takes three belts: one per ingredient of a 3-ingredient recipe
  fabricator    = { name = "FABRICATOR", size = 3, hp = 24, rotates = true, smog = true, category = "production",
                    kit = { iron_plate = 12 }, desc = "ASSEMBLES SAMPLES, PARTS, KITS." },
  -- D80: old-world ruins (data/ruins.lua): placed by the map, restored in stages, never built or removed
  ruin           = { name = "RUIN", size = 3, walkable = true, ruin = true, desc = "RESTORE IT IN STAGES." },
  -- D92: a level's Landmark: a big 4x4 ruin (data/ruins.lua, landmark = true)
  landmark       = { name = "LANDMARK", size = 4, walkable = true, ruin = true, desc = "RESTORE IT IN STAGES." },
  stone_crusher = { name = "STONE CRUSHER", size = 2, hp = 16, rotates = true, smog = true, category = "production",
                    selector = true, kit = { stone = 10, iron_plate = 6 },
                    desc = "GRINDS STONE INTO DIRT (AND MORE)." },   -- Level 1 since D80 (Level 2: D70)
  -- D79: lamps light for free (burning coal caused blackouts), so the kit costs a little more
  lamp           = { name = "LAMP", size = 1, hp = 6, category = "decor", locked = true, light = 44, decor = 1,
                     kit = { iron_plate = 4, stone = 2 }, desc = "LIGHTS THE NIGHT. FREE TO RUN." },
  bramble_hedge  = { name = "BRAMBLE HEDGE", size = 1, hp = 24, category = "defense", locked = true, onBlightEdge = true,
                     kit = { pip_seed = 2 }, desc = "A THORNY WALL. GROWN FROM SEEDS." },
  pebble_thrower = { name = "PEBBLE THROWER", size = 2, hp = 20, rotates = true, category = "defense", locked = true,
                     onBlightEdge = true, kit = { iron_plate = 8, pip_seed = 4 }, desc = "TURRET. BELT IT STONE OR PLATES." },

  -- agriculture (D63, docs/AGRICULTURE.md)
  greenhouse     = { name = "GREENHOUSE", size = 2, hp = 16, rotates = true, category = "farming", selector = true,
                     kit = { iron_plate = 6, stone = 4 }, desc = "GROWS PIP SEEDS IN THE SUN." },
  water_pump     = { name = "WATER PUMP", size = 1, hp = 8, category = "farming", locked = true, needsShore = true,
                     kit = { iron_plate = 4 }, desc = "NEXT TO WATER: FILLS ITS PIPES." },
  pipe           = { name = "PIPE", size = 1, hp = 4, category = "farming", locked = true, paint = true,
                     kit = { iron_plate = 1 }, desc = "CARRIES WATER. HOLD A TO PAINT." },
  pipe_ug        = { name = "UNDERGROUND PIPE", size = 1, hp = 6, rotates = true, category = "farming", locked = true,
                     kit = { iron_plate = 3 }, desc = "PAIRS UP TO 5 TILES AWAY." },
  irrigator      = { name = "IRRIGATOR", size = 1, hp = 8, category = "farming", locked = true,
                     kit = { iron_plate = 4, stone = 2 }, desc = "WATERS FARMLAND 2 TILES AROUND." },
  -- Level 2: the Irrigator's next tier (crafted from an Irrigator kit, D70)
  bloom_sprinkler = { name = "BLOOM SPRINKLER", size = 1, hp = 10, category = "farming", locked = true,
                      upgrades = "irrigator",
                      kit = { ["kit:irrigator"] = 1, gear = 4, copper_plate = 4 },
                      desc = "WATERS AND FERTILIZES 3 TILES AROUND." },
  harvester      = { name = "HARVESTER", size = 2, hp = 16, rotates = true, category = "farming", locked = true,
                     kit = { iron_plate = 8 }, desc = "PICKS RIPE PLANTS NEARBY." },

  -- D89: electricity. Power only travels along Power Poles (no radius from generators):
  -- a pole links to poles within 6 tiles and powers anything within 2 tiles of it.
  -- Level 1 only gets 4 poles and an Electric Drill, from restoring the Old Water Wheel.
  power_pole     = { name = "POWER POLE", size = 1, hp = 6, category = "power", locked = true,
                     pole = { wire = 6, reach = 2 },
                     kit = { iron_plate = 2, copper_plate = 1 }, desc = "LINKS POLES 6 TILES AWAY. POWERS 2 TILES AROUND." },
  electric_drill = { name = "ELECTRIC DRILL", size = 2, hp = 16, rotates = true, needsOre = true, category = "power",
                     locked = true, power = 2,
                     kit = { iron_plate = 8, gear = 4, copper_plate = 4 }, desc = "MINES ORE. USES 2 POWER, NO COAL." },
  wind_turbine   = { name = "WIND TURBINE", size = 2, hp = 14, category = "power", locked = true, gen = 3,
                     kit = { iron_plate = 10, gear = 6, copper_plate = 6 }, desc = "MAKES ABOUT 3 POWER. MORE IN WIND." },
  -- D91: flowers and stone decorations, from the start of Level 1. Each counts toward
  -- the Decorations points by `decor` (painted buildings count too: src/game/decor.lua)
  flower_bed     = { name = "FLOWER BED", size = 1, hp = 6, rotates = true, category = "decor", selector = true, decor = 1,
                     kit = { stone = 4, pip_seed = 1 }, desc = "GROWS RED, YELLOW OR BLUE FLOWERS." },
  -- D92: busy near a blooming Flower Bed, it makes crops within 3 tiles grow 25% faster
  beehive        = { name = "BEEHIVE", size = 1, hp = 6, category = "farming", decor = 1,
                     kit = { iron_plate = 2, pip_seed = 3 }, desc = "NEAR A FLOWER BED: CROPS WITHIN 3 GROW 25% FASTER." },
  fence          = { name = "FENCE", size = 1, hp = 8, category = "decor", decor = 0.25, paint = true,
                     kit = { stone_brick = 1 }, desc = "A LOW STONE FENCE. HOLD A TO PAINT." },
  stone_path     = { name = "STONE PATH", size = 1, hp = 6, walkable = true, category = "decor", decor = 0.25, paint = true,
                     kit = { stone_brick = 1 }, desc = "COBBLES. HOLD A TO PAINT." },
  bench          = { name = "BENCH", size = 1, hp = 8, category = "decor", decor = 1,
                     kit = { stone_brick = 2, iron_plate = 1 }, desc = "A PLACE TO SIT." },
  statue         = { name = "STATUE", size = 1, hp = 12, category = "decor", decor = 2,
                     kit = { stone_brick = 6 }, desc = "A LITTLE STONE SPRIG." },
  fountain       = { name = "FOUNTAIN", size = 2, hp = 16, category = "decor", decor = 3,
                     kit = { stone_brick = 10, iron_plate = 4 }, desc = "SPLASHES." },
  battery        = { name = "BATTERY", size = 2, hp = 14, category = "power", locked = true, store = 600,
                     kit = { copper_plate = 8, salt = 10, stone_brick = 4 }, desc = "STORES SPARE POWER." },
}
