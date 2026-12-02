--- Placement rules, deconstruction and belt painting (D32, D46, CONTROLS_UX §4).
-- Pure Lua.

local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local BUILDINGS = require("data.buildings")
local Farm = require("src.sim.farm")
local Water = require("src.sim.water")

local M = {}

--- Conveyors and Fast Belts paint as belts.
local function isBelt(type) return type == "conveyor" or (BUILDINGS[type] and BUILDINGS[type].placesAs == "conveyor") end
M.isBelt = isBelt

M.DEFAULT_ROT = { conveyor = 1, fast_belt = 1 }     -- belts start pointing east
M.FALLBACK_ROT = 2                   -- machines: spout faces south unless auto-faced

--- Footprint origin (top-left) for a building centred on the cursor tile.
-- 2x2: the cursor is the top-left tile; 3x3: the centre. Non-square (D98): the
-- footprint for `rot`, centred the same way on each axis.
function M.origin(type, cx, cy, rot)
  local w, h = Factory.dims(type, rot)
  return cx - math.floor((w - 1) / 2), cy - math.floor((h - 1) / 2)
end

--- Can `type` go at (x, y)? Returns ok, reason (a short message for the player).
-- opts.unlocked: set of researched buildings; opts.minable: set of ore codes drills may use;
-- opts.ignoreKit: skip the kit check (used for previews of re-orientation).
function M.check(f, type, x, y, opts)
  opts = opts or {}
  local def = BUILDINGS[type]
  if not def or def.buildable == false then return false, "Can't build" end
  -- (a kit you were given, like the Old Water Wheel's poles, D89, can be placed anyway:
  -- research gates crafting kits, not using them)
  if def.locked and not (opts.unlocked and opts.unlocked[type]) and (f.kits[type] or 0) < 1 then
    return false, "Needs research"
  end
  local w = f.world
  local hasOre = false
  local fw, fh = Factory.dims(type, opts.rot)        -- (D98: the footprint for this rotation)
  for ty = y, y + fh - 1 do
    for tx = x, x + fw - 1 do
      if not World.inBounds(w, tx, ty) then return false, "Edge of map" end
      if World.tile(w, tx, ty) == World.WATER then return false, "Water" end
      if f.farm and Farm.tile(f, tx, ty) then return false, "Farmland" end      -- buildings: grass or sand only (D63)
      if World.blight(w, tx, ty) and not def.onBlightEdge then return false, "Blighted" end
      if World.withered(w, tx, ty) and not def.onBlightEdge then return false, "Withered ground" end
      local here = Factory.at(f, tx, ty)
      if here and not (def.upgrades and opts.over == here) then return false, "Occupied" end
      local o = World.ore(w, tx, ty)
      if o > 0 and (not opts.minable or opts.minable[o]) then hasOre = true end
    end
  end
  if def.needsOre and not hasOre then return false, "Needs ore" end
  if def.needsShore and not Water.shore(f, x, y) then return false, "Needs water next to it" end
  if not opts.ignoreKit and Factory.kitCount(f, type) < 1 then return false, "None left" end
  return true
end

--- The building an upgrade kit of `type` would replace at (x, y): one of the
-- tier below with the same footprint (Level 2, D70). Nil if there's none.
function M.upgradeTarget(f, type, x, y)
  local def = BUILDINGS[type]
  if not def or not def.upgrades then return nil end
  local e = Factory.at(f, x, y)
  if e and Factory.kind(e) == def.upgrades and e.x == x and e.y == y then return e end
  return nil
end

--- Place a building, consuming one kit. Returns entity or nil, reason.
-- An upgrade kit on top of the building it upgrades replaces it: the old kit goes
-- back to the Core, and the new one keeps its facing, recipe and Reach.
function M.place(f, type, x, y, rot, opts)
  local old = M.upgradeTarget(f, type, x, y)
  local o = opts
  if old then
    o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.over = old
  end
  if o == opts then o = {}; for k, v in pairs(opts or {}) do o[k] = v end end
  o.rot = rot
  local ok, why = M.check(f, type, x, y, o)
  if not ok then return nil, why end
  f.kits[type] = f.kits[type] - 1
  local keep
  if old then
    keep = { rot = old.rot, recipe = old.recipe, reach = old.reach, items = old.items }
    for _, id in ipairs(Factory.contents(old)) do Factory.receive(f, id, true) end
    Factory.removeEntity(f, old)
    local k = Factory.kind(old)
    f.kits[k] = (f.kits[k] or 0) + 1
  end
  local e = Factory.add(f, type, x, y, keep and keep.rot or rot)
  if keep then
    if keep.recipe and BUILDINGS[type].selector then e.recipe = keep.recipe end
    e.reach = keep.reach
  end
  return e
end

--- Remove a building and return its kit to the Core (D43). The Core can't be removed.
function M.deconstruct(f, e)
  if not e or e.type == "core" or BUILDINGS[e.type].ruin then return false end
  for _, id in ipairs(Factory.contents(e)) do Factory.receive(f, id, true) end   -- nothing is lost (may go over the cap)
  Factory.removeEntity(f, e)
  local k = Factory.kind(e)
  f.kits[k] = (f.kits[k] or 0) + 1
  return true
end

--- Machines auto-face with their back to an adjacent belt (D46). Returns rot or nil.
-- (x, y) is the footprint origin; for a non-square building (D98) pass the cursor
-- tile as `cx, cy` too: each facing is tried with its own footprint around it.
function M.autoFacing(f, type, x, y, cx, cy)
  local def = BUILDINGS[type]
  if type == "pipe_ug" then return M.undergroundFacing(f, x, y) end
  if type == "belt_ug" then return M.beltUndergroundFacing(f, x, y) end
  if not def.rotates or isBelt(type) then return nil end
  for side = 0, 3 do
    local rot = (side + 2) % 4                       -- back to a belt on this side
    local ox, oy = x, y
    if cx and Factory.oblong(type) then ox, oy = M.origin(type, cx, cy, rot) end
    local w, h = Factory.dims(type, rot)
    local n = (side % 2 == 0) and w or h
    for i = 0, n - 1 do
      local tx, ty
      if side == 0 then tx, ty = ox + i, oy - 1
      elseif side == 1 then tx, ty = ox + w, oy + i
      elseif side == 2 then tx, ty = ox + i, oy + h
      else tx, ty = ox - 1, oy + i end
      local e = Factory.at(f, tx, ty)
      if e and e.type == "conveyor" then return rot end
    end
  end
  return nil
end

--- Turn a placed building a quarter turn (Y on it). A non-square one only turns if
-- it fits on its side (D98). Returns true if it turned.
function M.turn(f, e)
  local def = BUILDINGS[e.kitType or e.type]
  if not (def.rotates or def.turns) then return false end
  return Factory.setRot(f, e, (e.rot + 1) % 4)
end

--- Underground pipes face their partner if one is waiting in a line within range
-- (the exit), otherwise away from an adjacent pipe (the entrance, back to the pipe).
function M.undergroundFacing(f, x, y)
  for side = 0, 3 do
    local d = Factory.DIRS[side + 1]
    for k = 1, Water.MAX_GAP + 1 do
      local o = Factory.at(f, x + d[1] * k, y + d[2] * k)
      if o and o.type == "pipe_ug" and o.rot == (side + 2) % 4 and not Water.partner(f, o) then
        return side                                    -- face back toward the entrance
      end
    end
  end
  for side = 0, 3 do
    local d = Factory.DIRS[side + 1]
    local o = Factory.at(f, x + d[1], y + d[2])
    if o and o.type == "pipe" then return (side + 2) % 4 end
  end
  return nil
end

--- Underground belts (Level 2): an exit faces back toward an unpaired entrance
-- waiting in a line within range; an entrance faces the way the belt feeding it goes.
function M.beltUndergroundFacing(f, x, y)
  local Belts = require("src.sim.belts")
  for side = 0, 3 do
    local d = Factory.DIRS[side + 1]
    for k = 1, Belts.UG_GAP + 1 do
      local o = Factory.at(f, x + d[1] * k, y + d[2] * k)
      if o and o.type == "belt_ug" and o.rot == (side + 2) % 4 and not Belts.partner(f, o) then
        return side
      end
    end
  end
  for side = 0, 3 do
    local d = Factory.DIRS[side + 1]
    local o = Factory.at(f, x + d[1], y + d[2])
    if o and o.type == "conveyor" and o.rot == (side + 2) % 4 then return o.rot end   -- it points at us
  end
  return nil
end

-- Painting ------------------------------------------------------------------------

local function dirBetween(ax, ay, bx, by)
  if bx > ax then return 1 elseif bx < ax then return 3 elseif by > ay then return 2 else return 0 end
end

--- Start a paint stroke (hold A while flying).
function M.newStroke(type, rot)
  return { type = type, rot = rot, last = nil }
end


local function paintTile(f, stroke, tx, ty, rot, opts, result)
  local type = stroke.type
  local e = Factory.at(f, tx, ty)
  if isBelt(type) then
    if e and Factory.kind(e) == type then
      Factory.setRot(f, e, rot)                      -- painting over a belt re-orients it
      return true
    elseif e and not M.upgradeTarget(f, type, tx, ty) then
      return true                                    -- obstacle: skip it, keep painting after
    end
    local placed, why = M.place(f, type, tx, ty, rot, opts)     -- (a Fast Belt over a belt upgrades it)
    if placed then Factory.setRot(f, placed, rot) end
    if not placed then result.reason = why; return why ~= "None left" end
    result.placed = result.placed + 1
    return true
  end
  -- any other building: one per new tile where it fits
  local x0, y0 = M.origin(type, tx, ty, 0)
  local r = stroke.rot or M.autoFacing(f, type, x0, y0, tx, ty)
            or (BUILDINGS[type].rotates and M.FALLBACK_ROT or 0)
  local x, y = M.origin(type, tx, ty, r)
  local placed, why = M.place(f, type, x, y, r, opts)
  if placed then result.placed = result.placed + 1 else result.reason = why end
  return why ~= "None left"
end

--- Feed the stroke the tile the drone is now over. Belts face the direction you
-- leave each tile, so turning while painting makes correct corners. Diagonal
-- steps are split into two straight steps so the belt stays connected.
-- Returns {placed = n, reason = lastFailure or nil, stopped = bool}.
function M.strokeTo(f, stroke, tx, ty, opts)
  local result = { placed = 0 }
  local last = stroke.last
  if last and last[1] == tx and last[2] == ty then return result end
  if not last then
    local keep = paintTile(f, stroke, tx, ty, stroke.rot or M.DEFAULT_ROT[stroke.type] or 1, opts, result)
    stroke.last = { tx, ty }
    result.stopped = not keep
    return result
  end
  -- walk from the last tile to the new one, one orthogonal step at a time
  local cx, cy = last[1], last[2]
  local guard = 0
  while (cx ~= tx or cy ~= ty) and guard < 64 do
    guard = guard + 1
    local nx, ny = cx, cy
    if cx ~= tx then nx = cx + (tx > cx and 1 or -1) else ny = cy + (ty > cy and 1 or -1) end
    local dir = dirBetween(cx, cy, nx, ny)
    if isBelt(stroke.type) then
      local prev = Factory.at(f, cx, cy)
      if prev and prev.type == "conveyor" then Factory.setRot(f, prev, dir) end   -- point the way we went
    end
    local keep = paintTile(f, stroke, nx, ny, dir, opts, result)
    cx, cy = nx, ny
    if not keep then result.stopped = true; break end
  end
  stroke.last = { cx, cy }
  return result
end

--- Erase stroke (hold R2 while flying): deconstruct whatever is on each new tile.
function M.eraseTo(f, stroke, tx, ty)
  local removed = 0
  if stroke.last and stroke.last[1] == tx and stroke.last[2] == ty then return 0 end
  local e = Factory.at(f, tx, ty)
  if e and M.deconstruct(f, e) then removed = 1 end
  stroke.last = { tx, ty }
  return removed
end

-- Belt shapes (for drawing) --------------------------------------------------------

--- Which sides feed into a belt: returns "straight", "left" or "right".
-- A belt (or machine spout) pointing into it from behind makes it straight;
-- otherwise a single feeder from a side makes it a corner.
function M.beltShape(f, e)
  local d = Factory.DIRS
  local back = (e.rot + 2) % 4
  local function feeds(side)
    local v = d[side + 1]
    local n = Factory.at(f, e.x + v[1], e.y + v[2])
    if not n or n.id == e.id then return false end
    if n.type == "conveyor" then return (n.rot + 2) % 4 == side end
    return false
  end
  if feeds(back) then return "straight" end
  local left, right = (e.rot + 3) % 4, (e.rot + 1) % 4
  local fl, fr = feeds(left), feeds(right)
  if fl and not fr then return "left" end
  if fr and not fl then return "right" end
  return "straight"
end

return M
