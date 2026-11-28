local D = require("src.sim.drone")
local Cam = require("src.game.camera")

local DT = 1 / 60
local function run(d, seconds, ix, iy, boost, precision)
  for _ = 1, math.floor(seconds / DT + 0.5) do D.update(d, DT, ix or 0, iy or 0, boost, precision) end
end

local T = {}

T["reaches max speed in about accelTime"] = function(t)
  local d = D.new(1000, 1000)
  run(d, 0.10, 1, 0)
  t.ok(D.speed(d) < d.params.maxSpeed, "not yet at max after 0.10 s")
  run(d, 0.05, 1, 0)
  t.near(D.speed(d), d.params.maxSpeed, 0.01, "at max by ~0.12 s")
end

T["glides to a stop in about decelTime"] = function(t)
  local d = D.new(1000, 1000)
  run(d, 0.5, 1, 0)
  run(d, 0.12, 0, 0)
  t.ok(D.speed(d) > 0, "still gliding at 0.12 s")
  run(d, 0.08, 0, 0)
  t.near(D.speed(d), 0, 1e-6, "stopped by ~0.2 s")
end

T["diagonals are not faster"] = function(t)
  local d = D.new(1000, 1000)
  run(d, 0.5, 1, 1)
  t.near(D.speed(d), d.params.maxSpeed, 0.01)
end

T["boost multiplies top speed"] = function(t)
  local d = D.new(1000, 1000)
  run(d, 0.5, 0, 1, true)
  t.near(D.speed(d), d.params.maxSpeed * d.params.boostMul, 0.01)
end

T["soft snap settles on the tile centre after stopping"] = function(t)
  local d = D.new(1000, 1000)
  run(d, 0.37, 1, 0)       -- stop somewhere between tile centres
  run(d, 0.6, 0, 0)
  local tx = D.tileOf(d.x)
  t.near(d.x, D.tileCenter(tx), 1e-6, "x on a tile centre")
  t.near(d.y, D.tileCenter(D.tileOf(d.y)), 1e-6, "y on a tile centre")
end

T["no snapping while the d-pad is held"] = function(t)
  local d = D.new(1000, 1000)
  run(d, 1.0, 1, 0)
  t.ok(not d.snapping)
end

T["precision mode parks the drone and moves a cursor"] = function(t)
  local d = D.new(D.tileCenter(50), D.tileCenter(50))
  run(d, 0.2, 0, 0, false, true)
  t.eq(d.cursorTx, 51); t.eq(d.cursorTy, 51, "starts down-right of Sprig")
  -- press right: first step is immediate on a new direction
  D.update(d, DT, 1, 0, false, true)
  t.eq(d.cursorTx, 52)
  local x0 = d.x
  run(d, 0.18 + 0.06 * 3 + 0.001, 1, 0, false, true)
  t.ok(d.cursorTx >= 55, "key repeat moved the cursor further")
  t.near(d.x, x0, 1e-6, "drone did not move")
end

T["precision cursor stays within build range"] = function(t)
  local d = D.new(D.tileCenter(50), D.tileCenter(50))
  run(d, 0.1, 0, 0, false, true)
  run(d, 3.0, 1, 0, false, true)   -- hold right for a long time
  t.ok(d.cursorTx >= 50 + d.params.buildRange - 1, "reached the edge of the range")
  t.ok(D.inRange(d, d.cursorTx, d.cursorTy))
  run(d, 3.0, 1, 1, false, true)   -- diagonal along the edge keeps sliding in range
  t.ok(D.inRange(d, d.cursorTx, d.cursorTy))
end

T["screen-sized build range uses a rectangle"] = function(t)
  local d = D.new(D.tileCenter(50), D.tileCenter(50))
  d.rangeRect = { 7, 7 }
  t.ok(D.inRange(d, 57, 57), "corner of a 15x15 square is in range")
  t.ok(not D.inRange(d, 58, 50))
end

T["leaving precision returns targeting to the tile down-right of the drone"] = function(t)
  local d = D.new(D.tileCenter(10), D.tileCenter(10))
  local tx, ty = D.targetTile(d)
  t.eq(tx, 11); t.eq(ty, 11, "one tile down-right of Sprig")
  run(d, 0.1, 0, 0, false, true)
  D.update(d, DT, 1, 0, false, true)
  tx = D.targetTile(d)
  t.eq(tx, 12, "precision cursor starts there and moves")
  run(d, 0.1, 0, 0, false, false)
  tx = D.targetTile(d)
  t.eq(tx, 11)
end

T["bounds stop the drone at the world edge"] = function(t)
  local d = D.new(20, 20)
  d.bounds = { 8, 8, 200, 200 }
  run(d, 1.0, -1, -1)
  t.eq(d.x, 8); t.eq(d.y, 8)
end

T["camera follows without overshoot and leads movement"] = function(t)
  local c = Cam.new(0, 0)
  for _ = 1, 120 do Cam.update(c, DT, 100, 0, 0, 0, 112) end
  t.near(c.x, 100, 0.01, "settles on a still target")
  local c2 = Cam.new(0, 0)
  for _ = 1, 120 do Cam.update(c2, DT, 0, 0, 112, 0, 112) end
  t.ok(c2.x > 16, "look-ahead pushes the camera ahead of a moving drone")
  t.ok(c2.x <= 32 + 1e-6, "but no more than the look-ahead distance")
end

T["camera clamps to the world"] = function(t)
  local c = Cam.new(0, 0)
  c.bounds = { 0, 0, 640, 640 }
  Cam.update(c, DT, 0, 0, 0, 0, 112, 240, 240)
  t.eq(c.x, 120); t.eq(c.y, 120)
end

return T
