--- Factory state: placed buildings on the grid, the Core's storage, its kits
-- and the hand-craft queue (D32, D43, D44). Pure Lua.
--
-- Rotation `rot` is 0..3 = N, E, S, W: a belt's direction of travel, or a
-- machine's *front* (its spout, D46). Its back is the opposite side.

local World = require("src.sim.world")
local BUILDINGS = require("data.buildings")
local ITEMS = require("data.items")

local M = {}

-- seconds per hand-crafted kit (D44): one beat of the music (a dotted quarter of
-- 6/8 at 270 eighths a minute, 0.67 s), so a run of kits plays in time (playtest)
local MUSIC = require("assets.music.music")
M.CRAFT_TIME = 3 * 60 / MUSIC.bpm
M.DIRS = World.DIRS       -- index rot+1 -> {dx, dy}

function M.new(world, level)
  local f = {
    world = world,
    entities = {},       -- id -> entity
    occ = {},            -- tile index -> entity id
    nextId = 1,
    items = {},          -- Core storage: item id -> count
    kits = {},           -- building id -> count
    queue = {},          -- hand-craft queue: list of building ids
    craftT = 0,          -- progress of queue[1], seconds
    version = 0,         -- bumped whenever the layout changes (belt order cache)
    smog = 0,            -- total smog emitted (Stage 8 spreads it)
  }
  f.classic = level and level.classicSpeeds or nil   -- D112: Level 0 keeps the old drill and furnace speeds
  for k, n in pairs(level and level.startingKits or {}) do f.kits[k] = n end
  for k, n in pairs(level and level.startingItems or {}) do f.items[k] = n end
  f.farm = { tiles = {}, harvested = 0 }            -- farmland (src/sim/farm.lua)
  f.regrow = require("src.sim.regrow").new()        -- regrowing withered ground (Level 2)
  -- the Core itself is an entity so nothing can be built on it
  if world.core then
    f.core = M.add(f, "core", world.core.x, world.core.y, 0)
  end
  if level then                                     -- D80: the map's ruins (a restored save brings its own)
    for _, r in ipairs(world.ruins or {}) do
      local d = require("data.ruins")[r.kind]
      local e = M.add(f, (d and d.size == 4) and "landmark" or "ruin", r.x, r.y, 0)   -- (4x4: Landmarks, the Fountain)
      e.ruin, e.stage, e.got, e.found = r.kind, 0, {}, r.visible or nil
      if r.scale and r.scale ~= 1 then e.scale = r.scale end                       -- D113
    end
  end
  return f
end

-- Entities -----------------------------------------------------------------------

function M.def(type) return BUILDINGS[type] end

--- The building an entity was built as (its kit): a Fast Belt, not "conveyor".
function M.kind(e) return e.kitType or e.type end

function M.at(f, x, y)
  if not World.inBounds(f.world, x, y) then return nil end
  local id = f.occ[World.index(f.world, x, y)]
  return id and f.entities[id] or nil
end

--- A building's footprint in tiles for a rotation: w, h (D98). A non-square one
-- (data `w` x `h`, as it stands facing north) turns on its side for east and west.
function M.dims(type, rot)
  local def = BUILDINGS[type]
  local w, h = def.w or def.size, def.h or def.size
  if (rot or 0) % 2 == 1 then return h, w end
  return w, h
end

--- Is a building of this type non-square?
function M.oblong(type)
  local def = BUILDINGS[type]
  return def.w ~= nil and def.w ~= def.h
end

--- Add an entity without any checks (used by placement and by loading saves).
-- e.w, e.h: its footprint now; e.size: the longer side (for things that only need a rough size).
function M.add(f, type, x, y, rot)
  local def = BUILDINGS[type]
  local w, h = M.dims(type, rot)
  local e = { id = f.nextId, type = def.placesAs or type, x = x, y = y, rot = rot or 0, w = w, h = h, size = math.max(w, h) }
  if def.placesAs then e.kitType, e.tier = type, def.tier end   -- a tier-2 building (Level 2)
  f.nextId = f.nextId + 1
  f.version = f.version + 1
  if e.type == "conveyor" then e.items = {} end
  if type == "chest" then e.store = {} end
  if def.selector then e.recipe = "none" end      -- furnaces and Greenhouses start on Nothing (D70)
  f.entities[e.id] = e
  f.touched = f.touched or {}                       -- tiles built on since the play state last looked (trees clear)
  for ty = y, y + h - 1 do
    for tx = x, x + w - 1 do
      local i = World.index(f.world, tx, ty)
      f.occ[i] = e.id
      f.touched[#f.touched + 1] = i
    end
  end
  return e
end

--- Change a building's rotation (belts re-order when they turn). A non-square
-- building turns on its side, so its footprint changes: it only turns if the new
-- footprint is free (same top-left corner). Returns true if it turned.
function M.setRot(f, e, rot)
  if e.rot == rot then return true end
  local w, h = M.dims(e.kitType or e.type, rot)
  if w ~= e.w then
    for ty = e.y, e.y + h - 1 do
      for tx = e.x, e.x + w - 1 do
        if not World.inBounds(f.world, tx, ty) then return false end
        local o = M.at(f, tx, ty)
        if o and o ~= e then return false end
      end
    end
    for ty = e.y, e.y + e.h - 1 do
      for tx = e.x, e.x + e.w - 1 do f.occ[World.index(f.world, tx, ty)] = nil end
    end
    e.w, e.h = w, h
    for ty = e.y, e.y + h - 1 do
      for tx = e.x, e.x + w - 1 do f.occ[World.index(f.world, tx, ty)] = e.id end
    end
  end
  e.rot = rot
  f.version = f.version + 1
  return true
end

function M.removeEntity(f, e)
  f.version = f.version + 1
  for ty = e.y, e.y + (e.h or e.size) - 1 do
    for tx = e.x, e.x + (e.w or e.size) - 1 do f.occ[World.index(f.world, tx, ty)] = nil end
  end
  f.entities[e.id] = nil
end

--- Iterate entities in a stable order (by id).
function M.list(f)
  local out = {}
  for _, e in pairs(f.entities) do out[#out + 1] = e end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end

-- Core storage & kits ---------------------------------------------------------

-- "kit:<building>" means a kit in the kit store: higher-tier kits are crafted
-- from the tier below (Level 2, D70), so recipes can ask for kits.
local function store(f, item)
  local kit = item:match("^kit:(.+)$")
  if kit then return f.kits, kit end
  return f.items, item
end
function M.count(f, item) local s, k = store(f, item); return s[k] or 0 end
function M.addItem(f, item, n) local s, k = store(f, item); s[k] = (s[k] or 0) + n end
function M.takeItem(f, item, n)
  local s, k = store(f, item)
  if (s[k] or 0) < n then return false end
  s[k] = s[k] - n
  return true
end

--- A display name for an item or kit id.
function M.itemName(id)
  local kit = id:match("^kit:(.+)$")
  if kit then return BUILDINGS[kit].name end
  return ITEMS[id] and ITEMS[id].name or (id:gsub("_", " "):gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end))
end

function M.kitCount(f, type) return f.kits[type] or 0 end

--- The Core holds at most CAP of each item (D112, playtest #8). Belts, machines,
-- hand-mining and harvesting stop at it (a full Core backs the belt up, and the
-- machines rest without burning Coal). Building kits aren't capped. What you put
-- back by hand (a removed building's contents, a chest or machine emptied) may go
-- over, so nothing is ever lost. An accepted Request's item is still taken when the
-- Core is full: the Archivist takes it (f.reqWant, set by the play state).
M.CAP = 100

--- Can the Core take one more `id` from a belt or a machine?
function M.coreAccepts(f, id)
  if id:match("^kit:") then return true end
  if M.count(f, id) < M.CAP then return true end
  return f.reqWant ~= nil and (f.reqWant[id] or 0) > 0
end

--- Room for `id` in the Core (math.huge for kits).
function M.room(f, id)
  if id:match("^kit:") then return math.huge end
  return math.max(0, M.CAP - M.count(f, id))
end

--- Something arrives at the Core: kits ("kit:<building>") go to the kit store.
-- `byHand`: put back by hand, so it may go over the cap.
function M.receive(f, id, byHand)
  f.delivered = f.delivered or {}
  f.delivered[id] = (f.delivered[id] or 0) + 1      -- belted/spat into the Core (for goals)
  local kit = id:match("^kit:(.+)$")
  if kit then f.kits[kit] = (f.kits[kit] or 0) + 1; return end
  if not byHand and M.count(f, id) >= M.CAP and f.reqWant and (f.reqWant[id] or 0) > 0 then
    f.reqWant[id] = f.reqWant[id] - 1               -- the Archivist takes it for the Request
    return
  end
  M.addItem(f, id, 1)
end

--- Everything a building holds (belt items, chest contents, machine buffers),
-- as a list of item ids. Used when deconstructing: it all goes to the Core.
function M.contents(e)
  local out = {}
  for _, it in ipairs(e.items or {}) do out[#out + 1] = it.id end
  for _, store in ipairs({ e.store, e.inbuf, e.outbuf }) do
    for id, n in pairs(store or {}) do for _ = 1, n do out[#out + 1] = id end end
  end
  return out
end

--- Can the Core afford one kit of `type`? Returns ok, missingItemId.
function M.canAfford(f, type)
  for item, n in pairs(BUILDINGS[type].kit or {}) do
    if M.count(f, item) < n then return false, item end
  end
  return true
end

--- Queue one kit for hand-crafting. Resources are paid *now*, when you order (D44).
-- Returns ok, reason.
function M.queueCraft(f, type)
  local def = BUILDINGS[type]
  if not def or not def.kit then return false, "Can't craft" end
  local ok, missing = M.canAfford(f, type)
  if not ok then return false, "Need " .. M.itemName(missing) end
  for item, n in pairs(def.kit) do M.takeItem(f, item, n) end
  f.queue[#f.queue + 1] = type
  return true
end

--- Cancel the last queued kit of `type` (refunds its resources).
function M.cancelCraft(f, type)
  for i = #f.queue, 1, -1 do
    if f.queue[i] == type then
      table.remove(f.queue, i)
      if i == 1 then f.craftT = 0 end
      for item, n in pairs(BUILDINGS[type].kit) do M.addItem(f, item, n) end
      return true
    end
  end
  return false
end

--- Advance the hand-craft queue. Returns a list of kits finished this step.
function M.update(f, dt)
  local done = {}
  dt = dt * (f.tempo or 1)              -- D101: crafting keeps time with the music, slower at night
  while #f.queue > 0 and dt > 0 do
    local need = M.CRAFT_TIME - f.craftT
    if dt >= need then
      dt = dt - need
      local type = table.remove(f.queue, 1)
      f.kits[type] = (f.kits[type] or 0) + 1
      f.craftT = 0
      done[#done + 1] = type
    else
      f.craftT = f.craftT + dt
      dt = 0
    end
  end
  if #f.queue == 0 then f.craftT = 0 end
  return done
end

-- Save / load ------------------------------------------------------------------------

function M.serialize(f)
  if f.water then require("src.sim.water").prepareSave(f) end   -- pipes carry their share of water
  local ents = {}
  for _, e in ipairs(M.list(f)) do
    if e.type ~= "core" then
      local st = { items = e.items, store = e.store, inbuf = e.inbuf, outbuf = e.outbuf,
                   progress = e.progress, recipe = e.recipe, fuel = e.fuel, hp = e.hp, shots = e.shots,
                   water = e.water, reach = e.reach, ruin = e.ruin, stage = e.stage, got = e.got, found = e.found, met = e.met, scale = e.scale, brewT = e.brewT,
                   charge = e.charge, paint = e.paint }
      ents[#ents + 1] = { e.kitType or e.type, e.x, e.y, e.rot, st }
    end
  end
  return { entities = ents, items = f.items, kits = f.kits, queue = f.queue, craftT = f.craftT, smog = f.smog,
           delivered = f.delivered, farm = f.farm and require("src.sim.farm").serialize(f.farm) or nil,
           handMined = f.handMined, mined = f.world.mined, regrow = f.regrow and require("src.sim.regrow").serialize(f.regrow) or nil,
           upgrades = f.upgrades, cleared = f.cleared }
end

function M.restore(world, data)
  local f = M.new(world, nil)
  for _, r in ipairs(data.entities or {}) do
    -- (D98: a building whose size changed and no longer fits goes back to the Hotbar)
    local fits = BUILDINGS[r[1]] ~= nil
    if fits then
      local w, h = M.dims(r[1], r[4])
      for ty = r[3], r[3] + h - 1 do
        for tx = r[2], r[2] + w - 1 do
          if not World.inBounds(world, tx, ty) or M.at(f, tx, ty) then fits = false end
        end
      end
      if not fits then f.refunded = f.refunded or {}; f.refunded[r[1]] = (f.refunded[r[1]] or 0) + 1 end
    end
    if fits then
      local e = M.add(f, r[1], r[2], r[3], r[4])
      local st = r[5] or {}
      for k, v in pairs(st) do e[k] = v end
      if e.ruin and e.met == nil and (e.stage or 0) > 0 then e.met = true end   -- (older saves: you've been there)
      -- saves from before the selectors (D70) have no recipe: those machines keep running
      -- their old (first) recipe
      if BUILDINGS[r[1]].selector and st.recipe == nil then e.recipe = nil end
    end
  end
  for k, v in pairs(data.items or {}) do f.items[k] = v end
  for k, v in pairs(data.kits or {}) do                -- (a building that no longer exists drops out, D81)
    if BUILDINGS[k] then f.kits[k] = v end
  end
  for k, n in pairs(f.refunded or {}) do f.kits[k] = (f.kits[k] or 0) + n end
  for i, v in ipairs(data.queue or {}) do f.queue[i] = v end
  f.craftT = data.craftT or 0
  f.smog = data.smog or 0
  f.delivered = data.delivered or {}
  f.farm = require("src.sim.farm").new(data.farm)
  f.handMined = data.handMined or {}
  if data.mined then                                  -- D112: how worn each ore tile is (keys may be strings)
    f.world.mined = {}
    for k, n in pairs(data.mined) do f.world.mined[tonumber(k)] = n end
  end
  f.regrow = require("src.sim.regrow").new(data.regrow)
  f.upgrades = data.upgrades
  f.cleared = data.cleared or {}
  return f
end

return M
