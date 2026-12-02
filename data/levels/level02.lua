--- Level 2: "Copper Creek". See docs/levels/LEVEL_02.md (D70; redone the new way, D85).
-- Growth: a cramped start ringed by withered ground, copper across the creek,
-- Minerals and Sprout Seeds, regrowing the land, then scaling up. Won with
-- Victory Points (D79): greening the land is the new way to earn them.

local L1 = require("data.levels.level01")

return {
  id = 2,
  name = "Copper Creek",

  map = {
    width = 80, height = 80,
    core = { region = 1 / 4 },
    -- the Core sits in a pocket of good land; withered ground all around
    pocket = { radius = 6.5, pond = true },
    -- a creek crosses the whole map 8-10 tiles from the Core: copper is on the far bank
    creek = { width = 3, distance = { 8, 10 } },
    -- small iron and coal inside the pocket; bigger, richer patches farther out (D69)
    iron = { minTiles = 10, at = { 3.5, 5 }, nearest = { 2, 7 },
             extra = { 2, 3 }, extraDistance = { 15, 34 }, extraSize = 2 },
    coal = { minTiles = 8, at = { 3.5, 5 }, nearest = { 2, 7 },
             extra = { 2, 3 }, extraDistance = { 15, 34 }, extraSize = 2 },
    stone = { boulders = { 6, 9 }, within = { 3, 9 } },
    copper = { minTiles = 14, pocket = 5 },       -- in a pocket across the creek
    salt = { minTiles = 8, patches = { 2, 3 }, distance = { 13, 24 } },
    blight = { patches = { 2, 3 }, minDistance = 26, radius = { 5, 8 } },
    -- withered ground from just outside the pocket, most of the land far out (D68);
    -- copper and salt stay clear (you need them before you can regrow land)
    withered = { from = 7, full = 18, max = 0.40, keepOre = { [4] = true, [5] = true } },
    water = { required = true, within = 10, clear = 3 },
    -- the creek is the river here: no river or lakeland flavours, and fewer lakes
    flavours = { "meadow", "forest", "rocky" },
    lakeBias = 0.05,
    -- D85: ruins. The Old Pump House stands by the pocket (by the creek if it can);
    -- an Old Water Wheel and an Old Observatory are out in the withered land, and
    -- the Old Apothecary (D86: Remedies, to kill Blight Hearts) is furthest out
    -- D105: a Sprig Drone lost in the Blight, a few tiles from a Heart, with its log
    corpses = { { log = "drowned", distance = { 2, 4 } } },
    -- D113: the World Tree (the Landmark), Level 2's own Old Fountain, the Apothecary
    -- (the Remedy), and one more drawn at random from Level 1's ruins and the Pump House
    ruins = {
      { kind = "old_fountain", distance = { 12, 24 }, byWater = true, visible = true },
      { kind = "apothecary", distance = { 22, 34 } },
      { kind = "world_tree", distance = { 20, 32 } },
    },
    randomRuins = 1,
  },

  noVictory = true,               -- D85: no Victory research; the level is won with Victory Points
  victory = {
    target = { 6, 10, 14 },
    sources = { "research", "ruins", "landmark", "greening", "clean", "cleanpower", "hold", "requests", "decor",
                "hearts", "pollinators", "visitor" },
    requests = {                  -- the Archivist's Requests, belted into the Core, in order
      { item = "copper_plate", n = 60 }, { item = "minerals", n = 60 }, { item = "sprout_seed", n = 40 },
      { item = "riverbank_sample", n = 20 }, { item = "grass_seed", n = 20 },
    },
    decorCount = 25,             -- D91: decoration value (src/game/decor.lua)
  },

  -- the story goes on (the Archivist, the Seed Vault's AI)
  opening = {               -- D103
    "[archivist] Sprig Drone. This is Copper Creek. The Blight came here first.",
    "[archivist] Most of the ground is withered. Grow it back, and you will have room to build.",
    "[curious] Did anyone answer my reports?",
    "[archivist] Six Victory Points this time. Greening the land counts.",
    "[worried] ...Okay.",
  },

  startingKits = {},
  startingItems = { coal = 20 },

  dayStart = L1.dayStart,
  researchCap = 2,

  -- Goals run in order and drive Sprig's tips (two pages each). Playtest: the tips
  -- only cover what's NEW in Level 2; the familiar start has goals but no tips.
  goals = {
    { id = "mine", text = "Mine 10 Iron Ore", check = "handMined", arg = { "iron_ore", 10 },
      tip = { "[worried] It's crowded here. The Blight ate the goodness out of the ground.",
              "[directive] Nothing can be built or grown on withered ground until it's regrown.",
              "[happy] I'll start small. Later, I'll win the land back." } },
    { id = "furnace", text = "Smelt Iron Ore", check = "working", arg = "stone_furnace" },
    { id = "greenhouse", text = "Grow Pip Seeds", check = "working", arg = "greenhouse" },
    { id = "logistics", text = "Research Logistics II", check = "researched", arg = "logistics_2",
      tip = { "[curious] There's Copper on the far side of the creek. How do I get it across?",
              "[directive] Conveyor Belts can't cross water. Underground Belts pass under up to 5 tiles.",
              "[directive] Research Logistics II to unlock Underground Belts.",
              "[directive] Underground Belts need Gears. Research Copper and Gears to make Gears in a Fabricator." } },
    { id = "copper", text = "Smelt Copper", check = "coreHas", arg = { "copper_plate", 1 },
      tip = { "[directive] Press A on a Stone Furnace and choose Copper Plate.",
              "[directive] Press A on a Fabricator and choose Gear to make Gears from Iron Plates." } },
    { id = "crusher", text = "Make Minerals", check = "coreHas", arg = { "minerals", 1 },
      tip = { "[directive] A Stone Crusher grinds Stone and Iron Ore into Minerals.",
              "[curious] Two ingredients... how do I get both in?",
              "[directive] Run two Conveyor Belts side by side into its back, one for each ingredient." } },
    { id = "cultivation", text = "Research Cultivation", check = "researched", arg = "cultivation",
      tip = { "[directive] Research Cultivation to till, water and plant farms.",
              "[directive] A farm grows far more seeds than a Greenhouse. It needs water: a Water Pump on the shore, then Pipes.",
              "[excited] Farming! I'm a seed-drone. This is what I was made for." } },
    { id = "sprouts", text = "Grow Sprout Seeds", check = "coreHas", arg = { "sprout_seed", 3 },
      tip = { "[directive] Set a Greenhouse to Sprout Seed and feed it Minerals.",
              "[directive] Sprouts only grow on farmland that's watered and fertilized.",
              "[directive] Use the Fertilize tool on farmland to fertilize it.",
              "[directive] New research needs Riverbank Samples, made from a Sprout Seed, a Stone Brick and Minerals in a Fabricator." } },
    { id = "regrowth", text = "Research Regrowth", check = "researched", arg = "regrowth",
      tip = { "[excited] I can win the land back!",
              "[directive] Regrowth unlocks Grass Seeds. A Greenhouse makes them from Pip Seeds.",
              "[directive] Salt kills Blight. Research Salting to make Salt from Salt Rock in a Stone Crusher." } },
    { id = "regrow", text = "Regrow 10 tiles of withered ground", check = "regrown", arg = 10,
      tip = { "[directive] To regrow withered ground, water it, fertilize it, then plant a Grass Seed.",
              "[directive] Press Y with the Plant tool to change which seed it plants.",
              "[worried] The Blight loves prepared ground. I should plant it right away." } },
    { id = "upgrade", text = "Build a Geared Drill", check = "hasBuilding", arg = "geared_drill",
      tip = { "[directive] A Geared Drill mines twice as fast as a Burner Drill.",
              "[directive] Place it on top of a Burner Drill. The Burner Drill goes back to the Hotbar." } },
    { id = "points", text = "Earn six Victory Points", check = "vp", arg = 6,
      tip = { "[happy] Greening the land counts toward Victory Points here!",
              "[directive] Press X, then use R1 to scroll to the Victory tab, to see every way to earn them." } },
  },
}
