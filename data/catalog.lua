--- The building catalog (D81): one list, in menu order, with the level each
-- building first appears in. Every level offers the buildings of its own level and
-- the ones before (up to its research cap), still subject to research
-- (`locked` buildings need a tech). Levels never list buildings themselves, so a
-- change to a building, its kit or its recipes applies everywhere.
return {
  { id = "conveyor", level = 0 },
  { id = "burner_drill", level = 0 },
  { id = "stone_furnace", level = 0 },
  { id = "greenhouse", level = 0 },
  { id = "junction", level = 1 },
  { id = "chest", level = 1 },
  { id = "stone_crusher", level = 1 },
  { id = "fabricator", level = 1 },
  { id = "lamp", level = 1 },
  { id = "bramble_hedge", level = 1 },
  { id = "pebble_thrower", level = 1 },
  { id = "water_pump", level = 2 },        -- playtest #8: farming is Level 2's
  { id = "pipe", level = 2 },
  { id = "pipe_ug", level = 2 },
  { id = "irrigator", level = 2 },
  { id = "harvester", level = 2 },
  { id = "flower_bed", level = 1 },        -- D91: decorations, from the start of Level 1
  { id = "beehive", level = 2 },           -- D92 (playtest #8: with farming, in Level 2)
  { id = "fence", level = 1 },
  { id = "stone_path", level = 1 },
  { id = "bench", level = 1 },
  { id = "statue", level = 1 },
  { id = "fountain", level = 1 },
  { id = "power_pole", level = 1 },        -- D89: in Level 1 only from the Old Water Wheel
  { id = "electric_drill", level = 1 },
  { id = "fast_belt", level = 2 },
  { id = "belt_ug", level = 2 },
  { id = "splitter", level = 2 },
  { id = "geared_drill", level = 2 },
  { id = "brick_furnace", level = 2 },
  { id = "bloom_sprinkler", level = 2 },
  { id = "wind_turbine", level = 2 },
  { id = "battery", level = 2 },
}
