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
local Research = require("src.sim.research")

local M = {}

M.SUCK_INTERVAL = 0.20   -- s between pulls
M.SPIT_INTERVAL = 0.30   -- s between spits
M.OUT_CAP = 4            -- output buffer before the machine reports "blocked"
M.IN_CRAFTS = 2          -- pull inputs for up to this many crafts ahead
M.LIBRARY_CAP = 10       -- Seed Library holds this many seeds
M.SMOG_PER_SEC = 1       -- smog per second while a dirty machine works (src/sim/smog.lua)

local DIRS = Factory.DIRS
M.MACHINES = { burner_drill = true, stone_furnace = true, fabricator = true, seed_library = true, stone_crusher = true,
               bloom_sprinkler = true,
               pebble_thrower = true, lamp = true, greenhouse = true, harvester = true }
M.HARVEST_RANGE = 2      -- tiles around a Harvester it reaches
M.HARVEST_EVERY = 1.0    -- s between plants it picks
M.LAMP_DARK = 0.25       -- lamps light up once it's this dark (f.dark, set by the play state)
M.AMMO_CAP = 6
M.BLOOM_CAP = 10         -- Minerals a Bloom Sprinkler holds
local f_research         -- the research being studied (set while libraries update)           -- ammo items a Pebble Thrower holds (src/sim/enemies.lua fires them)
local AMMO = { stone = true, iron_plate = true }

function M.isMachine(e) return M.MACHINES[e.type] == true end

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
  if not list or e.type == "burner_drill" then return nil end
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
  local s, out = e.size, {}
  for i = 0, s - 1 do
    if side == 0 then out[#out + 1] = { e.x + i, e.y - 1 }
    elseif side == 1 then out[#out + 1] = { e.x + s, e.y + i }
    elseif side == 2 then out[#out + 1] = { e.x + i, e.y + s }
    else out[#out + 1] = { e.x - 1, e.y + i } end
  end
  return out
end

local function total(t) local n = 0 for _, c in pairs(t) do n = n + c end return n end

--- Would machine `e` accept one `id` right now (as an input)?
function M.wants(e, id)
  init(e)
  if e.type == "seed_library" then                -- the seed the research wants (Pip or Sprout, Level 2)
    local want = (f_research and Research.wantsSeed(f_research)) or "pip_seed"
    return id == want and (e.inbuf[id] or 0) < M.LIBRARY_CAP
  end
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
-- richness (x1, x1.5, x2), so 4 plain tiles = 1.0, 3 = 0.75 ... 4 very rich = 2.0.
-- Returns item (or nil), speed, tiles of that ore, average richness.
function M.drillRate(f, x, y, size)
  local counts, rich, best, bestN = {}, {}, nil, 0
  for ty = y, y + size - 1 do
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
  return R.ORE_ITEM[best], rich[best] / (size * size), bestN, rich[best] / bestN
end

local function drillOre(f, e)
  local item, rate = M.drillRate(f, e.x, e.y, e.size)
  e.rate = rate
  return item, rate
end

local function useFuel(f, e, dt)
  local def = BUILDINGS[e.type]
  if not def.smog then return true end                    -- clean machines need no fuel
  if e.powered then return true end                       -- D80: run by a restored water wheel: clean
  if e.fuel <= 0 then
    if Factory.takeItem(f, "coal", 1) then e.fuel = e.fuel + (def.fuelPerCoal or R.FUEL_PER_COAL) else return false end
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
        Factory.receive(f, id); ok = true
      elseif dst.type == "ruin" then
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

--- Seed Library: study one seed at a time for the research queue.
local function study(f, e, dt, events)
  local r = f.research
  if e.progress > 0 then
    e.progress = e.progress + dt * (f.libraryMul or 1)   -- Library Speed upgrades (Level 2)
    e.status = "working"
    if e.progress >= Research.SEED_TIME then
      e.progress = 0
      if r and Research.current(r) then
        local done = Research.finishSeed(r)
        events[#events + 1] = { kind = "study", e = e }
        if done then events[#events + 1] = { kind = "research", e = e, tech = done } end
      else                                     -- research was un-queued mid-study: keep the seed
        if r then r.inflight = math.max(0, r.inflight - 1) end
        local seed = e.studying or "pip_seed"
        e.inbuf[seed] = (e.inbuf[seed] or 0) + 1
      end
    end
    return
  end
  local seed = r and Research.wantsSeed(r)
  if not seed then
    e.status = "noresearch"
  elseif (e.inbuf[seed] or 0) == 0 then
    e.status = "starved"
  elseif Research.canStart(r, seed) then
    e.inbuf[seed] = e.inbuf[seed] - 1
    e.studying = seed
    Research.startSeed(r)
    e.progress = dt
    e.status = "working"
  else
    e.status = "idle"                          -- other libraries already cover what's left
  end
end

--- Harvester: pick the nearest ripe plant in reach, replant it, keep the seeds.
local function harvest(f, e, dt, events)
  local Farm = require("src.sim.farm")
  if total(e.outbuf) >= M.OUT_CAP then e.status = "blocked"; return end
  e.progress = e.progress + dt
  if e.progress < M.HARVEST_EVERY then return end
  e.progress = 0
  local r = M.HARVEST_RANGE
  local cx, cy = e.x + e.size / 2, e.y + e.size / 2
  local best, bd
  for y = e.y - r, e.y + e.size - 1 + r do
    for x = e.x - r, e.x + e.size - 1 + r do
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

local function updateOne(f, e, dt, events)
  init(e)
  -- 1. vacuum intake from the back
  if e.type ~= "burner_drill" then
    e.suckT = e.suckT - dt
    if e.suckT <= 0 then
      e.suckT = 0
      if suck(f, e, events) then e.suckT = M.SUCK_INTERVAL end
    end
  end

  -- 2. work
  if e.type == "seed_library" then
    study(f, e, dt, events)
  elseif e.type == "harvester" then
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
    e.status = "blocked"
  else
    local r = M.recipe(e)
    local time, output, inputs
    if not r and e.type ~= "burner_drill" then
      e.status = "norecipe"                        -- a furnace or Greenhouse set to Nothing
    elseif e.type == "burner_drill" then
      local rate
      output, rate = drillOre(f, e)
      time = R.burner_drill.mine.time / math.max(rate, 0.01)   -- ore quality sets the pace (D69)
      time = time / ((e.tier or 1) * (f.drillMul or 1))         -- Geared Drill x2, Drill Speed upgrades
      if not output then e.status = "noore" end
    else
      output, time, inputs = r.output, r.time, r.inputs
    end
    if output then
      local ready = e.progress > 0
      if not ready and inputs then
        ready = true
        for id, n in pairs(inputs) do if (e.inbuf[id] or 0) < n then ready = false end end
      elseif not inputs then
        ready = true
      end
      if not ready then
        e.status = "starved"
      elseif not useFuel(f, e, dt) then
        e.status = "nofuel"
      else
        if e.progress == 0 and inputs then
          for id, n in pairs(inputs) do e.inbuf[id] = e.inbuf[id] - n end
        end
        -- greenhouses run on sunlight: half speed in the dark
        local speed = (e.type == "greenhouse") and 1 / (1 + (f.dark or 0)) or 1
        if e.type == "stone_furnace" then speed = speed * (e.tier or 1) * (f.furnaceMul or 1) end  -- Brick x2, upgrades
        if f.machineSpeed and f.machineSpeed[e.type] then speed = speed * f.machineSpeed[e.type] end   -- Level 0
        e.progress = e.progress + dt * speed
        e.status = "working"
        if e.progress >= time then
          e.progress = 0
          e.outbuf[output] = (e.outbuf[output] or 0) + (r and r.outputN or 1)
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
  if e.type == "seed_library" then
    local want = (f_research and Research.wantsSeed(f_research)) or "pip_seed"
    return { [want] = M.LIBRARY_CAP }
  end
  if e.type == "bloom_sprinkler" then return { minerals = M.BLOOM_CAP } end
  if e.type == "pebble_thrower" then return { stone = M.AMMO_CAP, iron_plate = M.AMMO_CAP } end
  local r = M.recipe(e)
  if not r or not r.inputs or next(r.inputs) == nil then return nil end
  local out = {}
  for id, n in pairs(r.inputs) do out[id] = n * M.HAND_LOAD_CRAFTS end
  return out
end

--- Move inputs from the Core into `e`, as many as it holds. Returns how many moved.
function M.loadFromCore(f, e)
  local caps = M.handLoadable(e)
  if not caps then return 0 end
  local moved = 0
  for id, cap in pairs(caps) do
    local room = cap - (e.inbuf[id] or 0)
    if e.type == "pebble_thrower" then room = M.AMMO_CAP - total(e.inbuf) end
    local n = math.max(0, math.min(room, Factory.count(f, id)))
    if n > 0 then
      Factory.takeItem(f, id, n)
      e.inbuf[id] = (e.inbuf[id] or 0) + n
      moved = moved + n
    end
  end
  return moved
end

--- Move everything waiting in `e`'s output to the Core. Returns how many moved.
function M.takeOutput(f, e)
  init(e)
  local moved = 0
  for id, n in pairs(e.outbuf) do
    for _ = 1, n do Factory.receive(f, id) end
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
  f_research = f.research
  if f.research then                           -- seeds being studied right now (survives save/load)
    local n = 0
    for _, e in ipairs(list) do if e.type == "seed_library" and (e.progress or 0) > 0 then n = n + 1 end end
    f.research.inflight = n
  end
  for _, e in ipairs(list) do updateOne(f, e, dt, events) end
end

return M
