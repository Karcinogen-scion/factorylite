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

  -- Goals panel. PLACEHOLDERS until building exists (Stages 5-7 replace these
  -- with "Belt iron into a furnace", "Make Pip Seeds", "Research Victory"...).
  goals = {
    { id = "fly", text = "FLY AROUND WITH THE D-PAD", check = "flown", arg = 160 },
    { id = "iron", text = "FIND THE IRON ORE", check = "nearOre", arg = "iron" },
    { id = "coal", text = "FIND THE COAL", check = "nearOre", arg = "coal" },
    { id = "aim", text = "HOLD L2 TO AIM PRECISELY", check = "precision" },
    { id = "copper", text = "SPOT THE LOCKED COPPER", check = "nearOre", arg = "copper" },
    { id = "night", text = "WATCH THE SUN SET", check = "night" },
  },
}
