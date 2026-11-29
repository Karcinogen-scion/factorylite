--- Level 2: "Copper Creek". See docs/levels/LEVEL_02.md (approved, D70).
-- Build step 2 of 3: the WORLD. Until step 3 (Level 2's content) it plays with
-- Level 1's buildings, research and goals on Level 2's map: a map preview.

local L1 = require("data.levels.level01")

return {
  id = 2,
  name = "COPPER CREEK",
  preview = true,            -- step 3 replaces the borrowed Level 1 content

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
  richBands = { 14, 26 },    -- D69: rich from 14 tiles, very rich from 26

  startingKits = {},
  startingItems = { coal = 20 },
  hotbar = L1.hotbar,
  buildings = { "conveyor", "junction", "chest", "belt_ug", "splitter", "burner_drill", "stone_furnace",
                "fabricator", "seed_library", "lamp", "bramble_hedge", "pebble_thrower",
                "greenhouse", "water_pump", "pipe", "pipe_ug", "irrigator", "harvester" },
  minable = { 1, 2, 3, 4, 5 },   -- iron, coal, stone, copper, salt

  dayStart = L1.dayStart,
  threats = L1.threats,
  researchCap = 2,               -- Level 2's techs (the tree's final layout comes in stage E)
  goals = L1.goals,
}
