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
    water = { required = true, within = 16 },        -- a pond the first pipes can reach (D63)
  },

  -- D64: you start with nothing but a little coal. The satisfaction of an
  -- automation game is overcoming manual labour, so the first ore is mined by
  -- hand, the first kits are hand-crafted and the first furnace is loaded by hand.
  startingKits = {},
  startingItems = { coal = 20 },
  -- default hotbar (8 slots)
  hotbar = { "conveyor", "burner_drill", "stone_furnace", "greenhouse", "seed_library",
             "fabricator", "junction", "chest" },
  -- buildings this level offers (others hidden; locked ones need research)
  buildings = { "conveyor", "junction", "chest", "burner_drill", "stone_furnace", "fabricator",
                "seed_library", "lamp", "bramble_hedge", "pebble_thrower",
                "greenhouse", "water_pump", "pipe", "pipe_ug", "irrigator", "harvester" },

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
    { id = "mine", text = "MINE 10 IRON ORE BY HAND (HOLD A)", check = "handMined", arg = { "iron_ore", 10 },
      tip = { "[curious] WE START WITH NOTHING BUT A LITTLE COAL. EVERYTHING ELSE, WE MAKE OURSELVES!",
              "TAP B TO EMPTY YOUR HAND, THEN HOLD A ON THE PALE BLUE IRON ROCKS. WHAT YOU MINE GOES STRAIGHT TO THE CORE." } },
    { id = "furnace", text = "CRAFT A STONE FURNACE (X, THEN Y)", check = "hasBuilding", arg = "stone_furnace",
      tip = { "TEN IRON ORE MAKE A STONE FURNACE. PRESS X FOR CRAFTING, PICK THE FURNACE AND PRESS Y.",
              "PUT IT DOWN WITH ITS GOLD SPOUT AGAINST THE CORE, SO THE PLATES GO STRAIGHT IN." } },
    { id = "smelt", text = "LOAD THE FURNACE (A ON IT, THEN Y)", check = "working", arg = "stone_furnace",
      tip = { "PRESS A ON THE FURNACE, THEN Y TO LOAD IT WITH ORE FROM THE CORE. IT BURNS A LITTLE COAL.",
              "[worried] DOING IT ALL BY HAND IS SLOW... SO LET'S TEACH MACHINES TO DO IT!" } },
    { id = "drill", text = "PUT A BURNER DRILL ON IRON", check = "working", arg = "burner_drill",
      tip = { "8 PLATES MAKE A BURNER DRILL. CRAFT ONE, THEN PLACE IT ON IRON ORE.",
              "POINT ITS GOLD SPOUT AT THE FURNACE'S DARK BACK GRILLE AND IT FEEDS THE FURNACE FOR YOU. Y TURNS IT." } },
    { id = "coal", text = "BELT COAL INTO THE CORE", check = "coreGot", arg = "coal",
      tip = { "EVERY BURNER NEEDS COAL, SO LET'S MINE MORE. PUT A DRILL ON THE DARK COAL ROCKS.",
              "THEN HOLD A AND FLY TO PAINT A CONVEYOR FROM ITS SPOUT INTO THE CORE." } },
    { id = "plates", text = "GET 20 IRON PLATES TO THE CORE", check = "coreHas", arg = { "iron_plate", 20 },
      tip = { "BELT THE PLATES INTO THE CORE.",
              "PLATES BUILD KITS: PRESS X FOR CRAFTING, PICK A BUILDING AND PRESS Y TO CRAFT ONE. A NEW FURNACE COSTS 10 IRON ORE." } },
    { id = "greenhouse", text = "BUILD A GREENHOUSE", check = "working", arg = "greenhouse",
      tip = { "[excited] NOW FOR SEEDS! A GREENHOUSE NEEDS 6 PLATES AND 4 STONE. HOLD A ON THE TAN BOULDERS FOR STONE.",
              "IT GROWS PIP SEEDS IN THE SUN, SLOWER AT NIGHT. POINT ITS SPOUT AT A SEED LIBRARY." } },
    { id = "library", text = "FEED SEEDS TO THE SEED LIBRARY", check = "libraryFed",
      tip = { "A SEED LIBRARY NEEDS 10 PLATES AND 5 STONE. PIP SEEDS ARE HOW WE LEARN: SPIT OR BELT THEM IN.",
              "YOU CAN ALSO LOAD IT BY HAND: A ON IT, THEN Y." } },
    { id = "cultivation", text = "RESEARCH CULTIVATION (X, THEN R1)", check = "researched", arg = "cultivation",
      tip = { "PRESS X AND STEP OVER TO THE RESEARCH TAB WITH R1. QUEUE CULTIVATION WITH A.",
              "IT TEACHES US TO FARM: ONE PIP PLANT GROWS INTO THREE SEEDS!" } },
    { id = "water", text = "PIPE WATER TO THE CORE", check = "coreWater",
      tip = { "[curious] FARMS NEED WATER. PUT A WATER PUMP RIGHT NEXT TO THE POND.",
              "THEN HOLD A AND FLY TO PAINT PIPES FROM THE PUMP TO THE CORE. PIPES AND BELTS CAN'T SHARE A TILE." } },
    { id = "farm", text = "TILL, WATER AND PLANT (R2: TOOLS)", check = "planted", arg = 3,
      tip = { "PRESS R2 FOR THE TOOL BAR. L1 AND R1 PICK A TOOL.",
              "TILL THE GRASS, WATER IT, THEN PLANT PIP SEEDS. HOLD A AND FLY TO DO A WHOLE ROW." } },
    { id = "harvest", text = "HARVEST A RIPE PIP PLANT", check = "harvested", arg = 1,
      tip = { "PLANTS RIPEN IN A MINUTE ON WET SOIL. HARVEST THEM WITH THE HARVEST TOOL.",
              "EACH ONE GIVES 3 SEEDS. REPLANT AND WATER AGAIN, OR RESEARCH IRRIGATION AND THE HARVESTER TO DO IT FOR YOU." } },
    { id = "night", text = "SEE YOUR FIRST NIGHT", check = "night",
      tip = { "[worried] THE NIGHT BRINGS THE BLIGHT OUT...",
              "LAMPS (A RESEARCH) LIGHT UP THE DARK. KEEP THE FACTORY HUMMING!" } },
    { id = "victory", text = "RESEARCH VICTORY", check = "researched", arg = "victory_1",
      tip = { "[excited] LAST STRETCH! VICTORY NEEDS 60 PIP SEEDS.",
              "A BIGGER FARM AND MORE SEED LIBRARIES MAKE IT GO FASTER. YOU'VE GOT THIS!" } },
  },


}
