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
  { id = "fly", goal = "Fly around (D-pad)",
    say = { "[excited] Hello? Is this thing on? Oh! Hi! I'm Sprig, a little seed-drone.",
            "[curious] I just woke up. Let's see if my propellers still work...",
            "[directive] Move: D-pad. Fast flight on and off: R2." },
    check = function(G) return G.flown() >= 220 end,
    done = { "[excited] Wheee! I remember how to fly!" } },

  { id = "stone", goal = "Mine 10 stone (hold A on a boulder)",
    say = { "[curious] The big glass dome is our Core. And those tan boulders... I bet we could build something with them.",
            "[directive] Hold A on a boulder to mine it. What you mine goes straight into the Core. The top bar shows what's in the Core." },
    markers = { { kind = "point", x = 4, y = 4 }, { kind = "point", x = 6, y = 5 }, { kind = "point", x = 3, y = 7 } },
    check = function(G) return G.mined("stone") >= 10 end },

  { id = "craft_furnace", goal = "Craft a Stone Furnace (X, then Y)",
    say = { "[excited] Ten stones! That's enough for a furnace.",
            "[directive] Press X to open the menu. On the Craft tab, pick the Stone Furnace and press Y to craft it." },
    check = function(G) return G.owned("stone_furnace") >= 1 end,
    done = { "[happy] Ta-da! A furnace kit." } },

  { id = "place_furnace", goal = "Place the furnace, spout into the Core",
    say = { "[directive] Kits wait in the hotbar at the bottom. Pick one with L1 and R1, then press A to place it. Y turns it.",
            "[directive] The gold spout is where a machine's items come out. Put the furnace on the outline with its spout against the Core." },
    markers = { { kind = "ghost", building = "stone_furnace", x = FURNACE.x, y = FURNACE.y, rot = FURNACE.rot } },
    check = function(G)
      local e = furnace(G)
      return e ~= nil and G.spoutIntoCore(e)
    end },

  { id = "iron", goal = "Mine 20 iron ore (hold A)",
    say = { "[happy] Now it needs something to smelt. See the pale blue rocks to the east? That's iron!",
            "[directive] Mine 20 iron ore." },
    markers = { { kind = "point", x = 17, y = 6 }, { kind = "point", x = 15, y = 9 } },
    check = function(G) return G.mined("iron_ore") >= 20 end },

  { id = "load", goal = "Load the furnace (A on it, then Y)",
    say = { "[directive] Press A on the furnace. Pick iron plate, then press Y to load it with ore from the Core.",
            "[directive] Furnaces burn coal from the Core. We have a little." },
    markers = { { kind = "point", x = FURNACE.x + 1, y = FURNACE.y } },
    check = function(G)
      local e = furnace(G)
      return e ~= nil and G.spoutIntoCore(e)        -- (playtest: still pointing into the Core)
        and e.recipe == "iron_plate" and ((e.inbuf and (e.inbuf.iron_ore or 0) > 0) or e.status == "working")
    end },

  { id = "plates", goal = "Make 16 iron plates",
    say = { "[directive] The furnace spits each plate straight into the Core. Load it again when it runs out." },
    check = function(G) return G.core("iron_plate") >= 16 end },

  { id = "craft_drill", goal = "Craft a Burner Drill and 6 conveyor belts",
    say = { "[excited] Sixteen plates! Enough for a Burner Drill and some conveyor belts.",
            "[directive] Open craft (X). A Burner Drill costs 8 plates, a conveyor belt 1. Craft a drill and 6 belts." },
    check = function(G) return G.owned("burner_drill") >= 1 and G.owned("conveyor") >= 6 end },

  { id = "place_drill", goal = "Place the drill on the iron",
    say = { "[directive] A drill mines the ore under it and spits it out of its spout. Put it on the outline, spout toward the furnace." },
    markers = { { kind = "ghost", building = "burner_drill", x = DRILL.x, y = DRILL.y, rot = DRILL.rot } },
    check = function(G)
      local e = drill(G)
      return e ~= nil and G.onOre(e)
    end },

  { id = "belt", goal = "Paint a belt from the drill to the furnace's back",
    say = { "[curious] How do we get the ore from the drill to the furnace?",
            "[directive] Conveyor belts carry items. Pick the conveyor, then hold A and fly: you paint a belt behind you.",
            "[directive] Belts face the way you fly and turn corners by themselves. A new machine next to a belt turns its back to it on its own.",
            "[directive] Machines pull items in at their back and push them out of their spout. So the belt must end at the furnace's back." },
    markers = { { kind = "path", tiles = BELT, rot = 3 } },
    check = function(G) return G.sucked("stone_furnace") >= 1 end,
    done = { "[excited] Look! The ore is riding to the furnace all by itself!" } },

  { id = "automate", goal = "Let it make 10 plates on its own",
    say = { "[directive] This is automation: every machine you add does a job you used to do by hand." },
    check = function(G, st)
      st.base = st.base or G.core("iron_plate")
      return G.core("iron_plate") >= st.base + 10
    end,
    done = { "[directive] Two more tools: B removes a building and gives its kit back. L2 turns on a precision cursor for careful building." } },

  -- the last lesson: research (playtest: Level 0 ends by researching its one node, Victory)
  { id = "greenhouse", goal = "Place 3 Greenhouses, spouts into the Core",
    say = { "[happy] Plates, all by themselves! Now... I'm a seed-drone. Let's grow something.",
            "[directive] A Greenhouse grows Pip Seeds. Each costs 6 plates and 4 stone. The furnace keeps making plates; mine more stone.",
            "[directive] Craft three and place them on the outlines around the Core, spouts against it." },
    markers = { { kind = "ghost", building = "greenhouse", x = GREENHOUSES[1].x, y = GREENHOUSES[1].y, rot = GREENHOUSES[1].rot },
                { kind = "ghost", building = "greenhouse", x = GREENHOUSES[2].x, y = GREENHOUSES[2].y, rot = GREENHOUSES[2].rot },
                { kind = "ghost", building = "greenhouse", x = GREENHOUSES[3].x, y = GREENHOUSES[3].y, rot = GREENHOUSES[3].rot } },
    check = function(G) return feedingCore(G) >= 3 end },

  { id = "seeds", goal = "Set the Greenhouses to Pip Seed (A on each)",
    say = { "[directive] Press A on each Greenhouse and pick Pip Seed. They grow them by themselves and send them into the Core." },
    check = function(G)
      local n = 0
      for _, e in ipairs(greenhouses(G)) do if e.recipe == "pip_seed" then n = n + 1 end end
      return n >= 3
    end },

  { id = "queue", goal = "Queue victory (X, then the Research tab)",
    say = { "[curious] What are all these seeds for?",
            "[directive] Research. The Core studies things to learn new ones.",
            "[directive] Press X, then L1 or R1 to the Research tab. Pick victory and press A to queue it." },
    check = function(G) return G.queued("victory_0") end },

  { id = "research", goal = "Research victory (30 Pip Seeds)",
    say = { "[directive] The Core spends one Pip Seed a second on what you queued, as fast as they arrive. Victory needs 30.",
            "[directive] The bar at the top right shows how far along it is." },
    check = function(G) return G.researched("victory_0") end,
    done = { "[excited] We did it! I think I'm ready. Let's go wake the world!" } },
}

-- One-off reactions to what the player does (each says its piece once).
local reactions = {
  { id = "first_stone", step = "stone",
    when = function(G) return G.mined("stone") >= 1 end,
    say = { "[happy] Oof, heavy! Nine more." } },
  { id = "wrong_spout", step = "place_furnace",
    when = function(G, st, dt)
      local e = furnace(G)
      if e and not G.spoutIntoCore(e) then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.2
    end,
    say = { "[worried] Hmm, its spout isn't pointing at the Core.",
            "[directive] B removes a building and gives its kit back. Pick it up, press Y to turn it, and try again." } },
  -- playtest: Y with the cursor on a building turns it, so the furnace can end up
  -- facing away from the Core after it was placed right
  { id = "turned_away", steps = { "iron", "load", "plates", "craft_drill", "place_drill", "belt", "automate" },
    when = function(G, st, dt)
      local e = furnace(G)
      if e and not G.spoutIntoCore(e) then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.0
    end,
    say = { "[worried] Uh oh, the furnace turned away from the Core! Its plates won't get in.",
            "[directive] Y turns whatever is under the cursor. Press Y on the furnace until its Gold spout touches the Core again." } },
  { id = "first_plate", step = "plates",
    when = function(G) return G.core("iron_plate") >= 1 end,
    say = { "[worried] That sure was tedious. Maybe I can use a drill and conveyor belts to automate it." } },
  { id = "out_of_ore", step = "plates",
    when = function(G, st, dt)
      local e = furnace(G)
      local empty = e and (e.inbuf.iron_ore or 0) == 0 and e.status ~= "working"
      if empty then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 2.5
    end,
    say = { "[curious] The furnace is empty.",
            "[directive] Mine more iron ore if the Core has none, then press A on the furnace and Y to load it." } },
  { id = "greenhouse_spout", step = "greenhouse",
    when = function(G, st, dt)
      local wrong = false
      for _, e in ipairs(greenhouses(G)) do if not G.spoutIntoCore(e) then wrong = true end end
      if wrong then st.t = (st.t or 0) + dt else st.t = 0 end
      return st.t > 1.2
    end,
    say = { "[directive] Its spout isn't against the Core. B picks it up; Y turns it." } },
  { id = "not_on_ore", step = "place_drill",
    when = function(G)
      local e = drill(G)
      return e ~= nil and not G.onOre(e)
    end,
    say = { "[directive] A drill only works on ore. B picks it up again." } },
  { id = "belt_wrong_end", step = "belt",
    when = function(G, st, dt)
      if G.owned("conveyor") > 0 and G.placedCount("conveyor") >= 4 then st.t = (st.t or 0) + dt end
      return (st.t or 0) > 14
    end,
    say = { "[worried] The ore isn't getting in...",
            "[directive] The belt has to end at the furnace's back, the side opposite its spout, pointing into it." } },
}

local goals = {}
for _, s in ipairs(steps) do goals[#goals + 1] = { id = s.id, text = s.goal, check = "script" } end

return {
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
  startingItems = { coal = 40 },
  dayStart = 30,
  alwaysDay = true,
  researchCap = 0,               -- just Level 0's Victory node, paid in Pip Seeds spent in the Core
  goals = goals,
  goalsShown = 1,                -- the Goals panel shows only the current step
  script = { steps = steps, reactions = reactions },
}
