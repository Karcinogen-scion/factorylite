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
local GREENHOUSES = { { x = 6, y = 11, rot = 0 }, { x = 8, y = 11, rot = 0 }, { x = 4, y = 8, rot = 1 } }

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
  { id = "fly", goal = "FLY AROUND (D-PAD)",
    say = { "[excited] HELLO? IS THIS THING ON? OH! HI! I'M SPRIG, A LITTLE SEED-DRONE.",
            "[curious] I JUST WOKE UP. LET'S SEE IF MY PROPELLERS STILL WORK...",
            "[directive] MOVE: D-PAD. FAST FLIGHT ON AND OFF: R2." },
    check = function(G) return G.flown() >= 220 end,
    done = { "[excited] WHEEE! I REMEMBER HOW TO FLY!" } },

  { id = "stone", goal = "MINE 10 STONE (HOLD A ON A BOULDER)",
    say = { "[curious] THE BIG GLASS DOME IS OUR CORE. AND THOSE TAN BOULDERS... I BET WE COULD BUILD SOMETHING WITH THEM.",
            "[directive] HOLD A ON A BOULDER TO MINE IT. WHAT YOU MINE GOES STRAIGHT INTO THE CORE. THE TOP BAR SHOWS WHAT'S IN THE CORE." },
    markers = { { kind = "point", x = 4, y = 4 }, { kind = "point", x = 6, y = 5 }, { kind = "point", x = 3, y = 7 } },
    check = function(G) return G.mined("stone") >= 10 end },

  { id = "craft_furnace", goal = "CRAFT A STONE FURNACE (X, THEN Y)",
    say = { "[excited] TEN STONES! THAT'S ENOUGH FOR A FURNACE.",
            "[directive] PRESS X TO OPEN THE MENU. ON THE CRAFT TAB, PICK THE STONE FURNACE AND PRESS Y TO CRAFT IT." },
    check = function(G) return G.owned("stone_furnace") >= 1 end,
    done = { "[happy] TA-DA! A FURNACE KIT." } },

  { id = "place_furnace", goal = "PLACE THE FURNACE, SPOUT INTO THE CORE",
    say = { "[directive] KITS WAIT IN THE HOTBAR AT THE BOTTOM. PICK ONE WITH L1 AND R1, THEN PRESS A TO PLACE IT. Y TURNS IT.",
            "[directive] THE GOLD SPOUT IS WHERE A MACHINE'S ITEMS COME OUT. PUT THE FURNACE ON THE OUTLINE WITH ITS SPOUT AGAINST THE CORE." },
    markers = { { kind = "ghost", building = "stone_furnace", x = FURNACE.x, y = FURNACE.y, rot = FURNACE.rot } },
    check = function(G)
      local e = furnace(G)
      return e ~= nil and G.spoutIntoCore(e)
    end },

  { id = "iron", goal = "MINE 20 IRON ORE (HOLD A)",
    say = { "[happy] NOW IT NEEDS SOMETHING TO SMELT. SEE THE PALE BLUE ROCKS TO THE EAST? THAT'S IRON!",
            "[directive] MINE 20 IRON ORE." },
    markers = { { kind = "point", x = 17, y = 6 }, { kind = "point", x = 15, y = 9 } },
    check = function(G) return G.mined("iron_ore") >= 20 end },

  { id = "load", goal = "LOAD THE FURNACE (A ON IT, THEN Y)",
    say = { "[directive] PRESS A ON THE FURNACE. PICK IRON PLATE, THEN PRESS Y TO LOAD IT WITH ORE FROM THE CORE.",
            "[directive] FURNACES BURN COAL FROM THE CORE. WE HAVE A LITTLE." },
    markers = { { kind = "point", x = FURNACE.x + 1, y = FURNACE.y } },
    check = function(G)
      local e = furnace(G)
      return e ~= nil and G.spoutIntoCore(e)        -- (playtest: still pointing into the Core)
        and e.recipe == "iron_plate" and ((e.inbuf and (e.inbuf.iron_ore or 0) > 0) or e.status == "working")
    end },

  { id = "plates", goal = "MAKE 16 IRON PLATES",
    say = { "[directive] THE FURNACE SPITS EACH PLATE STRAIGHT INTO THE CORE. LOAD IT AGAIN WHEN IT RUNS OUT." },
    check = function(G) return G.core("iron_plate") >= 16 end },

  { id = "craft_drill", goal = "CRAFT A BURNER DRILL AND 6 CONVEYOR BELTS",
    say = { "[excited] SIXTEEN PLATES! ENOUGH FOR A BURNER DRILL AND SOME CONVEYOR BELTS.",
            "[directive] OPEN CRAFT (X). A BURNER DRILL COSTS 8 PLATES, A CONVEYOR BELT 1. CRAFT A DRILL AND 6 BELTS." },
    check = function(G) return G.owned("burner_drill") >= 1 and G.owned("conveyor") >= 6 end },

  { id = "place_drill", goal = "PLACE THE DRILL ON THE IRON",
    say = { "[directive] A DRILL MINES THE ORE UNDER IT AND SPITS IT OUT OF ITS SPOUT. PUT IT ON THE OUTLINE, SPOUT TOWARD THE FURNACE." },
    markers = { { kind = "ghost", building = "burner_drill", x = DRILL.x, y = DRILL.y, rot = DRILL.rot } },
    check = function(G)
      local e = drill(G)
      return e ~= nil and G.onOre(e)
    end },

  { id = "belt", goal = "PAINT A BELT FROM THE DRILL TO THE FURNACE'S BACK",
    say = { "[curious] HOW DO WE GET THE ORE FROM THE DRILL TO THE FURNACE?",
            "[directive] CONVEYOR BELTS CARRY ITEMS. PICK THE CONVEYOR, THEN HOLD A AND FLY: YOU PAINT A BELT BEHIND YOU.",
            "[directive] BELTS FACE THE WAY YOU FLY AND TURN CORNERS BY THEMSELVES. A NEW MACHINE NEXT TO A BELT TURNS ITS BACK TO IT ON ITS OWN.",
            "[directive] MACHINES PULL ITEMS IN AT THEIR BACK AND PUSH THEM OUT OF THEIR SPOUT. SO THE BELT MUST END AT THE FURNACE'S BACK." },
    markers = { { kind = "path", tiles = BELT, rot = 3 } },
    check = function(G) return G.sucked("stone_furnace") >= 1 end,
    done = { "[excited] LOOK! THE ORE IS RIDING TO THE FURNACE ALL BY ITSELF!" } },

  { id = "automate", goal = "LET IT MAKE 10 PLATES ON ITS OWN",
    say = { "[directive] THIS IS AUTOMATION: EVERY MACHINE YOU ADD DOES A JOB YOU USED TO DO BY HAND." },
    check = function(G, st)
      st.base = st.base or G.core("iron_plate")
      return G.core("iron_plate") >= st.base + 10
    end,
    done = { "[directive] TWO MORE TOOLS: B REMOVES A BUILDING AND GIVES ITS KIT BACK. L2 TURNS ON A PRECISION CURSOR FOR CAREFUL BUILDING." } },

  -- the last lesson: research (playtest: Level 0 ends by researching its one node, Victory)
  { id = "greenhouse", goal = "PLACE 3 GREENHOUSES, SPOUTS INTO THE CORE",
    say = { "[happy] PLATES, ALL BY THEMSELVES! NOW... I'M A SEED-DRONE. LET'S GROW SOMETHING.",
            "[directive] A GREENHOUSE GROWS PIP SEEDS. EACH COSTS 6 PLATES AND 4 STONE. THE FURNACE KEEPS MAKING PLATES; MINE MORE STONE.",
            "[directive] CRAFT THREE AND PLACE THEM ON THE OUTLINES AROUND THE CORE, SPOUTS AGAINST IT." },
    markers = { { kind = "ghost", building = "greenhouse", x = GREENHOUSES[1].x, y = GREENHOUSES[1].y, rot = GREENHOUSES[1].rot },
                { kind = "ghost", building = "greenhouse", x = GREENHOUSES[2].x, y = GREENHOUSES[2].y, rot = GREENHOUSES[2].rot },
                { kind = "ghost", building = "greenhouse", x = GREENHOUSES[3].x, y = GREENHOUSES[3].y, rot = GREENHOUSES[3].rot } },
    check = function(G) return feedingCore(G) >= 3 end },

  { id = "seeds", goal = "SET THE GREENHOUSES TO PIP SEED (A ON EACH)",
    say = { "[directive] PRESS A ON EACH GREENHOUSE AND PICK PIP SEED. THEY GROW THEM BY THEMSELVES AND SEND THEM INTO THE CORE." },
    check = function(G)
      local n = 0
      for _, e in ipairs(greenhouses(G)) do if e.recipe == "pip_seed" then n = n + 1 end end
      return n >= 3
    end },

  { id = "queue", goal = "QUEUE VICTORY (X, THEN THE RESEARCH TAB)",
    say = { "[curious] WHAT ARE ALL THESE SEEDS FOR?",
            "[directive] RESEARCH. THE CORE STUDIES THINGS TO LEARN NEW ONES.",
            "[directive] PRESS X, THEN L1 OR R1 TO THE RESEARCH TAB. PICK VICTORY AND PRESS A TO QUEUE IT." },
    check = function(G) return G.queued("victory_0") end },

  { id = "research", goal = "RESEARCH VICTORY (30 PIP SEEDS)",
    say = { "[directive] THE CORE SPENDS ONE PIP SEED A SECOND ON WHAT YOU QUEUED, AS FAST AS THEY ARRIVE. VICTORY NEEDS 30.",
            "[directive] THE BAR AT THE TOP RIGHT SHOWS HOW FAR ALONG IT IS." },
    check = function(G) return G.researched("victory_0") end,
    done = { "[excited] WE DID IT! I THINK I'M READY. LET'S GO WAKE THE WORLD!" } },
}

-- One-off reactions to what the player does (each says its piece once).
local reactions = {
  { id = "first_stone", step = "stone",
    when = function(G) return G.mined("stone") >= 1 end,
    say = { "[happy] OOF, HEAVY! NINE MORE." } },
  { id = "wrong_spout", step = "place_furnace",
    when = function(G, st, dt)
      local e = furnace(G)
      if e and not G.spoutIntoCore(e) then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.2
    end,
    say = { "[worried] HMM, ITS SPOUT ISN'T POINTING AT THE CORE.",
            "[directive] B REMOVES A BUILDING AND GIVES ITS KIT BACK. PICK IT UP, PRESS Y TO TURN IT, AND TRY AGAIN." } },
  -- playtest: Y with the cursor on a building turns it, so the furnace can end up
  -- facing away from the Core after it was placed right
  { id = "turned_away", steps = { "iron", "load", "plates", "craft_drill", "place_drill", "belt", "automate" },
    when = function(G, st, dt)
      local e = furnace(G)
      if e and not G.spoutIntoCore(e) then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.0
    end,
    say = { "[worried] UH OH, THE FURNACE TURNED AWAY FROM THE CORE! ITS PLATES WON'T GET IN.",
            "[directive] Y TURNS WHATEVER IS UNDER THE CURSOR. PRESS Y ON THE FURNACE UNTIL ITS GOLD SPOUT TOUCHES THE CORE AGAIN." } },
  { id = "first_plate", step = "plates",
    when = function(G) return G.core("iron_plate") >= 1 end,
    say = { "[worried] THAT SURE WAS TEDIOUS. MAYBE I CAN USE A DRILL AND CONVEYOR BELTS TO AUTOMATE IT." } },
  { id = "out_of_ore", step = "plates",
    when = function(G, st, dt)
      local e = furnace(G)
      local empty = e and (e.inbuf.iron_ore or 0) == 0 and e.status ~= "working"
      if empty then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 2.5
    end,
    say = { "[curious] THE FURNACE IS EMPTY.",
            "[directive] MINE MORE IRON ORE IF THE CORE HAS NONE, THEN PRESS A ON THE FURNACE AND Y TO LOAD IT." } },
  { id = "greenhouse_spout", step = "greenhouse",
    when = function(G, st, dt)
      local wrong = false
      for _, e in ipairs(greenhouses(G)) do if not G.spoutIntoCore(e) then wrong = true end end
      if wrong then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.2
    end,
    say = { "[directive] ITS SPOUT ISN'T AGAINST THE CORE. B PICKS IT UP; Y TURNS IT." } },
  { id = "not_on_ore", step = "place_drill",
    when = function(G)
      local e = drill(G)
      return e ~= nil and not G.onOre(e)
    end,
    say = { "[directive] A DRILL ONLY WORKS ON ORE. B PICKS IT UP AGAIN." } },
  { id = "belt_wrong_end", step = "belt",
    when = function(G, st, dt)
      if G.owned("conveyor") > 0 and G.placedCount("conveyor") >= 4 then st.t = (st.t or 0) + dt end
      return (st.t or 0) > 14
    end,
    say = { "[worried] THE ORE ISN'T GETTING IN...",
            "[directive] THE BELT HAS TO END AT THE FURNACE'S BACK, THE SIDE OPPOSITE ITS SPOUT, POINTING INTO IT." } },
}

local goals = {}
for _, s in ipairs(steps) do goals[#goals + 1] = { id = s.id, text = s.goal, check = "script" } end

return {
  id = 0,
  name = "WAKE UP",
  tutorial = true,
  map = {
    layout = {
      "TT..T...........T.........T.",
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
  startingItems = { coal = 40 },
  dayStart = 30,
  alwaysDay = true,
  researchCap = 0,               -- just Level 0's Victory node, paid in Pip Seeds spent in the Core
  goals = goals,
  goalsShown = 1,                -- the Goals panel shows only the current step
  script = { steps = steps, reactions = reactions },
}
