--- Seeded value noise + fractal sum (pure Lua, deterministic).

local Rng = require("src.gen.rng")

local M = {}

local function lattice(seed, ix, iy)
  local h = Rng.hash(Rng.hash(ix, iy), seed)
  return (h % 1000003) / 1000003
end

local function smooth(t) return t * t * (3 - 2 * t) end

--- Value noise in [0, 1) at (x, y) with features `cell` units apart.
function M.value(seed, x, y, cell)
  local fx, fy = x / cell, y / cell
  local ix, iy = math.floor(fx), math.floor(fy)
  local tx, ty = smooth(fx - ix), smooth(fy - iy)
  local a = lattice(seed, ix, iy)
  local b = lattice(seed, ix + 1, iy)
  local c = lattice(seed, ix, iy + 1)
  local d = lattice(seed, ix + 1, iy + 1)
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
