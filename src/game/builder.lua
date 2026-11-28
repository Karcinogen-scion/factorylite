--- Building controls (CONTROLS_UX §2, §4, D63): two hotbars (BUILD and TOOLS,
-- R2 flips), hand, place/paint, tools, rotate, pipette, remove/erase, and the
-- tap-vs-hold rules. Pure Lua; `input` is any object with down(action) /
-- pressed(action) / released(action).
--   B, empty hand, standing still: tap removes what's under the cursor; hold
--   ERASE_HOLD then fly to erase along the path. B with something in hand: tap
--   empties it. Hold B while flying: boost (the drone handles that).

local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local BUILDINGS = require("data.buildings")

local M = {}

M.TAP = 0.25          -- B shorter than this (without flying) is a tap
M.ERASE_HOLD = 0.5    -- hold B this long, still and empty-handed, to start erasing
M.TOOLS = { "till", "water", "plant_pip", "harvest" }   -- the tool bar (D63)
M.PIPETTE_HOLD = 0.4  -- hold Y this long to copy the building under the cursor
M.MSG_TIME = 1.2

function M.new(hotbar)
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
  for i = 1, 8 do b.hotbar[i] = hotbar and hotbar[i] or false end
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
  return b.bar == "tools" and b.toolArmed and M.TOOLS[b.toolSel] or nil
end

--- Anything in hand at all?
function M.holding(b) return M.handType(b) ~= nil or M.handTool(b) ~= nil end

--- Tools unlocked so far, in bar order.
function M.toolsAvailable(b)
  local out = {}
  for i, t in ipairs(M.TOOLS) do if b.opts.tools[t] then out[#out + 1] = i end end
  return out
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

--- The rotation a placement would use at (x, y): manual, else auto-facing, else default.
function M.placeRot(b, f, type, x, y)
  if b.manualRot and b.rot then return b.rot end
  return Build.autoFacing(f, type, x, y) or Build.DEFAULT_ROT[type] or (BUILDINGS[type].rotates and Build.FALLBACK_ROT or 0)
end

--- Preview of what A would do at tile (tx, ty).
function M.ghost(b, f, tx, ty)
  local type = M.handType(b)
  if not type then return nil end
  local x, y = Build.origin(type, tx, ty)
  local ok, why = Build.check(f, type, x, y, b.opts)
  local rot = M.placeRot(b, f, type, x, y)
  -- painting over an existing belt with a belt is allowed (it re-orients)
  local e = Factory.at(f, tx, ty)
  if not ok and type == "conveyor" and e and e.type == "conveyor" then ok, why = true, nil end
  return { type = type, x = x, y = y, rot = rot, ok = ok, reason = why }
end

--- One frame of build input. tx, ty = target tile; flying = D-pad held this frame.
-- Returns an events table: {placed=n, removed=n, rotated=bool, interact=bool}.
function M.update(b, f, input, dt, tx, ty, flying)
  local ev = { placed = 0, removed = 0 }
  if b.msgT > 0 then b.msgT = b.msgT - dt; if b.msgT <= 0 then b.msg = nil end end

  -- hotbar
  -- hotbar: with an empty hand the first press re-arms the current slot;
  -- otherwise move to the previous/next slot that holds something
  -- R2: flip between the BUILD and TOOLS bars (D63)
  if input:pressed("deconstruct") then
    if #M.toolsAvailable(b) == 0 then
      M.say(b, "RESEARCH CULTIVATION FOR TOOLS")
    else
      b.bar = (b.bar == "build") and "tools" or "build"
      b.stroke, b.tstroke = nil, nil
      ev.barSwitched = true
    end
  end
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

  -- B: tap = empty hand, or (empty hand, still) remove; hold still = erase; hold while flying = boost
  if input:pressed("cancel") then
    b.bT, b.bMoved, b.bHad = 0, flying, M.holding(b)
  end
  if b.bT then
    b.bT = b.bT + dt
    if flying and not b.erase then b.bMoved = true end
    if not b.bHad and not b.bMoved and not b.erase and b.bT >= M.ERASE_HOLD then
      b.erase = { last = nil }                    -- start erasing; flying now drags the eraser
      M.say(b, "ERASING")
    end
    if b.erase then ev.removed = ev.removed + M.removeAt(b, f, tx, ty, b.erase) end
    if input:released("cancel") or not input:down("cancel") then
      if b.bT < M.TAP and not b.bMoved and not b.erase then
        if b.bHad then
          b.armed, b.toolArmed = false, false; b.stroke, b.tstroke = nil, nil
        else
          ev.removed = ev.removed + M.removeAt(b, f, tx, ty, { last = nil })
        end
      end
      b.bT, b.erase = nil, nil
    end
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
        M.say(b, "COPIED " .. BUILDINGS[e.type].name)
      end
    end
    if not input:down("rotate") then
      if not b.yDone then
        local type = M.handType(b)
        if type and BUILDINGS[type].rotates then
          local g = M.ghost(b, f, tx, ty)
          b.rot = ((g and g.rot) or b.rot or 0) + 1
          b.rot = b.rot % 4
          b.manualRot = true
          ev.rotated = true
        elseif not type then
          local e = Factory.at(f, tx, ty)
          if e and BUILDINGS[e.type].rotates then Factory.setRot(f, e, (e.rot + 1) % 4); ev.rotated = true end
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
      local rot = (type == "conveyor") and g.rot or (b.manualRot and b.rot or nil)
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
    if r.reason == "NO KIT" then M.say(b, "NO KIT") end
    if r.stopped then b.stroke = nil end
  end
  if not input:down("confirm") then b.stroke = nil end

  return ev
end

return M
