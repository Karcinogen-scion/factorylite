--- Buildings (GDD §11). Every building is placed from a *kit* (D32); `kit` is the
-- recipe to craft one (by hand at the Core, 1 s each, D44, or in a Fabricator).
--   size      footprint in tiles (square); w, h for a non-square one (D98), as it stands
--             facing north: it turns on its side when it faces east or west
--   turns     no facing, but Y can still turn it on its side (a non-square Battery)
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
  core = { name = "Seed Vault", size = 3, hp = 300, buildable = false },

  conveyor = { name = "Conveyor Belt", size = 1, hp = 4, walkable = true, rotates = true, paint = true, category = "logistics",
               kit = { iron_plate = 1 }, desc = "Moves items. Hold A to paint." },
  junction = { name = "Junction", size = 1, hp = 6, walkable = true, category = "logistics",
               kit = { iron_plate = 3 }, desc = "Lets two belts cross." },
  chest    = { name = "Chest", size = 1, hp = 8, category = "logistics",
               kit = { iron_plate = 4 }, desc = "Stores items." },
  -- Level 2 upgrades (D70): crafted from the tier below, built on top of it
  fast_belt = { name = "Fast Belt", size = 1, hp = 5, walkable = true, rotates = true, paint = true, category = "logistics",
                locked = true, placesAs = "conveyor", tier = 2, upgrades = "conveyor",
                kit = { ["kit:conveyor"] = 1, gear = 1 }, desc = "Twice as fast. Paint it over belts." },
  -- Level 2 logistics (Logistics II research)
  belt_ug  = { name = "Underground Belt", size = 1, hp = 6, walkable = true, rotates = true, category = "logistics",
               locked = true, kit = { iron_plate = 2, gear = 2 }, desc = "Pairs up to 5 tiles away." },
  splitter = { name = "Splitter", size = 1, hp = 6, walkable = true, rotates = true, category = "logistics",
               locked = true, kit = { iron_plate = 3, gear = 2 }, desc = "Sends a belt left and right." },

  burner_drill  = { name = "Burner Drill", size = 2, hp = 16, rotates = true, needsOre = true, smog = true,
                    category = "production", kit = { iron_plate = 8 }, desc = "Mines ore. Burns Coal." },
  geared_drill  = { name = "Geared Drill", size = 2, hp = 20, rotates = true, needsOre = true, smog = true,
                    category = "production", locked = true, placesAs = "burner_drill", tier = 2, upgrades = "burner_drill",
                    kit = { ["kit:burner_drill"] = 1, gear = 4, copper_plate = 4 }, desc = "Mines twice as fast." },
  brick_furnace = { name = "Brick Furnace", size = 2, hp = 20, rotates = true, smog = true, category = "production",
                    selector = true, locked = true, placesAs = "stone_furnace", tier = 2, upgrades = "stone_furnace",
                    kit = { ["kit:stone_furnace"] = 1, stone = 8, copper_plate = 4 }, desc = "Smelts twice as fast." },
  stone_furnace = { name = "Stone Furnace", size = 2, hp = 16, rotates = true, smog = true, category = "production", selector = true,
                    kit = { stone = 6 }, desc = "Smelts ore. Burns Coal." },   -- (playtest #8: was 10)   -- stone again (D79)
  -- D84: 3x3, so its back takes three belts: one per ingredient of a 3-ingredient recipe
  fabricator    = { name = "Fabricator", size = 3, hp = 24, rotates = true, smog = true, category = "production",
                    kit = { iron_plate = 12 }, desc = "Assembles samples, parts and buildings." },
  -- D80: old-world ruins (data/ruins.lua): placed by the map, restored in stages, never built or removed
  ruin           = { name = "Ruin", size = 3, walkable = true, ruin = true, desc = "Restore it in stages." },
  -- D92: a level's Landmark: a big 4x4 ruin (data/ruins.lua, landmark = true)
  landmark       = { name = "Landmark", size = 4, walkable = true, ruin = true, desc = "Restore it in stages." },
  stone_crusher = { name = "Stone Crusher", size = 3, w = 2, h = 3, hp = 16, rotates = true, smog = true, category = "production",
                    selector = true, kit = { stone = 10, iron_plate = 6 },
                    desc = "Grinds Stone into Dirt (and more)." },   -- Level 1 since D80 (Level 2: D70)
  -- D79: lamps light for free (burning coal caused blackouts), so the kit costs a little more
  lamp           = { name = "Lamp", size = 1, hp = 6, category = "decor", locked = true, light = 44, decor = 1,
                     kit = { iron_plate = 4, stone = 2 }, desc = "Lights the night. Free to run." },
  bramble_hedge  = { name = "Bramble Hedge", size = 1, hp = 36, regen = 0.5,   -- D107: +50%, heals by day
                     category = "defense", locked = true, onBlightEdge = true,
                     kit = { pip_seed = 2 }, desc = "A thorny wall. Grown from seeds." },
  pebble_thrower = { name = "Pebble Thrower", size = 2, hp = 20, rotates = true, category = "defense", locked = true,
                     onBlightEdge = true, kit = { iron_plate = 8, pip_seed = 4 }, desc = "Turret. Stone or plates from behind." },

  -- agriculture (D63, docs/AGRICULTURE.md)
  greenhouse     = { name = "Greenhouse", size = 3, hp = 20, rotates = true, category = "farming", selector = true,
                     kit = { iron_plate = 6, stone = 4 }, desc = "Grows Pip Seeds in the sun." },
  water_pump     = { name = "Water Pump", size = 1, hp = 8, category = "farming", locked = true, needsShore = true,
                     kit = { iron_plate = 4 }, desc = "Next to water: fills its Pipes." },
  pipe           = { name = "Pipe", size = 1, hp = 4, category = "farming", locked = true, paint = true,
                     kit = { iron_plate = 1 }, desc = "Carries water. Hold A to paint." },
  pipe_ug        = { name = "Underground Pipe", size = 1, hp = 6, rotates = true, category = "farming", locked = true,
                     kit = { iron_plate = 3 }, desc = "Pairs up to 5 tiles away." },
  irrigator      = { name = "Irrigator", size = 1, hp = 8, category = "farming", locked = true,
                     kit = { iron_plate = 4, stone = 2 }, desc = "Waters farmland 2 tiles around." },
  -- Level 2: the Irrigator's next tier (crafted from an Irrigator kit, D70)
  bloom_sprinkler = { name = "Bloom Sprinkler", size = 1, hp = 10, category = "farming", locked = true,
                      upgrades = "irrigator",
                      kit = { ["kit:irrigator"] = 1, gear = 4, copper_plate = 4 },
                      desc = "Waters and fertilizes 3 tiles around." },
  harvester      = { name = "Harvester", size = 2, hp = 16, rotates = true, category = "farming", locked = true,
                     kit = { iron_plate = 8 }, desc = "Picks ripe plants nearby." },

  -- D89: electricity. Power only travels along Power Poles (no radius from generators):
  -- a pole links to poles within 6 tiles and powers anything within 2 tiles of it.
  -- Level 1 only gets 4 poles and an Electric Drill, from restoring the Old Water Wheel.
  power_pole     = { name = "Power Pole", size = 1, hp = 6, category = "power", locked = true,
                     pole = { wire = 6, reach = 2 },
                     kit = { iron_plate = 2, copper_plate = 1 }, desc = "Links poles 6 tiles away. Powers 2 tiles around." },
  electric_drill = { name = "Electric Drill", size = 3, hp = 20, rotates = true, needsOre = true, category = "power",
                     locked = true, power = 2,
                     kit = { iron_plate = 8, gear = 4, copper_plate = 4 }, desc = "Mines ore. Uses 2 power, no Coal." },
  wind_turbine   = { name = "Wind Turbine", size = 2, hp = 14, category = "power", locked = true, gen = 3,
                     kit = { iron_plate = 10, gear = 6, copper_plate = 6 }, desc = "Makes about 3 power. More in wind." },
  -- D91: flowers and stone decorations, from the start of Level 1. Each counts toward
  -- the Decorations points by `decor` (painted buildings count too: src/game/decor.lua)
  flower_bed     = { name = "Flower Bed", size = 1, hp = 6, rotates = true, category = "decor", selector = true, decor = 1,
                     kit = { stone = 4, pip_seed = 1 }, desc = "Grows Red, Yellow or Blue Flowers." },
  -- D92: busy near a blooming Flower Bed, it makes crops within 3 tiles grow 25% faster
  beehive        = { name = "Beehive", size = 1, hp = 6, category = "farming", decor = 1,
                     kit = { iron_plate = 2, pip_seed = 3 }, desc = "Near a Flower Bed: crops within 3 grow 25% faster." },
  fence          = { name = "Fence", size = 1, hp = 8, category = "decor", decor = 0.25, paint = true,
                     kit = { stone_brick = 1 }, desc = "A low wall of Stone Bricks. Hold A to paint." },
  stone_path     = { name = "Stone Path", size = 1, hp = 6, walkable = true, category = "decor", decor = 0.25, paint = true,
                     kit = { stone_brick = 1 }, desc = "Cobbles. Hold A to paint." },
  bench          = { name = "Bench", size = 1, hp = 8, category = "decor", decor = 1,
                     kit = { stone_brick = 2, iron_plate = 1 }, desc = "A place to sit." },
  statue         = { name = "Statue", size = 1, hp = 12, category = "decor", decor = 2,
                     kit = { stone_brick = 6 }, desc = "A little Sprig, carved in stone." },
  fountain       = { name = "Fountain", size = 2, hp = 16, category = "decor", decor = 3,
                     kit = { stone_brick = 10, iron_plate = 4 }, desc = "Splashes." },
  battery        = { name = "Battery", size = 3, w = 2, h = 3, turns = true, hp = 14, category = "power", locked = true, store = 900,
                     kit = { copper_plate = 8, salt = 10, stone_brick = 4 }, desc = "Stores spare power." },
}
