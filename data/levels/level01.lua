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
    "[worried] That's... a lot. Where do I even start?",
    "[archivist] Here. Grow, build, and restore what was lost. Every good thing you do earns a Victory Point.",
    "[archivist] Five Victory Points will prove this valley can live again. How you earn them is up to you.",
    "[excited] Five Victory Points. Got it!",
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
    { id = "coal", text = "Automate Coal", check = "coreGot", arg = "coal",
      tip = { "[curious] Every burner I build eats Coal. I'd rather not mine it all by hand.",
              "[directive] Place a Burner Drill on Coal and use a Conveyor Belt to carry it into the Core." } },
    { id = "crusher", text = "Build a Stone Crusher", check = "hasBuilding", arg = "stone_crusher",
      tip = { "[curious] Research needs Grassland Samples. What are those made of?",
              "[directive] A Grassland Sample is made from a Pip Seed, Dirt and a Stone Brick in a Fabricator.",
              "[directive] A Stone Crusher grinds Stone into Dirt.",
              "[directive] A Stone Furnace set to Stone Brick makes Stone Bricks.",
              "[directive] Build a Stone Crusher." } },
    { id = "sample", text = "Send a Grassland Sample to the Core", check = "coreGot", arg = "grassland_sample",
      tip = { "[directive] Press A on a Fabricator and choose Grassland Sample.",
              "[directive] Feed it Pip Seeds, Dirt and Stone Bricks, and point its front into the Core." } },
    { id = "cultivation", text = "Research Cultivation", check = "researched", arg = "cultivation",
      tip = { "[directive] The Core spends one Grassland Sample per second on research.",
              "[directive] Press X to open the menu, then use R1 to scroll to the Research tab. Pick Cultivation and press A to queue it.",
              "[excited] Farming! I'm a seed-drone. This is what I was made for." } },
    { id = "points", text = "Earn a Victory Point", check = "vp", arg = 1,
      tip = { "[directive] The panel at the top left counts Victory Points. Five Victory Points win the level.",
              "[directive] Press Start, then choose Victory Points, to see every way to earn them." } },
    { id = "night", text = "See your first night", check = "night" },
  },
}
