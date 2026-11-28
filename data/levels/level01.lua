--- Level 1: "First Light". See docs/levels/LEVEL_01.md.
-- Stage 3 uses the map and day/night parts; later stages fill in the rest.

return {
  id = 1,
  name = "FIRST LIGHT",

  map = {
    width = 64, height = 64,
    -- generator guarantees (distances are in tiles from the Core's centre)
    core = { region = 1 / 3 },                      -- Core in the centre third
    iron = { minTiles = 20, nearest = { 6, 12 } },
    coal = { minTiles = 12, nearest = { 8, 14 } },
    stone = { boulders = { 8, 12 }, within = { 4, 14 } },
    copper = { minTiles = 10, distance = { 16, 26 } },  -- visible teaser, locked
    blight = { patches = { 1, 2 }, minDistance = 20, radius = { 5, 8 } },
    water = { required = true },
  },

  -- starting Core contents: machine kits, not resources (D43), plus fuel-only coal
  startingKits = { burner_drill = 2, stone_furnace = 1, fabricator = 1, seed_library = 1,
                   conveyor = 40, junction = 2 },
  startingItems = { coal = 10 },
  -- default hotbar (8 slots)
  hotbar = { "conveyor", "burner_drill", "stone_furnace", "fabricator", "seed_library",
             "junction", "chest", false },
  -- buildings this level offers (others hidden; locked ones need research)
  buildings = { "conveyor", "junction", "chest", "burner_drill", "stone_furnace", "fabricator",
                "seed_library", "bramble_hedge", "pebble_thrower" },

  -- day/night (D25): Level 1 starts late in the day so night falls ~4 min in
  dayStart = 180,   -- seconds into the 7-minute day

  -- the Blight (src/sim/threats.lua). Calibrated so ~3 burners make it creep
  -- ~20 tiles and send about one small attack in 15 min on Silver; heavy
  -- over-building (10 burners) can bring it to your door.
  threats = {
    creepPerSmog = 0.3,      -- creep per unit of smog the Blight absorbs
    creepGrowth = 0.05,      -- each tile costs this much more creep than the last
    anger = 60,              -- smog a Heart soaks up before it sends Smoglings
    attackCooldown = 90,     -- seconds between one Heart's attacks
    attackSize = { 1, 2 },
    wave = { base = 2, perNight = 2, jitter = 1 },   -- Gold: night 1 = 2-3 Smoglings, +2 a night
  },

  -- research (data/research.lua): techs up to this level; the next level's show as teasers
  researchCap = 1,

  -- Goals panel: 3 live hints at a time, in order (GDD §17).
  goals = {
    { id = "fly", text = "FLY AROUND WITH THE D-PAD", check = "flown", arg = 160 },
    { id = "iron", text = "FIND THE IRON ORE", check = "nearOre", arg = "iron" },
    { id = "drill", text = "PLACE A DRILL ON IRON (L1/R1, A)", check = "working", arg = "burner_drill" },
    { id = "coal", text = "BELT COAL INTO THE CORE", check = "coreGot", arg = "coal" },
    { id = "smelt", text = "SMELT IRON IN A FURNACE", check = "working", arg = "stone_furnace" },
    { id = "plates", text = "GET 20 IRON PLATES TO THE CORE", check = "coreHas", arg = { "iron_plate", 20 } },
    { id = "pip", text = "MAKE PIP SEEDS IN A FABRICATOR", check = "working", arg = "fabricator" },
    { id = "library", text = "FEED SEEDS TO THE SEED LIBRARY", check = "libraryFed" },
    { id = "queue", text = "QUEUE RESEARCH (START)", check = "researchQueued" },
    { id = "night", text = "WATCH THE SUN SET", check = "night" },
    { id = "victory", text = "RESEARCH VICTORY", check = "researched", arg = "victory_1" },
  },
}
