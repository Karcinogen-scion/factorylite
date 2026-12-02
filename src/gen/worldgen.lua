--- Seeded map generator with per-level guarantees (D23, TECH.md §6).
-- Pure Lua. Same seed + same level = same map on every device.
--
-- Strategy: shape the land with noise, then *place* the things a level needs
-- (Core, ore patches, Blight) at the required distances, and finally validate.
-- If validation fails, retry with a seed derived deterministically from the
-- original, so a shared seed still always reproduces the same map.
--
-- Variety (playtest #2: "everything is always in the same spot"): every seed
-- also rolls a landscape FLAVOUR (meadow, lakeland, forest, river, rocky) and
-- varies the ore: blobs or long veins, extra patches further out, boulders in
-- clusters, water allowed nearer the Core. The level's guarantees still hold.

local Rng = require("src.gen.rng")
local Noise = require("src.gen.noise")
local World = require("src.sim.world")

local M = {}

local GRASS, TALL, SAND, WATER = World.GRASS, World.TALL, World.SAND, World.WATER
local IRON, COAL, STONE, COPPER, SALT = World.IRON, World.COAL, World.STONE, World.COPPER, World.SALT

local function dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

--- Landscape flavours: how much water, tall grass, forest and stone a map gets.
--   lake: noise threshold (lower = more lakes) · lakeClear: no lakes this close to
--   the Core · tall: tall-grass threshold · trees: forest threshold and density ·
--   stream: chance of a stream (and how close to the Core it may run) · stone: boulder
--   count multiplier and how many clusters they gather in
M.FLAVOURS = {
  { id = "meadow",   weight = 3, lake = 0.71, lakeClear = 7, tall = 0.64, trees = { 0.60, 0.22 },
    stream = { 0.5, 10 }, stone = { 1.0, 0 } },
  { id = "lakeland", weight = 3, lake = 0.62, lakeClear = 5, tall = 0.68, trees = { 0.64, 0.18 },
    stream = { 0.3, 10 }, stone = { 0.9, 2 } },
  { id = "forest",   weight = 2, lake = 0.74, lakeClear = 7, tall = 0.56, trees = { 0.50, 0.34 },
    stream = { 0.6, 9 }, stone = { 1.1, 3 } },
  { id = "river",    weight = 2, lake = 0.76, lakeClear = 7, tall = 0.62, trees = { 0.60, 0.22 },
    stream = { 1.0, 6 }, stone = { 1.0, 2 }, wide = true },
  { id = "rocky",    weight = 2, lake = 0.73, lakeClear = 6, tall = 0.58, trees = { 0.66, 0.16 },
    stream = { 0.4, 10 }, stone = { 1.8, 4 } },
}

-- `allowed`: a set of flavour ids the level permits (nil = all)
local function pickFlavour(rng, allowed)
  local total = 0
  for _, f in ipairs(M.FLAVOURS) do if not allowed or allowed[f.id] then total = total + f.weight end end
  local r = rng:random() * total
  for _, f in ipairs(M.FLAVOURS) do
    if not allowed or allowed[f.id] then
      r = r - f.weight
      if r < 0 then return f end
    end
  end
  return M.FLAVOURS[1]
end

local function shapeLand(w, rng, seed, ccx, ccy, fl)
  -- tall grass and lakes from noise; lakes thin out near the Core so the
  -- starting area is open land (water stays a feature, not an obstacle)
  local lakeSeed, tallSeed = seed + 11, seed + 23
  local clear = fl.lakeClear
  for y = 0, w.h - 1 do
    for x = 0, w.w - 1 do
      local t = GRASS
      if Noise.fbm(tallSeed, x, y, { 10, 5 }) > fl.tall then t = TALL end
      -- no lakes right by the Core; fewer of them out to 5 tiles beyond that
      local dc = dist(x + 0.5, y + 0.5, ccx, ccy)
      local near = math.max(0, (clear + 5 - dc) / 5)
      if dc >= clear and Noise.fbm(lakeSeed, x, y, { 14, 7 }) > fl.lake + near * 0.2 then t = WATER end
      World.setTile(w, x, y, t)
    end
  end
  -- a meandering stream across part of the map, kept clear of the Core
  -- (not on a map with a creek: the creek is its river)
  local streamRoll = rng:random()
  if streamRoll < fl.stream[1] and not fl.noStream then
    local horizontal = rng:random() < 0.5
    local len = horizontal and w.w or w.h
    local corePos = horizontal and ccy or ccx
    local minGap = fl.stream[2]
    local pos
    for _ = 1, 40 do
      pos = rng:int(math.floor(len * 0.15), math.floor(len * 0.85))
      if math.abs(pos - corePos) >= minGap and math.abs(pos - corePos) <= minGap + 14 then break end
    end
    if math.abs(pos - corePos) < minGap then return end   -- no room for a stream this time
    local phase, amp = rng:range(0, 6.28), rng:range(1.5, 3.5)
    local freq = rng:range(0.12, 0.24)
    local width = fl.wide and 3 or 2
    for i = 0, len - 1 do
      local o = math.floor(pos + math.sin(i * freq + phase) * amp + 0.5)
      for k = 0, width - 1 do
        if horizontal then World.setTile(w, i, o + k, WATER) else World.setTile(w, o + k, i, WATER) end
      end
    end
  end
end

--- Withered ground (D68): what the Blight leaves behind when it dies back.
--   * every Heart sits on its Blight; Blight not joined to a Heart has died back;
--   * a withered rim around every Blight patch (1-2 tiles);
--   * withered patches out in the land, more of them the farther from the Core
--     (spec.withered = {from, full, max}: none nearer than `from` tiles, rising to
--     `max` of the land at `full`; `keepOre` leaves ore tiles alone).
local function witherLand(w, rng, spec, ccx, ccy)
  local W, H = w.w, w.h
  for _, h in ipairs(w.hearts) do
    if World.tile(w, h.x, h.y) == WATER then World.setTile(w, h.x, h.y, GRASS) end
    World.setBlight(w, h.x, h.y, true)
    World.setOre(w, h.x, h.y, 0)
  end
  -- Blight joined to a Heart
  local blight, live, stack = w.blightMap, {}, {}
  for _, h in ipairs(w.hearts) do
    local i = h.y * W + h.x + 1
    if not live[i] then live[i] = true; stack[#stack + 1] = i end
  end
  while #stack > 0 do
    local i = stack[#stack]; stack[#stack] = nil
    local x = (i - 1) % W
    local y = (i - 1 - x) / W
    for _, d in ipairs(World.DIRS) do
      local nx, ny = x + d[1], y + d[2]
      local j = ny * W + nx + 1
      if nx >= 0 and ny >= 0 and nx < W and ny < H and blight[j] and not live[j] then
        live[j] = true; stack[#stack + 1] = j
      end
    end
  end
  for i = 1, W * H do
    if blight[i] and not live[i] then
      local x = (i - 1) % W
      World.setWithered(w, x, (i - 1 - x) / W, true)
    end
  end
  -- the rim
  local rimSeed = rng:int(1, 1e6)
  -- distance (in rings) to the nearest Blight, worked out from the Blight tiles only
  -- (big Sandbox maps: no scanning every tile's neighbours)
  local near = {}
  for i = 1, W * H do
    if blight[i] then
      local bx = (i - 1) % W
      local by = (i - 1 - bx) / W
      for oy = -2, 2 do
        for ox = -2, 2 do
          local x, y = bx + ox, by + oy
          if x >= 0 and y >= 0 and x < W and y < H then
            local j = y * W + x + 1
            local d = math.max(math.abs(ox), math.abs(oy))
            if not near[j] or d < near[j] then near[j] = d end
          end
        end
      end
    end
  end
  for j, d in pairs(near) do
    local x = (j - 1) % W
    local y = (j - 1 - x) / W
    if not blight[j] and World.tile(w, x, y) ~= WATER then
      if d == 1 or (d == 2 and Noise.value(rimSeed, x, y, 2) > 0.45) then
        World.setWithered(w, x, y, true)
        World.setOre(w, x, y, 0)
      end
    end
  end
  -- out in the land, more of it far from the Core
  local ws = spec.withered
  if ws then
    local seed = rng:int(1, 1e6)
    for y = 0, H - 1 do
      for x = 0, W - 1 do
        local d = dist(x + 0.5, y + 0.5, ccx, ccy)
        local ramp = math.min(1, math.max(0, (d - ws.from) / (ws.full - ws.from)))
        local o = World.ore(w, x, y)
        local keep = ws.keepOre == true and o > 0 or (type(ws.keepOre) == "table" and ws.keepOre[o])
        local inPocket = false
        for _, p in ipairs(w.pockets or {}) do
          if dist(x + 0.5, y + 0.5, p.x, p.y) <= p.r then inPocket = true end
        end
        if ramp > 0 and World.tile(w, x, y) ~= WATER and not World.blight(w, x, y) and not keep and not inPocket then
          -- clumpy: noise under a threshold that rises with distance
          if Noise.fbm(seed, x, y, { 9, 4 }) < 0.28 + ramp * ws.max then
            World.setWithered(w, x, y, true)
          end
        end
      end
    end
  end
end

--- Dry maps get a pond the first pipes can reach (water.within), never closer than
-- the flavour's lake clearance. Keeps "water too far" from costing a whole retry.
local function ensurePond(w, rng, spec, ccx, ccy, fl)
  local within = spec.water and spec.water.within
  if not within then return end
  for y = math.max(0, math.floor(ccy - within)), math.min(w.h - 1, math.ceil(ccy + within)) do
    for x = math.max(0, math.floor(ccx - within)), math.min(w.w - 1, math.ceil(ccx + within)) do
      if World.tile(w, x, y) == WATER and dist(x + 0.5, y + 0.5, ccx, ccy) <= within - 2 then return end
    end
  end
  local a = rng:range(0, 2 * math.pi)
  local d = rng:range(fl.lakeClear + 3, within - 4)
  local px, py = ccx + math.cos(a) * d, ccy + math.sin(a) * d
  local rad = rng:range(1.8, 3.2)
  local nseed = rng:int(1, 1e6)
  for y = math.floor(py - rad - 2), math.ceil(py + rad + 2) do
    for x = math.floor(px - rad - 2), math.ceil(px + rad + 2) do
      if World.inBounds(w, x, y) then
        local wob = (Noise.value(nseed, x, y, 3) - 0.5) * 1.4
        if dist(x + 0.5, y + 0.5, px, py) <= rad + wob then World.setTile(w, x, y, WATER) end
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

--- Grow an ore patch around (cx, cy) until it has at least `want` tiles.
-- `stretch` > 1 makes a vein along `angle` instead of a round blob.
local function placePatch(w, rng, kind, cx, cy, want, avoid, stretch, angle)
  local count, r = 0, 1.6
  local nseed = rng:int(1, 1e6)
  stretch, angle = stretch or 1, angle or 0
  local ca, sa = math.cos(angle), math.sin(angle)
  while count < want and r < 7 do
    local reach = r * stretch + 1
    for y = math.floor(cy - reach), math.ceil(cy + reach) do
      for x = math.floor(cx - reach), math.ceil(cx + reach) do
        if World.inBounds(w, x, y) and World.ore(w, x, y) == 0 and not avoid(x, y)
           and World.tile(w, x, y) ~= WATER then
          local wob = (Noise.value(nseed, x, y, 3) - 0.5) * 1.6
          local u, v = (x - cx) * ca + (y - cy) * sa, -(x - cx) * sa + (y - cy) * ca
          if math.sqrt((u / stretch) ^ 2 + v * v) <= r + wob then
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

--- Level 2's creek (D70): a meandering stream `width` tiles wide that crosses the
-- whole map, `distance` tiles from the Core, on the side with more room. It
-- splits the map: what's on the far bank needs Underground Belts to reach.
local function carveCreek(w, rng, spec, ccx, ccy)
  local c = spec.creek
  local horizontal = rng:random() < 0.5
  local corePos, size = horizontal and ccy or ccx, horizontal and w.h or w.w
  local side = corePos < size / 2 and 1 or -1
  local d = rng:range(c.distance[1], c.distance[2])
  local base = corePos + side * d
  local phase, amp, freq = rng:range(0, 6.28), rng:range(0.8, 1.6), rng:range(0.1, 0.17)
  local len = horizontal and w.w or w.h
  w.creek = { horizontal = horizontal, side = side, base = base }
  for i = 0, len - 1 do
    local o = math.floor(base + math.sin(i * freq + phase) * amp + 0.5)
    for k = 0, c.width - 1 do
      local p = o + side * k                       -- the near edge is `o`; it widens away from the Core
      if horizontal then World.setTile(w, i, p, WATER) else World.setTile(w, p, i, WATER) end
      if horizontal then World.setOre(w, i, p, 0) else World.setOre(w, p, i, 0) end
    end
  end
end

--- Is (x, y) on the Core's bank of the creek (always true with no creek)?
local function homeBank(w, x, y)
  local c = w.creek
  if not c then return true end
  local p = c.horizontal and y or x
  return (p - c.base) * c.side < -1
end
M.homeBank = homeBank

--- A small pond inside the Core's pocket, away from the creek (Level 2).
local function pocketPond(w, rng, spec, ccx, ccy)
  local pr = spec.pocket.radius
  for _ = 1, 30 do
    local a = rng:range(0, 2 * math.pi)
    local d = rng:range(pr - 2.2, pr - 1)
    local px, py = ccx + math.cos(a) * d, ccy + math.sin(a) * d
    if homeBank(w, px, py) and homeBank(w, px + 3, py + 3) and homeBank(w, px - 3, py - 3) then
      local rad = rng:range(1.2, 1.7)
      for y = math.floor(py - 3), math.ceil(py + 3) do
        for x = math.floor(px - 3), math.ceil(px + 3) do
          if dist(x + 0.5, y + 0.5, px, py) <= rad then World.setTile(w, x, y, WATER); World.setOre(w, x, y, 0) end
        end
      end
      return
    end
  end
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

  local allowed
  if spec.flavours then allowed = {}; for _, id in ipairs(spec.flavours) do allowed[id] = true end end
  local fl = pickFlavour(rng, allowed)
  if spec.lakeBias then                            -- fewer lakes on this level's map
    local copy = {}
    for k, v in pairs(fl) do copy[k] = v end
    copy.lake = fl.lake + spec.lakeBias
    fl = copy
  end
  if spec.creek then
    local copy = {}
    for k, v in pairs(fl) do copy[k] = v end
    copy.noStream = true
    fl = copy
  end
  w.flavour = fl.id
  shapeLand(w, rng, seed, ccx, ccy, fl)
  w.pockets = {}
  if spec.pocket then
    -- Level 2: the Core's pocket of good land (no lakes but its own pond)
    local pr = spec.pocket.radius
    for y = math.floor(ccy - pr), math.ceil(ccy + pr) do
      for x = math.floor(ccx - pr), math.ceil(ccx + pr) do
        if World.inBounds(w, x, y) and dist(x + 0.5, y + 0.5, ccx, ccy) <= pr then World.setTile(w, x, y, GRASS) end
      end
    end
    w.pockets[#w.pockets + 1] = { x = ccx, y = ccy, r = pr }
  end
  if spec.creek then carveCreek(w, rng, spec, ccx, ccy) end
  if spec.pocket and spec.pocket.pond then pocketPond(w, rng, spec, ccx, ccy) end
  ensurePond(w, rng, spec, ccx, ccy, fl)
  clearLand(w, cx - 2, cy - 2, cx + 4, cy + 4)

  local patches = {}
  local function avoidCore(x, y) return x >= cx - 2 and x <= cx + 4 and y >= cy - 2 and y <= cy + 4 end
  local function farFromPatches(px, py, minD)
    for _, p in ipairs(patches) do if dist(px, py, p[1], p[2]) < minD then return false end end
    return true
  end
  -- a patch: a round blob half the time, otherwise a vein of some length
  -- (`across`: a vein runs across the line to the Core, so it can't reach in too close)
  local function shape(a, across)
    if rng:random() < 0.5 then return 1, 0 end
    if across then return rng:range(1.6, 2.4), a + math.pi / 2 + rng:range(-0.35, 0.35) end
    return rng:range(1.6, 2.6), rng:range(0, math.pi)
  end
  w.patchCount = {}
  local function dryAround(px, py, r)             -- D107: no lake on top of an ore patch
    for y = math.floor(py - r), math.ceil(py + r) do
      for x = math.floor(px - r), math.ceil(px + r) do
        if World.inBounds(w, x, y) and World.tile(w, x, y) == WATER then return false end
      end
    end
    return true
  end
  local function placeAtDistance(kind, dMin, dMax, want, minGap, across, cond)
    for _ = 1, 80 do
      local a = rng:range(0, 2 * math.pi)
      local d = rng:range(dMin, dMax)
      local px, py = ccx + math.cos(a) * d, ccy + math.sin(a) * d
      if px > 4 and py > 4 and px < w.w - 5 and py < w.h - 5 and farFromPatches(px, py, minGap or 8)
         and (not cond or cond(px, py)) and dryAround(px, py, 2.5) then
        patches[#patches + 1] = { px, py }
        local st, an = shape(a, across)
        local n = placePatch(w, rng, kind, px, py, want, avoidCore, st, an)
        if n > 0 then w.patchCount[kind] = (w.patchCount[kind] or 0) + 1 end
        return n, px, py
      end
    end
    return 0
  end

  -- iron and coal: the nearest ore tile must land inside the spec's band; the main
  -- patch varies in size, and up to two more lie further out
  local home = function(px, py) return homeBank(w, px, py) end
  local function ore(kind, s)
    if s.at then                                   -- Level 2: a small patch inside the Core's pocket
      placeAtDistance(kind, s.at[1], s.at[2], math.floor(s.minTiles * rng:range(1, 1.3)), 4, true, home)
    else
      placeAtDistance(kind, s.nearest[1] + 3, s.nearest[2] - 0.5, math.floor(s.minTiles * rng:range(1, 1.6)), 8, true)
    end
    local ex = s.extra or { 0, 2 }
    local ed = s.extraDistance or { s.nearest[2] + 4, s.nearest[2] + 16 }
    for _ = 1, rng:int(ex[1], ex[2]) do
      -- farther out is richer (D69), and bigger
      local want = math.floor(s.minTiles * rng:range(0.6, 1.4) * (s.extraSize or 1))
      placeAtDistance(kind, ed[1], ed[2], want, 7)
    end
  end
  ore(IRON, spec.iron)
  ore(COAL, spec.coal)
  if spec.copper.pocket and w.creek then
    -- Level 2: copper in a pocket of good land across the creek
    local c = w.creek
    local lat = rng:range(-8, 8)
    local across = c.base + c.side * (spec.creek.width + rng:range(5, 7))
    local px = c.horizontal and math.max(7, math.min(w.w - 8, ccx + lat)) or across
    local py = c.horizontal and across or math.max(7, math.min(w.h - 8, ccy + lat))
    w.copperPocket = { x = px, y = py, r = spec.copper.pocket }
    w.pockets[#w.pockets + 1] = w.copperPocket
    patches[#patches + 1] = { px, py }
    placePatch(w, rng, COPPER, px, py, spec.copper.minTiles, avoidCore)
    for _ = 1, rng:int(0, 1) do placeAtDistance(COPPER, 26, 38, spec.copper.minTiles, 8) end
  elseif spec.copper.nearest then                  -- Sandbox: copper like iron and coal
    ore(COPPER, spec.copper)
  else
    placeAtDistance(COPPER, spec.copper.distance[1], spec.copper.distance[2], spec.copper.minTiles)
  end
  if spec.salt then                                -- Level 2: salt deposits to find (D70)
    for _ = 1, rng:int(spec.salt.patches[1], spec.salt.patches[2]) do
      placeAtDistance(SALT, spec.salt.distance[1], spec.salt.distance[2], spec.salt.minTiles, 7)
    end
  end

  -- stone boulders around the Core: some scattered, the rest in clusters (flavour)
  local nb = math.max(spec.stone.boulders[1] + 1,
                      math.floor(rng:int(spec.stone.boulders[1], spec.stone.boulders[2]) * fl.stone[1]))
  local clusters = fl.stone[2] > 0 and rng:int(math.max(1, fl.stone[2] - 1), fl.stone[2]) or 0
  local centres = {}
  for i = 1, clusters do
    local a, d = rng:range(0, 2 * math.pi), rng:range(spec.stone.within[1] + 1, spec.stone.within[2])
    centres[i] = { ccx + math.cos(a) * d, ccy + math.sin(a) * d }
  end
  local placed, tries = 0, 0
  while placed < nb and tries < 600 do
    tries = tries + 1
    local x, y
    if #centres > 0 and rng:random() < 0.7 then          -- in a cluster
      local c = centres[rng:int(1, #centres)]
      x, y = math.floor(c[1] + rng:range(-2.5, 2.5)), math.floor(c[2] + rng:range(-2.5, 2.5))
    else
      local a, d = rng:range(0, 2 * math.pi), rng:range(spec.stone.within[1], spec.stone.within[2])
      x, y = math.floor(ccx + math.cos(a) * d), math.floor(ccy + math.sin(a) * d)
    end
    if World.inBounds(w, x, y) and World.tile(w, x, y) ~= WATER and World.ore(w, x, y) == 0
       and not avoidCore(x, y) then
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
      if dist(bx, by, ccx, ccy) - rad >= spec.blight.minDistance and farFromPatches(bx, by, rad + 4)
         and dryAround(bx, by, 1.5) then             -- D107: a Heart never sits in water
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
  witherLand(w, rng, spec, ccx, ccy)

  -- ruins (D80): old buildings to restore, on clear land at set distances; a
  -- water wheel would rather stand by water
  w.ruins = {}
  local RUINS = require("data.ruins")
  for _, rs in ipairs(spec.ruins or {}) do
    local size = (RUINS[rs.kind] or {}).size or 3            -- (D92: a Landmark is 4x4)
    local function fits(x0, y0)
      if x0 < 2 or y0 < 2 or x0 + size > w.w - 2 or y0 + size > w.h - 2 then return false end
      for y = y0 - 1, y0 + size do
        for x = x0 - 1, x0 + size do
          -- (withered ground is fine: Level 2's land is mostly withered; the footprint is cleared)
          if World.tile(w, x, y) == WATER or World.ore(w, x, y) ~= 0 or World.blight(w, x, y)
             or avoidCore(x, y) then return false end
        end
      end
      local gap = spec.ruinGap or 4                       -- D107: room between them
      for _, r in ipairs(w.ruins) do
        if math.abs(r.x - x0) < math.max(size, r.size) + gap and math.abs(r.y - y0) < math.max(size, r.size) + gap then return false end
      end
      return true
    end
    local function nearWater(x0, y0)
      for y = y0 - 3, y0 + size + 2 do
        for x = x0 - 3, x0 + size + 2 do if World.tile(w, x, y) == WATER then return true end end
      end
      return false
    end
    for try = 1, 240 do
      local a, d = rng:range(0, 2 * math.pi), rng:range(rs.distance[1], rs.distance[2])
      local x0 = math.floor(ccx + math.cos(a) * d - size / 2)
      local y0 = math.floor(ccy + math.sin(a) * d - size / 2)
      -- D107: a water wheel stands by water, always (no fallback; the seed is rerolled instead)
      if fits(x0, y0) and (not rs.byWater or nearWater(x0, y0)) then
        for y = y0, y0 + size - 1 do
          for x = x0, x0 + size - 1 do World.setTile(w, x, y, GRASS); World.setWithered(w, x, y, false) end
        end
        w.ruins[#w.ruins + 1] = { kind = rs.kind, x = x0, y = y0, visible = rs.visible, size = size, scale = rs.scale }
        break
      end
    end
  end

  -- trees and bushes: clumpy, away from the Core, ore, water and Blight
  w.decor = {}
  local fseed = rng:int(1, 1e6)
  -- Sandbox's Trees option: more or less forest, and denser or sparser
  local treeAt, treeDensity = fl.trees[1] - (spec.treeBias or 0), fl.trees[2] * (spec.treeMul or 1)
  local bushes = 0.025 * math.min(1.5, spec.treeMul or 1)
  for y = 1, w.h - 2 do
    for x = 1, w.w - 2 do
      local t = World.tile(w, x, y)
      local onRuin = false
      for _, r in ipairs(w.ruins) do
        if x >= r.x - 1 and x <= r.x + r.size and y >= r.y - 1 and y <= r.y + r.size + 1 then onRuin = true end
      end
      if (t == GRASS or t == TALL) and World.ore(w, x, y) == 0 and not World.blight(w, x, y)
         and not World.withered(w, x, y) and not onRuin
         and dist(x, y, ccx, ccy) > 6 then
        local f = Noise.fbm(fseed, x, y, { 12, 6 })
        local roll = rng:random()
        if f > treeAt and roll < treeDensity then
          w.decor[#w.decor + 1] = { kind = "tree", x = x, y = y, v = rng:int(0, 2) }
        elseif roll < bushes then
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
      if World.tile(w, x, y) == WATER and dist(x + 0.5, y + 0.5, ccx, ccy) < (spec.water.clear or 6.5) then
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
  for _, h in ipairs(w.hearts) do                           -- D107
    if World.tile(w, h.x, h.y) == WATER then return false, "a Heart in water" end
  end
  for kind, name in pairs({ [IRON] = "iron", [COAL] = "coal" }) do
    local s = kind == IRON and spec.iron or spec.coal
    if s.minPatches and ((w.patchCount or {})[kind] or 0) < s.minPatches then return false, "too few " .. name .. " patches" end
  end
  if #(w.ruins or {}) < #(spec.ruins or {}) and not spec.ruinsOptional then return false, "ruins didn't fit" end
  for y = 0, w.h - 1 do
    for x = 0, w.w - 1 do
      if World.blight(w, x, y) and dist(x, y, ccx, ccy) < spec.blight.minDistance then
        return false, "blight too close"
      end
    end
  end
  -- Level 2 (D70): the pocket is clean, the creek cuts the copper off, salt exists
  if spec.pocket then
    local pr = spec.pocket.radius
    for y = math.floor(ccy - pr), math.ceil(ccy + pr) do
      for x = math.floor(ccx - pr), math.ceil(ccx + pr) do
        if dist(x + 0.5, y + 0.5, ccx, ccy) <= pr - 0.5
           and (World.withered(w, x, y) or World.blight(w, x, y) or not World.inBounds(w, x, y)) then
          return false, "pocket not clean"
        end
      end
    end
  end
  if spec.creek then
    if not w.creek or not w.copperPocket then return false, "no creek" end
    -- walk the land from the Core without crossing water
    local W, H = w.w, w.h
    local reach, stack = {}, { w.core.y * W + w.core.x + 1 }
    reach[stack[1]] = true
    while #stack > 0 do
      local i = stack[#stack]; stack[#stack] = nil
      local x = (i - 1) % W
      local y = (i - 1 - x) / W
      for _, d in ipairs(World.DIRS) do
        local nx, ny = x + d[1], y + d[2]
        local j = ny * W + nx + 1
        if nx >= 0 and ny >= 0 and nx < W and ny < H and not reach[j] and w.tiles[j] ~= WATER then
          reach[j] = true; stack[#stack + 1] = j
        end
      end
    end
    local cp, copperHere, ironHome, coalHome = w.copperPocket, 0, 0, 0
    for i = 1, W * H do
      local x = (i - 1) % W
      local y = (i - 1 - x) / W
      if w.ore[i] == COPPER and dist(x + 0.5, y + 0.5, cp.x, cp.y) <= cp.r + 2 then
        if reach[i] then return false, "copper reachable without crossing the creek" end
        copperHere = copperHere + 1
      end
      local inPocket = dist(x + 0.5, y + 0.5, ccx, ccy) <= spec.pocket.radius + 1
      if inPocket and reach[i] and w.ore[i] == IRON then ironHome = ironHome + 1 end
      if inPocket and reach[i] and w.ore[i] == COAL then coalHome = coalHome + 1 end
    end
    if copperHere < spec.copper.minTiles then return false, "copper pocket too small" end
    if ironHome < 4 or coalHome < 4 then return false, "no iron or coal in the pocket" end
  end
  if spec.salt then
    local n = 0
    for i = 1, w.w * w.h do if w.ore[i] == SALT and not w.witheredMap[i] then n = n + 1 end end
    if n < spec.salt.minTiles then return false, "not enough salt" end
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

--- A hand-made map (Level 0, D79: it plays out the same way every time).
-- `level.map.layout` is a list of strings, one character per tile:
--   . grass   , tall grass   w water   s sand   i iron   c coal   r stone boulder
--   C the Core (its top-left tile)   T a tree   b a bush
function M.fromLayout(level)
  local rows = level.map.layout
  local w = World.new(#rows[1], #rows)
  w.seed, w.attempts, w.flavour = 0, 1, "meadow"
  w.pockets = {}
  local v = 0
  for y, row in ipairs(rows) do
    for x = 1, #row do
      local ch, tx, ty = row:sub(x, x), x - 1, y - 1
      if ch == "," then World.setTile(w, tx, ty, TALL)
      elseif ch == "w" then World.setTile(w, tx, ty, WATER)
      elseif ch == "s" then World.setTile(w, tx, ty, SAND)
      elseif ch == "i" then World.setOre(w, tx, ty, IRON)
      elseif ch == "c" then World.setOre(w, tx, ty, COAL)
      elseif ch == "r" then World.setOre(w, tx, ty, STONE)
      elseif ch == "C" then w.core = { x = tx, y = ty }
      elseif ch == "T" then v = v + 1; w.decor[#w.decor + 1] = { kind = "tree", x = tx, y = ty, v = v % 3 }
      elseif ch == "b" then v = v + 1; w.decor[#w.decor + 1] = { kind = "bush", x = tx, y = ty, v = v % 2 } end
    end
  end
  return w
end

--- Generate a valid map for `level` from `seed`.
-- Returns the world; world.seed is the seed actually used, world.attempts how many tries.
--- `ruins`: the map's ruin list (D113: the level's own plus any drawn at random,
-- src/game/ruinpool.lua); by default the level's own, with their cost scale.
function M.generate(level, seed, ruins)
  if level.map.layout then return M.fromLayout(level) end
  if ruins or level.map.randomRuins then
    local map = {}
    for k, v in pairs(level.map) do map[k] = v end
    map.ruins = ruins or require("src.game.ruinpool").spec(level, {})
    level = setmetatable({ map = map }, { __index = level })
  end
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
