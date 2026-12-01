--- The Victory Points tab of the player menu (playtest #7, D107; it was in the pause
-- menu). At the top, the Archivist's Request: A accepts it, and from then on what's
-- belted into the Core counts (a bar at the top right of the screen shows it). Below,
-- the score and every way to earn points, scrolling smoothly.
--
-- `p` (the play state) supplies: rows() -> { {src, label, prog, pts} }, score() ->
-- total, target, needsLandmark, landmarkName; request() -> {name, n, got, accepted} or
-- nil (none left) or false (no Requests in this level); accept(); help(src).

local Dialogue = require("src.ui.dialogue")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

M.ROW = 34          -- pixels per row

function M.new(p) return { p = p, scroll = 0, shown = 0, hold = {} } end

function M.update(v, input, dt)
  local rows = v.p.rows()
  if Menu.repeating(v, input, "up", dt) and v.scroll > 0 then v.scroll = v.scroll - 1; Menu.play("ui_move") end
  if Menu.repeating(v, input, "down", dt) and v.scroll < math.max(0, #rows - (v.fits or 1)) then
    v.scroll = v.scroll + 1; Menu.play("ui_move")
  end
  if input:pressed("confirm") then
    local r = v.p.request()
    if r and not r.accepted then v.p.accept(); Menu.play("ui_select") else Menu.play("error") end
  end
  v.shown = U.ease(v.shown, v.scroll, dt)
end

function M.draw(v, fonts, x, y, w, h)
  local f = fonts.text
  local total, t, needsLm, lmName = v.p.score()
  -- the Archivist's Request
  local ry = y + 6
  local req = v.p.request()
  if req ~= false then
    U.rect(x + 6, ry - 2, w - 12, 30, req and not req.accepted and C("sun", 3) or C("cream", 1))
    U.text(f, "Archivist's Request", x + 10, ry, C("ink", 0))
    if not req then
      U.text(f, "All done for this level.", x + 10, ry + 10, C("ink", 2))
    elseif not req.accepted then
      U.text(f, ("%d %s. 1 point."):format(req.n, req.name), x + 10, ry + 10, C("ink", 1))
      U.text(f, "A: accept, then belt them in.", x + 10, ry + 19, C("ink", 2))
    else
      local s = ("%d/%d"):format(req.got, req.n)
      U.text(f, s, x + w - 10 - f:getWidth(s), ry, C("ink", 1))
      U.text(f, req.name, x + 10, ry + 10, C("ink", 1))
      local bx, bw = x + 10, w - 20
      U.rect(bx, ry + 20, bw, 5, C("ink", 0))
      U.rect(bx + 1, ry + 21, math.floor((bw - 2) * math.min(1, req.got / req.n)), 3, C("leaf", 3))
    end
    ry = ry + 34
  end
  -- the score
  U.text(f, ("%d points"):format(total), x + 8, ry, C("ink", 0))
  U.text(f, ("Bronze %d  Silver %d  Gold %d"):format(t[1], t[2], t[3]), x + 8, ry + 9, C("ink", 2))
  ry = ry + 19
  if needsLm then
    for _, l in ipairs(Dialogue.wrap(f, "To win, also restore the " .. lmName .. ".", w - 16)) do
      U.text(f, l, x + 8, ry, C("red", 1)); ry = ry + 9
    end
  end
  ry = ry + 4
  -- every way to earn points, scrolling smoothly
  local rows = v.p.rows()
  local top, bottom = ry, y + h - 14
  v.fits = math.max(1, math.floor((bottom - top) / M.ROW))
  v.scroll = math.min(v.scroll, math.max(0, #rows - v.fits))
  local sx, sy = love.graphics.transformPoint(x + 4, top)
  local ex, ey = love.graphics.transformPoint(x + w - 4, bottom)
  love.graphics.setScissor(math.floor(sx), math.floor(sy), math.max(0, math.ceil(ex - sx)), math.max(0, math.ceil(ey - sy)))
  local yy = top - math.floor(v.shown * M.ROW + 0.5)
  for _, r in ipairs(rows) do
    if yy > top - M.ROW and yy < bottom then
      U.rect(x + 6, yy - 2, w - 12, M.ROW - 3, r.pts > 0 and C("leaf", 4) or C("cream", 1))
      U.text(f, r.label, x + 10, yy, C("ink", 0))
      U.text(f, r.prog, x + w - 10 - f:getWidth(r.prog), yy, C("ink", 1))
      local lines = Dialogue.wrap(f, v.p.help(r.src) or "", w - 24)
      for k = 1, math.min(2, #lines) do U.text(f, lines[k], x + 10, yy + k * 10, C("ink", 2)) end
    end
    yy = yy + M.ROW
  end
  love.graphics.setScissor()
  if v.scroll > 0 then U.text(f, "^", x + w - 12, top - 10, C("sun", 1)) end
  if v.scroll + v.fits < #rows then U.text(f, "v", x + w - 12, bottom, C("sun", 1)) end
  U.text(f, "Up/down scroll", x + 8, y + h - 12, C("leaf", 1))
end

return M
