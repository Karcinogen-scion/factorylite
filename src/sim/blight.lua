--- The Blight (GDD §6, D2, D68). It's hungry for the minerals in the soil and
-- grows out of its Blight Hearts.
--   * It only spreads from Blight still connected to a Heart, onto the land it
--     likes best: prepared ground (wet + fertilized, nothing growing), then
--     farmland, then grass; never onto withered ground (already eaten) or water.
--   * Blight cut off from its Heart dies back into withered ground, a tile a second.
-- Peaceful (Bronze): Hearts sleep, nothing spreads. Creeping (Silver, and Gold):
-- smog the Blight absorbs (src/sim/smog.lua) makes it grow and makes the nearest
-- Heart angry; an angry Heart sends Smoglings at your polluters
-- (src/sim/enemies.lua). Bramble Hedges (and the Core) stop it. Pure Lua.

local World = require("src.sim.world")
local Rng = require("src.gen.rng")
local Smog = require("src.sim.smog")

local M = {}

M.PEACEFUL, M.CREEPING, M.WAVES = 1, 2, 3
M.MAX_SPREAD = 6       -- tiles per smog step, at most
M.WITHER = 0.25        -- health a second lost by a building standing on Blight (D63)
M.DECAY_EVERY = 1.0    -- s per tile a cut-off patch dies back (D68: matches grass spreading)

--- mode: 1..3 (the run's difficulty). cfg: the level's `threats` table.
function M.new(world, mode, cfg, seed, saved)
  local b = { mode = mode or 1, cfg = cfg or {}, rng = Rng.new(seed or 1), added = {}, creep = 0, hearts = {},
              cured = {} }
  local curedSet = {}
  for _, i in ipairs(saved and saved.cured or {}) do curedSet[i] = true; b.cured[#b.cured + 1] = i end
  for i, h in ipairs(world.hearts or {}) do                -- (cured Hearts stay cured, D86)
    if not curedSet[i] then b.hearts[#b.hearts + 1] = { x = h.x, y = h.y, anger = 0, idx = i } end
  end
  b.decayT = 0
  if saved then
    local n = world.w * world.h
    if saved.blightMask then                        -- D68: the whole map (it shrinks too now)
      world.blightMap = World.unpackMask(saved.blightMask, n)
      world.smogCover = nil                         -- (the smog grid recounts the Blight)
      world.blightVersion = (world.blightVersion or 0) + 1
      world.witheredMap = World.unpackMask(saved.witheredMask or "", n)
    end
    for _, idx in ipairs(saved.added or {}) do
      local x, y = (idx - 1) % world.w, math.floor((idx - 1) / world.w)
      if not saved.blightMask then World.setBlight(world, x, y, true) end
      b.added[#b.added + 1] = idx
    end
    b.decayT = saved.decayT or 0
    b.creep = saved.creep or 0
    for _, h in ipairs(b.hearts) do               -- by each Heart's place in the world's list
      h.anger = (saved.angerBy or {})[tostring(h.idx)] or (saved.anger or {})[h.idx] or 0
      h.cool = (saved.coolBy or {})[tostring(h.idx)] or (saved.cool or {})[h.idx]
    end
  end
  return b
end

function M.serialize(b, world)
  local added, anger, cool, cured = {}, {}, {}, {}
  for i, v in ipairs(b.added) do added[i] = v end
  for _, h in ipairs(b.hearts) do
    anger[tostring(h.idx)] = math.floor(h.anger * 100) / 100; cool[tostring(h.idx)] = h.cool or 0
  end
  for i, v in ipairs(b.cured) do cured[i] = v end
  local out = { added = added, creep = b.creep, angerBy = anger, coolBy = cool, decayT = b.decayT, cured = cured }
  if world then
    local n = world.w * world.h
    out.blightMask = World.packMask(world.blightMap, n)
    out.witheredMask = World.packMask(world.witheredMap or {}, n)
  end
  return out
end

--- Cure the Heart at or next to (x, y) with a Remedy (D86): its whole patch turns
-- back into grassland (withered ground stays withered), and any other Heart in
-- the same patch is cured with it. Returns the Hearts cured and the tiles healed
-- ({x, y} list), or nil if there's no Heart there.
function M.cure(b, world, x, y)
  local target
  for _, h in ipairs(b.hearts) do
    if math.abs(h.x - x) <= 1 and math.abs(h.y - y) <= 1 then target = h; break end
  end
  if not target then return nil end
  local W, H, blight = world.w, world.h, world.blightMap
  local seen, stack, tiles = {}, {}, {}
  local start = target.y * W + target.x + 1
  seen[start] = true; stack[1] = start
  while #stack > 0 do
    local i = stack[#stack]; stack[#stack] = nil
    local tx = (i - 1) % W
    local ty = (i - 1 - tx) / W
    if blight[i] then tiles[#tiles + 1] = { tx, ty } end
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local nx, ny = tx + d[1], ty + d[2]
      local j = ny * W + nx + 1
      if nx >= 0 and ny >= 0 and nx < W and ny < H and blight[j] and not seen[j] then seen[j] = true; stack[#stack + 1] = j end
    end
  end
  for _, t in ipairs(tiles) do World.setBlight(world, t[1], t[2], false) end
  local keep, cured = {}, {}
  for _, h in ipairs(b.hearts) do
    if h == target or seen[h.y * W + h.x + 1] then cured[#cured + 1] = h; b.cured[#b.cured + 1] = h.idx
    else keep[#keep + 1] = h end
  end
  b.hearts = keep
  return cured, tiles
end

--- Which Blight tiles are still connected to a Heart: index -> true.
function M.connected(b, world)
  local W, H, blight = world.w, world.h, world.blightMap
  local seen, stack = {}, {}
  for _, h in ipairs(b.hearts) do
    local i = h.y * W + h.x + 1
    if blight[i] and not seen[i] then seen[i] = true; stack[#stack + 1] = i end
  end
  while #stack > 0 do
    local i = stack[#stack]; stack[#stack] = nil
    local x = (i - 1) % W
    local y = (i - 1 - x) / W
    if x > 0 and blight[i - 1] and not seen[i - 1] then seen[i - 1] = true; stack[#stack + 1] = i - 1 end
    if x < W - 1 and blight[i + 1] and not seen[i + 1] then seen[i + 1] = true; stack[#stack + 1] = i + 1 end
    if y > 0 and blight[i - W] and not seen[i - W] then seen[i - W] = true; stack[#stack + 1] = i - W end
    if y < H - 1 and blight[i + W] and not seen[i + W] then seen[i + W] = true; stack[#stack + 1] = i + W end
  end
  return seen
end

--- Cut-off Blight dies back into withered ground: one tile a second for each
-- cut-off patch, from its edges inward (D68). Runs in every difficulty.
-- Adds {kind="decay", x, y} events. Returns how many tiles died.
function M.decay(b, world, dt, events)
  b.decayT = (b.decayT or 0) + dt
  if b.decayT < M.DECAY_EVERY then return 0 end
  b.decayT = b.decayT - M.DECAY_EVERY
  -- nothing cut off last time, and the Blight hasn't changed since: skip the whole-map
  -- scan (playtest: big maps stuttered once a second)
  if b.decayClean and b.decayClean == (world.blightVersion or 0) and b.decayHearts == #b.hearts then return 0 end
  local W, H, blight = world.w, world.h, world.blightMap
  local live = M.connected(b, world)
  local done, died = {}, 0
  for i = 1, W * H do
    if blight[i] and not live[i] and not done[i] then
      -- this cut-off patch: flood it, and pick a tile on its edge to die
      local stack, edge = { i }, nil
      done[i] = true
      while #stack > 0 do
        local j = stack[#stack]; stack[#stack] = nil
        local x = (j - 1) % W
        local y = (j - 1 - x) / W
        local open = false
        for _, d in ipairs(World.DIRS) do
          local nx, ny = x + d[1], y + d[2]
          if nx >= 0 and ny >= 0 and nx < W and ny < H then
            local k = ny * W + nx + 1
            if blight[k] then
              if not done[k] then done[k] = true; stack[#stack + 1] = k end
            else
              open = true
            end
          else
            open = true
          end
        end
        if open and (not edge or j < edge) then edge = j end
      end
      edge = edge or i
      local x = (edge - 1) % W
      local y = (edge - 1 - x) / W
      World.setWithered(world, x, y, true)
      events[#events + 1] = { kind = "decay", x = x, y = y }
      died = died + 1
    end
  end
  if died == 0 then b.decayClean, b.decayHearts = world.blightVersion or 0, #b.hearts else b.decayClean = nil end
  return died
end

--- 0..1: how close the angriest Heart is to sending Smoglings (HUD meter).
function M.anger(b)
  local a = 0
  for _, h in ipairs(b.hearts) do a = math.max(a, h.anger / (b.cfg.anger or 1)) end
  return math.min(1, a)
end

--- Creep needed for the next tile.
function M.tileCost(b)
  return 1 + #b.added * (b.cfg.creepGrowth or 0.05)
end

local function nearestHeart(b, tx, ty)
  local best, bd
  for _, h in ipairs(b.hearts) do
    local d = (h.x - tx) ^ 2 + (h.y - ty) ^ 2
    if not bd or d < bd then best, bd = h, d end
  end
  return best
end

local DIRS = World.DIRS

-- How much the Blight wants a tile (D68): prepared ground (wet + fertilized,
-- nothing growing) most, then farmland, then grass.
local function appetite(f, i)
  if require("src.sim.regrow").preparedAt(f, i) then return 3 end   -- withered, but watered and fed
  local t = f.farm and f.farm.tiles[i]
  if t then
    if t.wet and t.fert and not t.crop then return 3 end
    return 2
  end
  return 1
end
M.appetite = appetite

--- Up to `n` land tiles the Blight creeps onto next: next to Blight that's still
-- connected to a Heart, free of water, withered ground and Hedges; the tastiest
-- land first, then the smoggiest. One pass over the Blight's own tiles (not the
-- whole map) per step, so it stays cheap on the handheld.
local function pickFrontier(b, world, f, smog, n)
  local W, H, tiles, blight = world.w, world.h, world.tiles, world.blightMap
  local withered = world.witheredMap or {}
  local live = M.connected(b, world)
  local seen, cands = {}, {}
  for i in pairs(live) do
    local x = (i - 1) % W
    local y = (i - 1 - x) / W
    for k = 1, 4 do
      local d = DIRS[k]
      local nx, ny = x + d[1], y + d[2]
      if nx >= 0 and ny >= 0 and nx < W and ny < H then
        local j = ny * W + nx + 1
        -- D63: it creeps under buildings too, but Bramble Hedges hold it back (and the Core)
        local occ = f.occ[j] and f.entities[f.occ[j]]
        local blocked = occ and (occ.type == "bramble_hedge" or occ.type == "core")
        local prepared = withered[j] and require("src.sim.regrow").preparedAt(f, j)
        if not blight[j] and not seen[j] and tiles[j] ~= World.WATER and (not withered[j] or prepared)
           and not blocked then
          seen[j] = true
          local score = Smog.at(smog, nx, ny)
          for kk = 1, 4 do
            local dd = DIRS[kk]
            score = score + 0.25 * Smog.at(smog, nx + dd[1] * Smog.CELL, ny + dd[2] * Smog.CELL)
          end
          cands[#cands + 1] = { x = nx, y = ny, s = appetite(f, j) * 1e6 + score + b.rng:random() * 0.05 }
        end
      end
    end
  end
  table.sort(cands, function(a, c) return a.s > c.s end)
  local out = {}
  for k = 1, math.min(n, #cands) do out[k] = cands[k] end
  return out
end

--- After each smog step. Adds events: {kind="spread", x, y}, {kind="attack", heart, n}.
function M.update(b, world, f, smog, events)
  if b.mode < M.CREEPING then return end
  local cfg = b.cfg
  local boost = f.blightMul or 1                     -- D90: storms feed it twice as fast
  for i, fed in ipairs(smog.fed) do
    fed = fed * boost
    if fed > 0 then
      b.creep = b.creep + fed * (cfg.creepPerSmog or 0.5)
      local cx = ((i - 1) % smog.cw + 0.5) * Smog.CELL
      local cy = (math.floor((i - 1) / smog.cw) + 0.5) * Smog.CELL
      local h = nearestHeart(b, cx, cy)
      if h then h.anger = h.anger + fed end
    end
  end
  -- each tile costs a little more than the last, so the Blight can't run away
  local growth = b.cfg.creepGrowth or 0.05
  local want, budget, cost = 0, b.creep, M.tileCost(b)
  while want < M.MAX_SPREAD and budget >= cost + want * growth do
    budget = budget - (cost + want * growth)
    want = want + 1
  end
  if want > 0 then
    local picks = pickFrontier(b, world, f, smog, want)
    if #picks == 0 then b.creep = 0 end
    for _, t in ipairs(picks) do
      b.creep = b.creep - M.tileCost(b)
      World.setBlight(world, t.x, t.y, true)
      if f.regrow then f.regrow.prep[t.y * world.w + t.x + 1] = nil end   -- it ate the prepared ground
      b.added[#b.added + 1] = t.y * world.w + t.x + 1
      events[#events + 1] = { kind = "spread", x = t.x, y = t.y }
      local Farm = require("src.sim.farm")
      if Farm.tile(f, t.x, t.y) then                -- crops wither, the farmland is lost
        Farm.clear(f, t.x, t.y)
        events[#events + 1] = { kind = "withered", x = t.x, y = t.y }
      end
    end
  end
  -- buildings standing on Blight wither (lose health; repair them or move them)
  local Factory = require("src.sim.factory")
  for _, e in ipairs(Factory.list(f)) do
    if e.type ~= "core" and e.type ~= "bramble_hedge" then
      local on = false
      for ty = e.y, e.y + e.size - 1 do
        for tx = e.x, e.x + e.size - 1 do if World.blight(world, tx, ty) then on = true end end
      end
      if on then
        local Enemies = require("src.sim.enemies")
        e.hp = (e.hp or Enemies.maxHp(e)) - M.WITHER
        if not e.blighted then events[#events + 1] = { kind = "withering", e = e } end
        e.blighted = true
        if e.hp <= 0 then
          Factory.removeEntity(f, e)
          events[#events + 1] = { kind = "destroyed", e = e }
        end
      end
    end
  end
  local size = cfg.attackSize or { 1, 2 }
  for _, h in ipairs(b.hearts) do
    h.cool = math.max(0, (h.cool or 0) - 1)
    if cfg.anger and h.anger >= cfg.anger then
      if h.cool <= 0 then
        h.anger = h.anger - cfg.anger
        h.cool = cfg.attackCooldown or 90
        events[#events + 1] = { kind = "attack", heart = h, n = b.rng:int(size[1], size[2]) }
      else
        h.anger = cfg.anger                    -- full: waiting for the cooldown
      end
    end
  end
end

return M
