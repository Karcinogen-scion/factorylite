--- The questions a level script (Level 0, D79) may ask about the game: `G` in
-- src/game/script.lua and data/levels/level00.lua. Pure Lua, shared by the play
-- state and the tests.
--   s.factory       the factory
--   s.flown()       pixels Sprig has flown
--   s.sucked        machine type -> items its intake has pulled in

local Factory = require("src.sim.factory")
local Machines = require("src.sim.machines")

local M = {}

function M.new(s)
  local function placed(type)
    local out = {}
    for _, e in pairs(s.factory.entities) do if Factory.kind(e) == type then out[#out + 1] = e end end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
  end
  local G = {}
  G.flown = function() return s.flown() end
  G.usedFast = function() return s.usedFast() end   -- R2 turned fast flight on at least once
  G.fastFlown = function() return s.fastFlown and s.fastFlown() or 0 end   -- pixels flown with fast flight on (D107)
  G.mined = function(item) return (s.factory.handMined or {})[item] or 0 end
  G.core = function(item) return Factory.count(s.factory, item) end
  G.placed = placed
  G.placedCount = function(type) return #placed(type) end
  G.owned = function(type)                         -- kits, queued, and placed
    local n = Factory.kitCount(s.factory, type) + #placed(type)
    for _, q in ipairs(s.factory.queue) do if q == type then n = n + 1 end end
    return n
  end
  G.working = function(type)
    for _, e in ipairs(placed(type)) do if e.status == "working" then return true end end
    return false
  end
  G.sucked = function(type) return s.sucked[type] or 0 end
  G.researched = function(id) return s.research ~= nil and s.research.done[id] == true end
  G.queued = function(id)
    if not s.research then return false end
    for _, q in ipairs(s.research.queue) do if q == id then return true end end
    return s.research.done[id] == true
  end
  G.spoutIntoCore = function(e)
    for _, t in ipairs(Machines.edgeTiles(e, e.rot)) do
      local o = Factory.at(s.factory, t[1], t[2])
      if o and o.type == "core" then return true end
    end
    return false
  end
  G.onOre = function(e)
    local _, rate = Machines.drillRate(s.factory, e.x, e.y, e.w, e.h)
    return rate > 0
  end
  return G
end

return M
