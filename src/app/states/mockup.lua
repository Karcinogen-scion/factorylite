--- Dev only: mockups of the building menu overhaul (playtest #7), drawn with the
-- game's own windows, fonts and icons. FL_STATE=mockup FL_MOCKUP=<name>.
-- Not reachable from the game's menus.

local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local Icons = require("src.ui.icons")
local BuildR = require("src.render.buildings")
local C = P.C

local S = {}

function S.enter() Icons.load(); BuildR.load() end   -- (they make their atlases on a canvas: not mid-frame)
function S.update() end

local function caption(f, text, vw)
  U.rect(0, 0, vw, 12, C("ink", 0))
  U.text(f, text, 4, 2, C("sun", 3))
end

-- a menu frame like the player menu: tabs along the top, the building's name and
-- status under them, then a content window; returns the content box
local function frame(f, vw, vh, tabs, sel, name, icon, status, statusCol)
  local m = 8
  local x0, y0, w0, h0 = m, 14, vw - 2 * m, vh - 14 - m
  U.rect(x0 - 1, y0 - 1, w0 + 2, h0 + 2, C("ink", 0))
  U.strip(x0, y0, w0, 16, 0.95)
  U.rect(x0, y0 + 15, w0, 1, C("sun", 1))
  U.text(f, "L", x0 + 3, y0 + 5, C("sun", 3), C("ink", 0))
  U.text(f, "R", x0 + w0 - 8, y0 + 5, C("sun", 3), C("ink", 0))
  local total = 0
  for _, t in ipairs(tabs) do total = total + f:getWidth(t) + 12 end
  local tx = x0 + math.floor((w0 - total) / 2)
  for i, t in ipairs(tabs) do
    local tw = f:getWidth(t) + 10
    U.rect(tx, y0 + 2, tw, 13, C("ink", 0))
    U.rect(tx + 1, y0 + 3, tw - 2, 11, i == sel and C("sun", 3) or C("cream", 0))
    U.text(f, t, tx + 5, y0 + 5, C("ink", 0))
    tx = tx + tw + 2
  end
  -- the name strip: icon, name, status
  local ny = y0 + 18
  U.rect(x0 + 2, ny, w0 - 4, 18, C("ink", 1))
  if icon then
    local img, q = BuildR.quad(BuildR.iconName(icon))
    local _, _, qw, qh = q:getViewport()
    local sc = qw > 16 and 0.5 or 1
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, q, x0 + 4, ny + 1, 0, sc, sc)
  end
  U.text(f, name, x0 + 24, ny + 5, C("cream", 3))
  if status then
    U.rect(x0 + w0 - 10 - f:getWidth(status), ny + 6, 5, 5, C(statusCol, 2))
    U.text(f, status, x0 + w0 - 4 - f:getWidth(status), ny + 5, C(statusCol, 3))
  end
  local cx, cy, cw, ch = x0 + 4, ny + 22, w0 - 8, h0 - (ny + 22 - y0) - 4
  U.window(cx, cy, cw, ch)
  return cx, cy, cw, ch
end

local function hint(f, text, x, y, w, h)
  U.rect(x + 2, y + h - 14, w - 4, 12, C("cream", 2))
  U.text(f, text, x + 7, y + h - 12, C("leaf", 1))
end

local function bar(x, y, w, frac, col)
  U.rect(x, y, w, 6, C("ink", 0))
  U.rect(x + 1, y + 1, math.floor((w - 2) * frac), 4, C(col or "leaf", 3))
end

local function slot(f, mini, id, n, cap, x, y, sel)
  U.rect(x, y, 26, 26, C("ink", 0))
  U.rect(x + 1, y + 1, 24, 24, sel and C("leaf", 4) or C("cream", 1))
  if id then Icons.item(id, x + 5, y + 3, 1) end
  local s = cap and ("%d/%d"):format(n, cap) or tostring(n)
  love.graphics.setFont(mini)
  local sw = mini:getWidth(s)
  U.rect(x + 25 - sw - 3, y + 17, sw + 2, 8, C("ink", 0))
  love.graphics.setColor(C("cream", 3))
  love.graphics.print(s, x + 25 - sw - 2, y + 19)
  if sel then U.brackets(x + 1, y + 1, C("sun", 2), 24) end
end

local function stepper(f, x, y, value, on)
  local s = ("< %s >"):format(value)
  U.rect(x, y - 1, f:getWidth(s) + 6, 10, on and C("sun", 3) or C("cream", 0))
  U.text(f, s, x + 3, y, C("ink", 0))
  return f:getWidth(s) + 6
end

local MOCKUPS = {}

-- Option A: three tabs. Overview (speed, status, contents at a glance) ----------------
MOCKUPS.a_overview = function(f, mini, vw, vh)
  caption(f, "Option A  ·  Overview tab", vw)
  local x, y, w, h = frame(f, vw, vh, { "Overview", "Load", "Recipe" }, 1, "Stone Furnace", "stone_furnace",
                           "Working", "leaf")
  local ry = y + 6
  U.text(f, "Making", x + 6, ry, C("ink", 2))
  -- the recipe, big: in -> out
  Icons.item("iron_ore", x + 8, ry + 10, 2)
  U.text(f, "1", x + 40, ry + 22, C("ink", 0))
  U.text(f, "->", x + 52, ry + 16, C("ink", 1))
  Icons.item("iron_plate", x + 70, ry + 10, 2)
  U.text(f, "1", x + 102, ry + 22, C("ink", 0))
  U.text(f, "Every 1.6 s", x + 118, ry + 12, C("ink", 0))
  U.text(f, "37 a minute", x + 118, ry + 22, C("leaf", 1))
  bar(x + 8, ry + 44, w - 16, 0.6)
  ry = ry + 56
  U.text(f, "Inside", x + 6, ry, C("ink", 2))
  slot(f, mini, "iron_ore", 7, 10, x + 8, ry + 10)
  U.text(f, "->", x + 40, ry + 18, C("ink", 1))
  slot(f, mini, "iron_plate", 3, 10, x + 56, ry + 10)
  U.text(f, "Fuel", x + 96, ry + 12, C("ink", 2))
  Icons.item("coal", x + 96, ry + 22, 1)
  U.text(f, "1 every 10 s", x + 112, ry + 24, C("ink", 0))
  hint(f, "L/R tabs  B close", x, y, w, h)
end

-- Option A: Load tab (choose how much) ------------------------------------------------
MOCKUPS.a_load = function(f, mini, vw, vh)
  caption(f, "Option A  ·  Load tab", vw)
  local x, y, w, h = frame(f, vw, vh, { "Overview", "Load", "Recipe" }, 2, "Stone Furnace", "stone_furnace",
                           "Waiting for ore", "sun")
  local ry = y + 6
  U.text(f, "Put in from the Core", x + 6, ry, C("ink", 2))
  ry = ry + 12
  U.rect(x + 4, ry - 2, w - 8, 22, C("leaf", 4))
  Icons.item("iron_ore", x + 8, ry + 1, 1)
  U.text(f, "Iron Ore", x + 28, ry, C("ink", 0))
  U.text(f, "Inside 2/10  Core 120", x + 28, ry + 9, C("ink", 2))
  stepper(f, x + w - 50, ry + 4, "8", true)
  ry = ry + 26
  U.text(f, "Left/right: 1, 5, Fill.  A: put in.", x + 8, ry, C("ink", 2))
  ry = ry + 16
  U.text(f, "Take out to the Core", x + 6, ry, C("ink", 2))
  ry = ry + 12
  U.rect(x + 4, ry - 2, w - 8, 22, C("cream", 1))
  Icons.item("iron_plate", x + 8, ry + 1, 1)
  U.text(f, "Iron Plate", x + 28, ry, C("ink", 0))
  U.text(f, "Inside 3", x + 28, ry + 9, C("ink", 2))
  U.text(f, "X: take all", x + w - 10 - f:getWidth("X: take all"), ry + 4, C("ink", 1))
  hint(f, "Up/down item  L/R tabs  B close", x, y, w, h)
end

-- Option A: Recipe tab (each with its speed) -------------------------------------------
MOCKUPS.a_recipe = function(f, mini, vw, vh)
  caption(f, "Option A  ·  Recipe tab", vw)
  local x, y, w, h = frame(f, vw, vh, { "Overview", "Load", "Recipe" }, 3, "Stone Furnace", "stone_furnace",
                           "Working", "leaf")
  local rows = {
    { nil, "Nothing", "" },
    { "iron_plate", "Iron Plate", "1 Iron Ore · 1.6 s", true },
    { "stone_brick", "Stone Brick", "2 Stone · 3.2 s" },
    { "copper_plate", "Copper Plate", "1 Copper Ore · 1.6 s" },
  }
  local ry = y + 6
  for i, r in ipairs(rows) do
    local sel = i == 3
    U.rect(x + 4, ry - 2, w - 8, 22, sel and C("leaf", 4) or C("cream", 1))
    if r[1] then Icons.item(r[1], x + 8, ry + 1, 1) end
    U.text(f, r[2], x + 28, ry, C("ink", 0))
    U.text(f, r[3], x + 28, ry + 9, C("ink", 2))
    if r[4] then U.text(f, "Now", x + w - 10 - f:getWidth("Now"), ry + 4, C("leaf", 1)) end
    ry = ry + 24
  end
  hint(f, "Up/down  A make this  B close", x, y, w, h)
end

-- Option B: two tabs; the Machine tab has everything, loading on the slot itself -------
MOCKUPS.b_machine = function(f, mini, vw, vh)
  caption(f, "Option B  ·  Machine tab (load on the slot)", vw)
  local x, y, w, h = frame(f, vw, vh, { "Machine", "Recipe" }, 1, "Stone Furnace", "stone_furnace", "Working", "leaf")
  local ry = y + 6
  Icons.item("iron_ore", x + 8, ry, 1)
  U.text(f, "1 Iron Ore -> 1 Iron Plate", x + 26, ry + 1, C("ink", 0))
  U.text(f, "Every 1.6 s  ·  37 a minute", x + 26, ry + 11, C("leaf", 1))
  bar(x + 8, ry + 24, w - 16, 0.6)
  ry = ry + 36
  slot(f, mini, "iron_ore", 7, 10, x + 10, ry, true)
  U.text(f, "->", x + 42, ry + 9, C("ink", 1))
  slot(f, mini, "iron_plate", 3, 10, x + 58, ry)
  Icons.item("coal", x + 100, ry + 2, 1)
  U.text(f, "1 every 10 s", x + 116, ry + 4, C("ink", 0))
  -- the selected slot's actions
  ry = ry + 32
  U.rect(x + 4, ry - 2, w - 8, 30, C("sun", 4))
  U.text(f, "Iron Ore  ·  Core has 120", x + 8, ry, C("ink", 0))
  U.text(f, "Put in", x + 8, ry + 12, C("ink", 1))
  stepper(f, x + 44, ry + 12, "3", true)
  U.text(f, "A", x + 90, ry + 12, C("ink", 1))
  hint(f, "Left/right slot  Up/down amount  A put in  X take out", x, y, w, h)
end

-- Chests: Contents, and putting things in ----------------------------------------------
MOCKUPS.chest_contents = function(f, mini, vw, vh)
  caption(f, "Chest  ·  Contents tab", vw)
  local x, y, w, h = frame(f, vw, vh, { "Contents", "Put in" }, 1, "Chest", "chest", "12 of 16 slots", "stone")
  local items = { { "stone", 50 }, { "stone", 50 }, { "stone", 22 }, { "iron_plate", 40 }, { "coal", 18 } }
  local ry = y + 6
  for i = 0, 15 do
    local col, row = i % 6, math.floor(i / 6)
    local it = items[i + 1]
    slot(f, mini, it and it[1], it and it[2] or 0, nil, x + 8 + col * 30, ry + row * 30, i == 0)
  end
  U.text(f, "Stone 122  ·  Iron Plate 40  ·  Coal 18", x + 8, ry + 94, C("ink", 2))
  hint(f, "A take to Core  Y take all  L/R tabs", x, y, w, h)
end

MOCKUPS.chest_putin = function(f, mini, vw, vh)
  caption(f, "Chest  ·  Put in tab", vw)
  local x, y, w, h = frame(f, vw, vh, { "Contents", "Put in" }, 2, "Chest", "chest", "12 of 16 slots", "stone")
  local rows = { { "stone", "Stone", 310, "50", true }, { "iron_plate", "Iron Plate", 96, "10" }, { "coal", "Coal", 44, "10" } }
  local ry = y + 6
  U.text(f, "From the Core", x + 6, ry, C("ink", 2))
  ry = ry + 12
  for _, r in ipairs(rows) do
    U.rect(x + 4, ry - 2, w - 8, 22, r[5] and C("leaf", 4) or C("cream", 1))
    Icons.item(r[1], x + 8, ry + 1, 1)
    U.text(f, r[2], x + 28, ry, C("ink", 0))
    U.text(f, ("Core %d"):format(r[3]), x + 28, ry + 9, C("ink", 2))
    stepper(f, x + w - 46, ry + 4, r[4], r[5])
    ry = ry + 24
  end
  U.rect(x + 4, ry, w - 8, 30, C("teal", 3))
  U.text(f, "Proposed: a chest's front feeds the", x + 8, ry + 2, C("ink", 0))
  U.text(f, "building it faces, so a chest behind", x + 8, ry + 11, C("ink", 0))
  U.text(f, "a Pebble Thrower keeps it stocked.", x + 8, ry + 20, C("ink", 0))
  hint(f, "Left/right amount  A put in", x, y, w, h)
end

-- The real menus, on a small made-up factory (FL_MOCKUP=real_<name>, FL_TAB=n) ---------
local REAL = {}
local function realFactory()
  local World = require("src.sim.world")
  local Factory = require("src.sim.factory")
  local Build = require("src.sim.build")
  local w = World.new(30, 20)
  w.core = { x = 20, y = 8 }
  w.richBands = { 1000, 2000 }
  for y = 2, 5 do for x = 2, 5 do World.setOre(w, x, y, World.IRON) end end
  local kits = { stone_furnace = 2, fabricator = 1, chest = 2, burner_drill = 1, pebble_thrower = 1 }
  local f = Factory.new(w, { startingKits = kits, startingItems = { coal = 44, iron_ore = 120, iron_plate = 96, stone = 310 } })
  f.unlocked = { long_suction = true, pebble_thrower = true }
  return f, Build
end
REAL.furnace = function()
  local f, Build = realFactory()
  local e = Build.place(f, "stone_furnace", 10, 10, 1); require("src.sim.machines").init(e)
  require("src.sim.machines").setRecipe(f, e, "iron_plate")
  e.inbuf.iron_ore, e.outbuf.iron_plate, e.progress, e.status, e.fuel = 7, 3, 1.0, "working", 4
  return require("src.ui.machinepanel").new(e, f, require("data.levels.level01")), f, "machine"
end
REAL.newfurnace = function()
  local f, Build = realFactory()
  local e = Build.place(f, "stone_furnace", 10, 10, 1); require("src.sim.machines").init(e)
  return require("src.ui.machinepanel").new(e, f, require("data.levels.level01")), f, "machine"
end
REAL.drill = function()
  local f, Build = realFactory()
  local e = Build.place(f, "burner_drill", 2, 2, 1); require("src.sim.machines").init(e)
  e.outbuf.iron_ore, e.progress, e.status = 2, 1.5, "working"
  return require("src.ui.machinepanel").new(e, f, require("data.levels.level01")), f, "machine"
end
REAL.fabricator = function()
  local f, Build = realFactory()
  local e = Build.place(f, "fabricator", 10, 10, 1)
  e.progress, e.status = 0.8, "working"
  return require("src.ui.machinepanel").new(e, f, require("data.levels.level01")), f, "machine"
end
REAL.thrower = function()
  local f, Build = realFactory()
  local e = Build.place(f, "pebble_thrower", 10, 10, 1); require("src.sim.machines").init(e)
  e.inbuf.stone, e.status = 4, "idle"
  return require("src.ui.machinepanel").new(e, f, require("data.levels.level01")), f, "machine"
end
REAL.chest = function()
  local f, Build = realFactory()
  local e = Build.place(f, "chest", 10, 10, 0)
  e.store = { stone = 22, iron_plate = 12, coal = 6 }
  return require("src.ui.chestpanel").new(e, f), f, "chest"
end

local real
function S.draw(app)
  local which = os.getenv("FL_MOCKUP") or "a_overview"
  local kind = which:match("^real_(.+)$")
  if kind and REAL[kind] then
    local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
    if not real then
      local m, f, t = REAL[kind]()
      real = { m = m, f = f, t = t }
      m.tab = tonumber(os.getenv("FL_TAB") or "1") or 1
      if os.getenv("FL_SEL") then (m.load or m.list or {}).sel = tonumber(os.getenv("FL_SEL")) end
    end
    view:beginHud()
    local vw, vh = L.viewW, L.viewH
    U.rect(0, 0, vw, vh, C("leaf", 1))
    for yy = 0, vh, 8 do for xx = (yy / 8) % 2 * 4, vw, 8 do U.rect(xx, yy, 1, 1, C("leaf", 2)) end end
    local mg = math.floor(math.min(vw, vh) * 0.08 + 0.5)
    love.graphics.push()
    love.graphics.translate(mg, mg)
    local IL = { viewW = vw - 2 * mg, viewH = vh - 2 * mg }
    if real.t == "chest" then require("src.ui.chestpanel").draw(real.m, fonts, IL)
    else require("src.ui.machinepanel").draw(real.m, real.f, fonts, IL) end
    love.graphics.pop()
    view:endHud()
    return
  end
  S.drawMockup(app)
end

function S.drawMockup(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  view:beginHud()
  local vw, vh = L.viewW, L.viewH
  U.rect(0, 0, vw, vh, C("leaf", 1))
  for yy = 0, vh, 8 do for xx = (yy / 8) % 2 * 4, vw, 8 do U.rect(xx, yy, 1, 1, C("leaf", 2)) end end
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.45)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  local which = os.getenv("FL_MOCKUP") or "a_overview"
  local fn = MOCKUPS[which] or MOCKUPS.a_overview
  fn(fonts.text, fonts.mini, vw, vh)
  view:endHud()
end

return S
