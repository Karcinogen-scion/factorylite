--- The Blight (GDD §6, D2). Peaceful (Bronze): static scenery.
-- Creeping (Silver, and Gold): smog the Blight absorbs (src/sim/smog.lua) makes
-- it grow one tile at a time toward the smoggiest land, and makes the nearest
-- Blight Heart angry; an angry Heart sends Smoglings at your polluters
-- (src/sim/enemies.lua). Buildings (Bramble Hedges above all) stop it. Pure Lua.

local World = require("src.sim.world")
local Rng = require("src.gen.rng")
local Smog = require("src.sim.smog")

local M = {}

M.PEACEFUL, M.CREEPING, M.WAVES = 1, 2, 3
M.MAX_SPREAD = 6       -- tiles per smog step, at most
M.WITHER = 0.25        -- health a second lost by a building standing on Blight (D63)

--- mode: 1..3 (the run's difficulty). cfg: the level's `threats` table.
function M.new(world, mode, cfg, seed, saved)
  local b = { mode = mode or 1, cfg = cfg or {}, rng = Rng.new(seed or 1), added = {}, creep = 0, hearts = {} }
  for i, h in ipairs(world.hearts or {}) do b.hearts[i] = { x = h.x, y = h.y, anger = 0 } end
  if saved then
    for _, idx in ipairs(saved.added or {}) do
      local x, y = (idx - 1) % world.w, math.floor((idx - 1) / world.w)
      World.setBlight(world, x, y, true)
      b.added[#b.added + 1] = idx
    end
    b.creep = saved.creep or 0
    for i, a in ipairs(saved.anger or {}) do if b.hearts[i] then b.hearts[i].anger = a end end
    for i, c in ipairs(saved.cool or {}) do if b.hearts[i] then b.hearts[i].cool = c end end
  end
  return b
end

function M.serialize(b)
  local added, anger, cool = {}, {}, {}
  for i, v in ipairs(b.added) do added[i] = v end
  for i, h in ipairs(b.hearts) do anger[i] = math.floor(h.anger * 100) / 100; cool[i] = h.cool or 0 end
  return { added = added, creep = b.creep, anger = anger, cool = cool }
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

--- Up to `n` land tiles the Blight creeps onto next: next to the Blight, free
-- of buildings and water, smoggiest first. One pass over the Blight's own
-- tiles (not the whole map) per step, so it stays cheap on the handheld.
local function pickFrontier(b, world, f, smog, n)
  local W, H, tiles, blight = world.w, world.h, world.tiles, world.blightMap
  local seen, cands = {}, {}
  for i = 1, #blight do
    if blight[i] then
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
          if not blight[j] and not seen[j] and tiles[j] ~= World.WATER and not blocked then
            seen[j] = true
            local score = Smog.at(smog, nx, ny)
            for kk = 1, 4 do
              local dd = DIRS[kk]
              score = score + 0.25 * Smog.at(smog, nx + dd[1] * Smog.CELL, ny + dd[2] * Smog.CELL)
            end
            cands[#cands + 1] = { x = nx, y = ny, s = score + b.rng:random() * 0.05 }
          end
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
  for i, fed in ipairs(smog.fed) do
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
