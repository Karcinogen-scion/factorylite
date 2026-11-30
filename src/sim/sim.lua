--- Fixed-timestep factory simulation (TECH.md §5): machines, then belts, then
-- the Core's hand-craft queue, plus the Blight (src/sim/threats.lua) when it's on. Deterministic: same inputs, same results.

local Factory = require("src.sim.factory")
local Machines = require("src.sim.machines")
local Belts = require("src.sim.belts")
local Threats = require("src.sim.threats")
local Farm = require("src.sim.farm")
local Water = require("src.sim.water")
local Regrow = require("src.sim.regrow")
local Ruins = require("src.sim.ruins")
local Power = require("src.sim.power")

local M = {}

M.DT = 1 / 60

--- Advance by real time `dt` in fixed steps. Returns events and finished kits.
function M.advance(f, dt)
  f.simAcc = (f.simAcc or 0) + math.min(dt, 0.25)
  local events, kits = {}, {}
  while f.simAcc >= M.DT do
    f.simAcc = f.simAcc - M.DT
    Ruins.update(f, M.DT)                          -- restored ruins' rewards
    Power.update(f, M.DT)                          -- D89: share out power before machines run
    Machines.update(f, M.DT, events)
    if f.threats then Threats.update(f.threats, f, M.DT, events) end
    require("src.sim.bees").update(f, M.DT)       -- D92: busy hives pollinate nearby crops
    if f.farm then Farm.update(f, M.DT) end
    Regrow.update(f, M.DT, events)                 -- grass spreading over withered ground (Level 2)
    Water.update(f, M.DT)
    Belts.update(f, M.DT)
    if f.research then                             -- D80/D81: research is spent in the Core, everywhere
      local done = require("src.sim.research").coreTick(f.research, f, M.DT)
      if done then events[#events + 1] = { kind = "research", tech = done } end
    end
    for _, k in ipairs(Factory.update(f, M.DT)) do kits[#kits + 1] = k end
  end
  return events, kits
end

return M
