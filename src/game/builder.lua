--- Building controls (CONTROLS_UX §2, §4, D63, D65): two hotbars (BUILD and
-- TOOLS; Select flips them via M.toggleBar), hand, place/paint, tools, rotate,
-- pipette, remove/erase. Pure Lua; `input` is any object with down(action) /
-- pressed(action) / released(action).
--   A interacts, B undoes (D65):
--   B with something in hand: empties it.
--   B with an empty hand: removes what's under the cursor; keep holding and move
--   (flying, or the precision cursor) to erase along the path.

local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local BUILDINGS = require("data.buildings")

local M = {}

-- every tool, and the tool bar's default order (D63, D65; Level 2 adds the rest)
-- D91: one Plant tool (Y picks the seed) and the Paint tool (Y picks the colour)
M.TOOLS = { "till", "water", "plant", "fertilize", "salt", "paint", "remedy" }
M.PIPETTE_HOLD = 0.4  -- hold Y this long to copy the building under the cursor
M.MSG_TIME = 1.2

function M.new(hotbar, toolbar)
  local b = {
    hotbar = {}, sel = 1, armed = false,
    rot = nil, manualRot = false,
    stroke = nil, erase = nil,
    bT = nil, bMoved = false, yT = nil, yDone = false,
    msg = nil, msgT = 0,
    bar = "build", toolSel = 1, toolArmed = false,
    -- opts.tools: set of unlocked tools; opts.toolAct(tool, f, tx, ty) -> ok, reason;
    -- opts.clearGround(f, tx, ty) -> bool (B on ground with no building, e.g. farmland)
    opts = { unlocked = {}, minable = { [1] = true, [2] = true, [3] = true }, tools = {} },
  }
  b.toolbar = {}                                 -- 8 slots of tools; arranged in the Hotbar tab (D67)
  for i = 1, 8 do
    b.hotbar[i] = hotbar and hotbar[i] or false
    b.toolbar[i] = (toolbar or M.TOOLS)[i] or false
  end
  return b
end

function M.say(b, text)
  b.msg, b.msgT = text, M.MSG_TIME
end

function M.handType(b)
  return b.bar == "build" and b.armed and b.hotbar[b.sel] or nil
end

--- The tool in hand (TOOLS bar), or nil.
function M.handTool(b)
  return b.bar == "tools" and b.toolArmed and b.toolbar[b.toolSel] or nil
end

--- Anything in hand at all?
function M.holding(b) return M.handType(b) ~= nil or M.handTool(b) ~= nil end

--- Flip between the BUILD and TOOLS bars (Select, D65). Returns ok, message.
function M.toggleBar(b)
  if #M.toolsAvailable(b) == 0 then
    M.say(b, "Research Cultivation for tools")
    return false
  end
  b.bar = (b.bar == "build") and "tools" or "build"
  b.stroke, b.tstroke = nil, nil
  return true
end

--- D91: the choices a tool has (seeds for Plant, colours for Paint), from
-- opts.toolChoices(tool) -> list or nil.
function M.toolChoices(b, tool)
  local list = b.opts.toolChoices and b.opts.toolChoices(tool)
  if list and #list > 0 then return list end
  return nil
end

--- The tool's current choice (the first one until you pick).
function M.toolChoice(b, tool)
  local list = M.toolChoices(b, tool)
  if not list then return nil end
  b.toolOpt = b.toolOpt or {}
  for _, c in ipairs(list) do if c == b.toolOpt[tool] then return c end end
  return list[1]
end

function M.nextChoice(b, tool)
  local list = M.toolChoices(b, tool)
  if not list then return end
  local cur = M.toolChoice(b, tool)
  for i, c in ipairs(list) do
    if c == cur then b.toolOpt[tool] = list[i % #list + 1]; return end
  end
end

--- Tools unlocked so far, in bar order.
function M.toolsAvailable(b)
  local out = {}
  for i = 1, 8 do
    local t = b.toolbar[i]
    if t and b.opts.tools[t] then out[#out + 1] = i end
  end
  return out
end

--- The build bar fills and empties itself (playtest #3): a slot whose buildings run
-- out empties, but remembers ("reserves") its building; when you get one of a
-- building that isn't on the bar, it goes back to its reserved slot if that's still
-- free, or else the leftmost free slot (playtest #7). The Hotbar tab still arranges it by hand. `init`: first call
-- for a run (empties slots you have no kits for, reserving them).
function M.syncBar(b, f, init)
  b.reserved = b.reserved or {}
  b.lastKits = b.lastKits or {}
  local count = function(t) return Factory.kitCount(f, t) end
  for i = 1, 8 do
    local t = b.hotbar[i]
    if t and count(t) == 0 and (init or (b.lastKits[t] or 0) > 0) then
      b.hotbar[i] = false
      b.reserved[i] = t
      if b.sel == i then b.armed = false; b.stroke = nil end
    end
  end
  local on = {}
  for i = 1, 8 do if b.hotbar[i] then on[b.hotbar[i]] = true end end
  -- playtest #7: new buildings fill the bar from the left (a building coming back
  -- still takes its old slot if that's free); several at once go in catalog order
  local new = {}
  for t, n in pairs(f.kits) do
    if n > 0 and not on[t] and (init or (b.lastKits[t] or 0) == 0) and BUILDINGS[t] then new[#new + 1] = t end
  end
  local order = {}
  for i, id in ipairs(require("src.game.catalog").forLevel(b.level or {})) do order[id] = i end
  table.sort(new, function(a, c) return (order[a] or 999) < (order[c] or 999) or ((order[a] or 999) == (order[c] or 999) and a < c) end)
  for _, t in ipairs(new) do
    local slot
    for i = 1, 8 do if not b.hotbar[i] and b.reserved[i] == t then slot = i end end
    if not slot then for i = 1, 8 do if not slot and not b.hotbar[i] then slot = i end end end
    if slot then b.hotbar[slot], on[t] = t, true end
  end
  for i = 1, 8 do if b.hotbar[i] then b.reserved[i] = nil end end
  -- newly unlocked tools join the tool bar (first free slot)
  local onBar = {}
  for i = 1, 8 do if b.toolbar[i] then onBar[b.toolbar[i]] = true end end
  for _, t in ipairs(M.TOOLS) do
    if b.opts.tools[t] and not onBar[t] then
      for i = 1, 8 do if not b.toolbar[i] then b.toolbar[i] = t; onBar[t] = true; break end end
    end
  end
  b.lastKits = {}
  for t, n in pairs(f.kits) do b.lastKits[t] = n end
end

local function resetRot(b)
  b.rot, b.manualRot = nil, false
end

--- B on a tile: remove the building there (its kit returns), or clear the ground
-- (farmland back to grass). `state.last` stops repeats while erasing a path.
function M.removeAt(b, f, tx, ty, state)
  local key = tx .. "," .. ty
  if state.last == key then return 0 end
  state.last = key
  local n = Build.eraseTo(f, { last = nil }, tx, ty)
  if n == 0 and b.opts.clearGround and b.opts.clearGround(f, tx, ty) then n = 1 end
  return n
end

--- Put a building type in your hand (from the build menu): uses the current slot,
-- or the slot that already holds that type.
function M.setHand(b, type)
  b.bar = "build"
  for i = 1, 8 do
    if b.hotbar[i] == type then b.sel = i; b.armed = true; resetRot(b); return end
  end
  b.hotbar[b.sel] = type
  b.armed = true
  resetRot(b)
end

--- The rotation a placement would use with the cursor on (tx, ty): manual, else
-- auto-facing, else default.
function M.placeRot(b, f, type, tx, ty)
  if b.manualRot and b.rot then return b.rot end
  local x, y = Build.origin(type, tx, ty, 0)
  return Build.autoFacing(f, type, x, y, tx, ty) or Build.DEFAULT_ROT[type] or (BUILDINGS[type].rotates and Build.FALLBACK_ROT or 0)
end

--- Preview of what A would do at tile (tx, ty).
function M.ghost(b, f, tx, ty)
  local type = M.handType(b)
  if not type then return nil end
  local x, y = Build.origin(type, tx, ty, 0)
  local over = Build.upgradeTarget(f, type, x, y)     -- an upgrade on top of the tier below (Level 2)
  local rot = over and over.rot or M.placeRot(b, f, type, tx, ty)
  x, y = Build.origin(type, tx, ty, rot)               -- (D98: a non-square footprint follows the facing)
  local opts = {}
  for k, v in pairs(b.opts) do opts[k] = v end
  opts.over, opts.rot = over, rot
  local ok, why = Build.check(f, type, x, y, opts)
  -- painting over an existing belt with a belt is allowed (it re-orients)
  local e = Factory.at(f, tx, ty)
  if not ok and Build.isBelt(type) and e and Factory.kind(e) == type then ok, why = true, nil end
  return { type = type, x = x, y = y, rot = rot, ok = ok, reason = why, upgrade = over ~= nil }
end

--- One frame of build input. tx, ty = target tile; flying = D-pad held this frame.
-- Returns an events table: {placed=n, removed=n, rotated=bool, interact=bool}.
function M.update(b, f, input, dt, tx, ty, flying)
  local ev = { placed = 0, removed = 0 }
  if b.msgT > 0 then b.msgT = b.msgT - dt; if b.msgT <= 0 then b.msg = nil end end

  -- hotbar
  -- hotbar: with an empty hand the first press re-arms the current slot;
  -- otherwise move to the previous/next slot that holds something
  if input:pressed("prev") or input:pressed("next") then
    local dir = input:pressed("prev") and -1 or 1
    if b.bar == "tools" then
      local avail = M.toolsAvailable(b)
      if #avail > 0 then
        local pos = 1
        for k, i in ipairs(avail) do if i == b.toolSel then pos = k end end
        if b.toolArmed then pos = (pos - 1 + dir) % #avail + 1 end
        b.toolSel, b.toolArmed = avail[pos], true
      end
    else
      if b.armed or not b.hotbar[b.sel] then
        for _ = 1, 8 do
          b.sel = (b.sel - 1 + dir) % 8 + 1
          if b.hotbar[b.sel] then break end
        end
      end
      b.armed = b.hotbar[b.sel] and true or false
      resetRot(b)
    end
  end

  -- B: empty the hand, or remove under the cursor and erase while held (D65)
  if input:pressed("cancel") then
    if M.holding(b) then
      b.armed, b.toolArmed = false, false; b.stroke, b.tstroke = nil, nil
      b.erase = nil
    else
      b.erase = { last = nil }
    end
  end
  if b.erase then
    if input:down("cancel") then ev.removed = ev.removed + M.removeAt(b, f, tx, ty, b.erase)
    else b.erase = nil end
  end

  -- Y: tap = rotate, hold = pipette
  if input:pressed("rotate") then b.yT, b.yDone = 0, false end
  if b.yT then
    b.yT = b.yT + dt
    if not b.yDone and b.yT >= M.PIPETTE_HOLD then
      b.yDone = true
      local e = Factory.at(f, tx, ty)
      if e and BUILDINGS[e.type].buildable ~= false then
        M.setHand(b, e.type)
        if BUILDINGS[e.type].rotates then b.rot, b.manualRot = e.rot, true end
        M.say(b, "Copied " .. BUILDINGS[e.type].name)
      end
    end
    if not input:down("rotate") then
      if not b.yDone then
        local type = M.handType(b)
        if type and (BUILDINGS[type].rotates or BUILDINGS[type].turns) then
          local g = M.ghost(b, f, tx, ty)
          b.rot = ((g and g.rot) or b.rot or 0) + 1
          b.rot = b.rot % 4
          b.manualRot = true
          ev.rotated = true
        elseif not type and M.handTool(b) and M.toolChoices(b, M.handTool(b)) then
          M.nextChoice(b, M.handTool(b))            -- D91: Y picks the seed or the colour
          ev.toolChoice = true
        elseif not type then
          local e = Factory.at(f, tx, ty)
          if e and Build.turn(f, e) then ev.rotated = true end
        end
      end
      b.yT = nil
    end
  end

  -- A with a tool: use it here, and along the path while held (painted like belts)
  local tool = M.handTool(b)
  if tool then
    if input:pressed("confirm") then b.tstroke = { last = nil } end
    if b.tstroke and input:down("confirm") then
      local key = tx .. "," .. ty
      if b.tstroke.last ~= key then
        b.tstroke.last = key
        local ok, why = true, nil
        if b.opts.toolAct then ok, why = b.opts.toolAct(tool, f, tx, ty) end
        if ok then ev.used = (ev.used or 0) + 1 elseif why and input:pressed("confirm") then M.say(b, why) end
      end
    end
    if not input:down("confirm") then b.tstroke = nil end
    return ev
  end

  -- A: place / paint (or interact with an empty hand)
  local type = M.handType(b)
  if input:pressed("confirm") then
    if type then
      local g = M.ghost(b, f, tx, ty)
      -- belts start in the ghost's direction; machines keep a manual rotation,
      -- otherwise each one auto-faces where it lands
      local rot = Build.isBelt(type) and g.rot or (b.manualRot and b.rot or nil)
      b.stroke = Build.newStroke(type, rot)
      local r = Build.strokeTo(f, b.stroke, tx, ty, b.opts)
      ev.placed = ev.placed + r.placed
      if r.placed == 0 and r.reason then M.say(b, r.reason) end
    else
      ev.interact = true
    end
  elseif b.stroke and input:down("confirm") then
    local r = Build.strokeTo(f, b.stroke, tx, ty, b.opts)
    ev.placed = ev.placed + r.placed
    if r.reason == "None left" then M.say(b, "None left") end
    if r.stopped then b.stroke = nil end
  end
  if not input:down("confirm") then b.stroke = nil end

  return ev
end

return M
