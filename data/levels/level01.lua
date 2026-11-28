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
  startingItems = { coal = 20 },
  -- default hotbar (8 slots)
  hotbar = { "conveyor", "burner_drill", "stone_furnace", "fabricator", "seed_library",
             "junction", "chest", false },
  -- buildings this level offers (others hidden; locked ones need research)
  buildings = { "conveyor", "junction", "chest", "burner_drill", "stone_furnace", "fabricator",
                "seed_library", "lamp", "bramble_hedge", "pebble_thrower" },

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

  -- Goals panel: 3 live hints at a time, in order (GDD §17). `tip`: what Sprig
  -- says when a goal becomes the main one, if the player asked for guidance.
  goals = {
    { id = "fly", text = "FLY AROUND WITH THE D-PAD", check = "flown", arg = 160,
      tip = { "FLY WITH THE D-PAD. HOLD B TO GO FASTER.",
              "THE BIG SEED VAULT IS OUR CORE. EVERYTHING WE GATHER ENDS UP IN THERE." } },
    { id = "iron", text = "FIND THE IRON ORE", check = "nearOre", arg = "iron",
      tip = { "[curious] WE NEED IRON! LOOK FOR LITTLE PALE BLUE ROCKS NEAR THE CORE.",
              "TIP: TAP B TO EMPTY YOUR HAND, THEN HOLD A ON ORE TO MINE IT BY HAND." } },
    { id = "drill", text = "PLACE A DRILL ON IRON (L1/R1, A)", check = "working", arg = "burner_drill",
      tip = { "PICK THE BURNER DRILL WITH L1 AND R1, THEN PRESS A ON THE IRON.",
              "THE CURSOR SITS JUST BELOW-RIGHT OF ME. THE GOLD SPOUT IS WHERE THE ORE COMES OUT. Y TURNS IT.",
              "DRILLS BURN COAL FROM THE CORE. WE HAVE A LITTLE TO START WITH." } },
    { id = "coal", text = "BELT COAL INTO THE CORE", check = "coreGot", arg = "coal",
      tip = { "EVERY BURNER NEEDS COAL, SO LET'S MINE MORE. PUT A DRILL ON THE DARK COAL ROCKS.",
              "THEN HOLD A AND FLY TO PAINT A CONVEYOR FROM ITS SPOUT INTO THE CORE." } },
    { id = "smelt", text = "SMELT IRON IN A FURNACE", check = "working", arg = "stone_furnace",
      tip = { "A STONE FURNACE TURNS IRON ORE INTO PLATES.",
              "MACHINES SUCK ITEMS IN AT THEIR BACK (THE DARK GRILLE) AND SPIT THEM OUT OF THE FRONT (THE GOLD SPOUT).",
              "A DRILL CAN SPIT STRAIGHT INTO A FURNACE, OR YOU CAN BELT ORE TO ITS BACK." } },
    { id = "plates", text = "GET 20 IRON PLATES TO THE CORE", check = "coreHas", arg = { "iron_plate", 20 },
      tip = { "BELT THE PLATES INTO THE CORE.",
              "PLATES BUILD KITS: PRESS X FOR CRAFTING, PICK A BUILDING AND PRESS Y TO CRAFT ONE. A NEW FURNACE COSTS 10 IRON ORE." } },
    { id = "pip", text = "MAKE PIP SEEDS IN A FABRICATOR", check = "working", arg = "fabricator",
      tip = { "[excited] NOW FOR SEEDS! A FABRICATOR MAKES A PIP SEED FROM 2 IRON PLATES.",
              "FEED PLATES TO ITS BACK. PRESS A ON IT TO SEE WHAT IT'S MAKING." } },
    { id = "library", text = "FEED SEEDS TO THE SEED LIBRARY", check = "libraryFed",
      tip = { "PIP SEEDS ARE HOW WE LEARN. SPIT OR BELT THEM INTO THE SEED LIBRARY." } },
    { id = "queue", text = "QUEUE RESEARCH (X, THEN R1)", check = "researchQueued",
      tip = { "PRESS X AND STEP OVER TO THE RESEARCH TAB WITH R1. PICK SOMETHING TO STUDY WITH A.",
              "LAMPS, HEDGES AND A FASTER ME ARE NICE. VICTORY WINS THE LEVEL!" } },
    { id = "night", text = "WATCH THE SUN SET", check = "night",
      tip = { "[worried] THE SUN WILL SET SOON. THE BLIGHT STIRS AT NIGHT...",
              "LAMPS (A RESEARCH) LIGHT UP THE DARK. KEEP THE FACTORY HUMMING!" } },
    { id = "victory", text = "RESEARCH VICTORY", check = "researched", arg = "victory_1",
      tip = { "[excited] LAST STRETCH! VICTORY NEEDS 60 PIP SEEDS.",
              "MORE FABRICATORS AND SEED LIBRARIES MAKE IT GO FASTER. YOU'VE GOT THIS!" } },
  },

}
