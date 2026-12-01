--- The player menu (X): tabs Items · Craft · Hotbar · Research · Victory (D107). Pauses the game (D33).
-- (ITEMS is the inventory; the Hotbar tab arranges both bars, D67.)
--   L1/R1 (or tap a tab): switch tabs · B / Start: close · X: close (except in
--   Research, where X un-queues). Opens on the tab you used last.

local Crafting = require("src.ui.crafting")
local HotbarEdit = require("src.ui.hotbaredit")
local Inventory = require("src.ui.inventory")
local ResearchUI = require("src.ui.research")
local VictoryView = require("src.ui.victoryview")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

M.TABS = { "Items", "Craft", "Hotbar", "Research", "Victory" }
M.INVENTORY, M.CRAFTING, M.HOTBAR, M.RESEARCH, M.VICTORY = 1, 2, 3, 4, 5
M.TOP = 16                     -- height of the tab bar

--- tab: which tab to open on; researchAt: a tech to select in Research.
function M.new(level, unlocked, f, research, tab, researchAt, builder, victory)
  local m = {
    tab = tab or M.CRAFTING, f = f, research = research, tabShift = nil,
    victory = victory and VictoryView.new(victory),   -- D107: Victory Points live here now
    crafting = Crafting.new(level, unlocked),
    hotbar = builder and HotbarEdit.new(level, unlocked, builder, f),
    researchUI = ResearchUI.new(research, f, researchAt),
  }
  m.researchUI.embedded = true
  return m
end

--- Returns "close", {pick = id} (a building for your hand), or nil.
function M.update(m, input, dt)
  -- the Hotbar tab uses B to put back what you picked up
  if m.tab == M.HOTBAR and m.hotbar and m.hotbar.held and input:pressed("cancel") then
    return HotbarEdit.update(m.hotbar, input, dt) and nil
  end
  if input:pressed("cancel") or input:pressed("pause") then Menu.play("ui_back"); return "close" end
  if input:pressed("menu") and m.tab ~= M.RESEARCH then Menu.play("ui_back"); return "close" end
  local dir = (input:pressed("next") and 1 or 0) - (input:pressed("prev") and 1 or 0)
  if input.tap and m.tabRects then
    for i, r in pairs(m.tabRects) do
      if input.tap.x >= r[1] and input.tap.x < r[1] + r[3] and input.tap.y >= r[2] and input.tap.y < r[2] + r[4] then
        m.tab = i; Menu.play("ui_move"); return nil
      end
    end
  end
  if dir ~= 0 then
    m.tab = (m.tab - 1 + dir) % #M.TABS + 1
    if m.tab == M.VICTORY and not m.victory then m.tab = (m.tab - 1 + dir) % #M.TABS + 1 end
    Menu.play("ui_move")
    return nil
  end
  m.dt = dt
  if m.tab == M.CRAFTING then
    return Crafting.update(m.crafting, m.f, input, dt)
  elseif m.tab == M.HOTBAR and m.hotbar then
    HotbarEdit.update(m.hotbar, input, dt)
  elseif m.tab == M.RESEARCH then
    ResearchUI.update(m.researchUI, input, dt)     -- its own close (B) is handled above
  elseif m.tab == M.VICTORY and m.victory then
    VictoryView.update(m.victory, input, dt)
  end
  return nil
end

function M.draw(m, fonts, L)
  local vw, vh = L.viewW, L.viewH
  local txt = fonts.text
  -- (the caller dims the game and places the menu inside the screen margin)
  local n = C("ink", 0)
  U.rect(-1, -1, vw + 2, vh + 2, n)
  love.graphics.setColor(n[1], n[2], n[3], 0.55)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  -- tab bar
  U.strip(0, 0, vw, M.TOP, 0.9)
  U.rect(0, M.TOP - 1, vw, 1, C("sun", 1))
  U.text(txt, "L", 3, 5, C("sun", 3), C("ink", 0))
  U.text(txt, "R", vw - 8, 5, C("sun", 3), C("ink", 0))
  -- the tabs scroll sideways (playtest #7) to keep the open one in view
  local tabs = {}
  for i, t in ipairs(M.TABS) do if i ~= M.VICTORY or m.victory then tabs[#tabs + 1] = { i = i, t = t } end end
  local total, at = 0, 0
  for _, e in ipairs(tabs) do
    if e.i == m.tab then at = total end
    total = total + txt:getWidth(e.t) + 12
  end
  local room = vw - 24
  local want = total <= room and math.floor((room - total) / 2) or
    math.max(room - total, math.min(0, math.floor(room / 2 - at - (txt:getWidth(M.TABS[m.tab]) + 10) / 2)))
  m.tabShift = U.ease(m.tabShift or want, want, m.dt or 0)
  local tx = 12 + math.floor(m.tabShift + 0.5)
  m.tabRects = {}
  local sx, sy = love.graphics.transformPoint(12, 0)
  local ex, ey = love.graphics.transformPoint(vw - 12, M.TOP)
  love.graphics.setScissor(math.floor(sx), math.floor(sy), math.ceil(ex - sx), math.ceil(ey - sy))
  for _, e in ipairs(tabs) do
    local w = txt:getWidth(e.t) + 10
    local on = e.i == m.tab
    U.rect(tx, 2, w, M.TOP - 3, C("ink", 0))
    U.rect(tx + 1, 3, w - 2, M.TOP - 5, on and C("sun", 3) or C("cream", 0))
    U.text(txt, e.t, tx + 5, 5, C("ink", 0))
    m.tabRects[e.i] = { tx, 0, w, M.TOP }
    tx = tx + w + 2
  end
  love.graphics.setScissor()
  -- content
  if m.tab == M.RESEARCH then
    love.graphics.push()
    love.graphics.translate(0, M.TOP)
    ResearchUI.draw(m.researchUI, fonts, { viewW = vw, viewH = vh - M.TOP })
    love.graphics.pop()
    return
  end
  local x, y, w, h = 6, M.TOP + 8, vw - 12, vh - M.TOP - 12
  U.window(x, y, w, h)
  if m.tab == M.VICTORY and m.victory then
    VictoryView.draw(m.victory, fonts, x, y, w, h)
  elseif m.tab == M.INVENTORY then
    Inventory.draw(m.f, m.research, fonts, x, y, w, h)
  elseif m.tab == M.HOTBAR and m.hotbar then
    HotbarEdit.draw(m.hotbar, fonts, x, y, w, h)
  else
    Crafting.draw(m.crafting, m.f, fonts, x, y, w, h)
  end
end

return M
