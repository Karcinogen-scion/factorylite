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
  -- a fabricator with its back on the plate belt (vacuum intake), spitting Pip
  -- Seeds straight into a Seed Library in front of it
  Build.place(f, "fabricator", core.x + 4, cy - 2, 0)
  Build.place(f, "seed_library", core.x + 4, cy - 4, 0)
  -- FL_DEMO_LAMPS=1: three lamps around the Core
  if os.getenv("FL_DEMO_LAMPS") then
    f.kits.lamp = 3
    for i, o in ipairs({ { -2, 4 }, { 2, 5 }, { 5, 3 } }) do
      Build.place(f, "lamp", core.x + o[1], core.y + o[2], 0, { unlocked = { lamp = true } })
    end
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

return M
