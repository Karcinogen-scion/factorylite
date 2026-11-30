--- The Blight's tuning (src/sim/threats.lua), the same in every level (D81). The
-- difficulty (Relaxed / Standard / Wild, src/app/run.lua) and Freeplay's sliders
-- scale it; levels never set their own.
--
-- Calibrated so ~3 burners make it creep ~20 tiles and send about one small attack
-- in 15 min; heavy over-building (10 burners) can bring it to your door.
-- Playtest #3/#4: night waves come 3, 5, 7 ... a night, spread over the 3-minute
-- night; night 1's waves have 6, 7, 8 Smoglings (+1 a wave, +3 every night after).
return {
  creepPerSmog = 0.3,      -- creep per unit of smog the Blight absorbs
  creepGrowth = 0.05,      -- each tile costs this much more creep than the last
  anger = 35,              -- smog a Heart soaks up before it sends Smoglings
  attackCooldown = 50,     -- seconds between one Heart's attacks
  attackSize = { 3, 5 },
  wave = { waves = 3, wavesPerNight = 2, gap = 55, span = 165, base = 6, perNight = 3, perWave = 1, jitter = 1 },
}
