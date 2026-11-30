-- Weather (D90): spells from the seed; rain waters farms; wind drives turbines;
-- storms feed the Blight; a storm is announced first; saves keep the time.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Farm = require("src.sim.farm")
local Weather = require("src.sim.weather")

local T = {}

local function first(w, kind)
  Weather.extend(w, 5000)
  for _, s in ipairs(w.spells) do if s.kind == kind then return s end end
end

T["the same seed gives the same weather; it starts clear; every kind turns up"] = function(t)
  local a, b = Weather.new(5), Weather.new(5)
  t.eq(Weather.kind(a), "clear")
  local f = { }
  for _ = 1, 3000 do Weather.update(a, f, 1); Weather.update(b, f, 1) end
  t.eq(Weather.kind(a), Weather.kind(b))
  for _, k in ipairs(Weather.ORDER) do t.ok(first(a, k), k .. " turns up") end
  for i = 2, #a.spells do t.ok(a.spells[i].kind ~= a.spells[i - 1].kind, "no repeats") end
end

T["rain waters every farm tile; a storm doubles the Blight; wind follows the spell"] = function(t)
  local w = World.new(10, 10); w.core = { x = 6, y = 6 }
  local f = Factory.new(w, {})
  Farm.till(f, 1, 1); Farm.till(f, 2, 1)
  local wx = Weather.new(9)
  local rain = first(wx, "rain")
  wx.time = rain.at + 10
  Weather.update(wx, f, 2.1)
  t.ok(Farm.tile(f, 1, 1).wet and Farm.tile(f, 2, 1).wet, "watered")
  t.eq(f.blightMul, 1)
  local storm = first(wx, "storm")
  wx.time = storm.at + 15
  Weather.update(wx, f, 0.1)
  t.eq(f.blightMul, 2)
  t.ok(f.wind > 1.4, "storms are windy")
  local clear
  for i, s in ipairs(wx.spells) do if i > 1 and s.kind == "clear" then clear = s; break end end
  wx.time = clear.at + 15
  Weather.update(wx, f, 0.1)
  t.ok(f.wind < 0.9, "calm when clear"); t.eq(f.blightMul, 1)
end

T["a storm is announced before it starts, then starts"] = function(t)
  local wx = Weather.new(3)
  local storm = first(wx, "storm")
  wx.time = storm.at - Weather.STORM_WARNING - 1
  local f = {}
  local evs = {}
  for _ = 1, (Weather.STORM_WARNING + 3) * 10 do
    local ev = Weather.update(wx, f, 0.1)
    if ev then evs[#evs + 1] = ev end
  end
  t.eq(evs[1], "storm_soon"); t.eq(evs[2], "storm")
end

T["a saved run keeps its weather"] = function(t)
  local a = Weather.new(11)
  for _ = 1, 900 do Weather.update(a, {}, 1) end
  local b = Weather.new(11, Weather.serialize(a))
  t.eq(Weather.kind(b), Weather.kind(a))
  t.ok(math.abs(Weather.wind(b) - Weather.wind(a)) < 0.05)
end

return T
