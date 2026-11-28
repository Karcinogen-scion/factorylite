--- Stage 1 test screen: resolution info + a live controller tester.
-- Later this becomes Settings -> Input test on the device.
--
-- Hold SELECT and press L1/R1 to change the scale. Hold SELECT and press Y to
-- swap the A/B and X/Y buttons.

local P = require("src.gfx.palette")
local C = P.C

local S = {}

local function rect(mode, x, y, w, h, col)
  love.graphics.setColor(col)
  love.graphics.rectangle(mode, x, y, w, h)
end

--- A rounded "solarpunk" window: green frame, ink line, cream paper.
local function window(x, y, w, h)
  rect("fill", x - 2, y - 2, w + 4, h + 4, C("leaf", 1))
  rect("fill", x - 1, y - 1, w + 2, h + 2, C("ink", 0))
  rect("fill", x, y, w, h, C("cream", 3))
  rect("fill", x + 1, y, w - 2, 1, P.white)
  for _, c in ipairs({ { x - 2, y - 2 }, { x + w - 2, y - 2 }, { x - 2, y + h - 2 }, { x + w - 2, y + h - 2 } }) do
    rect("fill", c[1], c[2], 4, 4, C("sun", 2))
  end
end

local function text(str, x, y, col, font)
  love.graphics.setFont(font)
  love.graphics.setColor(col)
  love.graphics.print(str, x, y)
end

--- One button on the controller diagram.
local function button(app, label, action, x, y, w, h)
  local on = app.ctx.input:down(action)
  rect("fill", x, y, w, h, C("ink", 0))
  rect("fill", x + 1, y + 1, w - 2, h - 2, on and C("leaf", 3) or C("cream", 1))
  local f = app.ctx.fonts.text
  text(label, x + math.floor((w - f:getWidth(label)) / 2), y + math.floor((h - 7) / 2),
       C("ink", 0), f)
end

function S.enter(app, returnTo)
  S.t = 0
  S.returnTo = returnTo
end

function S.update(app, dt)
  S.t = S.t + dt
  local input, settings = app.ctx.input, app.ctx.settings
  if input:down("map") then
    if input:pressed("menu") and S.returnTo then app:switch(S.returnTo); return end
    if input:pressed("prev") then app.ctx.changeScale(-1) end
    if input:pressed("next") then app.ctx.changeScale(1) end
    if input:pressed("rotate") then settings.swap_face = not settings.swap_face; app.ctx.applySettings() end
  end
end

function S.draw(app)
  app.ctx.view:beginHud()
  S.drawContents(app)
  app.ctx.view:endHud()
end

function S.drawContents(app)
  local L = app.ctx.layout
  local vw, vh = L.viewW, L.viewH
  local fonts = app.ctx.fonts

  -- meadow checkerboard: shows the 16 px tile grid and the view size
  for ty = 0, math.ceil(vh / 16) do
    for tx = 0, math.ceil(vw / 16) do
      rect("fill", tx * 16, ty * 16, 16, 16, ((tx + ty) % 2 == 0) and C("leaf", 2) or C("leaf", 1))
    end
  end

  -- info window
  local wx, wy, ww = 8, 8, vw - 16
  window(wx, wy, ww, 62)
  text("SPROUT & SPROCKET", wx + 6, wy + 5, C("leaf", 1), fonts.text)
  text("INPUT TEST", wx + 6, wy + 15, C("ink", 2), fonts.text)
  text(("SCREEN %dX%d"):format(L.screenW, L.screenH), wx + 6, wy + 27, C("ink", 0), fonts.text)
  text(("SCALE %dX  VIEW %dX%d"):format(L.scale, vw, vh), wx + 6, wy + 37, C("ink", 0), fonts.text)
  text(("%s  FPS %d"):format(love.system.getOS():upper(), love.timer.getFPS()),
       wx + 6, wy + 47, C("ink", 0), fonts.text)

  -- controller tester
  local cx, cy = math.floor(vw / 2), wy + 62 + 14
  window(cx - 110, cy, 220, 112)
  local bx, by = cx - 110, cy
  button(app, "L1", "prev", bx + 8, by + 6, 26, 11)
  button(app, "L2", "precision", bx + 38, by + 6, 26, 11)
  button(app, "R2", "deconstruct", bx + 156, by + 6, 26, 11)
  button(app, "R1", "next", bx + 186, by + 6, 26, 11)
  -- D-pad
  local dx, dy = bx + 40, by + 52
  button(app, "", "up", dx - 6, dy - 20, 12, 13)
  button(app, "", "down", dx - 6, dy + 7, 12, 13)
  button(app, "", "left", dx - 19, dy - 6, 13, 12)
  button(app, "", "right", dx + 6, dy - 6, 13, 12)
  -- ABXY, Nintendo positions: X top, A right, B bottom, Y left
  local fx, fy = bx + 180, by + 52
  button(app, "X", "menu", fx - 7, fy - 22, 14, 13)
  button(app, "B", "cancel", fx - 7, fy + 9, 14, 13)
  button(app, "Y", "rotate", fx - 24, fy - 6, 14, 13)
  button(app, "A", "confirm", fx + 10, fy - 6, 14, 13)
  button(app, "SEL", "map", cx - 34, by + 46, 30, 11)
  button(app, "START", "pause", cx + 2, by + 46, 34, 11)
  local code = app.ctx.input.lastRaw
  local raw = code and require("src.platform.input").label(code) or "PRESS ANY BUTTON"
  local acts = code and app.ctx.input.map[code]
  if code then raw = raw .. " -> " .. (acts and table.concat(acts, ","):upper() or "NOTHING") end
  text("LAST: " .. raw, bx + 8, by + 84, C("ink", 2), fonts.text)
  text(app.ctx.settings.swap_face and "A/B SWAPPED" or "A/B NORMAL", bx + 8, by + 96, C("leaf", 1), fonts.text)
  -- connected controllers (name + whether SDL treats it as a gamepad)
  local js = love.joystick.getJoysticks()
  local info = #js == 0 and "NO CONTROLLER" or ""
  for i, j in ipairs(js) do
    if i > 2 then break end
    info = info .. (i > 1 and " / " or "") .. j:getName():upper():sub(1, 16) .. (j:isGamepad() and " (PAD)" or " (JOY)")
  end
  text(info, bx + 70, by + 96, C("ink", 2), fonts.text)

  -- hint strip
  local hint = "SEL+L1/R1 SCALE  SEL+Y SWAP  SEL+X BACK"
  local hw = fonts.text:getWidth(hint)
  rect("fill", 0, vh - 12, vw, 12, C("ink", 0))
  text(hint, math.floor((vw - hw) / 2), vh - 10, C("cream", 3), fonts.text)
end

return S
