-- Electricity (D89): power only travels along Power Poles; Wind Turbines follow
-- the wind; Batteries store what's spare; electric machines burn no coal.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Sim = require("src.sim.sim")
local Power = require("src.sim.power")

local T = {}

local mined = 0
-- run, taking what the drills make (nothing to spit onto here)
local function run(f, seconds)
  for _ = 1, math.floor(seconds * 60) do
    Sim.advance(f, 1 / 60)
    for _, e in pairs(f.entities) do
      if e.type == "electric_drill" and e.outbuf then
        for id, n in pairs(e.outbuf) do mined = mined + n; e.outbuf[id] = 0 end
      end
    end
  end
end

-- 50x30 grass; iron ore at (4..5, 4..5); Core far away
local function setup(kits)
  local w = World.new(50, 30)
  w.core = { x = 44, y = 24 }
  for y = 4, 5 do for x = 4, 5 do World.setOre(w, x, y, 1) end end
  local f = Factory.new(w, { startingItems = { coal = 100 } })
  f.classic = true                                      -- (the old drill speed: this tests power)
  f.kits = kits or { power_pole = 4, electric_drill = 1, wind_turbine = 2, battery = 1 }
  return f
end

local function wheel(f, x, y)
  local e = Factory.add(f, "ruin", x, y, 0)
  e.ruin, e.stage, e.got = "water_wheel", 2, {}
  return e
end

T["an Electric Drill needs a pole link to a generator; then it mines with no coal or smog"] = function(t)
  local f = setup()
  mined = 0
  local d = Build.place(f, "electric_drill", 4, 4, 1)
  t.ok(d, "placed on ore")
  wheel(f, 20, 4)                                       -- 15 tiles away
  run(f, 2)
  t.eq(d.status, "nopower", "not linked: no radius from the wheel")
  Build.place(f, "power_pole", 7, 5, 0)                 -- touches the drill (within 2)
  Build.place(f, "power_pole", 13, 5, 0)                -- 6 tiles on
  run(f, 2)
  t.eq(d.status, "nopower", "the chain doesn't reach the wheel yet")
  Build.place(f, "power_pole", 18, 5, 0)                -- 5 on, and within 2 of the wheel at x=20
  local coal, smog = Factory.count(f, "coal"), f.smog
  run(f, 6)
  t.eq(d.status, "working")
  t.ok(mined > 0, "mines")
  t.eq(Factory.count(f, "coal"), coal, "no coal"); t.eq(f.smog, smog, "no smog")
  local net = Power.netOf(f, d)
  t.eq(net.supply, 6); t.eq(net.demand, 2); t.eq(net.ratio, 1)
end

T["Wind Turbines follow the wind; a short network runs slower"] = function(t)
  local f = setup()
  local d = Build.place(f, "electric_drill", 4, 4, 1)
  Build.place(f, "power_pole", 7, 5, 0)
  local wt = Build.place(f, "wind_turbine", 8, 7, 0)
  t.ok(wt)
  f.wind = 1
  run(f, 1)
  t.eq(Power.netOf(f, d).supply, 3); t.eq(d.powerRatio, 1)
  f.wind = 0.5                                          -- 1.5 power for a drill that wants 2
  run(f, 1)
  t.ok(math.abs(d.powerRatio - 0.75) < 1e-6, "runs at 75%")
  t.eq(d.status, "working")
end

T["Batteries store spare power and cover a calm spell"] = function(t)
  local f = setup()
  local d = Build.place(f, "electric_drill", 4, 4, 1)
  Build.place(f, "power_pole", 7, 5, 0)
  Build.place(f, "wind_turbine", 8, 7, 0)
  local b = Build.place(f, "battery", 8, 2, 0)
  f.wind = 1
  run(f, 10)                                            -- 1 spare a second
  t.ok(b.charge > 8 and b.charge < 11, "charged ~10")
  f.wind = 0
  run(f, 3)
  t.eq(d.powerRatio, 1, "the battery covers it")
  t.ok(b.charge < 6)
  run(f, 5)
  t.eq(d.status, "nopower", "until it's empty")
end

T["burner machines ignore power: they still burn coal"] = function(t)
  local f = setup({ power_pole = 1, stone_furnace = 1 })
  wheel(f, 20, 4)
  Build.place(f, "power_pole", 18, 8, 0)
  local fu = Build.place(f, "stone_furnace", 17, 9, 1)
  require("src.sim.machines").setRecipe(f, fu, "iron_plate")
  Factory.addItem(f, "iron_ore", 10); require("src.sim.machines").loadFromCore(f, fu)
  local coal = Factory.count(f, "coal")
  run(f, 3)
  t.ok(Factory.count(f, "coal") < coal, "burns coal")
end

return T
