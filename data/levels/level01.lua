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

  -- Goals (GDD §17): no panel since playtest #2. They run in order and drive Sprig's
  -- tips: `tip` is what she says when a goal becomes the current one (guidance on).
  -- Keep tips short: one idea each, no repeats (playtest #2 cut them by about 45%).
  goals = {
    { id = "fly", text = "FLY AROUND WITH THE D-PAD", check = "flown", arg = 160,
      tip = { "FLY WITH THE D-PAD. R2 TOGGLES FAST FLIGHT. EVERYTHING WE GATHER GOES INTO THE CORE." } },
    { id = "mine", text = "MINE 10 IRON ORE BY HAND (HOLD A)", check = "handMined", arg = { "iron_ore", 10 },
      tip = { "[curious] WE START WITH JUST A LITTLE COAL. HOLD A ON THE PALE BLUE IRON ROCKS TO MINE THEM." } },
    { id = "furnace", text = "CRAFT A STONE FURNACE (X, THEN Y)", check = "hasBuilding", arg = "stone_furnace",
      tip = { "PRESS X, PICK THE STONE FURNACE AND PRESS Y TO CRAFT IT. AIM ITS GOLD SPOUT AT THE CORE." } },
    { id = "smelt", text = "LOAD THE FURNACE (A ON IT, THEN Y)", check = "working", arg = "stone_furnace",
      tip = { "PRESS A ON THE FURNACE, THEN Y TO LOAD IT FROM THE CORE." } },
    { id = "drill", text = "PUT A BURNER DRILL ON IRON", check = "working", arg = "burner_drill",
      tip = { "[worried] BY HAND IS SLOW! PUT A BURNER DRILL ON THE IRON. THE GOLD ARROW SHOWS ITS SPOUT.",
              "HOLD A AND FLY TO PAINT A BELT FROM ITS SPOUT TO THE FURNACE'S BACK." } },
    { id = "coal", text = "BELT COAL INTO THE CORE", check = "coreGot", arg = "coal",
      tip = { "BURNERS EAT COAL. PUT A DRILL ON THE DARK ROCKS AND BELT IT TO THE CORE." } },
    { id = "greenhouse", text = "BUILD A GREENHOUSE", check = "working", arg = "greenhouse",
      tip = { "[excited] NOW FOR SEEDS! A GREENHOUSE NEEDS STONE TOO: HOLD A ON THE TAN BOULDERS." } },
    { id = "library", text = "FEED SEEDS TO THE SEED LIBRARY", check = "libraryFed",
      tip = { "SEEDS ARE HOW WE LEARN. SEND THEM INTO A SEED LIBRARY." } },
    { id = "cultivation", text = "RESEARCH CULTIVATION (X, THEN R1)", check = "researched", arg = "cultivation",
      tip = { "PRESS X, THEN R1 FOR RESEARCH. CULTIVATION TEACHES US TO FARM!" } },
    { id = "water", text = "PIPE WATER TO THE CORE", check = "coreWater",
      tip = { "[curious] FARMS NEED WATER. PUT A PUMP BY THE POND AND PIPE IT TO THE CORE." } },
    { id = "farm", text = "TILL, WATER AND PLANT (SELECT: TOOLS)", check = "planted", arg = 3,
      tip = { "SELECT SWAPS TO THE TOOL BAR. TILL, WATER, THEN PLANT. B UN-TILLS A MISTAKE." } },
    { id = "harvest", text = "HARVEST A RIPE PIP PLANT", check = "harvested", arg = 1,
      tip = { "RIPE PLANTS GIVE 3 SEEDS. PRESS A ON THEM, OR HOLD A AND FLY ALONG THE ROW." } },
    { id = "victory", text = "RESEARCH VICTORY", check = "researched", arg = "victory_1",
      tip = { "[excited] LAST STRETCH! VICTORY NEEDS 60 SEEDS. A BIGGER FARM GETS THERE FASTER." } },
  },


}
