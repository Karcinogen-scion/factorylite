-- Non-square buildings (D98): footprints follow the facing; turning in place needs
-- room; machines still auto-face onto a belt; old saves with resized buildings load.
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Machines = require("src.sim.machines")

local T = {}

local function setup()
  local w = World.new(30, 20); w.core = { x = 25, y = 15 }
  local f = Factory.new(w, {})
  f.kits = { stone_crusher = 3, conveyor = 10, battery = 2, greenhouse = 1 }
  return f
end

T["a Stone Crusher is 2x3 facing north or south, 3x2 facing east or west"] = function(t)
  t.eq(select(1, Factory.dims("stone_crusher", 0)), 2); t.eq(select(2, Factory.dims("stone_crusher", 0)), 3)
  t.eq(select(1, Factory.dims("stone_crusher", 1)), 3); t.eq(select(2, Factory.dims("stone_crusher", 1)), 2)
  local f = setup()
  local a = Build.place(f, "stone_crusher", 2, 2, 0)
  t.eq(a.w, 2); t.eq(a.h, 3)
  t.ok(Factory.at(f, 3, 4) == a and Factory.at(f, 4, 2) == nil)
  local b = Build.place(f, "stone_crusher", 8, 2, 1)
  t.eq(b.w, 3); t.eq(b.h, 2)
  t.ok(Factory.at(f, 10, 3) == b and Factory.at(f, 8, 4) == nil)
  t.eq(#Machines.edgeTiles(a, 2), 2, "its back (south) is 2 wide: two ingredients")
  t.eq(#Machines.edgeTiles(b, 3), 2, "on its side, its back (west) is still 2")
  t.eq(#Machines.edgeTiles(b, 0), 3)
end

T["turning a non-square building in place needs room; it turns back fine"] = function(t)
  local f = setup()
  local a = Build.place(f, "stone_crusher", 2, 2, 0)            -- 2-3 x 2-4
  t.ok(Build.turn(f, a)); t.eq(a.rot, 1); t.eq(a.w, 3)           -- now 2-4 x 2-3
  t.eq(Factory.at(f, 4, 2), a); t.eq(Factory.at(f, 2, 4), nil, "the old tile is free")
  Build.place(f, "stone_crusher", 2, 4, 1)                       -- something below it
  t.ok(not Build.turn(f, a), "no room to stand up again")
  t.eq(a.rot, 1); t.eq(Factory.at(f, 4, 2), a)
end

T["a Battery has no facing, but Y turns it on its side"] = function(t)
  local f = setup()
  f.unlocked = { battery = true }
  local b = Build.place(f, "battery", 5, 5, 0, { unlocked = f.unlocked })
  t.eq(b.w, 2); t.eq(b.h, 3)
  t.ok(Build.turn(f, b)); t.eq(b.w, 3); t.eq(b.h, 2)
end

T["a non-square machine auto-faces with its back to a belt"] = function(t)
  local f = setup()
  Build.place(f, "conveyor", 5, 10, 1)                            -- a belt at (5, 10)
  -- cursor on (5, 8): facing north (2 wide, 3 deep) its back row is y = 10
  local x0, y0 = Build.origin("stone_crusher", 5, 8, 0)
  local rot = Build.autoFacing(f, "stone_crusher", x0, y0, 5, 8)
  t.ok(rot ~= nil, "found the belt")
  local x, y = Build.origin("stone_crusher", 5, 8, rot)
  local e = Build.place(f, "stone_crusher", x, y, rot)
  t.ok(e, "fits")
  local back = false
  for _, tile in ipairs(Machines.edgeTiles(e, (rot + 2) % 4)) do
    if tile[1] == 5 and tile[2] == 10 then back = true end
  end
  t.ok(back, "the belt is right behind it")
end

T["an old save whose building grew and no longer fits gets it back as a building to place"] = function(t)
  local w = World.new(30, 20); w.core = { x = 25, y = 15 }
  local f = Factory.new(w, {})
  -- two old 2x2 Greenhouses side by side: now 3x3, the second overlaps the first
  local data = { entities = { { "greenhouse", 2, 2, 0, {} }, { "greenhouse", 4, 2, 0, {} } }, kits = {} }
  local g = Factory.restore(w, data)
  local n = 0
  for _, e in pairs(g.entities) do if e.type == "greenhouse" then n = n + 1 end end
  t.eq(n, 1); t.eq(g.kits.greenhouse, 1, "the other is back on the Hotbar")
end

return T
