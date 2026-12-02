--- Farmland and crops (D63, docs/AGRICULTURE.md). Pure Lua.
--
-- Farmland lives in f.farm.tiles (tile index -> {wet, crop}). Grass or sand is
-- tilled into farmland; a plant grows only on WET farmland, through three
-- stages over GROW seconds, then stays ripe until harvested. Harvesting gives
-- YIELD seeds and dries the tile.

local World = require("src.sim.world")
local Factory = require("src.sim.factory")

local M = {}

M.GROW = 20            -- seconds from planting to ripe (full speed day and night; playtest #8: was 60)
M.YIELD = 3            -- seeds from a ripe Pip plant
M.WATER_PER_TILE = 5   -- water used to wet one tile (by hand or by an Irrigator)
M.CROPS = {
  -- playtest #8 (D111): farms stay ahead of a 4 s Greenhouse: a 2x4 farm with a
  -- Harvester makes about 48 Pip Seeds or 32 Sprout Seeds a minute
  pip = { seed = "pip_seed", yield = 3, grow = 20 },
  -- Level 2 (D70): its own plant; it grows only in wet, FERTILIZED soil
  sprout = { seed = "sprout_seed", yield = 3, grow = 30, fert = true },
}
M.MINERALS_PER_TILE = 1   -- Minerals used to fertilize one tile

--- Seconds a crop takes to ripen (Growth upgrades shorten it, f.growMul).
function M.growTime(crop, f)
  local def = M.CROPS[crop.id] or M.CROPS.pip
  return (def.grow or M.GROW) / ((f and f.growMul) or 1)
end

function M.new(saved)
  local farm = { tiles = {}, harvested = 0 }
  if saved then
    for k, t in pairs(saved.tiles or {}) do
      local idx = tonumber(k)
      farm.tiles[idx] = { wet = t.wet or false, fert = t.fert or nil,
                          crop = t.crop and { id = t.crop.id, t = t.crop.t } or nil }
    end
    farm.harvested = saved.harvested or 0
  end
  return farm
end

function M.serialize(farm)
  local tiles = {}
  for idx, t in pairs(farm.tiles) do
    tiles[tostring(idx)] = { wet = t.wet, fert = t.fert,
                             crop = t.crop and { id = t.crop.id, t = math.floor(t.crop.t * 10) / 10 } or nil }
  end
  return { tiles = tiles, harvested = farm.harvested }
end

local function idx(w, x, y) return y * w.w + x + 1 end

function M.tile(f, x, y)
  if not f.farm or not World.inBounds(f.world, x, y) then return nil end
  return f.farm.tiles[idx(f.world, x, y)]
end

--- Ground buildings can stand on (D63): grass or sand, not farmland or water.
function M.buildable(f, x, y)
  local t = World.tile(f.world, x, y)
  if t == World.WATER then return false, "Water" end
  if M.tile(f, x, y) then return false, "Farmland" end
  return true
end

--- Grass or sand -> farmland.
function M.till(f, x, y)
  local w = f.world
  if not World.inBounds(w, x, y) then return false, "Edge of map" end
  if M.tile(f, x, y) then return false, "Already tilled" end
  if World.tile(w, x, y) == World.WATER then return false, "Water" end
  if World.blight(w, x, y) then return false, "Blighted" end
  if World.withered(w, x, y) then return false, "Withered ground" end
  if World.ore(w, x, y) > 0 then return false, "Ore" end
  if Factory.at(f, x, y) then return false, "Occupied" end
  f.farm.tiles[idx(w, x, y)] = { wet = false, crop = nil }
  f.version = f.version + 1
  f.touched = f.touched or {}; f.touched[#f.touched + 1] = idx(w, x, y)   -- (trees make way)
  return true
end

--- Wet a farmland tile using `take(amount) -> bool` (the water source).
function M.water(f, x, y, take)
  local t = M.tile(f, x, y)
  if not t then return false, "Till it first" end
  if t.wet then return false, "Already wet" end
  if not take(M.WATER_PER_TILE) then return false, "No water" end
  t.wet = true
  return true
end

--- Fertilize a farmland tile with Minerals from the Core (Level 2).
function M.fertilize(f, x, y)
  local t = M.tile(f, x, y)
  if not t then return false, "Till it first" end
  if t.fert then return false, "Already fertilized" end
  if not Factory.takeItem(f, "minerals", M.MINERALS_PER_TILE) then return false, "No Minerals" end
  t.fert = true
  return true
end

--- Plant `crop` ("pip", "sprout") from the Core's seeds.
function M.plant(f, x, y, crop)
  local t = M.tile(f, x, y)
  if not t then return false, "Till it first" end
  if t.crop then return false, "Already planted" end
  local def = M.CROPS[crop or "pip"]
  if def.fert and not t.fert then return false, "Fertilize it first" end
  if not Factory.takeItem(f, def.seed, 1) then return false, "No seeds" end
  t.crop = { id = crop or "pip", t = 0 }
  return true
end

-- (crop.t counts up to the crop's own grow time; growth upgrades speed the count)
function M.ripe(crop) return crop ~= nil and crop.t >= ((M.CROPS[crop.id] or M.CROPS.pip).grow or M.GROW) end

--- 0 sprout, 1 young, 2 ripe.
function M.stage(crop)
  if M.ripe(crop) then return 2 end
  return crop.t >= ((M.CROPS[crop.id] or M.CROPS.pip).grow or M.GROW) / 2 and 1 or 0
end

--- Pick a ripe plant at (x, y). Returns its seed item and count, or nil.
-- `replant`: keep one seed back and start a new plant (Harvester).
function M.harvest(f, x, y, replant)
  local t = M.tile(f, x, y)
  if not (t and M.ripe(t.crop)) then return nil end
  local def = M.CROPS[t.crop.id]
  local n = def.yield
  t.wet = false                                 -- harvesting dries the tile
  t.fert = nil                                  -- and uses up its Minerals
  if replant then t.crop = { id = t.crop.id, t = 0 }; n = n - 1
  else t.crop = nil end
  f.farm.harvested = f.farm.harvested + 1
  return def.seed, n
end

--- Back to grass (B on farmland): the crop, if any, is lost.
function M.clear(f, x, y)
  if not M.tile(f, x, y) then return false end
  f.farm.tiles[idx(f.world, x, y)] = nil
  f.version = f.version + 1
  return true
end

--- Grow every crop on wet farmland.
function M.update(f, dt)
  if not f.farm then return end
  local mul = f.growMul or 1                     -- Growth upgrades (Level 2)
  local bees = f.pollinated or {}                -- D92: busy Beehives nearby speed it up
  for i, t in pairs(f.farm.tiles) do
    local c = t.crop
    if c and t.wet then
      local def = M.CROPS[c.id] or M.CROPS.pip
      local grow = def.grow or M.GROW
      local m = bees[i] and mul * 1.25 or mul
      if c.t < grow and (not def.fert or t.fert) then c.t = math.min(grow, c.t + dt * m) end
    end
  end
end

--- Counts for goals: tilled, wet, planted, ripe.
function M.counts(f)
  local n = { tilled = 0, wet = 0, planted = 0, ripe = 0 }
  for _, t in pairs(f.farm and f.farm.tiles or {}) do
    n.tilled = n.tilled + 1
    if t.wet then n.wet = n.wet + 1 end
    if t.crop then n.planted = n.planted + 1 end
    if M.ripe(t.crop) then n.ripe = n.ripe + 1 end
  end
  return n
end

return M
