--- Resolution manager: integer scaling with a dynamic view size (D10, D34).
--
-- The game renders at a small "view" resolution in game pixels, then scales
-- it up by a whole number so pixels stay crisp. View = floor(screen / scale);
-- bigger screens simply show more of the world.
--
-- Pure functions here (no love.* calls) so they can be unit-tested headless.

local M = {}

M.MIN_SHORT_SIDE = 240   -- the RG Rotate at 3x shows exactly 240x240

--- Largest integer scale that keeps the short side >= MIN_SHORT_SIDE game px.
function M.autoScale(screenW, screenH)
  local short = math.min(screenW, screenH)
  return math.max(1, math.floor(short / M.MIN_SHORT_SIDE))
end

--- Compute the layout for a screen size and an optional user scale.
-- @return table {scale, viewW, viewH, offsetX, offsetY, screenW, screenH}
function M.compute(screenW, screenH, userScale)
  local scale = userScale or M.autoScale(screenW, screenH)
  -- never let a user scale make the view smaller than a sliver of the screen
  scale = math.max(1, math.min(scale, math.floor(math.min(screenW, screenH) / 120)))
  scale = math.max(scale, 1)
  local viewW = math.floor(screenW / scale)
  local viewH = math.floor(screenH / scale)
  return {
    scale = scale,
    viewW = viewW,
    viewH = viewH,
    -- leftover physical pixels (screen not divisible by scale) become a centred border
    offsetX = math.floor((screenW - viewW * scale) / 2),
    offsetY = math.floor((screenH - viewH * scale) / 2),
    screenW = screenW,
    screenH = screenH,
  }
end

--- Scales the user can pick from for this screen (1 .. a sensible maximum).
function M.availableScales(screenW, screenH)
  local maxScale = math.max(1, math.floor(math.min(screenW, screenH) / 120))
  local list = {}
  for s = 1, maxScale do list[#list + 1] = s end
  return list
end

--- Layout for a real screen with the picture rotated by `rotation` degrees
-- (0/90/180/270, the Settings "Screen rotation" option). The game lays itself
-- out on the rotated ("virtual") screen; present() rotates it back.
function M.computeRotated(realW, realH, userScale, rotation)
  rotation = (rotation or 0) % 360
  local vw, vh = realW, realH
  if rotation == 90 or rotation == 270 then vw, vh = realH, realW end
  local L = M.compute(vw, vh, userScale)
  L.rotation, L.realW, L.realH = rotation, realW, realH
  return L
end

--- Map a point on the virtual (rotated) screen to the real screen.
function M.virtualToReal(L, x, y)
  local dx, dy = x - L.screenW / 2, y - L.screenH / 2
  local r = L.rotation or 0
  local rx, ry
  if r == 90 then rx, ry = -dy, dx
  elseif r == 180 then rx, ry = -dx, -dy
  elseif r == 270 then rx, ry = dy, -dx
  else rx, ry = dx, dy end
  return (L.realW or L.screenW) / 2 + rx, (L.realH or L.screenH) / 2 + ry
end

--- Inverse of virtualToReal (for touch input on a rotated screen).
function M.realToVirtual(L, x, y)
  local dx, dy = x - (L.realW or L.screenW) / 2, y - (L.realH or L.screenH) / 2
  local r = L.rotation or 0
  local vx, vy
  if r == 90 then vx, vy = dy, -dx
  elseif r == 180 then vx, vy = -dx, -dy
  elseif r == 270 then vx, vy = -dy, dx
  else vx, vy = dx, dy end
  return L.screenW / 2 + vx, L.screenH / 2 + vy
end

--- A virtual-screen rectangle as a real-screen rectangle (for scissoring).
function M.rectToReal(L, x, y, w, h)
  local x1, y1 = M.virtualToReal(L, x, y)
  local x2, y2 = M.virtualToReal(L, x + w, y + h)
  return math.min(x1, x2), math.min(y1, y2), math.abs(x2 - x1), math.abs(y2 - y1)
end

--- Convert a physical screen point to view (game-pixel) coordinates.
function M.toView(layout, sx, sy)
  return (sx - layout.offsetX) / layout.scale, (sy - layout.offsetY) / layout.scale
end

return M
