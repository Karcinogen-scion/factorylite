--- Weather (D90). Pure Lua, deterministic from the run's seed.
--
-- Spells of weather follow each other: CLEAR, BREEZY, RAIN and STORM, each lasting
-- a minute to a few. What they do, the same in every level (D81):
--   * the wind (f.wind) drives Wind Turbines: calm when clear, strong in a breeze
--     or a storm, and it drifts a little all the time;
--   * rain and storms water every farm tile and every withered tile you've started
--     to prepare (so you water less);
--   * storms feed the Blight: while one rages it creeps and grows angry twice as
--     fast (f.blightMul). A storm is announced STORM_WARNING s before it starts.
-- The tutorial (Level 0) has no weather.

local Rng = require("src.gen.rng")

local M = {}

M.KINDS = {
  clear  = { name = "Clear",  wind = 0.6, weight = 55, len = { 90, 200 } },   -- D107: rain less often
  breezy = { name = "Breezy", wind = 1.5, weight = 25, len = { 60, 150 } },
  rain   = { name = "Rain",   wind = 1.0, weight = 10, len = { 50, 100 }, wet = true },
  storm  = { name = "Storm",  wind = 1.8, weight = 6, len = { 40, 80 }, wet = true, blight = 2.0 },
}
M.ORDER = { "clear", "breezy", "rain", "storm" }
M.STORM_WARNING = 20      -- s of warning before a storm
M.WATER_EVERY = 2.0       -- s between rain's waterings
M.FIRST = 120             -- s of clear weather at the start of a run

M.STORMY = { storm = 3, rain = 1.3 }   -- Freeplay's STORMY weather: weights times these (D93)

local function weight(w, k) return M.KINDS[k].weight * ((w.stormy and M.STORMY[k]) or 1) end

local function pick(w, rng, prev)
  local total = 0
  for _, k in ipairs(M.ORDER) do if k ~= prev then total = total + weight(w, k) end end
  local r = rng:random() * total
  for _, k in ipairs(M.ORDER) do
    if k ~= prev then
      r = r - weight(w, k)
      if r <= 0 then return k end
    end
  end
  return "clear"
end

-- Build the schedule of spells far enough to cover time `upto`.
local function extend(w, upto)
  local last = w.spells[#w.spells]
  while last.at + last.len <= upto + 600 do
    local k = pick(w, w.rng, last.kind)
    local d = M.KINDS[k]
    local spell = { kind = k, at = last.at + last.len, len = d.len[1] + w.rng:random() * (d.len[2] - d.len[1]) }
    w.spells[#w.spells + 1] = spell
    last = spell
  end
end

--- `saved` = { time = s } from serialize (the schedule is rebuilt from the seed).
M.extend = extend

function M.new(seed, saved, opts)
  local w = { rng = Rng.new((seed or 1) * 7919 + 17), time = 0, waterT = 0, spells = {}, stormy = opts and opts.stormy }
  w.spells[1] = { kind = "clear", at = 0, len = M.FIRST }
  extend(w, 0)
  if saved then w.time = saved.time or 0; extend(w, w.time) end
  return w
end

function M.serialize(w) return { time = math.floor(w.time * 10) / 10 } end

--- The spell at time t (and the one after it).
function M.spellAt(w, t)
  t = t or w.time
  for i, s in ipairs(w.spells) do
    if t >= s.at and t < s.at + s.len then return s, w.spells[i + 1] end
  end
  return w.spells[#w.spells], nil
end

function M.kind(w) return (M.spellAt(w)).kind end
function M.def(w) return M.KINDS[M.kind(w)] end

--- Seconds until the next storm starts, if one starts within the warning time.
function M.stormSoon(w)
  local s, nxt = M.spellAt(w)
  if s.kind ~= "storm" and nxt and nxt.kind == "storm" then
    local left = nxt.at - w.time
    if left <= M.STORM_WARNING then return left end
  end
  return nil
end

--- The wind now: the spell's wind, eased across the first 10 s of a spell, with a
-- slow drift on top.
function M.wind(w)
  local s = M.spellAt(w)
  local prev = M.spellAt(w, s.at - 0.01)
  local target = M.KINDS[s.kind].wind
  local from = (prev and prev ~= s) and M.KINDS[prev.kind].wind or target
  local k = math.min(1, (w.time - s.at) / 10)
  local base = from + (target - from) * k
  return math.max(0, base + 0.15 * math.sin(w.time * 0.21) + 0.08 * math.sin(w.time * 0.53 + 1))
end

--- How wet it is now, 0..1 (eased in and out over 6 s), for drawing.
function M.wetness(w)
  local s = M.spellAt(w)
  if not M.KINDS[s.kind].wet then return 0 end
  local a = math.min(1, (w.time - s.at) / 6, (s.at + s.len - w.time) / 6)
  return math.max(0, a) * (s.kind == "storm" and 1 or 0.6)
end

--- Advance; apply the weather to the factory. Returns an event name when a
-- spell starts or a storm is announced ("storm_soon", "storm", "rain", "clear", "breezy").
function M.update(w, f, dt)
  local before = M.spellAt(w)
  local warned = M.stormSoon(w) ~= nil
  w.time = w.time + dt
  extend(w, w.time)
  local s = M.spellAt(w)
  local d = M.KINDS[s.kind]
  f.wind = M.wind(w)
  f.blightMul = d.blight or 1
  if d.wet then
    w.waterT = w.waterT + dt
    if w.waterT >= M.WATER_EVERY then
      w.waterT = 0
      for _, t in pairs(f.farm and f.farm.tiles or {}) do t.wet = true end
      for _, p in pairs(f.regrow and f.regrow.prep or {}) do p.wet = true end
    end
  end
  if s ~= before then return s.kind end
  if not warned and M.stormSoon(w) then return "storm_soon" end
  return nil
end

return M
