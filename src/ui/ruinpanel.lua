--- Ruin panel (A on a ruin, D80): what the next stage needs, what's arrived, and
-- what restoring it does. A restored ruin that makes something (the Apothecary,
-- D86) also shows what each batch takes, what it holds and how far along it is.
-- Pauses the game (D33).
--   Y: give what the Core has toward this stage · B: close
-- Belts and machine spouts can deliver into a ruin too.

local Factory = require("src.sim.factory")
local Ruins = require("src.sim.ruins")
local Icons = require("src.ui.icons")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

function M.new(e, f) return { e = e, f = f } end

--- Returns "close", "gave" (items moved), or nil.
function M.update(m, input)
  if input:pressed("cancel") or input:pressed("pause") or input:pressed("confirm") then
    Menu.play("ui_back"); return "close"
  end
  if input:pressed("rotate") and (Ruins.nextStage(m.e) or M.making(m.e)) then
    local n = Ruins.giveFromCore(m.f, m.e)
    if n > 0 then m.msg = ("GAVE %d FROM THE CORE"):format(n); Menu.play("kit"); return "gave" end
    m.msg = "THE CORE HAS NONE OF THESE"
    Menu.play("ui_back")
  end
  return nil
end

local function sorted(t)
  local ids = {}
  for id in pairs(t) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end
local function needs(st) return sorted(st.needs) end

--- What a restored ruin makes (nil if it makes nothing, or isn't restored yet).
function M.making(e)
  local d = Ruins.def(e)
  return d and d.makes and Ruins.restored(e) and d.makes or nil
end

function M.draw(m, fonts, L)
  local txt = fonts.text
  local vw, vh = L.viewW, L.viewH
  local e, d = m.e, Ruins.def(m.e)
  local stage = e.stage or 0
  local st = Ruins.nextStage(e)
  local mk = M.making(e)
  local rows = (st and #needs(st) or 0) + (mk and #sorted(mk.inputs) + 2 or 0)
  local w, h = math.min(200, vw - 12), 74 + rows * 11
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
  if st then
    U.text(txt, (st.name == "IMPROVE" and "OPTIONAL: " or "") .. "NEEDS", x + 8, ry, C("ink", 2))
    ry = ry + 11
    for _, id in ipairs(needs(st)) do
      local got, want = (e.got or {})[id] or 0, st.needs[id]
      Icons.item(id, x + 8, ry)
      U.text(txt, Factory.itemName(id), x + 20, ry, C("ink", 0))
      local s = ("%d/%d"):format(got, want)
      U.text(txt, s, x + w - 52 - txt:getWidth(s), ry, got >= want and C("leaf", 1) or C("ink", 0))
      local core = "CORE " .. Factory.count(m.f, id)
      U.text(fonts.mini or txt, core, x + w - 8 - (fonts.mini or txt):getWidth(core), ry + 1, C("ink", 2))
      ry = ry + 11
    end
  else
    U.text(txt, "FULLY RESTORED!", x + 8, ry, C("leaf", 1))
    ry = ry + 11
  end
  if mk then                                       -- the Apothecary's brew (D86)
    ry = ry + 2
    local t = mk.time[stage] or mk.time[Ruins.RESTORED]
    local prog = math.min(1, (e.brewT or 0) / t)
    Icons.item(mk.item, x + 8, ry)
    U.text(txt, "BREWS " .. Factory.itemName(mk.item) .. (" (%dS)"):format(t), x + 20, ry, C("ink", 0))
    ry = ry + 11
    U.rect(x + 8, ry + 2, w - 16, 5, C("ink", 0))
    U.rect(x + 9, ry + 3, math.floor((w - 18) * prog), 3, C("bloom", 2))
    ry = ry + 9
    for _, id in ipairs(sorted(mk.inputs)) do
      local have, want = (e.inbuf or {})[id] or 0, mk.inputs[id]
      Icons.item(id, x + 8, ry)
      U.text(txt, Factory.itemName(id), x + 20, ry, C("ink", 0))
      local s = ("%d/%d"):format(have, want)
      U.text(txt, s, x + w - 52 - txt:getWidth(s), ry, have >= want and C("leaf", 1) or C("ink", 0))
      local core = "CORE " .. Factory.count(m.f, id)
      U.text(fonts.mini or txt, core, x + w - 8 - (fonts.mini or txt):getWidth(core), ry + 1, C("ink", 2))
      ry = ry + 11
    end
  end
  -- what it does
  local perkStage = math.max(Ruins.RESTORED, math.min(3, stage + (st and 1 or 0)))
  local perk = d.perk[stage >= Ruins.RESTORED and stage or perkStage] or ""
  local label = stage >= Ruins.RESTORED and "NOW: " or "RESTORED: "
  local lines = {}
  for line in ((label .. perk) .. " "):gmatch("(.-) ") do lines[#lines + 1] = line end
  local cur, out = "", {}
  for _, word in ipairs(lines) do
    local try = cur == "" and word or (cur .. " " .. word)
    if txt:getWidth(try) > w - 16 then out[#out + 1] = cur; cur = word else cur = try end
  end
  if cur ~= "" then out[#out + 1] = cur end
  for i = 1, math.min(2, #out) do U.text(txt, out[i], x + 8, ry + 2 + (i - 1) * 10, C("teal", 1)) end
  local hint = m.msg or ((st or mk) and "Y GIVE FROM CORE  B CLOSE" or "B CLOSE")
  U.text(txt, hint, x + 8, y + h - 13, m.msg and C("sun", 0) or C("leaf", 1))
end

return M
