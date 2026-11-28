--- Building controls (CONTROLS_UX §2, §4): hotbar, hand, place/paint, rotate,
-- pipette, deconstruct/erase, and the tap-vs-hold rules. Pure Lua; `input` is
-- any object with down(action) / pressed(action) / released(action).

local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local BUILDINGS = require("data.buildings")

local M = {}

M.TAP = 0.25          -- B shorter than this (without flying) empties your hand
M.PIPETTE_HOLD = 0.4  -- hold Y this long to copy the building under the cursor
M.MSG_TIME = 1.2

function M.new(hotbar)
  local b = {
    hotbar = {}, sel = 1, armed = false,
    rot = nil, manualRot = false,
    stroke = nil, erase = nil,
    bT = nil, bMoved = false, yT = nil, yDone = false,
    msg = nil, msgT = 0,
    opts = { unlocked = {}, minable = { [1] = true, [2] = true, [3] = true } },
  }
  for i = 1, 8 do b.hotbar[i] = hotbar and hotbar[i] or false end
  return b
end

function M.say(b, text)
  b.msg, b.msgT = text, M.MSG_TIME
end

function M.handType(b)
  return b.armed and b.hotbar[b.sel] or nil
end

local function resetRot(b)
  b.rot, b.manualRot = nil, false
end

--- Put a building type in your hand (from the build menu): uses the current slot,
-- or the slot that already holds that type.
function M.setHand(b, type)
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
  if input:pressed("prev") or input:pressed("next") then
    local dir = input:pressed("prev") and -1 or 1
    if b.armed or not b.hotbar[b.sel] then
      for _ = 1, 8 do
        b.sel = (b.sel - 1 + dir) % 8 + 1
        if b.hotbar[b.sel] then break end
      end
    end
    b.armed = b.hotbar[b.sel] and true or false
    resetRot(b)
  end

  -- B: tap = empty hand, hold while flying = boost (handled by the drone)
  if input:pressed("cancel") then b.bT, b.bMoved = 0, false end
  if b.bT then
    b.bT = b.bT + dt
    if flying then b.bMoved = true end
    if input:released("cancel") or not input:down("cancel") then
      if b.bT < M.TAP and not b.bMoved then b.armed = false; b.stroke = nil end
      b.bT = nil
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

  -- R2: deconstruct / erase along the path
  if input:pressed("deconstruct") then
    b.erase = { last = nil }
    ev.removed = ev.removed + Build.eraseTo(f, b.erase, tx, ty)
  elseif b.erase and input:down("deconstruct") then
    ev.removed = ev.removed + Build.eraseTo(f, b.erase, tx, ty)
  end
  if not input:down("deconstruct") then b.erase = nil end

  return ev
end

return M
