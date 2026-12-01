--- The Blight's tuning (src/sim/threats.lua), the same in every level (D81). The
-- difficulty (Relaxed / Standard / Wild, src/app/run.lua) and Freeplay's sliders
-- scale it; levels never set their own.
--
-- Calibrated so ~3 burners make it creep ~20 tiles and send about one small attack
-- in 15 min; heavy over-building (10 burners) can bring it to your door.
-- Playtest #7 (D107): Standard has 3 waves every night, spread over the 3-minute
-- night, 4 Smoglings each, and 2 more a wave every second night (4, 4, 6, 6, 8 ...).
-- Wild (src/app/run.lua) keeps 3 waves but adds 3 a wave every night, and they're tougher.
return {
  creepPerSmog = 0.3,      -- creep per unit of smog the Blight absorbs
  creepGrowth = 0.05,      -- each tile costs this much more creep than the last
  anger = 35,              -- smog a Heart soaks up before it sends Smoglings
  attackCooldown = 50,     -- seconds between one Heart's attacks
  attackSize = { 3, 5 },
  wave = { waves = 3, wavesPerNight = 0, gap = 55, span = 165, base = 4, perNight = 0, perWave = 0, jitter = 0,
           every = 2, add = 2 },
}
