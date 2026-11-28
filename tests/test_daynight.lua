local DN = require("src.sim.daynight")
local level = require("data.levels.level01")

local T = {}

T["cycle is 11 minutes"] = function(t)
  t.eq(DN.length(DN.new(0)), 660)
end

T["phases in order"] = function(t)
  local dn = DN.new(0)
  t.eq((DN.phase(dn)), "day")
  dn.t = 425; t.eq((DN.phase(dn)), "dusk")
  dn.t = 460; t.eq((DN.phase(dn)), "night")
  dn.t = 640; t.eq((DN.phase(dn)), "dawn")
  dn.t = 661; t.eq((DN.phase(dn)), "day")
end

T["Level 1: night falls 4.5 minutes in, sunrise by 8 minutes"] = function(t)
  local dn = DN.new(level.dayStart)
  t.eq(DN.untilNight(dn), 270)
  local events = {}
  for _ = 1, 8 * 60 * 10 do
    local e = DN.update(dn, 0.1)
    if e then events[#events + 1] = { e, dn.t - level.dayStart } end
  end
  t.eq(events[1][1], "nightfall"); t.near(events[1][2], 270, 0.11)
  t.eq(events[2][1], "daybreak"); t.near(events[2][2], 450, 0.11)
  t.eq(dn.nights, 1)
end

T["ambient: white by day, dark blue at night, solar follows"] = function(t)
  local dn = DN.new(10)
  local a = DN.ambient(dn)
  t.near(a[1], 1, 1e-9); t.eq(DN.solar(dn), 1); t.near(DN.darkness(dn), 0, 1e-9)
  dn.t = 500
  a = DN.ambient(dn)
  t.ok(a[3] > a[1], "night is blue"); t.eq(DN.solar(dn), 0); t.near(DN.darkness(dn), 1, 1e-9)
end

return T
