--- Ruins (D79/D80): old-world buildings you restore in stages. Each stage asks for
-- materials, mostly intermediates; deliver them by belt or from the Core (A on the
-- ruin, then Y). Restoring (the REBUILD stage) earns a Victory Point, makes the
-- building work again and reveals a memory from the old world. IMPROVE is
-- optional and makes the reward bigger. Numbers are first guesses.
--
--   stages[i] = { name, needs = { item = n } }   (1 CLEAR, 2 REBUILD, 3 IMPROVE)
--   perk[k]   = what it does after stage k (2 restored, 3 improved)
--   memory    = what the Directive reads out when it's restored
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
    memory = { "[directive] Record found. The valley ran on water and wind once. Then the factories wanted more, faster.",
               "[directive] The millers were told to burn Coal instead. The sky turned grey within a year.",
               "[curious] So the smog came from... people in a hurry?" },
  },
  old_greenhouse = {
    name = "Old Greenhouse", size = 3,
    stages = {
      { name = "Clear", needs = { stone = 15 } },
      { name = "Rebuild", needs = { dirt = 40, stone_brick = 20, pip_seed = 10 } },
      { name = "Improve", needs = { dirt = 80, grassland_sample = 20 } },
    },
    seeds = { [2] = 12, [3] = 6 },                 -- a Pip Seed into the Core every this many seconds
    perk = { [2] = "Grows a Pip Seed every 12 s, straight into the Core.",
             [3] = "A Pip Seed every 6 s." },
    memory = { "[directive] Record found. This Greenhouse kept the valley's seeds. A copy of every plant that grew here.",
               "[directive] When the smog came alive, the keepers sent the seeds to the Vault. To us.",
               "[excited] So I'm part of the backup! That's kind of amazing." },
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
    memory = { "[directive] Record found. The Pump House fed the valley's fields from the creek. Water for everyone, for free.",
               "[directive] When the Blight took the far bank, the pumps were turned off one by one to starve it.",
               "[curious] It didn't work, did it? The Blight doesn't drink. It eats." },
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
    perk = { [2] = "Brews Remedies. Carry one to a Blight Heart to cure it.",
             [3] = "Brews Remedies twice as fast." },
    memory = { "[directive] Record found. The Apothecary studied the Blight. She learned that Salt hurts it and good soil tempts it.",
               "[directive] Her last note: 'A Heart can be calmed. Feed it something it can't eat.'",
               "[excited] So I can cure the Hearts! I need to brew a Remedy." },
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
    memory = { "[archivist] The sapling is awake. Look at it glow, Sprig.",
               "[archivist] Every valley had a World Tree once. They kept the land alive, and the land kept them.",
               "[archivist] When the trees went dark, the Blight came. This is the first to shine again.",
               "[excited] The Observatory's last note said the nearest tree had gone dark. Not any more!" },
  },
  old_fountain = {
    name = "Old Fountain", size = 4, landmark = true,
    stages = {
      { name = "Clear", needs = { stone = 80 } },
      { name = "Rebuild", needs = { stone_brick = 80, copper_plate = 80, salt = 40 } },
      { name = "Spring", needs = { riverbank_sample = 60, minerals = 80, blue_flower = 30 } },
    },
    perk = { [3] = "2 Victory Points. Water flows again." },
    memory = { "[archivist] The fountain runs again. It was the heart of Copper Creek.",
               "[archivist] The people met here every evening. The last of them left a note in the basin.",
               "[directive] Record found: 'We are going south, to the Vault. If anyone finds this, the water is still good.'",
               "[curious] The Vault... that's my home. Did they ever get there?",
               "[archivist] ...I will tell you when you are ready, Sprig." },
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
    memory = { "[directive] Record found. The astronomers watched the World Trees from here. They glowed at night, like lanterns.",
               "[directive] The last entry: 'The nearest tree has gone dark. We are leaving.'",
               "[worried] ...then I'd better light it again." },
  },
}
