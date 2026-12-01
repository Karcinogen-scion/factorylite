--- Player settings (persisted). Applied live; saved whenever changed.

local Storage = require("src.platform.storage")

local M = {}

M.DEFAULTS = {
  scale = nil,              -- nil = automatic (3x on the RG Rotate)
  rotation = 0,             -- screen rotation in degrees: 0 / 90 / 180 / 270
  swap_face = false,        -- swap A/B and X/Y
  buildRange = 6,           -- tiles (D29); see buildRangeScreen
  buildRangeScreen = false, -- "entire screen" build range
  menuMargin = 8,           -- % of the screen kept clear around menus (playtest #2)
  goals = true,             -- show the Goals panel (back by request: players lost track, D79)
  musicVolume = 7,          -- 0..10
  sfxVolume = 8,            -- 0..10
  musicEngine = "loops",    -- "loops" (recorded) or "seq" (played note by note; prototype, D99)
  tuning = { drone = {}, camera = {} },   -- overrides from the tuning menu
  bindings = {},            -- action -> list of input codes (Settings → Controls); missing = defaults
}

local function copyDefaults()
  local s = {}
  for k, v in pairs(M.DEFAULTS) do
    if k == "tuning" then
      s[k] = { drone = {}, camera = {} }
    elseif type(v) == "table" then
      s[k] = {}
    else
      s[k] = v
    end
  end
  return s
end

function M.load(fs)
  local s = copyDefaults()
  local saved = fs and Storage.load(fs, "settings")
  if type(saved) == "table" then
    for k, v in pairs(saved) do
      if M.DEFAULTS[k] ~= nil or k == "scale" then s[k] = v end
    end
  end
  s.tuning = s.tuning or { drone = {}, camera = {} }
  s.tuning.drone = s.tuning.drone or {}
  s.tuning.camera = s.tuning.camera or {}
  if type(s.bindings) ~= "table" then s.bindings = {} end
  -- D65 renamed two actions: R2 "deconstruct" -> "fast", Select "map" -> "select"
  if s.bindings.deconstruct and not s.bindings.fast then s.bindings.fast = s.bindings.deconstruct end
  if s.bindings.map and not s.bindings.select then s.bindings.select = s.bindings.map end
  s.bindings.deconstruct, s.bindings.map = nil, nil
  return s
end

function M.save(fs, s)
  if fs then Storage.save(fs, "settings", s, 2) end
end

return M
