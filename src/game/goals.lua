--- Goals panel (GDD §17): up to 3 live hints so you always know what to do
-- after a break. Goals come from the level file; checks are named functions
-- the play state provides. Completed goals tick, linger briefly, then leave.

local M = {}

M.LINGER = 1.6   -- seconds a ticked goal stays visible

function M.new(defs, done)
  local g = { defs = defs or {}, done = {}, ticked = {} }
  for id in pairs(done or {}) do g.done[id] = true end
  return g
end

--- Evaluate unfinished goals. `checks[name](arg)` returns true when met.
-- Returns the ids completed this call.
function M.update(g, dt, checks)
  local newly = {}
  for id, t in pairs(g.ticked) do
    g.ticked[id] = t - dt
    if g.ticked[id] <= 0 then g.ticked[id] = nil end
  end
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
    if g.ticked[def.id] then out[#out + 1] = { def = def, done = true } end
  end
  for _, def in ipairs(g.defs) do
    if #out >= 3 then break end
    if not g.done[def.id] then out[#out + 1] = { def = def, done = false } end
  end
  return out
end

function M.allDone(g)
  for _, def in ipairs(g.defs) do if not g.done[def.id] then return false end end
  return true
end

return M
