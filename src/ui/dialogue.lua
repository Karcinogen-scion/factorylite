--- Sprig talks (playtest #1): a dialogue box with her portrait, text that types
-- itself out, pages, and an optional yes/no choice on the last page.
--   A: finish the line / next page / pick · UP/DOWN: choose · tap: same as A
-- Pauses the game while it's open (like the menus, D33).

local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

M.CPS = 45            -- characters per second while typing
M.LINES = 4           -- lines per page

--- Word-wrap `text` to `width` pixels with `font`.
function M.wrap(font, text, width)
  local lines, cur = {}, ""
  for word in text:gmatch("%S+") do
    local try = cur == "" and word or (cur .. " " .. word)
    if font:getWidth(try) > width and cur ~= "" then
      lines[#lines + 1] = cur
      cur = word
    else
      cur = try
    end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  return lines
end

--- texts: list of strings (each one or more pages). opts.choices = {"YES", "NO"},
-- opts.onChoice(i) called with the picked index; opts.onDone() when closed.
function M.new(texts, opts)
  return { texts = texts, opts = opts or {}, pages = nil, page = 1, shown = 0, t = 0, choice = 1 }
end

-- Lay out pages once the font and width are known (first draw/update).
local function layout(d, font, width)
  if d.pages and d.width == width then return end
  d.width = width
  d.pages = {}
  for _, text in ipairs(d.texts) do
    -- "[worried] text": Sprig's expression for this text (default: happy).
    -- "[page:14 March 2131] text": a found journal page, on paper, dated (D103)
    local face, label, rest = text:match("^%[(%a+):?([^%]]*)%]%s*(.*)$")
    face, text = (face or "happy"):lower(), rest or text   -- ([Curious] works like [curious])
    local lines = M.wrap(font, text, width)
    for i = 1, #lines, M.LINES do
      local page = { face = face, label = label ~= "" and label or nil }
      for k = i, math.min(#lines, i + M.LINES - 1) do page[#page + 1] = lines[k] end
      d.pages[#d.pages + 1] = page
    end
  end
end

local function pageLen(page)
  local n = 0
  for _, l in ipairs(page) do n = n + #l end
  return n
end

--- Returns "done" when the conversation is over.
function M.update(d, input, dt, font, width)
  layout(d, font, width)
  d.t = d.t + dt
  local page = d.pages[d.page]
  local full = pageLen(page)
  d.shown = math.min(full, d.shown + dt * M.CPS)
  local last = d.page == #d.pages
  local choosing = last and d.opts.choices and d.shown >= full
  if choosing then
    if input:pressed("up") or input:pressed("left") then d.choice = math.max(1, d.choice - 1); Menu.play("ui_move") end
    if input:pressed("down") or input:pressed("right") then d.choice = math.min(#d.opts.choices, d.choice + 1); Menu.play("ui_move") end
    if input.tap and d.choiceRects then
      for i, r in ipairs(d.choiceRects) do
        if input.tap.x >= r[1] and input.tap.x < r[1] + r[3] and input.tap.y >= r[2] and input.tap.y < r[2] + r[4] then
          d.choice = i
          Menu.play("ui_select")
          if d.opts.onChoice then d.opts.onChoice(i) end
          return "done"
        end
      end
    end
  end
  if input:pressed("confirm") or (input.tap and not choosing) then
    if d.shown < full then
      d.shown = full                                 -- show the whole page at once
    elseif choosing then
      Menu.play("ui_select")
      if d.opts.onChoice then d.opts.onChoice(d.choice) end
      return "done"
    elseif last then
      Menu.play("ui_select")
      if d.opts.onDone then d.opts.onDone() end
      return "done"
    else
      Menu.play("ui_move")
      d.page, d.shown = d.page + 1, 0
    end
  end
  return nil
end

--- Width of the text column for a layout (play passes it to update).
function M.textWidth(L) return math.min(232, L.viewW - 8) - 52 end

--- Draw the box along the bottom of the screen. `portrait(x, y, talking, t)` draws Sprig.
function M.draw(d, fonts, L, portrait)
  local f = fonts.text
  local vw, vh = L.viewW, L.viewH
  local bw, bh = math.min(232, vw - 8), 58
  local bx, by = math.floor((vw - bw) / 2), vh - bh - 6
  local textX, textW = bx + 46, bw - 52
  layout(d, f, textW)
  U.window(bx, by, bw, bh)
  -- portrait ("[directive]": Sprig's pre-programmed Directive cuts in, D79)
  local page = d.pages[d.page]
  local full = pageLen(page)
  local directive = page.face == "directive"
  local archivist = page.face == "archivist"       -- the Seed Vault's AI (D80)
  if page.face == "log" then                       -- D105: a Sprig Drone's experiment log, on a screen
    local glow = C("leaf", 3)
    U.rect(bx + 3, by + 3, bw - 6, bh - 6, C("ink", 0))
    U.rect(bx + 8, by + 10, 30, 30, C("ink", 1))
    U.rect(bx + 13, by + 18, 20, 12, glow)                 -- a tiny drone, its eye dark
    U.rect(bx + 16, by + 14, 14, 4, glow)
    U.rect(bx + 19, by + 21, 8, 5, C("ink", 0))
    local tag = page.label or "Log"
    U.rect(bx + 8, by - 6, f:getWidth(tag) + 10, 11, C("ink", 0))
    U.rect(bx + 9, by - 5, f:getWidth(tag) + 8, 9, C("ink", 1))
    U.text(f, tag, bx + 13, by - 4, glow)
    local left = math.floor(d.shown)
    for i, line in ipairs(page) do
      local s = line:sub(1, math.max(0, left))
      left = left - #line
      U.text(f, s, textX, by + 6 + (i - 1) * 10, glow)
    end
    if d.shown >= full and math.floor(d.t * 3) % 2 == 0 then
      U.rect(bx + bw - 10, by + bh - 9, 5, 2, glow)
    end
    return
  end
  if page.face == "page" then                      -- D103: a found journal page
    U.rect(bx + 3, by + 3, bw - 6, bh - 6, C("cream", 1))
    U.rect(bx + 8, by + 8, 30, 36, C("ink", 0))         -- a little sheet of paper
    U.rect(bx + 9, by + 9, 28, 34, C("cream", 2))
    for k = 0, 5 do U.rect(bx + 12, by + 14 + k * 5, k == 5 and 12 or 22, 1, C("ink", 2)) end
    local tag = page.label or "Page"
    U.rect(bx + 8, by - 6, f:getWidth(tag) + 10, 11, C("ink", 0))
    U.rect(bx + 9, by - 5, f:getWidth(tag) + 8, 9, C("cream", 2))
    U.text(f, tag, bx + 13, by - 4, C("ink", 0))
    local left = math.floor(d.shown)
    for i, line in ipairs(page) do
      local s = line:sub(1, math.max(0, left))
      left = left - #line
      U.text(f, s, textX, by + 6 + (i - 1) * 10, C("ink", 0))
    end
    if d.shown >= full and math.floor(d.t * 3) % 2 == 0 then
      local ax, ay = bx + bw - 10, by + bh - 9
      U.rect(ax, ay, 5, 1, C("ink", 1)); U.rect(ax + 1, ay + 1, 3, 1, C("ink", 1)); U.rect(ax + 2, ay + 2, 1, 1, C("ink", 1))
    end
    return
  end
  U.rect(bx + 4, by + 5, 38, 40, C("ink", 0))
  U.rect(bx + 5, by + 6, 36, 38, directive and C("ink", 1) or (archivist and C("night", 2) or C("teal", 1)))
  U.rect(bx + 5, by + 34, 36, 10, directive and C("red", 1) or (archivist and C("sun", 1) or C("leaf", 2)))
  if directive and math.floor(d.t * 4) % 2 == 0 and d.shown < full then
    U.rect(bx + 5, by + 6, 36, 1, C("red", 2)); U.rect(bx + 5, by + 43, 36, 1, C("red", 2))
  end
  portrait(bx + 5, by + 6, d.shown < full and not directive, d.t, page.face)
  -- name tag
  local name = directive and "Directive" or (archivist and "Archivist" or "Sprig")
  U.rect(bx + 8, by - 6, f:getWidth(name) + 10, 11, C("ink", 0))
  U.rect(bx + 9, by - 5, f:getWidth(name) + 8, 9, directive and C("red", 1) or (archivist and C("teal", 1) or C("leaf", 2)))
  U.text(f, name, bx + 13, by - 4, P.white, C("ink", 0))
  -- text, typed out
  local left = math.floor(d.shown)
  for i, line in ipairs(page) do
    local s = line:sub(1, math.max(0, left))
    left = left - #line
    U.text(f, s, textX, by + 6 + (i - 1) * 10, C("ink", 0))
  end
  local last = d.page == #d.pages
  if d.shown >= full then
    if last and d.opts.choices then
      d.choiceRects = {}
      local cx = textX
      for i, c in ipairs(d.opts.choices) do
        local w = f:getWidth(c) + 10
        local on = i == d.choice
        U.rect(cx, by + bh - 14, w, 11, C("ink", 0))
        U.rect(cx + 1, by + bh - 13, w - 2, 9, on and C("sun", 2) or C("cream", 1))
        U.text(f, c, cx + 5, by + bh - 12, C("ink", 0))
        d.choiceRects[i] = { cx, by + bh - 14, w, 11 }
        cx = cx + w + 6
      end
    elseif math.floor(d.t * 3) % 2 == 0 then        -- "more" arrow
      local ax, ay = bx + bw - 10, by + bh - 9
      U.rect(ax, ay, 5, 1, C("leaf", 1)); U.rect(ax + 1, ay + 1, 3, 1, C("leaf", 1)); U.rect(ax + 2, ay + 2, 1, 1, C("leaf", 1))
    end
  end
end

return M
