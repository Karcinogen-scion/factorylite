--- Player menu → Crafting tab (replaces the old build menu), and the
-- Fabricator's recipe picker (D63: "the same UI").
-- Sections are rows: Logistics, Production, Farming, Defense (only what you can
-- build shows, D61).
--   Crafting:   UP/DOWN section · LEFT/RIGHT item · A craft 1 (hold: +4) (playtest #7: no 'put in hand')
--   Fabricator: UP/DOWN section · LEFT/RIGHT item · A make this kit

local Factory = require("src.sim.factory")
local BuildR = require("src.render.buildings")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local BUILDINGS = require("data.buildings")
local Line = require("src.ui.recipeline")
local C = P.C

local M = {}

M.SECTIONS = { { id = "logistics", name = "Logistics" }, { id = "production", name = "Production" },
               { id = "farming", name = "Farming" }, { id = "defense", name = "Defense" },
               { id = "power", name = "Power" }, { id = "decor", name = "Decor" } }

--- opts.fabricator = {current = building id, time = seconds per kit}: recipe-picker mode.
function M.new(level, unlocked, opts)
  local m = { sec = 1, sel = {}, hold = {}, yT = nil, unlocked = unlocked or {}, msg = nil, msgT = 0,
              fab = opts and opts.fabricator }
  m.sections = {}
  m.isPart = {}
  if m.fab then                                    -- Level 2: parts (gears) the Fabricator can make
    local R = require("data.recipes")
    local parts = {}
    for _, r in ipairs(R.fabricator) do
      if r.part and (r.always or m.unlocked[r.id]) then parts[#parts + 1] = r.id; m.isPart[r.id] = r end
    end
    if #parts > 0 then m.sections[1] = { id = "parts", name = "Parts", items = parts } end
  end
  for _, sec in ipairs(M.SECTIONS) do
    local list = {}
    for _, id in ipairs(require("src.game.catalog").forLevel(level)) do   -- D81: one catalog
      local def = BUILDINGS[id]
      if def and def.category == sec.id and not (def.locked and not m.unlocked[id]) then list[#list + 1] = id end
    end
    if #list > 0 then m.sections[#m.sections + 1] = { id = sec.id, name = sec.name, items = list } end
  end
  for i = 1, #m.sections do
    m.sel[i] = 1
    if m.fab then                                  -- start on the kit being made
      for k, id in ipairs(m.sections[i].items) do
        if id == m.fab.current then m.sec, m.sel[i] = i, k end
      end
    end
  end
  return m
end

local function current(m)
  local s = m.sections[m.sec]
  return s and s.items[m.sel[m.sec]]
end

local function say(m, text) m.msg, m.msgT = text, 1.4 end

--- Returns {pick = id} when a building goes into your hand, else nil.
function M.update(m, f, input, dt)
  m.dt = dt
  if m.msgT > 0 then m.msgT = m.msgT - dt end
  local ns = #m.sections
  if ns == 0 then return nil end
  if Menu.repeating(m, input, "up", dt) then m.sec = (m.sec - 2) % ns + 1; Menu.play("ui_move") end
  if Menu.repeating(m, input, "down", dt) then m.sec = m.sec % ns + 1; Menu.play("ui_move") end
  local n = #m.sections[m.sec].items
  if Menu.repeating(m, input, "left", dt) then m.sel[m.sec] = (m.sel[m.sec] - 2) % n + 1; Menu.play("ui_move") end
  if Menu.repeating(m, input, "right", dt) then m.sel[m.sec] = m.sel[m.sec] % n + 1; Menu.play("ui_move") end
  -- tap a card: select it (tap it again: craft one, or pick it in the Fabricator)
  local tapAgain = false
  if input.tap and m.rects then
    for _, r in ipairs(m.rects) do
      if input.tap.x >= r[1] and input.tap.x < r[1] + r[3] and input.tap.y >= r[2] and input.tap.y < r[2] + r[4] then
        if m.sec == r[5] and m.sel[m.sec] == r[6] then tapAgain = true
        else m.sec, m.sel[r[5]] = r[5], r[6]; Menu.play("ui_move") end
      end
    end
  end
  local id = current(m)
  if m.fab then                                    -- Fabricator: A picks the recipe
    if input:pressed("confirm") or tapAgain then Menu.play("ui_select"); return { pick = id } end
    return nil
  end
  -- A: craft one; keep holding to add 4 more (playtest #7: A crafts)
  if input:pressed("confirm") or tapAgain then
    m.yT = 0
    local ok, why = Factory.queueCraft(f, id)
    say(m, ok and "Crafting 1" or why)
    Menu.play(ok and "rotate" or "error")
  elseif m.yT and input:down("confirm") then
    m.yT = m.yT + dt
    if m.yT >= 0.45 and m.yT - dt < 0.45 then
      local queued = 0
      for _ = 1, 4 do if Factory.queueCraft(f, id) then queued = queued + 1 end end
      say(m, queued > 0 and ("Crafting " .. (queued + 1)) or "Need more resources")
    end
  else
    m.yT = nil
  end
  return nil
end

local function queued(f, id)
  local n = 0
  for _, q in ipairs(f.queue) do if q == id then n = n + 1 end end
  return n
end

--- Draw inside the content area (x, y, w, h).
function M.draw(m, f, fonts, x, y, w, h)
  local txt, mini = fonts.text, fonts.mini
  m.rects = {}
  local card, gap = 26, 3
  local rowH = card + 12
  local ry = y + 2
  -- the sections scroll (playtest: Defense fell off the bottom); keep the
  -- selected one in view
  local infoH0 = m.fab and 34 or 56
  local fit = math.max(1, math.floor((h - infoH0 - 2) / rowH))
  m.top = m.top or 1
  if m.sec < m.top then m.top = m.sec end
  if m.sec > m.top + fit - 1 then m.top = m.sec - fit + 1 end
  m.top = math.max(1, math.min(m.top, #m.sections - fit + 1))
  local last = math.min(#m.sections, m.top + fit - 1)
  -- playtest #7: the rows glide instead of jumping
  m.topShown = U.ease(m.topShown or m.top, m.top, m.dt or 0)
  local from = math.max(1, math.floor(m.topShown))
  ry = ry - math.floor((m.topShown - from) * rowH + 0.5)
  local sx, sy = love.graphics.transformPoint(x, y + 1)
  local ex, ey = love.graphics.transformPoint(x + w, y + 2 + fit * rowH)
  love.graphics.setScissor(math.floor(sx), math.floor(sy), math.ceil(ex - sx), math.ceil(ey - sy))
  for si = from, math.min(#m.sections, last + 1) do
    local sec = m.sections[si]
    local on = si == m.sec
    U.text(txt, sec.name, x + 4, ry, on and C("leaf", 1) or C("ink", 2))
    if on then U.rect(x + 4, ry + 8, txt:getWidth(sec.name), 1, C("leaf", 2)) end
    -- keep the selected card in view
    local perRow = math.floor((w - 8) / (card + gap))
    local first = math.max(1, math.min(m.sel[si] - perRow + 1, #sec.items - perRow + 1))
    if m.sel[si] < first then first = m.sel[si] end
    for i = first, math.min(#sec.items, first + perRow - 1) do
      local id = sec.items[i]
      local cx, cy = x + 4 + (i - first) * (card + gap), ry + 11
      local sel = on and i == m.sel[si]
      U.rect(cx, cy, card, card, C("ink", 0))
      U.rect(cx + 1, cy + 1, card - 2, card - 2, sel and C("leaf", 4) or (on and C("cream", 2) or C("cream", 1)))
      if m.isPart[id] then                           -- a part: its item icon, twice the size
        Icons.item(id, cx + 5, cy + 3, 2)
      else
        local img, q = BuildR.quad(BuildR.iconName(id))
        local _, _, qw, qh = q:getViewport()
        local sc = qw > 16 and 0.5 or 1                -- 2x2 buildings at half size
        love.graphics.setColor(1, 1, 1, on and 1 or 0.6)
        love.graphics.draw(img, q, cx + math.floor((card - qw * sc) / 2), cy + math.floor((card - qh * sc) / 2) - 2, 0, sc, sc)
      end
      local k = m.isPart[id] and Factory.count(f, id) or Factory.kitCount(f, id)
      local s = "x" .. k
      local sw = mini:getWidth(s)
      U.rect(cx + card - 5 - sw, cy + card - 9, sw + 4, 8, C("ink", 0))
      love.graphics.setFont(mini)
      love.graphics.setColor(k > 0 and C("cream", 3) or C("red", 2))
      love.graphics.print(s, cx + card - 3 - sw, cy + card - 7)
      if sel then U.brackets(cx + 1, cy + 1, C("sun", 2), card - 2) end
      if m.fab and id == m.fab.current then          -- the kit being made: a gold corner
        U.rect(cx + 1, cy + 1, 5, 5, C("sun", 2)); U.rect(cx + 2, cy + 2, 3, 3, C("sun", 4))
      end
      m.rects[#m.rects + 1] = { cx, cy, card, card, si, i }
    end
    if #sec.items > perRow then U.text(txt, "< >", x + w - 22, ry, C("leaf", 1)) end
    ry = ry + rowH
  end
  love.graphics.setScissor()
  -- more sections above / below
  local function arrow(ax, ay, up)
    for k = 0, 2 do U.rect(ax - k, ay + (up and k or (2 - k)), 1 + 2 * k, 1, C("leaf", 1)) end
  end
  if m.top > 1 then arrow(x + w - 40, y + 3, true) end
  if last < #m.sections then arrow(x + w - 40, y + fit * rowH - 3, false) end
  -- info panel for the selection
  local id = current(m)
  local infoH = m.fab and 34 or 56                -- the Fabricator's window is shorter
  local py = y + h - infoH
  U.rect(x + 2, py, w - 4, infoH - 2, C("cream", 2))
  if not id then return end
  if m.isPart[id] then                             -- a part: name, what it's for, its recipe
    local r = m.isPart[id]
    local name = require("data.items")[id].name
    U.text(txt, name, x + 7, py + 4, C("ink", 0))
    local have = ("In Core %d"):format(Factory.count(f, id))
    U.text(txt, have, x + w - 7 - txt:getWidth(have), py + 4, C("ink", 0))
    U.text(txt, Line.inputs(r.inputs, r.time), x + 7, py + 13, C("ink", 0))
    local hint = (id == m.fab.current) and "Making this now  B close" or "A make this  B close"
    if m.msgT > 0 and m.msg then hint = m.msg end
    U.text(txt, hint, x + 7, py + 22, (m.msgT > 0) and C("sun", 0) or C("leaf", 1))
    return
  end
  local def = BUILDINGS[id]
  U.text(txt, def.name, x + 7, py + 4, C("ink", 0))
  U.text(txt, ("%dx%d"):format(def.w or def.size, def.h or def.size), x + 11 + txt:getWidth(def.name), py + 4, C("cream", 0))
  local lineY, hintY = py + 33, py + 43
  if m.fab then
    lineY, hintY = py + 13, py + 22
  else
    U.text(txt, def.desc or "", x + 7, py + 14, C("ink", 2))
    if def.smog then U.text(txt, "Dirty: makes smog", x + 7, py + 23, C("blight", 2))
    else U.text(txt, "Clean: no smog", x + 7, py + 23, C("leaf", 1)) end
  end
  -- the recipe as a ratio line (by hand at the Core, or in the Fabricator)
  local craftTime = m.fab and m.fab.time or Factory.CRAFT_TIME
  local line = Line.inputs(def.kit or {}, craftTime)
  local enough = true
  for item, need in pairs(def.kit or {}) do if Factory.count(f, item) < need then enough = false end end
  U.text(txt, line, x + 7, lineY, (enough or m.fab) and C("ink", 0) or C("red", 1))
  local kits = ("Have %d"):format(Factory.kitCount(f, id))
  local q = queued(f, id)
  if q > 0 then kits = kits .. (" +%d"):format(q) end
  U.text(txt, kits, x + w - 7 - txt:getWidth(kits), py + 4, C("ink", 0))
  local hint = "A craft (hold: 5)  up/down section"
  if m.fab then hint = (id == m.fab.current) and "Making this now  B close" or "A make this  B close" end
  if m.msgT > 0 and m.msg then hint = m.msg end
  U.text(txt, hint, x + 7, hintY, (m.msgT > 0) and C("sun", 0) or C("leaf", 1))
end

return M
