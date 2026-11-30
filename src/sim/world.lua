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

--- Ore quality (D69): how rich the ore at (x, y) is, from its distance to the
-- Core's centre. Plain (x1) near the Core, rich (x1.5) farther out, very rich (x2)
-- far away. The same everywhere (D81); `w.richBands` is only for tests.
M.RICH_BANDS = { 16, 28 }
function M.richness(w, x, y)
  if not w.core then return 1 end
  local b = w.richBands or M.RICH_BANDS
  local dx, dy = x + 0.5 - (w.core.x + 1.5), y + 0.5 - (w.core.y + 1.5)
  local d = math.sqrt(dx * dx + dy * dy)
  if d >= b[2] then return 2 elseif d >= b[1] then return 1.5 end
  return 1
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
