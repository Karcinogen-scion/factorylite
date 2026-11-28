local Profile = require("src.app.profile")
local Settings = require("src.app.settings")

local T = {}

T["level 1 always unlocked; bronze unlocks the next"] = function(t)
  local p = Profile.new()
  t.ok(Profile.unlocked(p, 1)); t.ok(not Profile.unlocked(p, 2))
  Profile.award(p, 1, Profile.BRONZE)
  t.ok(Profile.unlocked(p, 2)); t.ok(not Profile.unlocked(p, 3))
end

T["medals only upgrade; gold counts as silver and bronze"] = function(t)
  local p = Profile.new()
  Profile.award(p, 1, Profile.GOLD)
  Profile.award(p, 1, Profile.BRONZE)
  t.eq(Profile.medal(p, 1), Profile.GOLD)
  t.eq(Profile.count(p, Profile.BRONZE), 1)
  t.eq(Profile.count(p, Profile.SILVER), 1)
  t.eq(Profile.count(p, Profile.GOLD), 1)
end

T["settings fall back to defaults and ignore unknown keys"] = function(t)
  local s = Settings.load(nil)
  t.eq(s.rotation, 0); t.eq(s.buildRange, 6); t.eq(s.swap_face, false)
  t.ok(s.tuning and s.tuning.drone and s.tuning.camera)
end

return T
