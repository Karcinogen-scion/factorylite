--- Research menu (Start > Research, or A on a Seed Library). Pauses the game (D33).
-- Concept: docs/concept/mockup_research.png.
--   D-pad: move between techs · A queue · X un-queue · B back

local Research = require("src.sim.research")
local Factory = require("src.sim.factory")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

M.COL, M.ROW = 46, 28       -- tree grid spacing in pixels
local NODE, BIG = 20, 26

local img, quads
local function loadIcons()
  if img then return end
  img = love.graphics.newImage("assets/sprites/tech.png")
  quads = {}
  for name, i in pairs(require("assets.sprites.tech")) do
    quads[name] = love.graphics.newQuad(i * 16, 0, 16, 16, img:getDimensions())
    quads[name .. "_sil"] = love.graphics.newQuad(i * 16, 16, 16, 16, img:getDimensions())
  end
end

--- Draw tech `id`'s 16x16 icon at (x, y) (silhouette when beyond the level cap).
function M.icon(id, x, y, sil)
  loadIcons()
  local def = Research.def(id)
  local Icons = require("src.ui.icons")
  if def.iconBuilding or def.iconItem then         -- Level 2 techs use their building's / item's art
    if def.iconBuilding then Icons.building(def.iconBuilding, x, y, sil and 0.25 or 1)
    else Icons.item(def.iconItem, x, y, 2) end
    if sil and def.iconItem then
      love.graphics.setColor(0.1, 0.1, 0.15, 0.7); love.graphics.rectangle("fill", x, y, 16, 16)
    end
    if def.iconUp and not sil then                 -- a stackable upgrade: a little up-arrow
      love.graphics.setColor(0.1, 0.1, 0.15, 1); love.graphics.rectangle("fill", x + 10, y, 6, 6)
      love.graphics.setColor(0.97, 0.88, 0.44, 1)
      love.graphics.rectangle("fill", x + 12, y + 1, 2, 4); love.graphics.rectangle("fill", x + 11, y + 2, 4, 1)
    end
    love.graphics.setColor(1, 1, 1, 1)
    return
  end
  local q = quads[def.icon .. (sil and "_sil" or "")]
  love.graphics.setColor(1, 1, 1, 1)
  if q then love.graphics.draw(img, q, x, y) end
end

function M.new(r, f, startAt)
  local m = { r = r, f = f, ids = Research.visible(r), hold = {}, msg = nil, msgT = 0, panX = 0 }
  -- start on what you asked for, else the first queued tech, else Victory
  local want = startAt or Research.current(r)
  if not want then
    for _, id in ipairs(m.ids) do if Research.def(id).victory and not Research.capped(r, id) then want = id end end
  end
  m.sel = want or m.ids[1]
  return m
end

local function pos(id)
  local p = Research.def(id).pos
  return math.floor(p[1] * M.COL), math.floor(p[2] * M.ROW)
end

--- The nearest tech in direction (dx, dy) from the selection.
local function step(m, dx, dy)
  local sx, sy = pos(m.sel)
  local best, bestScore
  for _, id in ipairs(m.ids) do
    if id ~= m.sel then
      local x, y = pos(id)
      local ax, ay = x - sx, y - sy
      local along = ax * dx + ay * dy
      if along > 0 then
        local across = math.abs(ax * dy) + math.abs(ay * dx)
        local score = along + across * 2
        if not bestScore or score < bestScore then best, bestScore = id, score end
      end
    end
  end
  if best then m.sel = best; return true end
  return false
end

local function say(m, text) m.msg, m.msgT = text, 1.4 end

--- Returns "close" when done.
function M.update(m, input, dt)
  if m.msgT > 0 then m.msgT = m.msgT - dt end
  if input:pressed("cancel") or input:pressed("pause") then Menu.play("ui_back"); return "close" end
  for _, d in ipairs({ { "left", -1, 0 }, { "right", 1, 0 }, { "up", 0, -1 }, { "down", 0, 1 } }) do
    if Menu.repeating(m, input, d[1], dt) and step(m, d[2], d[3]) then Menu.play("ui_move") end
  end
  local r, id = m.r, m.sel
  if input:pressed("confirm") then
    local ok, why = Research.enqueue(r, id)
    if ok then say(m, "Queued"); Menu.play("ui_select")
    else say(m, why); Menu.play("error") end
  elseif input:pressed("menu") then
    if Research.dequeue(r, id) then say(m, "Un-queued"); Menu.play("ui_back")
    else say(m, "Not queued"); Menu.play("error") end
  end
  return nil
end

local function ordinal(n)
  local s = ({ "St", "Nd", "Rd" })[n] or "Th"
  if n % 100 >= 11 and n % 100 <= 13 then s = "Th" end
  return n .. s
end


local function fmtTime(s)
  s = math.max(0, math.ceil(s))
  return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

-- An elbow link from a (right edge) to b (left edge), like the concept: the
-- trunk runs just right of the source, so it never hides behind another node.
local function link(ax, ay, bx, by, lit)
  local mx = ay == by and math.floor((ax + bx) / 2) or ax + 7
  local col = lit and C("cream", 2) or C("ink", 2)
  local function seg(x0, y0, x1, y1)
    if y0 == y1 then
      U.rect(math.min(x0, x1), y0 - 1, math.abs(x1 - x0) + 1, 3, C("ink", 0))
    else
      U.rect(x0 - 1, math.min(y0, y1), 3, math.abs(y1 - y0) + 1, C("ink", 0))
    end
  end
  seg(ax, ay, mx, ay); seg(mx, ay, mx, by); seg(mx, by, bx, by)
  U.rect(math.min(ax, mx), ay, math.abs(mx - ax) + 1, 1, col)
  U.rect(mx, math.min(ay, by), 1, math.abs(by - ay) + 1, col)
  U.rect(math.min(mx, bx), by, math.abs(bx - mx) + 1, 1, col)
end

local function drawNode(m, fonts, id, x, y)
  local r, def = m.r, Research.def(id)
  local st = Research.state(r, id)
  local s = def.big and BIG or NODE
  local fill = ({ done = C("leaf", 3), available = C("cream", 3), queued = C("cream", 3),
                  locked = C("cream", 1), capped = C("ink", 2) })[st]
  local x0, y0 = x - math.floor(s / 2), y - math.floor(s / 2)
  if def.big and st ~= "capped" then U.rect(x0 - 2, y0 - 2, s + 4, s + 4, C("ink", 0)) end
  U.rect(x0 - 1, y0 - 1, s + 2, s + 2, (def.big and st ~= "capped") and C("sun", 2) or C("ink", 0))
  U.rect(x0, y0, s, s, fill)
  U.rect(x0 + 1, y0, s - 2, 1, st == "capped" and C("ink", 2) or P.white)
  M.icon(id, x - 8, y - 8, st == "capped")
  if st == "locked" then
    local n = C("cream", 1)
    love.graphics.setColor(n[1], n[2], n[3], 0.5)
    love.graphics.rectangle("fill", x0, y0, s, s)
  end
  if def.levels then                                       -- stackable: pips, and a frame by level
    local lv = Research.level(r, id)
    local frame = ({ [1] = C("rust", 2), [2] = C("cream", 3), [3] = C("sun", 3) })[lv]
    if frame then
      love.graphics.setColor(frame)
      love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, s - 1, s - 1)
      if lv >= 2 then love.graphics.rectangle("line", x0 + 1.5, y0 + 1.5, s - 3, s - 3) end
    end
    for k = 1, def.levels do
      local px = x0 + math.floor(s / 2) - 5 + (k - 1) * 4
      U.rect(px, y0 + s - 4, 3, 3, C("ink", 0))
      U.rect(px + 1, y0 + s - 3, 1, 1, k <= lv and C("sun", 3) or C("ink", 2))
    end
  elseif st == "done" then                                 -- tick
    for i, d in ipairs({ { 0, 0 }, { 1, 1 }, { 2, 0 }, { 3, -1 }, { 4, -2 } }) do
      U.rect(x0 + s - 7 + d[1], y0 + s - 4 + d[2], 1, 1, C("leaf", 0))
    end
  end
  if id == m.sel then U.brackets(x0, y0, C("sun", 3), s) end
  local qp = Research.queuePos(r, id)
  if qp then                                               -- queue badge + progress bar
    local bx, by = x0 + s - 5, y0 - 4
    U.rect(bx, by, 9, 9, C("ink", 0)); U.rect(bx + 1, by + 1, 7, 7, C("sun", 2))
    love.graphics.setFont(fonts.mini)
    love.graphics.setColor(C("ink", 0))
    love.graphics.print(tostring(qp), bx + 3, by + 2)
  end
  local frac = Research.fraction(r, id)
  if st ~= "done" and frac > 0 then
    local bw = s - 4
    U.rect(x - math.floor(bw / 2), y0 + s + 2, bw, 3, C("ink", 0))
    U.rect(x - math.floor(bw / 2) + 1, y0 + s + 3, math.floor((bw - 2) * frac), 1, C("leaf", 4))
  end
  if st == "capped" then                                   -- "LV 2" tag
    local tag = "Lv " .. def.level
    local tw = fonts.text:getWidth(tag)
    U.rect(x - math.floor(tw / 2) - 3, y0 + s + 2, tw + 6, 11, C("ink", 0))
    U.rect(x - math.floor(tw / 2) - 2, y0 + s + 3, tw + 4, 9, C("blight", 2))
    U.text(fonts.text, tag, x - math.floor(tw / 2), y0 + s + 4, P.white)
  end
end

function M.draw(m, fonts, L)
  local r, f = m.r, m.f
  local vw, vh = L.viewW, L.viewH
  local txt = fonts.text
  local n = C("ink", 0)
  if not m.embedded then                       -- (inside the player menu, the menu draws the backdrop)
    love.graphics.setColor(n[1], n[2], n[3], 0.6)
    love.graphics.rectangle("fill", 0, 0, vw, vh)
  end

  -- header: title, seeds waiting in libraries, the queue
  U.strip(0, 0, vw, 18, 0.85)
  U.rect(0, 18, vw, 1, C("sun", 1))
  -- D80/D81: research is spent in the Core: show what it holds of the current tech's item
  local head = "In Core"
  U.text(txt, head, 4, 6, C("leaf", 4), C("ink", 0))
  local want = Research.wantsSeed(m.r)
  if not want then                                 -- nothing queued: the item the next tech would take
    for _, id in ipairs(m.ids or {}) do
      local d = Research.def(id)
      if d.seed and not r.done[id] then want = d.seed; break end
    end
  end
  want = want or "pip_seed"
  local seeds = f and require("src.sim.factory").count(f, want) or 0
  local hx = 4 + txt:getWidth(head) + 10
  Icons.item(want, hx, 5)
  U.text(txt, tostring(seeds), hx + 10, 6, C("cream", 3), C("ink", 0))
  local qx = vw - 4
  for i = math.min(#r.queue, 3), 1, -1 do
    qx = qx - 17
    M.icon(r.queue[i], qx, 1)
  end
  if #r.queue > 3 then U.text(txt, "+" .. (#r.queue - 3), qx - 12, 6, C("cream", 3)) end
  local ql = #r.queue > 0 and "Queue" or "Queue empty"
  U.text(txt, ql, qx - 4 - txt:getWidth(ql) - (#r.queue > 3 and 12 or 0), 6, C("sun", 3), C("ink", 0))

  -- tree panel
  local px, py, pw, ph = 4, 22, vw - 8, math.max(96, vh - 22 - 92)
  U.rect(px - 1, py - 1, pw + 2, ph + 2, C("ink", 0))
  U.rect(px, py, pw, ph, C("ink", 1))
  for gx = px + 6, px + pw - 2, 12 do
    for gy = py + 6, py + ph - 2, 12 do U.rect(gx, gy, 1, 1, C("ink", 2)) end
  end
  -- fit the tree: centre it, or pan to keep the selection in view
  local minX, maxX, maxY = 1e9, -1e9, 0
  for _, id in ipairs(m.ids) do
    local x, y = pos(id)
    minX, maxX, maxY = math.min(minX, x), math.max(maxX, x), math.max(maxY, y)
  end
  local treeW = maxX - minX + BIG
  local ox
  if treeW <= pw - 16 then
    ox = px + math.floor((pw - treeW) / 2) + math.floor(BIG / 2) - minX
  else
    local sx = pos(m.sel)
    local want = px + math.floor(pw / 2) - sx
    m.panX = m.panX + (want - m.panX) * 0.25
    ox = math.floor(m.panX)
  end
  -- and vertically (playtest #6: paths were cut off at the top and bottom)
  local oy
  local treeH = maxY + BIG + 6
  if treeH <= ph - 4 then
    oy = py + math.floor((ph - maxY - BIG) / 2) + math.floor(BIG / 2)
  else
    local _, sy = pos(m.sel)
    local want = py + math.floor(ph / 2) - sy
    want = math.max(py + ph - maxY - math.floor(BIG / 2) - 4, math.min(py + math.floor(BIG / 2) + 4, want))
    m.panY = (m.panY or want) + (want - (m.panY or want)) * 0.25
    oy = math.floor(m.panY)
  end
  -- clip the tree to its panel (Level 2's tree is wider than the screen)
  local prevScissorX, prevScissorY, prevScissorW, prevScissorH = love.graphics.getScissor()
  local sx0, sy0 = love.graphics.transformPoint(px, py)
  local sx1, sy1 = love.graphics.transformPoint(px + pw, py + ph)
  love.graphics.intersectScissor(math.floor(sx0), math.floor(sy0), math.max(0, math.ceil(sx1 - sx0)),
                                 math.max(0, math.ceil(sy1 - sy0)))
  for _, id in ipairs(m.ids) do                         -- links first
    local x, y = pos(id)
    local def = Research.def(id)
    for _, need in ipairs(def.needs or {}) do
      local nx, ny = pos(need)
      local hs = Research.def(need).big and BIG / 2 or NODE / 2
      local s = def.big and BIG / 2 or NODE / 2
      link(ox + nx + hs + 1, oy + ny, ox + x - s - 1, oy + y, not Research.capped(r, id))
    end
  end
  for _, id in ipairs(m.ids) do
    local x, y = pos(id)
    drawNode(m, fonts, id, ox + x, oy + y)
  end
  love.graphics.setScissor(prevScissorX, prevScissorY, prevScissorW, prevScissorH)

  -- info panel for the selection
  local id, def = m.sel, Research.def(m.sel)
  local st = Research.state(r, id)
  local ix, iy, iw, ih = 6, py + ph + 10, vw - 12, vh - (py + ph + 10) - 4
  U.window(ix, iy, iw, ih)
  local nw = txt:getWidth(def.name)
  U.rect(ix + 8, iy - 6, nw + 10, 11, C("ink", 0))
  U.rect(ix + 9, iy - 5, nw + 8, 9, st == "capped" and C("blight", 2) or C("leaf", 2))
  U.text(txt, def.name, ix + 13, iy - 4, P.white, C("ink", 0))
  U.text(txt, def.desc[1] or "", ix + 6, iy + 9, C("ink", 0))
  U.text(txt, def.desc[2] or "", ix + 6, iy + 18, C("ink", 0))
  local ly = iy + 30
  local cost = Research.cost(r, id)                 -- a stackable tech's next level doubles
  if def.levels then                                -- "LEVEL 2 OF 3"
    local lv = Research.level(r, id)
    local s = st == "done" and ("All %d levels"):format(def.levels) or ("Level %d of %d"):format(lv + 1, def.levels)
    U.text(txt, s, ix + iw - 6 - txt:getWidth(s), iy + 18, C("sun", 0))
    if st == "done" then cost = Research.costAt(id, def.levels) end
  end
  local timeText, timeX
  if def.cost > 0 then
    Icons.item(def.seed or "pip_seed", ix + 6, ly)
    local costText = cost .. ((def.seed or ""):match("_sample$") and " samples" or " seeds")
    U.text(txt, costText, ix + 17, ly, C("ink", 2))
    local left = cost - (r.progress[id] or 0)
    if st ~= "done" and st ~= "capped" then
      local rate = (r.coreRate or Research.CORE_RATE) * ((m.f and m.f.libraryMul) or 1)   -- spent in the Core (D81)
      timeText, timeX = fmtTime(left / rate), ix + 23 + txt:getWidth(costText)
    end
  end
  local status, scol
  if st == "done" then status, scol = "Researched", C("leaf", 1)
  elseif st == "queued" then
    local q = Research.queuePos(r, id)
    status, scol = q == 1 and "Researching" or ("Queued: " .. ordinal(q)), C("sun", 0)
  elseif st == "capped" then status, scol = "Level " .. def.level, C("blight", 2)
  elseif st == "locked" then status, scol = "Needs " .. Research.def(def.needs[1]).name, C("ink", 2)
  elseif def.cost == 0 then status, scol = "Known", C("leaf", 1)
  else status, scol = "Available", C("leaf", 1) end
  if st == "done" and def.cost == 0 then status = "Known" end
  local sx = ix + iw - 6 - txt:getWidth(status)
  U.text(txt, status, sx, ly, scol)
  if timeText and timeX + txt:getWidth(timeText) + 4 <= sx then U.text(txt, timeText, timeX, ly, C("ink", 2)) end   -- if it fits
  -- progress bar
  local by = ly + 11
  U.rect(ix + 6, by, iw - 12, 9, C("ink", 0))
  if def.cost > 0 then
    U.rect(ix + 7, by + 1, math.floor((iw - 14) * Research.fraction(r, id)), 7, C("leaf", 3))
    local p = st == "done" and cost or (r.progress[id] or 0)
    U.text(txt, ("%d / %d"):format(p, cost), ix + 10, by + 1, P.white)
  end
  -- buttons / message
  local bly = by + 13
  if bly + 10 <= iy + ih then
    local left
    if m.msgT > 0 and m.msg then left = m.msg
    elseif st == "queued" then left = "X unqueue"
    elseif st == "available" then left = "A queue"
    elseif st == "locked" then left = "A queue all" end
    if left then
      local w = txt:getWidth(left) + 8
      U.rect(ix + 6, bly, w, 11, C("ink", 0)); U.rect(ix + 7, bly + 1, w - 2, 9, C("sun", 4))
      U.text(txt, left, ix + 10, bly + 2, C("ink", 0))
    end
    local back = "B back"
    local w = txt:getWidth(back) + 8
    U.rect(ix + iw - 6 - w, bly, w, 11, C("ink", 0)); U.rect(ix + iw - 5 - w, bly + 1, w - 2, 9, C("sun", 2))
    U.text(txt, back, ix + iw - 2 - w, bly + 2, C("ink", 0))
  end
end

return M
