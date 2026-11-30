--- Level 1: "First Light". See docs/levels/LEVEL_01.md.
-- Stage 3 uses the map and day/night parts; later stages fill in the rest.

return {
  id = 1,
  name = "First Light",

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
      { kind = "world_tree", distance = { 20, 28 } },   -- D92: the Landmark
    },   -- a pond the first pipes can reach (D63);
                                                    -- none closer than 4.5 tiles to the Core's centre
  },

  -- D64: you start with nothing but a little coal. The satisfaction of an
  -- automation game is overcoming manual labour, so the first ore is mined by
  -- hand, the first kits are hand-crafted and the first furnace is loaded by hand.
  startingKits = {},
  startingItems = { coal = 20 },

  noVictory = true,               -- no Victory research: the level is won with Victory Points

  -- D79/D80: Victory Points. Bronze wins the level; medals are the score.
  victory = {
    target = { 5, 8, 11 },
    sources = { "research", "ruins", "landmark", "clean", "hold", "requests", "decor", "pollinators", "visitor" },
    requests = {                  -- the Archivist's Requests, belted into the Core, in order
      { item = "iron_plate", n = 40 }, { item = "stone_brick", n = 40 }, { item = "dirt", n = 60 },
      { item = "pip_seed", n = 30 }, { item = "grassland_sample", n = 15 },
    },
    decorCount = 20,             -- D91: decoration value (src/game/decor.lua), the same rules everywhere
  },

  -- D80: the story starts here (Level 0 is just the controls)
  opening = {
    "[archivist] Seed-drone Sprig... are you awake? Good. I am the Archivist, keeper of this Seed Vault.",
    "[archivist] While you slept, the old factories choked the sky. Then the smog came alive. We call it the Blight.",
    "[archivist] It ate the green from this valley. And far away, the World Tree has gone dark.",
    "[worried] That's... a lot. Where do we even start?",
    "[archivist] Here. Grow, build, and restore what was lost. Every good thing you do earns a Victory Point.",
    "[archivist] Five points will prove this valley can live again. How you earn them is up to you.",
    "[excited] Five points. Got it! Let's go!",
  },

  -- day/night (D25): Level 1 starts late in the day so night falls ~4 min in
  dayStart = 180,   -- seconds into the 7-minute day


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
    -- (playtest: mining, furnaces, drills, belts and Greenhouses are Level 0's lessons;
    -- Level 1's guide starts at what's new)
    { id = "coal", text = "Belt Coal into the Core", check = "coreGot", arg = "coal",
      tip = { "Every burner needs Coal. Put a drill on the dark Coal rocks and belt it into the Core." } },
    { id = "crusher", text = "Build a Stone Crusher", check = "hasBuilding", arg = "stone_crusher",
      tip = { "Research needs Grassland Samples: a Pip Seed, some Dirt and a Stone Brick, put together in a Fabricator.",
              "A Stone Crusher grinds Stone into Dirt. A furnace set to Stone Brick bakes bricks." } },
    { id = "sample", text = "Belt a Grassland Sample into the Core", check = "coreGot", arg = "grassland_sample",
      tip = { "Press A on a Fabricator and pick Grassland Sample. Feed it all three, and point its spout at the Core.",
              "[curious] The Core spends one sample a second on whatever you queue in research (X, then the Research tab)." } },
    { id = "cultivation", text = "Research Cultivation", check = "researched", arg = "cultivation",
      tip = { "Queue Cultivation in the Research tab. It teaches us to farm: one Pip plant grows into three seeds!" } },
    { id = "points", text = "Earn a Victory Point", check = "vp", arg = 1,
      tip = { "[happy] The panel at the top left counts our Victory Points. Enough of them wins the level.",
              "[curious] Pause (Start), then Victory Points, to see every way to earn them and how each one works." } },
    { id = "night", text = "See your first night", check = "night" },
  },
}
