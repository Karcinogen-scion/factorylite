--- Smog (GDD §6, TECH §5): a coarse grid of cells, CELL x CELL tiles each.
-- Burners add smog to their cell while they work; once a second it diffuses to
-- neighbouring cells and is absorbed by the land: a little by grass, more by
-- trees, and a lot by the Blight, which is fed by it (that's what makes the
-- Blight creep and its Hearts angry, src/sim/blight.lua). Pure Lua.

local World = require("src.sim.world")

local M = {}

M.CELL = 4            -- tiles per cell side
M.STEP = 1.0          -- seconds between diffusion steps
M.DIFFUSE = 0.12      -- share that moves to each neighbour per step
M.ABSORB_LAND = 0.02  -- share a plain land cell absorbs per step
M.ABSORB_TREE = 0.01  -- extra per tree in the cell
M.ABSORB_WATER = 0.004
M.ABSORB_BLIGHT = 0.10 -- extra for a fully blighted cell (scaled by its blight share)

function M.new(world, saved)
  local s = { cw = math.ceil(world.w / M.CELL), ch = math.ceil(world.h / M.CELL), v = {}, fed = {},
              trees = {}, acc = 0, total = 0, any = true }
  for i = 1, s.cw * s.ch do s.v[i] = 0; s.fed[i] = 0; s.trees[i] = 0 end
  for _, d in ipairs(world.decor or {}) do
    if d.kind == "tree" then
      local i = M.cellIndex(s, d.x, d.y)
      s.trees[i] = s.trees[i] + 1
    end
  end
  if saved and saved.v then
    for i, x in ipairs(saved.v) do if s.v[i] then s.v[i] = x end end
  end
  return s
end

function M.serialize(s)
  local v = {}
  for i, x in ipairs(s.v) do v[i] = math.floor(x * 100 + 0.5) / 100 end
  return { v = v }
end

--- Cell index for tile (tx, ty).
function M.cellIndex(s, tx, ty)
  local cx = math.max(0, math.min(s.cw - 1, math.floor(tx / M.CELL)))
  local cy = math.max(0, math.min(s.ch - 1, math.floor(ty / M.CELL)))
  return cy * s.cw + cx + 1
end

function M.at(s, tx, ty) return s.v[M.cellIndex(s, tx, ty)] end

function M.emit(s, tx, ty, amount)
  local i = M.cellIndex(s, tx, ty)
  s.v[i] = s.v[i] + amount
  s.total = s.total + amount
  if amount > 0 then s.any = true end
end

-- How much of each cell is blighted / water. Counted over the whole map once; after
-- that World.setBlight keeps the Blight counts up to date (playtest: recounting a
-- big map every second made it stutter). Recounted if the map was swapped out.
local function cover(s, world)
  if world.smogCover and world.smogCover == s.cover then return s.cover.blight, s.cover.water end
  local blight, water = {}, {}
  for i = 1, s.cw * s.ch do blight[i] = 0; water[i] = 0 end
  for ty = 0, world.h - 1 do
    for tx = 0, world.w - 1 do
      local i = M.cellIndex(s, tx, ty)
      if World.blight(world, tx, ty) then blight[i] = blight[i] + 1
      elseif World.tile(world, tx, ty) == World.WATER then water[i] = water[i] + 1 end
    end
  end
  s.cover = { blight = blight, water = water, cw = s.cw, cell = M.CELL }
  world.smogCover = s.cover
  return blight, water
end

--- One diffusion + absorption step. Fills s.fed[i] with what the Blight in each
-- cell absorbed this step.
function M.step(s, world)
  local cw, ch, v = s.cw, s.ch, s.v
  local blight, water = cover(s, world)
  -- no smog anywhere: nothing to spread or feed (most of a big, clean map's life)
  if not s.any then
    for i = 1, cw * ch do s.fed[i] = 0 end
    return
  end
  local area = M.CELL * M.CELL
  local D = M.DIFFUSE
  local nv = s.spare or {}
  for cy = 0, ch - 1 do
    for cx = 0, cw - 1 do
      local i = cy * cw + cx + 1
      local x = v[i]
      local out, inflow = 0, 0
      if cx > 0 then out = out + x * D; inflow = inflow + v[i - 1] * D end
      if cx < cw - 1 then out = out + x * D; inflow = inflow + v[i + 1] * D end
      if cy > 0 then out = out + x * D; inflow = inflow + v[i - cw] * D end
      if cy < ch - 1 then out = out + x * D; inflow = inflow + v[i + cw] * D end
      nv[i] = x - out + inflow
    end
  end
  for i = 1, cw * ch do
    local x = nv[i]
    local b, wt = blight[i] / area, water[i] / area
    local land = 1 - b - wt
    local fed = x * M.ABSORB_BLIGHT * b
    local absorbed = x * (M.ABSORB_LAND * land + M.ABSORB_WATER * wt + M.ABSORB_TREE * s.trees[i])
    s.fed[i] = fed
    nv[i] = math.max(0, x - fed - absorbed)
  end
  s.spare, s.v = s.v, nv
  local any = false                                -- anything left worth spreading?
  for i = 1, cw * ch do if nv[i] > 1e-4 then any = true; break end end
  s.any = any
end

--- Collect what burners emitted (e.emitted, added by src/sim/machines.lua),
-- then run whole steps. Returns true when a step ran (s.fed is fresh).
function M.update(s, f, dt)
  for _, e in pairs(f.entities) do
    if e.emitted and e.emitted > 0 then
      M.emit(s, e.x + e.size / 2, e.y + e.size / 2, e.emitted)
      e.emitted = 0
    end
  end
  s.acc = s.acc + dt
  if s.acc < M.STEP then return false end
  s.acc = s.acc - M.STEP
  M.step(s, f.world)
  return true
end

return M
