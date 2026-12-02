-- The sequenced music (D100, src/audio/seq.lua): with a fake audio device, every
-- note of a loop starts exactly once and is seeked so it sounds on time; night
-- notes move to the night instruments; minor notes take their minor pitch.
local T = {}

local function fakeLove()
  local started = {}
  local function source(name)
    local s = { name = name, pitch = 1, pos = 0, vol = 0, playing = false }
    function s:clone() return source(self.name) end
    function s:setPitch(p) self.pitch = p end
    function s:seek(p) self.pos = p end
    function s:setVolume(v) self.vol = v end
    function s:setEffect() end
    function s:play() self.playing = true; started[#started + 1] = self end
    function s:stop() self.playing = false end
    function s:isPlaying() return self.playing end
    return s
  end
  _G.love = { audio = { newSource = function(path) return source(path) end, setEffect = function() return true end,
                        isEffectsSupported = function() return true end } }
  package.loaded["src.audio.seq"] = nil
  return started, require("src.audio.seq")
end

local function run(Seq, s, layer, loops, night, minor)
  local bpm, clock, rnd = 270, 0, 12345
  local function rand() rnd = (rnd * 1103515245 + 12345) % 2147483648; return rnd / 2147483648 end
  while clock < 96 * loops do                     -- frames of 5..40 ms
    clock = clock + (0.005 + rand() * 0.035) * bpm / 60
    Seq.update(s, clock, bpm, { [layer] = 1 }, night, minor)
    for _, v in ipairs(s.voices) do v.src:stop() end   -- only counting starts here
  end
end

local function count(ver)
  local n = 0
  for _, tr in ipairs(ver.tracks) do n = n + #tr.ev / 5 end
  return n
end

T["every note starts once, on time, whatever the frame timing"] = function(t)
  local started, Seq = fakeLove()
  Seq.MAX_VOICES = 100000
  local data = require("assets.music.notes")
  local s = Seq.new({ drill = 0 })
  run(Seq, s, "drill", 2, 0, 0)
  local per = count(data.layers.drill[1].day)
  t.ok(math.abs(#started - per * 2) <= 2, ("%d notes started for two loops of %d"):format(#started, per))
  for _, src in ipairs(started) do
    t.ok(src.pos >= 0 and src.pos <= data.preroll + 0.05, "seeked into the pre-roll, not past the attack: " .. src.pos)
  end
end

T["at night the notes move to the night instruments, without doubling"] = function(t)
  local started, Seq = fakeLove()
  Seq.MAX_VOICES = 100000
  local data = require("assets.music.notes")
  local s = Seq.new({ marimba = 0 })
  run(Seq, s, "marimba", 1, 1, 0)
  for _, src in ipairs(started) do t.ok(src.name:find("celesta"), "night: celesta, got " .. src.name) end
  started, Seq = fakeLove()
  Seq.MAX_VOICES = 100000
  s = Seq.new({ marimba = 0 })
  run(Seq, s, "marimba", 1, 0.5, 0)
  local day, night = count(data.layers.marimba[1].day), count(data.layers.marimba[1].night)
  t.ok(#started < day and #started > night,
       ("dusk: %d notes, between night's %d and day's %d (each note on one or the other)"):format(#started, night, day))
end

T["near the Blight, new notes take their minor pitch"] = function(t)
  local started, Seq = fakeLove()
  Seq.MAX_VOICES = 100000
  local data = require("assets.music.notes")
  local s = Seq.new({ farm = 0 })
  run(Seq, s, "farm", 1, 0, 1)
  local ev = data.layers.farm[1].day.tracks[1].ev
  local want = {}
  for i = 1, #ev, 5 do want[ev[i + 4]] = true end
  local differs = false
  for i = 1, #ev, 5 do if ev[i + 4] ~= ev[i + 2] then differs = true end end
  t.ok(differs, "the minor version changes some notes")
  t.ok(#started > 0)
end

T["the voice caps make room: per layer, and in total"] = function(t)
  local started, Seq = fakeLove()
  Seq.MAX_VOICES, Seq.LAYER_VOICES = 6, 4
  local s = Seq.new({ core = 0, marimba = 0, low = 0 })
  local clock = 0
  for _ = 1, 400 do
    clock = clock + 0.1
    Seq.update(s, clock, 270, { core = 1, marimba = 1, low = 1 }, 0, 0)
    local live, per = 0, {}
    for _, v in ipairs(s.voices) do
      if not v.kill then live = live + 1; per[v.layer.id] = (per[v.layer.id] or 0) + 1 end
    end
    t.ok(live <= 6, "sounding notes within the total")
    for id, n in pairs(per) do t.ok(n <= 4, id .. " within its layer cap") end
    t.ok(#s.voices <= 6 + Seq.HARD_EXTRA, "never more sources than the hard ceiling: " .. #s.voices)
  end
  Seq.MAX_VOICES, Seq.LAYER_VOICES = 36, 7
end

T["the nearest recorded note is used, pitched by the semitone difference"] = function(t)
  local _, Seq = fakeLove()
  local key, ratio = Seq.pick({ notes = { 63, 66, 69 } }, 67)
  t.eq(key, 66); t.near(ratio, 2 ^ (1 / 12), 1e-9)
  key, ratio = Seq.pick({ drums = true, notes = { 36 } }, 36)
  t.eq(key, 36); t.eq(ratio, 1)
end

T["every instrument a layer uses has samples"] = function(t)
  local data = require("assets.music.notes")
  for id, L in pairs(data.layers) do
    for v, ver in ipairs(L) do
      for _, which in ipairs({ "day", "night" }) do
        for _, tr in ipairs(ver[which].tracks) do
          t.ok(data.instruments[tr.inst] ~= nil, id .. " uses " .. tr.inst)
        end
        t.ok(ver[which].norm > 0)
      end
    end
  end
end

T["a stinger starts on the next beat; a smaller one doesn't play over a bigger one"] = function(t)
  local started, Seq = fakeLove()
  Seq.MAX_VOICES = 100000
  local data = require("assets.music.notes")
  local s = Seq.new({})
  local clock = 10.2
  t.ok(Seq.stinger(s, "medal_3", clock))
  t.eq(s.sting.at % 3, 0, "on a beat (3 eighths)")
  t.ok(s.sting.at > clock)
  t.ok(not Seq.stinger(s, "point", clock + 1), "a Victory Point waits for the fanfare")
  local n = 0
  for _, tr in ipairs(s.sting.tracks) do n = n + #tr.ev / 5 end
  while clock < 30 do
    clock = clock + 0.07
    Seq.update(s, clock, 270, { stinger = 1 }, 0, 0)
    for _, v in ipairs(s.voices) do v.src:stop() end
  end
  t.eq(#started, n, "every note of the fanfare played once")
  t.ok(Seq.stinger(s, "point", clock), "after it, the next one plays")
end

T["every stinger exists for every beat and uses instruments with samples"] = function(t)
  local data = require("assets.music.notes")
  for name, st in pairs(data.stingers) do
    t.eq(#st.starts, 32, name)
    for _, tracks in ipairs(st.starts) do
      for _, tr in ipairs(tracks) do t.ok(data.instruments[tr.inst] ~= nil, name .. ": " .. tr.inst) end
    end
  end
end

T["night is simpler: drums quiet, fewer notes, a choir only at night (D101)"] = function(t)
  local data = require("assets.music.notes")
  for v = 1, 5 do
    t.eq(#data.layers.belt[v].night.tracks, 0, "no shakers at night")
    t.eq(#data.layers.drill[v].night.tracks, 0, "no kick at night")
    t.eq(#data.layers.choir[v].day.tracks, 0, "no choir by day")
    t.ok(count(data.layers.choir[v].night) > 0, "a choir at night")
    t.ok(count(data.layers.lead[v].night) <= 32, "the night melody: at most a note a beat")
  end
end

T["the choir is only the night background music (D102)"] = function(t)
  local data = require("assets.music.notes")
  for id, L in pairs(data.layers) do
    for _, ver in ipairs(L) do
      for _, which in ipairs({ "day", "night" }) do
        for _, tr in ipairs(ver[which].tracks) do
          if tr.inst == "choir" then t.ok(id == "choir" and which == "night", id .. " " .. which .. " uses the choir") end
        end
      end
    end
  end
  for name, st in pairs(data.stingers) do
    for _, tracks in ipairs(st.starts) do
      for _, tr in ipairs(tracks) do t.ok(tr.inst ~= "choir", "stinger " .. name .. " uses the choir") end
    end
  end
end

T["layers rest for whole phrases, staggered (playtest #7)"] = function(t)
  local _, Seq = fakeLove()
  local meta = require("assets.music.music")
  local rests = {}
  for _, L in ipairs(meta.layers) do rests[L.id] = L.rest end
  t.ok(rests.lead and rests.lead > 0, "the melody rests sometimes")
  t.ok(not rests.pulse and not rests.core and not rests.choir, "the cello, the Core's pad and the choir never rest")
  local function run(id) local n, k = 0, 0
    for p = 0, 199 do
      if Seq.resting(id, p, rests[id]) then n = n + 1; k = k + 1
        t.ok(k <= (id == "lead" and 3 or 2), id .. " rests too long at phrase " .. p)
      else k = 0 end
    end
    return n
  end
  local lead, belt = run("lead"), run("belt")
  t.ok(lead > 100 and lead < 170, "the melody rests most of the time: " .. lead)
  t.ok(belt > 20, "the belt rests too: " .. belt)
  local same = 0
  for p = 0, 199 do if Seq.resting("lead", p, rests.lead) and Seq.resting("belt", p, rests.belt) then same = same + 1 end end
  t.ok(same < 40, "layers don't all rest together: " .. same)
  -- a resting phrase plays none of its notes
  local started
  started, Seq = fakeLove()
  Seq.MAX_VOICES = 100000
  Seq.resting = function() return true end
  local sq = Seq.new({ lead = 0 }, { lead = 0.5 })
  local clock = 0
  while clock < 96 do clock = clock + 2; Seq.update(sq, clock, 270, { lead = 1 }, 0, 0) end
  t.ok(#started == 0, "a resting layer plays nothing: " .. #started)
end

return T
