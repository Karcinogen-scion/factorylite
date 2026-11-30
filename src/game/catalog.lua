--- What a level offers (D81), worked out from shared data only:
--   buildings: data/catalog.lua, up to the level's research cap
--   ores you can mine: iron, coal and stone always; others once research unlocks
--     a use for them (copper with Copper and Gears, salt rock with Salting)
-- Pure Lua.

local CATALOG = require("data.catalog")

local M = {}

M.ORDER = {}
M.LEVEL = {}
for i, b in ipairs(CATALOG) do M.ORDER[i] = b.id; M.LEVEL[b.id] = b.level end

--- Building ids a level with research cap `cap` offers, in menu order.
function M.buildings(cap)
  local out = {}
  for _, b in ipairs(CATALOG) do if b.level <= (cap or 0) then out[#out + 1] = b.id end end
  return out
end

--- The buildings a level offers (`level.researchCap`).
function M.forLevel(level) return M.buildings(level and level.researchCap or 0) end

-- ore code -> the unlock that makes it worth mining (nil: always)
M.ORE_UNLOCK = { [4] = "copper_plate", [5] = "salt" }

--- Set of ore codes you can mine with these unlocks.
function M.minable(unlocked)
  local out = { [1] = true, [2] = true, [3] = true }
  for o, key in pairs(M.ORE_UNLOCK) do if unlocked and unlocked[key] then out[o] = true end end
  return out
end

return M
