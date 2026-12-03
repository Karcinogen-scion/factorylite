--- Machines: vacuum intake from the back, crafting, fuel from the Core, spout
-- output from the front (D42, D46). Pure Lua.
--
-- Each machine gets: inbuf/outbuf (item -> count), progress (s), fuel (s),
-- status ("working", "starved", "blocked", "nofuel", "noore", "idle", "noresearch").
-- Seed Libraries study one seed at a time for f.research (src/sim/research.lua).
-- `events` collects things the renderer/audio react to (suction, spits, crafts).

local Factory = require("src.sim.factory")
local Belts = require("src.sim.belts")
local World = require("src.sim.world")
local R = require("data.recipes")
local BUILDINGS = require("data.buildings")

local M = {}

M.SUCK_INTERVAL = 0.20   -- s between pulls
M.SPIT_INTERVAL = 0.30   -- s between spits
M.OUT_CAP = 4            -- output buffer before the machine reports "blocked"
M.IN_CRAFTS = 2          -- pull inputs for up to this many crafts ahead
M.SMOG_PER_SEC = 1       -- smog per second while a dirty machine works (src/sim/smog.lua)

local DIRS = Factory.DIRS
M.MACHINES = { burner_drill = true, electric_drill = true, stone_furnace = true, fabricator = true, stone_crusher = true,
               bloom_sprinkler = true,
               pebble_thrower = true, lamp = true, greenhouse = true, harvester = true,
               flower_bed = true }
M.HARVEST_RANGE = 2      -- tiles around a Harvester it reaches
M.HARVEST_EVERY = 1.0    -- s between plants it picks
M.LAMP_DARK = 0.25       -- lamps light up once it's this dark (f.dark, set by the play state)
M.AMMO_CAP = 6
M.BLOOM_CAP = 10         -- Minerals a Bloom Sprinkler holds
-- ammo items a Pebble Thrower holds (src/sim/enemies.lua fires them)
local AMMO = { stone = true, iron_plate = true }

function M.isMachine(e) return M.MACHINES[e.type] == true end

--- Drills mine the ore under them (Burner Drill, Geared Drill, Electric Drill, D89).
local function isDrill(e) return e.type == "burner_drill" or e.type == "electric_drill" end
M.isDrill = isDrill

local function init(e)
  if e.suckT then return end
  -- fields may already exist (restored from a save, or filled before the first tick)
  e.inbuf, e.outbuf = e.inbuf or {}, e.outbuf or {}
  e.progress, e.fuel = e.progress or 0, e.fuel or 0
  e.status = e.status or "idle"
  e.suckT, e.spitT, e.rr = 0, 0, 0
end
M.init = init

--- The recipe a machine is running (nil for drills / libraries, and for a
-- furnace or Greenhouse set to Nothing).
function M.recipe(e)
  local list = R[e.type]
  if not list or isDrill(e) then return nil end
  if e.type == "fabricator" then
    for _, r in ipairs(list) do if r.id == e.recipe then return r end end
    for _, r in ipairs(list) do if not r.part then return r end end   -- a new one makes conveyor kits
  end
  if BUILDINGS[e.type].selector then
    if e.recipe == nil then return list[1] end    -- a machine from an old save (D70)
    for _, r in ipairs(list) do if r.id == e.recipe then return r end end
    return nil                                     -- "none": waiting for you to pick
  end
  return list[1]
end

--- The choices in a furnace's or Greenhouse's list (D70): "none", then every
-- recipe that's available (`r.requires(f)`, if set).
function M.choices(f, e)
  local out = { "none" }
  for _, r in ipairs(R[e.type] or {}) do
    if not r.requires or r.requires(f) then out[#out + 1] = r.id end
  end
  return out
end

--- Pick a recipe ("none" for Nothing). Loaded inputs go back to the Core.
function M.setRecipe(f, e, id)
  init(e)
  if e.recipe == id then return false end
  for item, n in pairs(e.inbuf) do
    if n > 0 then Factory.addItem(f, item, n); e.inbuf[item] = 0 end
  end
  e.recipe, e.progress = id, 0
  return true
end

--- Tiles just behind (back edge) or in front (front edge) of a machine.
function M.edgeTiles(e, side)
  local w, h, out = e.w or e.size, e.h or e.size, {}
  for i = 0, ((side % 2 == 0) and w or h) - 1 do
    if side == 0 then out[#out + 1] = { e.x + i, e.y - 1 }
    elseif side == 1 then out[#out + 1] = { e.x + w, e.y + i }
    elseif side == 2 then out[#out + 1] = { e.x + i, e.y + h }
    else out[#out + 1] = { e.x - 1, e.y + i } end
  end
  return out
end

local function total(t) local n = 0 for _, c in pairs(t) do n = n + c end return n end

--- Would machine `e` accept one `id` right now (as an input)?
function M.wants(e, id)
  init(e)
  if e.type == "bloom_sprinkler" then            -- Minerals by belt (Level 2)
    return id == "minerals" and (e.inbuf[id] or 0) < M.BLOOM_CAP
  end
  if e.type == "pebble_thrower" then
    return AMMO[id] == true and total(e.inbuf) < M.AMMO_CAP
  end
  local r = M.recipe(e)
  if not r or not r.inputs[id] then return false end
  return (e.inbuf[id] or 0) < r.inputs[id] * M.IN_CRAFTS
end

--- What a drill at (x, y) would mine, and how fast (D69). It mines the most
-- common minable ore under it; each of its tiles with that ore counts by its
-- richness, 25% each (D112): 4 tiles at 1.0 = 100%, a 3x3 Electric Drill on 9 = 225%.
-- Returns item (or nil), speed, tiles of that ore, average richness.
function M.drillRate(f, x, y, size, h)
  h = h or size                                      -- (w, h for a non-square drill, D98)
  local counts, rich, best, bestN = {}, {}, nil, 0
  for ty = y, y + h - 1 do
    for tx = x, x + size - 1 do
      local o = World.ore(f.world, tx, ty)
      if o > 0 and (not f.minable or f.minable[o]) then
        counts[o] = (counts[o] or 0) + 1
        rich[o] = (rich[o] or 0) + World.richness(f.world, tx, ty)
        if counts[o] > bestN then best, bestN = o, counts[o] end
      end
    end
  end
  if not best then return nil, 0, 0, 1 end
  local avg = rich[best] / bestN
  if best == World.STONE then                         -- D107: stone comes as scattered boulders, so a
    return R.ORE_ITEM[best], avg * size * h * M.PER_TILE, bestN, avg   -- drill on any of it runs as if covered
  end
  return R.ORE_ITEM[best], rich[best] * M.PER_TILE, bestN, avg
end

M.PER_TILE = 0.25

--- Seconds per item at 100% for a drill mining `item` (D112). Level 0: 2 s for all.
function M.mineTime(f, item)
  if f.classic then return R.burner_drill.mine.time end
  return R.burner_drill.mine.byItem[item] or R.burner_drill.mine.time
end

--- Fuel is used per item made (D112): a slower machine burns slower, so an item costs
-- the Coal (and smog) it did before the rebalance.
function M.fuelScale(f, e)
  if f.classic then return 1 end
  if isDrill(e) then return R.burner_drill.mine.time / M.mineTime(f, e.mining or "coal") end
  if e.type == "stone_furnace" then return 1 / M.FURNACE_SLOW end
  return 1
end
M.FURNACE_SLOW = 10 / 3 -- furnaces are this much slower than before (Level 0 keeps the old speed)

--- A drill has made one `item`: the richest tile of it under the drill wears a little.
function M.wear(f, e, item)
  local best, bx, by
  for ty = e.y, e.y + (e.h or e.size) - 1 do
    for tx = e.x, e.x + (e.w or e.size) - 1 do
      local o = World.ore(f.world, tx, ty)
      if o > 0 and R.ORE_ITEM[o] == item then
        local r = World.richness(f.world, tx, ty)
        if not best or r > best then best, bx, by = r, tx, ty end
      end
    end
  end
  if bx then World.mine(f.world, bx, by) end
end

local function drillOre(f, e)
  local item, rate = M.drillRate(f, e.x, e.y, e.w, e.h)
  e.rate = rate
  return item, rate
end

local function useFuel(f, e, dt)
  local def = BUILDINGS[e.type]
  if not def.smog then return true end                    -- clean machines need no fuel
  if e.fuel <= 0 then
    if Factory.takeItem(f, "coal", 1) then
      e.fuel = e.fuel + (def.fuelPerCoal or R.FUEL_PER_COAL)
      f.coalBurned = (f.coalBurned or 0) + 1         -- (Clean Power counts this, D92)
    else return false end
  end
  e.fuel = e.fuel - dt
  local smog = (def.smogRate or M.SMOG_PER_SEC) * dt
  f.smog = f.smog + smog
  e.emitted = (e.emitted or 0) + smog                     -- collected by src/sim/smog.lua
  return true
end

--- The tiles a machine sucks from: just behind it, and with Reach 2 (Long
-- Suction, D36) the row behind that too, so two belts side by side both feed it.
function M.intakeTiles(e)
  if not BUILDINGS[e.type].rotates then           -- no facing (Bloom Sprinkler): any side
    local out = {}
    for side = 0, 3 do for _, t in ipairs(M.edgeTiles(e, side)) do out[#out + 1] = t end end
    return out
  end
  local back = (e.rot + 2) % 4
  local out = M.edgeTiles(e, back)
  if (e.reach or 1) >= 2 then
    local d = Factory.DIRS[back + 1]
    local n = #out
    for i = 1, n do out[#out + 1] = { out[i][1] + d[1], out[i][2] + d[2] } end
  end
  return out
end

local function suck(f, e, events)
  for _, t in ipairs(M.intakeTiles(e)) do
    local src = Factory.at(f, t[1], t[2])
    if src and src.type == "conveyor" then
      local id = Belts.take(src, function(i) return M.wants(e, i) end)
      if id then
        e.inbuf[id] = (e.inbuf[id] or 0) + 1
        events[#events + 1] = { kind = "suck", e = e, item = id, x = t[1], y = t[2] }
        return true
      end
    elseif src and src.type == "chest" and src.store then
      for id, n in pairs(src.store) do
        if n > 0 and M.wants(e, id) then
          src.store[id] = n - 1
          e.inbuf[id] = (e.inbuf[id] or 0) + 1
          events[#events + 1] = { kind = "suck", e = e, item = id, x = t[1], y = t[2] }
          return true
        end
      end
    end
  end
  return false
end

--- Try to put one `id` out of the front of `e`. Returns true on success.
local function spitOne(f, e, id, events)
  local front = e.rot
  local tiles = M.edgeTiles(e, front)
  local n = #tiles
  for k = 0, n - 1 do
    local i = (e.rr + k) % n + 1
    local t = tiles[i]
    local dst = Factory.at(f, t[1], t[2])
    local ok = false
    if dst then
      if dst.type == "conveyor" then
        local intoUs = (dst.rot + 2) % 4 == front    -- belt points back at the spout
        if not intoUs then ok = Belts.accept(f, dst, id, (front + 2) % 4) end
      elseif dst.type == "core" then
        if Factory.coreAccepts(f, id) then Factory.receive(f, id); ok = true
        else e.coreFull = true end                -- D112: resting, not broken
      elseif BUILDINGS[dst.type].ruin then           -- a ruin or a Landmark
        ok = require("src.sim.ruins").accept(f, dst, id)
      elseif dst.type == "chest" then
        dst.store = dst.store or {}
        if total(dst.store) < Belts.CHEST_CAP then dst.store[id] = (dst.store[id] or 0) + 1; ok = true end
      elseif M.isMachine(dst) and dst.id ~= e.id and M.wants(dst, id) then
        dst.inbuf[id] = (dst.inbuf[id] or 0) + 1; ok = true      -- straight into the next machine
      end
    end
    if ok then
      e.rr = i
      events[#events + 1] = { kind = "spit", e = e, item = id, x = t[1], y = t[2] }
      return true
    end
  end
  return false
end

-- (D81: the Seed Library is gone; research is spent in the Core, src/sim/research.lua)

--- Harvester: pick the nearest ripe plant in reach, replant it, keep the seeds.
local function harvest(f, e, dt, events)
  local Farm = require("src.sim.farm")
  if total(e.outbuf) >= M.OUT_CAP then e.status = "blocked"; return end
  e.progress = e.progress + dt
  if e.progress < M.HARVEST_EVERY then return end
  e.progress = 0
  local r = M.HARVEST_RANGE
  local cx, cy = e.x + e.w / 2, e.y + e.h / 2
  local best, bd
  for y = e.y - r, e.y + e.h - 1 + r do
    for x = e.x - r, e.x + e.w - 1 + r do
      local t = Farm.tile(f, x, y)
      if t and Farm.ripe(t.crop) then
        local d = (x + 0.5 - cx) ^ 2 + (y + 0.5 - cy) ^ 2
        if not bd or d < bd then best, bd = { x, y }, d end
      end
    end
  end
  if not best then e.status = "idle"; return end
  local seed, n = Farm.harvest(f, best[1], best[2], true)
  e.outbuf[seed] = (e.outbuf[seed] or 0) + n
  e.status = "working"
  events[#events + 1] = { kind = "harvest", e = e, x = best[1], y = best[2], item = seed }
end

--- How fast `e` works right now, as a multiple of its recipe's time (the sim and
-- the building menu share this, so the menu's "every X s" is the truth).
function M.speed(f, e)
  local def = BUILDINGS[e.type]
  local speed = (e.type == "greenhouse") and 1 / (1 + (f.dark or 0)) or 1   -- greenhouses: half speed in the dark
  if def.power then speed = speed * (e.powerRatio or 0) end                 -- a short network runs slower
  if e.type == "stone_furnace" then speed = speed * (e.tier or 1) * (f.furnaceMul or 1) end  -- Brick x2, upgrades
  if e.type == "stone_furnace" and f.classic then speed = speed * M.FURNACE_SLOW end         -- Level 0: the old speed
  return speed
end

--- One cycle of `e`: seconds of work at speed 1, what it makes, how many, and what
-- it takes. nil if it makes nothing (no recipe, no ore, or not a crafting machine).
function M.cycle(f, e)
  if isDrill(e) then
    local item, rate = drillOre(f, e)
    if not item then return nil end
    e.mining = item
    local time = M.mineTime(f, item) / math.max(rate, 0.01)            -- ore quality sets the pace (D69, D112)
    return time / ((e.tier or 1) * (f.drillMul or 1)), item, 1, nil     -- Geared Drill x2, Drill Speed upgrades
  end
  local r = M.recipe(e)
  if not r then return nil end
  return r.time, r.output, r.outputN or 1, r.inputs
end

local function updateOne(f, e, dt, events)
  init(e)
  -- 1. vacuum intake from the back
  if not isDrill(e) then
    e.suckT = e.suckT - dt
    if e.suckT <= 0 then
      e.suckT = 0
      if suck(f, e, events) then e.suckT = M.SUCK_INTERVAL end
    end
  end

  -- 2. work
  if e.type == "harvester" then
    harvest(f, e, dt, events)
  elseif e.type == "bloom_sprinkler" then        -- waters and fertilizes in src/sim/water.lua
  elseif e.type == "lamp" then                   -- lit at night, for free (D79)
    e.status = (f.dark or 0) < M.LAMP_DARK and "idle" or "working"
  elseif e.type == "pebble_thrower" then
    -- firing is done by src/sim/enemies.lua; here we just report
    if (e.firingT or 0) > 0 then e.status = "working"
    elseif total(e.inbuf) == 0 and (e.shots or 0) == 0 then e.status = "starved"
    else e.status = "idle" end
  elseif total(e.outbuf) >= M.OUT_CAP then
    e.status = e.type == "flower_bed" and "idle" or (e.coreFull and "corefull" or "blocked")   -- (D91, D112)
  else
    local time, output, outN, inputs = M.cycle(f, e)
    e.wantsPower = nil
    if not output then e.status = isDrill(e) and "noore" or "norecipe" end   -- (a furnace or Greenhouse set to Nothing)
    if output then
      local ready = e.progress > 0
      if not ready and inputs then
        ready = true
        for id, n in pairs(inputs) do if (e.inbuf[id] or 0) < n then ready = false end end
      elseif not inputs then
        ready = true
      end
      local def = BUILDINGS[e.type]
      if ready and def.power then e.wantsPower = true end   -- D89: asks its network for power
      if not ready then
        e.status = "starved"
      elseif def.power and (e.powerRatio or 0) <= 0 then
        e.status = "nopower"
      elseif not def.power and not useFuel(f, e, dt * M.fuelScale(f, e)) then
        e.status = "nofuel"
      else
        if e.progress == 0 and inputs then
          for id, n in pairs(inputs) do e.inbuf[id] = e.inbuf[id] - n end
        end
        e.progress = e.progress + dt * M.speed(f, e)
        e.status = "working"
        if e.progress >= time then
          e.progress = 0
          e.outbuf[output] = (e.outbuf[output] or 0) + outN
          if isDrill(e) then M.wear(f, e, output) end            -- D112: the ore wears down
          events[#events + 1] = { kind = "craft", e = e, item = output }
        end
      end
    end
  end

  -- 3. spout output from the front
  e.spitT = e.spitT - dt
  if e.spitT <= 0 then
    e.spitT = 0
    for id, n in pairs(e.outbuf) do
      if n > 0 and spitOne(f, e, id, events) then
        e.coreFull = nil
        e.outbuf[id] = n - 1
        e.spitT = M.SPIT_INTERVAL
        break
      end
    end
  end
end

-- Hand-loading (D64: you start with nothing, so the first machines are fed by hand)
M.HAND_LOAD_CRAFTS = 10   -- load up to this many crafts' worth of input

--- What `e` can be hand-loaded with: item -> how many it can hold.
function M.handLoadable(e)
  init(e)
  if e.type == "bloom_sprinkler" then return { minerals = M.BLOOM_CAP } end
  if e.type == "pebble_thrower" then return { stone = M.AMMO_CAP, iron_plate = M.AMMO_CAP } end
  local r = M.recipe(e)
  if not r or not r.inputs or next(r.inputs) == nil then return nil end
  local out = {}
  for id, n in pairs(r.inputs) do out[id] = n * M.HAND_LOAD_CRAFTS end
  return out
end

--- How many more `id` fit in `e` (0 if it doesn't take it).
function M.room(e, id)
  local caps = M.handLoadable(e)
  if not caps or not caps[id] then return 0 end
  if e.type == "pebble_thrower" then return math.max(0, M.AMMO_CAP - total(e.inbuf)) end   -- one shared magazine
  return math.max(0, caps[id] - (e.inbuf[id] or 0))
end

--- Put up to `n` `id` from the Core into `e` (nil: as many as fit). Returns how many moved.
function M.loadItem(f, e, id, n)
  local k = math.max(0, math.min(n or math.huge, M.room(e, id), Factory.count(f, id)))
  if k > 0 then
    Factory.takeItem(f, id, k)
    e.inbuf[id] = (e.inbuf[id] or 0) + k
  end
  return k
end

--- Move inputs from the Core into `e`, as many as it holds. Returns how many moved.
function M.loadFromCore(f, e)
  local caps = M.handLoadable(e)
  if not caps then return 0 end
  local ids = {}
  for id in pairs(caps) do ids[#ids + 1] = id end
  table.sort(ids)                                  -- (a stable order for the shared magazine)
  local moved = 0
  for _, id in ipairs(ids) do moved = moved + M.loadItem(f, e, id) end
  return moved
end

--- Move everything waiting in `e`'s output to the Core. Returns how many moved.
function M.takeOutput(f, e)
  init(e)
  local moved = 0
  for id, n in pairs(e.outbuf) do
    for _ = 1, n do Factory.receive(f, id, true) end      -- (by hand: may go over the cap)
    moved = moved + n
    e.outbuf[id] = 0
  end
  return moved
end

--- Machines in a stable order, cached until the layout changes.
local function machineList(f)
  if f.machineList and f.machineListVersion == f.version then return f.machineList end
  local list = {}
  for _, e in ipairs(Factory.list(f)) do if M.MACHINES[e.type] then list[#list + 1] = e end end
  f.machineList, f.machineListVersion = list, f.version
  return list
end

function M.update(f, dt, events)
  local list = machineList(f)
  for _, e in ipairs(list) do updateOne(f, e, dt, events) end
end

return M
