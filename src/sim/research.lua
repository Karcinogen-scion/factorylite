--- Research state (GDD §13): what's done, the queue, and seeds put in so far.
-- Pure Lua. Seed Libraries call `startSeed`/`finishSeed` (src/sim/machines.lua);
-- each seed takes M.SEED_TIME seconds to study (LEVEL_01.md: ~1 Pip per 6 s).

local TECH = require("data.research")

local M = {}

M.SEED_TIME = 6.0

--- `cap`: the level's research cap. `saved`: from M.serialize.
-- `opts.noVictory`: no Victory techs at all (Sandbox).
function M.new(cap, saved, opts)
  -- levels: techs researched more than once (stackable upgrades): id -> levels done
  local r = { cap = cap or 1, done = {}, queue = {}, progress = {}, inflight = 0, finished = {}, levels = {},
              noVictory = opts and opts.noVictory or nil }
  for id, t in pairs(TECH) do if t.known then r.done[id] = true end end
  if saved then
    for id in pairs(saved.done or {}) do if TECH[id] then r.done[id] = true end end
    for _, id in ipairs(saved.queue or {}) do if TECH[id] and not r.done[id] then r.queue[#r.queue + 1] = id end end
    for id, n in pairs(saved.levels or {}) do if TECH[id] then r.levels[id] = n end end
    for id, n in pairs(saved.progress or {}) do if TECH[id] then r.progress[id] = n end end
  end
  return r
end

function M.serialize(r)
  local q = {}
  for i, id in ipairs(r.queue) do q[i] = id end
  local done, prog = {}, {}
  for id in pairs(r.done) do done[id] = true end
  for id, n in pairs(r.progress) do prog[id] = n end
  local lv = {}
  for id, n in pairs(r.levels) do lv[id] = n end
  return { done = done, queue = q, progress = prog, levels = lv }
end

function M.def(id) return TECH[id] end

--- Levels of a stackable tech done so far (0 for others).
function M.level(r, id) return r.levels[id] or 0 end

--- How many times `id` sits in the queue.
local function queuedCount(r, id)
  local n = 0
  for _, q in ipairs(r.queue) do if q == id then n = n + 1 end end
  return n
end

--- Seeds for level `k` of `id` (stackable techs double each level).
function M.costAt(id, k)
  local t = TECH[id]
  return math.floor(t.cost * ((t.growth or 2) ^ ((k or 1) - 1)) + 0.5)
end

--- Seeds the tech's next (or current) level costs.
function M.cost(r, id)
  return M.costAt(id, M.level(r, id) + 1)
end

--- Techs shown in this level's tree: everything up to the level's cap (techs
-- beyond it don't show at all, playtest #1). Sorted for a stable order.
function M.visible(r)
  local out = {}
  local allDone = true                            -- Endless Research waits for everything else
  -- Level 0's techs (the tutorial's Victory) only show in Level 0
  local function inLevel(t) return t.level <= r.cap and (t.level > 0 or r.cap == 0) end
  for id, t in pairs(TECH) do
    if inLevel(t) and not t.endless and not t.victory and not r.done[id] then allDone = false end
  end
  for id, t in pairs(TECH) do
    if inLevel(t) and not (t.victory and (t.level ~= r.cap or r.noVictory))
       and not (t.endless and (not r.noVictory or not allDone or t.level ~= r.cap)) then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end

--- Research spent in the Core (D80, D81: in every level): one of the current
-- tech's item a second (faster with a restored Observatory and Research Speed),
-- while the Core holds it. Returns a finished tech id.
M.CORE_RATE = 1.0
function M.coreTick(r, f, dt)
  local id = r.queue[1]
  if not id then r.coreT = 0; return nil end
  local item = TECH[id].seed
  local Factory = require("src.sim.factory")
  if not item or Factory.count(f, item) < 1 then
    r.coreT = 0; r.studying = nil; return nil
  end
  r.studying = item
  r.coreT = (r.coreT or 0) + dt * (r.coreRate or M.CORE_RATE) * (f.libraryMul or 1)
  while r.coreT >= 1 do
    r.coreT = r.coreT - 1
    if not Factory.takeItem(f, item, 1) then r.coreT = 0; return nil end
    local done = M.finishSeed(r)
    if done then return done end
  end
  return nil
end

function M.capped(r, id) return TECH[id].level > r.cap end

local function prereqsDone(r, id)
  for _, n in ipairs(TECH[id].needs or {}) do if not r.done[n] then return false end end
  return true
end

--- "done", "capped", "queued", "available" or "locked" (prerequisites missing).
function M.state(r, id)
  if r.done[id] then return "done" end
  if M.capped(r, id) then return "capped" end
  for _, q in ipairs(r.queue) do if q == id then return "queued" end end
  return prereqsDone(r, id) and "available" or "locked"
end

function M.queuePos(r, id)
  for i, q in ipairs(r.queue) do if q == id then return i end end
  return nil
end

--- Queue `id`, queueing any missing prerequisites first. Returns ok, reason.
function M.enqueue(r, id)
  local t = TECH[id]
  if not t then return false, "Unknown" end
  if r.done[id] then return false, "Already researched" end
  if M.capped(r, id) then return false, "Level " .. t.level end
  if t.victory and r.noVictory then return false, "No Victory in Freeplay" end
  if t.levels then                                -- stackable: queue the next level, up to the last
    if M.level(r, id) + queuedCount(r, id) >= t.levels then return false, "All levels queued" end
  elseif M.queuePos(r, id) then return false, "Already queued" end
  for _, n in ipairs(t.needs or {}) do
    if not r.done[n] and not M.queuePos(r, n) then
      local ok, why = M.enqueue(r, n)
      if not ok then return false, why end
    end
  end
  r.queue[#r.queue + 1] = id
  return true
end

--- Remove `id` from the queue, along with anything queued that needs it.
-- Seeds already put in are kept for later.
function M.dequeue(r, id)
  local pos
  for i = #r.queue, 1, -1 do if r.queue[i] == id then pos = i; break end end   -- the last one queued
  if not pos then return false end
  table.remove(r.queue, pos)
  local again = true
  while again do
    again = false
    for i, q in ipairs(r.queue) do
      for _, n in ipairs(TECH[q].needs or {}) do
        if not r.done[n] and not M.queuePos(r, n) then
          table.remove(r.queue, i); again = true; break
        end
      end
      if again then break end
    end
  end
  return true
end

function M.current(r) return r.queue[1] end

--- Sandbox "All unlocked": every tech up to the cap done, upgrades at their last
-- level (Victory excepted when there's none).
function M.unlockAll(r)
  for id, t in pairs(TECH) do
    if t.level <= r.cap and t.level > 0 and not (t.victory and r.noVictory) then
      r.done[id] = true
      if t.levels then r.levels[id] = t.levels end
    end
  end
  r.queue, r.progress = {}, {}
end

--- Seeds still needed by everything queued.
function M.seedsNeeded(r)
  local n, seen = 0, {}
  for _, id in ipairs(r.queue) do
    seen[id] = (seen[id] or 0) + 1
    local k = M.level(r, id) + seen[id]
    n = n + M.costAt(id, k) - (seen[id] == 1 and (r.progress[id] or 0) or 0)
  end
  return n
end

--- Which seed the current research consumes (nil when nothing is queued).
function M.wantsSeed(r)
  local id = r.queue[1]
  return id and TECH[id].seed or nil
end

--- A library may start studying one seed of `seed` kind? (Doesn't overshoot:
-- seeds already being studied count toward what's needed.)
function M.canStart(r, seed)
  return M.wantsSeed(r) == seed and M.seedsNeeded(r) > r.inflight
end

function M.startSeed(r) r.inflight = r.inflight + 1 end

--- A library finished studying a seed. Returns the tech id it completed, if any.
function M.finishSeed(r)
  r.inflight = math.max(0, r.inflight - 1)
  local id = r.queue[1]
  if not id then return nil end
  r.progress[id] = (r.progress[id] or 0) + 1
  if r.progress[id] >= M.cost(r, id) then
    table.remove(r.queue, 1)
    if TECH[id].levels then                       -- one more level; done once they're all in
      r.levels[id] = M.level(r, id) + 1
      if r.levels[id] >= TECH[id].levels then r.done[id] = true end
    else
      r.done[id] = true
    end
    r.progress[id] = nil
    r.finished[#r.finished + 1] = id
    return id
  end
  return nil
end

--- 0..1 progress of `id`.
function M.fraction(r, id)
  if r.done[id] then return 1 end
  local c = M.cost(r, id)
  return c > 0 and (r.progress[id] or 0) / c or 0
end

--- Buildings unlocked by finished research: building id -> true.
function M.unlocked(r)
  local out = {}
  for id in pairs(r.done) do
    for _, b in ipairs(TECH[id].unlocks or {}) do out[b] = true end
  end
  return out
end

--- Tools unlocked by finished research: tool id -> true.
function M.tools(r)
  local out = {}
  for id in pairs(r.done) do
    for _, t in ipairs(TECH[id].tools or {}) do out[t] = true end
  end
  return out
end

function M.has(r, id) return r.done[id] == true end

--- Has the level's Victory tech been researched?
function M.won(r)
  for id in pairs(r.done) do if TECH[id].victory and TECH[id].level == r.cap then return true end end
  return false
end

--- Stackable upgrades (Level 2): how much faster drills, furnaces, crops and
-- libraries run, from the levels researched (techs with `upgrade = kind`, `per`).
function M.multipliers(r)
  local out = { drill = 1, furnace = 1, grow = 1, library = 1 }
  for id, n in pairs(r.levels) do
    local t = TECH[id]
    if t and t.upgrade then out[t.upgrade] = out[t.upgrade] + (t.per or 0.25) * n end
  end
  return out
end

return M
