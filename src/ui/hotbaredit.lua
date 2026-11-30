--- Player menu → Hotbar tab (D67, mock-up concept/mockup_hotbar_3_tab.png):
-- arrange the BUILD bar and the TOOL bar.
--   rows: BUILD BAR · TOOL BAR (once tools exist) · YOUR KITS (a grid, 8 a row:
--   only buildings you have kits for, playtest #3; it scrolls)
--   D-pad move · A pick up / drop · Y clear a build slot · B put back (or close)
-- Picking from the grid then dropping on a slot puts that building there (if it
-- was already on the bar, the two slots swap, so nothing is listed twice).
-- Picking from a slot and dropping on another swaps them. Tools stay on the tool
-- bar; buildings on the build bar.

local Factory = require("src.sim.factory")
local Builder = require("src.game.builder")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local BUILDINGS = require("data.buildings")
local C = P.C

local M = {}

M.COLS = 8
M.BUILD, M.TOOLS, M.GRID = 1, 2, 3        -- row kinds

local TOOL_NAME = { till = "Till", water = "Water", plant = "Plant", paint = "Paint" }

function M.new(level, unlocked, b, f)
  local list = {}
  for _, id in ipairs(require("src.game.catalog").forLevel(level)) do   -- D81: one catalog
    local def = BUILDINGS[id]
    -- (a locked building you hold kits for, like the Old Water Wheel's poles, D89, shows too)
    if def and (not (def.locked and not (unlocked or {})[id]) or (f and (f.kits[id] or 0) > 0)) then
      list[#list + 1] = id
    end
  end
  local m = { b = b, f = f, all = list, list = {}, row = 1, col = 1, held = nil, hold = {}, msg = nil, msgT = 0,
              gridTop = 0 }
  M.refresh(m)
  return m
end

--- The grid lists only buildings you have kits for.
function M.refresh(m)
  local out = {}
  for _, id in ipairs(m.all) do if Factory.kitCount(m.f, id) > 0 then out[#out + 1] = id end end
  m.list = out
end

local function hasTools(m) return #Builder.toolsAvailable(m.b) > 0 end

--- Rows top to bottom: {kind, first grid index}.
local function rows(m)
  local out = { { M.BUILD } }
  if hasTools(m) then out[#out + 1] = { M.TOOLS } end
  for i = 1, #m.list, M.COLS do out[#out + 1] = { M.GRID, i } end
  return out
end

local function rowLen(m, r)
  if r[1] ~= M.GRID then return M.COLS end
  return math.min(M.COLS, #m.list - r[2] + 1)
end

--- What's under the cursor: kind, id (or false), slot index / grid index.
local function under(m)
  local r = rows(m)[m.row]
  if r[1] == M.BUILD then return M.BUILD, m.b.hotbar[m.col], m.col end
  if r[1] == M.TOOLS then return M.TOOLS, m.b.toolbar[m.col], m.col end
  local i = r[2] + m.col - 1
  return M.GRID, m.list[i], i
end

local function say(m, text) m.msg, m.msgT = text, 1.6 end

local function nameOf(kind, id)
  if not id then return "Empty" end
  if kind == M.TOOLS then return TOOL_NAME[id] or (id:gsub("^%l", string.upper)) end
  return BUILDINGS[id].name
end

--- After a change, keep the hand sensible: an emptied slot can't stay armed.
local function tidy(b)
  if b.armed and not b.hotbar[b.sel] then b.armed = false end
  if b.toolArmed and not b.toolbar[b.toolSel] then b.toolArmed = false end
end

local function drop(m)
  local b, h = m.b, m.held
  local kind, _, slot = under(m)
  if h.kind == M.TOOLS then
    if kind ~= M.TOOLS then say(m, "Tools go on the Tool Bar"); Menu.play("error"); return end
    b.toolbar[slot], b.toolbar[h.from] = b.toolbar[h.from], b.toolbar[slot]
  else
    if kind ~= M.BUILD then say(m, "Buildings go on the Build Bar"); Menu.play("error"); return end
    if h.from then                                   -- slot to slot: swap
      b.hotbar[slot], b.hotbar[h.from] = b.hotbar[h.from], b.hotbar[slot]
    else                                             -- from the grid
      for i = 1, 8 do                                -- already on the bar: swap, no duplicates
        if b.hotbar[i] == h.id and i ~= slot then b.hotbar[i] = b.hotbar[slot] end
      end
      b.hotbar[slot] = h.id
    end
  end
  say(m, nameOf(h.kind, h.id) .. " on slot " .. slot)
  m.held = nil
  tidy(b)
  Menu.play("kit")
end

--- Returns true when B was used here (putting a held item back), so the menu stays open.
function M.update(m, input, dt)
  if m.msgT > 0 then m.msgT = m.msgT - dt end
  M.refresh(m)
  local rs = rows(m)
  if m.row > #rs then m.row = #rs end
  local moved = false
  if Menu.repeating(m, input, "up", dt) then m.row = (m.row - 2) % #rs + 1; moved = true end
  if Menu.repeating(m, input, "down", dt) then m.row = m.row % #rs + 1; moved = true end
  local n = rowLen(m, rs[m.row])
  if Menu.repeating(m, input, "left", dt) then m.col = (m.col - 2) % n + 1; moved = true end
  if Menu.repeating(m, input, "right", dt) then m.col = m.col % n + 1; moved = true end
  m.col = math.min(m.col, rowLen(m, rs[m.row]))
  if moved then Menu.play("ui_move") end

  if m.held and input:pressed("cancel") then
    m.held = nil
    Menu.play("ui_back")
    return true
  end
  local kind, id, slot = under(m)
  if input:pressed("confirm") then
    if m.held then return drop(m) and nil end
    if not id then say(m, "Nothing here"); Menu.play("error"); return nil end
    m.held = { kind = kind == M.GRID and M.BUILD or kind, id = id, from = kind ~= M.GRID and slot or nil }
    if kind == M.GRID then m.row = 1 end            -- straight up to the build bar
    Menu.play("ui_select")
  elseif input:pressed("rotate") and not m.held then
    if kind == M.BUILD and id then
      m.b.hotbar[slot] = false
      tidy(m.b)
      say(m, "Slot " .. slot .. " cleared")
      Menu.play("ui_back")
    end
  end
  return nil
end

local function header(fonts, text, x, y, w)
  U.text(fonts.text, text, x, y, C("leaf", 1))
  local tw = fonts.text:getWidth(text)
  U.rect(x + tw + 4, y + 4, w - tw - 8, 1, C("cream", 1))
end

local SW = 18

local function slot(x, y, sel, held, dim)
  U.rect(x, y, SW, SW, sel and C("sun", 2) or C("ink", 0))
  U.rect(x + 1, y + 1, SW - 2, SW - 2, sel and C("cream", 3) or (dim and C("cream", 0) or C("cream", 1)))
  if sel then
    love.graphics.setColor(C("ink", 0))
    love.graphics.rectangle("line", x - 0.5, y - 0.5, SW + 1, SW + 1)
  end
end

function M.draw(m, fonts, x, y, w, h)
  local txt, b, f = fonts.text, m.b, m.f
  local rs = rows(m)
  local cur = rs[m.row]
  local bx = x + math.floor((w - (M.COLS * (SW + 1) - 1)) / 2)
  local yy = y + 4
  -- the two bars
  local function bar(kind, title, list)
    header(fonts, title, x + 5, yy, w - 6)
    yy = yy + 11
    for i = 1, M.COLS do
      local sx = bx + (i - 1) * (SW + 1)
      local sel = cur[1] == kind and m.col == i
      local lifted = m.held and m.held.kind == kind and m.held.from == i
      slot(sx, yy - (sel and 1 or 0), sel)
      local id = list[i]
      if id and not lifted then
        if kind == M.TOOLS then
          if b.opts.tools[id] then Icons.tool(id, sx + 3, yy + 3 - (sel and 1 or 0)) end
        else
          Icons.building(id, sx + 1, yy + 1 - (sel and 1 or 0), Factory.kitCount(f, id) > 0 and 1 or 0.5)
        end
      end
      if sel and m.held then                          -- the held thing hovers over the slot
        if m.held.kind == M.TOOLS then Icons.tool(m.held.id, sx + 3, yy - 9)
        else Icons.building(m.held.id, sx + 1, yy - 13) end
      end
    end
    yy = yy + SW + 6
  end
  bar(M.BUILD, "Build Bar", b.hotbar)
  if hasTools(m) then bar(M.TOOLS, "Tool Bar", b.toolbar) end
  -- the kits you have (scrolls a row at a time to keep the cursor in view)
  header(fonts, "Your buildings", x + 5, yy, w - 6)
  yy = yy + 11
  local gx = x + 6
  local gw = math.floor((w - 12) / M.COLS)
  local rowsFit = math.max(1, math.floor((y + h - 28 - yy) / (SW + 4)))
  local gridRows = math.ceil(#m.list / M.COLS)
  if cur[1] == M.GRID then
    local r = math.floor((cur[2] - 1) / M.COLS)
    if r < m.gridTop then m.gridTop = r end
    if r > m.gridTop + rowsFit - 1 then m.gridTop = r - rowsFit + 1 end
  end
  m.gridTop = math.max(0, math.min(m.gridTop, gridRows - rowsFit))
  if #m.list == 0 then U.text(txt, "No buildings yet: craft some (Craft tab)", x + 6, yy + 2, C("ink", 2)) end
  for i, id in ipairs(m.list) do
    local r = math.floor((i - 1) / M.COLS) - m.gridTop
    if r >= 0 and r < rowsFit then
      local cx = gx + ((i - 1) % M.COLS) * gw
      local cy = yy + r * (SW + 4)
      local sel = cur[1] == M.GRID and (cur[2] + m.col - 1) == i
      slot(cx, cy, sel, false, m.held ~= nil and not sel)
      Icons.building(id, cx + 1, cy + 1, m.held and 0.5 or 1)
      local k = tostring(Factory.kitCount(f, id))
      love.graphics.setFont(fonts.mini)
      love.graphics.setColor(C("ink", 0)); love.graphics.print(k, cx + SW - 2 - fonts.mini:getWidth(k), cy + SW - 6)
      love.graphics.setColor(P.white); love.graphics.print(k, cx + SW - 3 - fonts.mini:getWidth(k), cy + SW - 7)
    end
  end
  if m.gridTop > 0 then U.text(txt, "^", x + w - 10, yy - 9, C("leaf", 1)) end
  if m.gridTop + rowsFit < gridRows then U.text(txt, "v", x + w - 10, yy + rowsFit * (SW + 4) - 8, C("leaf", 1)) end
  -- what's selected, and what the buttons do
  local kind, id = under(m)
  local name, line2
  if m.held then
    name = nameOf(m.held.kind, m.held.id) .. " picked up"
    line2 = "A drop   B put back"
  else
    name = nameOf(kind, id)
    if kind ~= M.TOOLS and id then name = name .. "  X" .. Factory.kitCount(f, id) end
    line2 = (kind == M.BUILD and id) and "A pick up   Y clear slot" or (id and "A pick up" or "")
  end
  if m.msgT > 0 and m.msg then name = m.msg end
  U.text(txt, name, x + 6, y + h - 24, (m.held or m.msgT > 0) and C("sun", 0) or C("ink", 0))
  U.text(txt, line2, x + 6, y + h - 12, C("leaf", 1))
end

return M
