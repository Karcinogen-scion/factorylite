--- Day/night clock (D25). Pure Lua.
-- Cycle: day -> dusk -> night -> dawn. Default 7 min / 30 s / 3 min / 30 s.

local M = {}

M.DEFAULTS = { day = 420, dusk = 30, night = 180, dawn = 30 }

-- Ambient light colours (multiplied onto the world).
local DAY = { 1, 1, 1 }
local GOLDEN = { 1.0, 0.93, 0.82 }    -- late afternoon warmth
local DUSK = { 0.95, 0.68, 0.62 }
local NIGHT = { 0.36, 0.42, 0.70 }
local DAWN = { 0.92, 0.74, 0.78 }

local function lerp3(a, b, t)
  return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

function M.new(startOffset, cfg)
  local c = {}
  for k, v in pairs(M.DEFAULTS) do c[k] = v end
  for k, v in pairs(cfg or {}) do c[k] = v end
  return { t = startOffset or 0, cfg = c, nights = 0 }
end

function M.length(dn)
  local c = dn.cfg
  return c.day + c.dusk + c.night + c.dawn
end

--- Advance; returns "nightfall" or "daybreak" on the frame a night starts or ends.
function M.update(dn, dt)
  local before = M.phase(dn)
  dn.t = dn.t + dt
  local after = M.phase(dn)
  if before ~= "night" and after == "night" then
    dn.nights = dn.nights + 1
    return "nightfall"
  elseif before == "night" and after ~= "night" then
    return "daybreak"
  end
end

--- Current phase name and progress through it (0..1).
function M.phase(dn)
  local c = dn.cfg
  local t = dn.t % M.length(dn)
  if t < c.day then return "day", t / c.day end
  t = t - c.day
  if t < c.dusk then return "dusk", t / c.dusk end
  t = t - c.dusk
  if t < c.night then return "night", t / c.night end
  t = t - c.night
  return "dawn", t / c.dawn
end

--- Seconds until the next nightfall (0 while it's night).
function M.untilNight(dn)
  local c = dn.cfg
  local t = dn.t % M.length(dn)
  local nightStart = c.day + c.dusk
  if t >= nightStart and t < nightStart + c.night then return 0 end
  if t < nightStart then return nightStart - t end
  return M.length(dn) - t + nightStart
end

--- Ambient colour {r, g, b} to multiply the world by.
function M.ambient(dn)
  local name, p = M.phase(dn)
  if name == "day" then
    local golden = math.max(0, (p - 0.7) / 0.3)      -- last 30% of the day warms up
    return lerp3(DAY, GOLDEN, golden)
  elseif name == "dusk" then
    if p < 0.5 then return lerp3(GOLDEN, DUSK, p * 2) end
    return lerp3(DUSK, NIGHT, (p - 0.5) * 2)
  elseif name == "night" then
    return { NIGHT[1], NIGHT[2], NIGHT[3] }
  else
    if p < 0.5 then return lerp3(NIGHT, DAWN, p * 2) end
    return lerp3(DAWN, DAY, (p - 0.5) * 2)
  end
end

--- How strongly artificial lights show (0 in daylight, 1 at night).
function M.darkness(dn)
  local a = M.ambient(dn)
  return math.max(0, math.min(1, (1 - (a[1] + a[2] + a[3]) / 3) / (1 - (NIGHT[1] + NIGHT[2] + NIGHT[3]) / 3)))
end

--- Solar panel output factor (0..1).
function M.solar(dn)
  local name, p = M.phase(dn)
  if name == "day" then return 1 end
  if name == "dusk" then return 1 - p end
  if name == "dawn" then return p end
  return 0
end

return M
