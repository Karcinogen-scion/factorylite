--- Ambient bugs (D63): pure life, no gameplay. Butterflies and beetles wander
-- anywhere, bees hover around farms, fireflies come out at night and glow.
-- Each fades in, lives about a minute, fades out; a new one appears in view every
-- 8 to 30 s (up to CAP at once), so you see about one a minute (playtest #2: only
-- ~2 a game were spotted at 15 s-2 min and 2-px sprites). None near the Blight.

local World = require("src.sim.world")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

M.CAP = 8
M.LIFE = 60
M.FADE = 2.5
M.SPAWN_MIN, M.SPAWN_MAX = 8, 30
M.FAR = 320            -- px from the camera: a bug left behind flits off early

function M.new() return { list = {}, spawnT = 4 } end

local function nearBlight(w, tx, ty)
  for y = ty - 4, ty + 4 do
    for x = tx - 4, tx + 4 do if World.blight(w, x, y) then return true end end
  end
  return false
end

-- a farm tile near (cx, cy), for bees
local function farmNear(f, cx, cy)
  if not f.farm then return nil end
  local w = f.world.w
  local best, bd
  for idx in pairs(f.farm.tiles) do
    local x, y = (idx - 1) % w, math.floor((idx - 1) / w)
    local d = (x * 16 - cx) ^ 2 + (y * 16 - cy) ^ 2
    if d < 200 * 200 and (not bd or d < bd) then best, bd = { x * 16 + 8, y * 16 + 8 }, d end
  end
  return best
end

local function spawn(b, f, camX, camY, dark)
  local w = f.world
  for _ = 1, 10 do
    local x = camX + math.random(-96, 96)          -- in view (240 x 240)
    local y = camY + math.random(-88, 88)
    local tx, ty = math.floor(x / 16), math.floor(y / 16)
    if World.inBounds(w, tx, ty) and World.tile(w, tx, ty) ~= World.WATER and not nearBlight(w, tx, ty) then
      local kind
      if dark > 0.5 then kind = "firefly"
      else
        local home = farmNear(f, x, y)
        local r = math.random()
        if home and r < 0.4 then kind = "bee"; x, y = home[1], home[2]
        elseif r < 0.75 then kind = "butterfly"
        else kind = "beetle" end
      end
      local palette = { { "bloom", 2 }, { "sun", 3 }, { "teal", 3 }, { "cream", 3 } }
      b.list[#b.list + 1] = {
        kind = kind, x = x, y = y, hx = x, hy = y, t = 0, life = M.LIFE * (0.8 + math.random() * 0.4),
        vx = 0, vy = 0, phase = math.random() * 6.28, col = palette[math.random(#palette)],
        pause = 0,
      }
      return
    end
  end
end

function M.update(b, f, dt, camX, camY, dark)
  b.spawnT = b.spawnT - dt
  if b.spawnT <= 0 then
    b.spawnT = M.SPAWN_MIN + math.random() * (M.SPAWN_MAX - M.SPAWN_MIN)
    if #b.list < M.CAP then spawn(b, f, camX, camY, dark) end
  end
  local keep = {}
  for _, g in ipairs(b.list) do
    g.t = g.t + dt
    g.phase = g.phase + dt
    if g.kind == "butterfly" then                    -- fluttering wander
      if math.random() < dt * 0.6 then
        local a = math.random() * 6.28
        g.vx, g.vy = math.cos(a) * 10, math.sin(a) * 7
      end
      g.x, g.y = g.x + g.vx * dt, g.y + g.vy * dt + math.sin(g.phase * 6) * 0.25
    elseif g.kind == "beetle" then                   -- crawl, pause, crawl
      g.pause = g.pause - dt
      if g.pause <= 0 then
        if math.random() < 0.5 then g.vx, g.vy = 0, 0
        else local a = math.random() * 6.28; g.vx, g.vy = math.cos(a) * 4, math.sin(a) * 4 end
        g.pause = 1 + math.random() * 3
      end
      g.x, g.y = g.x + g.vx * dt, g.y + g.vy * dt
    elseif g.kind == "bee" then                      -- buzz around home
      g.x = g.hx + math.cos(g.phase * 1.7) * 14 + math.sin(g.phase * 5.3) * 3
      g.y = g.hy + math.sin(g.phase * 2.3) * 9 + math.cos(g.phase * 4.1) * 2
    else                                             -- firefly drift
      if math.random() < dt * 0.4 then
        local a = math.random() * 6.28
        g.vx, g.vy = math.cos(a) * 5, math.sin(a) * 4
      end
      g.x, g.y = g.x + g.vx * dt, g.y + g.vy * dt
    end
    if g.t < g.life - M.FADE and (math.abs(g.x - camX) > M.FAR or math.abs(g.y - camY) > M.FAR) then
      g.t = g.life - M.FADE                          -- out of sight: fade out, make room
    end
    if g.t < g.life then keep[#keep + 1] = g end
  end
  b.list = keep
end

local function alpha(g)
  return math.min(1, g.t / M.FADE, (g.life - g.t) / M.FADE)
end

local function px(x, y, col, a)
  love.graphics.setColor(col[1], col[2], col[3], a)
  love.graphics.rectangle("fill", math.floor(x), math.floor(y), 1, 1)
end

-- little sprites: one char per pixel; "." = none, "k" ink, "c" the bug's colour,
-- "h" highlight, "y" bee yellow, "w" white wings
local SPR = {
  butterfly_open = { "cc.cc", "chkhc", ".ckc.", "c...c" },
  butterfly_shut = { ".c.c.", ".ckc.", "..k..", "....." },
  beetle = { ".kk.", "khck", "kcck", ".kk." },
  bee_a = { ".ww.", "ykyk", ".yky" },
  bee_b = { "....", "ykyk", ".yky" },
}

local function sprite(rows, x, y, cols, a)
  for r, row in ipairs(rows) do
    for c = 1, #row do
      local col = cols[row:sub(c, c)]
      if col then px(x + c - 1, y + r - 1, col, a) end
    end
  end
end

--- Draw in world space (fireflies after lighting look best: see M.lights).
function M.draw(b)
  local ink = C("ink", 0)
  for _, g in ipairs(b.list) do
    local a = alpha(g)
    local x, y = math.floor(g.x), math.floor(g.y)
    if g.kind == "butterfly" then
      local open = math.floor(g.phase * 8) % 2 == 0
      local c = C(g.col[1], g.col[2])
      local cols = { k = ink, c = c, h = P.white }
      px(x, y + 4, ink, a * 0.25)                   -- a faint shadow below
      sprite(open and SPR.butterfly_open or SPR.butterfly_shut, x - 2, y - 2, cols, a)
    elseif g.kind == "beetle" then
      sprite(SPR.beetle, x - 2, y - 2, { k = ink, c = C("teal", 2), h = C("teal", 3) }, a)
    elseif g.kind == "bee" then
      local wings = math.floor(g.phase * 20) % 2 == 0
      sprite(wings and SPR.bee_a or SPR.bee_b, x - 2, y - 1, { k = ink, y = C("sun", 3), w = P.white }, a)
    end                                             -- fireflies: see M.drawGlow (after lighting)
  end
end

local glowImg
--- Fireflies glow on top of the night lighting (drawn like Sprig, as movers).
function M.drawGlow(b, view)
  if not glowImg then
    local d = love.image.newImageData(7, 7)
    for y = 0, 6 do
      for x = 0, 6 do
        local r = math.abs(x - 3) + math.abs(y - 3)
        if r == 0 then d:setPixel(x, y, 1, 1, 0.9, 1)
        elseif r == 1 then d:setPixel(x, y, 1, 0.95, 0.5, 0.9)
        elseif r == 2 then d:setPixel(x, y, 1, 0.85, 0.35, 0.45)
        elseif r == 3 then d:setPixel(x, y, 1, 0.8, 0.3, 0.15) end
      end
    end
    glowImg = love.graphics.newImage(d)
    glowImg:setFilter("nearest", "nearest")
  end
  for _, g in ipairs(b.list) do
    if g.kind == "firefly" then
      local glow = (0.7 + 0.3 * math.sin(g.phase * 3)) * alpha(g)
      if glow > 0.05 then view:mover(glowImg, nil, g.x - 3, g.y - 3, { 1, 1, 1, glow }) end
    end
  end
end

--- Little light pools for fireflies at night: {x, y, radius, r, g, b}.
function M.lights(b, out)
  local col = C("sun", 3)
  for _, g in ipairs(b.list) do
    if g.kind == "firefly" then
      local glow = (0.7 + 0.3 * math.sin(g.phase * 3)) * alpha(g)
      if glow > 0.2 then out[#out + 1] = { g.x, g.y, 10 + 6 * glow, col[1] * glow, col[2] * glow, col[3] * 0.6 * glow } end
    end
  end
end

return M
