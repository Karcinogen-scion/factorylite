--- Gameplay state: a generated level, flown by Sprig, where you build.
-- Controls v3 (D65): A interacts, B undoes.
--   D-pad fly · R2 toggle fast flight · L2 toggle precision cursor
--   A place / interact / harvest (hold + fly: paint, harvest a row)
--   B empty the hand; empty hand: remove (hold + move: erase), fire when locked on
--   Y rotate (hold: copy) · L1/R1 hotbar · SELECT flip BUILD/TOOLS · X menu · START pause
--   debug (hold SELECT): +START tuning · +X input test · +L1/R1 time -/+30 s
--   · +R2 spawn a Smogling near Sprig

local Drone = require("src.sim.drone")
local Camera = require("src.game.camera")
local DayNight = require("src.sim.daynight")
local Weather = require("src.sim.weather")
local Gen = require("src.gen.worldgen")
local Terrain = require("src.render.terrain")
local Lighting = require("src.render.lighting")
local Tuning = require("src.ui.tuning")
local Menu = require("src.ui.menu")
local Goals = require("src.game.goals")
local Script = require("src.game.script")
local Victory = require("src.game.victory")
local Ruins = require("src.sim.ruins")
local RuinPanel = require("src.ui.ruinpanel")
local Run = require("src.app.run")
local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Builder = require("src.game.builder")
local BuildR = require("src.render.buildings")
local PlayerMenu = require("src.ui.playermenu")
local Icons = require("src.ui.icons")
local Sim = require("src.sim.sim")
local Machines = require("src.sim.machines")
local Particles = require("src.render.particles")
local MachinePanel = require("src.ui.machinepanel")
local ChestPanel = require("src.ui.chestpanel")
local R = require("data.recipes")
local Music = require("src.audio.music")
local Research = require("src.sim.research")
local ResearchUI = require("src.ui.research")
local Dialogue = require("src.ui.dialogue")
local Profile = require("src.app.profile")
local ITEMS = require("data.items")
local Threats = require("src.sim.threats")
local ThreatsR = require("src.render.threats")
local Enemies = require("src.sim.enemies")
local Blight = require("src.sim.blight")
local Laser = require("src.game.laser")
local Farm = require("src.sim.farm")
local Regrow = require("src.sim.regrow")
local Fx = require("src.render.fx")
local Bugs = require("src.render.bugs")
local Water = require("src.sim.water")

local HANDMINE_TIME = 1.2   -- seconds per ore when hand-mining (hold A on ore)
-- with music, an ore pops on the beat: after HANDMINE_READY s, on the next beat
-- (about every 2 beats, 1.33 s, in 6/8 at 270 eighths a minute; playtest #2)
local HANDMINE_READY = 0.9
local REPAIR_RATE = 6       -- health per second while holding A on a damaged building
local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local T = 16
local AUTOSAVE_EVERY = 180   -- seconds (TECH.md §7)
local S = {}

local function makeShadow()
  local w, h = 11, 4
  local data = love.image.newImageData(w, h)
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local dx, dy = (x + 0.5 - w / 2) / (w / 2), (y + 0.5 - h / 2) / (h / 2)
      if dx * dx + dy * dy <= 1 then data:setPixel(x, y, 0.06, 0.09, 0.19, 0.38) end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  return img
end

local function loadImages()
  if S.img then return end
  S.img = {
    drone = love.graphics.newImage("assets/sprites/drone.png"),
    core = love.graphics.newImage("assets/sprites/core.png"),
    shadow = makeShadow(),
  }
  local d = S.img.drone
  local fw = d:getWidth() / 2
  S.droneFrames = {
    love.graphics.newQuad(0, 0, fw, d:getHeight(), d:getDimensions()),
    love.graphics.newQuad(fw, 0, fw, d:getHeight(), d:getDimensions()),
  }
  S.atlas, S.quads = Terrain.quads()
  S.lighting = Lighting.new()
end

--- Static scenery (trees, bushes), drawn y-sorted together with buildings.
-- Playtest (big Freeplay maps stuttered): kept in a grid of PROP_CELL-tile cells so a
-- frame only looks at the trees near the view, and indexed by tile so building
-- somewhere only checks the trees on those tiles (S.decorAt).
S.PROP_CELL = 16
local function buildProps(world, cleared)
  local props = {}
  local grid, at = {}, {}
  local gw = math.ceil(world.w / S.PROP_CELL)
  local function index(i, p) at[i] = at[i] or {}; at[i][#at[i] + 1] = p end
  for _, d in ipairs(world.decor) do
    local key = d.x .. "," .. d.y
    if cleared and cleared[key] then
      -- built over: the tree or bush is gone (playtest: they hid what's behind them)
    else
      local p
      if d.kind == "tree" then
        p = { y = (d.y + 1) * T, kind = "tree", quad = S.quads["tree_" .. d.v], x = d.x * T - 9, py = d.y * T - 22 }
        if d.y > 0 then index((d.y - 1) * world.w + d.x + 1, p) end   -- its canopy fills the tile above
      else
        p = { y = (d.y + 1) * T, kind = "bush", quad = S.quads["bush_" .. d.v], x = d.x * T, py = d.y * T + 3 }
      end
      p.key = key
      props[#props + 1] = p
      index(d.y * world.w + d.x + 1, p)
      local c = math.floor(d.y / S.PROP_CELL) * gw + math.floor(d.x / S.PROP_CELL)
      grid[c] = grid[c] or {}
      grid[c][#grid[c] + 1] = p
    end
  end
  S.propGrid, S.decorAt, S.propGW = grid, at, gw
  return props
end

--- Trees and bushes make way for what you build or till (a tree stands on its
-- trunk's tile; its canopy fills the tile above). Checked when the layout changes;
-- the cleared spots are saved with the factory.
function S.clearDecor()
  local f = S.factory
  if not f.touched or #f.touched == 0 then return end
  f.cleared = f.cleared or {}
  for _, i in ipairs(f.touched) do                 -- only the tiles built on or tilled since last time
    for _, p in ipairs(S.decorAt[i] or {}) do
      if not p.gone then p.gone = true; f.cleared[p.key] = true end
    end
  end
  f.touched = {}
end

--- Apply settings that affect play: build range and saved flight tuning.
function S.applySettings(app)
  local st, d = app.ctx.settings, S.drone
  if not d then return end
  for k, v in pairs(st.tuning.drone) do d.params[k] = v end
  for k, v in pairs(st.tuning.camera) do S.camera.params[k] = v end
  d.params.buildRange = st.buildRange
  if st.buildRangeScreen then
    local L = app.ctx.layout
    d.rangeRect = { math.floor(L.viewW / 32), math.floor(L.viewH / 32) }
  else
    d.rangeRect = nil
  end
end

--- Called by Settings -> Reset flight tuning.
function S.applyTuning(app)
  if not S.drone then return end
  for k, v in pairs(Drone.DEFAULTS) do S.drone.params[k] = v end
  for k, v in pairs(Camera.DEFAULTS) do S.camera.params[k] = v end
  S.applySettings(app)
end

--- Lines from data/dialogue.lua, with {name}-style blanks filled in.
local LINES = require("data.dialogue")
function S.lines(id, fill)
  local out = {}
  for i, l in ipairs(LINES[id]) do
    out[i] = fill and l:gsub("{(%w+)}", function(k) return fill[k] or "" end) or l
  end
  return out
end

--- Sprig introduces herself and asks if you'd like guidance.
function S.askGuidance()
  S.dialogue = Dialogue.new(S.lines("ask_guidance"), {
    choices = { LINES.ask_guidance_yes, LINES.ask_guidance_no },
    onChoice = function(i)
      S.run.tutorial = (i == 1)
      if i == 2 then
        S.dialogue = Dialogue.new(S.lines("guidance_declined"))
      else
        S.tipWait = 0.4
      end
    end,
  })
end

--- If guidance is on, Sprig gives the tip for the goal that just became the main one.
function S.updateTips(dt)
  if not S.run.tutorial or S.dialogue then return end
  local main
  for _, def in ipairs(S.goals.defs) do
    if not S.goals.done[def.id] then main = def; break end
  end
  if not main or not main.tip or S.run.tipsShown[main.id] then S.tipWait = 1.0; return end
  S.tipWait = S.tipWait - dt                     -- a beat after the last goal ticks
  if S.tipWait > 0 then return end
  S.run.tipsShown[main.id] = true
  S.dialogue = Dialogue.new(main.tip)
end

--- Playtest: out of coal. When machines stop for coal for a few seconds and the
-- Core has none, Sprig notices and the Directive suggests automating it (tips on,
-- once a run; not in the scripted tutorial).
function S.updateCoalTip(dt)
  if not S.run.tutorial or S.script or S.run.tipsShown.out_of_coal or S.dialogue then return end
  local stopped = false
  if Factory.count(S.factory, "coal") == 0 then
    for _, e in pairs(S.factory.entities) do if e.status == "nofuel" then stopped = true; break end end
  end
  S.coalT = stopped and (S.coalT or 0) + dt or 0
  if S.coalT < 3 then return end
  S.run.tipsShown.out_of_coal = true
  S.dialogue = Dialogue.new(S.lines("out_of_coal"))
end

--- A one-time tip about something that just happened (guidance on).
function S.eventTip(id, texts)
  if not S.run.tutorial or S.run.tipsShown[id] or S.dialogue then return end
  S.run.tipsShown[id] = true
  S.dialogue = Dialogue.new(texts)
end

--- The first time a machine is set to a 3-ingredient recipe (D84), Sprig wonders how
-- and the Directive lists the ways to feed it. Once per run, with Sprig's tips on.
function S.assemblyTip(e)
  local r = e and Machines.recipe(e)
  if not r or not S.run.tutorial or S.run.seen.assembly or S.dialogue then return end   -- tips on only
  local n = 0
  for _ in pairs(r.inputs or {}) do n = n + 1 end
  if n < 3 then return end
  S.run.seen.assembly = true
  S.dialogue = Dialogue.new(S.lines("three_ingredients"))
end

--- Sprig's portrait (round chibi, D63): one per expression; she bobs while talking.
S.LEAN = math.rad(14)          -- Sprig's lean at full flying speed

function S.drawPortrait(x, y, talking, t, face)
  if not S.img.sprig then
    S.img.sprig = love.graphics.newImage("assets/sprites/sprig.png")
    S.sprigMeta = require("assets.sprites.sprig")
  end
  if face == "archivist" then                      -- the Seed Vault itself: its glowing dome
    S.archivistQuad = S.archivistQuad or love.graphics.newQuad(6, 4, 36, 36, S.img.core:getDimensions())
    local glow = 0.85 + 0.15 * math.sin(t * (talking and 9 or 2))
    love.graphics.setColor(glow, glow, glow, 1)
    love.graphics.draw(S.img.core, S.archivistQuad, x, y)
    love.graphics.setColor(1, 1, 1, 1)
    return
  end
  local m = S.sprigMeta
  local i = m[face or "happy"] or 0
  S.sprigQuads = S.sprigQuads or {}
  local q = S.sprigQuads[i]
  if not q then
    q = love.graphics.newQuad(i * m.size, 0, m.size, m.size, S.img.sprig:getDimensions())
    S.sprigQuads[i] = q
  end
  local bob = talking and (math.floor(t * 8) % 2) or 0
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(S.img.sprig, q, x, y + 1 - bob)
end

--- Apply finished research: unlocked buildings and Sprig's Tune-up.
function S.applyResearch()
  local un = S.builder.opts.unlocked              -- the build menu shares this table
  for k in pairs(un) do un[k] = nil end
  for k in pairs(Research.unlocked(S.research)) do un[k] = true end
  local tools = S.builder.opts.tools
  for k in pairs(tools) do tools[k] = nil end
  for k in pairs(Research.tools(S.research)) do tools[k] = true end
  -- D91: one Plant tool for every seed you've unlocked; the Paint tool from the start (not the tutorial)
  S.seedTools = { pip = tools.plant_pip, sprout = tools.plant_sprout, grass = tools.plant_grass }
  if tools.plant_pip or tools.plant_sprout or tools.plant_grass then tools.plant = true end
  tools.plant_pip, tools.plant_sprout, tools.plant_grass = nil, nil, nil
  if not S.level.tutorial then tools.paint = true end
  for _, e in ipairs(Ruins.list(S.factory)) do        -- D86: a restored Apothecary gives the Remedy tool
    local d = Ruins.def(e)
    if d.makes and Ruins.restored(e) then tools[d.makes.item] = true end
  end
  S.drone.speedMul = Research.has(S.research, "drone_tuneup") and 1.2 or 1
  -- stackable upgrades (Level 2): each level speeds things up a little more
  -- D81: ores worth mining come from research, not the level (copper, salt rock)
  local minable = require("src.game.catalog").minable(un)
  for k in pairs(S.builder.opts.minable) do S.builder.opts.minable[k] = nil end
  for k in pairs(minable) do S.builder.opts.minable[k] = true end
  local m = Research.multipliers(S.research)
  local f = S.factory
  f.drillMul, f.furnaceMul, f.growMul, f.libraryMul = m.drill, m.furnace, m.grow, m.library
end

--- A message at the top-centre of the screen (CONTROLS_UX §9: 2 s toasts).
function S.say(text, time) S.toast = { text = text, t = time or 2.5 } end

--- Build the world for `run` (new or loaded from a save).
function S.startRun(app, run)
  local level = Run.levelData(run)                 -- a campaign level, or Sandbox from its options
  S.level, S.run = level, run
  run.seed = run.seed or love.math.random(0, 999999)
  local ruins                                      -- D113: ruins drawn at random from beaten levels
  if level.map and level.map.randomRuins and not run.sandbox then
    local RuinPool = require("src.game.ruinpool")
    if not run.ruinPick then                       -- (drawn once, then kept with the run)
      local beaten = {}
      for lv, medal in pairs(app.ctx.profile and app.ctx.profile.medals or {}) do
        if (tonumber(medal) or 0) >= 1 then beaten[tonumber(lv) or lv] = true end
      end
      local fixed = {}
      for _, r in ipairs(level.map.ruins or {}) do fixed[#fixed + 1] = r.kind end
      local rng = require("src.gen.rng").new(run.seed * 7 + 3)
      run.ruinPick = RuinPool.draw(level.id, beaten, fixed, level.map.randomRuins, function() return rng:random() end)
    end
    ruins = RuinPool.spec(level, run.ruinPick)
  end
  S.world = Gen.generate(level, run.seed, ruins)
  S.terrain = Terrain.new(S.world)
  S.terrain:bakeAll()
  Fx.init(S.world)                                 -- flowing water, swaying trees (shaders)
  S.props = buildProps(S.world)
  local w = S.world
  local dx, dy = (w.core.x + 1) * T + T / 2, (w.core.y + 3) * T + T / 2   -- just below the Core
  if run.drone then dx, dy = run.drone.x, run.drone.y end
  S.drone = Drone.new(dx, dy)
  S.drone.bounds = { 8, 8, w.w * T - 8, w.h * T - 8 }
  S.camera = Camera.new(dx, dy)
  S.camera.bounds = { 0, 0, w.w * T, w.h * T }
  if run.daynight then
    S.daynight = DayNight.new(run.daynight.t, level.daynight)
    S.daynight.nights = run.daynight.nights or 0
  else
    S.daynight = DayNight.new(level.dayStart + (tonumber(os.getenv("FL_TIME") or "0")), level.daynight)
  end
  -- D90: weather (none in the tutorial)
  S.weather = (not level.tutorial and level.weather ~= "off")      -- Freeplay can turn it off (D93)
    and Weather.new(run.seed, run.weather, { stormy = level.weather == "stormy" }) or nil
  if S.weather and os.getenv("FL_WEATHER") then   -- dev: FL_WEATHER=storm jumps to the first storm
    Weather.extend(S.weather, 5000)
    for _, sp in ipairs(S.weather.spells) do
      if sp.kind == os.getenv("FL_WEATHER") then S.weather.time = sp.at + 8; break end
    end
  end
  S.goals = Goals.new(level.goals, run.goalsDone, level.goalsShown)
  S.script = level.script and Script.new(level.script, run.script) or nil   -- Level 0 (D79)
  if S.script and os.getenv("FL_STEP") and not run.script then   -- dev: start at step n (screenshots)
    S.script = Script.new(level.script, { step = tonumber(os.getenv("FL_STEP")) })
  end
  S.sucked = {}                                  -- items machines pulled in, by machine type (the script asks)
  -- the factory: placed buildings, Core storage, kits, hand-craft queue
  if run.factory then S.factory = Factory.restore(S.world, run.factory)
  else
    S.factory = Factory.new(S.world, level)
    if os.getenv("FL_DEMO") == "1" then require("src.dev.demo").build(S.factory) end
    if os.getenv("FL_DEMO_REGROW") == "1" then           -- dev: a regrowing patch and a Sprout plot
      local World = require("src.sim.world")
      local f, w = S.factory, S.world
      local cx, cy = w.core.x - 6, w.core.y + 1
      Factory.addItem(f, "minerals", 60); Factory.addItem(f, "grass_seed", 2); Factory.addItem(f, "sprout_seed", 12)
      for y = cy - 2, cy + 2 do
        for x = cx - 3, cx + 3 do
          if not Factory.at(f, x, y) then
            World.setTile(w, x, y, World.GRASS); World.setOre(w, x, y, 0); World.setWithered(w, x, y, true)
            if x <= cx + 1 then Regrow.water(f, x, y, function() return true end); Regrow.fertilize(f, x, y) end
          end
        end
      end
      Regrow.plant(f, cx - 1, cy, {})
      for x = cx + 4, cx + 6 do
        for y = cy - 1, cy + 1 do
          World.setWithered(w, x, y, false); World.setOre(w, x, y, 0)
          if Farm.till(f, x, y) then
            Farm.water(f, x, y, function() return true end); Farm.fertilize(f, x, y); Farm.plant(f, x, y, "sprout")
            local c = Farm.tile(f, x, y).crop
            if c then c.t = (x - cx - 4) * 45 end
          end
        end
      end
    end
  end
  S.world.bloom = S.factory.regrow and S.factory.regrow.bloom   -- regrown tiles keep their flowers
  S.props = buildProps(S.world, S.factory.cleared)  -- trees already built over stay gone
  local bar = {}                                   -- (drop buildings that no longer exist, D81)
  for i = 1, 8 do local id = (run.hotbar or {})[i]; bar[i] = (id and Factory.def(id)) and id or false end
  local tbar = nil                                 -- D91: older saves had three seed tools; now one Plant tool
  if run.toolbar then
    tbar = {}
    local seen = {}
    for i = 1, 8 do
      local t = run.toolbar[i]
      if t == "plant_pip" or t == "plant_sprout" or t == "plant_grass" then t = "plant" end
      if t and (seen[t] or not ({ till = 1, water = 1, plant = 1, fertilize = 1, salt = 1, paint = 1, remedy = 1 })[t]) then t = false end
      if t then seen[t] = true end
      tbar[i] = t or false
    end
  end
  S.builder = Builder.new(bar, tbar)               -- D81: the bar fills from your kits
  S.builder.toolOpt = run.toolOpt or {}
  -- dev: FL_HAND=stone_furnace puts a kit of it in your hand (screenshots)
  local devHand = os.getenv("FL_HAND")
  if devHand then
    S.factory.kits[devHand] = (S.factory.kits[devHand] or 0) + 1
    Builder.setHand(S.builder, devHand)
  end
  if run.hotbarSel then S.builder.sel = run.hotbarSel end
  S.builder.reserved = {}
  for i = 1, 8 do S.builder.reserved[i] = (run.hotbarReserved or {})[i] or nil end
  Builder.syncBar(S.builder, S.factory, true)    -- only what you have kits for (playtest #3)
  S.factory.minable = S.builder.opts.minable     -- drills ignore locked ores (copper)
  S.factory.unlocked = S.builder.opts.unlocked   -- the Fabricator only offers kits you can build
  -- the tool bar (D63): what each tool does on a tile
  S.builder.opts.toolAct = function(tool, f, x, y)
    local tile = Farm.tile(f, x, y)
    if tile and Farm.ripe(tile.crop) then           -- A picks a ripe plant first (D65)
      S.harvestAt(x, y)
      if tool == "plant" then                       -- and the Plant tool replants (Pip or Sprout)
        local seed = Builder.toolChoice(S.builder, "plant")
        if seed == "pip" or seed == "sprout" then Farm.plant(f, x, y, seed) end
      end
      return true
    end
    local withered = World.withered(f.world, x, y)
    if tool == "till" then return Farm.till(f, x, y)
    elseif tool == "water" then                     -- also on withered ground (Level 2: regrowth)
      local src = f.creative and function() return true end or Water.coreSource(f)   -- Infinite: free water
      if withered then return Regrow.water(f, x, y, src) end
      return Farm.water(f, x, y, src)
    elseif tool == "plant" then                     -- D91: the seed Y picked
      local seed = Builder.toolChoice(S.builder, "plant")
      if seed == "grass" then                       -- regrow withered ground
        local evs = {}
        local ok, why = Regrow.plant(f, x, y, evs)
        S.handleEvents(evs)
        return ok, why
      end
      return Farm.plant(f, x, y, seed or "pip")
    elseif tool == "paint" then return S.paintAt(x, y, Builder.toolChoice(S.builder, "paint"))
    elseif tool == "fertilize" then                 -- Minerals from the Core (Level 2)
      if withered then return Regrow.fertilize(f, x, y) end
      return Farm.fertilize(f, x, y)
    elseif tool == "remedy" then                    -- D86: kill a Blight Heart (D104)
      return S.useRemedy(x, y)
    elseif tool == "salt" then                      -- kill Blight / make a firebreak
      local ok, why = Regrow.salt(f, x, y)
      if ok then S.terrain:invalidate(x, y); S.handleEvents({ { kind = "salted", x = x, y = y } }) end
      return ok, why
    end
    return false
  end
  S.builder.opts.clearGround = function(f, x, y) return Farm.clear(f, x, y) end
  -- D91: what Y switches between: the seeds you've unlocked, and the dye colours
  S.builder.opts.toolChoices = function(tool)
    if tool == "plant" then
      local out = {}
      for _, k in ipairs({ "pip", "sprout", "grass" }) do if S.seedTools and S.seedTools[k] then out[#out + 1] = k end end
      return out
    elseif tool == "paint" then
      return { "red", "yellow", "blue", "clean" }
    end
  end
  S.menu, S.panel, S.mining, S.chest = nil, nil, nil, nil
  S.menuTab = S.menuTab or PlayerMenu.CRAFTING   -- the player menu reopens on the last tab
  S.research = Research.new(level.researchCap or 1, run.research, { noVictory = level.noVictory })
  S.vp = level.victory and Victory.new(level.victory, run.vp) or nil   -- D79: Victory Points
  S.ruinPanel, S.goalsView, S.journal = nil, nil, nil
  local fresh = not run.factory
  if fresh and level.allResearch then Research.unlockAll(S.research) end   -- Sandbox: All unlocked
  S.factory.creative = level.resources == "infinite"                     -- Sandbox: Infinite
  S.factory.research = S.research                -- Seed Libraries study for it
  -- dev: FL_RESEARCH="id,+id,id=n" marks done, queues, sets seeds put in (screenshots/tests)
  if os.getenv("FL_RESEARCH") and not run.research then
    for tok in os.getenv("FL_RESEARCH"):gmatch("[^,]+") do
      local id, n = tok:match("^(.-)=(%d+)$")
      if id then S.research.progress[id] = tonumber(n)
      elseif tok:sub(1, 1) == "+" then Research.enqueue(S.research, tok:sub(2))
      else S.research.done[tok] = true end
    end
  end
  S.toast, S.victory = nil, nil
  -- the Blight (Stage 8): Bronze peaceful, Silver creeping, Gold creeping + night waves
  local mode = level.tutorial and 1 or Run.threatMode(run)   -- the tutorial is always peaceful
  S.threats = Threats.new(S.factory, mode, Run.threatConfig(run, level), run.seed, run.threats)
  S.factory.threats = S.threats
  if run.threats then                            -- restored Blight growth: re-bake the ground
    S.terrain = Terrain.new(S.world)
    S.terrain:bakeAll()
  end
  S.laser = Laser.new()
  S.fallen, S.repair = nil, nil
  run.seen = run.seen or {}                      -- one-time hints already shown
  S.corpses = S.placeCorpses(level, run)          -- D105: Sprig Drones lost in the Blight
  -- Sprig's guidance (playtest #1): asked once per run; tips per main goal
  run.tipsShown = run.tipsShown or {}
  S.dialogue, S.tipWait = nil, 1.0
  if level.sandbox then run.tutorial = run.tutorial or false end   -- Sandbox: no tips unless turned on
  if level.script then run.tutorial = false end                     -- the tutorial is its own guide
  if os.getenv("FL_NOOPENING") then run.openingSeen = true end   -- dev: skip the story opening (recordings)
  if level.opening and not run.openingSeen then    -- D80: Level 1's story opening
    run.openingSeen = true
    if Profile.unlockStory(app.ctx.profile, "level_" .. tostring(run.level)) then app.ctx.saveProfile() end   -- D92
    S.dialogue = Dialogue.new(level.opening, { onDone = function()
      if S.run.tutorial == nil then S.askGuidance() end
    end })
  elseif run.tutorial == nil then S.askGuidance() end
  S.particles = Particles.new()
  S.bugs = Bugs.new()                            -- ambient butterflies, bees, beetles, fireflies (D63)
  S.slide = { t = 0 }                            -- which menu is sliding in, and for how long
  S.precise = false                              -- L2 precision cursor (a toggle)
  S.smogT = 0
  S.sfxT = { suck = 0, spit = 0 }
  S.app = app
  app.ctx.setMusic(run.seed)      -- this run's ensemble: one variant per building type (D54)
  S.flown, S.lastX, S.lastY = 0, dx, dy
  S.saveTimer = AUTOSAVE_EVERY
  S.applySettings(app)
  -- dev: FL_RUINS="apothecary=2,+apothecary" sets ruin stages, gives items ("item:n"),
  -- "+kind" opens that ruin's panel, and "!kind" shows its journal page (screenshots)
  if os.getenv("FL_RUINS") then
    for tok in os.getenv("FL_RUINS"):gmatch("[^,]+") do
      local kind, n = tok:match("^([%w_]+)=(%d+)$")
      local item, k = tok:match("^([%w_]+):(%d+)$")
      for _, e in ipairs(Ruins.list(S.factory)) do
        if kind and e.ruin == kind then
          e.stage, e.got, e.found = tonumber(n), {}, true
          for id, k in pairs((Ruins.def(e).gives or {})[e.stage] or {}) do S.factory.kits[id] = (S.factory.kits[id] or 0) + k end
        end
        if tok == "+" .. e.ruin then S.ruinPanel = RuinPanel.new(e, S.factory) end
      end
      if item then Factory.addItem(S.factory, item, tonumber(k)) end
    end
    S.dialogue = nil
    local show = os.getenv("FL_RUINS"):match("!([%w_]+)")   -- "!kind": show that place's journal page
    if show then S.dialogue = Dialogue.new(S.foundPage(show)) end
  end
  local fc = tonumber(os.getenv("FL_CORPSE") or "")        -- dev: start this many tiles from the first lost drone
  if fc and S.corpses and S.corpses[1] then
    local c = S.corpses[1]
    S.drone.x, S.drone.y = (c.x + 0.5 + fc) * T, (c.y + 0.5) * T
    S.camera.x, S.camera.y = S.drone.x, S.drone.y
    S.dialogue = nil
  end
  S.applyResearch()
  S.tuning = Tuning.new({ drone = S.drone.params, camera = S.camera.params },
                        { drone = Drone.DEFAULTS, camera = Camera.DEFAULTS })
  S.pause = nil
  S.savedFlash = 0
  S.t, S.prop = 0, 0
  if fresh and level.resources == "generous" then S.giveGenerous() end
  S.topUpT = 0
  S.topUp()
  Builder.syncBar(S.builder, S.factory, true)
end

--- Buildings you can build right now (unlocked, offered by this level, craftable).
function S.availableKits()
  local out = {}
  for _, id in ipairs(require("src.game.catalog").forLevel(S.level)) do
    local def = Factory.def(id)
    if def and def.kit and (not def.locked or S.builder.opts.unlocked[id]) then out[#out + 1] = id end
  end
  return out
end

S.GENEROUS = { items = 200, kits = 10 }
S.INFINITE = { items = 999, kits = 99 }

--- Sandbox "Generous": a big stockpile of every item and some of every kit you can build.
function S.giveGenerous()
  local f = S.factory
  for id in pairs(ITEMS) do f.items[id] = math.max(f.items[id] or 0, S.GENEROUS.items) end
  for _, id in ipairs(S.availableKits()) do f.kits[id] = math.max(f.kits[id] or 0, S.GENEROUS.kits) end
end

--- Sandbox "Infinite": keep the Core full of everything (newly unlocked kits included).
function S.topUp()
  local f = S.factory
  if not f.creative then return end
  for id in pairs(ITEMS) do if (f.items[id] or 0) < S.INFINITE.items then f.items[id] = S.INFINITE.items end end
  for _, id in ipairs(S.availableKits()) do
    if (f.kits[id] or 0) < S.INFINITE.kits then f.kits[id] = S.INFINITE.kits end
  end
end

--- Write the run to disk (autosave / suspend / quit).
function S.save(app)
  local run = S.run
  if not run or not app.ctx.fs then return end
  if S.fallen then return end                    -- keep the last autosave to reload (D47)
  run.drone = { x = S.drone.x, y = S.drone.y }
  run.daynight = { t = S.daynight.t, nights = S.daynight.nights }
  run.weather = S.weather and Weather.serialize(S.weather) or nil
  run.goalsDone = {}
  for id in pairs(S.goals.done) do run.goalsDone[id] = true end
  run.factory = Factory.serialize(S.factory)
  run.hotbar = S.builder.hotbar
  run.toolbar = S.builder.toolbar
  run.toolOpt = S.builder.toolOpt
  run.hotbarReserved = {}
  for i = 1, 8 do run.hotbarReserved[i] = S.builder.reserved and S.builder.reserved[i] or false end
  run.hotbarSel = S.builder.sel
  run.research = Research.serialize(S.research)
  run.threats = Threats.serialize(S.threats, S.world)
  run.script = S.script and Script.serialize(S.script) or nil
  run.vp = S.vp and Victory.serialize(S.vp) or nil
  Run.save(app.ctx.fs, run)
  S.savedFlash = 1.5
end

-- Lifecycle event from main.lua (focus lost, app hidden, quitting).
function S.suspend(app) S.save(app) end

local function openPause(app)
  S.save(app)                                    -- autosave whenever a menu opens
  app.ctx.sfx("ui_select")
  S.pause = Menu.new({
    { label = "Resume", action = function() S.pause = nil end },
    { label = "Story journal", action = function()                  -- D92
      S.pause = nil; S.journal = require("src.ui.journal").new(app.ctx.profile) end },
    { label = "Goals panel", value = function() return app.ctx.settings.goals and "On" or "Off" end,
      action = function() app.ctx.settings.goals = not app.ctx.settings.goals; app.ctx.applySettings() end,
      change = function() app.ctx.settings.goals = not app.ctx.settings.goals; app.ctx.applySettings() end },
    { label = "Sprig's tips", value = function() return S.run.tutorial and "On" or "Off" end,
      action = function() S.run.tutorial = not S.run.tutorial; S.tipWait = 0.5 end,
      change = function() S.run.tutorial = not S.run.tutorial; S.tipWait = 0.5 end },
    { label = "Settings", action = function() S.pause = nil; app:switch(require("src.app.states.settings"), S) end },
    { label = "Save & quit", action = function() S.save(app); S.world = nil; app:switch(require("src.app.states.title")) end },
  })
end

--- Open the player menu (X): Inventory · Crafting · Research. `tab` overrides the
-- last-used tab; `researchAt` selects a tech.
function S.openMenu(tab, researchAt)
  S.save(S.app)                                  -- autosave whenever a menu opens
  S.menu = PlayerMenu.new(S.level, S.builder.opts.unlocked, S.factory, S.research, tab or S.menuTab, researchAt,
                          S.builder, S.vp and S.victoryProvider() or nil)
end
function S.openResearch(at) S.openMenu(PlayerMenu.RESEARCH, at) end

local function saveTuning(app)
  local st = app.ctx.settings
  st.tuning = { drone = {}, camera = {} }
  for k, v in pairs(S.drone.params) do
    if Drone.DEFAULTS[k] ~= nil and Drone.DEFAULTS[k] ~= v and k ~= "buildRange" then st.tuning.drone[k] = v end
  end
  for k, v in pairs(S.camera.params) do
    if Camera.DEFAULTS[k] ~= nil and Camera.DEFAULTS[k] ~= v then st.tuning.camera[k] = v end
  end
  app.ctx.applySettings()
end

function S.enter(app, args)
  loadImages()
  if args and args.run then
    S.startRun(app, args.run)
  elseif not S.world then
    -- started directly (developer tools): a throwaway Bronze run
    local run = Run.new(tonumber(os.getenv("FL_LEVEL") or "1"), tonumber(os.getenv("FL_DIFF") or "1"),
                        tonumber(os.getenv("FL_SEED") or ""))
    if os.getenv("FL_SANDBOX") then              -- dev: "size=3,resources=3,..." starts a Sandbox run
      local o = require("data.levels.sandbox").defaults()
      for k, v in os.getenv("FL_SANDBOX"):gmatch("(%w+)=(%d+)") do o[k] = tonumber(v) end
      run.sandbox, run.level, run.difficulty = o, 0, o.threat
    end
    if os.getenv("FL_TIPS") ~= "1" then run.tutorial = false end   -- dev runs skip Sprig unless asked
    S.startRun(app, run)
  else
    S.applySettings(app)                         -- back from Settings / input test
  end
end

-- Checks for the Goals panel (names used in the level file).
local function goalChecks()
  local d, w = S.drone, S.world
  return {
    flown = function(px) return S.flown >= px end,
    precision = function() return d.precision end,
    night = function() return DayNight.phase(S.daynight) == "night" or (S.daynight.nights or 0) >= 1 end,
    handMined = function(a) return ((S.factory.handMined or {})[a[1]] or 0) >= a[2] end,
    hasBuilding = function(type)
      if Factory.kitCount(S.factory, type) > 0 then return true end
      for _, e in pairs(S.factory.entities) do if Factory.kind(e) == type then return true end end
      return false
    end,
    regrown = function(k)                  -- Level 2: tiles of withered ground grown back
      local n = 0
      for _ in pairs(S.factory.regrow and S.factory.regrow.bloom or {}) do n = n + 1 end
      return n >= k
    end,
    coreWater = function() local n = Water.coreNet(S.factory); return n ~= nil and n.amount > 0 end,
    planted = function(k) return Farm.counts(S.factory).planted >= k end,
    harvested = function(k) return (S.factory.farm.harvested or 0) >= k end,
    working = function(type)
      for _, e in pairs(S.factory.entities) do if e.type == type and e.status == "working" then return true end end
      return false
    end,
    coreHas = function(a) return Factory.count(S.factory, a[1]) >= a[2] end,
    vp = function(n) return S.vp ~= nil and Victory.total(S.vp) >= n end,
    coreGot = function(item)               -- delivered to the Core by belt (not hand-mined)
      return ((S.factory.delivered or {})[item] or 0) > 0
    end,
    researchQueued = function()
      if #S.research.queue > 0 then return true end
      for id in pairs(S.research.done) do if not Research.def(id).known then return true end end
      return false
    end,
    researched = function(id) return Research.has(S.research, id) end,
    nearOre = function(name)
      local kind
      for i, n in ipairs(World.ORE_NAMES) do if n == name then kind = i end end
      local tx, ty = Drone.tileOf(d.x), Drone.tileOf(d.y)
      for y = ty - 2, ty + 2 do
        for x = tx - 2, tx + 2 do
          if World.ore(w, x, y) == kind then return true end
        end
      end
      return false
    end,
  }
end

local DIRS = Factory.DIRS

--- Pixel point at the middle of a machine's edge on `side` (0..3).
local function edgePoint(e, side)
  local hw, hh = e.w * 8, e.h * 8
  local cx, cy = e.x * 16 + hw, e.y * 16 + hh
  local d = DIRS[side + 1]
  return cx + d[1] * hw, cy + d[2] * hh
end

--- A on a ripe plant picks it: its seeds go to the Core (D65: A interacts; no Harvest tool).
function S.harvestAt(x, y)
  local t0 = Farm.tile(S.factory, x, y)
  local want = t0 and t0.crop and (Farm.CROPS[t0.crop.id] or Farm.CROPS.pip).seed
  if want and Factory.room(S.factory, want) <= 0 then          -- D112: the Core holds 100 of each
    Builder.say(S.builder, "The Core is full of " .. require("data.items")[want].name)
    return true
  end
  local seed, n = Farm.harvest(S.factory, x, y)
  if not seed then return false end
  Factory.addItem(S.factory, seed, n)
  Particles.fly(S.particles, seed, x * T + 4, y * T + 4, S.drone.x - 4, S.drone.y - 8, 0.35, 6)
  Builder.say(S.builder, ("+%d Pip Seeds"):format(n))
  S.app.ctx.sfxKey("place", 0.6)
  return true
end

--- Is there a ripe plant at (x, y)?
function S.ripeAt(x, y)
  local t = Farm.tile(S.factory, x, y)
  return t ~= nil and Farm.ripe(t.crop)
end

--- A with an empty hand: open a machine's panel, or start hand-mining ore.
function S.interact(tx, ty)
  local e = Factory.at(S.factory, tx, ty)
  if e and e.hp and e.hp < Enemies.maxHp(e) and not e.fallen then   -- hold A to repair
    S.repair = { e = e, tx = tx, ty = ty }
    return
  end
  if e and Machines.isMachine(e) then
    S.panel = MachinePanel.new(e, S.factory, S.level)
    return
  end
  if e and (Factory.def(e.type).pole or Factory.def(e.type).gen or Factory.def(e.type).store) then
    local net = require("src.sim.power").netOf(S.factory, e)   -- D89: this network's power
    if not net then
      Builder.say(S.builder, Factory.def(e.type).pole and "Nothing linked yet" or "Not linked: put a Power Pole near")
    else
      local s = ("Power %.1f made / %.1f used"):format(net.supply or 0, net.demand or 0)
      if (net.cap or 0) > 0 then s = s .. (" · stored %d%%"):format(math.floor(net.stored / net.cap * 100 + 0.5)) end
      Builder.say(S.builder, s)
    end
    return
  end
  if e and Factory.def(e.type).ruin then         -- D80: restore it in stages (D92: Landmarks too)
    e.found = true
    S.ruinPanel = RuinPanel.new(e, S.factory)
    return
  end
  if e and e.type == "chest" then                -- see what's inside, send it to the Core
    S.chest = ChestPanel.new(e, S.factory)
    return
  end
  if not e then
    local o = World.ore(S.world, tx, ty)
    if o > 0 and S.factory.minable[o] then
      S.mining = { tx = tx, ty = ty, t = 0, item = R.ORE_ITEM[o] }
    elseif o > 0 then
      Builder.say(S.builder, "Locked for now")
    end
  end
end

--- Hold A on a damaged building (empty hand) to patch it up.
function S.updateRepair(input, dt, tx, ty)
  local r = S.repair
  if not r then return end
  local e = r.e
  if not input:down("confirm") or Builder.handType(S.builder) or r.tx ~= tx or r.ty ~= ty
     or not S.factory.entities[e.id] then
    S.repair = nil
    return
  end
  e.hp = e.hp + REPAIR_RATE * dt
  if math.random() < 0.4 then
    Particles.stream(S.particles, S.drone.x + math.random(-3, 3), S.drone.y, e.x * 16 + e.w * 8 + math.random(-6, 6),
                     e.y * 16 + e.h * 8 + math.random(-6, 6))
  end
  if e.hp >= Enemies.maxHp(e) then
    e.hp = nil
    S.repair = nil
    Builder.say(S.builder, "Repaired")
    S.app.ctx.sfxBeat("kit", nil, nil, 0.5)
  end
end

--- Hold A on ore with an empty hand to mine it into the Core (the soft-lock backstop).
function S.updateMining(input, dt, tx, ty)
  local m = S.mining
  if not m then return end
  if not input:down("confirm") or Builder.handType(S.builder) or m.tx ~= tx or m.ty ~= ty then
    S.mining = nil
    return
  end
  if Factory.room(S.factory, m.item) <= 0 then     -- D112: the Core holds 100 of each
    S.mining = nil
    Builder.say(S.builder, "The Core is full of " .. require("data.items")[m.item].name)
    return
  end
  m.t = m.t + dt * (S.factory.tempo or 1)          -- D101: slower at night, with the music
  local cx, cy = tx * 16 + 8, ty * 16 + 8
  if math.random() < 0.5 then Particles.stream(S.particles, cx + math.random(-6, 6), cy + math.random(-6, 6), S.drone.x, S.drone.y) end
  local ctx = S.app.ctx
  local pop = false
  if m.at then                                    -- waiting for the beat the sound is queued on
    local now = ctx.musicBeat()
    pop = not now or now >= m.at - 0.05
  elseif ctx.musicBeat() then
    if m.t >= HANDMINE_READY then m.at = ctx.sfxOnBeat("mine", 0.8) end   -- the sound lands on the next beat...
  elseif m.t >= HANDMINE_TIME then                -- (no music: the plain timer)
    ctx.sfxOnBeat("mine", 0.8)
    pop = true
  end
  if pop then                                     -- ...and so does the ore
    m.t, m.at = 0, nil
    Factory.addItem(S.factory, m.item, 1)
    World.mine(S.world, m.tx, m.ty)                -- D112: hand-mining wears the tile too
    S.factory.handMined = S.factory.handMined or {}
    S.factory.handMined[m.item] = (S.factory.handMined[m.item] or 0) + 1
    Particles.fly(S.particles, m.item, cx - 4, cy - 4, S.drone.x - 4, S.drone.y - 8, 0.3, 6)
    Builder.say(S.builder, "+1 " .. require("data.items")[m.item].name)
  end
end

--- A kit is ready. Kits crafted one after another play a little melody: each
-- one the next note of a phrase built on the chord's root, fifth and octave (so it
-- fits every chord), and the last of a run ends on the full kit arpeggio.
local KIT_TUNE = { 0, 7, 12, 7, 12, 19, 12, 7 }
function S.kitNote(app)
  local tune = S.kitTune or { i = 0, last = -1e9 }
  S.kitTune = tune
  local running = S.t - tune.last < Factory.CRAFT_TIME * 2.5
  tune.i = running and tune.i + 1 or 1
  tune.last = S.t
  if #S.factory.queue == 0 then
    app.ctx.sfxOnBeat("kit", 0.7)                  -- a lone kit, or the end of a run: the arpeggio
    tune.i = 0
  else
    app.ctx.sfxOnBeat("note", 0.75, nil, KIT_TUNE[(tune.i - 1) % #KIT_TUNE + 1])
  end
end

--- Turn simulation events into particles (strong suction, D35).
function S.handleEvents(events)
  local ps = S.particles
  local ctx = S.app.ctx
  for _, ev in ipairs(events) do
    local e = ev.e
    if ev.kind == "regrow" then                    -- grass spreads over withered ground (Level 2)
      S.terrain:invalidate(ev.x, ev.y)
      S.blooms = S.blooms or {}
      S.blooms[#S.blooms + 1] = { x = ev.x, y = ev.y, t = 0 }
      ctx.sfx("pop", 0.55)
    elseif ev.kind == "salted" then
      Particles.puff(ps, ev.x * 16 + 8, ev.y * 16 + 8, 6)
      ctx.sfx("remove", 0.6)
    elseif ev.kind == "suck" then
      S.sucked[ev.e.type] = (S.sucked[ev.e.type] or 0) + 1
      local back = (e.rot + 2) % 4
      local ix, iy = edgePoint(e, back)
      Particles.fly(ps, ev.item, ev.x * 16 + 4, ev.y * 16 + 4, ix - 4, iy - 4, 0.22, 0)
      local d = DIRS[back + 1]
      Particles.glow(ps, ix, iy, d[1], d[2])
      e.lastSuck = S.t
      ctx.sfxBeat("suck", ix, iy, 0.5)
    elseif ev.kind == "spit" then
      local ox, oy = edgePoint(e, e.rot)
      Particles.puff(ps, ox, oy, 6)
      Particles.fly(ps, ev.item, ox - 4, oy - 4, ev.x * 16 + 4, ev.y * 16 + 4, 0.18, 3)
      ctx.sfxBeat("spit", ox, oy, 0.6)
    elseif ev.kind == "research" then
      S.onResearch(ev.tech)
    elseif ev.kind == "harvest" then              -- the Harvester picks a plant
      local hx, hy = edgePoint(e, (e.rot + 2) % 4)
      Particles.fly(ps, ev.item, ev.x * 16 + 4, ev.y * 16 + 2, hx - 4, hy - 4, 0.3, 4)
      ctx.sfxBeat("suck", hx, hy, 0.4)
    else
      S.threatEvent(ev)
    end
  end
end

--- Something the Blight did (src/sim/threats.lua events).
function S.threatEvent(ev)
  local ps, ctx, run = S.particles, S.app.ctx, S.run
  if ev.kind == "spread" or ev.kind == "decay" then
    S.terrain:invalidate(ev.x, ev.y)
    local cx, cy = S.world.core.x + 1, S.world.core.y + 1
    if not run.seen.creep and (ev.x - cx) ^ 2 + (ev.y - cy) ^ 2 < 24 * 24 then
      run.seen.creep = true
      S.say("Your smog makes the Blight creep", 3.5)
    end
  elseif ev.kind == "spawn" then
    S.eventTip("smoglings", S.lines("smoglings"))
  elseif ev.kind == "wave" and (ev.of or 1) > 1 then
    S.say(("Wave %d of %d!"):format(ev.n, ev.of), 2.5)
    ctx.sfx("nightfall", 0.6)
  elseif ev.kind == "withering" then
    if S.t - (S.witherWarnT or -99) > 20 then
      S.witherWarnT = S.t
      S.say("The Blight is withering your " .. Factory.def(ev.e.type).name, 3)
    end
  elseif ev.kind == "withered" then
    S.terrain:invalidate(ev.x, ev.y)
  elseif ev.kind == "eaten" then
    Particles.puff(ps, ev.x * 16 + 8, ev.y * 16 + 8, 6)
    if S.t - (S.eatWarnT or -99) > 20 then S.eatWarnT = S.t; S.say("Smoglings are eating your crops!", 2.5) end
  elseif ev.kind == "attack" then
    S.say("A Blight Heart sends Smoglings!", 3)
    ctx.sfx("error", 0.6)
  elseif ev.kind == "hit" then
    if ev.e.type == "core" and S.t - (S.coreWarnT or -99) > 12 then
      S.coreWarnT = S.t
      S.say("The Core is under attack!", 2.5)
    elseif ev.e.type ~= "core" and S.t - (S.biteWarnT or -99) > 20 then
      S.biteWarnT = S.t
      S.say("Smoglings are biting your " .. Factory.def(ev.e.type).name, 2.5)
    end
    ctx.sfxBeat("hit", ev.x, ev.y, 0.7)
  elseif ev.kind == "destroyed" then
    local e = ev.e
    if S.vp then Victory.onBuildingLost(S.vp) end
    Particles.puff(ps, e.x * 16 + e.w * 8, e.y * 16 + e.h * 8, 14)
    S.say("Lost: " .. Factory.def(e.type).name, 2.5)
    ctx.sfxBeat("remove", e.x * 16, e.y * 16, 0.9)
  elseif ev.kind == "killed" then
    Particles.puff(ps, ev.x, ev.y, 10, "smog")
    Particles.puff(ps, ev.x, ev.y, 6)
    ctx.sfxBeat("pop", ev.x, ev.y, 0.8)
  elseif ev.kind == "throw" then
    ctx.sfxBeat("throw", ev.x, ev.y, 0.6)
  elseif ev.kind == "pebble" then
    Particles.puff(ps, ev.x, ev.y, 3)
  elseif ev.kind == "laser" then
    ctx.sfx("laser", 0.6)
  elseif ev.kind == "corefall" then
    S.fall()
  end
end

--- The Core has fallen (D47): the level is lost; retry or reload the last autosave.
function S.fall()
  if S.fallen then return end
  local app, run = S.app, S.run
  app.ctx.sfx("nightfall", 1)
  local saved = app.ctx.fs and Run.load(app.ctx.fs)
  S.fallen = {
    t = 0,
    menu = Menu.new({
      { label = "Retry from the start", action = function()
          local fresh = Run.new(run.level, run.difficulty, run.seed, run.sandbox)
          S.fallen = nil
          Run.save(app.ctx.fs, fresh)
          S.startRun(app, fresh)
        end },
      { label = "Reload last autosave", enabled = function() return saved ~= nil end,
        action = function() S.fallen = nil; S.startRun(app, Run.load(app.ctx.fs)) end },
      { label = "Quit to title", action = function() S.world = nil; app:switch(require("src.app.states.title")) end },
    }),
  }
end

--- What a level script (Level 0) may ask about the game (src/game/script.lua).
function S.scriptAPI()
  if not S.G then
    -- looks the current run's factory up each time (a new run makes a new factory)
    local state = setmetatable({ flown = function() return S.flown end,
                                 usedFast = function() return S.run.usedFast == true end,
                                 fastFlown = function() return S.run.fastFlown or 0 end }, {
      __index = function(_, k)
        if k == "factory" then return S.factory elseif k == "sucked" then return S.sucked
        elseif k == "research" then return S.research end
      end })
    S.G = require("src.game.scriptapi").new(state)
  end
  return S.G
end

--- Run the level's script: its steps tick the Goals panel, its lines queue up
-- as dialogue, and the last step ends the tutorial.
function S.updateScript(dt)
  local sc = S.script
  local done, finished = Script.update(sc, S.scriptAPI(), dt)
  if done then Goals.complete(S.goals, done); S.app.ctx.sfx("research", 0.6) end
  if finished then S.scriptFinished = true end
  if not S.dialogue then
    local texts = Script.nextDialogue(sc, dt)
    if texts then
      S.dialogue = Dialogue.new(texts)
    elseif S.scriptFinished and not S.victory and not S.run.won then
      S.finishTutorial()
    end
  end
end

--- The tutorial is done: mark it on the level select and offer Level 1.
function S.finishTutorial()
  local app, run = S.app, S.run
  run.won = true
  Profile.award(app.ctx.profile, run.level, 1)
  app.ctx.saveProfile()
  S.save(app)
  app.ctx.sfx("victory", 1)
  S.victory = {
    t = 0, tutorial = true,
    menu = Menu.new({
      { label = "Play Level 1", action = function()
          local fresh = Run.new(1, Run.DEFAULT_DIFFICULTY)
          Run.save(app.ctx.fs, fresh)
          S.victory = nil
          S.startRun(app, fresh)
        end },
      { label = "Level select", action = function()
          Run.clear(app.ctx.fs); S.world = nil
          app:switch(require("src.app.states.levelselect"))
        end },
      { label = "Keep flying", action = function() S.victory = nil end },
    }),
  }
end

--- Where the script wants things (Level 0): ghost outlines, bobbing arrows, a belt path.
function S.drawMarkers()
  local step = S.script and not S.dialogue and Script.current(S.script)
  if not step or not step.markers then return end
  local t = S.t
  for _, m in ipairs(step.markers) do
    if m.kind == "ghost" then
      local placedHere = Factory.at(S.factory, m.x, m.y)
      if not placedHere then
        local pulse = 0.5 + 0.5 * math.sin(t * 4)
        BuildR.drawGhost(S.factory, { type = m.building, x = m.x, y = m.y, rot = m.rot, ok = true }, t)
        local mw, mh = Factory.dims(m.building, m.rot)
        love.graphics.setColor(C("sun", 3)[1], C("sun", 3)[2], C("sun", 3)[3], 0.4 + 0.5 * pulse)
        love.graphics.rectangle("line", m.x * T - 1.5, m.y * T - 1.5, mw * T + 3, mh * T + 3)
      end
    elseif m.kind == "point" then
      local bob = math.floor(math.sin(t * 5) * 2 + 0.5)
      local x, y = m.x * T + 8, m.y * T - 6 + bob
      love.graphics.setColor(C("ink", 0))
      love.graphics.polygon("fill", x - 5, y - 6, x + 5, y - 6, x, y + 1)
      love.graphics.setColor(C("sun", 3))
      love.graphics.polygon("fill", x - 3, y - 5, x + 3, y - 5, x, y - 1)
    elseif m.kind == "path" then
      for k, p in ipairs(m.tiles) do
        if not Factory.at(S.factory, p[1], p[2]) then
          local phase = (t * 3 - k * 0.35) % 1
          local a = 0.35 + 0.45 * (phase < 0.5 and 1 or 0)
          local cx, cy = p[1] * T + 8, p[2] * T + 8
          local d = DIRS[m.rot + 1]
          love.graphics.setColor(C("teal", 3)[1], C("teal", 3)[2], C("teal", 3)[3], a)
          love.graphics.rectangle("line", p[1] * T + 1.5, p[2] * T + 1.5, T - 3, T - 3)
          love.graphics.polygon("fill", cx + d[1] * 4, cy + d[2] * 4, cx - d[2] * 3 - d[1] * 2, cy + d[1] * 3 - d[2] * 2,
                                cx + d[2] * 3 - d[1] * 2, cy - d[1] * 3 - d[2] * 2)
        end
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- Victory Points (D79/D80) ------------------------------------------------------

--- Rows for the Goals panel and the full list: the ways to win and how far along.
function S.vpRows()
  local v, f = S.vp, S.factory
  local rows = {}
  for _, src in ipairs(v.cfg.sources or {}) do
    if src == "hold" and S.threats.mode <= 1 then goto continue end   -- no attacks on Relaxed
    local pts = v.pts[src] or 0
    local label, prog = Victory.NAMES[src], ""
    if src == "research" then
      prog = pts > 0 and ("Level " .. pts) or "Later"
    elseif src == "ruins" then
      local r, n = Ruins.count(f)
      prog = ("%d/%d"):format(r, n)
    elseif src == "clean" then
      prog = pts > 0 and "Done" or ("%d:%02d/5:00"):format(math.floor(v.clean / 60), math.floor(v.clean % 60))
    elseif src == "hold" then
      prog = pts > 0 and "Done" or (S.threats.mode <= 1 and "Not on Relaxed" or ("%d/%d"):format(v.streak, Victory.HOLD_NIGHTS))
    elseif src == "requests" then
      local got, r = Victory.requestProgress(v, f.delivered or {})
      if r then label = Factory.itemName(r.item); prog = ("%d/%d"):format(got, r.n)
      else prog = "All done" end
    elseif src == "greening" then
      local n = 0
      for _ in pairs(S.factory.regrow and S.factory.regrow.bloom or {}) do n = n + 1 end
      local nxt = Victory.nextGreening(v)
      prog = nxt and ("%d/%d"):format(n, nxt) or "Done"
    elseif src == "decor" then
      label = "Decorations"
      prog = pts > 0 and "Done" or ("%d/%d"):format(S.decorCount(), v.cfg.decorCount or 12)
    elseif src == "hearts" then
      prog = tostring(pts)
    elseif src == "cleanpower" then                -- D92
      prog = pts > 0 and "Done" or ("%d:%02d/5:00"):format(math.floor(v.cleanPower / 60), math.floor(v.cleanPower % 60))
    elseif src == "pollinators" then
      prog = pts > 0 and "Done" or ("%d/%d hives"):format(require("src.sim.bees").count(f), Victory.POLLINATED_HIVES)
    elseif src == "visitor" then
      prog = pts > 0 and "Found" or (v.visitor and "Somewhere..." or "Not yet")
    elseif src == "landmark" then                  -- D107: needed to win, no points
      local lm
      for _, e in ipairs(Ruins.list(f)) do if Ruins.isLandmark(e) then lm = e end end
      label = lm and Ruins.def(lm).name or label
      prog = v.landmarkDone and "Done" or (lm and lm.found and ("%d/3"):format(lm.stage or 0) or "Not found")
    end
    rows[#rows + 1] = { src = src, label = label, prog = prog, pts = pts }
    ::continue::
  end
  return rows
end

function S.decorCount() return require("src.game.decor").count(S.factory) end   -- D91: one rule everywhere

--- Points just earned: say so, and check for a new medal.
function S.vpGains(list)
  local any = false
  for _, g in pairs(list) do if g then any = true end end
  if any then                                     -- the best score per level, for the level select
    Profile.recordScore(S.app.ctx.profile, S.level.sandbox and "freeplay" or S.run.level, Victory.total(S.vp))
    S.app.ctx.saveProfile()
  end
  any = false
  for _, g in pairs(list) do
    if g then
      any = true
      S.say(("+%d Victory Point%s: %s"):format(g.n, g.n > 1 and "S" or "", g.why), 3.5)
      S.app.ctx.stinger("point", "research", 0.9)        -- D99
    end
  end
  if any then S.checkMedal() end
end

function S.checkMedal()
  local v = S.vp
  local m = Victory.medalFor(v)
  if m <= (v.medal or 0) then return end
  v.medal = m
  if not S.run.won then S.win(m)                   -- Bronze wins the level
  else
    Profile.award(S.app.ctx.profile, S.run.level, m)
    S.app.ctx.saveProfile()
    S.say(({ "Bronze", "Silver", "Gold" })[m] .. " medal!", 4)
    S.app.ctx.stinger("medal_" .. m, "victory", 0.8)
  end
end

--- A Rare Visitor (D92): once the land is lovely (decorations target, or 50 tiles
-- regrown), a golden butterfly comes and flutters about on grass 15-30 tiles from
-- the Core. No arrow: a trail of sparkles. Fly to it to find it.
S.VISITOR_FIND = 1.5    -- tiles
function S.updateVisitor(dt, regrown)
  local v = S.vp
  if os.getenv("FL_VISITOR") and not S.visitorDev then       -- dev: a Rare Visitor 3 tiles from Sprig
    S.visitorDev = true
    v.visitor = { x = S.drone.x / T + 3, y = S.drone.y / T - 1 }
  end
  if not v.visitor and Victory.visitorDue(v, S.decorCount(), regrown) then
    local w, c = S.world, S.world.core
    local seed = (S.run.seed or 1) * 31 + Victory.total(v)
    for k = 1, 60 do
      local a = (seed * 0.37 + k * 2.1) % (2 * math.pi)
      local d = 15 + (seed * 7 + k * 13) % 16
      local x, y = math.floor(c.x + 1.5 + math.cos(a) * d), math.floor(c.y + 1.5 + math.sin(a) * d)
      if World.inBounds(w, x, y) and World.tile(w, x, y) ~= World.WATER and not World.blight(w, x, y)
         and not World.withered(w, x, y) then
        v.visitor = { x = x + 0.5, y = y + 0.5 }
        S.say("Something golden is fluttering about out there...", 4)
        break
      end
    end
  end
  local vis = v.visitor
  if not vis then return end
  vis.t = (vis.t or 0) + dt                         -- a lazy loop around where it landed
  vis.dx, vis.dy = math.cos(vis.t * 0.7) * 1.5 + math.sin(vis.t * 1.9) * 0.4, math.sin(vis.t * 0.9) * 1.2
  local bx, by = vis.x + vis.dx, vis.y + vis.dy
  S.visitorT = (S.visitorT or 0) - dt
  if S.visitorT <= 0 then                           -- sparkles
    S.visitorT = 0.15
    Particles.puff(S.particles, bx * T, by * T, 1)
  end
  if math.sqrt((S.drone.x / T - bx) ^ 2 + (S.drone.y / T - by) ^ 2) <= S.VISITOR_FIND then
    S.vpGains({ Victory.onVisitor(v) })
    Particles.puff(S.particles, bx * T, by * T, 20)
    S.dialogue = Dialogue.new(S.lines("rare_visitor"))
  end
end

--- Draw the Rare Visitor (world space).
function S.drawVisitor()
  local vis = S.vp and S.vp.visitor
  if not vis then return end
  -- playtest #8: it was too small to see. Twice the size, a shadow below, a pulsing
  -- golden halo, and (S.lights) its own light at night.
  local x, y = math.floor((vis.x + (vis.dx or 0)) * T), math.floor((vis.y + (vis.dy or 0)) * T)
  local flap = math.floor(math.abs(math.sin(S.t * 10)) * 5 + 2)
  local pulse = 0.5 + 0.5 * math.sin(S.t * 4)
  local g, gl, dk = C("sun", 2), C("sun", 4), C("sun", 1)
  love.graphics.setColor(0, 0, 0, 0.25)                        -- its shadow on the ground
  love.graphics.ellipse("fill", x, y + 9, 4 + flap * 0.5, 1.5)
  love.graphics.setColor(gl[1], gl[2], gl[3], 0.18 + 0.17 * pulse)
  love.graphics.circle("fill", x, y - 1, 9 + pulse * 3)
  love.graphics.setColor(g[1], g[2], g[3], 0.35 + 0.2 * pulse)
  love.graphics.circle("fill", x, y - 1, 5 + pulse * 1.5)
  -- wings: an upper and a lower pair each side
  love.graphics.setColor(dk)
  love.graphics.rectangle("fill", x - flap - 2, y - 5, flap + 1, 6)
  love.graphics.rectangle("fill", x + 2, y - 5, flap + 1, 6)
  love.graphics.setColor(g)
  love.graphics.rectangle("fill", x - flap - 1, y - 4, flap, 4)
  love.graphics.rectangle("fill", x + 2, y - 4, flap, 4)
  love.graphics.rectangle("fill", x - math.max(1, flap - 2) - 1, y, math.max(1, flap - 2), 3)
  love.graphics.rectangle("fill", x + 2, y, math.max(1, flap - 2), 3)
  love.graphics.setColor(gl)
  love.graphics.rectangle("fill", x - flap - 1, y - 4, 2, 2); love.graphics.rectangle("fill", x + flap, y - 4, 2, 2)
  love.graphics.setColor(C("ink", 0))
  love.graphics.rectangle("fill", x, y - 5, 2, 8)
  love.graphics.setColor(1, 1, 1, 1)
end

S.RUIN_NOTICE = 6       -- tiles: Sprig notices a ruin this close
S.RUIN_ARROW = 14       -- tiles: a ruin's arrow shows only this close (playtest: no clutter)

function S.updateVictory(dt)
  local v, f = S.vp, S.factory
  -- ruins: noticing them, and stages finished
  local dx, dy = S.drone.x / T, S.drone.y / T
  for _, e in ipairs(Ruins.list(f)) do
    local cx, cy = e.x + e.w / 2, e.y + e.h / 2
    if not e.met and math.sqrt((cx - dx) ^ 2 + (cy - dy) ^ 2) <= S.RUIN_NOTICE and not S.dialogue then
      e.met, e.found = true, true
      local name = Ruins.def(e).name
      if Ruins.isLandmark(e) then                   -- D92: the level's big project
        S.dialogue = Dialogue.new(S.lines("landmark_found", { name = name }))
      elseif not S.run.seen.ruin then
        S.run.seen.ruin = true
        S.dialogue = Dialogue.new(S.lines("first_ruin"))
      else
        S.dialogue = Dialogue.new(S.lines("another_ruin", { name = name }))
      end
    end
  end
  local evs = f.ruinEvents
  f.ruinEvents = nil
  for _, ev in ipairs(evs or {}) do
    local d = Ruins.def(ev.e)
    if ev.kind == "made" then S.app.ctx.sfx("victory", 0.7)                 -- a Remedy made
    elseif Ruins.isLandmark(ev.e) then                                       -- D99: stingers
      S.app.ctx.stinger(ev.stage == Ruins.restoredAt(ev.e) and "landmark_final" or "landmark", "victory", 0.7)
    else S.app.ctx.stinger("ruin", "victory", 0.7) end
    Particles.puff(S.particles, (ev.e.x + 1.5) * T, (ev.e.y + 1.5) * T, 24)
    S.blooms = S.blooms or {}
    for oy = 0, ev.e.h - 1 do
      for ox = 0, ev.e.w - 1 do S.blooms[#S.blooms + 1] = { x = ev.e.x + ox, y = ev.e.y + oy, t = -0.1 * (ox + oy) } end
    end
    if ev.kind == "made" then
      S.say("A " .. Factory.itemName(ev.item) .. " is ready in the Core", 3)
      if not S.run.seen.remedy and S.run.tutorial then
        S.run.seen.remedy = true
        S.dialogue = Dialogue.new(S.lines("first_remedy"))
      end
    elseif Ruins.isLandmark(ev.e) and ev.stage == Ruins.restoredAt(ev.e) then   -- D92: a Landmark restored
      S.vpGains({ Victory.onLandmark(v) })
      S.checkMedal()           -- playtest #8: no points of its own, so check the medal here (5+ points already won)
      local lines = S.foundPage(ev.e.ruin)
      if #lines > 0 then S.dialogue = Dialogue.new(lines) end
      Builder.say(S.builder, d.name .. ": " .. (d.perk[ev.stage] or ""))
    elseif Ruins.isLandmark(ev.e) then
      S.say(d.stages[ev.stage].name .. ": " .. d.name, 3)
    elseif ev.stage == Ruins.RESTORED then
      S.applyResearch()                            -- (a restored Apothecary adds the Remedy tool)
      local r, n = Ruins.count(f)
      S.vpGains(Victory.onRuin(v, r, n))
      local lines = S.foundPage(ev.e.ruin)
      if d.gives and d.gives[2] and d.gives[2].power_pole and S.run.tutorial and not S.run.seen.power then
        S.run.seen.power = true                      -- D89: how power works (tips only)
        for _, l in ipairs(S.lines("water_wheel_gift")) do lines[#lines + 1] = l end
      end
      if #lines > 0 then S.dialogue = Dialogue.new(lines) end
      Builder.say(S.builder, "Restored: " .. d.perk[2])
    elseif ev.stage == 3 then
      S.say("Improved: " .. d.name, 3)
      Builder.say(S.builder, d.perk[3])
    else
      local DONE = { Clear = "Cleared", Rebuild = "Rebuilt", Improve = "Improved", Replant = "Replanted" }
      local st = d.stages[ev.stage].name
      S.say((DONE[st] or st) .. ": " .. d.name, 3)
    end
  end
  -- the rest
  local working = 0
  for _, e in pairs(f.entities) do if Machines.isMachine(e) and e.status == "working" then working = working + 1 end end
  local regrown = 0
  for _ in pairs(f.regrow and f.regrow.bloom or {}) do regrown = regrown + 1 end
  local electric = 0
  for _, e in pairs(f.entities) do
    if e.status == "working" and Factory.def(e.type).power then electric = electric + 1 end
  end
  local got, req, accepted = Victory.requestProgress(v, f.delivered or {})   -- D112: a full Core still takes
  f.reqWant = (accepted and req) and { [req.item] = req.n - got } or nil      -- an accepted Request's item
  S.vpGains({ Victory.tickClean(v, dt, working, f.smog), Victory.tickRequests(v, f.delivered or {}),
              Victory.tickDecor(v, S.decorCount()), Victory.tickGreening(v, regrown),
              Victory.tickCleanPower(v, dt, electric, f.coalBurned or 0),
              Victory.tickPollinators(v, require("src.sim.bees").count(f)) })
  S.updateVisitor(dt, regrown)
end

--- The level's Landmark's name (D107), for the Objectives panel.
function S.landmarkName()
  for _, e in ipairs(Ruins.list(S.factory)) do if Ruins.isLandmark(e) then return Ruins.def(e).name end end
  return "Landmark"
end

--- Objectives panel (D88): one line, "WIN THE LEVEL" and the points toward the
-- next medal (Bronze wins). The ways to earn points live in the pause menu's
-- VICTORY POINTS tab.
function S.drawVP(fonts, L)
  local v = S.vp
  local f = fonts.text
  local total = Victory.total(v)
  local nxt, which = Victory.nextTarget(v)
  local won = Victory.medalFor(v, total) >= 1
  local label = won and ({ "Bronze!", "Silver!", "Gold!" })[Victory.medalFor(v, total)] or "Win the level"
  if not won and Victory.needsLandmark(v) and nxt and total >= (v.cfg.target or { 5 })[1] then
    label = "Restore the " .. S.landmarkName()                 -- D107: the points are there; the Landmark isn't
  end
  if v.cfg.scoreOnly then label = "Victory Points" end   -- Freeplay: a score, no target (D93)
  local prog = nxt and ("%d/%d"):format(total, nxt) or tostring(total)
  if won and nxt then label = label .. " next: " .. ({ "Bronze", "Silver", "Gold" })[which] end
  local w = math.min(f:getWidth(label) + f:getWidth(prog) + 26, L.viewW - 4)
  local x, y, h = 2, 14, 12
  S.goalsRect = { x + w, y + h }
  U.strip(x, y, w, h, 0.6)
  U.rect(x + 3, y + 3, 6, 6, C("ink", 0))
  U.rect(x + 4, y + 4, 4, 4, won and C("leaf", 3) or C("cream", 1))
  if won then U.rect(x + 5, y + 5, 2, 2, C("leaf", 0)) end
  U.text(f, label, x + 12, y + 2, won and C("leaf", 4) or C("cream", 3))
  U.text(f, prog, x + w - 4 - f:getWidth(prog), y + 2, C("sun", 3))
end

--- D107: what the player menu's Victory tab shows (src/ui/victoryview.lua).
function S.victoryProvider()
  return {
    rows = function()
      local out = {}
      for _, r in ipairs(S.vpRows()) do if r.src ~= "requests" then out[#out + 1] = r end end
      return out
    end,
    score = function()
      local v = S.vp
      return Victory.total(v), v.cfg.target or { 5, 8, 11 }, Victory.needsLandmark(v), S.landmarkName()
    end,
    request = function()
      if not Victory.has(S.vp, "requests") then return false end
      local got, r, accepted = Victory.requestProgress(S.vp, S.factory.delivered or {})
      if not r then return nil end
      return { name = Factory.itemName(r.item), n = r.n, got = got, accepted = accepted }
    end,
    accept = function() Victory.acceptRequest(S.vp, S.factory.delivered or {}) end,
    help = function(src) return Victory.HELP[src] end,
  }
end

--- D107: the accepted Request's bar, top right (under the research bar).
function S.drawRequestBar(fonts, L, below)
  if not S.vp or not Victory.has(S.vp, "requests") then return 0 end
  local got, r, accepted = Victory.requestProgress(S.vp, S.factory.delivered or {})
  if not r or not accepted then return 0 end
  local w, h = 74, 18
  local x, y = L.viewW - w - 2, 14 + (below or 0)
  if S.goalsRect and S.goalsRect[1] > x - 2 then y = math.max(y, S.goalsRect[2] + 2 + (below or 0)) end
  U.rect(x - 1, y - 1, w + 2, h + 2, C("ink", 0))
  U.strip(x, y, w, h, 0.9)
  Icons.item(r.item, x + 1, y + 1)
  local bx, bw = x + 19, w - 22
  U.rect(bx, y + 11, bw, 4, C("ink", 0))
  U.rect(bx + 1, y + 12, math.floor((bw - 2) * math.min(1, got / r.n)), 2, C("sun", 3))
  love.graphics.setFont(fonts.mini)
  local s = ("%d/%d"):format(got, r.n)
  love.graphics.setColor(C("cream", 3))
  love.graphics.print(s, bx + bw - fonts.mini:getWidth(s), y + 3)
  return h + 2
end

--- The full list (pause menu → VICTORY POINTS): every way to win, with how it works.
function S.updateGoalsView(input, dt)
  local g = S.goalsView
  if input:pressed("cancel") or input:pressed("pause") or input:pressed("confirm") then S.goalsView = nil; return end
  local n = #S.vpRows()
  if Menu.repeating(g, input, "up", dt) then g.scroll = math.max(0, g.scroll - 1) end
  if Menu.repeating(g, input, "down", dt) then g.scroll = math.min(math.max(0, n - 1), g.scroll + 1) end
end

function S.drawGoalsView(fonts, L)
  local g, v = S.goalsView, S.vp
  local f = fonts.text
  local vw, vh = L.viewW, L.viewH
  local w, h = vw - 8, vh - 8
  local x, y = 4, 4
  U.window(x, y, w, h)
  local title = "Victory Points"
  U.rect(x + 8, y - 2, f:getWidth(title) + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 1, f:getWidth(title) + 8, 9, C("sun", 2))
  U.text(f, title, x + 13, y, C("ink", 0))
  local t = v.cfg.target or { 5, 8, 11 }
  U.text(f, ("%d points. Bronze %d, Silver %d, Gold %d"):format(Victory.total(v), t[1], t[2], t[3]), x + 8, y + 14, C("ink", 0))
  local rows = S.vpRows()
  local ry = y + 28
  local per = 34
  local fits = math.floor((h - 44) / per)
  g.scroll = math.min(g.scroll, math.max(0, #rows - fits))
  for i = g.scroll + 1, math.min(#rows, g.scroll + fits) do
    local r = rows[i]
    U.rect(x + 6, ry - 2, w - 12, per - 3, r.pts > 0 and C("leaf", 4) or C("cream", 1))
    U.text(f, r.label, x + 10, ry, C("ink", 0))
    U.text(f, r.prog, x + w - 10 - f:getWidth(r.prog), ry, C("ink", 1))
    local lines = Dialogue.wrap(f, Victory.HELP[r.src] or "", w - 24)
    for k = 1, math.min(2, #lines) do U.text(f, lines[k], x + 10, ry + k * 10, C("ink", 2)) end
    ry = ry + per
  end
  if g.scroll > 0 then U.text(f, "^", x + w - 12, y + 24, C("sun", 1)) end
  if g.scroll + fits < #rows then U.text(f, "v", x + w - 12, y + h - 12, C("sun", 1)) end
  U.text(f, "Up/down scroll  B close", x + 8, y + h - 12, C("leaf", 1))
end

--- Arrows to ruins, only when Sprig is near one that's off screen (no clutter).
function S.drawRuinArrows(fonts, L)
  local hw, hh = L.viewW / 2, L.viewH / 2
  for _, e in ipairs(Ruins.list(S.factory)) do
    if (e.stage or 0) < 3 then
      local cx, cy = (e.x + e.w / 2) * T, (e.y + e.h / 2) * T
      local dist = math.sqrt((cx - S.drone.x) ^ 2 + (cy - S.drone.y) ^ 2) / T
      local dx, dy = cx - S.camera.x, cy - S.camera.y
      if dist <= S.RUIN_ARROW and (math.abs(dx) > hw or math.abs(dy) > hh) then
        local my = dy < 0 and (hh - 34) or (hh - 38)
        local k = math.min((hw - 14) / math.max(1e-6, math.abs(dx)), my / math.max(1e-6, math.abs(dy)))
        local x, y = math.floor(hw + dx * k + 0.5), math.floor(hh + dy * k + 0.5)
        local a = math.atan2(dy, dx)
        for i, r in ipairs({ 8, 6 }) do
          love.graphics.setColor(i == 1 and C("ink", 0) or C("stone", 3))
          love.graphics.polygon("fill", x + math.cos(a) * r, y + math.sin(a) * r,
            x + math.cos(a + 2.5) * r, y + math.sin(a + 2.5) * r, x + math.cos(a - 2.5) * r, y + math.sin(a - 2.5) * r)
        end
        love.graphics.setColor(C("teal", 1))
        love.graphics.rectangle("fill", x - 1, y - 1, 3, 3)
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- D105: Sprig Drones lost in the Blight --------------------------------------------
-- A level's `map.corpses` puts each one on Blighted ground a few tiles from a Heart
-- (placed from the run's seed, so it's in the same place every time the run loads).
-- In view, Sprig wants to see it; on it, the Directive identifies it and its log is
-- recovered; back at the Core, she asks the Archivist, who dodges.
S.CORPSE_NOTICE, S.CORPSE_REACH, S.CORE_ASK = 7, 1.4, 5   -- tiles

function S.placeCorpses(level, run)
  local out = {}
  local specs = level.map and level.map.corpses
  local hearts = S.world and S.world.hearts or {}
  if not specs or #hearts == 0 then return out end
  local Rng = require("src.gen.rng")
  for i, c in ipairs(specs) do
    local h = hearts[(i - 1) % #hearts + 1]
    local rng = Rng.new((run.seed or 1) * 31 + i * 7)
    local px, py = h.x + c.distance[1], h.y
    for _ = 1, 80 do
      local a = rng:range(0, 2 * math.pi)
      local r = rng:range(c.distance[1], c.distance[2])
      local x, y = math.floor(h.x + math.cos(a) * r + 0.5), math.floor(h.y + math.sin(a) * r + 0.5)
      if World.inBounds(S.world, x, y) and World.blight(S.world, x, y) then px, py = x, y; break end
    end
    out[#out + 1] = { id = c.log, x = px, y = py }
  end
  return out
end

function S.updateCorpses()
  local run = S.run
  if not S.corpses or S.dialogue then return end
  local dx, dy = S.drone.x / T, S.drone.y / T
  for _, c in ipairs(S.corpses) do
    local d = math.sqrt((c.x + 0.5 - dx) ^ 2 + (c.y + 0.5 - dy) ^ 2)
    if not run.seen["corpse_found_" .. c.id] then
      if d <= S.CORPSE_REACH then
        run.seen["corpse_found_" .. c.id], run.seen["corpse_seen_" .. c.id] = true, true
        run.corpseAsk = c.id
        local log = require("data.journal").logs[c.id]
        if log then
          S.dialogue = Dialogue.new(log.lines)
          S.unlockStory("log_" .. c.id)
        end
        Profile.addLog(S.app.ctx.profile, c.id)
        S.app.ctx.saveProfile()
        return
      elseif d <= S.CORPSE_NOTICE and not run.seen["corpse_seen_" .. c.id] then
        run.seen["corpse_seen_" .. c.id] = true
        S.dialogue = Dialogue.new(S.lines("corpse_seen"))
        return
      end
    end
  end
  if run.corpseAsk then                                   -- back at the Core: ask the Archivist
    local core = S.world.core
    if math.sqrt((core.x + 1.5 - dx) ^ 2 + (core.y + 1.5 - dy) ^ 2) <= S.CORE_ASK then
      run.corpseAsk = nil
      S.dialogue = Dialogue.new(S.lines("corpse_ask"))
    end
  end
end

--- Draw the lost drones: Sprig's own shape, on its side, grey and grown over with Blight.
function S.corpseProps(left, top, right, bottom, out)
  for _, c in ipairs(S.corpses or {}) do
    local px, py = c.x * T + 8, c.y * T + 9
    if px + 16 > left and px - 16 < right and py + 16 > top and py - 16 < bottom then
      out[#out + 1] = { y = py + 4, draw = function()
        local ink, bl, bl2 = C("ink", 0), C("blight", 3), C("blight", 4)
        love.graphics.setColor(ink[1], ink[2], ink[3], 0.35)
        love.graphics.ellipse("fill", px, py + 4, 8, 3)
        love.graphics.setColor(0.42, 0.36, 0.48, 1)
        love.graphics.draw(S.img.drone, S.droneFrames[1], px, py, 1.3, 1, 1, 9, 9)
        love.graphics.setColor(bl[1], bl[2], bl[3], 0.85)              -- the Blight growing over it
        for _, o in ipairs({ { -5, -2, 3, 2 }, { -1, 1, 4, 2 }, { 3, -4, 2, 3 }, { -3, 3, 2, 1 }, { 4, 2, 2, 2 } }) do
          love.graphics.rectangle("fill", px + o[1], py + o[2], o[3], o[4])
        end
        love.graphics.setColor(bl2[1], bl2[2], bl2[3], 1)
        love.graphics.rectangle("fill", px - 2, py - 3, 1, 1); love.graphics.rectangle("fill", px + 3, py + 1, 1, 1)
        love.graphics.setColor(1, 1, 1, 1)
      end }
    end
  end
end

--- D103: the journal page a restored place gives in this level (data/journal.lua):
-- its scene's lines (a fresh list), and it goes into the Story Journal.
function S.foundPage(kind)
  local id, page = require("data.journal").pageFor(S.run.level, kind)
  local lines = {}
  if not page then return lines end
  for _, l in ipairs(page.lines) do lines[#lines + 1] = l end
  S.unlockStory("page_" .. id)
  return lines
end

--- D92: a story scene was seen: add it to the journal (kept in the profile).
function S.unlockStory(id)
  if Profile.unlockStory(S.app.ctx.profile, id) then
    S.app.ctx.saveProfile()
    S.say("New in the story journal", 2.5)
  end
end

--- D91: paint the building at (x, y) with a dye from the Core ("clean" scrubs it off).
S.DYE = { red = "red_dye", yellow = "yellow_dye", blue = "blue_dye" }
function S.paintAt(x, y, colour)
  local f = S.factory
  local e = Factory.at(f, x, y)
  if not e or e.type == "core" or Factory.def(e.type).ruin then return false, "Nothing to paint" end
  if colour == "clean" then
    if not e.paint then return false, "Not painted" end
    e.paint = nil
  else
    if e.paint == colour then return false end      -- (flying over the rest of a building)
    if not f.creative and not Factory.takeItem(f, S.DYE[colour], 1) then
      return false, "No " .. Factory.itemName(S.DYE[colour]) .. ": fabricate it from flowers"
    end
    e.paint = colour
  end
  f.version = f.version + 1
  return true
end

--- The Remedy (D86): A on a Blight Heart with the Remedy tool. Its patch heals into
-- grassland in a bloom; withered ground stays withered. One Victory Point a Heart.
function S.useRemedy(x, y)
  local f = S.factory
  if Factory.count(f, "remedy") < 1 then return false, "No Remedy" end
  local cured, tiles = Blight.cure(S.threats.blight, S.world, x, y)
  if not cured then return false, "Fly to a Heart" end
  Factory.takeItem(f, "remedy", 1)
  S.blooms = S.blooms or {}
  for k, t in ipairs(tiles) do
    S.terrain:invalidate(t[1], t[2])
    if k % 2 == 1 then S.blooms[#S.blooms + 1] = { x = t[1], y = t[2], t = -0.02 * k } end
  end
  Particles.puff(S.particles, x * T + 8, y * T + 8, 30)
  S.app.ctx.stinger("heart", "victory", 0.9)
  S.say(#cured > 1 and "Hearts killed." or "A Heart killed.", 3)    -- D104: no celebrating a death
  Profile.addHeartsKilled(S.app.ctx.profile, #cured)              -- remembered, for later in the story
  S.app.ctx.saveProfile()
  if S.vp then S.vpGains({ Victory.onHearts(S.vp, #cured) }) end
  f.version = f.version + 1
  return true
end

--- A tech finished: unlock it, tell the player, and maybe win the level.
function S.onResearch(id)
  local def = Research.def(id)
  S.applyResearch()
  S.app.ctx.sfx("research", 0.9)
  S.say("Research complete: " .. def.name, 3)
  if def.endless and S.vp then S.vpGains({ Victory.onEndless(S.vp) }) end   -- any level's Endless Research
  if def.victory and not S.run.won and not S.level.tutorial then S.win() end   -- (Level 0's script ends itself)
end

--- Victory researched (D37): award the medal and show the level-complete card.
function S.win(medal)
  local app, run = S.app, S.run
  medal = medal or run.difficulty                  -- D79: Victory Points give the medal
  local prev = Profile.medal(app.ctx.profile, run.level)
  Profile.award(app.ctx.profile, run.level, medal)
  app.ctx.saveProfile()
  run.won = true
  S.save(app)
  app.ctx.stinger("medal_" .. math.max(1, math.min(3, medal)), "victory", 1)
  local nextLv = Run.LEVELS[run.level + 1]
  S.victory = {
    t = 0,
    medal = medal,
    newMedal = medal > prev,
    nextName = nextLv and nextLv.name,
    nextReady = nextLv and nextLv.module ~= nil,
    menu = Menu.new({
      { label = "Level select", action = function()
          Run.clear(app.ctx.fs); S.world = nil
          app:switch(require("src.app.states.levelselect"))
        end },
      { label = "Keep building", action = function() S.victory = nil end },
    }),
  }
end

--- Continuous effects: suction streams into busy intakes, smog from burners.
function S.emitAmbient(dt)
  local ps = S.particles
  S.smogT = S.smogT - dt
  local puffSmog = S.smogT <= 0
  if puffSmog then S.smogT = 0.45 end
  local left, top = S.camera.x - 160, S.camera.y - 160
  for _, e in pairs(S.factory.entities) do
    local px, py = e.x * 16, e.y * 16
    if px > left and px < left + 320 and py > top and py < top + 320 then
      if e.lastSuck and S.t - e.lastSuck < 0.6 then
        local back = (e.rot + 2) % 4
        local ix, iy = edgePoint(e, back)
        local d = DIRS[back + 1]
        for _ = 1, 2 do                      -- strong: two streak pixels per frame
          local side = (math.random() - 0.5) * 22
          local sx = ix + d[1] * 14 + (d[2] ~= 0 and side or 0)
          local sy = iy + d[2] * 14 + (d[1] ~= 0 and side or 0)
          Particles.stream(ps, sx, sy, ix, iy)
        end
      end
      if puffSmog and e.status == "working" and Factory.def(e.type).smog then
        Particles.puff(ps, px + 6, py + 1, 1, "smog")    -- from the chimney corner
      end
    end
  end
end

local ERRORS = { ["None left"] = true, Water = true, Blighted = true, Occupied = true, ["Withered ground"] = true,
                 ["Needs ore"] = true, ["Needs research"] = true, ["Edge of map"] = true }

S.SMOG_NEAR, S.SMOG_FAR = 4, 16     -- tiles: the Smogling layer is loudest within NEAR, silent beyond FAR

--- The factory as an ensemble (D52): each layer's presence comes from the
-- nearest *working* building of its group (D99), by distance from the camera.
function S.musicMix()
  local cx, cy = S.camera.x / 16, S.camera.y / 16
  local nearest = {}
  for _, e in pairs(S.factory.entities) do
    local active
    local t = e.type
    if t == "core" or t == "statue" or t == "fountain" or t == "bench" then active = true
    elseif t == "conveyor" then active = #e.items > 0
    elseif t == "ruin" or t == "landmark" then active = Ruins.restored(e)          -- D99: the horn answers
    elseif t == "flower_bed" then active = e.recipe ~= nil and e.recipe ~= "none"    -- blooming
    elseif t == "beehive" then active = e.busy == true
    elseif t == "wind_turbine" then active = e.net ~= nil and (S.factory.wind or 1) > 0
    elseif t == "battery" then active = e.net ~= nil and (e.charge or 0) > 0
    else active = e.status == "working" end
    if active then
      local d = math.sqrt((e.x + e.w / 2 - cx) ^ 2 + (e.y + e.h / 2 - cy) ^ 2)
      if not nearest[e.type] or d < nearest[e.type] then nearest[e.type] = d end
    end
  end
  local mix = {}                     -- the beat carrier (no buildings) plays by default
  for _, L in ipairs(require("assets.music.music").layers) do
    local d
    for _, b in ipairs(L.buildings or {}) do
      if nearest[b] and (not d or nearest[b] < d) then d = nearest[b] end
    end
    if d then mix[L.id] = Music.presence(d) end
  end
  -- D99: the weather and the Smoglings have layers of their own
  if S.weather then
    local wet = Weather.wetness(S.weather)                 -- storm 1, rain 0.6
    mix.rain = math.min(1, wet / 0.6)
    mix.breeze = math.max(0, math.min(1, (Weather.wind(S.weather) - 1.1) / 0.5))
    if Weather.stormSoon(S.weather) or Weather.kind(S.weather) == "storm" then mix.storm = 1 end
    for _, id in ipairs({ "belt", "drill" }) do            -- in the rain the drums drop back
      if mix[id] then mix[id] = mix[id] * (1 - 0.5 * mix.rain) end
    end
  end
  local th = S.threats
  if th and th.enemies and #th.enemies.list > 0 then
    local best
    for _, c in ipairs(th.enemies.list) do
      local d = math.sqrt((c.x - S.camera.x) ^ 2 + (c.y - S.camera.y) ^ 2) / T
      if not best or d < best then best = d end
    end
    mix.smog = Music.presence(best, S.SMOG_NEAR, S.SMOG_FAR)
  end
  if os.getenv("FL_MUSICMIX") then                 -- dev: force layers on (recording the audio)
    for id, v in os.getenv("FL_MUSICMIX"):gmatch("(%w+)=([%d%.]+)") do mix[id] = tonumber(v) end
  end
  return mix
end

--- How far toward the minor version the music should be (D99), 0..1: Blighted
-- ground near the camera darkens it (fully minor over a big patch), a living Heart
-- nearby more, and a storm keeps it at least STORM_MINOR anywhere.
S.MINOR_RADIUS, S.MINOR_FULL, S.STORM_MINOR = 9, 60, 0.6
function S.musicMinor(dt)
  if os.getenv("FL_MUSICMINOR") then return tonumber(os.getenv("FL_MUSICMINOR")) end   -- dev
  S.minorT = (S.minorT or 0) - (dt or 0)
  if S.minorT > 0 and S.minorV then return S.minorV end
  S.minorT = 0.25                                   -- re-checked four times a second
  local w = S.factory.world
  local cx, cy = math.floor(S.camera.x / 16), math.floor(S.camera.y / 16)
  local R, n = S.MINOR_RADIUS, 0
  for y = cy - R, cy + R do
    for x = cx - R, cx + R do
      if World.inBounds(w, x, y) and World.blight(w, x, y) then n = n + 1 end
    end
  end
  local v = n / S.MINOR_FULL
  local th = S.threats
  for _, h in ipairs(th and th.blight and th.blight.hearts or {}) do
    if math.abs(h.x - cx) <= R + 2 and math.abs(h.y - cy) <= R + 2 then v = v + 0.3; break end
  end
  if S.weather and Weather.kind(S.weather) == "storm" then v = math.max(v, S.STORM_MINOR) end
  S.minorV = math.max(0, math.min(1, v))
  return S.minorV
end

--- `input` with one action hidden (the laser owns B while locked; a harvest tap owns A).
function S.masked(input, action)
  return {
    down = function(_, a) return a ~= action and input:down(a) end,
    pressed = function(_, a) return a ~= action and input:pressed(a) end,
    released = function(_, a) return a ~= action and input:released(a) end,
  }
end

function S.update(app, dt)
  local input = app.ctx.input
  S.slide.t = S.slide.t + dt                     -- menu slide-in clock
  if app.ctx.music then
    app.ctx.music.duck = (S.pause or S.menu or S.panel or S.chest or S.tuning.open) and 0.55
                         or (S.dialogue and 0.8)
                         or ((S.victory or S.fallen) and 0.7) or 1
  end
  app.ctx.camX, app.ctx.camY = S.camera.x, S.camera.y
  app.ctx.updateMusic(dt, S.musicMix(), DayNight.darkness(S.daynight), S.musicMinor(dt))
  S.factory.tempo = app.ctx.music and Music.tempo(app.ctx.music) or 1   -- D101: crafting and mining follow it
  S.savedFlash = math.max(0, (S.savedFlash or 0) - dt)
  if S.toast then
    S.toast.t = S.toast.t - dt
    if S.toast.t <= 0 then S.toast = nil end
  end
  if S.fallen then                               -- the Core fell: the card waits for a choice
    S.fallen.t = S.fallen.t + dt
    Particles.update(S.particles, dt)
    if S.fallen.t > 1.5 then S.fallen.menu:update(input, dt) end
    return
  end
  if S.victory then                              -- level complete: a short beat, then the card
    local v = S.victory
    v.t = v.t + dt
    Particles.update(S.particles, dt)
    if v.t > 1.0 and math.random() < 0.5 then     -- leaves drift up from the Core
      local w = S.world
      local cx, cy = (w.core.x + 1.5) * T, (w.core.y + 1.5) * T
      Particles.puff(S.particles, cx + math.random(-24, 24), cy + math.random(-16, 16), 1)
    end
    if v.t > 2.2 then v.menu:update(input, dt) end
    return
  end
  if S.dialogue then                             -- Sprig is talking: the game waits (D33)
    local d = S.dialogue
    if Dialogue.update(d, input, dt, app.ctx.fonts.text, Dialogue.textWidth(app.ctx.layout)) == "done"
       and S.dialogue == d then
      S.dialogue = nil                           -- (a choice may have opened a new one)
    end
    return
  end
  if S.pause or S.menu or S.panel or S.chest or S.ruinPanel then S.frameTap(input) end
  if S.pause then                                -- menus pause the game (D33)
    if input:pressed("cancel") or input:pressed("pause") then S.pause = nil; return end
    S.pause:update(input, dt)
    return
  end
  -- SELECT: a tap flips the BUILD/TOOLS hotbar; held, it's the debug modifier (D65)
  if input:pressed("select") then S.selUsed = false end
  if input:released("select") and S.selUsed == false then
    S.selUsed = nil
    if Builder.toggleBar(S.builder) then app.ctx.sfx("ui_move", 0.7) else app.ctx.sfx("error", 0.6) end
  end
  if input:down("select") then
    for _, a in ipairs({ "pause", "menu", "next", "prev", "fast", "rotate" }) do
      if input:pressed(a) then S.selUsed = true end    -- a combo, not a tap
    end
    if input:pressed("pause") then
      S.tuning.open = not S.tuning.open
      if not S.tuning.open then saveTuning(app) end
    end
    if input:pressed("menu") then app:switch(require("src.app.states.devtest"), S) end
    if input:pressed("next") then S.daynight.t = S.daynight.t + 30 end
    if input:pressed("prev") then S.daynight.t = math.max(0, S.daynight.t - 30) end
    if input:pressed("fast") then     -- SELECT+R2: a test Smogling
      Enemies.spawn(S.threats.enemies, "smogling", S.drone.x + 36, S.drone.y + 4)
    end
    return
  end
  if S.tuning.open then
    Tuning.update(S.tuning, input, dt)
    if not S.tuning.open then saveTuning(app) end
    return
  end
  if S.journal then                              -- D92: the story journal (pause menu)
    if require("src.ui.journal").update(S.journal, input, dt) == "close" then S.journal = nil end
    return
  end
  if S.goalsView then                            -- the full Victory Point list (pause menu)
    S.updateGoalsView(input, dt)
    return
  end
  if S.ruinPanel then                            -- ruin panel pauses the game (D33)
    if RuinPanel.update(S.ruinPanel, input, dt) == "close" then S.ruinPanel = nil end
    return
  end
  if S.chest then                                -- chest panel pauses the game (D33)
    if ChestPanel.update(S.chest, input, dt) == "close" or not S.factory.entities[S.chest.e.id] then S.chest = nil end
    return
  end
  if S.panel then                                -- machine panel pauses the game (D33)
    local r = MachinePanel.update(S.panel, input, dt)
    if r == "close" then S.assemblyTip(S.panel.e) end
    if r == "close" then S.panel = nil
    elseif r == "research" then S.panel = nil; S.openResearch() end
    return
  end
  if S.menu then                                 -- the player menu pauses the game (D33)
    local r = PlayerMenu.update(S.menu, input, dt)
    S.menuTab = S.menu.tab
    if r == "close" then S.menu = nil
    elseif type(r) == "table" and r.pick then Builder.setHand(S.builder, r.pick); S.menu = nil end
    return
  end
  if input:pressed("pause") then openPause(app); return end
  if input:pressed("menu") then S.openMenu(); return end

  S.t = S.t + dt
  S.run.playTime = (S.run.playTime or 0) + dt
  S.factory.dark = DayNight.darkness(S.daynight)   -- lamps light up when it's dark
  local dn = (not S.level.alwaysDay) and DayNight.update(S.daynight, dt)   -- Sandbox: Always day
  if S.weather then S.updateWeather(dt) end
  if S.factory.creative then
    S.topUpT = S.topUpT - dt
    if S.topUpT <= 0 then S.topUpT = 0.5; S.topUp(); Builder.syncBar(S.builder, S.factory) end
  end
  if S.vp and dn == "nightfall" then Victory.onNightfall(S.vp) end
  if S.vp and dn == "daybreak" and S.threats.mode > 1 then S.vpGains({ Victory.onDaybreak(S.vp) }) end
  if dn == "nightfall" then
    app.ctx.sfx("nightfall", 0.9)
    local n, size, waves = Threats.nightfall(S.threats, S.daynight.nights)
    if n > 0 then
      if (waves or 1) > 1 then S.say(("Night %d: %d waves of Smoglings are coming"):format(S.daynight.nights, waves), 3.5)
      else S.say(("Night %d: %d Smoglings are coming"):format(S.daynight.nights, n), 3.5) end
    end
  elseif dn == "daybreak" then app.ctx.sfx("daybreak", 0.9) end
  S.sfxT.suck, S.sfxT.spit = S.sfxT.suck - dt, S.sfxT.spit - dt
  local ix, iy = input:dpad()
  local d = S.drone
  -- R2 toggles fast flight (D65)
  if input:pressed("fast") then
    S.fast = not S.fast
    if S.fast then S.run.usedFast = true end       -- (the tutorial's fast-flight step)
    app.ctx.sfx("ui_move", 0.6)
  end
  -- L2 toggles the precision cursor (playtest #2: a toggle, not a hold)
  if input:pressed("precision") then
    S.precise = not S.precise
    app.ctx.sfx("ui_move", 0.6)
  end
  Drone.update(d, dt, ix, iy, S.fast, S.precise)
  local moved = math.sqrt((d.x - S.lastX) ^ 2 + (d.y - S.lastY) ^ 2)
  S.flown = S.flown + moved
  if S.fast then S.run.fastFlown = (S.run.fastFlown or 0) + moved end   -- (the tutorial's fast-flight step)
  S.lastX, S.lastY = d.x, d.y
  local L = app.ctx.layout
  Camera.update(S.camera, dt, d.x, d.y, d.vx, d.vy, d.params.maxSpeed, L.viewW, L.viewH)
  local rate = 8 + Drone.speed(d) / d.params.maxSpeed * 8 + (d.boosting and 8 or 0)
  S.prop = S.prop + dt * rate
  -- Sprig leans into horizontal flight (tilts left flying left, right flying right)
  local want = math.max(-1, math.min(1, d.vx / d.params.maxSpeed)) * S.LEAN
  S.lean = (S.lean or 0) + (want - (S.lean or 0)) * math.min(1, dt * 10)
  -- building: the target is the tile under the drone, or the precision cursor
  local tx, ty = Drone.targetTile(d)
  local prevMsg = S.builder.msg
  -- the laser takes B while it's locked on (D30, D63)
  local laserEvents = {}
  local hadLock = S.laser.target ~= nil
  local laserOwns = Laser.update(S.laser, S.threats.enemies, input, dt, d.x, d.y, d.precision, tx, ty, laserEvents)
  S.handleEvents(laserEvents)
  if S.laser.target and not hadLock then
    app.ctx.sfx("ui_move", 0.8)
    if not S.run.seen.laser then S.run.seen.laser = true; S.say("Locked on: B fires your laser", 3.5) end
  end
  -- A harvests (D65): an empty hand picks ripe plants as you hold A and fly; with a
  -- building in hand, a tap on a ripe plant picks it instead of trying to build there.
  -- (A tool in hand harvests through toolAct.)
  local bin = laserOwns and S.masked(input, "cancel") or input
  if not Builder.handTool(S.builder) and S.ripeAt(tx, ty) then
    if not Builder.holding(S.builder) and input:down("confirm") then S.harvestAt(tx, ty)
    elseif input:pressed("confirm") then S.harvestAt(tx, ty); bin = S.masked(bin, "confirm") end
  end
  Builder.syncBar(S.builder, S.factory)          -- the bar fills and empties itself
  S.clearDecor()                                   -- trees make way for buildings
  local ev = Builder.update(S.builder, S.factory, bin, dt, tx, ty, ix ~= 0 or iy ~= 0)
  if ev.placed > 0 then app.ctx.sfxKey(input:pressed("confirm") and "place" or "paint", 0.8) end
  if ev.removed > 0 then app.ctx.sfxKey("remove", 0.8) end
  if ev.rotated then app.ctx.sfxKey("rotate", 0.7) end
  if S.builder.msg ~= prevMsg and ERRORS[S.builder.msg or ""] then app.ctx.sfx("error", 0.7) end
  if ev.interact then S.interact(tx, ty) end
  S.updateMining(input, dt, tx, ty)
  S.updateRepair(input, dt, tx, ty)
  for _, e in pairs(S.factory.entities) do
    if e.hitT then e.hitT = e.hitT - dt; if e.hitT <= 0 then e.hitT = nil end end
  end
  -- hand-crafting keeps time with the music: a queue starting from idle is shifted
  -- so each kit finishes on a beat (CRAFT_TIME is one beat)
  local fq = S.factory.queue
  if #fq > 0 and not S.craftSynced then
    local b = app.ctx.musicBeat()
    if b and S.factory.craftT == 0 then
      S.factory.craftT = ((b % app.ctx.BEAT) / app.ctx.BEAT) * Factory.CRAFT_TIME
    end
    S.craftSynced = true
  elseif #fq == 0 then
    S.craftSynced = false
  end
  -- the factory runs in fixed steps
  local events, kits = Sim.advance(S.factory, dt)
  for _, kit in ipairs(kits) do
    Builder.say(S.builder, "Crafted: " .. Factory.def(kit).name)
    S.kitNote(app)
  end
  S.handleEvents(events)
  S.emitAmbient(dt)
  Particles.update(S.particles, dt)
  if S.blooms then                                 -- regrowth animations (Level 2)
    local keep = {}
    for _, b in ipairs(S.blooms) do b.t = b.t + dt; if b.t < 1.4 then keep[#keep + 1] = b end end
    S.blooms = keep
  end
  Bugs.update(S.bugs, S.factory, dt, S.camera.x, S.camera.y, DayNight.darkness(S.daynight))
  if S.script then S.updateScript(dt); Goals.tick(S.goals, dt) else Goals.update(S.goals, dt, goalChecks()) end
  if S.vp then S.updateVictory(dt) end
  S.updateCorpses()
  S.updateTips(dt)
  S.updateCoalTip(dt)
  S.saveTimer = S.saveTimer - dt
  if S.saveTimer <= 0 then S.saveTimer = AUTOSAVE_EVERY; S.save(app) end
end

--- Build-range marker (D29). `dim` darkens everything outside (precision mode);
-- otherwise just the faint dashed ring shown while you hold a building.
local function drawRange(d, dim)
  local cx, cy = Drone.tileCenter(Drone.tileOf(d.x)), Drone.tileCenter(Drone.tileOf(d.y))
  if d.rangeRect then                            -- Settings -> Build range -> Screen
    local hw, hh = (d.rangeRect[1] + 0.5) * T, (d.rangeRect[2] + 0.5) * T
    U.rect(cx - hw, cy - hh, hw * 2, 1, C("teal", 3)); U.rect(cx - hw, cy + hh - 1, hw * 2, 1, C("teal", 3))
    U.rect(cx - hw, cy - hh, 1, hh * 2, C("teal", 3)); U.rect(cx + hw - 1, cy - hh, 1, hh * 2, C("teal", 3))
    return
  end
  local r = d.params.buildRange * T + T / 2
  if dim then
    love.graphics.stencil(function() love.graphics.circle("fill", cx, cy, r, 64) end, "replace", 1)
    love.graphics.setStencilTest("equal", 0)
    local n = C("night", 1)
    love.graphics.setColor(n[1], n[2], n[3], 0.45)
    love.graphics.rectangle("fill", cx - 2000, cy - 2000, 4000, 4000)
    love.graphics.setStencilTest()
  end
  for a = 0, 359, 3 do
    if math.floor(a / 9) % 2 == 0 then
      local x = math.floor(cx + math.cos(math.rad(a)) * r)
      local y = math.floor(cy + math.sin(math.rad(a)) * r)
      U.rect(x + 1, y + 1, 1, 1, C("ink", 0))
      U.rect(x, y, 1, 1, C("teal", 3))
    end
  end
end

S.CORE_ARROW = 32       -- tiles from the Core before the arrow home shows

--- Far from home (more than CORE_ARROW tiles): a gold arrow at the screen edge
-- points back to the Core, with the distance in tiles (like the Smogling arrows).
function S.drawCoreArrow(fonts, L)
  local core = S.world.core
  local cx, cy = (core.x + 1.5) * T, (core.y + 1.5) * T
  local d = S.drone
  local tiles = math.sqrt((d.x - cx) ^ 2 + (d.y - cy) ^ 2) / T
  if tiles <= S.CORE_ARROW then return end
  local hw, hh = L.viewW / 2, L.viewH / 2
  local dx, dy = cx - S.camera.x, cy - S.camera.y
  if math.abs(dx) <= hw and math.abs(dy) <= hh then return end   -- the Core is on screen
  -- keep clear of the top bar and FAST tag, and of the hotbar at the bottom
  local my = dy < 0 and (hh - 34) or (hh - 38)
  local k = math.min((hw - 14) / math.max(1e-6, math.abs(dx)), my / math.max(1e-6, math.abs(dy)))
  local x, y = math.floor(hw + dx * k + 0.5), math.floor(hh + dy * k + 0.5)
  local a = math.atan2(dy, dx)
  local pulse = 1 + 0.12 * math.sin(S.t * 4)
  local function tri(r, col)
    love.graphics.setColor(col)
    love.graphics.polygon("fill", x + math.cos(a) * r, y + math.sin(a) * r,
      x + math.cos(a + 2.5) * r, y + math.sin(a + 2.5) * r, x + math.cos(a - 2.5) * r, y + math.sin(a - 2.5) * r)
  end
  tri(9 * pulse, C("ink", 0))
  tri(7 * pulse, C("sun", 2))
  tri(4 * pulse, C("cream", 3))
  -- the distance, on the inner side of the arrow
  local label = tostring(math.floor(tiles + 0.5))
  local f = fonts.mini or fonts.text
  local lw = f:getWidth(label)
  local tx = math.floor(x - math.cos(a) * 14 - lw / 2 + 0.5)
  local ty = math.floor(y - math.sin(a) * 12 - 3 + 0.5)
  tx = math.max(2, math.min(L.viewW - lw - 2, tx))
  love.graphics.setFont(f)
  love.graphics.setColor(C("ink", 0))
  love.graphics.print(label, tx + 1, ty + 1)
  love.graphics.setColor(C("sun", 3))
  love.graphics.print(label, tx, ty)
  love.graphics.setColor(1, 1, 1, 1)
end

--- Gold: is a night wave about to come? (Hearts pulse faster.)
function S.waveSoon()
  if S.threats.mode < Blight.WAVES then return false end
  local name = DayNight.phase(S.daynight)
  return name == "dusk" or (name == "day" and DayNight.untilNight(S.daynight) < 30)
end

--- Trees, bushes and buildings, y-sorted so things lower on screen overlap.
local function drawProps(view, L)
  local left, top = view.left - 48, view.top - 48
  local right, bottom = view.left + L.viewW + 48, view.top + L.viewH + 64
  local ink = C("ink", 0)
  local list = {}
  local C0, gw = S.PROP_CELL * T, S.propGW
  for cy = math.max(0, math.floor((top - 48) / C0)), math.floor((bottom + 48) / C0) do
    for cx = math.max(0, math.floor((left - 48) / C0)), math.min(gw - 1, math.floor((right + 48) / C0)) do
      for _, p in ipairs(S.propGrid[cy * gw + cx] or {}) do
        if not p.gone and p.x < right and p.x + 48 > left and p.py < bottom and p.py + 48 > top then list[#list + 1] = p end
      end
    end
  end
  BuildR.props(S.factory, S.t, left, top, right, bottom, list)
  ThreatsR.props(S.threats, S.t, left, top, right, bottom, list, S.waveSoon())
  S.corpseProps(left, top, right, bottom, list)
  table.sort(list, function(a, b) return a.y < b.y end)
  for _, p in ipairs(list) do
    if p.draw then
      p.draw()
    else
      local sx = p.kind == "tree" and 3 or 1
      love.graphics.setColor(ink[1], ink[2], ink[3], 0.35)
      love.graphics.draw(S.atlas, p.quad, p.x + sx, p.py + 2)
      -- trees and bushes the Blight has reached wither (GDD §6)
      if World.blight(S.world, math.floor((p.x + (p.kind == "tree" and 9 or 0)) / T), math.floor(p.y / T) - 1) then
        love.graphics.setColor(0.72, 0.56, 0.78, 1)
      else
        love.graphics.setColor(1, 1, 1, 1)
      end
      -- a gentle breeze (playtest #6): the canopy sways, the trunk stays put
      local gust = 0.5 + 0.5 * (S.factory.wind or 1)                  -- D90: the wind bends them more
      Fx.drawSwaying(S.atlas, p.quad, p.x, p.py, S.t, p.x * 0.071 + p.py * 0.053, (p.kind == "tree" and 4 or 2) * gust)
    end
  end
end

--- Bottom HUD: held building tag, hotbar with kit counts, craft queue, messages.
local TOOL_LABEL = { till = "Till", water = "Water", fertilize = "Fertilize", salt = "Salt", remedy = "Remedy on a Heart" }
-- D91: the Plant and Paint tools show (and use) what Y picked
local SEED_ITEM = { pip = "pip_seed", sprout = "sprout_seed", grass = "grass_seed" }
local SEED_NAME = { pip = "Pip Seed", sprout = "Sprout Seed", grass = "Grass Seed" }

local function toolIcon(tool, x, y, alpha)
  local c = Builder.toolChoice(S.builder, tool)
  if tool == "plant" and c then tool = "plant_" .. c
  elseif tool == "paint" and c then tool = "paint_" .. c end
  Icons.tool(tool, x, y, alpha)
end

--- The item a tool uses up (nil if none): seeds, Minerals, Salt, Remedies, dye.
local function toolItem(tool)
  local c = Builder.toolChoice(S.builder, tool)
  if tool == "plant" then return SEED_ITEM[c or "pip"] end
  if tool == "paint" then return S.DYE[c or "red"] end
  return ({ fertilize = "minerals", salt = "salt", remedy = "remedy" })[tool]
end

--- A small labelled tag (BUILD / TOOLS tabs, the held tag).
local function tag(txt, label, x, y, fill, ink)
  local tw = txt:getWidth(label)
  U.rect(x, y, tw + 8, 11, C("ink", 0))
  U.rect(x + 1, y + 1, tw + 6, 9, fill)
  U.text(txt, label, x + 4, y + 2, ink or C("ink", 0))
  return tw + 8
end

local function drawHotbar(fonts, L)
  local b, f = S.builder, S.factory
  local txt, mini = fonts.text, fonts.mini
  local n, sw = 8, 18
  local total = n * (sw + 1) - 1
  local x0, y0 = math.floor((L.viewW - total) / 2), L.viewH - sw - 3
  local tools = b.bar == "tools"
  U.strip(x0 - 14, y0 - 2, total + 28, sw + 4, 0.6)
  for i = 1, n do
    local x = x0 + (i - 1) * (sw + 1)
    local on, sel
    if tools then sel = i == b.toolSel; on = sel and b.toolArmed
    else sel = i == b.sel; on = sel and b.armed end
    local y = y0 - (on and 2 or 0)
    U.rect(x, y, sw, sw, on and C("sun", 2) or C("ink", 0))
    U.rect(x + 1, y + 1, sw - 2, sw - 2, on and C("cream", 3) or C("cream", 1))
    if tools then
      local tool = b.toolbar[i]
      if tool and b.opts.tools[tool] then
        toolIcon(tool, x + 3, y + 3)
        if toolItem(tool) then                       -- how many are left to use
          local s = tostring(Factory.count(f, toolItem(tool)))
          love.graphics.setFont(mini)
          love.graphics.setColor(C("ink", 0)); love.graphics.print(s, x + sw - 2 - mini:getWidth(s), y + sw - 6)
          love.graphics.setColor(P.white); love.graphics.print(s, x + sw - 3 - mini:getWidth(s), y + sw - 7)
        end
      end
    else
      local type = b.hotbar[i]
      -- (an empty slot stays blank, even while it's kept for a building: playtest)
      if type then
        local img, q = BuildR.quad(BuildR.iconName(type))
        local _, _, qw = q:getViewport()
        local sc = qw > 16 and 0.5 or 1          -- 2x2 sprites shown at half size
        local k = Factory.kitCount(f, type)
        love.graphics.setColor(1, 1, 1, k > 0 and 1 or 0.45)
        love.graphics.draw(img, q, x + 1, y + 1, 0, sc, sc)
        love.graphics.setFont(mini)
        local s = tostring(k)
        love.graphics.setColor(C("ink", 0))
        love.graphics.print(s, x + sw - 2 - mini:getWidth(s), y + sw - 6)
        love.graphics.setColor(k > 0 and P.white or C("red", 2))
        love.graphics.print(s, x + sw - 3 - mini:getWidth(s), y + sw - 7)
      end
    end
    if sel and not on then U.rect(x, y + sw, sw, 1, C("sun", 2)) end
  end
  U.text(txt, "L", x0 - 10, y0 + 5, C("sun", 3), C("ink", 0))
  U.text(txt, "R", x0 + total + 5, y0 + 5, C("sun", 3), C("ink", 0))
  -- BUILD | TOOLS tabs, once there are tools (D63 mock-up A; Select flips them, D65)
  local tabsEnd = x0 - 2
  if #Builder.toolsAvailable(b) > 0 then
    local tx = x0
    tx = tx + tag(txt, "Build", tx, y0 - 15, tools and C("cream", 0) or C("sun", 3)) + 1
    tabsEnd = tx + tag(txt, "Tools", tx, y0 - 15, tools and C("leaf", 4) or C("cream", 0))
  end
  -- held tag (right side; a row higher if it would run into the tabs)
  local label, fill, ink = nil, C("cream", 3), nil
  local type, tool = Builder.handType(b), Builder.handTool(b)
  if type then label = ("%s x%d"):format(Factory.def(type).name, Factory.kitCount(f, type))
  elseif tool == "remedy" then label = ("Remedy x%d: A on a Heart"):format(Factory.count(f, "remedy"))
  elseif tool == "plant" then
    local c = Builder.toolChoice(b, "plant") or "pip"
    label = SEED_NAME[c] .. (#(Builder.toolChoices(b, "plant") or {}) > 1 and " (Y: seed)" or "") .. ": hold A + fly"
  elseif tool == "paint" then
    local c = Builder.toolChoice(b, "paint") or "red"
    label = (c == "clean" and "Scrub paint" or (c:gsub("^%l", string.upper) .. " x" .. Factory.count(f, S.DYE[c]))) .. " (Y: colour)"
  elseif tool then label = TOOL_LABEL[tool] .. ": hold A + fly"
  end
  local tagRow = y0 - 15
  if label then
    local lx = x0 + total - txt:getWidth(label) - 8
    if lx < tabsEnd + 2 then tagRow = y0 - 28 end
    tag(txt, label, lx, tagRow, fill, ink)
  end
  -- hand-craft queue (D44)
  if #f.queue > 0 then
    local qx, qy = x0 + total - 40, tagRow - 13
    U.rect(qx, qy, 40, 11, C("ink", 0))
    U.rect(qx + 1, qy + 1, 38, 9, C("cream", 1))
    local p = f.craftT / Factory.CRAFT_TIME
    U.rect(qx + 2, qy + 8, math.floor(36 * p), 1, C("leaf", 2))
    U.text(txt, "Craft " .. #f.queue, qx + 3, qy + 1, C("ink", 0))
  end
  -- message toast
  if b.msg then
    local mw = txt:getWidth(b.msg)
    local mx, my = math.floor((L.viewW - mw) / 2), y0 - 48
    U.strip(mx - 4, my - 2, mw + 8, 11, 0.75)
    U.text(txt, b.msg, mx, my, C("sun", 3))
  end
end

--- Top-left: the Core's key items (iron ore, iron plate, coal, stone).
local function drawCoreItems(fonts)
  local x = 3
  for _, id in ipairs({ "iron_ore", "iron_plate", "coal", "stone" }) do
    Icons.item(id, x, 2)
    love.graphics.setFont(fonts.mini)
    local n = Factory.count(S.factory, id)
    local s = tostring(n)
    love.graphics.setColor(C("ink", 0)); love.graphics.print(s, x + 11, 5)
    love.graphics.setColor(n >= Factory.CAP and C("leaf", 4) or C("cream", 3)); love.graphics.print(s, x + 10, 4)   -- (full: D112)
    x = x + 14 + fonts.mini:getWidth(s) + 4
  end
end

local function fmtTime(s)
  s = math.max(0, math.floor(s))
  return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

--- D90: the weather moves on; tell the player when it matters.
function S.updateWeather(dt)
  local ev = Weather.update(S.weather, S.factory, dt)
  local blightOn = S.threats.mode >= Blight.CREEPING
  if ev == "storm_soon" then
    S.say(blightOn and "A storm is coming. The Blight loves storms." or "A storm is coming.", 3)
  elseif ev == "storm" then
    S.say(blightOn and "Storm: the Blight grows twice as fast" or "Storm", 3)
    S.app.ctx.sfx("nightfall", 0.5)
  elseif ev == "rain" then
    S.say("Rain: farms are watered", 2.5)
  end
  if Weather.kind(S.weather) == "storm" then        -- lightning, now and then
    S.flashT = (S.flashT or 6) - dt
    if S.flashT <= 0 then S.flashT = 6 + (S.t * 7.31) % 9; S.flash = 0.35 end
  end
  if S.flash then S.flash = S.flash - dt; if S.flash <= 0 then S.flash = nil end end
end

--- D90: rain streaks, a darker sky in storms, lightning. Screen space, under the HUD.
function S.drawWeather(L)
  local w = S.weather
  if not w then return end
  local wet = Weather.wetness(w)
  if wet > 0 then
    local ink = C("ink", 1)
    love.graphics.setColor(ink[1], ink[2], ink[3], 0.38 * wet * wet)   -- storms much darker than rain
    love.graphics.rectangle("fill", 0, 0, L.viewW, L.viewH)
    local storm = Weather.kind(w) == "storm"
    local n = math.floor((storm and 110 or 60) * wet)          -- D107: gentler rain (it looked like a torrent)
    local fall = storm and 190 or 110
    local slant = 2 + Weather.wind(w) * 2
    local cx, cy = S.camera.x or 0, S.camera.y or 0
    local col = C("cream", 3)
    love.graphics.setColor(col[1], col[2], col[3], 0.7)
    love.graphics.setLineWidth(1)
    for i = 1, n do
      local sx = (i * 97.3 + S.t * 15 * slant - cx * 0.5) % (L.viewW + 20) - 10
      local sy = (i * 53.7 + S.t * fall - cy * 0.5) % (L.viewH + 20) - 10
      love.graphics.line(sx, sy, sx - slant * 0.6, sy + (storm and 8 or 5))
    end
  end
  if S.flash then
    love.graphics.setColor(1, 1, 1, math.min(0.6, S.flash * 2))
    love.graphics.rectangle("fill", 0, 0, L.viewW, L.viewH)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- a tiny weather icon by the clock (D90)
local function drawWeatherIcon(x, y)
  local w = S.weather
  if not w then return end
  local k = Weather.kind(w)
  local soon = Weather.stormSoon(w)
  if soon and math.floor(S.t * 3) % 2 == 0 then k = "storm" end
  local cl, dk = C("cream", 3), C("stone", 1)
  if k == "clear" then return end
  if k == "breezy" then
    U.rect(x, y + 1, 6, 1, cl); U.rect(x + 2, y + 3, 7, 1, cl); U.rect(x, y + 5, 5, 1, cl)
    return
  end
  local cloud = k == "storm" and dk or cl
  U.rect(x + 1, y + 1, 6, 3, cloud); U.rect(x + 2, y, 3, 1, cloud); U.rect(x, y + 2, 8, 2, cloud)
  if k == "rain" then
    U.rect(x + 1, y + 5, 1, 2, C("water", 3)); U.rect(x + 4, y + 5, 1, 2, C("water", 3)); U.rect(x + 7, y + 5, 1, 1, C("water", 3))
  else
    U.rect(x + 4, y + 4, 2, 1, C("sun", 3)); U.rect(x + 3, y + 5, 2, 1, C("sun", 3)); U.rect(x + 4, y + 6, 1, 1, C("sun", 3))
  end
end

local function drawClock(fonts, L)
  local dn = S.daynight
  local name, p = DayNight.phase(dn)
  local label
  local diff = S.threats.mode
  if name == "night" and diff >= Blight.WAVES and S.threats.wave > 0 then
    label = ("Wave %d  %s"):format(S.threats.wave, fmtTime(dn.cfg.night * (1 - p)))
  elseif name == "night" then
    label = "Night " .. fmtTime(dn.cfg.night * (1 - p))
  elseif name == "day" and S.level.alwaysDay then
    label = "Always day"
  elseif name == "day" then
    label = "Night in " .. fmtTime(DayNight.untilNight(dn))
  else
    label = (name:gsub("^%l", string.upper))
  end
  local x = L.viewW - 3 - fonts.text:getWidth(label)
  U.text(fonts.text, label, x, 3, name == "night" and C("teal", 3) or C("sun", 3))
  -- Silver/Gold: how close the Blight is to sending Smoglings (its anger)
  if diff >= Blight.CREEPING then
    local k = Blight.anger(S.threats.blight)
    local mx = x - 36
    U.rect(mx, 4, 22, 5, C("ink", 0))
    U.rect(mx + 1, 5, math.floor(20 * k), 3, k > 0.8 and C("blight", 4) or C("blight", 3))
    U.rect(mx - 4, 5, 3, 3, C("blight", 2))
  end
  drawWeatherIcon(x - (diff >= Blight.CREEPING and 52 or 22), 2)
  -- tiny sun / moon icon
  local ix, iy = x - 10, 3
  if name == "night" or name == "dusk" then
    U.rect(ix + 1, iy, 4, 7, C("cream", 3)); U.rect(ix, iy + 1, 1, 5, C("cream", 3))
    U.rect(ix + 3, iy + 1, 3, 5, C("ink", 0))
  else
    U.rect(ix + 1, iy + 1, 5, 5, C("sun", 2)); U.rect(ix + 2, iy, 3, 7, C("sun", 2)); U.rect(ix, iy + 2, 7, 3, C("sun", 2))
    U.rect(ix + 2, iy + 2, 2, 2, C("sun", 4))
  end
end

--- Top-right, under the clock: what's being researched and how far along.
-- Returns the height it used (0 when nothing is queued).
function S.drawResearchBar(fonts, L)
  local cur = Research.current(S.research)
  if not cur then return 0 end
  local def = Research.def(cur)
  local w, h = 74, 18
  local x, y = L.viewW - w - 2, 14
  if S.goalsRect and S.goalsRect[1] > x - 2 then y = S.goalsRect[2] + 2 end   -- under a wide Goals panel
  U.rect(x - 1, y - 1, w + 2, h + 2, C("ink", 0))
  U.strip(x, y, w, h, 0.9)
  ResearchUI.icon(cur, x + 1, y + 1)
  local frac = Research.fraction(S.research, cur)
  local bx, bw = x + 19, w - 22
  U.rect(bx, y + 11, bw, 4, C("ink", 0))
  U.rect(bx + 1, y + 12, math.floor((bw - 2) * frac), 2, C("leaf", 3))
  love.graphics.setFont(fonts.mini)
  local s = ("%d/%d"):format(S.research.progress[cur] or 0, Research.cost(S.research, cur))
  love.graphics.setColor(C("cream", 3))
  love.graphics.print(s, bx + bw - fonts.mini:getWidth(s), y + 3)
  if #S.research.queue > 1 then
    love.graphics.setColor(C("sun", 3))
    love.graphics.print("+" .. (#S.research.queue - 1), bx, y + 3)
  end
  return h + 2
end

-- Menus sit inside a margin (Settings → Menu margin, playtest #2) and slide up
-- from the bottom when they open.
local SLIDE_TIME = 0.2

--- The margin in view pixels, and the layout a menu inside it sees.
function S.menuFrame(L)
  local pct = (S.app and S.app.ctx.settings.menuMargin or 8) / 100
  local m = math.floor(math.min(L.viewW, L.viewH) * pct + 0.5)
  return m, { viewW = L.viewW - 2 * m, viewH = L.viewH - 2 * m }
end

--- Dim the game, then draw `fn(innerLayout)` inside the margin, sliding up as it opens.
function S.drawFramed(L, open, fn)
  local sl = S.slide
  if sl.obj ~= open then sl.obj, sl.t = open, 0 end
  local p = math.min(1, sl.t / SLIDE_TIME)
  local e = 1 - (1 - p) ^ 3                       -- ease out
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.5 * e)
  love.graphics.rectangle("fill", 0, 0, L.viewW, L.viewH)
  local m, IL = S.menuFrame(L)
  love.graphics.push()
  love.graphics.translate(m, m + math.floor((1 - e) * (L.viewH - m)))
  fn(IL)
  love.graphics.pop()
end

--- Taps arrive in screen pixels; menus think inside their margin.
function S.frameTap(input)
  if input.tap and S.app then
    local m = S.menuFrame(S.app.ctx.layout)
    input.tap = { x = input.tap.x - m, y = input.tap.y - m }
  end
end

--- Regrowth (Level 2): each tile the grass reaches greens from its centre, little
-- flowers pop up with a bounce, and a few petals drift off.
local BLOOM_COLS = { { "bloom", 2 }, { "sun", 3 }, { "cream", 3 }, { "bloom", 1 } }
function S.drawBlooms()
  for _, b in ipairs(S.blooms or {}) do
    local cx, cy = b.x * T + 8, b.y * T + 8
    local p = math.min(1, math.max(0, b.t) / 0.5)
    local g = C("leaf", 3)                         -- a soft green ring growing from the centre
    love.graphics.setColor(g[1], g[2], g[3], b.t >= 0 and (1 - p) * 0.8 or 0)   -- (waits while t < 0)
    love.graphics.circle("line", cx, cy, 2 + p * 9)
    local fade = b.t > 1.0 and (1.4 - b.t) / 0.4 or 1
    for k = 0, 2 do                                -- three flowers popping up with a bounce
      local tk = b.t - k * 0.12
      if tk > 0 then
        local sc = tk < 0.25 and (tk / 0.25) * 1.4 or (tk < 0.4 and 1.4 - (tk - 0.25) / 0.15 * 0.4 or 1)
        local fx = cx + ((b.x * 7 + k * 5) % 11) - 5
        local fy = cy + ((b.y * 5 + k * 7) % 9) - 4 - (tk < 0.25 and (0.25 - tk) * 12 or 0)
        local pick = BLOOM_COLS[(b.x + b.y + k) % #BLOOM_COLS + 1]
        local col = C(pick[1], pick[2])
        love.graphics.setColor(col[1], col[2], col[3], fade)
        local r = math.max(1, math.floor(1.5 * sc + 0.5))
        love.graphics.rectangle("fill", math.floor(fx - r / 2), math.floor(fy - r / 2), r, r)
        love.graphics.setColor(1, 1, 0.8, fade)
        love.graphics.rectangle("fill", math.floor(fx), math.floor(fy), 1, 1)
      end
    end
    for k = 0, 3 do                                -- petals drifting up and away
      local tk = b.t - 0.2
      if tk > 0 then
        local ang = k * 1.6 + b.x
        local px = cx + math.cos(ang) * (3 + tk * 10)
        local py = cy - 2 - tk * 9 + math.sin(tk * 6 + k) * 1.5
        local col = C("bloom", 2)
        love.graphics.setColor(col[1], col[2], col[3], math.max(0, 1 - tk))
        love.graphics.rectangle("fill", math.floor(px), math.floor(py), 1, 1)
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

--- R2 fast flight is on: a small tag top-left (D65).
--- Goals panel (back by request, D79): the next few goals under the top bar;
-- finished ones tick and fade. Toggle: pause menu or Settings.
function S.drawGoals(fonts, L)
  S.goalsRect = nil
  local list = Goals.visible(S.goals)
  if #list == 0 then return end
  local f = fonts.text
  local w = 0
  for _, g in ipairs(list) do w = math.max(w, f:getWidth(g.def.text)) end
  w = math.min(w + 16, L.viewW - 4)
  local x, y = 2, 14
  S.goalsRect = { x + w, y + #list * 10 + 3 }
  U.strip(x, y, w, #list * 10 + 3, 0.55)
  for i, g in ipairs(list) do
    local ry = y + 2 + (i - 1) * 10
    U.rect(x + 3, ry + 1, 6, 6, C("ink", 0))
    U.rect(x + 4, ry + 2, 4, 4, g.done and C("leaf", 3) or C("cream", 1))
    if g.done then U.rect(x + 5, ry + 3, 2, 2, C("leaf", 0)) end
    U.text(f, g.def.text, x + 12, ry, g.done and C("leaf", 4) or C("cream", 3))
  end
end

local function drawFast(fonts)
  local f = fonts.text
  local x = 2
  local ty = S.goalsRect and (S.goalsRect[2] + 2) or 14   -- under the Goals panel
  local function tag(t, col)
    U.rect(x, ty, f:getWidth(t) + 8, 11, C("ink", 0))
    U.rect(x + 1, ty + 1, f:getWidth(t) + 6, 9, col)
    U.text(f, t, x + 4, ty + 2, C("ink", 0))
    x = x + f:getWidth(t) + 10
  end
  if S.fast then tag(">> Fast", C("sun", 2)) end
  if S.precise then tag("+ precision", C("teal", 3)) end   -- L2 toggle
end

function S.drawPause(fonts, L)
  local vw, vh = L.viewW, L.viewH
  local mw, mh = 140, S.pause:height() + 10
  local mx, my = math.floor((vw - mw) / 2), math.floor((vh - mh) / 2)
  U.window(mx, my, mw, mh)
  local title = "Paused"
  local tw = fonts.text:getWidth(title)
  U.rect(mx + 8, my - 6, tw + 10, 11, C("ink", 0))
  U.rect(mx + 9, my - 5, tw + 8, 9, C("leaf", 2))
  U.text(fonts.text, title, mx + 13, my - 4, P.white, C("ink", 0))
  S.pause:draw(fonts, mx + 2, my + 7, mw - 4)
end

local function fmtClock(s)
  s = math.floor(s or 0)
  local h, m = math.floor(s / 3600), math.floor(s / 60) % 60
  if h > 0 then return ("%d:%02d:%02d"):format(h, m, s % 60) end
  return ("%d:%02d"):format(m, s % 60)
end

--- The failure card (D47).
function S.drawFallen(fonts, L)
  local v = S.fallen
  local vw, vh = L.viewW, L.viewH
  local f = fonts.text
  local n = C("blight", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.55 * math.min(1, v.t / 1.2))
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  if v.t < 1.2 then return end
  local w, h = math.min(196, vw - 16), 92
  local x, y = math.floor((vw - w) / 2), math.floor((vh - h) / 2)
  U.window(x, y, w, h)
  local title = "The Core has fallen"
  local tw = f:getWidth(title)
  U.rect(x + 8, y - 6, tw + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, tw + 8, 9, C("blight", 2))
  U.text(f, title, x + 13, y - 4, P.white, C("ink", 0))
  U.text(f, "The Blight took the Seed Vault.", x + 8, y + 10, C("ink", 0))
  U.text(f, "The level is lost.", x + 8, y + 20, C("ink", 2))
  if v.t > 1.5 then v.menu:draw(fonts, x + 2, y + h - 38, w - 4) end
end

--- The level-complete card (after Victory).
function S.drawVictory(fonts, L)
  local v = S.victory
  local vw, vh = L.viewW, L.viewH
  local f = fonts.text
  local k = math.min(1, v.t / 1.5)
  local n = C("ink", 0)
  love.graphics.setColor(n[1], n[2], n[3], 0.45 * k)
  love.graphics.rectangle("fill", 0, 0, vw, vh)
  if v.t < 1.2 then return end
  local w, h = math.min(196, vw - 16), 150
  local x, y = math.floor((vw - w) / 2), math.floor((vh - h) / 2)
  U.window(x, y, w, h)
  local title = v.tutorial and "Tutorial complete" or "Level complete"
  local tw = f:getWidth(title)
  U.rect(x + 8, y - 6, tw + 10, 11, C("ink", 0))
  U.rect(x + 9, y - 5, tw + 8, 9, C("sun", 2))
  U.text(f, title, x + 13, y - 4, C("ink", 0))
  if v.tutorial then
    U.text(f, "Level 0: Wake Up", x + 8, y + 9, C("ink", 0))
    local lines = { "You can fly, mine, craft,", "place machines and paint", "belts. That's a factory!",
                    "", "Time  " .. fmtClock(S.run.playTime) }
    for i, l in ipairs(lines) do U.text(f, l, x + 8, y + 24 + (i - 1) * 11, C("ink", i == 5 and 2 or 1)) end
    if v.t > 2.2 then v.menu:draw(fonts, x + 2, y + h - 40, w - 4) end
    return
  end
  local info = Run.LEVELS[S.run.level]
  U.text(f, ("Level %d: %s"):format(S.run.level, info.name), x + 8, y + 9, C("ink", 0))
  -- medal
  local LS = require("src.app.states.levelselect")
  if LS.medalImage then
    local img, q = LS.medalImage(v.medal)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, q, x + 8, y + 22, 0, 2, 2)
  end
  U.text(f, ({ "Bronze", "Silver", "Gold" })[v.medal] .. " medal", x + 36, y + 24, C("ink", 0))
  U.text(f, v.newMedal and "New!" or "Already earned", x + 36, y + 34, v.newMedal and C("leaf", 1) or C("ink", 2))
  -- stats
  local seeds = 0
  for id in pairs(S.research.done) do seeds = seeds + Research.def(id).cost end
  local sy = y + 54
  U.text(f, "Time", x + 8, sy, C("ink", 2)); U.text(f, fmtClock(S.run.playTime), x + 70, sy, C("ink", 0))
  U.text(f, "Nights", x + 8, sy + 10, C("ink", 2)); U.text(f, tostring(S.daynight.nights or 0), x + 70, sy + 10, C("ink", 0))
  if S.vp then                                     -- D79: the score, and the next medal
    local nxt = Victory.nextTarget(S.vp)
    U.text(f, "Points", x + 8, sy + 20, C("ink", 2))
    U.text(f, Victory.total(S.vp) .. (nxt and ("  (next medal at " .. nxt .. ")") or ""), x + 70, sy + 20, C("ink", 0))
  else
    U.text(f, "Seeds", x + 8, sy + 20, C("ink", 2)); U.text(f, tostring(seeds), x + 70, sy + 20, C("ink", 0))
  end
  if v.nextName then
    U.text(f, (v.nextReady and "Unlocked: " or "Next: ") .. v.nextName, x + 8, sy + 33, C("leaf", 1))
    if not v.nextReady then U.text(f, "(Coming soon)", x + 8, sy + 43, C("ink", 2)) end
  end
  if v.t > 2.2 then v.menu:draw(fonts, x + 2, y + h - 26, w - 4) end
end

function S.draw(app)
  local view, fonts, L = app.ctx.view, app.ctx.fonts, app.ctx.layout
  local d = S.drone
  view:setCamera(S.camera.x, S.camera.y)

  view:beginWorld()
  S.terrain:draw(view.left - 1, view.top - 1, L.viewW + 2, L.viewH + 2)
  require("src.render.glints").draw(S.world, view.left, view.top, view.left + L.viewW, view.top + L.viewH, S.t)
  S.terrain:prefetch(view.left, view.top, L.viewW, L.viewH)   -- bake the next chunks a little at a time
  Fx.drawWater(S.t, view.left - 1, view.top - 1, L.viewW + 2, L.viewH + 2)
  local vl, vt, vr, vb = view.left - 16, view.top - 16, view.left + L.viewW + 16, view.top + L.viewH + 16
  BuildR.drawFarm(S.factory, vl, vt, vr, vb)
  S.drawBlooms()
  BuildR.drawFlat(S.factory, S.t, vl, vt, vr, vb)
  BuildR.drawItems(S.factory, vl, vt, vr, vb)
  drawProps(view, L)
  BuildR.drawWires(S.factory, view.left - 32, view.top - 32, view.left + L.viewW + 32, view.top + L.viewH + 32)   -- D89
  S.drawVisitor()                                  -- D92
  ThreatsR.drawShots(S.threats)
  ThreatsR.drawSmog(S.threats.smog, vl, vt, vr, vb)
  ThreatsR.drawHealth(S.factory, vl, vt, vr, vb)
  ThreatsR.drawLaser(S.laser, d, S.t)
  Particles.draw(S.particles, function(id, x, y, sc)
    if sc < 1 then x, y = x + 2, y + 2 end
    Icons.item(id, math.floor(x), math.floor(y), sc)
  end)
  Bugs.draw(S.bugs)
  BuildR.drawBadges(S.factory, S.t, vl, vt, vr, vb)
  S.drawMarkers()
  local tx, ty = Drone.targetTile(d)
  if not S.menu and not S.pause then
    local g = Builder.ghost(S.builder, S.factory, tx, ty)
    BuildR.drawGhost(S.factory, g, S.t)
    if g and (g.type == "burner_drill" or g.type == "electric_drill") then   -- how fast it would mine here (D69)
      local gd = require("data.buildings")[g.type]
      local _, rate = Machines.drillRate(S.factory, g.x, g.y, gd.size, gd.h)
      local s = math.floor(rate * 100 + 0.5) .. "%"
      local mini = S.app.ctx.fonts.mini
      local px, py = g.x * T + 16 - math.floor(mini:getWidth(s) / 2), g.y * T + 33
      U.rect(px - 2, py - 1, mini:getWidth(s) + 4, 7, C("ink", 0))
      love.graphics.setFont(mini)
      love.graphics.setColor(rate >= 1 and C("leaf", 4) or (rate > 0 and C("sun", 3) or C("red", 2)))
      love.graphics.print(s, px, py)
    end
    if g and g.type == "pebble_thrower" then       -- its reach, as a dotted ring
      local cx, cy, r = g.x * T + T, g.y * T + T, Enemies.TURRET.range
      for a = 0, 359, 4 do
        if math.floor(a / 8) % 2 == 0 then
          U.rect(math.floor(cx + math.cos(math.rad(a)) * r), math.floor(cy + math.sin(math.rad(a)) * r), 1, 1, C("sun", 3))
        end
      end
    end
  end
  if d.precision then drawRange(d, true) elseif Builder.handType(S.builder) then drawRange(d, false) end
  -- while B is held to remove, a thin red outline shows what goes (no prompt, D65)
  if S.builder.erase and not S.laser.target then
    local e = Factory.at(S.factory, tx, ty)
    if e and e.type ~= "core" then
      love.graphics.setColor(C("red", 2))
      love.graphics.rectangle("line", e.x * T + 0.5, e.y * T + 0.5, e.w * T - 1, e.h * T - 1)
    end
  end
  local pulse = (math.floor(S.t * 4) % 2 == 0) and P.white or C("cream", 2)
  U.brackets(tx * T, ty * T, d.precision and C("sun", 3) or pulse)
  view:endWorld()

  -- night lighting: ambient multiply + warm light pools
  local amb = DayNight.ambient(S.daynight)
  local dark = DayNight.darkness(S.daynight)
  local w = S.world
  local warm, cool = C("sun", 3), C("cream", 3)
  local lights = {
    { (w.core.x + 1.5) * T, (w.core.y + 1.5) * T, 46, warm[1], warm[2], warm[3] },
    { d.x, d.y + 4, 20, cool[1] * 0.8, cool[2] * 0.8, cool[3] * 0.8 },
  }
  for _, e in pairs(S.factory.entities) do        -- working furnaces and lamps glow at night
    if e.type == "stone_furnace" and e.status == "working" then
      lights[#lights + 1] = { e.x * 16 + 16, e.y * 16 + 20, 26, warm[1], warm[2] * 0.8, warm[3] * 0.6 }
    elseif e.type == "lamp" and e.status == "working" then
      lights[#lights + 1] = { e.x * 16 + 8, e.y * 16 + 4, Factory.def("lamp").light, warm[1], warm[2] * 0.95, warm[3] * 0.8 }
    end
  end
  for _, e in ipairs(Ruins.list(S.factory)) do    -- D92: the awakened World Tree glows
    if e.ruin == "world_tree" and (e.stage or 0) >= 3 then
      lights[#lights + 1] = { (e.x + 2) * T, (e.y + 1) * T, 70, warm[1], warm[2], warm[3] * 0.8 }
    end
  end
  Bugs.lights(S.bugs, lights)
  local vis = S.vp and S.vp.visitor                    -- the Rare Visitor glows at night (playtest #8)
  if vis then
    local g = C("sun", 3)
    lights[#lights + 1] = { (vis.x + (vis.dx or 0)) * T, (vis.y + (vis.dy or 0)) * T, 40, g[1], g[2], g[3] }
  end
  for _, h in ipairs(S.threats.blight.hearts) do        -- (cured Hearts are gone, D86)
    local m = C("blight", 4)
    lights[#lights + 1] = { (h.x + 0.5) * T, (h.y + 0.5) * T, 28, m[1] * 0.7, m[2] * 0.7, m[3] * 0.7 }
  end
  S.lighting:apply(view, amb, dark, lights)

  -- Sprig: smooth screen-space mover, lit by its own little light at night
  local tint = { amb[1] + (1 - amb[1]) * 0.7, amb[2] + (1 - amb[2]) * 0.7, amb[3] + (1 - amb[3]) * 0.7, 1 }
  Bugs.drawGlow(S.bugs, view)
  view:mover(S.img.shadow, nil, d.x - 5.5, d.y + 5)
  local bob = math.sin(S.t * 2 * math.pi * 1.1)
  view:mover(S.img.drone, S.droneFrames[(math.floor(S.prop) % 2) + 1], d.x - 9, d.y - 14 + bob, tint,
             S.lean or 0, 9, 9)

  view:beginHud()
  S.drawWeather(L)
  U.strip(0, 0, L.viewW, 12)
  drawCoreItems(fonts)
  drawClock(fonts, L)
  local menuOpen = S.pause or S.tuning.open or S.menu or S.panel or S.chest or S.victory or S.fallen or S.dialogue
    or S.ruinPanel or S.goalsView or S.journal
  if not menuOpen then
    S.drawCoreArrow(fonts, L)
    S.drawRuinArrows(fonts, L)
    ThreatsR.drawArrows(S.threats, S.camera.x, S.camera.y, L.viewW, L.viewH, S.t)
  end
  local rbH = 0
  local noHud = os.getenv("FL_NOHUD") == "1"       -- dev: clean frames for mockups
  S.goalsRect = nil
  if app.ctx.settings.goals and not menuOpen and not noHud then
    if S.vp then S.drawVP(fonts, L) else S.drawGoals(fonts, L) end
  end
  if not menuOpen and not noHud then
    rbH = S.drawResearchBar(fonts, L)
    rbH = rbH + S.drawRequestBar(fonts, L, rbH)
    drawHotbar(fonts, L); drawFast(fonts)
  end
  if S.tuning.open then
    Tuning.draw(S.tuning, fonts, L.viewW)
  elseif S.pause then
    S.drawFramed(L, S.pause, function(IL) S.drawPause(fonts, IL) end)
  elseif S.menu then
    S.drawFramed(L, S.menu, function(IL) PlayerMenu.draw(S.menu, fonts, IL) end)
  elseif S.panel then
    S.drawFramed(L, S.panel, function(IL) MachinePanel.draw(S.panel, S.factory, fonts, IL) end)
  elseif S.chest then
    S.drawFramed(L, S.chest, function(IL) ChestPanel.draw(S.chest, fonts, IL) end)
  elseif S.ruinPanel then
    S.drawFramed(L, S.ruinPanel, function(IL) RuinPanel.draw(S.ruinPanel, fonts, IL) end)
  elseif S.goalsView then
    S.drawFramed(L, S.goalsView, function(IL) S.drawGoalsView(fonts, IL) end)
  elseif S.journal then
    S.drawFramed(L, S.journal, function(IL) require("src.ui.journal").draw(S.journal, fonts, IL) end)
  elseif S.dialogue then
    Dialogue.draw(S.dialogue, fonts, L, S.drawPortrait)
  elseif S.victory then
    S.drawVictory(fonts, L)
  elseif S.fallen then
    S.drawFallen(fonts, L)
  end
  if S.toast and not S.menu then
    local f = fonts.text
    local tw = f:getWidth(S.toast.text)
    local tx, ty = math.floor((L.viewW - tw) / 2), math.floor(L.viewH * 0.22)
    U.rect(tx - 5, ty - 3, tw + 10, 13, C("ink", 0))
    U.rect(tx - 4, ty - 2, tw + 8, 11, C("leaf", 2))
    U.text(f, S.toast.text, tx, ty, P.white, C("ink", 0))
  end
  if S.savedFlash > 0 and not S.menu then
    U.text(fonts.text, "Saved", L.viewW - 3 - fonts.text:getWidth("Saved"), 15 + rbH, C("leaf", 4), C("ink", 0))
  end
  view:endHud()
end

return S
