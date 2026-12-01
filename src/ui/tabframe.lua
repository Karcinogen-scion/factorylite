--- The building menus' frame (playtest #7, D107), mirroring the player menu: tabs
-- along the top (L1/R1), then a strip with the building's icon, name and status,
-- then a window for the open tab. Used by the machine and chest menus.

local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local BuildR = require("src.render.buildings")
local Menu = require("src.ui.menu")
local C = P.C

local M = {}

M.TOP = 16

--- L1/R1 and tab taps. Returns true if the tab changed.
function M.update(m, input, n)
  local dir = (input:pressed("next") and 1 or 0) - (input:pressed("prev") and 1 or 0)
  if input.tap and m.tabRects then
    for i, r in pairs(m.tabRects) do
      if input.tap.x >= r[1] and input.tap.x < r[1] + r[3] and input.tap.y >= r[2] and input.tap.y < r[2] + r[4] then
        if m.tab ~= i then m.tab = i; Menu.play("ui_move"); return true end
        return false
      end
    end
  end
  if dir ~= 0 and n > 1 then
    m.tab = (m.tab - 1 + dir) % n + 1
    Menu.play("ui_move")
    return true
  end
  return false
end

--- Draws the frame in (0, 0, vw, vh). tabs: names; m.tab: the open one; icon: a
-- building type (or nil). Returns the content box x, y, w, h.
function M.draw(m, fonts, vw, vh, tabs, name, icon, status, statusCol)
  local f = fonts.text
  local n = C("ink", 0)
  U.rect(-1, -1, vw + 2, vh + 2, n)
  love.graphics.setColor(n[1], n[2], n[3], 0.55)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  -- tabs
  U.strip(0, 0, vw, M.TOP, 0.9)
  U.rect(0, M.TOP - 1, vw, 1, C("sun", 1))
  if #tabs > 1 then
    U.text(f, "L", 3, 5, C("sun", 3), C("ink", 0))
    U.text(f, "R", vw - 8, 5, C("sun", 3), C("ink", 0))
  end
  local total = 0
  for _, t in ipairs(tabs) do total = total + f:getWidth(t) + 12 end
  local tx = math.floor((vw - total) / 2)
  m.tabRects = {}
  for i, t in ipairs(tabs) do
    local tw = f:getWidth(t) + 10
    U.rect(tx, 2, tw, M.TOP - 3, C("ink", 0))
    U.rect(tx + 1, 3, tw - 2, M.TOP - 5, i == m.tab and C("sun", 3) or C("cream", 0))
    U.text(f, t, tx + 5, 5, C("ink", 0))
    m.tabRects[i] = { tx, 0, tw, M.TOP }
    tx = tx + tw + 2
  end
  -- the name strip: icon, name, status
  local ny = M.TOP + 3
  U.rect(2, ny, vw - 4, 18, C("ink", 1))
  if icon then
    local img, q = BuildR.quad(BuildR.iconName(icon))
    if img and q then
      local _, _, qw = q:getViewport()
      local sc = qw > 16 and 16 / qw or 1
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, q, 4, ny + 1, 0, sc, sc)
    end
  end
  U.text(f, name, 24, ny + 5, C("cream", 3))
  if status then
    local sw = f:getWidth(status)
    U.rect(vw - 12 - sw, ny + 6, 5, 5, C(statusCol, 2))
    U.text(f, status, vw - 5 - sw, ny + 5, C(statusCol, P[statusCol][3] and 3 or 2))
  end
  local cy = ny + 22
  local x, y, w, h = 4, cy, vw - 8, vh - cy - 4
  U.window(x, y, w, h)
  return x, y, w, h
end

--- The control hint along the bottom of the content box (a message, if one is up).
function M.hint(fonts, text, x, y, w, h, msg)
  U.rect(x + 2, y + h - 14, w - 4, 12, C("cream", 2))
  U.text(fonts.text, msg or text, x + 7, y + h - 12, msg and C("sun", 0) or C("leaf", 1))
end

--- A "< 5 >" amount picker. Returns its width.
function M.stepper(f, x, y, value, on)
  local s = on and ("< %s >"):format(value) or value
  local w = f:getWidth(s) + 6
  U.rect(x - w, y - 1, w, 10, on and C("sun", 3) or C("cream", 0))
  U.text(f, s, x - w + 3, y, C("ink", 0))
  return w
end

--- A 26 px item slot with a count ("7/10", or "7").
function M.slot(fonts, id, n, cap, x, y)
  local Icons = require("src.ui.icons")
  local mini = fonts.mini or fonts.text
  U.rect(x, y, 26, 26, C("ink", 0))
  U.rect(x + 1, y + 1, 24, 24, C("cream", 1))
  if id then Icons.item(id, x + 5, y + 2, 2) end
  local s = cap and ("%d/%d"):format(n, cap) or tostring(n)
  love.graphics.setFont(mini)
  local sw = mini:getWidth(s)
  U.rect(x + 25 - sw - 3, y + 17, sw + 2, 8, C("ink", 0))
  love.graphics.setColor(C("cream", 3))
  love.graphics.print(s, x + 25 - sw - 2, y + 19)
end

--- Rows that scroll smoothly (like the Victory tab). `l` keeps sel/shown/scroll;
-- `draw(i, rowY)` draws row i. Keeps the selected row in view.
function M.rows(l, n, rowH, x, top, w, bottom, dt, draw)
  local fits = math.max(1, math.floor((bottom - top) / rowH))
  l.scroll = l.scroll or 0
  if l.sel then
    if l.sel - 1 < l.scroll then l.scroll = l.sel - 1 end
    if l.sel > l.scroll + fits then l.scroll = l.sel - fits end
  end
  l.scroll = math.max(0, math.min(l.scroll, math.max(0, n - fits)))
  l.shown = U.ease(l.shown or l.scroll, l.scroll, dt or 0)
  local sx, sy = love.graphics.transformPoint(x, top)
  local ex, ey = love.graphics.transformPoint(x + w, bottom)
  love.graphics.setScissor(math.floor(sx), math.floor(sy), math.max(0, math.ceil(ex - sx)), math.max(0, math.ceil(ey - sy)))
  local yy = top - math.floor(l.shown * rowH + 0.5)
  l.rects = {}
  for i = 1, n do
    if yy > top - rowH and yy < bottom then
      draw(i, yy)
      l.rects[i] = { x, yy, w, rowH }
    end
    yy = yy + rowH
  end
  love.graphics.setScissor()
  return fits
end

--- Which row a tap hit (or nil).
function M.tapped(l, input)
  if not (input.tap and l.rects) then return nil end
  for i, r in pairs(l.rects) do
    if input.tap.x >= r[1] and input.tap.x < r[1] + r[3] and input.tap.y >= r[2] and input.tap.y < r[2] + r[4] then
      return i
    end
  end
end

return M
