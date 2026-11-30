--- Ruin panel (A on a ruin, D80): what it does, what the next stage needs and
-- what's arrived. A restored ruin that makes something (the Apothecary, D86) also
-- shows what each batch takes, what it holds and how far along it is. Each part
-- has its own heading so the optional IMPROVE stage can't be mistaken for the
-- brew's ingredients. Scrolls when it's too tall. Pauses the game (D33).
--   Y: give what the Core has (stage and brew) · UP/DOWN: scroll · B: close
-- Belts and machine spouts can deliver into a ruin too.

local Factory = require("src.sim.factory")
local Ruins = require("src.sim.ruins")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

M.ROW = 11

function M.new(e, f) return { e = e, f = f, scroll = 0, hold = {} } end

local function sorted(t)
  local ids = {}
  for id in pairs(t) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end

--- What a restored ruin makes (nil if it makes nothing, or isn't restored yet).
function M.making(e)
  local d = Ruins.def(e)
  return d and d.makes and Ruins.restored(e) and d.makes or nil
end

--- Returns "close", "gave" (items moved), or nil.
function M.update(m, input, dt)
  if input:pressed("cancel") or input:pressed("pause") or input:pressed("confirm") then
    Menu.play("ui_back"); return "close"
  end
  if Menu.repeating(m, input, "up", dt or 0) and m.scroll > 0 then m.scroll = m.scroll - 1; Menu.play("ui_move") end
  if Menu.repeating(m, input, "down", dt or 0) and m.scroll < (m.maxScroll or 0) then
    m.scroll = m.scroll + 1; Menu.play("ui_move")
  end
  if input:pressed("rotate") and (Ruins.nextStage(m.e) or M.making(m.e)) then
    local n = Ruins.giveFromCore(m.f, m.e)
    if n > 0 then m.msg = ("Gave %d from the Core"):format(n); Menu.play("kit"); return "gave" end
    m.msg = "The Core has none of these"
    Menu.play("ui_back")
  end
  return nil
end

local function wrap(font, text, width)
  local out, cur = {}, ""
  for word in text:gmatch("%S+") do
    local try = cur == "" and word or (cur .. " " .. word)
    if font:getWidth(try) > width and cur ~= "" then out[#out + 1] = cur; cur = word else cur = try end
  end
  if cur ~= "" then out[#out + 1] = cur end
  return out
end

-- The panel's rows, top to bottom: { kind, ... } (each one ROW tall).
local function rows(m, txt, width)
  local e, d = m.e, Ruins.def(m.e)
  local stage = e.stage or 0
  local st = Ruins.nextStage(e)
  local mk = M.making(e)
  local out = {}
  local function head(text) out[#out + 1] = { kind = "head", text = text } end
  local function para(text, col)
    for _, line in ipairs(wrap(txt, text, width)) do out[#out + 1] = { kind = "text", text = line, col = col } end
  end
  local function gap() out[#out + 1] = { kind = "gap" } end
  local function needs(list, have)
    for _, id in ipairs(sorted(list)) do out[#out + 1] = { kind = "item", id = id, got = have[id] or 0, want = list[id] } end
  end
  local RS = Ruins.restoredAt(e)                   -- (a Landmark's is its last stage, D92)
  if Ruins.restored(e) then
    head((stage >= 3 and not Ruins.isLandmark(e)) and "Improved" or "Restored")
    para(d.perk[stage] or "", C("teal", 1))
  end
  if mk then                                       -- the Apothecary's brew (D86)
    gap()
    local t = mk.time[stage] or mk.time[RS]
    head(("Brewing: 1 %s every %ds"):format(Factory.itemName(mk.item), t))
    out[#out + 1] = { kind = "bar", p = math.min(1, (e.brewT or 0) / t), id = mk.item }
    needs(mk.inputs, e.inbuf or {})
  end
  if st then
    if Ruins.restored(e) then gap() end
    if st.name == "Improve" then head("To improve (optional)") else head("To " .. st.name) end
    needs(st.needs, e.got or {})
    local next = stage + 1 >= RS and d.perk[stage + 1] or d.perk[RS]
    if stage + 1 < RS then
      gap(); head("Once restored"); para(d.perk[RS] or "", C("teal", 1))
    elseif next then
      para("Then: " .. next, C("teal", 1))
    end
  end
  return out
end

function M.draw(m, fonts, L)
  local txt = fonts.text
  local mini = fonts.mini or txt
  local vw, vh = L.viewW, L.viewH
  local e, d = m.e, Ruins.def(m.e)
  local stage = e.stage or 0
  local w = math.min(200, vw - 12)
  local list = rows(m, txt, w - 16)
  local R = M.ROW
  local fit = math.max(3, math.floor((vh - 24 - 40) / R))      -- rows that fit on screen
  local shown = math.min(#list, fit)
  m.maxScroll = math.max(0, #list - shown)
  m.scroll = math.min(m.scroll or 0, m.maxScroll)
  local h = 24 + shown * R + 18
  local x, y = math.floor((vw - w) / 2), math.floor((vh - h) / 2)
  U.window(x, y, w, h)
  local title = d.name
  U.rect(x + 8, y - 6, txt:getWidth(title) + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, txt:getWidth(title) + 8, 9, Ruins.restored(e) and C("leaf", 2) or C("stone", 1))
  U.text(txt, title, x + 13, y - 4, P.white, C("ink", 0))
  -- stage pips: CLEAR · REBUILD · IMPROVE
  local px = x + 8
  for i, s in ipairs(d.stages) do
    local done = stage >= i
    local cur = stage + 1 == i
    local col = done and C("leaf", 3) or (cur and C("sun", 2) or C("cream", 1))
    U.rect(px, y + 7, txt:getWidth(s.name) + 8, 11, C("ink", 0))
    U.rect(px + 1, y + 8, txt:getWidth(s.name) + 6, 9, col)
    U.text(txt, s.name, px + 4, y + 9, C("ink", 0))
    px = px + txt:getWidth(s.name) + 11
  end
  local ry = y + 24
  for i = m.scroll + 1, m.scroll + shown do
    local r = list[i]
    if r.kind == "head" then
      U.text(txt, r.text, x + 8, ry, C("ink", 2))
    elseif r.kind == "text" then
      U.text(txt, r.text, x + 8, ry, r.col or C("ink", 0))
    elseif r.kind == "item" then
      Icons.item(r.id, x + 8, ry)
      U.text(txt, Factory.itemName(r.id), x + 20, ry, C("ink", 0))
      local s = ("%d/%d"):format(r.got, r.want)
      U.text(txt, s, x + w - 52 - txt:getWidth(s), ry, r.got >= r.want and C("leaf", 1) or C("ink", 0))
      local core = "Core " .. Factory.count(m.f, r.id)
      U.text(mini, core, x + w - 8 - mini:getWidth(core), ry + 1, C("ink", 2))
    elseif r.kind == "bar" then
      Icons.item(r.id, x + 8, ry)
      U.rect(x + 20, ry + 2, w - 28, 6, C("ink", 0))
      U.rect(x + 21, ry + 3, math.floor((w - 30) * r.p), 4, C("bloom", 2))
    end
    ry = ry + R
  end
  if m.scroll > 0 then U.text(txt, "^", x + w - 12, y + 9, C("sun", 0)) end           -- more above / below
  if m.scroll < m.maxScroll then U.text(txt, "v", x + w - 12, y + h - 13, C("sun", 0)) end
  local canGive = Ruins.nextStage(e) or M.making(e)
  local hint = m.msg or (canGive and "Y give from Core  B close" or "B close")
  U.text(txt, hint, x + 8, y + h - 13, m.msg and C("sun", 0) or C("leaf", 1))
end

return M
