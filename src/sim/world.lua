--- World data: tile grid, ore layer, Blight layer. Pure Lua, flat arrays.

local M = {}

-- terrain codes
M.GRASS, M.TALL, M.SAND, M.WATER = 1, 2, 3, 4
-- ore codes (0 = none)
M.IRON, M.COAL, M.STONE, M.COPPER, M.SALT = 1, 2, 3, 4, 5
M.ORE_NAMES = { "iron", "coal", "stone", "copper", "salt" }

M.DIRS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }   -- N E S W (bits 1 2 4 8)

function M.new(w, h)
  local n = w * h
  local tiles, ore, blight, withered = {}, {}, {}, {}
  for i = 1, n do tiles[i] = M.GRASS; ore[i] = 0; blight[i] = false; withered[i] = false end
  return { w = w, h = h, tiles = tiles, ore = ore, blightMap = blight, witheredMap = withered,
           decor = {}, hearts = {} }
end

local function idx(w, x, y) return y * w.w + x + 1 end
M.index = idx

function M.inBounds(w, x, y) return x >= 0 and y >= 0 and x < w.w and y < w.h end

--- Tile code; out-of-bounds returns nil.
function M.tile(w, x, y)
  if x < 0 or y < 0 or x >= w.w or y >= w.h then return nil end
  return w.tiles[idx(w, x, y)]
end
function M.setTile(w, x, y, t)
  if M.inBounds(w, x, y) then w.tiles[idx(w, x, y)] = t end
end

function M.ore(w, x, y)
  if not M.inBounds(w, x, y) then return 0 end
  return w.ore[idx(w, x, y)]
end
function M.setOre(w, x, y, o)
  if M.inBounds(w, x, y) then w.ore[idx(w, x, y)] = o end
end

--- Ore richness (D112, playtest #8; was D69's distance bands). Every ore tile starts
-- rich and wears down as it's mined, by drills or by hand, to a floor it keeps
-- for ever: 1.25 -> 0.75, or far from the Core (past RICH_FAR tiles) 1.5 -> 1.0.
-- A tile reaches its floor after WEAR ± WEAR_VAR items (its own number). A drill
-- mines at 25% of its base speed per ore tile under it, times that tile's richness.
-- `w.richBands` (tests) moves the far line: { _, far }.
M.RICH_START, M.RICH_FLOOR = 1.25, 0.75
M.RICH_FAR_START, M.RICH_FAR_FLOOR = 1.5, 1.0
M.RICH_FAR = 28          -- (playtest #9 tried 42; back to 28 for now)
M.WEAR, M.WEAR_VAR = 30, 7
M.RICH_BANDS = { 16, M.RICH_FAR }        -- (kept for older callers; only the far line counts)

local function far(w, x, y)
  if not w.core then return false end
  local b = w.richBands or M.RICH_BANDS
  local dx, dy = x + 0.5 - (w.core.x + 1.5), y + 0.5 - (w.core.y + 1.5)
  return dx * dx + dy * dy >= b[2] * b[2]
end

--- How many items tile (x, y) gives before it's worn to its floor (WEAR ± WEAR_VAR).
function M.wearLimit(w, x, y)
  local h = math.sin(x * 12.9898 + y * 78.233 + (w.seed or 0) * 0.137) * 43758.5453
  h = h - math.floor(h)
  return M.WEAR - M.WEAR_VAR + math.floor(h * (2 * M.WEAR_VAR + 1))
end

function M.minedAt(w, x, y) return (w.mined and w.mined[idx(w, x, y)]) or 0 end

function M.richness(w, x, y)
  if w.richFlat then return w.richFlat end            -- (tests of other things: plain ore everywhere)
  local start, floor = M.RICH_START, M.RICH_FLOOR
  if far(w, x, y) then start, floor = M.RICH_FAR_START, M.RICH_FAR_FLOOR end
  local worn = math.min(1, M.minedAt(w, x, y) / M.wearLimit(w, x, y))
  return start - (start - floor) * worn
end

--- One item taken from tile (x, y): it wears a little.
function M.mine(w, x, y)
  if not M.inBounds(w, x, y) then return end
  w.mined = w.mined or {}
  local i = idx(w, x, y)
  w.mined[i] = (w.mined[i] or 0) + 1
end

function M.blight(w, x, y)
  if not M.inBounds(w, x, y) then return false end
  return w.blightMap[idx(w, x, y)]
end
-- (playtest: big maps stuttered once a second. Changes to the Blight bump
-- w.blightVersion, so whole-map checks can skip when nothing changed, and keep
-- the smog grid's per-cell Blight counts, w.smogCover, up to date.)
local function blightChanged(w, x, y, now)
  w.blightVersion = (w.blightVersion or 0) + 1
  local c = w.smogCover
  if c then
    local i = math.floor(y / c.cell) * c.cw + math.floor(x / c.cell) + 1
    c.blight[i] = c.blight[i] + (now and 1 or -1)
  end
end

function M.setBlight(w, x, y, b)
  if M.inBounds(w, x, y) then
    local i = idx(w, x, y)
    local old = w.blightMap[i] and true or false
    w.blightMap[i] = b
    if b and w.witheredMap then w.witheredMap[i] = false end
    if old ~= (b and true or false) then blightChanged(w, x, y, b and true or false) end
  end
end

--- Withered ground (D68): what the Blight leaves when it dies back. Nothing can be
-- built on it or tilled, and the Blight never spreads onto it (it's already eaten).
function M.withered(w, x, y)
  if not M.inBounds(w, x, y) or not w.witheredMap then return false end
  return w.witheredMap[idx(w, x, y)]
end
function M.setWithered(w, x, y, v)
  if M.inBounds(w, x, y) and w.witheredMap then
    w.witheredMap[idx(w, x, y)] = v
    if v and w.blightMap[idx(w, x, y)] then
      w.blightMap[idx(w, x, y)] = false
      blightChanged(w, x, y, false)
    end
  end
end

--- A boolean map as a short run-length string ("<n>a<n>b..."), for saves.
function M.packMask(mask, n)
  local out, cur, run = {}, false, 0
  for i = 1, n do
    local v = mask[i] and true or false
    if v == cur then run = run + 1
    else out[#out + 1] = tostring(run); cur, run = v, 1 end
  end
  out[#out + 1] = tostring(run)
  return table.concat(out, ",")
end
function M.unpackMask(str, n)
  local mask, i, cur = {}, 1, false
  for runStr in str:gmatch("[^,]+") do
    for _ = 1, tonumber(runStr) do if i <= n then mask[i] = cur; i = i + 1 end end
    cur = not cur
  end
  for k = i, n do mask[k] = false end
  return mask
end

--- 4-bit mask of orthogonal neighbours for which `pred(x, y)` is true.
-- Out-of-bounds neighbours count as `edgeValue`.
function M.mask(w, x, y, pred, edgeValue)
  local m = 0
  for i, d in ipairs(M.DIRS) do
    local nx, ny = x + d[1], y + d[2]
    local v
    if M.inBounds(w, nx, ny) then v = pred(nx, ny) else v = edgeValue end
    if v then m = m + 2 ^ (i - 1) end
  end
  return m
end

return M
