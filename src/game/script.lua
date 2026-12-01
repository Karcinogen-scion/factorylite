--- A scripted level (Level 0, D79): steps that run in order, each waiting for
-- something the player does, plus one-off reactions to what they do along the
-- way. Pure Lua; the play state supplies `G`, a table of questions about the game
-- ("how much stone was mined by hand?", "is a drill working?").
--
-- A script (in the level file):
--   steps = { { id, goal = "TEXT FOR THE GOALS PANEL", say = { texts }, check = fn(G, st),
--               markers = { ... } }, ... }
--   reactions = { { id, step = stepId or steps = { ids } (optional), when = fn(G, st, dt), say = { texts } }, ... }
-- `say` texts use the dialogue tags ("[curious] ...", "[directive] ...").
-- `st` is a scratch table per step / reaction (cleared when a step starts).
-- Dialogue is queued: the play state opens the next one whenever none is showing.

local M = {}

M.PAUSE = 1.6      -- D107: seconds between finishing a step and the next step's lines (playtest: too fast)

function M.new(def, saved)
  local sc = { def = def, step = 1, fired = {}, queue = {}, st = {}, rst = {}, started = false, finished = false }
  if saved then
    sc.step = saved.step or 1
    for id in pairs(saved.fired or {}) do sc.fired[id] = true end
    sc.started = true
    sc.finished = sc.step > #def.steps
    local cur = def.steps[sc.step]                 -- coming back: a reminder of what we were doing
    if cur and cur.say then sc.queue[1] = { texts = cur.say } end
  end
  return sc
end

function M.serialize(sc)
  local fired = {}
  for id in pairs(sc.fired) do fired[id] = true end
  return { step = sc.step, fired = fired }
end

function M.current(sc) return sc.def.steps[sc.step] end

local function say(sc, texts, pause)
  if texts and #texts > 0 then sc.queue[#sc.queue + 1] = { texts = texts, pause = pause } end
end

--- Next queued dialogue (a list of texts) or nil. `dt`: time since the last call
-- (a queued line can wait a moment first, so the player sees what they just did).
function M.nextDialogue(sc, dt)
  local q = sc.queue[1]
  if not q then return nil end
  if (q.pause or 0) > 0 then q.pause = q.pause - (dt or 0); return nil end
  table.remove(sc.queue, 1)
  return q.texts
end

--- Advance. Returns the id of a step completed this call (or nil), and true when
-- the whole script just finished.
function M.update(sc, G, dt)
  local steps = sc.def.steps
  if not sc.started then
    sc.started = true
    say(sc, steps[1] and steps[1].say)
  end
  if sc.finished then return nil, false end
  local step = steps[sc.step]
  for _, r in ipairs(sc.def.reactions or {}) do
    local inStep = (not r.step and not r.steps) or r.step == step.id
    for _, id in ipairs(r.steps or {}) do if id == step.id then inStep = true end end
    if not sc.fired[r.id] and inStep then
      sc.rst[r.id] = sc.rst[r.id] or {}
      if r.when(G, sc.rst[r.id], dt) then
        sc.fired[r.id] = true
        say(sc, r.say)
      end
    end
  end
  if #sc.queue > 0 then return nil, false end      -- let her finish talking first
  if step.check(G, sc.st, dt) then
    say(sc, step.done)
    sc.step = sc.step + 1
    sc.st = {}
    local nxt = steps[sc.step]
    if nxt then
      say(sc, nxt.say, M.PAUSE)
    else
      sc.finished = true
      return step.id, true
    end
    return step.id, false
  end
  return nil, false
end

return M
