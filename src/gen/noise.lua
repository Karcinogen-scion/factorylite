--- Seeded value noise + fractal sum (pure Lua, deterministic).

local Rng = require("src.gen.rng")

local M = {}

local function lattice(seed, ix, iy)
  local h = Rng.hash(Rng.hash(ix, iy), seed)
  return (h % 1000003) / 1000003
end

local function smooth(t) return t * t * (3 - 2 * t) end

-- The last cell's four corners per seed: neighbouring tiles share a cell, so a
-- map scan reuses most of them (big Sandbox maps). Same values, far fewer hashes.
local cache, cached = {}, 0

--- Value noise in [0, 1) at (x, y) with features `cell` units apart.
function M.value(seed, x, y, cell)
  local fx, fy = x / cell, y / cell
  local ix, iy = math.floor(fx), math.floor(fy)
  local tx, ty = smooth(fx - ix), smooth(fy - iy)
  local k = cache[seed]
  if not k then
    if cached > 256 then cache, cached = {}, 0 end
    k = {}; cache[seed] = k; cached = cached + 1
  end
  if k[1] ~= ix or k[2] ~= iy then
    k[1], k[2] = ix, iy
    k[3], k[4] = lattice(seed, ix, iy), lattice(seed, ix + 1, iy)
    k[5], k[6] = lattice(seed, ix, iy + 1), lattice(seed, ix + 1, iy + 1)
  end
  local a, b, c, d = k[3], k[4], k[5], k[6]
  local top = a + (b - a) * tx
  local bot = c + (d - c) * tx
  return top + (bot - top) * ty
end

--- Fractal sum of value noise over several cell sizes (largest first).
function M.fbm(seed, x, y, cells)
  local sum, amp, total = 0, 1, 0
  for i, cell in ipairs(cells) do
    sum = sum + M.value(seed + i * 101, x, y, cell) * amp
    total = total + amp
    amp = amp * 0.5
  end
  return sum / total
end

return M
