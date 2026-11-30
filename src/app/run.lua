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
  { name = "RELAXED", medal = "BRONZE", lines = { "PEACEFUL:", "NO ATTACKS" }, mode = 1 },
  { name = "STANDARD", medal = "SILVER", lines = { "CREEPING +", "NIGHT WAVES" }, mode = 3 },
  { name = "WILD", medal = "GOLD", lines = { "TOUGHER", "SMOGLINGS" }, mode = 3,
    scale = { enemies = 1.5, strength = 1.4, spread = 1.5 } },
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
    wv.base, wv.perNight, wv.perWave = n(wv.base, sc.enemies), n(wv.perNight, sc.enemies), n(wv.perWave, sc.enemies)
    th.wave = wv
  end
  th.strength = (base.strength or 1) * sc.strength
  return th
end

M.LEVELS = {   -- Story Mode ladder (D41: 7 for now). [0] is the tutorial (D79).
  { name = "FIRST LIGHT", goal = "EARN VICTORY POINTS", module = "data.levels.level01" },
  { name = "COPPER CREEK", goal = "EARN VICTORY POINTS", module = "data.levels.level02" },
  { name = "SUNPETAL VALE" }, { name = "MISTY FEN" },
  { name = "THE RUST FIELDS" }, { name = "HOLLOW MESA" }, { name = "THE FIRST TREE" },
}
M.LEVELS[0] = { name = "WAKE UP", goal = "LEARN TO FLY AND BUILD", module = "data.levels.level00", tutorial = true }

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
  local when = run.won and "WON" or nights > 0 and ("NIGHT " .. nights) or "DAY 1"
  if run.level == 0 and not run.sandbox then return "TUTORIAL - WAKE UP" end
  if run.sandbox then
    local SB = require("data.levels.sandbox")
    local n = SB.choice(SB.clean(run.sandbox), "size")
    return ("FREEPLAY - %sX%s - %s"):format(n, n, when)
  end
  return ("LEVEL %d - %s - %s"):format(run.level, d.name, when)
end

return M
