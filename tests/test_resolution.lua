local R = require("src.platform.resolution")

local T = {}

T["RG Rotate defaults to 3x and a 240x240 view"] = function(t)
  local L = R.compute(720, 720)
  t.eq(L.scale, 3); t.eq(L.viewW, 240); t.eq(L.viewH, 240)
  t.eq(L.offsetX, 0); t.eq(L.offsetY, 0)
end

T["RG Rotate at 2x shows 360x360"] = function(t)
  local L = R.compute(720, 720, 2)
  t.eq(L.viewW, 360); t.eq(L.viewH, 360)
end

T["640x480 picks 2x and 320x240"] = function(t)
  local L = R.compute(640, 480)
  t.eq(L.scale, 2); t.eq(L.viewW, 320); t.eq(L.viewH, 240)
end

T["1080p picks 4x and shows more world"] = function(t)
  local L = R.compute(1920, 1080)
  t.eq(L.scale, 4); t.eq(L.viewW, 480); t.eq(L.viewH, 270)
end

T["leftover pixels are centred"] = function(t)
  local L = R.compute(1000, 730)          -- 3x -> 333x243, 1 px and 1 px left over
  t.eq(L.scale, 3); t.eq(L.viewW, 333); t.eq(L.viewH, 243)
  t.eq(L.offsetX, 0); t.eq(L.offsetY, 0)
  local L2 = R.compute(725, 725)          -- 3x -> 241x241, 2 px left over -> offset 1
  t.eq(L2.offsetX, 1)
end

T["tiny windows never go below 1x"] = function(t)
  local L = R.compute(200, 150)
  t.eq(L.scale, 1); t.eq(L.viewW, 200)
end

T["user scale is clamped to something sensible"] = function(t)
  local L = R.compute(720, 720, 50)
  t.ok(L.scale <= 6, "scale clamped"); t.ok(L.viewW >= 120, "view not a sliver")
end

T["available scales on the Rotate"] = function(t)
  local s = R.availableScales(720, 720)
  t.eq(#s, 6); t.eq(s[1], 1); t.eq(s[6], 6)
end

T["screen to view coordinates"] = function(t)
  local L = R.compute(720, 720)
  local x, y = R.toView(L, 360, 90)
  t.eq(x, 120); t.eq(y, 30)
end

T["rotation swaps the layout on non-square screens"] = function(t)
  local L = R.computeRotated(640, 480, nil, 90)
  t.eq(L.viewW, 240); t.eq(L.viewH, 320); t.eq(L.realW, 640)
end

T["rotated points round-trip and rects stay on screen"] = function(t)
  for _, rot in ipairs({ 0, 90, 180, 270 }) do
    local L = R.computeRotated(720, 720, nil, rot)
    local rx, ry = R.virtualToReal(L, 100, 30)
    local vx, vy = R.realToVirtual(L, rx, ry)
    t.near(vx, 100, 1e-9, "x at " .. rot); t.near(vy, 30, 1e-9, "y at " .. rot)
    local x, y, w, h = R.rectToReal(L, 0, 0, 720, 720)
    t.eq(x, 0); t.eq(y, 0); t.eq(w, 720); t.eq(h, 720)
  end
  local L = R.computeRotated(720, 720, nil, 90)
  local x, y = R.virtualToReal(L, 0, 0)      -- virtual top-left -> real top-right
  t.eq(x, 720); t.eq(y, 0)
end

return T
