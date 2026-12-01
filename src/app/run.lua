--- A campaign run: one playthrough of one level at one difficulty (D2, D23).
-- This is what "Continue" resumes. Saved with crash-safe rotating slots.

local Storage = require("src.platform.storage")

local M = {}

-- D79: renamed and re-defaulted. Playtesting showed today's Gold (Creeping + Night
-- Waves) is the intended way to play, so it's "Standard" and the default; "Wild" is
-- new and harder. `mode` is the threat mode (src/sim/threats.lua); `scale` makes the
-- Blight and Smoglings tougher. (Medals still follow the difficulty until they become
-- a Victory Point score.)
M.DIFFICULTY = {
  { name = "Relaxed", medal = "Bronze", lines = { "Peaceful:", "No attacks" }, mode = 1 },
  { name = "Standard", medal = "Silver", lines = { "Creeping +", "Night waves" }, mode = 3 },
  { name = "Wild", medal = "Gold", lines = { "Tougher", "Smoglings" }, mode = 3,
    scale = { enemies = 1.5, strength = 1.4, spread = 1.5 },
    wave = { add = 0, perNight = 3 } },     -- D107: 3 waves; +3 Smoglings a wave every night
}
M.DEFAULT_DIFFICULTY = 2

--- The threat mode a run plays with (Freeplay keeps its own Peaceful/Creeping/Waves choice).
function M.threatMode(run)
  if run.sandbox then return run.difficulty or 1 end
  local d = M.DIFFICULTY[run.difficulty or M.DEFAULT_DIFFICULTY] or M.DIFFICULTY[M.DEFAULT_DIFFICULTY]
  return d.mode
end

--- The level's threat tuning, made tougher on Wild.
--- The Blight's tuning for a run (D81: one tuning, data/threats.lua, for every level),
-- scaled by the difficulty, or by Freeplay's sliders (`level.threatScale`).
function M.threatConfig(run, level)
  local base = require("data.threats")
  local d = (not run.sandbox) and M.DIFFICULTY[run.difficulty or M.DEFAULT_DIFFICULTY]
  local sc = (level and level.threatScale) or (d and d.scale)
  if not sc then return base end
  local th = {}
  for k, v in pairs(base) do th[k] = v end
  local function n(v, k) return math.max(1, math.floor(v * k + 0.5)) end
  th.creepPerSmog = base.creepPerSmog * sc.spread
  th.anger = base.anger / sc.spread
  if base.attackSize then th.attackSize = { n(base.attackSize[1], sc.enemies), n(base.attackSize[2], sc.enemies) } end
  if base.wave then
    local wv = {}
    for k, v in pairs(base.wave) do wv[k] = v end
    if d and d.wave then                         -- a difficulty's own wave rules (D107)
      for k, v in pairs(d.wave) do wv[k] = v end
    else                                         -- Freeplay's sliders scale them
      wv.base = n(wv.base, sc.enemies)
      wv.perNight = wv.perNight > 0 and n(wv.perNight, sc.enemies) or 0
      wv.add = (wv.add or 0) > 0 and n(wv.add, sc.enemies) or 0
    end
    th.wave = wv
  end
  th.strength = (base.strength or 1) * sc.strength
  return th
end

M.LEVELS = {   -- Story Mode ladder (D41: 7 for now). [0] is the tutorial (D79).
  { name = "First Light", goal = "Earn Victory Points", module = "data.levels.level01" },
  { name = "Copper Creek", goal = "Earn Victory Points", module = "data.levels.level02" },
  { name = "Sunpetal Vale" }, { name = "Misty Fen" },
  { name = "The Rust Fields" }, { name = "Hollow Mesa" }, { name = "The First Tree" },
}
M.LEVELS[0] = { name = "Wake Up", goal = "Learn to fly and build", module = "data.levels.level00", tutorial = true }

--- `sandbox`: the Sandbox options (data/levels/sandbox.lua), for a Sandbox run.
function M.new(level, difficulty, seed, sandbox)
  return {
    version = 1,
    level = level,
    difficulty = difficulty,
    seed = seed,           -- nil until the play state rolls one
    sandbox = sandbox,
    playTime = 0,
    goalsDone = {},
  }
end

function M.load(fs)
  local r = fs and Storage.load(fs, "run")
  if type(r) ~= "table" or r.version ~= 1 then return nil end
  return r
end

--- The level table a run plays: a campaign level's data, or Sandbox built from its options.
function M.levelData(run)
  if run.sandbox then return require("data.levels.sandbox").level(run.sandbox) end
  return require(M.LEVELS[run.level].module)
end

function M.save(fs, run)
  if fs and run then Storage.save(fs, "run", run) end
end

function M.clear(fs)
  if fs then Storage.clear(fs, "run") end
end

--- One-line summary for the Continue button, e.g. "LEVEL 1 - SILVER - NIGHT 2".
function M.describe(run)
  local d = M.DIFFICULTY[run.difficulty] or M.DIFFICULTY[1]
  local nights = run.daynight and run.daynight.nights or 0
  local when = run.won and "Won" or nights > 0 and ("Night " .. nights) or "Day 1"
  if run.level == 0 and not run.sandbox then return "Tutorial - Wake Up" end
  if run.sandbox then
    local SB = require("data.levels.sandbox")
    local n = SB.choice(SB.clean(run.sandbox), "size")
    return ("Freeplay - %sx%s - %s"):format(n, n, when)
  end
  return ("Level %d - %s - %s"):format(run.level, d.name, when)
end

return M
