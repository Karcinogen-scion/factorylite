--- Placement rules, deconstruction and belt painting (D32, D46, CONTROLS_UX §4).
-- Pure Lua.

local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local BUILDINGS = require("data.buildings")
local Farm = require("src.sim.farm")
local Water = require("src.sim.water")

local M = {}

M.DEFAULT_ROT = { conveyor = 1 }     -- belts start pointing east
M.FALLBACK_ROT = 2                   -- machines: spout faces south unless auto-faced

--- Footprint origin (top-left) for a building centred on the cursor tile.
-- 2x2: the cursor is the top-left tile; 3x3: the centre.
function M.origin(type, cx, cy)
  local o = math.floor((BUILDINGS[type].size - 1) / 2)
  return cx - o, cy - o
end

--- Can `type` go at (x, y)? Returns ok, reason (a short message for the player).
-- opts.unlocked: set of researched buildings; opts.minable: set of ore codes drills may use;
-- opts.ignoreKit: skip the kit check (used for previews of re-orientation).
function M.check(f, type, x, y, opts)
  opts = opts or {}
  local def = BUILDINGS[type]
  if not def or def.buildable == false then return false, "CAN'T BUILD" end
  if def.locked and not (opts.unlocked and opts.unlocked[type]) then return false, "NEEDS RESEARCH" end
  local w = f.world
  local hasOre = false
  for ty = y, y + def.size - 1 do
    for tx = x, x + def.size - 1 do
      if not World.inBounds(w, tx, ty) then return false, "EDGE OF MAP" end
      if World.tile(w, tx, ty) == World.WATER then return false, "WATER" end
      if f.farm and Farm.tile(f, tx, ty) then return false, "FARMLAND" end      -- buildings: grass or sand only (D63)
      if World.blight(w, tx, ty) and not def.onBlightEdge then return false, "BLIGHTED" end
      if World.withered(w, tx, ty) and not def.onBlightEdge then return false, "WITHERED GROUND" end
      if Factory.at(f, tx, ty) then return false, "OCCUPIED" end
      local o = World.ore(w, tx, ty)
      if o > 0 and (not opts.minable or opts.minable[o]) then hasOre = true end
    end
  end
  if def.needsOre and not hasOre then return false, "NEEDS ORE" end
  if def.needsShore and not Water.shore(f, x, y) then return false, "NEEDS WATER NEXT TO IT" end
  if not opts.ignoreKit and Factory.kitCount(f, type) < 1 then return false, "NO KIT" end
  return true
end

--- Place a building, consuming one kit. Returns entity or nil, reason.
function M.place(f, type, x, y, rot, opts)
  local ok, why = M.check(f, type, x, y, opts)
  if not ok then return nil, why end
  f.kits[type] = f.kits[type] - 1
  return Factory.add(f, type, x, y, rot)
end

--- Remove a building and return its kit to the Core (D43). The Core can't be removed.
function M.deconstruct(f, e)
  if not e or e.type == "core" then return false end
  for _, id in ipairs(Factory.contents(e)) do Factory.receive(f, id) end   -- nothing is lost
  Factory.removeEntity(f, e)
  f.kits[e.type] = (f.kits[e.type] or 0) + 1
  return true
end

--- Machines auto-face with their back to an adjacent belt (D46). Returns rot or nil.
function M.autoFacing(f, type, x, y)
  local def = BUILDINGS[type]
  if type == "pipe_ug" then return M.undergroundFacing(f, x, y) end
  if type == "belt_ug" then return M.beltUndergroundFacing(f, x, y) end
  if not def.rotates or type == "conveyor" then return nil end
  local s = def.size
  -- for each side, the tiles just outside the footprint
  local sides = {
    [0] = function(i) return x + i, y - 1 end,       -- north
    [1] = function(i) return x + s, y + i end,       -- east
    [2] = function(i) return x + i, y + s end,       -- south
    [3] = function(i) return x - 1, y + i end,       -- west
  }
  for side = 0, 3 do
    for i = 0, s - 1 do
      local e = Factory.at(f, sides[side](i))
      if e and e.type == "conveyor" then return (side + 2) % 4 end   -- back to the belt
    end
  end
  return nil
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
  if type == "conveyor" then
    if e and e.type == "conveyor" then
      Factory.setRot(f, e, rot)                      -- painting over a belt re-orients it
      return true
    elseif e then
      return true                                    -- obstacle: skip it, keep painting after
    end
    local placed, why = M.place(f, "conveyor", tx, ty, rot, opts)
    if not placed then result.reason = why; return why ~= "NO KIT" end
    result.placed = result.placed + 1
    return true
  end
  -- any other building: one per new tile where it fits
  local x, y = M.origin(type, tx, ty)
  local r = stroke.rot or M.autoFacing(f, type, x, y) or M.FALLBACK_ROT
  local placed, why = M.place(f, type, x, y, r, opts)
  if placed then result.placed = result.placed + 1 else result.reason = why end
  return why ~= "NO KIT"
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
    if stroke.type == "conveyor" then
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
