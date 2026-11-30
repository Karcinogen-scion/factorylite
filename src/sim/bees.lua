--- Beehives (D92). Pure Lua.
-- A Beehive is busy when a blooming Flower Bed (one set to a colour) is within
-- RANGE tiles of it. Crops on farm tiles within RANGE of a busy hive grow BOOST
-- times as fast. For the Pollinators point, a hive counts when it's busy and has
-- at least FARM_TILES farm tiles within RANGE.

local Factory = require("src.sim.factory")

local M = {}

M.RANGE = 3
M.BOOST = 1.25
M.FARM_TILES = 8
M.EVERY = 2.0              -- s between re-checks (and straight away when something changes)

local function near(a, b, r)                     -- Chebyshev distance between footprints
  local dx = math.max(0, a.x - (b.x + b.size - 1), b.x - (a.x + a.size - 1))
  local dy = math.max(0, a.y - (b.y + b.size - 1), b.y - (a.y + a.size - 1))
  return math.max(dx, dy) <= r
end

function M.update(f, dt)
  f.beeT = (f.beeT or 0) + dt
  if f.beeVersion == f.version and f.beeT < M.EVERY then return end
  f.beeT, f.beeVersion = 0, f.version
  local hives, beds = {}, {}
  for _, e in pairs(f.entities) do
    if e.type == "beehive" then hives[#hives + 1] = e
    elseif e.type == "flower_bed" and e.recipe then beds[#beds + 1] = e end
  end
  f.pollinated = {}
  local w = f.world
  for _, h in ipairs(hives) do
    h.busy = false
    for _, b in ipairs(beds) do if near(h, b, M.RANGE) then h.busy = true; break end end
    h.farmTiles = 0
    for y = h.y - M.RANGE, h.y + M.RANGE do
      for x = h.x - M.RANGE, h.x + M.RANGE do
        if x >= 0 and y >= 0 and x < w.w and y < w.h then
          local i = y * w.w + x + 1
          if f.farm and f.farm.tiles[i] then
            h.farmTiles = h.farmTiles + 1
            if h.busy then f.pollinated[i] = true end
          end
        end
      end
    end
  end
end

--- Hives that count toward the Pollinators point.
function M.count(f)
  local n = 0
  for _, e in pairs(f.entities) do
    if e.type == "beehive" and e.busy and (e.farmTiles or 0) >= M.FARM_TILES then n = n + 1 end
  end
  return n
end

return M
