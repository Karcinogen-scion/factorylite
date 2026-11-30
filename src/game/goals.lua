--- Goals panel (GDD §17): up to 3 live hints so you always know what to do
-- after a break. Goals come from the level file; checks are named functions
-- the play state provides. Completed goals tick, linger briefly, then leave.

local M = {}

M.LINGER = 1.6   -- seconds a ticked goal stays visible

--- `max`: how many goals the panel shows at once (default 3; the tutorial shows 1).
function M.new(defs, done, max)
  local g = { defs = defs or {}, done = {}, ticked = {}, max = max or 3 }
  for id in pairs(done or {}) do g.done[id] = true end
  return g
end

--- Mark a goal done (scripted levels tick their own goals).
function M.complete(g, id)
  if g.done[id] then return end
  g.done[id] = true
  g.ticked[id] = M.LINGER
end

--- Count down ticked goals so they leave the panel (scripted levels tick their own
-- goals with M.complete but still need this every frame: playtest, Level 0's
-- finished objectives stayed on screen).
function M.tick(g, dt)
  for id, t in pairs(g.ticked) do
    g.ticked[id] = t - dt
    if g.ticked[id] <= 0 then g.ticked[id] = nil end
  end
end

--- Evaluate unfinished goals. `checks[name](arg)` returns true when met.
-- Returns the ids completed this call.
function M.update(g, dt, checks)
  local newly = {}
  M.tick(g, dt)
  local shown = 0
  for _, def in ipairs(g.defs) do
    if not g.done[def.id] then
      shown = shown + 1
      if shown > 3 then break end            -- only the visible goals are checked
      local check = checks[def.check]
      if check and check(def.arg) then
        g.done[def.id] = true
        g.ticked[def.id] = M.LINGER
        newly[#newly + 1] = def.id
      end
    end
  end
  return newly
end

--- The goals to draw: ticked ones still lingering, then the next unfinished ones (max 3).
function M.visible(g)
  local out = {}
  for _, def in ipairs(g.defs) do
    if g.ticked[def.id] and #out < g.max then out[#out + 1] = { def = def, done = true } end
  end
  for _, def in ipairs(g.defs) do
    if #out >= g.max then break end
    if not g.done[def.id] then out[#out + 1] = { def = def, done = false } end
  end
  return out
end

function M.allDone(g)
  for _, def in ipairs(g.defs) do if not g.done[def.id] then return false end end
  return true
end

return M
