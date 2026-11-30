--- Dialogue that isn't tied to one level (playtest: so it can all be edited in
-- one place, like the level files). Each entry is a list of lines, shown one box
-- at a time. A line starts with who's talking or how Sprig looks:
--   [directive]  Sprig's built-in Directive (warning-sign portrait, red name)
--   [archivist]  the Archivist, the Seed Vault's AI (dome portrait, teal name)
--   [happy] [excited] [curious] [worried] [sad] [proud]  Sprig's face (no tag: happy)
-- {name} in a line is filled in by the game (e.g. the ruin's name).
-- The rest of the dialogue lives in the level files (data/levels/level0*.lua:
-- `opening`, each goal's `tip`, Level 0's `say`, `done` and reactions) and in
-- data/ruins.lua (each ruin's and Landmark's `memory`).

return {
  -- asked once at the start of a level, if Sprig's tips haven't been set yet
  ask_guidance = {
    "[excited] Hi! I'm Sprig, your seed-drone. The Blight has made this land sick, but together we can help it grow again.",
    "[curious] Would you like me to guide you? I'll share tips as we go.",
  },
  ask_guidance_yes = "Yes please",           -- the two answers
  ask_guidance_no = "No thanks",
  guidance_declined = { "Okay! If you change your mind, turn my tips on in the pause menu (Start)." },

  -- tips (only with Sprig's tips on), once a run each
  out_of_coal = {
    "[worried] Our machines stopped. We're out of coal!",
    "[directive] Hold A on the dark coal rocks for a little. Better: put a Burner Drill on coal with its spout against the Core, or belt its coal in.",
    "[happy] Then it keeps itself topped up. One less thing to do by hand!",
  },
  three_ingredients = {
    "[curious] Three ingredients at once? How do we get them all in there?",
    "[directive] A Fabricator's back is three tiles wide: run one belt per ingredient into it, side by side.",
    "[directive] Or run one mixed belt along its back. It takes what it needs; the rest rolls on.",
    "[directive] Machines can also spit straight into it from any side. A chest behind it works too, and Y loads it from the Core.",
    "[happy] So many ways! I like having options.",
  },
  smoglings = {
    "[worried] Uh-oh, Smoglings! The Blight sends them after our smoky machines.",
    "When one gets close I lock on. Press B to zap it with my laser! Hedges and Pebble Throwers help too.",
  },
  first_remedy = {
    "[excited] Our first Remedy!",
    "[directive] Pick the Remedy on the tool bar (Select), fly to a Blight Heart and press A. Its whole patch will heal.",
  },
  water_wheel_gift = {                       -- added after the Old Water Wheel's memory
    "[excited] It left us something! Power Poles and an Electric Drill.",
    "[directive] Power only travels along Power Poles. A pole links to poles up to 6 tiles away and powers what's within 2 tiles of it.",
    "[directive] Put a pole next to the wheel, chain poles to iron, and place the Electric Drill by the last one. It burns no coal.",
  },

  -- always
  first_ruin = {
    "[curious] Huh? What's this thing? It looks like an old building.",
    "[directive] This is a ruin. Restore these to gain a bonus, uncover the past, and gain a Victory Point.",
    "[happy] Well, that answers that. Press A on it to see what it needs.",
    "[curious] I wonder if there are more of these out there...",
  },
  another_ruin = { "[excited] ANOTHER RUIN! THIS ONE WAS AN {name}." },
  landmark_found = {
    "[curious] What's that? It's huge...",
    "[archivist] THE {name}. THIS VALLEY'S LANDMARK. RESTORE ALL OF IT, SPRIG: IT MATTERS MORE THAN ANY RUIN.",
  },
  rare_visitor = {
    "[excited] A golden butterfly! I've never seen one before!",
    "[archivist] They only come where the land is healthy. You did that, Sprig.",
  },
}
