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

--- Convert a physical screen point to view (game-pixel) coordinates.
function M.toView(layout, sx, sy)
  return (sx - layout.offsetX) / layout.scale, (sy - layout.offsetY) / layout.scale
end

return M
