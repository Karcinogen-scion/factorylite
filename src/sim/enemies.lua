--- The Blight's creatures, defenses and night waves (GDD §6, D2, D30). Pure Lua.
--
-- Smoglings walk a flow field toward your polluters (burning machines) or, if
-- there are none, the Core. They walk over belts but not through buildings:
-- when a building is in the way (a Bramble Hedge, a machine) they chew on it.
-- Pebble Throwers vacuum stone or iron plates from their back and throw
-- pebbles at the nearest creature in range. Positions are world pixels.

local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local BUILDINGS = require("data.buildings")
local Rng = require("src.gen.rng")

local M = {}

local T = 16
M.KINDS = {
  -- playtest #3 (Gold was no threat): tougher, harder-hitting, a little quicker
  smogling = { hp = 5, speed = 30, damage = 2, hitEvery = 1.0 },   -- a 2x2 machine lasts 8 s per Smogling
}
M.FLOW_EVERY = 2.0       -- s between flow-field rebuilds (or when the layout changes)
M.TURRET = { range = 5.5 * T, every = 0.8, damage = 2, shotsPerItem = 4, speed = 170, maxShots = 40 }
M.AMMO = { stone = true, iron_plate = true }
M.OBSTACLE_COST = 10     -- creatures path around buildings when it's cheap to
M.HEDGE_COST = 16

function M.new(seed, saved)
  local en = { list = {}, nextId = 1, shots = {}, pending = {}, rng = Rng.new(seed or 1),
               flow = nil, flowVersion = -1, flowT = 0, spawned = 0, killed = 0 }
  if saved then
    for _, s in ipairs(saved.list or {}) do
      M.spawn(en, s.kind, s.x, s.y)
      en.list[#en.list].hp = s.hp
    end
    for _, p in ipairs(saved.pending or {}) do en.pending[#en.pending + 1] = p end
    en.spawned, en.killed = saved.spawned or 0, saved.killed or 0
  end
  return en
end

function M.serialize(en)
  local list, pending = {}, {}
  for _, e in ipairs(en.list) do
    list[#list + 1] = { kind = e.kind, x = math.floor(e.x), y = math.floor(e.y), hp = e.hp }
  end
  for _, p in ipairs(en.pending) do pending[#pending + 1] = p end
  return { list = list, pending = pending, spawned = en.spawned, killed = en.killed }
end

function M.spawn(en, kind, x, y)
  local k = M.KINDS[kind]
  local e = { id = en.nextId, kind = kind, x = x, y = y, hp = k.hp * (en.strength or 1), atkT = k.hitEvery,
              ox = en.rng:range(-4, 4), oy = en.rng:range(-4, 4), flash = 0, t = en.rng:range(0, 1) }
  en.nextId = en.nextId + 1
  en.list[#en.list + 1] = e
  en.spawned = en.spawned + 1
  return e
end

--- Queue `n` creatures to come out of `heart` over `spread` seconds.
function M.sendFrom(en, heart, n, spread)
  for i = 1, n do
    en.pending[#en.pending + 1] = { t = (i - 1) * (spread or 0.8) + en.rng:range(0, 0.4),
                                    hx = heart.x, hy = heart.y, kind = "smogling" }
  end
end

--- Max health of a building.
function M.maxHp(e) return BUILDINGS[e.type].hp or 10 end

function M.damage(en, e, n, events)
  e.hp = e.hp - n
  e.flash = 0.12
  if e.hp <= 0 and not e.dead then
    e.dead = true
    en.killed = en.killed + 1
    events[#events + 1] = { kind = "killed", x = e.x, y = e.y, enemy = e }
  end
end

-- Flow field -------------------------------------------------------------------

local function targets(f)
  local list = {}
  for _, e in pairs(f.entities) do
    if BUILDINGS[e.type].smog then list[#list + 1] = e end      -- polluters, working or not
  end
  if #list == 0 and f.core then list[1] = f.core end
  return list
end

-- Binary heap on (dist, index), kept in two parallel arrays (no per-entry tables).
local function push(hd, hi, d, i)
  local n = #hd + 1
  hd[n], hi[n] = d, i
  while n > 1 do
    local p = (n - n % 2) / 2
    if hd[p] <= hd[n] then break end
    hd[p], hd[n] = hd[n], hd[p]
    hi[p], hi[n] = hi[n], hi[p]
    n = p
  end
end
local function pop(hd, hi)
  local d, i = hd[1], hi[1]
  local last = #hd
  hd[1], hi[1] = hd[last], hi[last]
  hd[last], hi[last] = nil, nil
  local size, n = last - 1, 1
  while true do
    local l = n * 2
    if l > size then break end
    local m = n
    if hd[l] < hd[m] then m = l end
    if l + 1 <= size and hd[l + 1] < hd[m] then m = l + 1 end
    if m == n then break end
    hd[m], hd[n] = hd[n], hd[m]
    hi[m], hi[n] = hi[n], hi[m]
    n = m
  end
  return d, i
end

--- Cost of stepping onto tile (x, y) for a creature (nil = impassable).
local function enterCost(f, w, x, y)
  if World.tile(w, x, y) == World.WATER then return nil end
  local id = f.occ[y * w.w + x + 1]
  if not id then return 1 end
  local e = f.entities[id]
  if BUILDINGS[e.type].walkable then return 1 end
  return e.type == "bramble_hedge" and M.HEDGE_COST or M.OBSTACLE_COST
end

--- Distance field (tiles -> cost) from the target buildings outward, and the
-- set of target building ids.
function M.buildFlow(f)
  local w = f.world
  local dist, ids = {}, {}
  local hd, hi = {}, {}
  local W, H, tiles, occ, ents = w.w, w.h, w.tiles, f.occ, f.entities
  local WATER = World.WATER
  for _, e in ipairs(targets(f)) do
    ids[e.id] = true
    for ty = e.y, e.y + e.h - 1 do
      for tx = e.x, e.x + e.w - 1 do
        local i = ty * w.w + tx + 1
        dist[i] = 0
        push(hd, hi, 0, i)
      end
    end
  end
  while #hd > 0 do
    local d, i = pop(hd, hi)
    if d <= (dist[i] or math.huge) then
      local x = (i - 1) % W
      local y = (i - 1 - x) / W
      -- a creature on this tile came from a neighbour: cost of entering *this* tile
      local c = 1
      if d > 0 then
        local id = occ[i]
        if id then
          local t = ents[id].type
          if not BUILDINGS[t].walkable then c = (t == "bramble_hedge") and M.HEDGE_COST or M.OBSTACLE_COST end
        end
      end
      for k = 1, 4 do
        local dd = World.DIRS[k]
        local nx, ny = x + dd[1], y + dd[2]
        if nx >= 0 and ny >= 0 and nx < W and ny < H then
          local ni = ny * W + nx + 1
          if tiles[ni] ~= WATER then
            local nd = d + c
            if nd < (dist[ni] or math.huge) then dist[ni] = nd; push(hd, hi, nd, ni) end
          end
        end
      end
    end
  end
  return dist, ids
end

local function flowDist(en, w, x, y)
  if not World.inBounds(w, x, y) then return math.huge end
  return en.flow[y * w.w + x + 1] or math.huge
end

-- Creatures -------------------------------------------------------------------

local function updateCreature(en, f, e, dt, events)
  local w, k = f.world, M.KINDS[e.kind]
  e.t = e.t + dt
  e.flash = math.max(0, e.flash - dt)
  local tx, ty = math.floor(e.x / T), math.floor(e.y / T)
  -- choose the neighbouring tile that's closest to a target
  if not e.next or (e.next.x == tx and e.next.y == ty and math.abs(e.x - (tx * T + 8 + e.ox)) < 2
                    and math.abs(e.y - (ty * T + 8 + e.oy)) < 2) then
    -- cost of a step = entering that tile + its distance onward (targets cost 1: that's where we bite)
    local best, bd = nil, math.huge
    for _, d in ipairs(World.DIRS) do
      local nx, ny = tx + d[1], ty + d[2]
      if World.inBounds(w, nx, ny) then
        local id = f.occ[ny * w.w + nx + 1]
        local c = (id and en.targetIds[id]) and 1 or enterCost(f, w, nx, ny)
        if c then
          local nd = flowDist(en, w, nx, ny) + c
          if nd < bd then best, bd = { x = nx, y = ny }, nd end
        end
      end
    end
    e.next = best or { x = tx, y = ty }
  end
  local nx, ny = e.next.x, e.next.y
  local id = f.occ[ny * w.w + nx + 1]
  local b = id and f.entities[id]
  if b and not BUILDINGS[b.type].walkable then
    -- something's in the way (or it's the target): chew on it
    e.biting = b.id
    e.atkT = e.atkT - dt
    if e.atkT <= 0 then
      e.atkT = k.hitEvery
      b.hp = (b.hp or M.maxHp(b)) - k.damage * (en.strength or 1)
      b.hitT = 0.2
      events[#events + 1] = { kind = "hit", e = b, x = e.x, y = e.y }
      if b.hp <= 0 then
        if b.type == "core" then
          b.hp = 0
          if not b.fallen then b.fallen = true; events[#events + 1] = { kind = "corefall" } end
        else
          Factory.removeEntity(f, b)                   -- destroyed: its kit is lost
          events[#events + 1] = { kind = "destroyed", e = b }
        end
      end
    end
    return
  end
  e.biting = nil
  -- a ripe plant underfoot gets eaten (D63)
  local Farm = require("src.sim.farm")
  local here = Farm.tile(f, tx, ty)
  if here and Farm.ripe(here.crop) then
    here.crop = nil
    events[#events + 1] = { kind = "eaten", x = tx, y = ty }
  end
  local gx, gy = nx * T + 8 + e.ox, ny * T + 8 + e.oy
  local dx, dy = gx - e.x, gy - e.y
  local d = math.sqrt(dx * dx + dy * dy)
  local step = k.speed * dt
  if d <= step or d == 0 then e.x, e.y = gx, gy
  else e.x, e.y = e.x + dx / d * step, e.y + dy / d * step end
  e.face = dx < 0 and -1 or (dx > 0 and 1 or (e.face or 1))
end

-- Pebble Throwers ----------------------------------------------------------------

local function nearestEnemy(en, x, y, range)
  local best, bd = nil, range * range
  for _, c in ipairs(en.list) do
    if not c.dead then
      local d = (c.x - x) ^ 2 + (c.y - y) ^ 2
      if d <= bd then best, bd = c, d end
    end
  end
  return best
end
M.nearest = nearestEnemy

local function updateTurret(en, f, e, dt, events)
  e.shots = e.shots or 0
  e.cool = math.max(0, (e.cool or 0) - dt)
  e.firingT = math.max(0, (e.firingT or 0) - dt)
  local cx, cy = e.x * T + e.w * 8, e.y * T + e.h * 8 - 1
  local target = nearestEnemy(en, cx, cy, M.TURRET.range)
  if not target then return end
  e.aim = math.atan2(target.y - cy, target.x - cx)
  if e.cool > 0 then return end
  if e.shots <= 0 then
    for id in pairs(M.AMMO) do
      if (e.inbuf[id] or 0) > 0 then
        e.inbuf[id] = e.inbuf[id] - 1
        e.shots = e.shots + M.TURRET.shotsPerItem
        break
      end
    end
  end
  if e.shots <= 0 then return end
  e.shots = e.shots - 1
  e.cool = M.TURRET.every
  e.firingT = 1.5
  en.shots[#en.shots + 1] = { x = cx + math.cos(e.aim) * 10, y = cy + math.sin(e.aim) * 10, target = target.id,
                              tx = target.x, ty = target.y }
  events[#events + 1] = { kind = "throw", e = e, x = cx, y = cy }
end

local function byId(en, id)
  for _, c in ipairs(en.list) do if c.id == id then return c end end
end

local function updateShots(en, dt, events)
  local keep = {}
  for _, s in ipairs(en.shots) do
    local c = byId(en, s.target)
    if c and not c.dead then s.tx, s.ty = c.x, c.y end
    local dx, dy = s.tx - s.x, s.ty - s.y
    local d = math.sqrt(dx * dx + dy * dy)
    local step = M.TURRET.speed * dt
    if d <= step then
      if c and not c.dead then M.damage(en, c, M.TURRET.damage, events) end
      events[#events + 1] = { kind = "pebble", x = s.tx, y = s.ty }
    else
      s.x, s.y = s.x + dx / d * step, s.y + dy / d * step
      keep[#keep + 1] = s
    end
  end
  en.shots = keep
end

-- Waves (Gold) ----------------------------------------------------------------------

--- Night `n` falls: the Hearts send waves (D2: stronger each night; playtest #3/#4:
-- more waves and more creatures as the nights go on).
--   waves:  waves + wavesPerNight * (n - 1)       (3, 5, 7 ...)
--   wave k: base + perNight * (n - 1) + add * floor((n - 1) / every) + perWave * (k - 1) creatures (+ jitter)
--   spread over `span` seconds of the night (at most `gap` apart)
-- Returns the total, the first wave's size and the number of waves.
function M.nightWave(en, hearts, n, cfg)
  local wcfg = cfg.wave or { base = 2, perNight = 2, jitter = 1 }
  if #hearts == 0 then return 0 end
  local waves = (wcfg.waves or 1) + (wcfg.wavesPerNight or 0) * (n - 1)
  local gap = math.min(wcfg.gap or 60, (wcfg.span or 1e9) / waves)
  local size = wcfg.base + (wcfg.perNight or 0) * (n - 1)
    + (wcfg.add or 0) * math.floor((n - 1) / (wcfg.every or 1))   -- D107: +2 every second night
  local total = 0
  for k = 1, waves do
    local count = size + (wcfg.perWave or 0) * (k - 1) + en.rng:int(0, wcfg.jitter or 0)
    for i = 1, count do
      local h = hearts[(i - 1) % #hearts + 1]
      en.pending[#en.pending + 1] = { t = 2 + (k - 1) * gap + (i - 1) * 0.7 + en.rng:range(0, 0.5),
                                      hx = h.x, hy = h.y, kind = "smogling",
                                      wave = i == 1 and k or nil, waves = waves }
    end
    total = total + count
  end
  return total, size, waves
end

local function spawnPending(en, f, dt, events)
  local keep = {}
  local w = f.world
  for _, p in ipairs(en.pending) do
    p.t = p.t - dt
    if p.t <= 0 then
      -- come out of the Heart onto a land tile next to it
      local x, y = p.hx, p.hy
      local placed = false
      for r = 2, 6 do                                 -- D107: never on water, however wet the Heart is
        for _ = 1, 12 do
          local cx, cy = p.hx + en.rng:int(-r, r), p.hy + en.rng:int(-r, r)
          if World.inBounds(w, cx, cy) and World.tile(w, cx, cy) ~= World.WATER and not f.occ[cy * w.w + cx + 1] then
            x, y, placed = cx, cy, true; break
          end
        end
        if placed then break end
      end
      local e = M.spawn(en, p.kind, x * T + 8, y * T + 8)
      events[#events + 1] = { kind = "spawn", enemy = e, x = e.x, y = e.y }
      if p.wave then events[#events + 1] = { kind = "wave", n = p.wave, of = p.waves } end
    else
      keep[#keep + 1] = p
    end
  end
  en.pending = keep
end

--- D107: some buildings (Bramble Hedges) heal themselves by day.
local function regrow(f, dt)
  if (f.dark or 0) >= 0.25 then return end
  for _, e in pairs(f.entities) do
    local r = e.hp and BUILDINGS[e.type] and BUILDINGS[e.type].regen
    if r and not e.fallen then
      e.hp = e.hp + r * dt
      if e.hp >= M.maxHp(e) then e.hp = nil end
    end
  end
end

--- One fixed step: spawns, flow field, creatures, turrets, pebbles.
function M.update(en, f, dt, events)
  spawnPending(en, f, dt, events)
  regrow(f, dt)
  if #en.list > 0 then
    en.flowT = en.flowT - dt
    if not en.flow or en.flowVersion ~= f.version or en.flowT <= 0 then
      en.flow, en.targetIds = M.buildFlow(f)
      en.flowVersion, en.flowT = f.version, M.FLOW_EVERY
      for _, c in ipairs(en.list) do c.next = nil end
    end
    for _, c in ipairs(en.list) do if not c.dead then updateCreature(en, f, c, dt, events) end end
  end
  for _, e in pairs(f.entities) do
    if e.type == "pebble_thrower" and e.inbuf then updateTurret(en, f, e, dt, events) end
  end
  updateShots(en, dt, events)
  local alive = {}
  for _, c in ipairs(en.list) do if not c.dead then alive[#alive + 1] = c end end
  en.list = alive
end

return M
