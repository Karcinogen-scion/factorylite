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

--- The land tile the Blight creeps onto next: next to the Blight, free of
-- buildings and water, and as smoggy as possible.
local function pickFrontier(b, world, f, smog)
  local best, bestScore
  for ty = 0, world.h - 1 do
    for tx = 0, world.w - 1 do
      if not World.blight(world, tx, ty) and World.tile(world, tx, ty) ~= World.WATER
         and not (f.occ[ty * world.w + tx + 1]) then
        local touches = false
        for _, d in ipairs(DIRS) do
          if World.blight(world, tx + d[1], ty + d[2]) then touches = true; break end
        end
        if touches then
          local score = Smog.at(smog, tx, ty)
          for _, d in ipairs(DIRS) do
            score = score + 0.25 * Smog.at(smog, tx + d[1] * Smog.CELL, ty + d[2] * Smog.CELL)
          end
          score = score + b.rng:random() * 0.05
          if not bestScore or score > bestScore then best, bestScore = { x = tx, y = ty }, score end
        end
      end
    end
  end
  return best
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
  local n = 0
  -- each tile costs a little more than the last, so the Blight can't run away
  while n < M.MAX_SPREAD and b.creep >= M.tileCost(b) do
    local t = pickFrontier(b, world, f, smog)
    if not t then b.creep = 0; break end
    b.creep = b.creep - M.tileCost(b)
    World.setBlight(world, t.x, t.y, true)
    b.added[#b.added + 1] = t.y * world.w + t.x + 1
    events[#events + 1] = { kind = "spread", x = t.x, y = t.y }
    n = n + 1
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
