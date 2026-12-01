--- Campaign profile: best medal per level and how far the ladder is unlocked (D28).
-- Medal values: 0 none, 1 bronze, 2 silver, 3 gold. Gold implies silver and bronze.

local Storage = require("src.platform.storage")

local M = {}

M.LEVEL_COUNT = 7     -- for now (D41)
M.NONE, M.BRONZE, M.SILVER, M.GOLD = 0, 1, 2, 3
M.NAMES = { [0] = "None", "Bronze", "Silver", "Gold" }

function M.new()
  return { medals = {}, version = 1 }
end

function M.load(fs)
  local p = fs and Storage.load(fs, "profile")
  if type(p) ~= "table" or type(p.medals) ~= "table" then p = M.new() end
  return p
end

function M.save(fs, p)
  if fs then Storage.save(fs, "profile", p) end
end

function M.medal(p, level)
  return p.medals[level] or M.NONE
end

--- Record a finished level at `difficulty` (1..3). Only ever upgrades.
function M.award(p, level, difficulty)
  if difficulty > M.medal(p, level) then p.medals[level] = difficulty end
end

--- The story journal (D92): has the player seen entry `id`?
function M.storySeen(p, id) return (p.story or {})[id] == true end

--- Unlock a journal entry. Returns true if it's new.
function M.unlockStory(p, id)
  p.story = p.story or {}
  if p.story[id] then return false end
  p.story[id] = true
  return true
end

--- D104: every Blight Heart this player has killed, in every run. The story will
-- come back to it, once killing them turns out not to have been the only way.
function M.heartsKilled(p) return p.heartsKilled or 0 end
function M.addHeartsKilled(p, n) p.heartsKilled = M.heartsKilled(p) + (n or 0) end

--- D105: experiment logs recovered from lost Sprig Drones (by log id), in any run.
function M.addLog(p, id) p.logs = p.logs or {}; p.logs[id] = true end
function M.logCount(p) local n = 0; for _ in pairs(p.logs or {}) do n = n + 1 end; return n end

--- Best Victory Point score on a level (D79: medals are a score), 0 if none.
function M.score(p, level)
  return (p.scores or {})[level] or 0
end

--- Record a score; keeps the best.
function M.recordScore(p, level, n)
  p.scores = p.scores or {}
  if n > (p.scores[level] or 0) then p.scores[level] = n end
end

--- Level N is playable once Level N-1 has at least Bronze (Level 1 always).
function M.unlocked(p, level)
  if level <= 1 then return true end
  return M.medal(p, level - 1) >= M.BRONZE
end

--- Count of levels holding at least `medal`.
function M.count(p, medal)
  local n = 0
  for l = 1, M.LEVEL_COUNT do if M.medal(p, l) >= medal then n = n + 1 end end
  return n
end

return M
