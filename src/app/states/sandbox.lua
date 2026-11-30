--- Sandbox setup (GDD §4.3, D77): pick the world, threats and start, then play.
--   UP/DOWN: choose a row     LEFT/RIGHT: change it     L1/R1: jump a section
--   Y: enter a seed     A: start     B: back
-- The options are remembered in the profile for next time.

local SB = require("data.levels.sandbox")
local Run = require("src.app.run")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local S = {}

local ROW = 11

-- rows: the seed, then each option under its group heading
local function buildRows()
  local rows, group = { { kind = "seed" } }, nil
  for _, opt in ipairs(SB.OPTIONS) do
    if opt.group ~= group then
      group = opt.group
      rows[#rows + 1] = { kind = "head", label = group }
    end
    rows[#rows + 1] = { kind = "opt", opt = opt }
  end
  return rows
end

local function profile(app) return app.ctx.profile end

function S.enter(app)
  local prof = profile(app)
  S.opts = SB.clean(prof and prof.sandbox)
  S.seed = nil
  S.rows = S.rows or buildRows()
  S.sel = 2                                        -- the first option (row 1 is the seed)
  while S.rows[S.sel].kind ~= "opt" do S.sel = S.sel + 1 end
  S.scroll = 0
  S.edit, S.confirm = nil, nil
  S.hold = {}
  S.t = 0
end

local function remember(app)
  local prof = profile(app)
  if prof then prof.sandbox = SB.clean(S.opts); app.ctx.saveProfile() end
end

-- Starting draws one "growing the world" frame first: a big map takes a while.
local function startRun(app)
  remember(app)
  S.loading = { frames = 0, app = app }
end

local function reallyStart(app)
  S.loading = nil
  local run = Run.new(0, SB.difficulty(S.opts), S.seed, SB.clean(S.opts))
  Run.save(app.ctx.fs, run)
  app:switch(require("src.app.states.play"), { run = run, fresh = true })
end

local function move(dir)
  local n = #S.rows
  repeat S.sel = (S.sel - 1 + dir) % n + 1 until S.rows[S.sel].kind ~= "head"
end

local function jumpSection(dir)
  local i = S.sel
  for _ = 1, #S.rows do
    i = (i - 1 + dir) % #S.rows + 1
    if S.rows[i].kind == "head" then
      S.sel = i + 1
      return
    end
  end
end

local function openSeedEditor()
  local digits = {}
  local str = ("%06d"):format(S.seed or love.math.random(0, 999999))
  for i = 1, 6 do digits[i] = tonumber(str:sub(i, i)) end
  S.edit = { digits = digits, pos = 1, title = "Enter seed", what = "seed" }
end

-- type a number option (the map size) digit by digit
local function openNumberEditor(opt)
  local digits = {}
  local str = ("%04d"):format(S.opts[opt.id])
  for i = 1, 4 do digits[i] = tonumber(str:sub(i, i)) end
  S.edit = { digits = digits, pos = 1, title = opt.label .. (" (%d-%d)"):format(opt.min, opt.max), what = opt }
end

local function updateSeedEditor(input, dt)
  local e = S.edit
  if Menu.repeating(S, input, "left", dt) then e.pos = math.max(1, e.pos - 1) end
  if Menu.repeating(S, input, "right", dt) then e.pos = math.min(#e.digits, e.pos + 1) end
  local d = 0
  if Menu.repeating(S, input, "up", dt) then d = 1 end
  if Menu.repeating(S, input, "down", dt) then d = -1 end
  if d ~= 0 then e.digits[e.pos] = (e.digits[e.pos] + d) % 10 end
  if input:pressed("confirm") then
    local n = tonumber(table.concat(e.digits))
    if e.what == "seed" then S.seed = n
    else S.opts[e.what.id] = math.max(e.what.min, math.min(e.what.max, n)) end
    S.edit = nil
  elseif input:pressed("menu") then
    if e.what == "seed" then S.seed = nil else S.opts[e.what.id] = e.what.default end
    S.edit = nil
  elseif input:pressed("cancel") then
    S.edit = nil
  end
end

function S.update(app, dt)
  S.t = S.t + dt
  if S.loading then
    S.loading.frames = S.loading.frames + 1
    if S.loading.frames >= 2 then reallyStart(app) end   -- after the loading frame is on screen
    return
  end
  app.ctx.updateMusic(dt, { core = 0.8 }, 0)
  local input = app.ctx.input
  if S.edit then updateSeedEditor(input, dt); return end
  if S.confirm then
    if input:pressed("confirm") then S.confirm = nil; startRun(app)
    elseif input:pressed("cancel") then S.confirm = nil end
    return
  end
  if input:pressed("cancel") then
    remember(app)
    app.ctx.sfx("ui_back"); app:switch(require("src.app.states.title")); return
  end
  if Menu.repeating(S, input, "up", dt) then move(-1); app.ctx.sfx("ui_move") end
  if Menu.repeating(S, input, "down", dt) then move(1); app.ctx.sfx("ui_move") end
  if input:pressed("prev") then jumpSection(-1); app.ctx.sfx("ui_move") end
  if input:pressed("next") then jumpSection(1); app.ctx.sfx("ui_move") end
  local row = S.rows[S.sel]
  local d = 0
  if Menu.repeating(S, input, "left", dt) then d = -1 end
  if Menu.repeating(S, input, "right", dt) then d = 1 end
  if d ~= 0 then
    if row.kind == "opt" and row.opt.number then
      local o = row.opt
      local v = S.opts[o.id]
      v = d > 0 and (math.floor(v / o.step) + 1) * o.step or (math.ceil(v / o.step) - 1) * o.step
      S.opts[o.id] = math.max(o.min, math.min(o.max, v))
      app.ctx.sfx("ui_move")
    elseif row.kind == "opt" then
      local o = row.opt
      S.opts[o.id] = (S.opts[o.id] - 1 + d) % #o.choices + 1
      app.ctx.sfx("ui_move")
    elseif row.kind == "seed" then
      openSeedEditor()
    end
  end
  if input:pressed("rotate") then
    if row.kind == "opt" and row.opt.number then openNumberEditor(row.opt) else openSeedEditor() end
  end
  if input:pressed("confirm") then
    if row.kind == "seed" then openSeedEditor(); return end
    app.ctx.sfx("ui_select")
    if Run.load(app.ctx.fs) then S.confirm = true else startRun(app) end
  end
end

-- is an option relevant with the current settings? (greyed out when not)
local function relevant(id)
  local o = S.opts
  if id == "spread" or id == "enemies" or id == "strength" then
    if o.threat == 1 or o.blight == 1 then return false end
  end
  return true
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  local f = fonts.text
  local vw, vh = L.viewW, L.viewH
  view:beginHud()
  U.rect(0, 0, vw, vh, C("night", 0))
  -- a little field of sprouting dots behind it all
  for i = 0, 40 do
    local x = (i * 53) % vw
    local y = (i * 97 + math.floor(S.t * 4)) % vh
    U.rect(x, y, 1, 1, i % 3 == 0 and C("leaf", 3) or C("night", 2))
  end

  U.strip(0, 0, vw, 15, 0.75)
  U.text(f, "Freeplay", 4, 4, C("leaf", 4), C("ink", 0))
  local hint = "Free play"
  U.text(f, hint, vw - 4 - f:getWidth(hint), 4, C("cream", 2), C("ink", 0))

  -- the options list
  local lx, ly, lw = 6, 20, vw - 12
  local helpH = 34
  local lh = vh - ly - helpH - 22
  U.window(lx, ly, lw, lh)
  local visible = math.floor((lh - 6) / ROW)
  if S.sel - S.scroll > visible then S.scroll = S.sel - visible end
  if S.sel - 1 < S.scroll then S.scroll = S.sel - 1 end
  if S.sel <= 2 then S.scroll = 0 end
  for vi = 1, visible do
    local i = S.scroll + vi
    local row = S.rows[i]
    if not row then break end
    local y = ly + 4 + (vi - 1) * ROW
    local on = i == S.sel
    if on then U.rect(lx + 3, y - 1, lw - 6, ROW - 1, C("leaf", 4)) end
    if row.kind == "head" then
      U.text(f, row.label, lx + 6, y + 1, C("leaf", 1))
      U.rect(lx + 10 + f:getWidth(row.label), y + 4, lw - 18 - f:getWidth(row.label), 1, C("cream", 1))
    else
      local label, value, dim
      if row.kind == "seed" then
        label, value = "Seed", S.seed and ("%06d"):format(S.seed) or "Random"
      else
        label, value = row.opt.label, SB.choice(S.opts, row.opt.id)
        if row.opt.number then value = value .. " X " .. value end
        dim = not relevant(row.opt.id)
      end
      local col = dim and C("stone", 1) or C("ink", 0)
      U.text(f, label, lx + 8, y + 1, col)
      local vwid = f:getWidth(value)
      local vx = lx + lw - 14 - vwid
      U.text(f, value, vx, y + 1, dim and C("stone", 1) or (on and C("ink", 0) or C("leaf", 1)))
      if on and row.kind == "opt" then
        U.text(f, "<", vx - 8, y + 1, C("ink", 0))
        U.text(f, ">", lx + lw - 10, y + 1, C("ink", 0))
      end
    end
  end
  -- scroll marks
  if S.scroll > 0 then U.text(f, "^", lx + lw - 10, ly - 2, C("sun", 3), C("ink", 0)) end
  if S.scroll + visible < #S.rows then U.text(f, "v", lx + lw - 10, ly + lh - 7, C("sun", 3), C("ink", 0)) end

  -- help for the selected row
  local hy = ly + lh + 3
  U.window(lx, hy, lw, helpH)
  local row = S.rows[S.sel]
  local help = row.kind == "seed" and "Same seed + same options = same map. Left/right or Y to type one."
               or SB.HELP[row.opt.id] or ""
  local _, lines = f:getWrap(help, lw - 12)
  for k, line in ipairs(lines) do
    if k > 3 then break end
    U.text(f, line, lx + 6, hy + 4 + (k - 1) * 9, C("ink", 1))
  end

  -- footer buttons
  local by = vh - 17
  U.text(f, "L1/R1 section  B back", 8, by + 3, C("cream", 2), C("ink", 0))
  local bx = vw - 70
  U.rect(bx, by, 64, 13, C("ink", 0)); U.rect(bx + 1, by + 1, 62, 11, C("sun", 2))
  U.text(f, "A start", bx + 6, by + 3, C("ink", 0))

  -- overlays
  if S.edit then
    local e = S.edit
    local w2, h2 = 150, 58
    local x2, y2 = math.floor((vw - w2) / 2), math.floor((vh - h2) / 2)
    U.window(x2, y2, w2, h2)
    U.text(f, e.title, x2 + 6, y2 + 5, C("leaf", 1))
    local n = #e.digits
    for i = 1, n do
      local dx = x2 + math.floor((w2 - n * 15) / 2) + (i - 1) * 15
      U.rect(dx, y2 + 18, 12, 14, i == e.pos and C("leaf", 4) or C("cream", 2))
      U.text(f, tostring(e.digits[i]), dx + 4, y2 + 22, C("ink", 0))
      if i == e.pos and math.floor(S.t * 3) % 2 == 0 then U.rect(dx, y2 + 33, 12, 1, C("ink", 0)) end
    end
    U.text(f, e.what == "seed" and "A OK  X random  B cancel" or "A OK  X default  B cancel", x2 + 6, y2 + 44, C("ink", 2))
  elseif S.loading then
    local w2, h2 = 170, 34
    local x2, y2 = math.floor((vw - w2) / 2), math.floor((vh - h2) / 2)
    U.window(x2, y2, w2, h2)
    local msg = "Growing the world..."
    U.text(f, msg, x2 + math.floor((w2 - f:getWidth(msg)) / 2), y2 + 8, C("ink", 0))
    local sz = SB.choice(S.opts, "size")
    local sub = sz .. " X " .. sz .. " tiles"
    U.text(f, sub, x2 + math.floor((w2 - f:getWidth(sub)) / 2), y2 + 19, C("leaf", 1))
  elseif S.confirm then
    local w2, h2 = 170, 40
    local x2, y2 = math.floor((vw - w2) / 2), math.floor((vh - h2) / 2)
    U.window(x2, y2, w2, h2)
    U.text(f, "Replace your current run?", x2 + 6, y2 + 7, C("ink", 0))
    U.text(f, "A yes   B no", x2 + 6, y2 + 23, C("leaf", 1))
  end
  view:endHud()
end

return S
