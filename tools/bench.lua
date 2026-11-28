--- Simulation benchmark (Stage 9 performance check). Plain LuaJIT:
--   luajit tools/bench.lua
-- Builds a big Level 1 factory on a generated map (many belt lines and burners),
-- adds a Gold wave of Smoglings and times the fixed 60 Hz simulation step.
package.path = "./?.lua;" .. package.path
local Gen = require("src.gen.worldgen")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Belts = require("src.sim.belts")
local Sim = require("src.sim.sim")
local Threats = require("src.sim.threats")
local Enemies = require("src.sim.enemies")
local World = require("src.sim.world")
local level = require("data.levels.level01")

local w = Gen.generate(level, 42)
local f = Factory.new(w, level)
for k in pairs(require("data.buildings")) do f.kits[k] = 999 end
f.items.coal = 1e6
f.threats = Threats.new(f, 3, level.threats, 42)
local open = { unlocked = { bramble_hedge = true, pebble_thrower = true } }

-- 12 long belt lines full of items, plus furnaces and fabricators along them
local belts, machines = 0, 0
for line = 0, 11 do
  local y = 4 + line * 5
  local s = Build.newStroke("conveyor", 1)
  for x = 2, 60 do
    if Build.strokeTo(f, s, x, y).placed > 0 then belts = belts + 1 end
  end
  for x = 4, 56, 4 do
    if Build.place(f, "stone_furnace", x, y + 1, 2, open) then machines = machines + 1 end
  end
end
for _, e in pairs(f.entities) do
  if e.type == "conveyor" then Belts.accept(f, e, "iron_ore", 3, 0) end
end
for _, e in pairs(f.entities) do
  if e.type == "stone_furnace" then e.inbuf = { iron_ore = 2 } end
end
local en = f.threats.enemies
for i = 1, 40 do Enemies.spawn(en, "smogling", (2 + i % 10) * 16, (2 + math.floor(i / 10) * 15) * 16) end

local worst = 0
local function time(steps)
  local t0 = os.clock()
  for _ = 1, steps do
    local s0 = os.clock()
    Sim.advance(f, 1 / 60)
    worst = math.max(worst, os.clock() - s0)
  end
  return (os.clock() - t0) / steps * 1000
end
time(60)                                   -- warm up
worst = 0
local ms = time(600)
print(("%d belts, %d machines, %d creatures: %.3f ms per 60 Hz step on average, worst %.2f ms (desktop)"):format(
  belts, machines, #en.list, ms, worst * 1000))
print(("budget: 16.7 ms a frame; a T618 core is roughly 4-6x slower: ~%.1f ms average, ~%.0f ms worst on the Rotate"):format(
  ms * 5, worst * 1000 * 5))
