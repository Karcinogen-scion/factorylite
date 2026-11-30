--- Campaign level select on the planet (concept: docs/concept/mockup_level_select.png).
--   L1/R1 or UP/DOWN: choose level     LEFT/RIGHT: choose medal (difficulty)
--   Y: enter a seed     A: start     B: back
-- D28: Bronze on Level N unlocks Level N+1; D23: each new run rolls a random seed
-- unless you type one in.

local Run = require("src.app.run")
local Profile = require("src.app.profile")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local S = {}

-- node offsets from the planet centre (same layout as the concept art)
local NODES = { { -44, -24 }, { -30, 4 }, { -46, 26 }, { -14, 34 }, { 8, 8 }, { 34, 24 }, { 40, -16 } }
NODES[0] = { -24, -44 }    -- Level 0, the tutorial (D79), just off the path
local MEDAL_RAMP = { { "rust", 0, 1, 2 }, { "stone", 1, 3, 4 }, { "sun", 1, 3, 4 } }

local function loadArt()
  if S.planets then return end
  S.planets = {}
  for i = 0, 7 do S.planets[i] = love.graphics.newImage(("assets/sprites/planet_%d.png"):format(i)) end
  S.medals = love.graphics.newImage("assets/sprites/medals.png")
  S.medalQuads = {}
  for i = 0, 3 do S.medalQuads[i] = love.graphics.newQuad(i * 11, 0, 11, 13, S.medals:getDimensions()) end
  -- starfield (fixed)
  S.stars = {}
  local r = love.math.newRandomGenerator(3)
  for _ = 1, 160 do S.stars[#S.stars + 1] = { r:random(0, 640), r:random(0, 640), r:random(1, 4) } end
end

--- The medal sprite for difficulty `d` (1 bronze, 2 silver, 3 gold): image, quad.
function S.medalImage(d)
  loadArt()
  return S.medals, S.medalQuads[d - 1]
end

local function profile(app) return app.ctx.profile end

function S.enter(app)
  loadArt()
  -- new players start on the tutorial; anyone who's played starts on Level 1
  local prof = profile(app)
  S.level = S.level or ((Profile.medal(prof, 0) == 0 and Profile.medal(prof, 1) == 0) and 0 or 1)
  S.diff = S.diff or Run.DEFAULT_DIFFICULTY       -- Standard (D79)
  S.seed = nil            -- nil = random
  S.edit = nil            -- seed editor state
  S.confirm = nil         -- "replace your run?" dialog
  S.hold = {}
  S.t = 0
end

local function startRun(app)
  local run = Run.new(S.level, S.diff, S.seed)
  Run.save(app.ctx.fs, run)
  app:switch(require("src.app.states.play"), { run = run, fresh = true })
end

local function canStart(app)
  local lv = Run.LEVELS[S.level]
  return Profile.unlocked(profile(app), S.level) and lv.module ~= nil
end

local function updateSeedEditor(app, input, dt)
  local e = S.edit
  if Menu.repeating(S, input, "left", dt) then e.pos = math.max(1, e.pos - 1) end
  if Menu.repeating(S, input, "right", dt) then e.pos = math.min(6, e.pos + 1) end
  local d = 0
  if Menu.repeating(S, input, "up", dt) then d = 1 end
  if Menu.repeating(S, input, "down", dt) then d = -1 end
  if d ~= 0 then e.digits[e.pos] = (e.digits[e.pos] + d) % 10 end
  if input:pressed("confirm") then
    S.seed = tonumber(table.concat(e.digits))
    S.edit = nil
  elseif input:pressed("menu") then
    S.seed = nil
    S.edit = nil
  elseif input:pressed("cancel") then
    S.edit = nil
  end
end

function S.update(app, dt)
  S.t = S.t + dt
  app.ctx.updateMusic(dt, { core = 0.8 }, 0)
  local input = app.ctx.input
  if S.edit then updateSeedEditor(app, input, dt); return end
  if S.confirm then
    if input:pressed("confirm") then S.confirm = nil; startRun(app)
    elseif input:pressed("cancel") then S.confirm = nil end
    return
  end
  if input:pressed("cancel") then app.ctx.sfx("ui_back"); app:switch(require("src.app.states.title")); return end
  if Menu.repeating(S, input, "prev", dt) or Menu.repeating(S, input, "up", dt) then S.level = math.max(0, S.level - 1) end
  if Menu.repeating(S, input, "next", dt) or Menu.repeating(S, input, "down", dt) then S.level = math.min(#Run.LEVELS, S.level + 1) end
  if Menu.repeating(S, input, "left", dt) then S.diff = math.max(1, S.diff - 1) end
  if Menu.repeating(S, input, "right", dt) then S.diff = math.min(3, S.diff + 1) end
  if input:pressed("rotate") and S.level > 0 then
    local digits = {}
    local str = ("%06d"):format(S.seed or love.math.random(0, 999999))
    for i = 1, 6 do digits[i] = tonumber(str:sub(i, i)) end
    S.edit = { digits = digits, pos = 1 }
  end
  if input:pressed("left") or input:pressed("right") or input:pressed("prev") or input:pressed("next")
     or input:pressed("up") or input:pressed("down") then app.ctx.sfx("ui_move") end
  if input:pressed("confirm") and canStart(app) then
    app.ctx.sfx("ui_select")
    if require("src.app.run").load(app.ctx.fs) then S.confirm = true else startRun(app) end
  end
end

local function drawMedalRing(x, y, medal)
  local m = MEDAL_RAMP[medal]
  love.graphics.setColor(C("ink", 0)); love.graphics.circle("fill", x, y, 8)
  love.graphics.setColor(C(m[1], m[3])); love.graphics.circle("fill", x, y, 7)
  U.rect(x - 4, y - 5, 1, 1, C(m[1], m[4])); U.rect(x - 5, y - 4, 1, 1, C(m[1], m[4]))
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  local prof = profile(app)
  local f = fonts.text
  local vw, vh = L.viewW, L.viewH
  view:beginHud()
  U.rect(0, 0, vw, vh, C("night", 0))
  local starCols = { C("night", 2), C("stone", 2), P.white, C("sun", 3) }
  for _, s in ipairs(S.stars) do
    if s[1] < vw and s[2] < vh then U.rect(s[1], s[2], 1, 1, starCols[s[3]]) end
  end

  -- planet heals as you earn medals
  local pcx, pcy = math.floor(vw / 2) - 4, math.floor((vh - 92) / 2) + 8
  local stage = math.min(7, Profile.count(prof, Profile.BRONZE))
  local img = S.planets[stage]
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, pcx - math.floor(img:getWidth() / 2), pcy - math.floor(img:getHeight() / 2))

  -- path + nodes
  for i = 1, #NODES - 1 do
    local a, b = NODES[i], NODES[i + 1]
    local open = Profile.unlocked(prof, i + 1)
    local n = math.floor(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) / 3)
    for k = 0, n - 1, 2 do
      local t = k / n
      local x, y = math.floor(pcx + a[1] + (b[1] - a[1]) * t), math.floor(pcy + a[2] + (b[2] - a[2]) * t)
      U.rect(x, y, 3, 3, C("ink", 0))
      U.rect(x, y, 2, 2, open and C("cream", 3) or C("stone", 1))
    end
  end
  do                                              -- a dotted spur from the tutorial to Level 1
    local a, b = NODES[0], NODES[1]
    for k = 1, 5 do
      local tt = k / 6
      local x, y = math.floor(pcx + a[1] + (b[1] - a[1]) * tt), math.floor(pcy + a[2] + (b[2] - a[2]) * tt)
      U.rect(x, y, 2, 2, C("cream", 3))
    end
  end
  for i = 0, #NODES do
    local o = NODES[i]
    local x, y = pcx + o[1], pcy + o[2]
    local medal = Profile.medal(prof, i)
    local unlocked = Profile.unlocked(prof, i)
    if medal > 0 then drawMedalRing(x, y, medal) end
    love.graphics.setColor(C("ink", 0)); love.graphics.circle("fill", x, y, 5)
    local fill = (not unlocked) and C("stone", 2) or (medal > 0 and C("leaf", 3) or C("cream", 2))
    love.graphics.setColor(fill); love.graphics.circle("fill", x, y, 4)
    if unlocked then
      love.graphics.setFont(fonts.mini)
      love.graphics.setColor(C("ink", 0))
      love.graphics.print(tostring(i), x - 1, y - 2)
    else
      U.rect(x - 2, y - 1, 5, 4, C("stone", 0)); U.rect(x - 1, y - 3, 3, 2, C("stone", 0))
    end
    if i == S.level then U.brackets(x - 9, y - 9, P.white, 18) end
  end
  local fin = NODES[7]
  love.graphics.setColor(C("blight", 4)); love.graphics.circle("line", pcx + fin[1], pcy + fin[2], 11)

  -- header: medal totals
  U.strip(0, 0, vw, 15, 0.75)
  U.text(f, "Story Mode", 4, 4, C("leaf", 4), C("ink", 0))
  local x = vw - 116
  for m = 1, 3 do
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(S.medals, S.medalQuads[m - 1], x, 1)
    love.graphics.setFont(fonts.mini)
    love.graphics.setColor(P.white)
    love.graphics.print(("%d/%d"):format(Profile.count(prof, m), Profile.LEVEL_COUNT), x + 13, 5)
    x = x + 38
  end

  -- info window
  local lv = Run.LEVELS[S.level]
  local wy = vh - 90
  local ww = vw - 12
  U.window(6, wy, ww, 86)
  local tab = S.level == 0 and "Tutorial" or ("Level " .. S.level)
  U.rect(14, wy - 6, f:getWidth(tab) + 10, 11, C("ink", 0))
  U.rect(15, wy - 5, f:getWidth(tab) + 8, 9, C("leaf", 2))
  U.text(f, tab, 19, wy - 4, P.white, C("ink", 0))
  U.text(f, lv.name, 12, wy + 6, C("ink", 0))
  -- your best on this level (D79: medals are a Victory Point score, not a difficulty)
  local bestMedal = Profile.medal(prof, S.level)
  local bestScore = Profile.score(prof, S.level)
  if S.level > 0 and lv.module then
    local label = bestMedal > 0 and (bestScore > 0 and (bestScore .. " pts") or "Best") or "No medal yet"
    local lx = ww - 2 - f:getWidth(label)
    U.text(f, label, lx, wy + 6, bestMedal > 0 and C("ink", 0) or C("ink", 2))
    if bestMedal > 0 then
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(S.medals, S.medalQuads[bestMedal - 1], lx - 14, wy + 2)
    end
  end
  local unlocked = Profile.unlocked(prof, S.level)
  local status
  local vt = lv.module and S.level > 0 and require(lv.module).victory
  if not unlocked then status = "Locked: Bronze on level " .. (S.level - 1)
  elseif not lv.module then status = "Not built yet"
  elseif vt then                                  -- the medal targets, in points
    status = ("Goal: %d points (Silver %d, Gold %d)"):format(vt.target[1], vt.target[2], vt.target[3])
  else status = "Goal: " .. lv.goal end
  U.text(f, status, 12, wy + 16, unlocked and lv.module and C("leaf", 1) or C("blight", 2))

  -- difficulty cards (the tutorial has none: it plays the same every time)
  local cw = math.floor((ww - 10) / 3)
  local best = Profile.medal(prof, S.level)
  if S.level == 0 then
    U.text(f, "No threats, no night. Sprig shows", 12, wy + 30, C("ink", 1))
    U.text(f, "you how to fly, mine, craft and", 12, wy + 40, C("ink", 1))
    U.text(f, "build your first little factory.", 12, wy + 50, C("ink", 1))
    if best > 0 then U.text(f, "Done!", ww - 34, wy + 6, C("leaf", 1)) end
  end
  for i, d in ipairs(S.level == 0 and {} or Run.DIFFICULTY) do
    local cx, cy = 11 + (i - 1) * (cw + 2), wy + 27
    local on = i == S.diff
    U.rect(cx, cy, cw - 2, 37, C("ink", 0))
    U.rect(cx + 1, cy + 1, cw - 4, 35, on and C("leaf", 4) or C("cream", 2))
    if on then U.rect(cx - 1, cy - 1, cw, 1, C("sun", 2)); U.rect(cx - 1, cy + 37, cw, 1, C("sun", 2)) end
    -- (no medals here: difficulty doesn't decide the medal any more, D79)
    U.text(f, d.name, cx + 4, cy + 5, on and C("ink", 0) or C("ink", 1))
    for k, line in ipairs(d.lines) do
      U.text(f, line, cx + 4, cy + 8 + k * 9, on and C("ink", 0) or C("ink", 2))
    end
  end

  -- seed + start
  local by = wy + 69
  local bx = ww - 64
  if S.level > 0 then
    U.text(f, "Seed: " .. (S.seed and ("%06d"):format(S.seed) or "Random"), 12, by + 3, C("ink", 2))
    U.rect(bx - 56, by, 52, 13, C("ink", 0)); U.rect(bx - 55, by + 1, 50, 11, C("cream", 1))
    U.text(f, "Y seed", bx - 51, by + 3, C("ink", 0))
  end
  local startOk = canStart(app)
  U.rect(bx, by, 64, 13, C("ink", 0)); U.rect(bx + 1, by + 1, 62, 11, startOk and C("sun", 2) or C("cream", 0))
  U.text(f, "A start", bx + 6, by + 3, C("ink", 0))

  -- overlays
  if S.edit then
    local e = S.edit
    local w2, h2 = 150, 58
    local x2, y2 = math.floor((vw - w2) / 2), math.floor((vh - h2) / 2)
    U.window(x2, y2, w2, h2)
    U.text(f, "Enter seed", x2 + 6, y2 + 5, C("leaf", 1))
    for i = 1, 6 do
      local dx = x2 + 30 + (i - 1) * 15
      U.rect(dx, y2 + 18, 12, 14, i == e.pos and C("leaf", 4) or C("cream", 2))
      U.text(f, tostring(e.digits[i]), dx + 4, y2 + 22, C("ink", 0))
      if i == e.pos and math.floor(S.t * 3) % 2 == 0 then U.rect(dx, y2 + 33, 12, 1, C("ink", 0)) end
    end
    U.text(f, "A OK  X random  B cancel", x2 + 6, y2 + 44, C("ink", 2))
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
