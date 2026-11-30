--- Level 1: "First Light". See docs/levels/LEVEL_01.md.
-- Stage 3 uses the map and day/night parts; later stages fill in the rest.

return {
  id = 1,
  name = "FIRST LIGHT",

  map = {
    width = 64, height = 64,
    -- generator guarantees (distances are in tiles from the Core's centre)
    core = { region = 1 / 4 },                      -- Core anywhere in the middle half (playtest #2)
    iron = { minTiles = 20, nearest = { 6, 12 } },
    coal = { minTiles = 12, nearest = { 8, 14 } },
    stone = { boulders = { 8, 12 }, within = { 4, 14 } },
    copper = { minTiles = 10, distance = { 16, 26 } },  -- visible teaser, locked
    blight = { patches = { 1, 2 }, minDistance = 20, radius = { 5, 8 } },
    -- D68: withered ground gets more common with distance from the Core (none in
    -- the first 18 tiles); Level 1 has no regrowth yet, so ore tiles stay clear
    withered = { from = 18, full = 40, max = 0.10, keepOre = true },
    water = { required = true, within = 16, clear = 4.5 },   -- a pond the first pipes can reach (D63);
                                                    -- none closer than 4.5 tiles to the Core's centre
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
    -- playtest #3/#4: Gold was no threat. Attacks come sooner and bigger. Gold
    -- nights bring 3, 5, 7 ... waves, spread over the 3-minute night; night 1's
    -- waves have 6, 7, 8 Smoglings (+1 a wave, +3 for every night after)
    anger = 35,              -- smog a Heart soaks up before it sends Smoglings
    attackCooldown = 50,     -- seconds between one Heart's attacks
    attackSize = { 3, 5 },
    wave = { waves = 3, wavesPerNight = 2, gap = 55, span = 165, base = 6, perNight = 3, perWave = 1, jitter = 1 },
  },

  -- research (data/research.lua): techs up to this level; the next level's show as teasers
  researchCap = 1,

  -- Goals (GDD §17): no panel since playtest #2. They run in order and drive Sprig's
  -- tips: `tip` is what she says when a goal becomes the current one (guidance on).
  -- Playtest #2: the tips' length was right, there were just too many. Ten of the
  -- fifteen goals have a tip now (16 tips before); the rest only keep the order (a later tip
  -- waits until they're done). Tips must not assume where things are on the map.
  goals = {
    { id = "fly", text = "FLY AROUND WITH THE D-PAD", check = "flown", arg = 160,
      tip = { "FLY WITH THE D-PAD. PRESS R2 TO TOGGLE FAST FLIGHT.",
              "THE BIG SEED VAULT IS OUR CORE. EVERYTHING WE GATHER ENDS UP IN THERE." } },
    { id = "mine", text = "MINE 10 STONE BY HAND (HOLD A)", check = "handMined", arg = { "stone", 10 },
      tip = { "[curious] WE START WITH NOTHING BUT A LITTLE COAL. EVERYTHING ELSE, WE MAKE OURSELVES!",
              "HOLD A ON THE TAN BOULDERS TO MINE STONE. WHAT YOU MINE GOES STRAIGHT TO THE CORE." } },
    { id = "furnace", text = "CRAFT A STONE FURNACE (X, THEN Y)", check = "hasBuilding", arg = "stone_furnace",
      tip = { "TEN STONE MAKE A STONE FURNACE. PRESS X FOR CRAFTING, PICK THE FURNACE AND PRESS Y.",
              "PUT IT DOWN WITH ITS GOLD SPOUT AGAINST THE CORE. MINE SOME PALE BLUE IRON ORE, THEN PRESS A ON IT, PICK IRON PLATE, AND Y LOADS IT." } },
    { id = "smelt", text = "SET UP THE FURNACE (A: IRON PLATE, THEN Y)", check = "working", arg = "stone_furnace" },
    { id = "drill", text = "PUT A BURNER DRILL ON IRON", check = "working", arg = "burner_drill",
      tip = { "[worried] DOING IT ALL BY HAND IS SLOW... 8 PLATES MAKE A BURNER DRILL. PLACE IT ON IRON ORE.",
              "THE GOLD ARROW SHOWS ITS SPOUT. HOLD A AND FLY TO PAINT A BELT FROM THE SPOUT TO THE FURNACE'S BACK." } },
    { id = "coal", text = "BELT COAL INTO THE CORE", check = "coreGot", arg = "coal",
      tip = { "EVERY BURNER NEEDS COAL, SO LET'S MINE MORE. PUT A DRILL ON THE DARK COAL ROCKS.",
              "THEN HOLD A AND FLY TO PAINT A CONVEYOR FROM ITS SPOUT INTO THE CORE." } },
    { id = "plates", text = "GET 20 IRON PLATES TO THE CORE", check = "coreHas", arg = { "iron_plate", 20 } },
    { id = "greenhouse", text = "BUILD A GREENHOUSE", check = "working", arg = "greenhouse",
      tip = { "[excited] NOW FOR SEEDS! A GREENHOUSE NEEDS 6 PLATES AND 4 STONE. HOLD A ON THE TAN BOULDERS FOR STONE.",
              "PRESS A ON IT AND PICK PIP SEED. IT GROWS THEM IN THE SUN, SLOWER AT NIGHT. POINT ITS SPOUT AT A SEED LIBRARY." } },
    { id = "library", text = "FEED SEEDS TO THE SEED LIBRARY", check = "libraryFed" },
    { id = "cultivation", text = "RESEARCH CULTIVATION (X, RESEARCH TAB)", check = "researched", arg = "cultivation",
      tip = { "PRESS X, THEN L1 OR R1 UNTIL YOU REACH THE RESEARCH TAB. QUEUE CULTIVATION WITH A.",
              "IT TEACHES US TO FARM: ONE PIP PLANT GROWS INTO THREE SEEDS!" } },
    { id = "water", text = "PIPE WATER TO THE CORE", check = "coreWater",
      tip = { "[curious] FARMS NEED WATER. PUT A WATER PUMP RIGHT NEXT TO THE POND.",
              "THEN HOLD A AND FLY TO PAINT PIPES FROM THE PUMP TO THE CORE. PIPES AND BELTS CAN'T SHARE A TILE." } },
    { id = "farm", text = "TILL, WATER AND PLANT (SELECT: TOOLS)", check = "planted", arg = 3,
      tip = { "PRESS SELECT FOR THE TOOL BAR. L1 AND R1 PICK A TOOL.",
              "TILL THE GRASS, WATER IT, THEN PLANT PIP SEEDS. HOLD A AND FLY TO DO A WHOLE ROW." } },
    { id = "harvest", text = "HARVEST A RIPE PIP PLANT", check = "harvested", arg = 1,
      tip = { "PLANTS RIPEN IN A MINUTE ON WET SOIL. PRESS A ON A RIPE ONE, OR HOLD A AND FLY ALONG THE ROW.",
              "EACH ONE GIVES 3 SEEDS. REPLANT AND WATER AGAIN, OR RESEARCH IRRIGATION AND THE HARVESTER TO DO IT FOR YOU." } },
    { id = "night", text = "SEE YOUR FIRST NIGHT", check = "night" },
    { id = "victory", text = "RESEARCH VICTORY", check = "researched", arg = "victory_1" },
  },


}
