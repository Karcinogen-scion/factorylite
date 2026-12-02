-- Playtest #7 (D107): stone drills, hedges that heal by day.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Machines = require("src.sim.machines")
local Enemies = require("src.sim.enemies")

local T = {}

T["a drill on scattered stone runs at full speed (no coverage penalty)"] = function(t)
  local w = World.new(20, 20)
  World.setOre(w, 3, 3, World.STONE)                 -- one boulder under a 2x2 drill
  local f = Factory.new(w, { startingItems = {} })
  local item, rate = Machines.drillRate(f, 2, 2, 2)
  t.eq(item, "stone"); t.near(rate, 4 * 0.25 * World.RICH_START, 1e-9)   -- (fresh ore: 1.25, D112)
  World.setOre(w, 8, 8, World.IRON)                  -- iron keeps the penalty (D69)
  local _, irate = Machines.drillRate(f, 7, 7, 2)
  t.near(irate, 0.25 * World.RICH_START, 1e-9)
end

T["Bramble Hedges have 50% more health and heal by day, not at night"] = function(t)
  t.eq(require("data.buildings").bramble_hedge.hp, 36)
  local w = World.new(20, 20)
  local f = Factory.new(w, { startingItems = {} })
  local e = Factory.add(f, "bramble_hedge", 4, 4, 0)
  e.hp = 10
  f.dark = 1
  local en = Enemies.new(1)
  for _ = 1, 60 do Enemies.update(en, f, 1 / 60, {}) end
  t.eq(e.hp, 10, "no healing at night")
  f.dark = 0
  for _ = 1, 60 * 10 do Enemies.update(en, f, 1 / 60, {}) end
  t.ok(e.hp and e.hp > 14, "heals by day")
  for _ = 1, 60 * 120 do Enemies.update(en, f, 1 / 60, {}) end
  t.eq(e.hp, nil, "back to full")
end

return T
