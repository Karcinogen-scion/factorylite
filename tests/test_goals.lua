local Goals = require("src.game.goals")
local Run = require("src.app.run")

local T = {}

local defs = {
  { id = "a", text = "A", check = "flag", arg = "a" },
  { id = "b", text = "B", check = "flag", arg = "b" },
  { id = "c", text = "C", check = "flag", arg = "c" },
  { id = "d", text = "D", check = "flag", arg = "d" },
}

T["shows at most three unfinished goals in order"] = function(t)
  local g = Goals.new(defs)
  local v = Goals.visible(g)
  t.eq(#v, 3); t.eq(v[1].def.id, "a"); t.eq(v[3].def.id, "c")
end

T["completing a goal ticks it, then it leaves"] = function(t)
  local g = Goals.new(defs)
  local flags = { b = true }
  local checks = { flag = function(k) return flags[k] end }
  local newly = Goals.update(g, 0.1, checks)
  t.eq(#newly, 1); t.eq(newly[1], "b")
  local v = Goals.visible(g)
  t.eq(v[1].def.id, "b"); t.ok(v[1].done)
  Goals.update(g, 2.0, checks)
  v = Goals.visible(g)
  t.eq(v[1].def.id, "a"); t.eq(v[3].def.id, "d", "next goal moves up")
end

T["only visible goals are checked"] = function(t)
  local g = Goals.new(defs)
  Goals.update(g, 0.1, { flag = function(k) return k == "d" end })
  t.ok(not g.done.d, "d is not visible yet")
end

T["restores finished goals from a save"] = function(t)
  local g = Goals.new(defs, { a = true, b = true })
  t.eq(Goals.visible(g)[1].def.id, "c")
end

T["run description"] = function(t)
  local r = Run.new(1, 2, 123)
  t.eq(Run.describe(r), "Level 1 - Standard - Day 1")
  r.daynight = { t = 0, nights = 2 }
  t.eq(Run.describe(r), "Level 1 - Standard - Night 2")
end

T["difficulties (D79, D107): Relaxed is peaceful; Standard 3 waves of 4 (+2 every second night); Wild bigger and tougher"] = function(t)
  local base = require("data.threats")
  t.eq(Run.DEFAULT_DIFFICULTY, 2)
  t.eq(Run.threatMode(Run.new(1, 1)), 1)
  t.eq(Run.threatMode(Run.new(1, 2)), 3)
  local wild = Run.threatConfig(Run.new(1, 3), require("data.levels.level01"))
  t.ok(wild.wave.perNight == 3 and wild.strength > 1, "Wild: +3 a wave every night, tougher (D107)")
  -- D107: Standard: 3 waves a night, 4 Smoglings each, +2 every second night
  local Enemies = require("src.sim.enemies")
  local hearts = { { x = 5, y = 5 } }
  local function night(cfg, n)
    local en = Enemies.new(1)
    local total, size, waves = Enemies.nightWave(en, hearts, n, cfg)
    return size, waves
  end
  local s1, w1 = night(base, 1)
  t.eq(s1, 4); t.eq(w1, 3)
  t.eq((night(base, 2)), 4); t.eq((night(base, 3)), 6); t.eq((night(base, 5)), 8)
  local ws, ww = night(wild, 3)
  t.eq(ww, 3, "Wild: still 3 waves"); t.eq(ws, 4 + 3 * 2, "Wild: +3 every night")
  t.eq(Run.threatConfig(Run.new(2, 2), require("data.levels.level02")), base, "Standard is the one shared tuning (D81)")
end

T["a scripted level's finished goal leaves the panel (playtest: Level 0's stuck objectives)"] = function(t)
  local Goals = require("src.game.goals")
  local g = Goals.new({ { id = "a", text = "A", check = "script" }, { id = "b", text = "B", check = "script" } }, nil, 1)
  Goals.complete(g, "a")
  t.eq(Goals.visible(g)[1].def.id, "a", "ticked, lingering")
  for _ = 1, 120 do Goals.tick(g, 1 / 60) end
  local v = Goals.visible(g)
  t.eq(#v, 1); t.eq(v[1].def.id, "b", "the next step shows")
end

return T
