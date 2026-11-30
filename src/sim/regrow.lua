--- Regrowing withered ground (Level 2, D68/D70, docs/levels/LEVEL_02.md). Pure Lua.
--
--   1. Water a withered tile (5 water) and fertilize it (1 Mineral): it's PREPARED.
--      (By hand with the Water and Fertilize tools, or a Bloom Sprinkler.)
--   2. Plant a Grass Seed on a prepared tile.
--   3. The grass spreads across prepared tiles within RANGE of the seed, a tile a
--      second, nearest first. Unprepared tiles stop it.
--   4. A grown tile is ordinary grass again (it remembers its flowers for the art).
-- Prepared ground is what the Blight likes best (src/sim/blight.lua), so plant it.
-- Also here: the Salt tool, which turns any tile into withered ground.

local World = require("src.sim.world")
local Factory = require("src.sim.factory")

local M = {}

M.RANGE = 4            -- tiles from a Grass Seed the grass spreads to
M.EVERY = 1.0          -- s per tile it spreads (D70: "1 tile per second")
M.WATER = 5            -- water to wet a withered tile
M.MINERALS = 1         -- Minerals to fertilize it
M.SALT = 1             -- Salt to wither a tile

function M.new(saved)
  local r = { prep = {}, spreads = {}, bloom = {} }
  if saved then
    for k, p in pairs(saved.prep or {}) do r.prep[tonumber(k)] = { wet = p.wet, fert = p.fert } end
    for _, s in ipairs(saved.spreads or {}) do
      local done = {}
      for _, i in ipairs(s.done or {}) do done[i] = true end
      r.spreads[#r.spreads + 1] = { x = s.x, y = s.y, t = s.t or 0, done = done }
    end
    for _, i in ipairs(saved.bloom or {}) do r.bloom[i] = true end
  end
  return r
end

function M.serialize(r)
  local prep, spreads, bloom = {}, {}, {}
  for i, p in pairs(r.prep) do prep[tostring(i)] = { wet = p.wet, fert = p.fert } end
  for _, s in ipairs(r.spreads) do
    local done = {}
    for i in pairs(s.done) do done[#done + 1] = i end
    spreads[#spreads + 1] = { x = s.x, y = s.y, t = s.t, done = done }
  end
  for i in pairs(r.bloom) do bloom[#bloom + 1] = i end
  return { prep = prep, spreads = spreads, bloom = bloom }
end

local function idx(w, x, y) return y * w.w + x + 1 end

local function reg(f)
  f.regrow = f.regrow or M.new()
  return f.regrow
end

--- The preparation state of a withered tile ({wet, fert}) or nil.
function M.prep(f, x, y)
  if not World.inBounds(f.world, x, y) then return nil end
  return reg(f).prep[idx(f.world, x, y)]
end

--- Is the tile at index i watered and fertilized (and still withered)?
function M.preparedAt(f, i)
  local p = f.regrow and f.regrow.prep[i]
  return p ~= nil and p.wet and p.fert and f.world.witheredMap[i] == true
end

local function prepTile(f, x, y)
  local w = f.world
  if not World.withered(w, x, y) then return nil, "Not withered" end
  if Factory.at(f, x, y) then return nil, "Occupied" end
  local r = reg(f)
  local i = idx(w, x, y)
  r.prep[i] = r.prep[i] or { wet = false, fert = false }
  return r.prep[i]
end

--- Water a withered tile using `take(amount) -> bool`.
function M.water(f, x, y, take)
  local p, why = prepTile(f, x, y)
  if not p then return false, why end
  if p.wet then return false, "Already wet" end
  if not take(M.WATER) then return false, "No water" end
  p.wet = true
  return true
end

--- Fertilize a withered tile with Minerals (from the Core, or `take(n)` if given).
function M.fertilize(f, x, y, take)
  local p, why = prepTile(f, x, y)
  if not p then return false, why end
  if p.fert then return false, "Already fertilized" end
  local ok
  if take then ok = take(M.MINERALS) else ok = Factory.takeItem(f, "minerals", M.MINERALS) end
  if not ok then return false, "No Minerals" end
  p.fert = true
  return true
end

local function grow(f, x, y, events)
  local r, w = reg(f), f.world
  local i = idx(w, x, y)
  World.setWithered(w, x, y, false)
  r.prep[i] = nil
  r.bloom[i] = true
  if events then events[#events + 1] = { kind = "regrow", x = x, y = y } end
end

--- Plant a Grass Seed (from the Core) on a prepared tile: the grass starts there.
function M.plant(f, x, y, events)
  local w = f.world
  local i = World.inBounds(w, x, y) and idx(w, x, y)
  if not i or not World.withered(w, x, y) then return false, "Not withered" end
  local p = reg(f).prep[i]
  if not (p and p.wet) then return false, "Water it first" end
  if not p.fert then return false, "Fertilize it first" end
  if not Factory.takeItem(f, "grass_seed", 1) then return false, "No Grass Seeds" end
  grow(f, x, y, events)
  local done = {}
  done[i] = true
  table.insert(reg(f).spreads, { x = x, y = y, t = 0, done = done })
  return true
end

--- Spread the grass: each seed claims its nearest prepared tile next to its
-- grass, within RANGE, once a second. Adds {kind="regrow", x, y} events.
function M.update(f, dt, events)
  local r = f.regrow
  if not r or #r.spreads == 0 then return end
  local w = f.world
  local W = w.w
  local keep = {}
  for _, s in ipairs(r.spreads) do
    s.t = s.t + dt
    local alive = true
    while alive and s.t >= M.EVERY do
      s.t = s.t - M.EVERY
      local best, bd
      for i in pairs(s.done) do
        local x = (i - 1) % W
        local y = (i - 1 - x) / W
        for _, d in ipairs(World.DIRS) do
          local nx, ny = x + d[1], y + d[2]
          if World.inBounds(w, nx, ny) then
            local j = idx(w, nx, ny)
            local dd = (nx - s.x) ^ 2 + (ny - s.y) ^ 2
            if not s.done[j] and dd <= (M.RANGE + 0.5) ^ 2 and M.preparedAt(f, j) and (not bd or dd < bd or
               (dd == bd and j < best)) then
              best, bd = j, dd
            end
          end
        end
      end
      if best then
        s.done[best] = true
        local x = (best - 1) % W
        grow(f, x, (best - 1 - x) / W, events)
      else
        alive = false                             -- nothing more to reach: this seed is done
      end
    end
    if alive then keep[#keep + 1] = s end
  end
  r.spreads = keep
end

--- The Salt tool: spend Salt to turn a tile into withered ground. On living
-- Blight that kills the tile (and whatever is cut off from its Heart dies back);
-- on grass it makes a firebreak the Blight can't cross.
function M.salt(f, x, y)
  local w = f.world
  if not World.inBounds(w, x, y) then return false, "Edge of map" end
  if World.tile(w, x, y) == World.WATER then return false, "Water" end
  if World.withered(w, x, y) then return false, "Already withered" end
  if Factory.at(f, x, y) then return false, "Occupied" end
  if not Factory.takeItem(f, "salt", M.SALT) then return false, "No Salt" end
  local Farm = require("src.sim.farm")
  if Farm.tile(f, x, y) then Farm.clear(f, x, y) end
  World.setWithered(w, x, y, true)
  local r = reg(f)
  r.prep[idx(w, x, y)] = nil
  r.bloom[idx(w, x, y)] = nil
  f.version = f.version + 1
  return true
end

return M
