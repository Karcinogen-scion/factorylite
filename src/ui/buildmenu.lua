--- Build menu (X). Concept: docs/concept/mockup_build_menu.png. Pauses the game (D33).
--   L1/R1 tab · D-pad move · A put in hand · Y craft 1 kit (hold: +4 more) · B/X close

local Factory = require("src.sim.factory")
local BuildR = require("src.render.buildings")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local BUILDINGS = require("data.buildings")
local ITEMS = require("data.items")
local C = P.C

local M = {}

M.TABS = { { id = "logistics", name = "LOGISTICS" }, { id = "production", name = "PRODUCTION" },
           { id = "defense", name = "DEFENSE" } }
local COLS = 5

--- Only what you can build right now is listed: buildings that still need
-- research don't show up at all, nor do tabs with nothing in them (playtest #1).
function M.new(level, unlocked)
  local m = { tab = 1, sel = 1, hold = {}, yT = nil, unlocked = unlocked or {}, msg = nil, msgT = 0 }
  m.lists, m.tabs = {}, {}
  for _, tab in ipairs(M.TABS) do
    local list = {}
    for _, id in ipairs(level.buildings or {}) do
      local def = BUILDINGS[id]
      if def and def.category == tab.id and not (def.locked and not m.unlocked[id]) then list[#list + 1] = id end
    end
    if #list > 0 then m.tabs[#m.tabs + 1] = tab; m.lists[#m.lists + 1] = list end
  end
  return m
end

local function current(m) return m.lists[m.tab][m.sel] end
local function isLocked(m, id) return BUILDINGS[id].locked and not m.unlocked[id] end

local function say(m, text) m.msg, m.msgT = text, 1.4 end

--- Returns "close", or {pick = id}, or nil.
function M.update(m, f, input, dt)
  if m.msgT > 0 then m.msgT = m.msgT - dt end
  if input:pressed("cancel") or input:pressed("menu") then Menu.play("ui_back"); return "close" end
  for _, a in ipairs({ "prev", "next", "left", "right", "up", "down" }) do
    if input:pressed(a) then Menu.play("ui_move"); break end
  end
  local n = #m.lists[m.tab]
  if Menu.repeating(m, input, "prev", dt) then m.tab = (m.tab - 2) % #m.tabs + 1; m.sel = 1 end
  if Menu.repeating(m, input, "next", dt) then m.tab = m.tab % #m.tabs + 1; m.sel = 1 end
  n = #m.lists[m.tab]
  if n > 0 then
    if Menu.repeating(m, input, "left", dt) then m.sel = math.max(1, m.sel - 1) end
    if Menu.repeating(m, input, "right", dt) then m.sel = math.min(n, m.sel + 1) end
    if Menu.repeating(m, input, "up", dt) then m.sel = math.max(1, m.sel - COLS) end
    if Menu.repeating(m, input, "down", dt) then m.sel = math.min(n, m.sel + COLS) end
  end
  local id = current(m)
  if not id then return nil end
  -- Y: craft one kit; keep holding to add 4 more (CONTROLS_UX §6)
  if input:pressed("rotate") then
    m.yT = 0
    if isLocked(m, id) then say(m, "NEEDS RESEARCH")
    else
      local ok, why = Factory.queueCraft(f, id)
      say(m, ok and "CRAFTING 1" or why)
      Menu.play(ok and "rotate" or "error")
    end
  elseif m.yT and input:down("rotate") then
    m.yT = m.yT + dt
    if m.yT >= 0.45 and m.yT - dt < 0.45 and not isLocked(m, id) then
      local queued = 0
      for _ = 1, 4 do if Factory.queueCraft(f, id) then queued = queued + 1 end end
      say(m, queued > 0 and ("CRAFTING " .. (queued + 1)) or ("NEED MORE " .. "RESOURCES"))
    end
  else
    m.yT = nil
  end
  if input:pressed("confirm") then
    if isLocked(m, id) then say(m, "NEEDS RESEARCH"); Menu.play("error")
    else Menu.play("ui_select"); return { pick = id } end
  end
  return nil
end

local function queued(f, id)
  local n = 0
  for _, q in ipairs(f.queue) do if q == id then n = n + 1 end end
  return n
end

function M.draw(m, f, fonts, L)
  local vw, vh = L.viewW, L.viewH
  local txt, mini = fonts.text, fonts.mini
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.55)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  local ww = math.min(228, vw - 12)
  local wx, wy, wh = math.floor((vw - ww) / 2), 22, vh - 34
  U.window(wx, wy, ww, wh)
  -- title tab
  U.rect(wx + 8, wy - 6, txt:getWidth("BUILD") + 10, 11, C("ink", 0))
  U.rect(wx + 9, wy - 5, txt:getWidth("BUILD") + 8, 9, C("leaf", 2))
  U.text(txt, "BUILD", wx + 13, wy - 4, P.white, C("ink", 0))
  -- category tabs
  local tx = wx + 6
  for i, tab in ipairs(m.tabs) do
    local w = txt:getWidth(tab.name) + 8
    local on = i == m.tab
    U.rect(tx, wy + 6, w, 12, C("ink", 0))
    U.rect(tx + 1, wy + 7, w - 2, 10, on and C("sun", 3) or C("cream", 1))
    U.text(txt, tab.name, tx + 4, wy + 9, C("ink", 0))
    tx = tx + w + 3
  end
  U.text(txt, "L R", wx + ww - 22, wy + 9, C("leaf", 1))
  -- grid
  local list = m.lists[m.tab]
  local cw, ch = math.floor((ww - 12) / COLS), 38
  local gy = wy + 22
  local img
  for i, id in ipairs(list) do
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    local cx, cy = wx + 6 + col * cw, gy + row * (ch + 2)
    local on = i == m.sel
    local locked = isLocked(m, id)
    U.rect(cx, cy, cw - 2, ch, C("ink", 0))
    U.rect(cx + 1, cy + 1, cw - 4, ch - 2, on and C("leaf", 4) or C("cream", 2))
    local q
    img, q = BuildR.quad((id == "conveyor") and "conveyor_1_straight_0" or (id .. "_0"))
    local _, _, qw, qh = q:getViewport()
    if locked then love.graphics.setColor(C("cream", 0)) else love.graphics.setColor(1, 1, 1, 1) end
    love.graphics.draw(img, q, cx + math.floor((cw - 2 - qw) / 2), cy + math.floor((ch - qh) / 2) - 2)
    -- kit count / lock
    if locked then
      U.rect(cx + cw - 12, cy + 3, 8, 8, C("stone", 2))
      U.rect(cx + cw - 10, cy + 5, 4, 4, C("stone", 0))
    else
      local k = Factory.kitCount(f, id)
      local s = "x" .. k
      love.graphics.setFont(mini)
      love.graphics.setColor(k > 0 and C("ink", 0) or C("red", 1))
      love.graphics.print(s, cx + cw - 4 - mini:getWidth(s), cy + ch - 7)
    end
    if on then U.brackets(cx + 1, cy + 1, C("sun", 2), cw - 4) end
  end
  -- info panel
  local id = list[m.sel]
  local py = wy + wh - 62
  U.rect(wx + 6, py, ww - 12, 56, C("cream", 2))
  if id then
    local def = BUILDINGS[id]
    U.text(txt, def.name, wx + 11, py + 4, C("ink", 0))
    U.text(txt, ("%dX%d"):format(def.size, def.size), wx + 15 + txt:getWidth(def.name), py + 4, C("cream", 0))
    U.text(txt, def.desc or "", wx + 11, py + 14, C("ink", 2))
    if def.smog then U.text(txt, "DIRTY: MAKES SMOG", wx + 11, py + 23, C("blight", 2))
    else U.text(txt, "CLEAN: NO SMOG", wx + 11, py + 23, C("leaf", 1)) end
    -- kit recipe
    local x = wx + 11
    U.text(txt, "KIT:", x, py + 35, C("ink", 2))
    x = x + txt:getWidth("KIT:") + 4
    for item, need in pairs(def.kit or {}) do
      Icons.item(item, x, py + 35)
      local have = Factory.count(f, item)
      local s = tostring(need)
      love.graphics.setFont(mini)
      love.graphics.setColor(have >= need and C("leaf", 1) or C("red", 1))
      love.graphics.print(s, x + 10, py + 37)
      x = x + 14 + mini:getWidth(s)
    end
    local kits = ("KITS %d"):format(Factory.kitCount(f, id))
    local q = queued(f, id)
    if q > 0 then kits = kits .. (" +%d"):format(q) end
    U.text(txt, kits, wx + ww - 11 - txt:getWidth(kits), py + 35, C("ink", 0))
    local hint = isLocked(m, id) and "NEEDS RESEARCH" or "A HAND  Y CRAFT  B BACK"
    if m.msgT > 0 and m.msg then hint = m.msg end
    U.text(txt, hint, wx + 11, py + 46, (m.msgT > 0) and C("sun", 0) or C("leaf", 1))
  end
end

return M
