--- Everything the Blight does, in one place (GDD §6, D2): smog, Creeping,
-- angry Hearts, creatures, defenses and Gold's night waves. Runs inside the
-- fixed factory step (src/sim/sim.lua) when f.threats is set. Pure Lua.
--   mode 1 Bronze: Peaceful (smog drifts, nothing else)
--   mode 2 Silver: Creeping (the Blight grows toward smog; angry Hearts attack polluters)
--   mode 3 Gold:   Creeping + Night Waves

local Smog = require("src.sim.smog")
local Blight = require("src.sim.blight")
local Enemies = require("src.sim.enemies")

local M = {}

function M.new(f, mode, cfg, seed, saved)
  saved = saved or {}
  local th = {
    mode = mode or 1, cfg = cfg or {},
    smog = Smog.new(f.world, saved.smog),
    blight = Blight.new(f.world, mode, cfg, seed, saved.blight),
    enemies = Enemies.new((seed or 1) + 7, saved.enemies),
    wave = saved.wave or 0,
  }
  th.enemies.strength = th.cfg.strength            -- Sandbox's Enemy Strength (hp and bite)
  return th
end

function M.serialize(th, world)
  return { smog = Smog.serialize(th.smog), blight = Blight.serialize(th.blight, world),
           enemies = Enemies.serialize(th.enemies), wave = th.wave }
end

function M.update(th, f, dt, events)
  Blight.decay(th.blight, f.world, dt, events)     -- cut-off Blight dies back, in every mode (D68)
  if Smog.update(th.smog, f, dt) then
    local before = #events
    Blight.update(th.blight, f.world, f, th.smog, events)
    for i = before + 1, #events do
      local ev = events[i]
      if ev.kind == "attack" then Enemies.sendFrom(th.enemies, ev.heart, ev.n) end
    end
  end
  Enemies.update(th.enemies, f, dt, events)
end

--- Night `n` has fallen. In Gold, the Hearts send a wave; returns its size.
function M.nightfall(th, n)
  if th.mode < Blight.WAVES then return 0 end
  th.wave = n
  return Enemies.nightWave(th.enemies, th.blight.hearts, n, th.cfg)
end

return M
