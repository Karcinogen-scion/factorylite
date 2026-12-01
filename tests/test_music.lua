-- Music clock & beat-synced SFX logic (pure parts; no audio device needed)
package.loaded["love"] = nil
local SFX = require("src.audio.sfx")
local meta = require("assets.music.music")

local T = {}

T["6/8, 16 bars, effects snap to 16ths"] = function(t)
  t.eq(meta.meter, "6/8"); t.eq(meta.beatsPerBar, 6); t.eq(meta.beats, 96, "16 bars: A + B section")
  t.eq(meta.variants, 5)
  t.eq(meta.grid, 0.5, "effects snap to 16ths (half an eighth)")
end

T["queued sounds wait for the next 16th and merge per step"] = function(t)
  SFX.pending = {}
  SFX.queue("suck", 0.3, 10.05, 0.25, false, 1)
  SFX.queue("suck", 0.6, 10.10, 0.25, false, 1)   -- same step: merged, louder wins
  SFX.queue("spit", 0.5, 10.10, 0.25, false, 1)
  t.eq(#SFX.pending, 2)
  t.eq(SFX.pending[1].at, 10.25); t.eq(SFX.pending[1].vol, 0.6)
  local played = {}
  SFX.play = function(name, vol, pitch, master, offset) played[#played + 1] = { name, offset } end
  SFX.flush(10.2, 270, function() return 0 end)
  t.eq(#played, 0, "not yet")
  SFX.flush(10.26, 270, function() return 0 end)
  t.eq(#played, 2)
  t.near(played[1][2], 0.01 * 60 / 270, 1e-9, "late by 0.01 beat -> starts that far in")
  t.eq(#SFX.pending, 0)
end

T["chord roots stay within a tritone of D"] = function(t)
  local Music = require("src.audio.music")
  for _, r in ipairs(Music.CHORD_ROOTS) do t.ok(math.abs(r) <= 6) end
  t.eq(Music.chordAt(0), 0); t.eq(Music.chordAt(5.9), 0); t.eq(Music.chordAt(6.5), -5)
  t.eq(Music.chordAt(49), 5, "bar 9: the B section starts on G")
  t.eq(Music.chordAt(96 + 1), 0, "wraps after 16 bars of 6/8")
end

T["every layer follows buildings that exist; the melody follows the Core (D99)"] = function(t)
  local B = require("data.buildings")
  local lead
  for _, L in ipairs(meta.layers) do
    for _, b in ipairs(L.buildings or {}) do t.ok(B[b] ~= nil, L.id .. " follows " .. b) end
    if L.id == "lead" then lead = L end
  end
  t.ok(lead and lead.buildings[1] == "core", "the melody plays near the Core")
end

T["at night the music slows, and only the nearest few building groups play (D101)"] = function(t)
  _G.love = { timer = { t = 0, getTime = function() return love.timer.t end }, audio = nil }
  package.loaded["src.audio.seq"] = nil
  package.loaded["src.audio.music"] = nil
  local Music = require("src.audio.music")
  local m = Music.new(1)
  Music.start(m)
  local mix = { core = 1, lead = 1, marimba = 0.9, low = 0.8, farm = 0.7, garden = 0.6, belt = 0.5 }
  for _ = 1, 600 do love.timer.t = love.timer.t + 1 / 60; Music.update(m, 1 / 60, mix, 1, 1, 0) end
  t.near(Music.tempo(m), Music.NIGHT_TEMPO, 0.01, "slower at night")
  local on = {}
  for _, l in ipairs(m.layers) do if l.target > 0 then on[l.id] = true end end
  t.ok(on.core and on.lead and on.marimba and on.low, "the Core (pad and melody), Fabricator, furnace")
  t.ok(not on.farm and not on.garden and not on.belt, "the rest wait for day")
  t.ok(on.pulse and on.choir, "the harp and the choir always")
  local b1 = Music.beats(m); love.timer.t = love.timer.t + 1
  t.near(Music.beats(m) - b1, Music.bpm() / 60 * Music.NIGHT_TEMPO, 0.01, "the clock runs at the night tempo")
  _G.love = nil
  package.loaded["src.audio.music"] = nil
  package.loaded["src.audio.seq"] = nil
end

T["pitched layers have minor-key notes; drums don't need them (D99)"] = function(t)
  for _, L in ipairs(meta.layers) do
    local drums = L.id == "belt" or L.id == "drill"
    t.eq(L.minor == true, not drums, L.id)
  end
end

return T
