-- The sequenced music prototype (src/audio/seq.lua): with a fake audio device, every
-- note of a loop starts exactly once and is seeked so it sounds on time.
local T = {}

local function fakeLove()
  local started = {}
  local function source(name)
    local s = { name = name, pitch = 1, pos = 0, vol = 0, playing = false }
    function s:clone() local c = source(self.name); return c end
    function s:setPitch(p) self.pitch = p end
    function s:seek(p) self.pos = p end
    function s:setVolume(v) self.vol = v end
    function s:setEffect() end
    function s:play() self.playing = true; started[#started + 1] = self end
    function s:stop() self.playing = false end
    function s:isPlaying() return self.playing end
    return s
  end
  _G.love = { audio = { newSource = function(path) return source(path) end, setEffect = function() return true end } }
  return started
end

T["every note starts once, on time, whatever the frame timing"] = function(t)
  local started = fakeLove()
  package.loaded["src.audio.seq"] = nil
  local Seq = require("src.audio.seq")
  Seq.MAX_VOICES = 1000
  local data = require("assets.music.seq")
  local s = Seq.new({ drill = 0 })
  local w = { dayAll = 1, nightAll = 0 }
  local bpm, clock = 270, 0
  local rnd = 12345
  local function rand() rnd = (rnd * 1103515245 + 12345) % 2147483648; return rnd / 2147483648 end
  local expectDue = {}
  while clock < 96 * 2 do                         -- two loops, frames of 5..40 ms
    local dt = 0.005 + rand() * 0.035
    clock = clock + dt * bpm / 60
    Seq.update(s, clock, bpm, { drill = 1 }, w, 0)
    for _, v in ipairs(s.voices) do v.src:stop() end   -- keep the voice list short; we only count starts
  end
  local ev = data.layers.drill.day.variants[1]
  local perLoop = #ev / 5
  t.ok(#started >= perLoop * 2 - 2 and #started <= perLoop * 2 + 2,
       ("%d notes started for two loops of %d"):format(#started, perLoop))
  for _, src in ipairs(started) do
    t.ok(src.pos >= 0 and src.pos <= data.preroll + 0.05, "seeked into the pre-roll, not past the attack: " .. src.pos)
  end
end

T["the nearest recorded note is used, pitched by the semitone difference"] = function(t)
  fakeLove()
  local Seq = require("src.audio.seq")
  local key, ratio = Seq.pick({ notes = { 63, 66, 69 } }, 67)
  t.eq(key, 66); t.near(ratio, 2 ^ (1 / 12), 1e-9)
  key, ratio = Seq.pick({ drums = true, notes = { 36 } }, 36)
  t.eq(key, 36); t.eq(ratio, 1)
end

return T
