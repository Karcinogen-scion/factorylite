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
    -- the Old Apothecary (D86: Remedies, to cure Blight Hearts) is furthest out
    ruins = {
      { kind = "pump_house", distance = { 6, 9 }, visible = true, byWater = true },
      { kind = "water_wheel", distance = { 12, 22 }, byWater = true },
      { kind = "observatory", distance = { 20, 32 } },
      { kind = "apothecary", distance = { 24, 34 } },
      { kind = "old_fountain", distance = { 18, 30 }, byWater = true },   -- D92: the Landmark
    },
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
  opening = {
    "[archivist] Sprig. The valley you woke is breathing again. But the Blight has been here longer.",
    "[archivist] This is Copper Creek. The land is withered all around us: drained, grey, too tired to build on.",
    "[worried] It's so crowded... can we even fit a factory here?",
    "[archivist] Not yet. Grind Minerals, feed the soil, and grow it back. The more land you heal, the more room you have.",
    "[archivist] Six Victory Points this time. Greening the land counts toward them.",
    "[excited] Growing the land back? That's my favourite kind of job!",
  },

  startingKits = {},
  startingItems = { coal = 20 },

  dayStart = L1.dayStart,
  researchCap = 2,

  -- Goals run in order and drive Sprig's tips (two pages each). Playtest: the tips
  -- only cover what's NEW in Level 2; the familiar start has goals but no tips.
  goals = {
    { id = "mine", text = "Mine 10 iron ore by hand", check = "handMined", arg = { "iron_ore", 10 },
      tip = { "[worried] It's crowded here. Withered ground all around: the Blight ate the goodness out of it.",
              "Nothing grows or builds on it yet. We'll start small, and later we'll win the land back." } },
    { id = "furnace", text = "Set up a furnace (A: iron plate, then Y)", check = "working", arg = "stone_furnace" },
    { id = "greenhouse", text = "Grow Pip Seeds in a Greenhouse", check = "working", arg = "greenhouse" },
    { id = "logistics", text = "Research Logistics II", check = "researched", arg = "logistics_2",
      tip = { "[curious] See the creek? Copper is on the far bank, and belts can't cross water.",
              "Research Logistics II: Underground Belts go under up to 5 tiles. It needs gears from a Fabricator." } },
    { id = "copper", text = "Smelt copper", check = "coreHas", arg = { "copper_plate", 1 },
      tip = { "Copper and Gears lets furnaces smelt copper: press A on one and pick copper plate.",
              "New buildings need gears and copper. A Fabricator fed by belts saves a lot of crafting." } },
    { id = "crusher", text = "Grind Minerals in a Stone Crusher", check = "coreHas", arg = { "minerals", 1 },
      tip = { "The Stone Crusher grinds stone and iron ore into Minerals: food for tired soil.",
              "[curious] Two ingredients... try one belt carrying both? If it jams, research Long Suction: two belts side by side." } },
    { id = "sprouts", text = "Grow Sprout Seeds", check = "coreHas", arg = { "sprout_seed", 3 },
      tip = { "Set a Greenhouse to Sprout Seed and feed it Minerals. It's slow, but it gives us the first ones.",
              "Sprouts grow in wet, fertilized soil: till, water, then the fertilize tool, then plant.",
              "[curious] New research needs Riverbank Samples: a Sprout Seed, a Stone Brick and Minerals, put together in a Fabricator." } },
    { id = "regrowth", text = "Research Regrowth", check = "researched", arg = "regrowth",
      tip = { "[excited] We can win the land back! Regrowth teaches us Grass Seeds.",
              "The Greenhouse makes them from Pip Seeds. And Salt, from salt rock, kills Blight that creeps too close." } },
    { id = "regrow", text = "Regrow 10 tiles of withered ground", check = "regrown", arg = 10,
      tip = { "Water withered ground, fertilize it with Minerals, then plant a Grass Seed (Plant tool: Y picks the seed). Watch it spread!",
              "[worried] Prepared ground is the Blight's favourite food, so plant what you prepare." } },
    { id = "upgrade", text = "Build a Geared Drill", check = "hasBuilding", arg = "geared_drill",
      tip = { "Rich ore far away mines faster. A Geared Drill mines twice as fast again.",
              "Upgrades are crafted from the old building: build one on top and the old kit comes back." } },
    { id = "points", text = "Earn six Victory Points", check = "vp", arg = 6,
      tip = { "[happy] The panel at the top left counts our Victory Points. Here, greening the land counts too!",
              "[curious] Ruins, requests, a Clean Factory... pause (Start), then Victory Points, to see them all. Six points is Bronze." } },
  },
}
