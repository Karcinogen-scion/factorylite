--- A campaign run: one playthrough of one level at one difficulty (D2, D23).
-- This is what "Continue" resumes. Saved with crash-safe rotating slots.

local Storage = require("src.platform.storage")

local M = {}

M.DIFFICULTY = {
  { medal = "BRONZE", threat = "PEACEFUL" },
  { medal = "SILVER", threat = "CREEPING" },
  { medal = "GOLD", threat = "CREEPING + NIGHT WAVES" },
}

M.LEVELS = {   -- campaign ladder (D41: 7 for now). Only Level 1 is built so far.
  { name = "FIRST LIGHT", goal = "RESEARCH VICTORY", module = "data.levels.level01" },
  { name = "COPPER CREEK", goal = "RESEARCH VICTORY", module = "data.levels.level02" },
  { name = "SUNPETAL VALE" }, { name = "MISTY FEN" },
  { name = "THE RUST FIELDS" }, { name = "HOLLOW MESA" }, { name = "THE FIRST TREE" },
}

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
  if run.sandbox then
    local SB = require("data.levels.sandbox")
    local n = SB.choice(SB.clean(run.sandbox), "size")
    return ("SANDBOX - %sX%s - %s"):format(n, n, when)
  end
  return ("LEVEL %d - %s - %s"):format(run.level, d.medal, when)
end

return M
