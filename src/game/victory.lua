--- Victory Points (D79/D80): a level is won by collecting points, from many
-- sources; no single path is required. Points are never taken away. Medals are a
-- score: reach `target[1]` for Bronze (that wins the level), `[2]` Silver, `[3]` Gold.
-- Pure Lua: the play state reports what happens and asks for the rows to show.
--
-- level.victory = {
--   target = { 5, 8, 11 },
--   sources = { "research", "ruins", "clean", "hold", "requests", "decor" },
--   requests = { { item = "iron_plate", n = 40 }, ... },   -- Archivist's Requests, in order
--   decorCount = 20,      -- decoration value needed (src/game/decor.lua, D91)
-- }

local M = {}

M.CLEAN_TIME = 300      -- s of no smog...
M.CLEAN_MACHINES = 10   -- ...while at least this many machines work
M.HOLD_NIGHTS = 3       -- nights in a row without losing a building

M.NAMES = {
  research = "Endless Research", ruins = "Ruins", clean = "Clean Factory",
  hold = "Hold the Line", requests = "Requests", decor = "Decorations", greening = "Greening",
  hearts = "Kill Hearts", cleanpower = "Clean Power", pollinators = "Pollinators", visitor = "A Rare Visitor",
  landmark = "Landmark",
}
M.HELP = {
  research = "Once everything is researched: 1 point a level, each level costs more.",
  ruins = "1 point per ruin restored, +1 for restoring them all.",
  clean = "2 points: no smog for 5 minutes while 10 machines work.",
  hold = "1 point: 3 nights in a row without losing a building.",
  requests = "1 point each: belt what the Archivist asks for into the Core.",
  decor = "1 point: decorate. Lamps, Flower Beds, Benches, Statues, Fountains and paint all count.",
  greening = "1 point each at 50, 150 and 300 tiles of withered ground regrown.",
  hearts = "1 point per Heart: brew a Remedy in a restored Apothecary, carry it to a Heart.",
  cleanpower = "1 point: burn no coal for 5 minutes while 6 electric machines work.",
  pollinators = "1 point: 3 Beehives, each with a Flower Bed and 8 farm tiles within 3 tiles.",
  visitor = "1 point: decorate or regrow the land, and something rare comes to visit. Find it.",
  landmark = "Needed to win: restore the level's Landmark, all three stages. (No points.)",
}
M.CLEAN_POWER_TIME = 300   -- s without burning coal...
M.CLEAN_POWER_MACHINES = 6 -- ...while at least this many electric machines work
M.POLLINATED_HIVES = 3
M.VISITOR_REGROWN = 50     -- regrown tiles that bring the Rare Visitor (or the decorations target)
M.GREENING = { 50, 150, 300 }

function M.new(cfg, saved)
  local v = { cfg = cfg or {}, pts = {}, clean = 0, cleanPower = 0, streak = 0, lost = false, req = 1, reqBase = nil, medal = 0 }
  if saved then
    v.cleanPower, v.visitor, v.reqItem, v.reqN = saved.cleanPower or 0, saved.visitor, saved.reqItem, saved.reqN
    for k, n in pairs(saved.pts or {}) do v.pts[k] = n end
    v.clean, v.streak, v.lost = saved.clean or 0, saved.streak or 0, saved.lost or false
    v.req, v.reqBase, v.medal = saved.req or 1, saved.reqBase, saved.medal or 0
    v.landmarkDone, v.reqAccepted = saved.landmarkDone, saved.reqAccepted
    if v.pts.landmark then v.landmarkDone, v.pts.landmark = true, nil end   -- (an older save: no points any more)
  end
  return v
end

function M.serialize(v)
  local pts = {}
  for k, n in pairs(v.pts) do pts[k] = n end
  return { pts = pts, clean = v.clean, streak = v.streak, lost = v.lost, req = v.req, reqBase = v.reqBase, medal = v.medal,
           cleanPower = v.cleanPower, visitor = v.visitor, reqItem = v.reqItem, reqN = v.reqN,
           landmarkDone = v.landmarkDone, reqAccepted = v.reqAccepted }
end

function M.has(v, source)
  for _, s in ipairs(v.cfg.sources or {}) do if s == source then return true end end
  return false
end

function M.total(v)
  local n = 0
  for _, p in pairs(v.pts) do n = n + p end
  return n
end

--- D107: a level with a Landmark is only won once it's restored (it gives no points).
function M.needsLandmark(v) return M.has(v, "landmark") and not v.landmarkDone and not v.cfg.scoreOnly end

--- The medal the score reaches (0 none, 1 Bronze, 2 Silver, 3 Gold).
function M.medalFor(v, total)
  if v.cfg.scoreOnly then return 0 end            -- Freeplay: a score, no medals (D93)
  if M.needsLandmark(v) then return 0 end         -- D107: restore the Landmark first
  local t = v.cfg.target or { 5, 8, 11 }
  local m = 0
  for i = 1, 3 do if (total or M.total(v)) >= t[i] then m = i end end
  return m
end

--- Points for the next medal (nil once Gold).
function M.nextTarget(v)
  if v.cfg.scoreOnly then return nil end
  local t = v.cfg.target or { 5, 8, 11 }
  local tot = M.total(v)
  for i = 1, 3 do if tot < t[i] then return t[i], i end end
  return nil
end

-- Award `n` points from `source`. Returns a gain record.
local function gain(v, source, n, why)
  if not M.has(v, source) then return nil end
  v.pts[source] = (v.pts[source] or 0) + n
  return { source = source, n = n, why = why }
end

--- Blight Hearts killed with a Remedy (D86, D104): one point each.
function M.onHearts(v, n) if n and n > 0 then return gain(v, "hearts", n, n > 1 and "Hearts killed" or "A Heart killed") end end

--- Endless Research: one point per level researched.
function M.onEndless(v) return gain(v, "research", 1, "Endless Research") end

--- A ruin was restored (`restored` of `total` now).
function M.onRuin(v, restored, total)
  local out = { gain(v, "ruins", 1, "Ruin restored") }
  if restored >= total and total > 0 and not v.allRuins then
    v.allRuins = true
    out[#out + 1] = gain(v, "ruins", 1, "Every ruin restored")
  end
  return out
end

--- Clean factory: call every frame with the machines working now and the smog total.
function M.tickClean(v, dt, working, smog)
  if not M.has(v, "clean") or (v.pts.clean or 0) > 0 then return nil end
  if working >= M.CLEAN_MACHINES and v.lastSmog and smog <= v.lastSmog + 1e-9 then
    v.clean = v.clean + dt
  else
    v.clean = 0
  end
  v.lastSmog = smog
  if v.clean >= M.CLEAN_TIME then return gain(v, "clean", 2, "A Clean Factory") end
  return nil
end

--- Hold the Line: a building was destroyed; a night ended.
function M.onBuildingLost(v) v.lost = true end
function M.onNightfall(v) v.lost = false end
function M.onDaybreak(v)
  if not M.has(v, "hold") or (v.pts.hold or 0) > 0 then return nil end
  if v.lost then v.streak = 0 else v.streak = v.streak + 1 end
  v.lost = false
  if v.streak >= M.HOLD_NIGHTS then return gain(v, "hold", 1, "Held the line") end
  return nil
end

--- Archivist's Requests: `delivered` = items belted into the Core so far, by id.
function M.currentRequest(v)
  if v.cfg.endlessRequests then                    -- Freeplay (D93): made up as you go
    return v.reqItem and { item = v.reqItem, n = v.reqN } or nil
  end
  return (v.cfg.requests or {})[v.req]
end

-- Freeplay's endless Requests: what's asked for next is something you've already
-- belted into the Core (so it can always be done), a little more each time.
M.REQUEST_SKIP = { coal = true, stone = true, iron_ore = true, copper_ore = true, salt_rock = true }
local function newRequest(v, delivered)
  local pool = {}
  for id, n in pairs(delivered) do if n > 0 and not M.REQUEST_SKIP[id] then pool[#pool + 1] = id end end
  if #pool == 0 then return end
  table.sort(pool)
  v.reqItem = pool[(v.req * 7) % #pool + 1]
  v.reqN = 30 + 10 * (v.req - 1)
  v.reqBase = delivered[v.reqItem] or 0
end

--- D107: a Request only counts once the player has accepted it (Victory Points tab);
-- what's belted into the Core from then on counts. Nothing is ever taken from the Core.
function M.acceptRequest(v, delivered)
  local r = M.currentRequest(v)
  if not r or v.reqAccepted then return false end
  v.reqAccepted, v.reqBase = true, delivered[r.item] or 0
  return true
end

function M.tickRequests(v, delivered)
  if v.cfg.endlessRequests and not v.reqItem and M.has(v, "requests") then newRequest(v, delivered) end
  local r = M.currentRequest(v)
  if not r or not M.has(v, "requests") or not v.reqAccepted then return nil end
  if not v.reqBase then v.reqBase = delivered[r.item] or 0 end
  if (delivered[r.item] or 0) - v.reqBase >= r.n then
    v.req, v.reqBase, v.reqAccepted = v.req + 1, nil, nil
    v.reqItem, v.reqN = nil, nil
    return gain(v, "requests", 1, "A request done")
  end
  return nil
end

function M.requestProgress(v, delivered)
  local r = M.currentRequest(v)
  if not r then return nil end
  if not v.reqAccepted then return 0, r, false end
  return math.min(r.n, (delivered[r.item] or 0) - (v.reqBase or (delivered[r.item] or 0))), r, true
end

--- A Landmark restored (D92, D107): no points; it's what the level asks for.
function M.onLandmark(v)
  if not M.has(v, "landmark") then return nil end
  v.landmarkDone = true
  return nil
end

--- Clean Power (D92): call every tick with the electric machines working and the
-- coal burned so far (a running total).
function M.tickCleanPower(v, dt, electric, coalBurned)
  if not M.has(v, "cleanpower") or (v.pts.cleanpower or 0) > 0 then return nil end
  if electric >= M.CLEAN_POWER_MACHINES and v.lastCoal and coalBurned <= v.lastCoal then
    v.cleanPower = v.cleanPower + dt
  else
    v.cleanPower = 0
  end
  v.lastCoal = coalBurned
  if v.cleanPower >= M.CLEAN_POWER_TIME then return gain(v, "cleanpower", 1, "Clean Power") end
  return nil
end

--- Pollinators (D92): `hives` = Beehives with a Flower Bed and enough farm tiles near.
function M.tickPollinators(v, hives)
  if not M.has(v, "pollinators") or (v.pts.pollinators or 0) > 0 then return nil end
  if hives >= M.POLLINATED_HIVES then return gain(v, "pollinators", 1, "The bees are busy") end
  return nil
end

--- A Rare Visitor (D92): is it time for one to come? (decorations target or regrowth)
function M.visitorDue(v, decor, regrown)
  if not M.has(v, "visitor") or (v.pts.visitor or 0) > 0 or v.visitor then return false end
  return decor >= (v.cfg.decorCount or 20) or regrown >= M.VISITOR_REGROWN
end
function M.onVisitor(v) v.visitor = nil; return gain(v, "visitor", 1, "A Rare Visitor") end

--- Greening: `regrown` = tiles of withered ground grown back so far.
function M.tickGreening(v, regrown)
  if not M.has(v, "greening") then return nil end
  local tiers = v.cfg.greening or M.GREENING
  local got = v.pts.greening or 0
  if tiers[got + 1] and regrown >= tiers[got + 1] then return gain(v, "greening", 1, "The land grows back") end
  return nil
end

--- The next Greening tier (nil when all are done).
function M.nextGreening(v)
  local tiers = v.cfg.greening or M.GREENING
  return tiers[(v.pts.greening or 0) + 1]
end

--- Decorations: how many decorations stand now.
function M.tickDecor(v, count)
  if not M.has(v, "decor") or (v.pts.decor or 0) > 0 then return nil end
  if count >= (v.cfg.decorCount or 12) then return gain(v, "decor", 1, "A lovely factory") end
  return nil
end

return M
