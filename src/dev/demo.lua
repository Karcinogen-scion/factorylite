--- Developer scenario (FL_DEMO=1): build a small starter line through the normal
-- placement rules — drill on the nearest iron, belt to a furnace, belt into the
-- Core — for progress screenshots and, later, simulation benchmarks.

local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")

local M = {}

local function nearestOre(w, kind, cx, cy)
  local best, bx, by = math.huge
  for y = 0, w.h - 2 do
    for x = 0, w.w - 2 do
      if World.ore(w, x, y) == kind then
        local d = (x - cx) ^ 2 + (y - cy) ^ 2
        if d < best then best, bx, by = d, x, y end
      end
    end
  end
  return bx, by
end

--- Paint belts from (ax, ay) to (bx, by): horizontal first, then vertical.
local function belt(f, ax, ay, bx, by)
  local s = Build.newStroke("conveyor", ax <= bx and 1 or 3)
  local x, y = ax, ay
  Build.strokeTo(f, s, x, y)
  while x ~= bx do x = x + (bx > x and 1 or -1); Build.strokeTo(f, s, x, y) end
  while y ~= by do y = y + (by > y and 1 or -1); Build.strokeTo(f, s, x, y) end
end

function M.build(f)
  -- the player starts with no kits (D64); the demo brings its own
  for k, n in pairs({ burner_drill = 2, stone_furnace = 1, conveyor = 40, junction = 2 }) do
    f.kits[k] = (f.kits[k] or 0) + n
  end
  local w = f.world
  local core = w.core
  local cx, cy = core.x + 1, core.y + 1
  local ix, iy = nearestOre(w, World.IRON, cx, cy)
  if not ix then return end
  -- drill on the iron with its spout facing the Core vertically; the furnace sits
  -- right in front of the spout so the drill can feed it directly (D46)
  local down = iy < cy
  local rot = down and 2 or 0
  local drill = Build.place(f, "burner_drill", ix, iy, rot)
  if not drill then return end
  local fy = down and drill.y + 2 or drill.y - 2
  local furnace = Build.place(f, "stone_furnace", drill.x, fy, rot)
  if furnace then furnace.recipe = "iron_plate" end
  if not furnace then return end
  -- belt from the furnace's spout: vertical to the Core's middle row, then into its side
  local bx = furnace.x
  local by = down and furnace.y + 2 or furnace.y - 1
  local targetRow = cy
  local s = Build.newStroke("conveyor", rot)
  local x, y = bx, by
  Build.strokeTo(f, s, x, y)
  local step = (targetRow > y) and 1 or -1
  while y ~= targetRow do
    y = y + step
    local e = Factory.at(f, x, y)
    if e and e.type == "core" then break end
    Build.strokeTo(f, s, x, y)
  end
  local sideX = (x < core.x) and core.x - 1 or core.x + 3
  local dir = (sideX > x) and 1 or -1
  while x ~= sideX and not (Factory.at(f, x + dir, y) and Factory.at(f, x + dir, y).type == "core") do
    x = x + dir
    Build.strokeTo(f, s, x, y)
  end
  -- point the last belt into the Core
  local last = Factory.at(f, x, y)
  if last and last.type == "conveyor" then Factory.setRot(f, last, (dir > 0) and 1 or 3) end
  -- the Greenhouse (D63) spits Pip Seeds into the Core next to it
  f.kits.greenhouse = (f.kits.greenhouse or 0) + 1
  local gh = Build.place(f, "greenhouse", core.x - 2, cy - 1, 1)
  if gh then gh.recipe = "pip_seed" end
  -- FL_DEMO_FARM=1: a pump on the nearest shore piped to the Core, and an irrigated
  -- Pip farm with a Harvester (research for all of it is assumed done)
  if os.getenv("FL_DEMO_FARM") then M.farm(f) end
  -- FL_DEMO_LAMPS=1: three lamps around the Core
  if os.getenv("FL_DEMO_LAMPS") then
    f.kits.lamp = 3
    for i, o in ipairs({ { -2, 4 }, { 2, 5 }, { 5, 3 } }) do
      Build.place(f, "lamp", core.x + o[1], core.y + o[2], 0, { unlocked = { lamp = true } })
    end
  end
  -- FL_DEMO_POWER=1 (D89): an Electric Drill on the iron, wired by poles to a Wind
  -- Turbine and a Battery east of the Core
  if os.getenv("FL_DEMO_POWER") then
    for k, n in pairs({ power_pole = 6, electric_drill = 1, wind_turbine = 2, battery = 1 }) do f.kits[k] = n end
    local px, py = core.x + 5, core.y + 4
    Build.place(f, "wind_turbine", px, py, 0)
    Build.place(f, "wind_turbine", px + 3, py, 0)
    Build.place(f, "battery", px + 3, py + 3, 0)
    Build.place(f, "power_pole", px + 2, py + 2, 0)
    local jx, jy = nearestOre(w, World.IRON, px - 8, py + 6)
    if jx then
      local d = Build.place(f, "electric_drill", jx, jy, 1)
      -- poles every 5 tiles from the turbines to the drill
      local x, y = px + 2, py + 2
      while math.abs(x - jx) + math.abs(y - jy) > 3 do
        local dx, dy = jx - x, jy - y
        local l = math.sqrt(dx * dx + dy * dy)
        x, y = math.floor(x + dx / l * 5 + 0.5), math.floor(y + dy / l * 5 + 0.5)
        if not Build.place(f, "power_pole", x, y, 0) then Build.place(f, "power_pole", x + 1, y, 0) end
      end
    end
  end
  -- FL_DEMO_DECOR=1 (D91): a little garden south-west of the Core
  if os.getenv("FL_DEMO_DECOR") then
    local M2 = require("src.sim.machines")
    for k, n in pairs({ flower_bed = 3, fence = 12, stone_path = 8, bench = 2, statue = 1, fountain = 1 }) do f.kits[k] = n end
    local gx, gy = core.x + 5, core.y - 2
    for i, col in ipairs({ "red", "yellow", "blue" }) do
      local fb = Build.place(f, "flower_bed", gx + i, gy, 2)
      if fb then M2.setRecipe(f, fb, col .. "_flower") end
    end
    for x = gx, gx + 5 do Build.place(f, "fence", x, gy - 1, 0) end
    for x = gx, gx + 5 do local p = Build.place(f, "stone_path", x, gy + 2, 0); if p and x % 2 == 0 then p.paint = "yellow" end end
    Build.place(f, "fountain", gx + 2, gy + 3, 0)
    local b1 = Build.place(f, "bench", gx + 1, gy + 3, 0); if b1 then b1.paint = "blue" end
    Build.place(f, "bench", gx + 4, gy + 3, 0)
    Build.place(f, "statue", gx + 5, gy + 1, 0)
    f.items.red_dye, f.items.blue_dye = 6, 3
  end
  -- FL_DEMO=defense: a short hedge wall and a stocked Pebble Thrower west of the Core
  if os.getenv("FL_DEMO_DEFENSE") then
    local open = { unlocked = { bramble_hedge = true, pebble_thrower = true } }
    f.kits.bramble_hedge, f.kits.pebble_thrower, f.kits.chest = 12, 1, (f.kits.chest or 0) + 1
    for y = core.y - 3, core.y + 5 do Build.place(f, "bramble_hedge", core.x - 6, y, 0, open) end
    local pt = Build.place(f, "pebble_thrower", core.x - 4, core.y, 3, open)
    local chest = Build.place(f, "chest", core.x - 2, core.y, 0)
    if chest then chest.store.stone = 20 end
  end
end

--- Pump -> pipes -> Core, plus a small irrigated farm and a Harvester.
function M.farm(f)
  local World = require("src.sim.world")
  local Farm = require("src.sim.farm")
  local w, core = f.world, f.world.core
  local open = { unlocked = { water_pump = true, pipe = true, irrigator = true, harvester = true, pipe_ug = true } }
  for k in pairs(open.unlocked) do f.kits[k] = 99 end
  local function free(x, y)
    return World.inBounds(w, x, y) and World.tile(w, x, y) ~= World.WATER and not World.blight(w, x, y)
           and World.ore(w, x, y) == 0 and not Factory.at(f, x, y) and not Farm.tile(f, x, y)
  end
  -- pump: the free shore tile nearest the Core
  local best, bd
  for y = 0, w.h - 1 do
    for x = 0, w.w - 1 do
      if free(x, y) and require("src.sim.water").shore(f, x, y) then
        local d = (x - core.x) ^ 2 + (y - core.y) ^ 2
        if not bd or d < bd then best, bd = { x, y }, d end
      end
    end
  end
  if not best then return end
  Build.place(f, "water_pump", best[1], best[2], 0, open)
  -- breadth-first path of free tiles from the pump to a tile touching the Core
  local start = best[1] .. "," .. best[2]
  local prev, queue, goal = { [start] = false }, { best }, nil
  local function touchesCore(x, y)
    for _, d in ipairs(World.DIRS) do
      local e = Factory.at(f, x + d[1], y + d[2])
      if e and e.type == "core" then return true end
    end
  end
  while #queue > 0 and not goal do
    local c = table.remove(queue, 1)
    for _, d in ipairs(World.DIRS) do
      local nx, ny = c[1] + d[1], c[2] + d[2]
      local key = nx .. "," .. ny
      if prev[key] == nil and free(nx, ny) then
        prev[key] = c[1] .. "," .. c[2]
        if touchesCore(nx, ny) then goal = key; break end
        queue[#queue + 1] = { nx, ny }
      end
    end
  end
  local path = {}
  while goal and goal ~= start do
    local x, y = goal:match("(-?%d+),(-?%d+)")
    path[#path + 1] = { tonumber(x), tonumber(y) }
    goal = prev[goal]
  end
  for _, p in ipairs(path) do Build.place(f, "pipe", p[1], p[2], 0, open) end
  -- a 5x3 farm beside the pipe's midpoint, with an irrigator on the pipe and a harvester
  local mid = path[math.max(1, math.floor(#path / 2))]
  if not mid then return end
  local placedIrr = false
  for _, d in ipairs(World.DIRS) do
    if not placedIrr and free(mid[1] + d[1], mid[2] + d[2]) then
      Build.place(f, "irrigator", mid[1] + d[1], mid[2] + d[2], 0, open)
      placedIrr = { mid[1] + d[1], mid[2] + d[2] }
    end
  end
  if not placedIrr then return end
  f.items.pip_seed = (f.items.pip_seed or 0) + 15
  local n = 0
  for dy = -3, 3 do
    for dx = -3, 3 do
      local x, y = placedIrr[1] + dx, placedIrr[2] + dy
      if n < 15 and free(x, y) and (dx ~= 0 or dy ~= 0) then
        Farm.till(f, x, y); Farm.plant(f, x, y, "pip")
        local t = Farm.tile(f, x, y)
        t.crop.t = (n % 3) * 25                          -- mixed growth stages
        n = n + 1
      end
    end
  end
end

return M
