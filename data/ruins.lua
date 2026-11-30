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
    name = "OLD WATER WHEEL", size = 3,
    stages = {
      { name = "CLEAR", needs = { stone = 20 } },
      { name = "REBUILD", needs = { stone_brick = 30, iron_plate = 30 } },
      { name = "IMPROVE", needs = { stone_brick = 60, iron_plate = 60 } },
    },
    -- D89: a generator like any other: power reaches machines only through Power Poles
    power = { [2] = 6, [3] = 12 },
    gives = { [2] = { power_pole = 4, electric_drill = 1 } },   -- kits, once, when restored
    perk = { [2] = "MAKES 6 POWER. GIVES 4 POWER POLES AND AN ELECTRIC DRILL.",
             [3] = "MAKES 12 POWER." },
    memory = { "[directive] RECORD FOUND. THE VALLEY RAN ON WATER AND WIND ONCE. THEN THE FACTORIES WANTED MORE, FASTER.",
               "[directive] THE MILLERS WERE TOLD TO BURN COAL INSTEAD. THE SKY TURNED GREY WITHIN A YEAR.",
               "[curious] SO THE SMOG CAME FROM... PEOPLE IN A HURRY?" },
  },
  old_greenhouse = {
    name = "OLD GREENHOUSE", size = 3,
    stages = {
      { name = "CLEAR", needs = { stone = 15 } },
      { name = "REBUILD", needs = { dirt = 40, stone_brick = 20, pip_seed = 10 } },
      { name = "IMPROVE", needs = { dirt = 80, grassland_sample = 20 } },
    },
    seeds = { [2] = 12, [3] = 6 },                 -- a Pip Seed into the Core every this many seconds
    perk = { [2] = "GROWS A PIP SEED EVERY 12 S, STRAIGHT INTO THE CORE.",
             [3] = "A PIP SEED EVERY 6 S." },
    memory = { "[directive] RECORD FOUND. THIS GREENHOUSE KEPT THE VALLEY'S SEEDS. A COPY OF EVERY PLANT THAT GREW HERE.",
               "[directive] WHEN THE SMOG CAME ALIVE, THE KEEPERS SENT THE SEEDS TO THE VAULT. TO US.",
               "[excited] WE'RE THE BACKUP! THAT'S KIND OF AMAZING." },
  },
  -- D85: first found in Level 2 (any level's map can place any ruin)
  pump_house = {
    name = "OLD PUMP HOUSE", size = 3,
    stages = {
      { name = "CLEAR", needs = { stone = 25 } },
      { name = "REBUILD", needs = { copper_plate = 30, stone_brick = 30 } },
      { name = "IMPROVE", needs = { minerals = 40, copper_plate = 60 } },
    },
    waters = { [2] = 6, [3] = 9 },                 -- keeps farmland within this many tiles wet
    perk = { [2] = "KEEPS FARMLAND WITHIN 6 TILES WATERED.",
             [3] = "WATERS FARMLAND WITHIN 9 TILES." },
    memory = { "[directive] RECORD FOUND. THE PUMP HOUSE FED THE VALLEY'S FIELDS FROM THE CREEK. WATER FOR EVERYONE, FOR FREE.",
               "[directive] WHEN THE BLIGHT TOOK THE FAR BANK, THE PUMPS WERE TURNED OFF ONE BY ONE TO STARVE IT.",
               "[curious] IT DIDN'T WORK, DID IT? THE BLIGHT DOESN'T DRINK. IT EATS." },
  },
  -- D86: the only place a Remedy can be made. Restored, it brews one from what you
  -- deliver (by belt, spout or Y from the Core); Sprig carries it to a Blight Heart.
  apothecary = {
    name = "OLD APOTHECARY", size = 3,
    stages = {
      { name = "CLEAR", needs = { stone = 30 } },
      { name = "REBUILD", needs = { stone_brick = 40, copper_plate = 40, salt = 20 } },
      { name = "IMPROVE", needs = { riverbank_sample = 30, minerals = 60 } },
    },
    makes = { item = "remedy", inputs = { salt = 10, minerals = 10, riverbank_sample = 5 }, time = { [2] = 40, [3] = 20 } },
    perk = { [2] = "BREWS REMEDIES. CARRY ONE TO A BLIGHT HEART TO CURE IT.",
             [3] = "BREWS REMEDIES TWICE AS FAST." },
    memory = { "[directive] RECORD FOUND. THE APOTHECARY STUDIED THE BLIGHT. SHE LEARNED THAT SALT HURTS IT AND GOOD SOIL TEMPTS IT.",
               "[directive] HER LAST NOTE: 'A HEART CAN BE CALMED. FEED IT SOMETHING IT CAN'T EAT.'",
               "[excited] SO WE CAN CURE THE HEARTS! LET'S BREW A REMEDY." },
  },
  -- D92: Landmarks, each level's big final project (4x4). All three stages are
  -- needed; finishing the last is worth 2 Victory Points and tells the story.
  world_tree = {
    name = "WORLD TREE SAPLING", size = 4, landmark = true,
    stages = {
      { name = "CLEAR", needs = { stone = 60 } },
      { name = "REPLANT", needs = { dirt = 80, stone_brick = 40, iron_plate = 60 } },
      { name = "AWAKEN", needs = { grassland_sample = 60, red_flower = 15, blue_flower = 15 } },
    },
    perk = { [3] = "2 VICTORY POINTS. IT GLOWS AT NIGHT." },
    memory = { "[archivist] THE SAPLING IS AWAKE. LOOK AT IT GLOW, SPRIG.",
               "[archivist] EVERY VALLEY HAD A WORLD TREE ONCE. THEY KEPT THE LAND ALIVE, AND THE LAND KEPT THEM.",
               "[archivist] WHEN THE TREES WENT DARK, THE BLIGHT CAME. THIS IS THE FIRST TO SHINE AGAIN.",
               "[excited] THE OBSERVATORY'S LAST NOTE SAID THE NEAREST TREE HAD GONE DARK. NOT ANY MORE!" },
  },
  old_fountain = {
    name = "OLD FOUNTAIN", size = 4, landmark = true,
    stages = {
      { name = "CLEAR", needs = { stone = 80 } },
      { name = "REBUILD", needs = { stone_brick = 80, copper_plate = 80, salt = 40 } },
      { name = "SPRING", needs = { riverbank_sample = 60, minerals = 80, blue_flower = 30 } },
    },
    perk = { [3] = "2 VICTORY POINTS. WATER FLOWS AGAIN." },
    memory = { "[archivist] THE FOUNTAIN RUNS AGAIN. IT WAS THE HEART OF COPPER CREEK.",
               "[archivist] THE PEOPLE MET HERE EVERY EVENING. THE LAST OF THEM LEFT A NOTE IN THE BASIN.",
               "[directive] RECORD FOUND: 'WE ARE GOING SOUTH, TO THE VAULT. IF ANYONE FINDS THIS, THE WATER IS STILL GOOD.'",
               "[curious] THE VAULT... THAT'S US. DID THEY EVER GET THERE?",
               "[archivist] ...I WILL TELL YOU WHEN YOU ARE READY, SPRIG." },
  },
  observatory = {
    name = "OLD OBSERVATORY", size = 3,
    stages = {
      { name = "CLEAR", needs = { stone = 30 } },
      { name = "REBUILD", needs = { stone_brick = 50, iron_plate = 50 } },
      { name = "IMPROVE", needs = { grassland_sample = 40, stone_brick = 80 } },
    },
    research = { [2] = 2, [3] = 3 },               -- Nature Samples the Core spends a second
    perk = { [2] = "THE CORE RESEARCHES TWICE AS FAST.",
             [3] = "THREE TIMES AS FAST." },
    memory = { "[directive] RECORD FOUND. THE ASTRONOMERS WATCHED THE WORLD TREES FROM HERE. THEY GLOWED AT NIGHT, LIKE LANTERNS.",
               "[directive] THE LAST ENTRY: 'THE NEAREST TREE HAS GONE DARK. WE ARE LEAVING.'",
               "[worried] ...THEN WE'D BETTER LIGHT IT AGAIN." },
  },
}
