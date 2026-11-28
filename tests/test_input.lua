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

T["raw joystick buttons do nothing until bound, then act like any button"] = function(t)
  local st = {}
  local i = Input.new(st)
  i:joyButton(9, true); t.eq(next(i.held), nil, "unbound")
  i:joyButton(9, false)
  Input.bind(st, "precision", "joy:btn:9"); i:rebind()
  i:joyButton(9, true); t.ok(i:down("precision"))
  i:joyButton(9, false); t.ok(not i:down("precision"))
  i:keyPressed("1"); t.ok(i:down("precision"), "keyboard key kept")
end

T["a raw trigger that rests at -1 presses past half-way"] = function(t)
  local st = { bindings = { deconstruct = { "joy:axis:5+" } } }
  local i = Input.new(st)
  i:axisInit("joy:axis:5", -1)
  i:joyAxis(5, -0.98); t.ok(not i:down("deconstruct"), "resting")
  i:joyAxis(5, 0.2); t.ok(i:down("deconstruct"), "past half its travel")
  i:joyAxis(5, -0.2); t.ok(i:down("deconstruct"), "hysteresis: still held at 40%")
  i:joyAxis(5, -0.9); t.ok(not i:down("deconstruct"))
end

T["hats press and release their directions"] = function(t)
  local st = { bindings = { up = { "joy:hat:1:u" }, left = { "joy:hat:1:l" } } }
  local i = Input.new(st)
  i:joyHat(1, "lu"); t.ok(i:down("up")); t.ok(i:down("left"))
  i:joyHat(1, "u"); t.ok(i:down("up")); t.ok(not i:down("left"))
  i:joyHat(1, "c"); t.ok(not i:down("up"))
end

T["capture waits for the starting press to be let go and swallows the next input"] = function(t)
  local i = Input.new({})
  i:gamepadPressed("a")                       -- A opened the capture
  i:startCapture()
  t.eq(i:pollCapture(), nil)
  i:gamepadReleased("a")
  t.eq(i:pollCapture(), nil, "ready now")
  i:joyButton(7, true)
  t.eq(i:pollCapture(), "joy:btn:7")
  t.eq(i.capture, nil, "capture over")
  i:joyButton(7, false)
end

T["binding a button takes it away from its old action"] = function(t)
  local st = {}
  local orphans = Input.bind(st, "deconstruct", "pad:b")
  t.eq(orphans[1], "cancel", "B had only one pad binding")
  local i = Input.new(st)
  i:gamepadPressed("b"); t.ok(i:down("deconstruct")); t.ok(not i:down("cancel"))
  t.eq(Input.label("pad:b"), "B"); t.eq(Input.label("joy:btn:7"), "BUTTON 7")
  t.eq(Input.label("axis:triggerleft+"), "L2"); t.eq(Input.label("joy:hat:1:u"), "HAT 1 UP")
end

T["swap_face only changes the default bindings"] = function(t)
  local st = { swap_face = true, bindings = { confirm = { "pad:a" } } }
  local i = Input.new(st)
  i:gamepadPressed("a"); t.ok(i:down("confirm"), "custom binding wins")
  i:gamepadPressed("x"); t.ok(i:down("rotate"), "defaults still swapped")
end

return T
