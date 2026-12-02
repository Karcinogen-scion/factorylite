--- Which ruins a level has (D113, playtest #8). Every level has a World Tree (its
-- Landmark) and its own fixed ruins (its level file's map.ruins); some levels also
-- draw ruins at random (map.randomRuins). The random draw takes from:
--   * ruins whose home level is earlier than this one and that you've beaten, and
--   * pool ruins (the Pump House) from their home level on,
-- never this level's fixed ruins, and never a ruin from a later level (it might
-- need things this level doesn't have). Pure Lua.

local RUINS = require("data.ruins")

local M = {}

--- Kinds the random draw for `levelN` may pick (sorted). `beaten`: level -> true.
function M.candidates(levelN, beaten, fixed)
  local skip = {}
  for _, k in ipairs(fixed or {}) do skip[k] = true end
  local out = {}
  for kind, d in pairs(RUINS) do
    if d.home and not d.landmark and not skip[kind] then
      local ok
      if d.pool then ok = d.home <= levelN
      else ok = d.home < levelN and (beaten or {})[d.home] == true end
      if ok then out[#out + 1] = kind end
    end
  end
  table.sort(out)
  return out
end

--- Draw `n` kinds for `levelN` with `rand()` (0..1).
function M.draw(levelN, beaten, fixed, n, rand)
  local c = M.candidates(levelN, beaten, fixed)
  local out = {}
  for _ = 1, math.min(n or 0, #c) do
    local i = math.floor(rand() * #c) + 1
    out[#out + 1] = table.remove(c, i)
  end
  return out
end

--- The map's ruin list for a level: its fixed entries, plus the drawn kinds placed
-- where their data says, each with its cost scale.
function M.spec(level, drawn)
  local out = {}
  for _, r in ipairs(level.map.ruins or {}) do
    local c = {}
    for k, v in pairs(r) do c[k] = v end
    c.scale = M.scale(r.kind, level.id)
    out[#out + 1] = c
  end
  for _, kind in ipairs(drawn or {}) do
    local d = RUINS[kind]
    out[#out + 1] = { kind = kind, distance = d.place.distance, byWater = d.place.byWater, drawn = true,
                      scale = M.scale(kind, level.id) }
  end
  return out
end

M.SCALE_PER_LEVEL = 0.5
--- How much more a ruin costs in level `levelN` than in its home level.
function M.scale(kind, levelN)
  local d = RUINS[kind]
  if not (d and d.home and levelN) then return 1 end
  return 1 + M.SCALE_PER_LEVEL * math.max(0, levelN - d.home)
end

return M
