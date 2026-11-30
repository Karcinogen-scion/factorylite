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
  research = "ENDLESS RESEARCH", ruins = "RUINS", clean = "CLEAN FACTORY",
  hold = "HOLD THE LINE", requests = "REQUESTS", decor = "DECORATIONS", greening = "GREENING",
  hearts = "CURE HEARTS",
}
M.HELP = {
  research = "ONCE EVERYTHING IS RESEARCHED: 1 POINT A LEVEL, EACH LEVEL COSTS MORE.",
  ruins = "1 POINT PER RUIN RESTORED, +1 FOR RESTORING THEM ALL.",
  clean = "2 POINTS: NO SMOG FOR 5 MINUTES WHILE 10 MACHINES WORK.",
  hold = "1 POINT: 3 NIGHTS IN A ROW WITHOUT LOSING A BUILDING.",
  requests = "1 POINT EACH: BELT WHAT THE ARCHIVIST ASKS FOR INTO THE CORE.",
  decor = "1 POINT: DECORATE. LAMPS, FLOWER BEDS, BENCHES, STATUES, FOUNTAINS AND PAINT ALL COUNT.",
  greening = "1 POINT EACH AT 50, 150 AND 300 TILES OF WITHERED GROUND REGROWN.",
  hearts = "1 POINT PER HEART: BREW A REMEDY IN A RESTORED APOTHECARY, CARRY IT TO A HEART.",
}
M.GREENING = { 50, 150, 300 }

function M.new(cfg, saved)
  local v = { cfg = cfg or {}, pts = {}, clean = 0, streak = 0, lost = false, req = 1, reqBase = nil, medal = 0 }
  if saved then
    for k, n in pairs(saved.pts or {}) do v.pts[k] = n end
    v.clean, v.streak, v.lost = saved.clean or 0, saved.streak or 0, saved.lost or false
    v.req, v.reqBase, v.medal = saved.req or 1, saved.reqBase, saved.medal or 0
  end
  return v
end

function M.serialize(v)
  local pts = {}
  for k, n in pairs(v.pts) do pts[k] = n end
  return { pts = pts, clean = v.clean, streak = v.streak, lost = v.lost, req = v.req, reqBase = v.reqBase, medal = v.medal }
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

--- The medal the score reaches (0 none, 1 Bronze, 2 Silver, 3 Gold).
function M.medalFor(v, total)
  local t = v.cfg.target or { 5, 8, 11 }
  local m = 0
  for i = 1, 3 do if (total or M.total(v)) >= t[i] then m = i end end
  return m
end

--- Points for the next medal (nil once Gold).
function M.nextTarget(v)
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

--- Blight Hearts cured with a Remedy (D86): one point each.
function M.onHearts(v, n) if n and n > 0 then return gain(v, "hearts", n, n > 1 and "HEARTS CURED" or "A HEART CURED") end end

--- Endless Research: one point per level researched.
function M.onEndless(v) return gain(v, "research", 1, "ENDLESS RESEARCH") end

--- A ruin was restored (`restored` of `total` now).
function M.onRuin(v, restored, total)
  local out = { gain(v, "ruins", 1, "RUIN RESTORED") }
  if restored >= total and total > 0 and not v.allRuins then
    v.allRuins = true
    out[#out + 1] = gain(v, "ruins", 1, "EVERY RUIN RESTORED")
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
  if v.clean >= M.CLEAN_TIME then return gain(v, "clean", 2, "A CLEAN FACTORY") end
  return nil
end

--- Hold the Line: a building was destroyed; a night ended.
function M.onBuildingLost(v) v.lost = true end
function M.onNightfall(v) v.lost = false end
function M.onDaybreak(v)
  if not M.has(v, "hold") or (v.pts.hold or 0) > 0 then return nil end
  if v.lost then v.streak = 0 else v.streak = v.streak + 1 end
  v.lost = false
  if v.streak >= M.HOLD_NIGHTS then return gain(v, "hold", 1, "HELD THE LINE") end
  return nil
end

--- Archivist's Requests: `delivered` = items belted into the Core so far, by id.
function M.currentRequest(v)
  return (v.cfg.requests or {})[v.req]
end

function M.tickRequests(v, delivered)
  local r = M.currentRequest(v)
  if not r or not M.has(v, "requests") then return nil end
  if not v.reqBase then v.reqBase = delivered[r.item] or 0 end
  if (delivered[r.item] or 0) - v.reqBase >= r.n then
    v.req, v.reqBase = v.req + 1, nil
    return gain(v, "requests", 1, "A REQUEST DONE")
  end
  return nil
end

function M.requestProgress(v, delivered)
  local r = M.currentRequest(v)
  if not r then return nil end
  return math.min(r.n, (delivered[r.item] or 0) - (v.reqBase or (delivered[r.item] or 0))), r
end

--- Greening: `regrown` = tiles of withered ground grown back so far.
function M.tickGreening(v, regrown)
  if not M.has(v, "greening") then return nil end
  local tiers = v.cfg.greening or M.GREENING
  local got = v.pts.greening or 0
  if tiers[got + 1] and regrown >= tiers[got + 1] then return gain(v, "greening", 1, "THE LAND GROWS BACK") end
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
  if count >= (v.cfg.decorCount or 12) then return gain(v, "decor", 1, "A LOVELY FACTORY") end
  return nil
end

return M
