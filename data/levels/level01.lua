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
    water = { required = true, within = 16, clear = 4.5 },
    -- D80: ruins to restore. The water wheel stands near the Core (by water if it can);
    -- the others are farther out, to be found
    ruins = {
      { kind = "water_wheel", distance = { 7, 11 }, visible = true, byWater = true },
      { kind = "old_greenhouse", distance = { 14, 22 } },
      { kind = "observatory", distance = { 18, 27 } },
    },   -- a pond the first pipes can reach (D63);
                                                    -- none closer than 4.5 tiles to the Core's centre
  },

  -- D64: you start with nothing but a little coal. The satisfaction of an
  -- automation game is overcoming manual labour, so the first ore is mined by
  -- hand, the first kits are hand-crafted and the first furnace is loaded by hand.
  startingKits = {},
  startingItems = { coal = 20 },
  -- default hotbar (8 slots)
  hotbar = { "conveyor", "burner_drill", "stone_furnace", "greenhouse", "stone_crusher",
             "fabricator", "junction", "chest" },
  -- buildings this level offers (others hidden; locked ones need research). D80: no
  -- Seed Library (research is spent in the Core); the Stone Crusher grinds Dirt.
  buildings = { "conveyor", "junction", "chest", "burner_drill", "stone_furnace", "stone_crusher", "fabricator",
                "lamp", "bramble_hedge", "pebble_thrower",
                "greenhouse", "water_pump", "pipe", "pipe_ug", "irrigator", "harvester" },

  -- D80: research is paid in Grassland Samples (Pip Seed + Dirt + Stone Brick, in a
  -- Fabricator), belted into the Core and spent there, one a second
  coreResearch = true,
  coreItem = "grassland_sample",
  noVictory = true,               -- no Victory research: the level is won with Victory Points

  -- D79/D80: Victory Points. Bronze wins the level; medals are the score.
  victory = {
    target = { 5, 8, 11 },
    sources = { "research", "ruins", "clean", "hold", "requests", "decor" },
    requests = {                  -- the Archivist's Requests, belted into the Core, in order
      { item = "iron_plate", n = 40 }, { item = "stone_brick", n = 40 }, { item = "dirt", n = 60 },
      { item = "pip_seed", n = 30 }, { item = "grassland_sample", n = 15 },
    },
    decor = { lamp = true }, decorCount = 12,
  },

  -- D80: the story starts here (Level 0 is just the controls)
  opening = {
    "[archivist] SEED-DRONE SPRIG... ARE YOU AWAKE? GOOD. I AM THE ARCHIVIST, KEEPER OF THIS SEED VAULT.",
    "[archivist] WHILE YOU SLEPT, THE OLD FACTORIES CHOKED THE SKY. THEN THE SMOG CAME ALIVE. WE CALL IT THE BLIGHT.",
    "[archivist] IT ATE THE GREEN FROM THIS VALLEY. AND FAR AWAY, THE WORLD TREE HAS GONE DARK.",
    "[worried] THAT'S... A LOT. WHERE DO WE EVEN START?",
    "[archivist] HERE. GROW, BUILD, AND RESTORE WHAT WAS LOST. EVERY GOOD THING YOU DO EARNS A VICTORY POINT.",
    "[archivist] FIVE POINTS WILL PROVE THIS VALLEY CAN LIVE AGAIN. HOW YOU EARN THEM IS UP TO YOU.",
    "[excited] FIVE POINTS. GOT IT! LET'S GO!",
  },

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
  -- D80: there's no goal list any more (the Goals panel shows the ways to earn Victory
  -- Points). These goals only drive Sprig's tips, in order, for the new research chain.
  goals = {
    { id = "mine", text = "MINE 10 STONE", check = "handMined", arg = { "stone", 10 },
      tip = { "[curious] WE START WITH NOTHING BUT A LITTLE COAL. HOLD A ON TAN BOULDERS FOR STONE, PALE BLUE ROCKS FOR IRON." } },
    { id = "furnace", text = "BUILD A STONE FURNACE", check = "hasBuilding", arg = "stone_furnace",
      tip = { "TEN STONE MAKE A FURNACE (X, THEN Y). SPOUT AGAINST THE CORE, THEN A ON IT TO PICK WHAT IT MAKES." } },
    { id = "drill", text = "PUT A BURNER DRILL ON IRON", check = "working", arg = "burner_drill",
      tip = { "[worried] DOING IT ALL BY HAND IS SLOW... 8 PLATES MAKE A BURNER DRILL. PUT IT ON IRON ORE.",
              "HOLD A AND FLY TO PAINT A BELT FROM ITS SPOUT TO THE FURNACE'S BACK." } },
    { id = "coal", text = "BELT COAL INTO THE CORE", check = "coreGot", arg = "coal",
      tip = { "EVERY BURNER NEEDS COAL. PUT A DRILL ON THE DARK COAL ROCKS AND BELT IT INTO THE CORE." } },
    { id = "greenhouse", text = "GROW PIP SEEDS", check = "working", arg = "greenhouse",
      tip = { "[excited] NOW FOR SEEDS! BUILD A GREENHOUSE, PRESS A ON IT AND PICK PIP SEED." } },
    { id = "crusher", text = "BUILD A STONE CRUSHER", check = "hasBuilding", arg = "stone_crusher",
      tip = { "RESEARCH NEEDS GRASSLAND SAMPLES: A PIP SEED, SOME DIRT AND A STONE BRICK, PUT TOGETHER IN A FABRICATOR.",
              "A STONE CRUSHER GRINDS STONE INTO DIRT. A FURNACE SET TO STONE BRICK BAKES BRICKS." } },
    { id = "sample", text = "BELT A GRASSLAND SAMPLE INTO THE CORE", check = "coreGot", arg = "grassland_sample",
      tip = { "PRESS A ON A FABRICATOR AND PICK GRASSLAND SAMPLE. FEED IT ALL THREE, AND POINT ITS SPOUT AT THE CORE.",
              "[curious] THE CORE SPENDS ONE SAMPLE A SECOND ON WHATEVER YOU QUEUE IN RESEARCH (X, THEN THE RESEARCH TAB)." } },
    { id = "cultivation", text = "RESEARCH CULTIVATION", check = "researched", arg = "cultivation",
      tip = { "QUEUE CULTIVATION IN THE RESEARCH TAB. IT TEACHES US TO FARM: ONE PIP PLANT GROWS INTO THREE SEEDS!" } },
    { id = "points", text = "EARN A VICTORY POINT", check = "vp", arg = 1,
      tip = { "[happy] THE PANEL AT THE TOP LEFT LISTS EVERY WAY TO EARN VICTORY POINTS. PICK THE ONES YOU LIKE!",
              "[curious] START ON THE PAUSE MENU SHOWS THEM ALL, WITH HOW EACH ONE WORKS." } },
    { id = "night", text = "SEE YOUR FIRST NIGHT", check = "night" },
  },
}
