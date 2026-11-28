local Input = require("src.platform.input")

local T = {}

T["gamepad A maps to confirm (Nintendo default)"] = function(t)
  local i = Input.new({})
  i:gamepadPressed("a")
  t.ok(i:down("confirm")); t.ok(i:pressed("confirm"))
  i:endFrame()
  t.ok(i:down("confirm")); t.ok(not i:pressed("confirm"), "pressed lasts one frame")
  i:gamepadReleased("a")
  t.ok(not i:down("confirm")); t.ok(i:released("confirm"))
end

T["swap_face swaps A/B and X/Y"] = function(t)
  local i = Input.new({ swap_face = true })
  i:gamepadPressed("a"); t.ok(i:down("cancel"))
  i:gamepadPressed("x"); t.ok(i:down("rotate"))
  i:gamepadReleased("a"); t.ok(not i:down("cancel"))
end

T["triggers act as buttons with hysteresis"] = function(t)
  local i = Input.new({})
  i:gamepadAxis("triggerleft", 0.4); t.ok(not i:down("precision"))
  i:gamepadAxis("triggerleft", 0.9); t.ok(i:down("precision"))
  i:gamepadAxis("triggerleft", 0.4); t.ok(i:down("precision"), "still held above release point")
  i:gamepadAxis("triggerleft", 0.1); t.ok(not i:down("precision"))
end

T["two sources holding one action release cleanly"] = function(t)
  local i = Input.new({})
  i:keyPressed("x"); i:gamepadPressed("a")
  i:keyReleased("x"); t.ok(i:down("confirm"), "gamepad still holds it")
  i:gamepadReleased("a"); t.ok(not i:down("confirm"))
end

T["dpad vector including diagonals"] = function(t)
  local i = Input.new({})
  i:gamepadPressed("dpup"); i:gamepadPressed("dpright")
  local x, y = i:dpad()
  t.eq(x, 1); t.eq(y, -1)
end

T["left stick drives the d-pad actions"] = function(t)
  local i = Input.new({})
  i:gamepadAxis("leftx", -0.8); t.ok(i:down("left"))
  i:gamepadAxis("leftx", 0.8); t.ok(i:down("right")); t.ok(not i:down("left"))
  i:gamepadAxis("leftx", 0.0); t.ok(not i:down("right"))
end

T["releaseAll clears everything"] = function(t)
  local i = Input.new({})
  i:keyPressed("up"); i:gamepadPressed("b")
  i:releaseAll()
  t.ok(not i:down("up")); t.ok(not i:down("cancel"))
end

T["unmapped buttons are ignored"] = function(t)
  local i = Input.new({})
  i:gamepadPressed("misc1"); i:keyPressed("f12")
  t.eq(next(i.held), nil)
end

return T
