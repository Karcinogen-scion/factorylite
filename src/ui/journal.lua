--- The story journal (D92): pause menu → STORY JOURNAL. A list of every story
-- scene (ones not seen yet show as "???"); A reads one, up/down scrolls, B goes back.

local STORY = require("data.story")
local Profile = require("src.app.profile")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

local SPEAKER = { directive = "Directive", archivist = "Archivist" }

function M.new(profile) return { p = profile, sel = 1, scroll = 0, reading = nil, hold = {} } end

--- "[archivist] TEXT" -> "ARCHIVIST", "TEXT" (any other tag is Sprig's mood).
function M.speaker(line)
  local tag, label, rest = line:match("^%[(%a+):?([^%]]*)%]%s*(.*)$")
  if not tag then return "Sprig", line end
  if tag:lower() == "page" then return (label ~= "" and label or "Page"), rest, true end   -- D103: a found page
  if tag:lower() == "log" then return (label ~= "" and label or "Log"), rest, true end     -- D105: a drone's log
  return SPEAKER[tag:lower()] or "Sprig", rest
end

--- Returns "close" when done.
function M.update(m, input, dt)
  m.dt = dt
  if m.reading then
    if input:pressed("cancel") or input:pressed("confirm") or input:pressed("pause") then
      m.reading = nil; Menu.play("ui_back"); return nil
    end
    if Menu.repeating(m, input, "up", dt) and m.scroll > 0 then m.scroll = m.scroll - 1 end
    if Menu.repeating(m, input, "down", dt) and m.scroll < (m.maxScroll or 0) then m.scroll = m.scroll + 1 end
    return nil
  end
  if input:pressed("cancel") or input:pressed("pause") then Menu.play("ui_back"); return "close" end
  if Menu.repeating(m, input, "up", dt) then m.sel = (m.sel - 2) % #STORY + 1; Menu.play("ui_move") end
  if Menu.repeating(m, input, "down", dt) then m.sel = m.sel % #STORY + 1; Menu.play("ui_move") end
  if input:pressed("confirm") then
    if Profile.storySeen(m.p, STORY[m.sel].id) then m.reading, m.scroll = STORY[m.sel], 0; Menu.play("ui_select")
    else Menu.play("error") end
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

function M.draw(m, fonts, L)
  local txt = fonts.text
  local vw, vh = L.viewW, L.viewH
  local w, h = math.min(220, vw - 10), vh - 30
  local x, y = math.floor((vw - w) / 2), 18
  U.window(x, y, w, h)
  local title = m.reading and m.reading.title or "Story journal"
  U.rect(x + 8, y - 6, txt:getWidth(title) + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, txt:getWidth(title) + 8, 9, C("teal", 2))
  U.text(txt, title, x + 13, y - 4, P.white, C("ink", 0))
  local rows = math.floor((h - 26) / 10)
  if m.reading then
    local lines = {}
    local lastWho
    for _, l in ipairs(m.reading.lines) do
      local who, text, isPage = M.speaker(l)
      if who ~= lastWho then lines[#lines + 1] = { who = who, page = isPage } end   -- (a page's parts share its date)
      lastWho = who
      for _, wl in ipairs(wrap(txt, text, w - 16)) do lines[#lines + 1] = { text = wl } end
      lines[#lines + 1] = { gap = true }
    end
    m.maxScroll = math.max(0, #lines - rows)
    for i = 1, rows do
      local l = lines[m.scroll + i]
      if not l then break end
      local ly = y + 8 + (i - 1) * 10
      if l.who then
        local col = l.page and C("sun", 0) or (l.who == "Archivist" and C("teal", 1) or (l.who == "Directive" and C("red", 1) or C("leaf", 1)))
        U.text(txt, l.who, x + 8, ly, col)
      elseif l.text then U.text(txt, l.text, x + 8, ly, C("ink", 0)) end
    end
    if m.scroll < m.maxScroll then U.text(txt, "v", x + w - 12, y + h - 13, C("sun", 0)) end
    U.text(txt, "B back", x + 8, y + h - 13, C("leaf", 1))
  else
    local first = math.max(0, math.min(m.sel - math.ceil(rows / 2), #STORY - rows))
    m.firstShown = U.ease(m.firstShown or first, first, m.dt or 0)     -- playtest #7: glide, don't jump
    local sx, sy = love.graphics.transformPoint(x, y + 6)
    local ex, ey = love.graphics.transformPoint(x + w, y + 7 + rows * 10)
    love.graphics.setScissor(math.floor(sx), math.floor(sy), math.ceil(ex - sx), math.ceil(ey - sy))
    for k = math.max(1, math.floor(m.firstShown) + 1), math.min(#STORY, math.floor(m.firstShown) + rows + 1) do
      local e = STORY[k]
      local seen = Profile.storySeen(m.p, e.id)
      local ly = y + 8 + math.floor((k - 1 - m.firstShown) * 10 + 0.5)
      if k == m.sel then U.rect(x + 4, ly - 1, w - 8, 10, C("sun", 3)) end
      U.text(txt, seen and e.title or "???", x + 8, ly, seen and C("ink", 0) or C("ink", 2))
    end
    love.graphics.setScissor()
    U.text(txt, "A read  B close", x + 8, y + h - 13, C("leaf", 1))
  end
end

return M
