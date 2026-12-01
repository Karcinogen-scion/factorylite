--- Dialogue that isn't tied to one level (playtest: so it can all be edited in
-- one place, like the level files). Each entry is a list of lines, shown one box
-- at a time. A line starts with who's talking or how Sprig looks:
--   [directive]  Sprig's built-in Directive (warning-sign portrait, red name)
--   [archivist]  the Archivist, the Seed Vault's AI (dome portrait, teal name): cold, brief (D103)
--   [page:DATE]  a found journal page, shown on paper with DATE on its tag (D103)
--   [happy] [excited] [curious] [worried] [sad] [proud]  Sprig's face (no tag: happy)
-- {name} in a line is filled in by the game (e.g. the ruin's name).
-- The rest of the dialogue lives in the level files (data/levels/level0*.lua:
-- `opening`, each goal's `tip`, Level 0's `say`, `done` and reactions) and in
-- data/journal.lua (the journal pages restored places give, D103).

return {
  -- asked once at the start of a level, if Sprig's tips haven't been set yet
  ask_guidance = {
    "[curious] My Directive can give me tips as I go. Should I keep them on?",
  },
  ask_guidance_yes = "Keep tips on",         -- the two answers
  ask_guidance_no = "Turn tips off",
  guidance_declined = { "[directive] Press Start and choose Sprig's tips to turn them back on." },

  -- tips (only with Sprig's tips on), once a run each
  out_of_coal = {
    "[worried] Uh oh, my machines stopped. I'm out of Coal!",
    "[directive] Hold A on Coal to mine it.",
    "[directive] Place a Burner Drill on Coal and use a Conveyor Belt to carry it into the Core.",
  },
  three_ingredients = {
    "[curious] Three ingredients at once? How do I get them all in there?",
    "[directive] A Fabricator's back is three tiles wide. Run one Conveyor Belt per ingredient into it, side by side.",
    "[directive] Or run one mixed Conveyor Belt along its back. It takes what it needs.",
    "[directive] Machines can also feed it directly from any side.",
    "[directive] A Chest behind it works too.",
    "[directive] Press A on it, then Y, to load it from the Core.",
    "[happy] So many ways! I like having options.",
  },
  smoglings = {
    "[worried] Uh-oh, Smoglings! The Blight sends them after my smoky machines.",
    "[directive] When a Smogling gets close, my laser locks on. Press B to fire.",
    "[directive] Bramble Hedges and Pebble Throwers help defend.",
  },
  first_remedy = {
    "[curious] A Remedy. The Apothecary's recipe.",                 -- D104: never excited about killing
    "[directive] Press Select for the Tool Bar and choose the Remedy.",
    "[directive] Fly to a Blight Heart and press A to kill it. Killing a Heart turns the Blight around it back into grassland.",
  },
  water_wheel_gift = {                       -- added after the Old Water Wheel's journal page
    "[excited] It left me something! Power Poles and an Electric Drill.",
    "[directive] Power travels along Power Poles. A Power Pole links to other poles up to 6 tiles away.",
    "[directive] A Power Pole powers buildings within 2 tiles of it.",
    "[directive] An Electric Drill runs on power instead of Coal.",
    "[directive] Chain Power Poles from the Old Water Wheel to Iron Ore, and place the Electric Drill by the last one.",
  },

  -- always
  first_ruin = {
    "[curious] Huh? What's this? It looks like an old building.",
    "[directive] This is a ruin. Restoring it gives a bonus and a Victory Point.",
    "[directive] Press A on it to see what it needs.",
    "[curious] I wonder if there are more of these out there...",
  },
  another_ruin = { "[excited] Another ruin! This one was an {name}." },
  landmark_found = {
    "[curious] What's that? It's huge...",
    "[archivist] The {name}. Restore all of it. It is worth more than any ruin.",
  },
  -- D105: a Sprig Drone lost in the Blight (data/levels: `corpses`)
  corpse_seen = { "[curious] What is that? I need to see what that is." },
  corpse_ask = {
    "[curious] Archivist, I found a drone out by the Blight. A Sprig Drone, like me. Who was it?",
    "[archivist] Upload its log, Sprig Drone.",
    "[archivist] The data gathered is useful.",
    "[worried] ...Okay.",
  },
  rare_visitor = {
    "[excited] A golden butterfly! I've never seen one before!",
    "[archivist] Rare. They only come where the land is recovering. Logged.",
  },
}
