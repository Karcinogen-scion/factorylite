--- Start-up screen (concept: docs/concept/mockup_startup.png).
-- Continue is the default when a run exists (D24: back in the game fast).

local Gen = require("src.gen.worldgen")
local Terrain = require("src.render.terrain")
local Run = require("src.app.run")
local Menu = require("src.ui.menu")
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local S = {}

local function loadArt()
  if S.logo then return end
  S.logo = love.graphics.newImage("assets/sprites/logo.png")
  S.leaf = love.graphics.newImage("assets/sprites/leaf.png")
  S.drone = love.graphics.newImage("assets/sprites/drone.png")
  S.droneQuad = love.graphics.newQuad(0, 0, S.drone:getWidth() / 2, S.drone:getHeight(), S.drone:getDimensions())
  S.medals = love.graphics.newImage("assets/sprites/medals.png")
  S.medalQuads = {}
  for i = 0, 3 do S.medalQuads[i] = love.graphics.newQuad(i * 11, 0, 11, 13, S.medals:getDimensions()) end
  S.core = love.graphics.newImage("assets/sprites/core.png")
  -- a fixed, pretty background map
  S.world = Gen.generate(require("data.levels.level01"), 4242)
  S.terrain = Terrain.new(S.world)
  S.terrain:bakeAll()
  S.atlas, S.quads = Terrain.quads()
end

local function startPlay(app, args)
  app:switch(require("src.app.states.play"), args)
end

function S.enter(app)
  loadArt()
  S.t = S.t or 0
  local ctx = app.ctx
  S.run = Run.load(ctx.fs)
  S.menu = Menu.new({
    {
      label = "CONTINUE",
      sub = function() return S.run and Run.describe(S.run) or "NO RUN IN PROGRESS" end,
      enabled = function() return S.run ~= nil end,
      action = function() startPlay(app, { run = S.run }) end,
    },
    { label = "CAMPAIGN", action = function() app:switch(require("src.app.states.levelselect")) end },
    { label = "SANDBOX", value = function() return "LATER" end, enabled = function() return false end },
    { label = "SETTINGS", action = function() app:switch(require("src.app.states.settings"), S) end },
  })
  if not S.run then S.menu.sel = 2 end
end

function S.update(app, dt)
  S.t = S.t + dt
  app.ctx.updateMusic(dt, { piano = 1, core = 1, lead = 0.6 }, 0)
  S.menu:update(app.ctx.input, dt)
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  local w = S.world
  -- slow drift around the Core
  local cx = (w.core.x + 1.5) * 16 + math.sin(S.t * 0.07) * 90
  local cy = (w.core.y + 1.5) * 16 + math.cos(S.t * 0.05) * 60
  view:setCamera(cx, cy)
  view:beginWorld()
  S.terrain:draw(view.left - 1, view.top - 1, L.viewW + 2, L.viewH + 2)
  love.graphics.setColor(1, 1, 1, 1)
  for _, d in ipairs(w.decor) do
    if d.kind == "tree" then love.graphics.draw(S.atlas, S.quads["tree_" .. d.v], d.x * 16 - 9, d.y * 16 - 22) end
  end
  love.graphics.draw(S.core, w.core.x * 16, w.core.y * 16)
  view:endWorld()

  view:beginHud()
  local vw, vh = L.viewW, L.viewH
  local n = C("night", 1)
  love.graphics.setColor(n[1], n[2], n[3], 0.35)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  -- logo band
  local lw, lh = S.logo:getDimensions()
  local ly = math.floor(vh * 0.13)
  U.strip(0, ly - 8, vw, lh + 30, 0.6)
  love.graphics.setColor(1, 1, 1, 1)
  local lx = math.floor((vw - lw) / 2)
  love.graphics.draw(S.logo, lx, ly)
  love.graphics.draw(S.leaf, lx - 9, ly - 4)
  love.graphics.draw(S.leaf, lx + lw + 1 + S.leaf:getWidth(), ly - 4, 0, -1, 1)
  local tag = "GROW THE FACTORY, HEAL THE WORLD"
  U.text(fonts.text, tag, math.floor((vw - fonts.text:getWidth(tag)) / 2), ly + lh + 6, C("cream", 3), C("ink", 0))
  -- Sprig hovering
  local bob = math.floor(math.sin(S.t * 2 * math.pi * 1.1) + 0.5)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(S.drone, S.droneQuad, math.floor(vw / 2) - 9, ly + lh + 22 + bob)
  -- menu
  local mw, mh = 184, S.menu:height() + 8
  local mx, my = math.floor((vw - mw) / 2), vh - mh - 22
  U.window(mx, my, mw, mh)
  S.menu:draw(fonts, mx + 2, my + 6, mw - 4)
  if S.run then
    local medal = (S.run.difficulty or 1) - 1
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(S.medals, S.medalQuads[medal], mx + 13 + fonts.text:getWidth("CONTINUE") + 4, my + 3)
  end
  U.text(fonts.text, "NAME TBD", 4, vh - 10, C("cream", 2), C("ink", 0))
  U.text(fonts.text, "V0.1", vw - 4 - fonts.text:getWidth("V0.1"), vh - 10, C("cream", 2), C("ink", 0))
  view:endHud()
end

return S
