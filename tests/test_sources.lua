-- The last Victory Point sources (D92): Landmarks, Clean Power, Pollinators, a
-- Rare Visitor; Freeplay's endless Requests (D93); the story journal.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Machines = require("src.sim.machines")
local Farm = require("src.sim.farm")
local Sim = require("src.sim.sim")
local Ruins = require("src.sim.ruins")
local Bees = require("src.sim.bees")
local Victory = require("src.game.victory")

local T = {}

local function setup()
  local w = World.new(40, 30); w.core = { x = 34, y = 24 }
  return Factory.new(w, {})
end

T["a Landmark is a 4x4 ruin: all three stages restore it; it's needed to win, for no points; not counted as a ruin"] = function(t)
  local f = setup()
  local e = Factory.add(f, "landmark", 4, 4, 0)
  e.ruin, e.stage, e.got = "world_tree", 0, {}
  local r = Factory.add(f, "ruin", 20, 4, 0); r.ruin, r.stage, r.got = "observatory", 0, {}
  t.eq(e.size, 4); t.eq(Ruins.restoredAt(e), 3); t.eq(Ruins.restoredAt(r), 2)
  local _, n = Ruins.count(f); t.eq(n, 1, "only the observatory counts as a ruin")
  for _, st in ipairs(Ruins.def(e).stages) do
    for id, k in pairs(st.needs) do Factory.addItem(f, id, k) end
    Ruins.giveFromCore(f, e)
  end
  t.eq(e.stage, 3); t.ok(Ruins.restored(e))
  t.ok(Ruins.accept(f, e, "stone") == false, "takes nothing more")
  local v = Victory.new({ sources = { "landmark" }, target = { 0, 1, 2 } })
  t.eq(Victory.medalFor(v), 0, "not won without it")
  t.eq(Victory.onLandmark(v), nil); t.eq(Victory.total(v), 0)
  t.ok(v.landmarkDone); t.eq(Victory.medalFor(v), 1)
  local old = Victory.new(v.cfg, { pts = { landmark = 2 } })
  t.ok(old.landmarkDone and Victory.total(old) == 0, "an older save: restored, and no points")
end

T["Clean Power: 5 minutes without coal while 6 electric machines work"] = function(t)
  local v = Victory.new({ sources = { "cleanpower" } })
  t.eq(Victory.tickCleanPower(v, 1, 6, 10), nil)       -- (the first tick just remembers)
  for _ = 1, 200 do Victory.tickCleanPower(v, 1, 6, 10) end
  Victory.tickCleanPower(v, 1, 6, 11)                   -- a coal burned: start again
  t.eq(v.cleanPower, 0)
  Victory.tickCleanPower(v, 1, 5, 11)                   -- too few machines
  t.eq(v.cleanPower, 0)
  local got
  for _ = 1, 301 do got = got or Victory.tickCleanPower(v, 1, 6, 11) end
  t.ok(got); t.eq(v.pts.cleanpower, 1)
end

T["a busy Beehive speeds up crops near it; three such hives earn Pollinators"] = function(t)
  local f = setup()
  f.kits = { beehive = 3, flower_bed = 1 }
  f.items.pip_seed = 20
  for y = 5, 6 do for x = 2, 5 do Farm.till(f, x, y); Farm.tile(f, x, y).wet = true; Farm.plant(f, x, y, "pip") end end
  Farm.till(f, 20, 20); Farm.tile(f, 20, 20).wet = true
  Farm.plant(f, 20, 20, "pip")
  local hive = Build.place(f, "beehive", 3, 3, 0)
  Sim.advance(f, 1 / 60)
  t.ok(not hive.busy, "no flowers yet")
  local fb = Build.place(f, "flower_bed", 6, 3, 0)
  Machines.setRecipe(f, fb, "red_flower")
  for _ = 1, 150 do Sim.advance(f, 1 / 60) end
  t.ok(hive.busy); t.eq(hive.farmTiles, 8)
  local near, far = Farm.tile(f, 3, 5).crop.t, Farm.tile(f, 20, 20).crop.t
  t.ok(math.abs(near / far - 1.25) < 0.05, "25% faster: " .. near .. " vs " .. far)
  t.eq(Bees.count(f), 1)
  local v = Victory.new({ sources = { "pollinators" } })
  t.eq(Victory.tickPollinators(v, 2), nil); t.ok(Victory.tickPollinators(v, 3))
end

T["a Rare Visitor comes once the land is lovely, and only once"] = function(t)
  local v = Victory.new({ sources = { "visitor" }, decorCount = 20 })
  t.ok(not Victory.visitorDue(v, 19, 49))
  t.ok(Victory.visitorDue(v, 20, 0)); t.ok(Victory.visitorDue(v, 0, 50))
  v.visitor = { x = 1, y = 1 }
  t.ok(not Victory.visitorDue(v, 30, 60), "already here")
  t.eq(Victory.onVisitor(v).n, 1)
  t.ok(not Victory.visitorDue(v, 30, 60), "found")
  local v2 = Victory.new(v.cfg, Victory.serialize({ pts = {}, clean = 0, streak = 0, lost = false, req = 1, medal = 0,
                                                    cleanPower = 0, visitor = { x = 3, y = 4 } }))
  t.eq(v2.visitor.x, 3, "a visitor waiting survives a save")
end

T["Freeplay: a score with no medals, and endless Requests for things you've made"] = function(t)
  local v = Victory.new({ scoreOnly = true, endlessRequests = true, sources = { "requests" } })
  t.eq(Victory.medalFor(v, 99), 0); t.eq(Victory.nextTarget(v), nil)
  local delivered = {}
  t.eq(Victory.tickRequests(v, delivered), nil); t.eq(Victory.currentRequest(v), nil, "nothing made yet")
  delivered.coal, delivered.iron_plate = 50, 5
  Victory.tickRequests(v, delivered)
  local r = Victory.currentRequest(v)
  t.eq(r.item, "iron_plate", "not coal"); t.eq(r.n, 30)
  Victory.acceptRequest(v, delivered)
  delivered.iron_plate = 35
  t.ok(Victory.tickRequests(v, delivered))
  Victory.tickRequests(v, delivered)
  t.eq(Victory.currentRequest(v).n, 40, "a little more each time")
end

T["the story journal: every entry has a title and lines; speakers come from the tags"] = function(t)
  local Journal = require("src.ui.journal")
  local ids = {}
  for _, e in ipairs(require("data.story")) do
    t.ok(e.title and #e.lines > 0, e.id); t.ok(not ids[e.id], "unique"); ids[e.id] = true
  end
  t.ok(ids.level_1 and ids.page_planting_tag and ids.page_recipe)
  t.eq(Journal.speaker("[archivist] Hello"), "Archivist")
  local who, text, isPage = Journal.speaker("[page:14 March 2131] Third trial.")
  t.eq(who, "14 March 2131"); t.eq(text, "Third trial."); t.ok(isPage)
  t.eq(Journal.speaker("[excited] Hi!"), "Sprig")
  local Profile = require("src.app.profile")
  local p = Profile.new()
  t.ok(Profile.unlockStory(p, "level_1")); t.ok(not Profile.unlockStory(p, "level_1")); t.ok(Profile.storySeen(p, "level_1"))
end

T["Freeplay has every Level 1-2 source as a score, ruins by option, the World Tree, and weather options"] = function(t)
  local SB = require("data.levels.sandbox")
  local Gen = require("src.gen.worldgen")
  local o = SB.defaults()
  t.eq(o.ruins, 2); t.eq(o.weather, 2)
  local L = SB.level(o)
  t.ok(L.victory.scoreOnly and L.victory.endlessRequests)
  local have = {}
  for _, s in ipairs(L.victory.sources) do have[s] = true end
  for _, s in ipairs(require("data.levels.level02").victory.sources) do t.ok(have[s], "Freeplay has " .. s) end
  for _, s in ipairs(require("data.levels.level01").victory.sources) do t.ok(have[s], "Freeplay has " .. s) end
  t.eq(#L.map.ruins, 6, "one of each ruin and the World Tree")
  o.ruins = 3; t.eq(#SB.level(o).map.ruins, 11)
  o.ruins = 1; t.eq(#SB.level(o).map.ruins, 1, "just the World Tree")
  o.weather = 1; t.eq(SB.level(o).weather, "off")
  o.ruins, o.weather = 2, 3
  for _, size in ipairs({ 64, 96 }) do
    o.size = size
    local w = Gen.generate(SB.level(o), 7)
    local kinds = {}
    for _, r in ipairs(w.ruins) do kinds[r.kind] = true end
    t.ok(kinds.water_wheel and kinds.world_tree, "size " .. size)
  end
  local W = require("src.sim.weather")
  local calm, stormy = W.new(4), W.new(4, nil, { stormy = true })
  W.extend(calm, 20000); W.extend(stormy, 20000)
  local function storms(w) local n = 0; for _, s in ipairs(w.spells) do if s.kind == "storm" then n = n + 1 end end; return n end
  t.ok(storms(stormy) > storms(calm) * 1.5, "stormy has more storms")
end

T["journal pages (D103): every place in Levels 1-2 gives a page; no names; dated in order"] = function(t)
  local J = require("data.journal")
  local L1, L2 = require("data.levels.level01"), require("data.levels.level02")
  for n, L in ipairs({ L1, L2 }) do
    for _, r in ipairs(L.map.ruins) do
      local id, page = J.pageFor(n, r.kind)
      t.ok(page ~= nil, ("Level %d: %s gives a page"):format(n, r.kind))
    end
  end
  for id, p in pairs(J.pages) do
    t.ok(p.date:match("^%d%d%d%d%-%d%d%-%d%d$"), id .. ": a sortable date")
    local hasPage, scanned = false, false
    for _, l in ipairs(p.lines) do
      if l:match("^%[page:") then hasPage = true end
      if l:match("^%[directive%] Document scanned") then scanned = true end
    end
    t.ok(hasPage and scanned, id .. ": scanned by the Directive, then the page")
  end
  local Dialogue = require("src.ui.dialogue")
  local d = Dialogue.new({ "[page:14 March 2131] Third trial today." })
  local font = { getWidth = function(_, s) return #s * 5 end }
  Dialogue.update(d, { pressed = function() return false end }, 0, font, 180)
  t.eq(d.pages[1].face, "page"); t.eq(d.pages[1].label, "14 March 2131")
end

T["D104: Hearts are killed; Sprig is never excited about it; the count is remembered"] = function(t)
  local function check(lines, where)
    for _, l in ipairs(lines) do
      local tag = l:match("^%[(%a+)")
      local happy = tag == nil or tag:lower() == "excited" or tag:lower() == "happy" or tag:lower() == "proud"
      t.ok(not (happy and l:lower():find("kill")), where .. ": " .. l)
    end
  end
  for id, p in pairs(require("data.journal").pages) do check(p.lines, id) end
  for id, lines in pairs(require("data.dialogue")) do if type(lines) == "table" then check(lines, id) end end
  for _, L in ipairs({ require("data.levels.level01"), require("data.levels.level02") }) do
    check(L.opening, "opening")
    for _, g in ipairs(L.goals or {}) do check(g.tip or {}, g.id) end
  end
  local Profile = require("src.app.profile")
  local p = Profile.new()
  t.eq(Profile.heartsKilled(p), 0)
  Profile.addHeartsKilled(p, 2); Profile.addHeartsKilled(p, 1)
  t.eq(Profile.heartsKilled(p), 3)
end

T["D105: lost Sprig Drones' logs; the Archivist always says Sprig Drone"] = function(t)
  local J = require("data.journal")
  local L2 = require("data.levels.level02")
  t.ok(L2.map.corpses and #L2.map.corpses >= 1, "Level 2 has a lost Sprig Drone")
  for _, c in ipairs(L2.map.corpses) do
    local log = J.logs[c.log]
    t.ok(log ~= nil, "its log exists: " .. c.log)
    local hasLog = false
    for _, l in ipairs(log.lines) do if l:match("^%[log:") then hasLog = true end end
    t.ok(hasLog and log.date:match("^%d%d%d%d%-%d%d%-%d%d$"), "dated, on the log screen")
  end
  local ids = {}
  for _, e in ipairs(require("data.story")) do ids[e.id] = true end
  t.ok(ids.log_drowned, "logs are in the Story Journal")
  -- every Archivist line that names her says "Sprig Drone"
  local function check(lines, where)
    for _, l in ipairs(lines) do
      if l:match("^%[archivist%]") and l:find("Sprig") then
        t.ok(not l:gsub("Sprig Drone", ""):find("Sprig"), where .. ": " .. l)
      end
    end
  end
  for id, p in pairs(J.pages) do check(p.lines, id) end
  for id, p in pairs(J.logs) do check(p.lines, id) end
  for id, lines in pairs(require("data.dialogue")) do if type(lines) == "table" then check(lines, id) end end
  for _, L in ipairs({ require("data.levels.level01"), L2 }) do check(L.opening, "opening") end
  local Profile = require("src.app.profile")
  local p = Profile.new()
  Profile.addLog(p, "drowned"); Profile.addLog(p, "drowned")
  t.eq(Profile.logCount(p), 1, "each log counts once")
end

return T
