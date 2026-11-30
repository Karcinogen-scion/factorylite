--- Freeplay (was Sandbox; GDD §4.3, D77, D93): free play on an open map, everything
-- customizable. The setup screen (src/app/states/sandbox.lua) edits an options
-- table; this module turns it into a level table that the play state runs like any
-- level. Victory Points are a score with no target (no medals): every source from
-- Levels 1 and 2, ruins by the RUINS option, the World Tree Landmark, and endless
-- Archivist's Requests.


local M = {}

--- Every option: its id, label, choices (shown left to right) and default.
-- `group` puts it under a heading on the setup screen.
M.OPTIONS = {
  -- a number, not a list (playtest: "test really, really large sizes"): tiles across
  { group = "WORLD", id = "size", label = "MAP SIZE", number = true, min = 48, max = 1024, step = 16, default = 96 },
  { group = "WORLD", id = "landscape", label = "LANDSCAPE",
    choices = { "RANDOM", "MEADOW", "LAKELAND", "FOREST", "RIVER", "ROCKY" }, default = 1 },
  { group = "WORLD", id = "ore", label = "ORE", choices = { "SCARCE", "NORMAL", "PLENTIFUL" }, default = 2 },
  { group = "WORLD", id = "water", label = "WATER", choices = { "DRY", "NORMAL", "WET" }, default = 2 },
  { group = "WORLD", id = "trees", label = "TREES", choices = { "FEW", "NORMAL", "MANY" }, default = 2 },
  { group = "WORLD", id = "withered", label = "WITHERED GROUND", choices = { "NONE", "SOME", "LOTS" }, default = 2 },
  { group = "WORLD", id = "blight", label = "BLIGHT PATCHES", choices = { "NONE", "FEW", "MANY" }, default = 2 },
  { group = "WORLD", id = "ruins", label = "RUINS", choices = { "NONE", "FEW", "MANY" }, default = 2 },     -- D93
  { group = "WORLD", id = "weather", label = "WEATHER", choices = { "OFF", "ON", "STORMY" }, default = 2 },  -- D93
  { group = "THREATS", id = "threat", label = "THREATS",
    choices = { "PEACEFUL", "CREEPING", "NIGHT WAVES" }, default = 1 },
  { group = "THREATS", id = "spread", label = "BLIGHT SPREAD", choices = { "SLOW", "NORMAL", "FAST" }, default = 2 },
  { group = "THREATS", id = "enemies", label = "ENEMY COUNT", choices = { "FEWER", "NORMAL", "MORE", "HORDE" }, default = 2 },
  { group = "THREATS", id = "strength", label = "ENEMY STRENGTH", choices = { "WEAK", "NORMAL", "STRONG" }, default = 2 },
  { group = "THREATS", id = "day", label = "DAY LENGTH", choices = { "SHORT", "NORMAL", "LONG", "ALWAYS DAY" }, default = 2 },
  { group = "START", id = "research", label = "RESEARCH", choices = { "RESEARCH IT", "ALL UNLOCKED" }, default = 1 },
  { group = "START", id = "resources", label = "RESOURCES", choices = { "NORMAL", "GENEROUS", "INFINITE" }, default = 1 },
}

-- One line of help per option (shown under the list on the setup screen).
M.HELP = {
  size = "TILES ACROSS (48-1024). LEVEL 1 IS 64. LEFT/RIGHT, OR Y TO TYPE. OVER 256 IS SLOW TO MAKE.",
  landscape = "LAKES, FORESTS, A RIVER OR ROCKS. RANDOM PICKS ONE.",
  ore = "HOW BIG THE ORE PATCHES ARE AND HOW MANY.",
  water = "HOW MANY LAKES. THERE'S ALWAYS A POND NEAR THE CORE.",
  trees = "HOW MUCH FOREST AND HOW MANY BUSHES.",
  withered = "DEAD GROUND YOU REGROW BEFORE YOU BUILD ON IT.",
  blight = "BLIGHT PATCHES, EACH WITH A HEART, OUT AT THE EDGES.",
  ruins = "OLD BUILDINGS TO RESTORE. FEW: ONE OF EACH. MANY: TWO OF EACH. THE WORLD TREE IS ALWAYS THERE.",
  weather = "RAIN, WIND AND STORMS. STORMY: MORE STORMS.",
  threat = "PEACEFUL, CREEPING BLIGHT, OR CREEPING + NIGHT WAVES.",
  spread = "HOW FAST THE BLIGHT CREEPS AND HOW SOON IT GETS ANGRY.",
  enemies = "HOW MANY SMOGLINGS IN EACH ATTACK AND WAVE.",
  strength = "SMOGLINGS' HEALTH AND HOW HARD THEY BITE.",
  day = "HOW LONG DAYS AND NIGHTS LAST. ALWAYS DAY: NO NIGHTS.",
  research = "RESEARCH THE WHOLE TREE, OR START WITH ALL OF IT.",
  resources = "NORMAL START, A BIG STOCKPILE, OR NEVER RUN OUT.",
}

M.BY_ID = {}
for _, o in ipairs(M.OPTIONS) do M.BY_ID[o.id] = o end

--- A fresh options table: every option at its default.
function M.defaults()
  local o = {}
  for _, opt in ipairs(M.OPTIONS) do o[opt.id] = opt.default end
  return o
end

local OLD_SIZES = { 64, 96, 128 }                 -- the size used to be Small / Medium / Large

--- Options with anything missing or out of range set to its default.
function M.clean(opts)
  local o = {}
  for _, opt in ipairs(M.OPTIONS) do
    local v = opts and tonumber(opts[opt.id])
    if opt.number then
      if v and OLD_SIZES[v] and opt.id == "size" then v = OLD_SIZES[v] end
      o[opt.id] = v and math.max(opt.min, math.min(opt.max, math.floor(v))) or opt.default
    else
      o[opt.id] = (v and v >= 1 and v <= #opt.choices) and math.floor(v) or opt.default
    end
  end
  return o
end

--- The chosen label of option `id`, e.g. "NORMAL" (a number option: "96").
function M.choice(opts, id)
  local opt = M.BY_ID[id]
  if opt.number then return tostring(opts[id] or opt.default) end
  return opt.choices[opts[id] or opt.default]
end
local ORE = { 0.6, 1.0, 1.6 }                     -- patch size multiplier
local ORE_EXTRA = { { 1, 2 }, { 2, 4 }, { 4, 6 } }  -- extra patches per ore on a medium map
local LAKE_BIAS = { 0.08, 0, -0.07 }              -- higher = fewer lakes
local TREE_MUL = { 0.35, 1.0, 1.9 }
local TREE_BIAS = { -0.06, 0, 0.09 }              -- lowers the forest threshold (more forest)
local SPREAD = { 0.5, 1.0, 2.0 }
local ENEMIES = { 0.5, 1.0, 1.5, 2.5 }
local STRENGTH = { 0.6, 1.0, 1.6 }
local DAYS = {
  { day = 210, dusk = 20, night = 90, dawn = 20 },
  nil,                                            -- the normal day (DayNight.DEFAULTS)
  { day = 840, dusk = 40, night = 240, dawn = 40 },
}

--- The threat setting (Run difficulty: 1 Peaceful, 2 Creeping, 3 + Night Waves).
function M.difficulty(opts) return opts.threat or 1 end

local function scaled(n, k) return math.max(1, math.floor(n * k + 0.5)) end

--- The level table for these options (the play state treats it like data/levels/*).
function M.level(opts)
  opts = M.clean(opts)
  local size = opts.size
  local s = size / 96                             -- distances grow with the map
  local area = s * s
  local ore = ORE[opts.ore]
  local ex = ORE_EXTRA[opts.ore]
  local extra = { scaled(ex[1], area), scaled(ex[2], area) }
  local edge = s                                  -- Blight sits at the map's edge: scale by its length
  local far = { 14, math.floor(size * 0.45) }
  local landscape = opts.landscape > 1 and M.BY_ID.landscape.choices[opts.landscape]:lower() or nil

  local map = {
    width = size, height = size,
    core = { region = 1 / 3 },
    iron = { minTiles = scaled(16, ore), nearest = { 5, 11 }, extra = extra, extraDistance = far, extraSize = 1.3 },
    coal = { minTiles = scaled(12, ore), nearest = { 6, 13 }, extra = extra, extraDistance = far, extraSize = 1.3 },
    copper = { minTiles = scaled(12, ore), nearest = { 9, 17 }, extra = extra, extraDistance = far, extraSize = 1.2 },
    salt = { minTiles = scaled(8, ore), patches = { scaled(2, area), scaled(3, area) }, distance = { 11, math.floor(size * 0.4) } },
    stone = { boulders = { scaled(8, ore), scaled(12, ore) }, within = { 3, 11 } },
    water = { required = true, within = 14, clear = 4.5 },
    lakeBias = LAKE_BIAS[opts.water],
    treeMul = TREE_MUL[opts.trees], treeBias = TREE_BIAS[opts.trees],
    flavours = landscape and { landscape } or nil,
  }
  if opts.blight == 1 then
    map.blight = { patches = { 0, 0 }, minDistance = 0, radius = { 5, 8 } }
  else
    local n = opts.blight == 2 and { 1, 2 } or { 3, 5 }
    map.blight = { patches = { scaled(n[1], edge), scaled(n[2], edge) }, minDistance = math.floor(size * 0.27),
                   radius = { 4, 7 } }
  end
  -- D93: ruins (one of each kind, or two), the first Water Wheel visible near the
  -- Core; the World Tree Landmark far out. A small map takes what fits.
  if opts.ruins > 1 then
    local far = { 14, math.max(16, math.floor(size * 0.42)) }
    local set = {
      { kind = "water_wheel", distance = { 7, 11 }, visible = true, byWater = true },
      { kind = "old_greenhouse", distance = far }, { kind = "observatory", distance = far },
      { kind = "pump_house", distance = far, byWater = true }, { kind = "apothecary", distance = far },
    }
    map.ruins = {}
    for _ = 1, opts.ruins - 1 do
      for _, r in ipairs(set) do
        map.ruins[#map.ruins + 1] = { kind = r.kind, distance = #map.ruins == 0 and r.distance or far,
                                      visible = #map.ruins == 0 and r.visible or nil, byWater = r.byWater }
      end
    end
  else
    map.ruins = {}
  end
  map.ruins[#map.ruins + 1] = { kind = "world_tree",
                                distance = { math.max(14, math.floor(size * 0.22)), math.max(18, math.floor(size * 0.42)) } }
  map.ruinsOptional = true
  if opts.withered == 2 then
    map.withered = { from = 14, full = math.floor(size * 0.5), max = 0.07, keepOre = true }
  elseif opts.withered == 3 then
    map.withered = { from = 9, full = math.floor(size * 0.4), max = 0.22, keepOre = true }
  end

  -- threats: the one shared tuning (data/threats.lua), scaled by the sliders (D81)
  local threatScale = { enemies = ENEMIES[opts.enemies], spread = SPREAD[opts.spread], strength = STRENGTH[opts.strength] }

  return {
    id = "sandbox",
    name = "FREEPLAY",
    sandbox = true,
    map = map,
    startingKits = {},
    startingItems = { coal = 20 },
    dayStart = 30,
    daynight = DAYS[opts.day],
    alwaysDay = opts.day == 4,
    threatScale = threatScale,
    researchCap = 2,                              -- every level's techs, in one tree
    noVictory = true,                             -- no Victory research: Victory Points are a score (D93)
    victory = {
      scoreOnly = true, endlessRequests = true, decorCount = 25,
      sources = { "research", "ruins", "landmark", "greening", "clean", "cleanpower", "hold", "requests", "decor",
                  "hearts", "pollinators", "visitor" },
    },
    weather = ({ "off", "normal", "stormy" })[opts.weather],
    allResearch = opts.research == 2,
    resources = ({ "normal", "generous", "infinite" })[opts.resources],
    goals = {},
  }
end

--- One-line summary, e.g. "SANDBOX - MEDIUM - CREEPING".
function M.describe(opts)
  opts = M.clean(opts)
  local parts = { "FREEPLAY", M.choice(opts, "size"), M.choice(opts, "threat") }
  if opts.resources == 3 then parts[#parts + 1] = "INFINITE" end
  return table.concat(parts, " - ")
end

return M
