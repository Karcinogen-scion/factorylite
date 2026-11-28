--- Seeded map generator with per-level guarantees (D23, TECH.md §6).
-- Pure Lua. Same seed + same level = same map on every device.
--
-- Strategy: shape the land with noise, then *place* the things a level needs
-- (Core, ore patches, Blight) at the required distances, and finally validate.
-- If validation fails, retry with a seed derived deterministically from the
-- original, so a shared seed still always reproduces the same map.

local Rng = require("src.gen.rng")
local Noise = require("src.gen.noise")
local World = require("src.sim.world")

local M = {}

local GRASS, TALL, SAND, WATER = World.GRASS, World.TALL, World.SAND, World.WATER
local IRON, COAL, STONE, COPPER = World.IRON, World.COAL, World.STONE, World.COPPER

local function dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

local function shapeLand(w, rng, seed, ccx, ccy)
  -- tall grass and lakes from noise; lakes thin out near the Core so the
  -- starting area is open land (water stays a feature, not an obstacle)
  local lakeSeed, tallSeed = seed + 11, seed + 23
  for y = 0, w.h - 1 do
    for x = 0, w.w - 1 do
      local t = GRASS
      if Noise.fbm(tallSeed, x, y, { 10, 5 }) > 0.64 then t = TALL end
      -- no water within 7 tiles of the Core; fewer lakes out to 12 tiles
      local dc = dist(x + 0.5, y + 0.5, ccx, ccy)
      local near = math.max(0, (12 - dc) / 5)
      if dc >= 7 and Noise.fbm(lakeSeed, x, y, { 14, 7 }) > 0.71 + near * 0.2 then t = WATER end
      World.setTile(w, x, y, t)
    end
  end
  -- a meandering stream across part of the map, kept clear of the Core
  if rng:random() < 0.6 then
    local horizontal = rng:random() < 0.5
    local len = horizontal and w.w or w.h
    local corePos = horizontal and ccy or ccx
    local pos
    for _ = 1, 40 do
      pos = rng:int(math.floor(len * 0.15), math.floor(len * 0.85))
      if math.abs(pos - corePos) >= 10 then break end
    end
    if math.abs(pos - corePos) < 10 then return end   -- no room for a stream this time
    local phase, amp = rng:range(0, 6.28), rng:range(1.5, 3.5)
    for i = 0, len - 1 do
      local o = math.floor(pos + math.sin(i * 0.18 + phase) * amp + 0.5)
      for k = 0, 1 do
        if horizontal then World.setTile(w, i, o + k, WATER) else World.setTile(w, o + k, i, WATER) end
      end
    end
  end
end

local function addSand(w, rng)
  local marks = {}
  for y = 0, w.h - 1 do
    for x = 0, w.w - 1 do
      if World.tile(w, x, y) ~= WATER then
        for _, d in ipairs(World.DIRS) do
          if World.tile(w, x + d[1], y + d[2]) == WATER then
            if rng:random() < 0.55 then marks[#marks + 1] = { x, y } end
            break
          end
        end
      end
    end
  end
  for _, m in ipairs(marks) do World.setTile(w, m[1], m[2], SAND) end
end

local function clearLand(w, x0, y0, x1, y1)
  for y = y0, y1 do
    for x = x0, x1 do
      if World.inBounds(w, x, y) then World.setTile(w, x, y, GRASS); World.setOre(w, x, y, 0) end
    end
  end
end

--- Grow an ore blob around (cx, cy) until it has at least `want` tiles.
local function placePatch(w, rng, kind, cx, cy, want, avoid)
  local count, r = 0, 1.6
  local nseed = rng:int(1, 1e6)
  while count < want and r < 7 do
    for y = math.floor(cy - r - 1), math.ceil(cy + r + 1) do
      for x = math.floor(cx - r - 1), math.ceil(cx + r + 1) do
        if World.inBounds(w, x, y) and World.ore(w, x, y) == 0 and not avoid(x, y) then
          local wob = (Noise.value(nseed, x, y, 3) - 0.5) * 1.6
          if dist(x, y, cx, cy) <= r + wob then
            World.setTile(w, x, y, GRASS)
            World.setOre(w, x, y, kind)
            count = count + 1
          end
        end
      end
    end
    r = r + 0.5
  end
  return count
end

local function nearestOre(w, kind, cx, cy)
  local best = math.huge
  for y = 0, w.h - 1 do
    for x = 0, w.w - 1 do
      if World.ore(w, x, y) == kind then best = math.min(best, dist(x + 0.5, y + 0.5, cx, cy)) end
    end
  end
  return best
end

local function countOre(w, kind)
  local n = 0
  for i = 1, w.w * w.h do if w.ore[i] == kind then n = n + 1 end end
  return n
end

--- One generation attempt. Returns the world (validation happens separately).
local function attempt(level, seed)
  local spec = level.map
  local rng = Rng.new(seed)
  local w = World.new(spec.width, spec.height)
  w.seed = seed

  -- Core: 3x3, somewhere in the centre third
  local r = spec.core.region
  local cx = rng:int(math.floor(w.w * r), math.floor(w.w * (1 - r)) - 3)
  local cy = rng:int(math.floor(w.h * r), math.floor(w.h * (1 - r)) - 3)
  w.core = { x = cx, y = cy }
  local ccx, ccy = cx + 1.5, cy + 1.5   -- centre of the Core in tile units

  shapeLand(w, rng, seed, ccx, ccy)
  clearLand(w, cx - 2, cy - 2, cx + 4, cy + 4)

  local patches = {}
  local function avoidCore(x, y) return x >= cx - 2 and x <= cx + 4 and y >= cy - 2 and y <= cy + 4 end
  local function farFromPatches(px, py, minD)
    for _, p in ipairs(patches) do if dist(px, py, p[1], p[2]) < minD then return false end end
    return true
  end
  local function placeAtDistance(kind, dMin, dMax, want)
    for _ = 1, 60 do
      local a = rng:range(0, 2 * math.pi)
      local d = rng:range(dMin, dMax)
      local px, py = ccx + math.cos(a) * d, ccy + math.sin(a) * d
      if px > 4 and py > 4 and px < w.w - 5 and py < w.h - 5 and farFromPatches(px, py, 8) then
        patches[#patches + 1] = { px, py }
        return placePatch(w, rng, kind, px, py, want, avoidCore), px, py
      end
    end
    return 0
  end

  -- iron and coal: the nearest ore tile must land inside the spec's band
  placeAtDistance(IRON, spec.iron.nearest[1] + 3, spec.iron.nearest[2] - 0.5, spec.iron.minTiles)
  placeAtDistance(COAL, spec.coal.nearest[1] + 3, spec.coal.nearest[2] - 0.5, spec.coal.minTiles)
  placeAtDistance(COPPER, spec.copper.distance[1], spec.copper.distance[2], spec.copper.minTiles)

  -- stone boulders scattered around the Core
  local nb = rng:int(spec.stone.boulders[1], spec.stone.boulders[2])
  local placed, tries = 0, 0
  while placed < nb and tries < 400 do
    tries = tries + 1
    local a, d = rng:range(0, 2 * math.pi), rng:range(spec.stone.within[1], spec.stone.within[2])
    local x, y = math.floor(ccx + math.cos(a) * d), math.floor(ccy + math.sin(a) * d)
    if World.inBounds(w, x, y) and World.tile(w, x, y) ~= WATER and World.ore(w, x, y) == 0 then
      World.setOre(w, x, y, STONE)
      placed = placed + 1
    end
  end

  addSand(w, rng)

  -- Blight patches at the map edge, far from the Core
  w.hearts = {}
  local np = rng:int(spec.blight.patches[1], spec.blight.patches[2])
  for _ = 1, np do
    for _ = 1, 80 do
      local side = rng:int(0, 3)
      local t = rng:range(4, (side % 2 == 0 and w.w or w.h) - 5)
      local bx = side == 0 and t or side == 1 and w.w - 3 or side == 2 and t or 2
      local by = side == 0 and 2 or side == 1 and t or side == 2 and w.h - 3 or t
      local rad = rng:range(spec.blight.radius[1], spec.blight.radius[2])
      if dist(bx, by, ccx, ccy) - rad >= spec.blight.minDistance and farFromPatches(bx, by, rad + 4) then
        patches[#patches + 1] = { bx, by }
        local nseed = rng:int(1, 1e6)
        for y = math.floor(by - rad - 2), math.ceil(by + rad + 2) do
          for x = math.floor(bx - rad - 2), math.ceil(bx + rad + 2) do
            if World.inBounds(w, x, y) and World.tile(w, x, y) ~= WATER then
              local wob = (Noise.fbm(nseed, x, y, { 4, 2 }) - 0.5) * 3
              if dist(x, y, bx, by) <= rad + wob then
                World.setBlight(w, x, y, true)
                World.setOre(w, x, y, 0)
              end
            end
          end
        end
        w.hearts[#w.hearts + 1] = { x = math.floor(bx), y = math.floor(by) }
        break
      end
    end
  end

  -- trees and bushes: clumpy, away from the Core, ore, water and Blight
  w.decor = {}
  local fseed = rng:int(1, 1e6)
  for y = 1, w.h - 2 do
    for x = 1, w.w - 2 do
      local t = World.tile(w, x, y)
      if (t == GRASS or t == TALL) and World.ore(w, x, y) == 0 and not World.blight(w, x, y)
         and dist(x, y, ccx, ccy) > 6 then
        local f = Noise.fbm(fseed, x, y, { 12, 6 })
        local roll = rng:random()
        if f > 0.6 and roll < 0.22 then
          w.decor[#w.decor + 1] = { kind = "tree", x = x, y = y, v = rng:int(0, 2) }
        elseif roll < 0.025 then
          w.decor[#w.decor + 1] = { kind = "bush", x = x, y = y, v = rng:int(0, 1) }
        end
      end
    end
  end
  -- keep trees from overlapping each other (a tree's canopy covers ~2x2)
  local taken, kept = {}, {}
  for _, d in ipairs(w.decor) do
    local key = d.x .. "," .. d.y
    if not taken[key] then
      kept[#kept + 1] = d
      if d.kind == "tree" then
        for oy = -1, 1 do for ox = -1, 1 do taken[(d.x + ox) .. "," .. (d.y + oy)] = true end end
      end
    end
  end
  w.decor = kept
  return w
end

--- Check every guarantee of the level. Returns ok, reason.
function M.validate(level, w)
  local spec = level.map
  local ccx, ccy = w.core.x + 1.5, w.core.y + 1.5
  for y = w.core.y, w.core.y + 2 do
    for x = w.core.x, w.core.x + 2 do
      if World.tile(w, x, y) == WATER or World.blight(w, x, y) then return false, "core not on land" end
    end
  end
  for y = math.floor(ccy) - 6, math.floor(ccy) + 6 do
    for x = math.floor(ccx) - 6, math.floor(ccx) + 6 do
      if World.tile(w, x, y) == WATER and dist(x + 0.5, y + 0.5, ccx, ccy) < 6.5 then
        return false, "water too close to the core"
      end
    end
  end
  local function band(kind, name, s)
    local n = countOre(w, kind)
    if n < s.minTiles then return false, name .. " too small (" .. n .. ")" end
    if s.nearest then
      local d = nearestOre(w, kind, ccx, ccy)
      if d < s.nearest[1] or d > s.nearest[2] then return false, ("%s at %.1f tiles"):format(name, d) end
    end
    return true
  end
  local ok, why = band(IRON, "iron", spec.iron); if not ok then return ok, why end
  ok, why = band(COAL, "coal", spec.coal); if not ok then return ok, why end
  ok, why = band(COPPER, "copper", spec.copper); if not ok then return ok, why end
  if countOre(w, STONE) < spec.stone.boulders[1] then return false, "not enough boulders" end
  if #w.hearts < spec.blight.patches[1] then return false, "no blight patch" end
  for y = 0, w.h - 1 do
    for x = 0, w.w - 1 do
      if World.blight(w, x, y) and dist(x, y, ccx, ccy) < spec.blight.minDistance then
        return false, "blight too close"
      end
    end
  end
  if spec.water.required then
    local any = false
    for i = 1, w.w * w.h do if w.tiles[i] == WATER then any = true; break end end
    if not any then return false, "no water" end
    -- D63: a pump's pipes reach the Core without a marathon
    if spec.water.within then
      local near = false
      for y = 0, w.h - 1 do
        for x = 0, w.w - 1 do
          if World.tile(w, x, y) == WATER and dist(x + 0.5, y + 0.5, ccx, ccy) <= spec.water.within then near = true end
        end
      end
      if not near then return false, "water too far from the core" end
    end
  end
  return true
end

--- Generate a valid map for `level` from `seed`.
-- Returns the world; world.seed is the seed actually used, world.attempts how many tries.
function M.generate(level, seed)
  for i = 0, 63 do
    local s = (i == 0) and seed or Rng.hash(seed, i)
    local w = attempt(level, s)
    local ok, why = M.validate(level, w)
    if ok then
      w.requestedSeed, w.attempts = seed, i + 1
      return w
    end
    w.lastFailure = why
  end
  error("could not generate a valid map for seed " .. tostring(seed))
end

return M
