--- Ruins (D79/D80): old-world buildings you restore in stages. Each stage asks for
-- materials, mostly intermediates; deliver them by belt or from the Core (A on the
-- ruin, then Y). Restoring (the REBUILD stage) earns a Victory Point, makes the
-- building work again and gives a journal page from the old world (D103). IMPROVE is
-- optional and makes the reward bigger. Numbers are first guesses.
--
--   stages[i] = { name, needs = { item = n } }   (1 CLEAR, 2 REBUILD, 3 IMPROVE)
--   perk[k]   = what it does after stage k (2 restored, 3 improved)
--   (the journal page each place gives is in data/journal.lua, D103)
--   size      = footprint in tiles (square)
--   gives[k]  = kits added to the Core when stage k is finished (once)

return {
  water_wheel = {
    name = "Old Water Wheel", size = 3,
    stages = {
      { name = "Clear", needs = { stone = 20 } },
      { name = "Rebuild", needs = { stone_brick = 30, iron_plate = 30 } },
      { name = "Improve", needs = { stone_brick = 60, iron_plate = 60 } },
    },
    -- D89: a generator like any other: power reaches machines only through Power Poles
    power = { [2] = 6, [3] = 12 },
    gives = { [2] = { power_pole = 4, electric_drill = 1 } },   -- kits, once, when restored
    perk = { [2] = "Makes 6 power. Gives 4 Power Poles and an Electric Drill.",
             [3] = "Makes 12 power." },
  },
  old_greenhouse = {
    name = "Old Greenhouse", size = 3,
    stages = {
      { name = "Clear", needs = { stone = 15 } },
      { name = "Rebuild", needs = { dirt = 40, stone_brick = 20, pip_seed = 10 } },
      { name = "Improve", needs = { dirt = 80, grassland_sample = 20 } },
    },
    seeds = { [2] = 3, [3] = 1.5 },                -- a Pip Seed into the Core every this many seconds
    perk = { [2] = "Grows a Pip Seed every 3 s, straight into the Core.",   -- (playtest #8: Greenhouses take 4 s now)
             [3] = "A Pip Seed every 1.5 s." },
  },
  -- D85: first found in Level 2 (any level's map can place any ruin)
  pump_house = {
    name = "Old Pump House", size = 3,
    stages = {
      { name = "Clear", needs = { stone = 25 } },
      { name = "Rebuild", needs = { copper_plate = 30, stone_brick = 30 } },
      { name = "Improve", needs = { minerals = 40, copper_plate = 60 } },
    },
    waters = { [2] = 6, [3] = 9 },                 -- keeps farmland within this many tiles wet
    perk = { [2] = "Keeps farmland within 6 tiles watered.",
             [3] = "Waters farmland within 9 tiles." },
  },
  -- D86: the only place a Remedy can be made. Restored, it brews one from what you
  -- deliver (by belt, spout or Y from the Core); Sprig carries it to a Blight Heart.
  apothecary = {
    name = "Old Apothecary", size = 3,
    stages = {
      { name = "Clear", needs = { stone = 30 } },
      { name = "Rebuild", needs = { stone_brick = 40, copper_plate = 40, salt = 20 } },
      { name = "Improve", needs = { riverbank_sample = 30, minerals = 60 } },
    },
    makes = { item = "remedy", inputs = { salt = 10, minerals = 10, riverbank_sample = 5 }, time = { [2] = 40, [3] = 20 } },
    perk = { [2] = "Brews Remedies. Carry one to a Blight Heart to kill it.",
             [3] = "Brews Remedies twice as fast." },
  },
  -- D92: Landmarks, each level's big final project (4x4). All three stages are
  -- needed; finishing the last is worth 2 Victory Points and tells the story.
  world_tree = {
    name = "World Tree Sapling", size = 4, landmark = true,
    stages = {
      { name = "Clear", needs = { stone = 60 } },
      { name = "Replant", needs = { dirt = 80, stone_brick = 40, iron_plate = 60 } },
      { name = "Awaken", needs = { grassland_sample = 60, red_flower = 15, blue_flower = 15 } },
    },
    perk = { [3] = "2 Victory Points. It glows at night." },
  },
  old_fountain = {
    name = "Old Fountain", size = 4, landmark = true,
    stages = {
      { name = "Clear", needs = { stone = 80 } },
      { name = "Rebuild", needs = { stone_brick = 80, copper_plate = 80, salt = 40 } },
      { name = "Spring", needs = { riverbank_sample = 60, minerals = 80, blue_flower = 30 } },
    },
    perk = { [3] = "2 Victory Points. Water flows again." },
  },
  observatory = {
    name = "Old Observatory", size = 3,
    stages = {
      { name = "Clear", needs = { stone = 30 } },
      { name = "Rebuild", needs = { stone_brick = 50, iron_plate = 50 } },
      { name = "Improve", needs = { grassland_sample = 40, stone_brick = 80 } },
    },
    research = { [2] = 2, [3] = 3 },               -- Nature Samples the Core spends a second
    perk = { [2] = "The Core researches twice as fast.",
             [3] = "Three times as fast." },
  },
}
