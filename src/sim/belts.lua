--- Belt simulation (single lane, D31). Pure Lua.
--
-- Each belt tile keeps its items as {id, p, from}: p in [0, 1] is progress from
-- the entry edge to the exit edge; `from` is the side it entered from (for
-- drawing corners). Items keep at least SPACING apart. Belts are updated
-- downstream-first so a whole line advances in one tick without gaps.

local Factory = require("src.sim.factory")
local ITEMS = require("data.items")

local M = {}

M.SPEED = 1.5        -- tiles per second (T1)
M.SPACING = 0.5      -- minimum gap between items: 2 items per tile, 3 items/s
M.CHEST_CAP = 50

local DIRS = Factory.DIRS

local function ahead(f, e)
  local d = DIRS[e.rot + 1]
  return Factory.at(f, e.x + d[1], e.y + d[2]), e.x + d[1], e.y + d[2]
end
M.ahead = ahead

--- Downstream-first update order, cached until the layout changes.
local function order(f)
  if f.beltOrder and f.beltOrderVersion == f.version then return f.beltOrder end
  local list, state = {}, {}
  local function visit(e)
    if state[e.id] then return end
    state[e.id] = true
    local n = ahead(f, e)
    if n and n.type == "conveyor" then visit(n) end
    list[#list + 1] = e
  end
  for _, e in ipairs(Factory.list(f)) do
    if e.type == "conveyor" then visit(e) end
  end
  f.beltOrder, f.beltOrderVersion = list, f.version
  return list
end

--- Lowest progress of any item on a belt (1 if empty).
local function firstP(e)
  local first = e.items[1]
  return first and first.p or 1
end

--- Can belt `e` take an item entering from side `from` at progress `p`?
function M.canAccept(e, p)
  for _, it in ipairs(e.items) do
    if math.abs(it.p - p) < M.SPACING - 1e-6 then return false end
  end
  return true
end

local function insertSorted(e, it)
  local items = e.items
  local i = #items + 1
  while i > 1 and items[i - 1].p > it.p do i = i - 1 end
  table.insert(items, i, it)
end

--- Put an item onto belt `e` arriving from side `from` (0..3). Items arriving
-- from behind (or round a corner) start at the entry edge; items side-loaded
-- onto a straight belt join in the middle.
function M.accept(f, e, id, from, p)
  local back = (e.rot + 2) % 4
  local entry = p or 0
  if from and from ~= back then
    -- side entry: a corner if nothing feeds from behind, else a mid-belt merge
    local b = DIRS[back + 1]
    local behind = Factory.at(f, e.x + b[1], e.y + b[2])
    local fedFromBehind = behind and behind.type == "conveyor" and behind.rot == e.rot
    if fedFromBehind then entry = 0.5 end
  end
  if not M.canAccept(e, entry) then return false end
  insertSorted(e, { id = id, p = entry, from = from or back })
  return true
end

M.UG_GAP = 5     -- tiles between a pair of underground belts (Level 2), like pipes

--- The underground belt paired with `e`: the next one along its facing, within
-- UG_GAP tiles, that faces back at it (an entrance faces where items go, its exit
-- faces back toward it). Nil if unpaired.
function M.partner(f, e)
  local d = DIRS[e.rot + 1]
  for k = 1, M.UG_GAP + 1 do
    local o = Factory.at(f, e.x + d[1] * k, e.y + d[2] * k)
    if o and o.type == "belt_ug" then
      if o.rot == (e.rot + 2) % 4 then return o end
    end
  end
  return nil
end

--- Put item `id` onto whatever is at (x, y), arriving from side `fromSide`.
local function putAt(f, x, y, id, fromSide, p)
  local n = Factory.at(f, x, y)
  if not n then return false end
  if n.type == "conveyor" then
    if n.rot == fromSide then return false end          -- head-on: can't enter
    return M.accept(f, n, id, fromSide, p or 0)
  elseif n.type == "core" then
    if not Factory.coreAccepts(f, id) then return false end   -- D112: a full Core backs the belt up
    Factory.receive(f, id)
    return true
  elseif Factory.def(n.type).ruin then                  -- D80: only what its current stage needs (D92: Landmarks too)
    return require("src.sim.ruins").accept(f, n, id)
  elseif n.type == "chest" then
    n.store = n.store or {}
    local total = 0
    for _, c in pairs(n.store) do total = total + c end
    if total >= M.CHEST_CAP then return false end
    n.store[id] = (n.store[id] or 0) + 1
    return true
  end
  return false
end
M.putAt = putAt

--- Deliver an item to whatever is at the end of a belt. Returns true if taken.
local function deliver(f, e, it, overshoot)
  local n, nx, ny = ahead(f, e)
  if not n then return false end
  local fromSide = (e.rot + 2) % 4         -- side of `n` the item enters from
  if n.type == "conveyor" then
    if n.rot == fromSide then return false end          -- head-on: can't enter
    return M.accept(f, n, it.id, fromSide, math.min(overshoot, M.SPACING * 0.5))
  elseif n.type == "belt_ug" then
    -- into an entrance's back: it comes up out of the exit, onto what's beyond
    if fromSide ~= (n.rot + 2) % 4 then return false end
    local out = M.partner(f, n)
    if not out then return false end
    local d = DIRS[e.rot + 1]
    return putAt(f, out.x + d[1], out.y + d[2], it.id, fromSide, 0)
  elseif n.type == "splitter" then
    -- in at the back, out of its left and right sides in turn (the other if one is full)
    if fromSide ~= (n.rot + 2) % 4 then return false end
    n.turn = n.turn or 0
    for k = 0, 1 do
      local side = (k + n.turn) % 2 == 0 and (n.rot + 3) % 4 or (n.rot + 1) % 4   -- left, right
      local d = DIRS[side + 1]
      if putAt(f, n.x + d[1], n.y + d[2], it.id, (side + 2) % 4, 0) then
        n.turn = (n.turn + k + 1) % 2
        return true
      end
    end
    return false
  elseif n.type == "junction" then
    -- pass straight through to the tile beyond
    local d = DIRS[e.rot + 1]
    local beyond = Factory.at(f, nx + d[1], ny + d[2])
    if beyond and beyond.type == "conveyor" and beyond.rot ~= fromSide then
      return M.accept(f, beyond, it.id, fromSide, 0)
    end
    return false
  elseif n.type == "core" then
    if not Factory.coreAccepts(f, it.id) then return false end
    Factory.receive(f, it.id)
    return true
  elseif Factory.def(n.type).ruin then
    return require("src.sim.ruins").accept(f, n, it.id)
  elseif n.type == "chest" then
    n.store = n.store or {}
    local total = 0
    for _, c in pairs(n.store) do total = total + c end
    if total >= M.CHEST_CAP then return false end
    n.store[it.id] = (n.store[it.id] or 0) + 1
    return true
  end
  return false     -- machines don't take items from belts pointing at them (D46: vacuum only)
end

function M.update(f, dt)
  local step0 = M.SPEED * dt
  for _, e in ipairs(order(f)) do
    local step = step0 * (e.tier or 1)             -- Fast Belts (tier 2, Level 2) move twice as fast
    local items = e.items
    if #items > 0 then
      for i = #items, 1, -1 do
        local it = items[i]
        local limit = (i == #items) and 1 or (items[i + 1].p - M.SPACING)
        if i == #items then
          it.p = it.p + step
        else
          it.p = math.min(it.p + step, limit)
        end
        if it.p < 0 then it.p = 0 end
      end
      local front = items[#items]
      if front.p >= 1 then
        if deliver(f, e, front, front.p - 1) then
          table.remove(items)
        else
          front.p = 1
          -- keep the queue behind the stalled item spaced
          for i = #items - 1, 1, -1 do
            items[i].p = math.min(items[i].p, items[i + 1].p - M.SPACING)
          end
        end
      end
    end
  end
end

--- Remove the first item on belt `e` that `want(id)` accepts. Returns its id, p.
function M.take(e, want)
  for i, it in ipairs(e.items) do
    if want(it.id) then
      table.remove(e.items, i)
      return it.id, it.p
    end
  end
end

M.firstP = firstP
return M
