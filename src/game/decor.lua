--- Decorations (D91): how much a factory counts toward the Decorations points.
-- The same everywhere (D81): each building's `decor` (data/buildings.lua: lamps,
-- Flower Beds, benches, statues, fountains, a little for fences and paths), plus
-- paint: a painted building counts 1 more, a painted belt, fence or path 1/4.
-- Pure Lua.

local Factory = require("src.sim.factory")

local M = {}

M.PAINTED = 1          -- a painted building
M.PAINTED_SMALL = 0.25 -- a painted belt, fence or path (they come in long lines)
local SMALL = { conveyor = true, fence = true, stone_path = true }

function M.count(f)
  local n = 0
  for _, e in pairs(f.entities) do
    local def = Factory.def(e.type)
    n = n + (def.decor or 0)
    if e.ruin then                                 -- D113: a restored Old Fountain counts too
      local d = require("data.ruins")[e.ruin]
      if d and d.decor then n = n + (d.decor[e.stage or 0] or 0) end
    end
    if e.paint then n = n + (SMALL[e.type] and M.PAINTED_SMALL or M.PAINTED) end
  end
  return math.floor(n + 1e-9)
end

return M
