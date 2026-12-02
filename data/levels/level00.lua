--- Level 0: "Wake Up", the tutorial (D79). Fully scripted on a hand-made map:
-- it plays out the same way every time. Menus are taught by dialogue; everything
-- else is triggered by what the player does. No story here (that starts in
-- Level 1), no threats, no night.
--
-- Sprig is bubbly; her pre-programmed Directive ("[directive]", a warning-sign
-- portrait) cuts in to explain the rules.
--
-- Step checks get `G` (questions about the game, see S.scriptAPI in
-- src/app/states/play.lua) and `st` (scratch space for the step).

local FURNACE = { x = 9, y = 8, rot = 3 }     -- 2x2, spout west into the Core
local DRILL = { x = 16, y = 8, rot = 3 }      -- 2x2 on the iron, spout west
local BELT = { { 15, 8 }, { 14, 8 }, { 13, 8 }, { 12, 8 }, { 11, 8 } }   -- to the furnace's back
-- three 2x2 Greenhouses around the Core, spouts into it (D81: no special speed in
-- Level 0, so three of them grow the 30 seeds for Victory in about 2.5 minutes)
-- (D98: Greenhouses are 3x3: two below the Core, one to its west)
local GREENHOUSES = { { x = 5, y = 11, rot = 0 }, { x = 8, y = 11, rot = 0 }, { x = 3, y = 8, rot = 1 } }

local function furnace(G)
  for _, e in ipairs(G.placed("stone_furnace")) do return e end
end

local function drill(G)
  for _, e in ipairs(G.placed("burner_drill")) do return e end
end

local function greenhouses(G) return G.placed("greenhouse") end

local function feedingCore(G)
  local n = 0
  for _, e in ipairs(greenhouses(G)) do if G.spoutIntoCore(e) then n = n + 1 end end
  return n
end

local steps = {
  { id = "fly", goal = "Fly around",
    say = { "[curious] Initiating systems test.",
            "[directive] Use the D-pad to move around." },
    check = function(G) return G.flown() >= 220 end },

  { id = "fast", goal = "Try fast flight",
    say = { "[directive] Use R2 to toggle fast flight." },
    check = function(G) return G.fastFlown() >= 900 end,   -- D107: long enough to get a feel for it
    done = { "[excited] That's done. Let's see what I need to do." } },

  { id = "stone", goal = "Mine 10 Stone",
    say = { "[curious] Those tan boulders. I bet I could build something with them.",
            "[directive] Hold A on a boulder to mine it.",
            "[directive] Mine 10 Stone." },
    markers = { { kind = "point", x = 4, y = 4 }, { kind = "point", x = 6, y = 5 }, { kind = "point", x = 3, y = 7 } },
    check = function(G) return G.mined("stone") >= 10 end },

  { id = "craft_furnace", goal = "Craft a Stone Furnace",
    say = { "[excited] Ten Stone! That's enough for a furnace.",
            "[directive] Press X to open the menu. On the Craft tab, pick the Stone Furnace and press A to craft it." },
    check = function(G) return G.owned("stone_furnace") >= 1 end,
    done = { "[happy] Ta-da! A Stone Furnace." } },

  { id = "place_furnace", goal = "Place the Stone Furnace next to the Core",
    say = { "[directive] Crafted buildings appear in the Hotbar. Scroll through the Hotbar with L1 and R1.",
            "[directive] Press A to place buildings.",
            "[directive] The gold spout is where a machine's items come out. Put the furnace on the outline with its spout against the Core.",},
    markers = { { kind = "ghost", building = "stone_furnace", x = FURNACE.x, y = FURNACE.y, rot = FURNACE.rot } },
    check = function(G)
      local e = furnace(G)
      return e ~= nil and G.spoutIntoCore(e)
    end },

  { id = "iron", goal = "Mine 20 Iron Ore",
    say = { "[happy] It's so cute!",
            "[curious] Now it needs something to smelt. My scans say there's Iron to the east.",
            "[directive] Mine 20 Iron Ore." },
    markers = { { kind = "point", x = 17, y = 6 }, { kind = "point", x = 15, y = 9 } },
    check = function(G) return G.mined("iron_ore") >= 20 end },

  { id = "load", goal = "Smelt Iron Ore",
    say = { "[directive] Press A on the furnace. Pick Iron Plate, then press Y to load it with ore.",
            "[directive] Furnaces burn Coal from the Core." },
    markers = { { kind = "point", x = FURNACE.x + 1, y = FURNACE.y } },
    check = function(G)
      local e = furnace(G)
      return e ~= nil and G.spoutIntoCore(e)        -- (playtest: still pointing into the Core)
        and e.recipe == "iron_plate" and ((e.inbuf and (e.inbuf.iron_ore or 0) > 0) or e.status == "working")
    end },

  { id = "plates", goal = "Make 20 Iron Plates",
    say = { "[directive] The furnace spits each plate straight into the Core. Load it again when it runs out." },
    check = function(G) return G.core("iron_plate") >= 20 end },

  { id = "craft_drill", goal = "Craft a Burner Drill and Conveyor Belts",
    say = { "[excited] Twenty plates! I bet I could use these for something.",
            "[directive] Craft a Burner Drill and 6 Conveyor Belts." },
    check = function(G) return G.owned("burner_drill") >= 1 and G.owned("conveyor") >= 6 end },

  { id = "place_drill", goal = "Place the drill on the Iron",
    say = { "[directive] A drill mines the ore under it and spits it out of its spout. Put the Burner Drill on the Iron Ore." },
    markers = { { kind = "ghost", building = "burner_drill", x = DRILL.x, y = DRILL.y, rot = DRILL.rot } },
    check = function(G)
      local e = drill(G)
      return e ~= nil and G.onOre(e)
    end },

  { id = "belt", goal = "Transport the Iron Ore",
    say = { "[curious] How do I get the ore from the drill to the furnace?",
            "[directive] Use Conveyor Belts to move items from one place to another.",
            "[directive] Belts face the way you fly and turn corners by themselves.",
            "[directive] Machines suck items in at their back and push them out of their front.", 
            "[directive] Use a Conveyor Belt to transport the Iron Ore from the Burner Drill to the Stone Furnace." },
    markers = { { kind = "path", tiles = BELT, rot = 3 } },
    check = function(G) return G.sucked("stone_furnace") >= 1 end,
    done = { "[excited] Look! The ore is riding to the furnace all by itself!" } },

  { id = "automate", goal = "Automatically smelt 4 plates",
    say = { "[happy] I've automated Iron Plates!" },
    check = function(G, st)
      st.base = st.base or G.core("iron_plate")
      return G.core("iron_plate") >= st.base + 4
    end,
    done = { "[directive] Press B on a building to remove it.", "[directive] Press L2 to toggle precision building." } },

  -- the last lesson: research (playtest: Level 0 ends by researching its one node, Victory)
  { id = "greenhouse", goal = "Place 3 Greenhouses, spouts into the Core",
    say = { "[happy] Now... I'm a seed-drone. Let's grow something.",
            "[directive] Greenhouses are used to grow seeds.",
            "[directive] Craft three Greenhouses and place them on the outlines around the Core. Make sure they're pointing into the Core." },
    markers = { { kind = "ghost", building = "greenhouse", x = GREENHOUSES[1].x, y = GREENHOUSES[1].y, rot = GREENHOUSES[1].rot },
                { kind = "ghost", building = "greenhouse", x = GREENHOUSES[2].x, y = GREENHOUSES[2].y, rot = GREENHOUSES[2].rot },
                { kind = "ghost", building = "greenhouse", x = GREENHOUSES[3].x, y = GREENHOUSES[3].y, rot = GREENHOUSES[3].rot } },
    check = function(G) return feedingCore(G) >= 3 end },

  { id = "seeds", goal = "Grow Pip Seeds",
    say = { "[directive] Press A on each Greenhouse and choose Pip Seed. They grow seeds by themselves and load them into the Core." },
    check = function(G)
      local n = 0
      for _, e in ipairs(greenhouses(G)) do if e.recipe == "pip_seed" then n = n + 1 end end
      return n >= 3
    end },

  { id = "queue", goal = "Queue Victory",
    say = { "[curious] What are all these seeds for?",
            "[directive] Research. The Core studies things to learn new ones.",
            "[directive] Press X to open the menu, then use R1 to scroll to the Research tab. Pick 'Victory' and press A to queue it." },
    check = function(G) return G.queued("victory_0") end },

  { id = "research", goal = "Research Victory",
    say = { "[directive] The Core spends one Pip Seed per second to research. Victory costs 15 Pip Seeds.",
            "[directive] The bar at the top right shows how far along research is." },
    check = function(G) return G.researched("victory_0") end,
    done = { "[excited] I did it! I think I'm ready." } },
}

-- One-off reactions to what the player does (each says its piece once).
local reactions = {
  { id = "first_stone", step = "stone",
    when = function(G) return G.mined("stone") >= 1 end,
    say = { "[happy] Nice! I found Stone!" } },
  { id = "wrong_spout", step = "place_furnace",
    when = function(G, st, dt)
      local e = furnace(G)
      if e and not G.spoutIntoCore(e) then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.2
    end,
    say = { "[worried] Hmm, the Stone Furnace isn't pointing into the Core.",
            "[directive] Press Y on a building to rotate it. Rotate the Stone Furnace, so it's pointing into the Core." } },
  -- playtest: Y with the cursor on a building turns it, so the furnace can end up
  -- facing away from the Core after it was placed right
  { id = "turned_away", steps = { "iron", "load", "plates", "craft_drill", "place_drill", "belt", "automate" },
    when = function(G, st, dt)
      local e = furnace(G)
      if e and not G.spoutIntoCore(e) then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.0
    end,
    say = { "[worried] Uh oh, the furnace turned away from the Core! Its plates won't get in.",
            "[directive] Press Y on a building to rotate it. Rotate the Stone Furnace, so it's pointing into the Core." } },
  -- playtest: running out of Coal. Once, any time after the furnace is placed: the
  -- furnace or the drill has stopped for Coal and the Core has none.
  { id = "out_of_coal",
    steps = { "iron", "load", "plates", "craft_drill", "place_drill", "belt", "automate", "greenhouse", "seeds", "queue", "research" },
    when = function(G, st, dt)
      local stopped = false
      if G.core("coal") == 0 then
        for _, type in ipairs({ "stone_furnace", "burner_drill" }) do
          for _, e in ipairs(G.placed(type)) do if e.status == "nofuel" then stopped = true end end
        end
      end
      if stopped then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 2.0
    end,
    say = { "[worried] Uh oh, my machines stopped. I'm out of Coal!",
            "[curious] My scans say there's Coal just south of the Core.",
            "[directive] Hold A on Coal to mine it.",
            "[directive] Place a Burner Drill on Coal and use a Conveyor Belt to carry it into the Core." } },
  { id = "out_of_ore", step = "plates",
    when = function(G, st, dt)
      local e = furnace(G)
      local empty = e and (e.inbuf.iron_ore or 0) == 0 and e.status ~= "working"
      if empty then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 2.5
    end,
    say = { "[curious] The furnace is empty.",
            "[directive] Press A on the furnace and Y to put in more Iron Ore." } },
  { id = "greenhouse_spout", step = "greenhouse",
    when = function(G, st, dt)
      local wrong = false
      for _, e in ipairs(greenhouses(G)) do if not G.spoutIntoCore(e) then wrong = true end end
      if wrong then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.2
    end,
    say = { "[directive] Its spout isn't pointing into the Core. Press Y on a building to rotate it." } },
  { id = "not_on_ore", step = "place_drill",
    when = function(G)
      local e = drill(G)
      return e ~= nil and not G.onOre(e)
    end,
    say = { "[directive] A drill only works on ore. Press B on the Burner Drill to take it down." } },
  { id = "belt_wrong_end", step = "belt",
    when = function(G, st, dt)
      if G.owned("conveyor") > 0 and G.placedCount("conveyor") >= 4 then st.t = (st.t or 0) + dt end
      return (st.t or 0) > 14
    end,
    say = { "[worried] The ore isn't getting in...",
            "[directive] The belt has to end at the furnace's back." } },
}

local goals = {}
for _, s in ipairs(steps) do goals[#goals + 1] = { id = s.id, text = s.goal, check = "script" } end

return {
  classicSpeeds = true,     -- D112: the tutorial keeps the old drill and furnace speeds
  id = 0,
  name = "Wake Up",
  tutorial = true,
  map = {
    layout = {
      "Tt..t...........t.........t.",
      "..........,,...............T",
      ".T.......b..,.......,,......",
      ".....r............b...,.....",
      "...rr..r....................",
      "..r...r.r...................",
      "....rr..........iii......T..",
      "...r...........iiiii........",
      "..r...C........iiiii..b.....",
      "...r...........iiiii........",
      "..,............iiiii....b...",
      "...,............iii.........",
      ".......................T....",
      "............T...............",
      ".wwww...ccc.................",
      ".wwww...ccc...b.........,,..",
      ".........c..................",
      "....b.......,,......T.......",
      "T.....T...................T.",
      "............................",
    },
  },
  startingKits = {},
  startingItems = { coal = 15 },      -- D107: few enough that you run out, and automate Coal
  dayStart = 30,
  alwaysDay = true,
  researchCap = 0,               -- just Level 0's Victory node, paid in Pip Seeds spent in the Core
  goals = goals,
  goalsShown = 1,                -- the Goals panel shows only the current step
  script = { steps = steps, reactions = reactions },
}
