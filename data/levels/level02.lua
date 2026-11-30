--- Level 2: "Copper Creek". See docs/levels/LEVEL_02.md (approved, D70).
-- Growth: a cramped start ringed by withered ground, copper across the creek,
-- Minerals and Sprout Seeds, regrowing the land, then scaling up to research
-- Victory (300 Sprout Seeds).

local L1 = require("data.levels.level01")

return {
  id = 2,
  name = "COPPER CREEK",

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
  },

  startingKits = {},
  startingItems = { coal = 20 },

  dayStart = L1.dayStart,
  researchCap = 2,

  -- Goals run in order and drive Sprig's tips (two pages each). Playtest: the tips
  -- only cover what's NEW in Level 2; the familiar start has goals but no tips.
  goals = {
    { id = "mine", text = "MINE 10 IRON ORE BY HAND", check = "handMined", arg = { "iron_ore", 10 },
      tip = { "[worried] IT'S CROWDED HERE. WITHERED GROUND ALL AROUND: THE BLIGHT ATE THE GOODNESS OUT OF IT.",
              "NOTHING GROWS OR BUILDS ON IT YET. WE'LL START SMALL, AND LATER WE'LL WIN THE LAND BACK." } },
    { id = "furnace", text = "SET UP A FURNACE (A: IRON PLATE, THEN Y)", check = "working", arg = "stone_furnace" },
    { id = "greenhouse", text = "GROW PIP SEEDS IN A GREENHOUSE", check = "working", arg = "greenhouse" },
    { id = "logistics", text = "RESEARCH LOGISTICS II", check = "researched", arg = "logistics_2",
      tip = { "[curious] SEE THE CREEK? COPPER IS ON THE FAR BANK, AND BELTS CAN'T CROSS WATER.",
              "RESEARCH LOGISTICS II: UNDERGROUND BELTS GO UNDER UP TO 5 TILES. IT NEEDS GEARS FROM A FABRICATOR." } },
    { id = "copper", text = "SMELT COPPER", check = "coreHas", arg = { "copper_plate", 1 },
      tip = { "COPPER AND GEARS LETS FURNACES SMELT COPPER: PRESS A ON ONE AND PICK COPPER PLATE.",
              "NEW BUILDINGS NEED GEARS AND COPPER. A FABRICATOR FED BY BELTS SAVES A LOT OF CRAFTING." } },
    { id = "crusher", text = "GRIND MINERALS IN A STONE CRUSHER", check = "coreHas", arg = { "minerals", 1 },
      tip = { "THE STONE CRUSHER GRINDS STONE AND IRON ORE INTO MINERALS: FOOD FOR TIRED SOIL.",
              "[curious] TWO INGREDIENTS... TRY ONE BELT CARRYING BOTH? IF IT JAMS, RESEARCH LONG SUCTION: TWO BELTS SIDE BY SIDE." } },
    { id = "sprouts", text = "GROW SPROUT SEEDS", check = "coreHas", arg = { "sprout_seed", 3 },
      tip = { "SET A GREENHOUSE TO SPROUT SEED AND FEED IT MINERALS. IT'S SLOW, BUT IT GIVES US THE FIRST ONES.",
              "SPROUTS GROW IN WET, FERTILIZED SOIL: TILL, WATER, THEN THE FERTILIZE TOOL, THEN PLANT.",
              "[curious] NEW RESEARCH NEEDS RIVERBANK SAMPLES: A SPROUT SEED, A STONE BRICK AND MINERALS, PUT TOGETHER IN A FABRICATOR." } },
    { id = "regrowth", text = "RESEARCH REGROWTH", check = "researched", arg = "regrowth",
      tip = { "[excited] WE CAN WIN THE LAND BACK! REGROWTH TEACHES US GRASS SEEDS.",
              "THE GREENHOUSE MAKES THEM FROM PIP SEEDS. AND SALT, FROM SALT ROCK, KILLS BLIGHT THAT CREEPS TOO CLOSE." } },
    { id = "regrow", text = "REGROW 10 TILES OF WITHERED GROUND", check = "regrown", arg = 10,
      tip = { "WATER WITHERED GROUND, FERTILIZE IT WITH MINERALS, THEN PLANT A GRASS SEED. WATCH IT SPREAD!",
              "[worried] PREPARED GROUND IS THE BLIGHT'S FAVOURITE FOOD, SO PLANT WHAT YOU PREPARE." } },
    { id = "upgrade", text = "BUILD A GEARED DRILL", check = "hasBuilding", arg = "geared_drill",
      tip = { "RICH ORE FAR AWAY MINES FASTER. A GEARED DRILL MINES TWICE AS FAST AGAIN.",
              "UPGRADES ARE CRAFTED FROM THE OLD BUILDING: BUILD ONE ON TOP AND THE OLD KIT COMES BACK." } },
    { id = "victory", text = "RESEARCH VICTORY", check = "researched", arg = "victory_2",
      tip = { "[excited] LAST STRETCH! VICTORY NEEDS 300 RIVERBANK SAMPLES.",
              "A BIG SPROUT FARM, FABRICATORS FEEDING THE CORE AND THE SPEED UPGRADES WILL GET US THERE. YOU'VE GOT THIS!" } },
  },
}
