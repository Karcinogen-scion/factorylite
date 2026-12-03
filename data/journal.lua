--- Journal pages (D103, docs/STORY.md): scientists' and townspeople's journals and
-- letters, found when Sprig restores a place. Each is one person on one day. No
-- names: Sprig's scans can't read them, and nobody in the pages is named.
--
-- A page's scene, in order: the Directive's scan, the page itself ("[page:DATE]",
-- shown on paper with its date on the tag), Sprig's reaction, sometimes the Archivist.
--
--   pages[id] = { date = "YYYY-MM-DD" (for the Story Journal's order),
--                 title = shown in the Story Journal, lines = { ... } }
--   levels[n] = { ruin kind = page id }   which page each place gives in Level n
--   default   = the same, for Freeplay (and any level that doesn't say)

local M = {}

M.pages = {
  -- Level 1 ------------------------------------------------------------------
  trial = {
    date = "2131-03-14", title = "14 March 2131 · Old Greenhouse",
    lines = {
      "[directive] Document scanned. Name unreadable. The letterhead says: Carbon Project, Field Station 3.",
      "[page:14 March 2131] Third trial today. Strain Nine cleared the sealed room of carbon in four hours. Four hours!",
      "[page:14 March 2131] Someone opened champagne. I keep thinking about the seed trays by the door. They were fine this morning.",
      "[curious] Strain Nine? It cleaned the air? That sounds like a helpful plant!",
    },
  },
  blue_sky = {
    date = "2134-06-12", title = "12 June 2134 · Old Water Wheel",
    lines = {
      "[directive] Document scanned. Name unreadable.",
      "[page:12 June 2134] Year 1 after the release. The sky is blue for the first time since I was a boy.",
      "[page:12 June 2134] They say we can burn what we like now. The stuff in the fields eats the smoke. I've bought a coal engine for the mill. The wheel was always too slow.",
      "[happy] A blue sky. It must have been lovely here.",
    },
  },
  lantern = {
    date = "2156-10-02", title = "2 October 2156 · Old Observatory",
    lines = {
      "[directive] Document scanned. Name unreadable. A star chart is pinned to it.",
      "[page:2 October 2156] Night 1,512. The valley tree still glows. Through the lens it looks like a lantern someone left on for us.",
      "[page:2 October 2156] The Tree of Life crews came through again with their seed crates. They don't stay long any more.",
      "[curious] Tree of Life? That sounds like my kind of project.",
    },
  },
  planting_tag = {
    date = "2151-04-18", title = "18 April 2151 · World Tree Sapling",
    lines = {
      "[archivist] The tree is active. Logging it.",
      "[directive] Document scanned. A metal tag in the roots.",
      "[page:18 April 2151] Tree of Life Project. Valley 3. Planted 18 April 2151. If this tree goes dark, wake the Vault.",
      "[curious] Wake the Vault... That's how I woke up, isn't it?",
      "[archivist] Correct.",
    },
  },

  -- Level 2 ------------------------------------------------------------------
  pumps_off = {
    date = "2136-04-21", title = "21 April 2136 · Old Pump House",
    lines = {
      "[directive] Document scanned. Name unreadable. Water damage.",
      "[page:21 April 2136] Year 3. The far bank went grey in a week. The council says turn the pumps off and starve it.",
      "[page:21 April 2136] It doesn't drink. It doesn't need anything we can take away. The goats won't go near the fence.",
      "[curious] If it doesn't drink... what does it eat?",
    },
  },
  smoke = {
    date = "2135-11-03", title = "3 November 2135 · Old Water Wheel",
    lines = {
      "[directive] Document scanned. A letter. The name is unreadable.",
      "[page:3 November 2135] Year 2. The fields by the mill have gone grey. They say it feeds on the smoke from the engines. The more we burn, the faster it comes.",
      "[page:3 November 2135] I've put the old wheel back on. Too late, I think. Don't come for the winter.",
      "[worried] The smoke made it worse? Then I should be careful with my Coal.",
    },
  },
  recipe = {             -- D104: early on, Hearts are killed; nobody knows another way
    date = "2138-02-09", title = "9 February 2138 · Old Apothecary",
    lines = {
      "[directive] Document scanned. Name unreadable. A recipe is written in the margin.",
      "[page:9 February 2138] Year 5. Salt hurts it. Good soil tempts it. Feed a Heart this, and it dies, and the ground around it comes back.",
      "[page:9 February 2138] It was built to hold on to carbon and never let go. Now it holds on to everything. Kill the Hearts, and it lets go.",
      "[worried] So I can kill the Hearts.",
      "[curious] ...Built? Who would build something like that?",
      "[archivist] Brew the Remedy, Sprig Drone.",
    },
  },
  gone_dark = {             -- D113: found at Level 2's World Tree (it was the Observatory's)
    date = "2161-11-03", title = "3 November 2161 · World Tree Sapling",
    lines = {
      "[directive] Document scanned. Name unreadable. It was pinned in the roots, with the same star chart as the page in the first valley.",
      "[page:3 November 2161] Night 3,370. The tree has gone dark. The crews stopped coming last spring. We leave for the Vault in the morning.",
      "[page:3 November 2161] If the drones ever come, I hope someone tells them what they are.",
      "[curious] Drones... like me? That's easy. I'm a seed-drone!",
    },
  },
  -- D113: Level 2 may draw a Level 1 ruin at random; these are its pages there
  seed_trays = {
    date = "2136-08-19", title = "19 August 2136 · Old Greenhouse",
    lines = {
      "[directive] Document scanned. Name unreadable. A planting log, kept in pencil.",
      "[page:19 August 2136] Year 3. Nothing comes up in the trays any more. Same soil, same water, same seed as last spring.",
      "[page:19 August 2136] Two trays took under the old glass at the far end. The rest just sit there, waiting for something we can't give them.",
      "[curious] My seeds grow here. What do they have that theirs didn't?",
    },
  },
  thin_air = {
    date = "2137-03-02", title = "2 March 2137 · Old Observatory",
    lines = {
      "[directive] Document scanned. Name unreadable. Columns of numbers run down the margin.",
      "[page:2 March 2137] Year 4. The air readings dropped again. They told us Strain Nine would stop once the sky was clean. The sky has been clean for three years.",
      "[page:2 March 2137] The stars are very bright now. I wish I could enjoy them.",
      "[worried] It's still going? Even after the sky was clean?",
    },
  },
  going_south = {
    date = "2140-05-14", title = "14 May 2140 · Old Fountain",
    lines = {
      "[archivist] The fountain runs. Logging it.",
      "[directive] Document scanned. A note in the basin. No name.",
      "[page:14 May 2140] We are going south, to the Vault. If anyone finds this, the water is still good.",
      "[curious] The Vault... That's my home. Did they get there?",
      "[archivist] That record is not available to you.",
    },
  },
}

-- D105: experiment logs, recovered from Sprig Drones lost in the Blight. Written in a
-- voice exactly like Sprig's; shown on a dark screen ("[log:DATE]"). Once enough are
-- found, the Archivist works out how to use the Blight (later levels).
M.logs = {
  drowned = {
    date = "2297-08-11", title = "11 August 2297 · Experiment log",
    lines = {
      "[directive] Scan complete. Unit type: Sprig Drone. Power: none.",
      "[worried] A Sprig Drone? ...It looks like me.",
      "[curious] Its log is still there.",
      "[log:4 August 2297] Experiment 1! The old pages say the Blight doesn't drink. But what if I drown its Heart? There's a whole creek right here!",
      "[log:9 August 2297] Experiment 2. The pipes are in, and the Heart is under water. It's still growing. Under the water! That's new.",
      "[log:11 August 2297] Experiment 3. Going closer for a sample. Something is moving in the gro",
      "[worried] ...That's where it stops.",
      "[curious] I should ask the Archivist about this.",
    },
  },
}

M.levels = {
  [1] = { old_greenhouse = "trial", water_wheel = "blue_sky", observatory = "lantern", world_tree = "planting_tag" },
  -- D113: the Fountain, the Apothecary and the World Tree are always there; the Pump
  -- House or the Water Wheel give their page if the level draws them
  [2] = { pump_house = "pumps_off", water_wheel = "smoke", apothecary = "recipe", world_tree = "gone_dark",
          old_fountain = "going_south", old_greenhouse = "seed_trays", observatory = "thin_air" },
}

M.default = { old_greenhouse = "trial", water_wheel = "blue_sky", observatory = "lantern", world_tree = "planting_tag",
              pump_house = "pumps_off", apothecary = "recipe", old_fountain = "going_south" }

--- The page a place gives in `level` (nil if none). A story level only gives its own
-- pages (D113: a ruin drawn from an earlier level doesn't repeat that level's page).
function M.pageFor(level, kind)
  local byLevel = M.levels[level]
  local id
  if byLevel then id = byLevel[kind] else id = M.default[kind] end
  return id, id and M.pages[id]
end

return M
