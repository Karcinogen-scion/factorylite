--- Sequenced music (D100): the game plays the notes itself from a small bank of
-- recorded notes, instead of playing pre-recorded loops.
--
-- assets/music/notes.lua (made by tools/music/sampler.py) holds every layer's
-- notes: all variants, day and night, each note with its minor-key pitch.
-- assets/music/samples/<inst>_<note>.ogg holds one recorded note every few
-- semitones; a note between them is pitched from the nearest one.
--
-- Timing: every sample starts with `preroll` s of silence, so a note is started up
-- to that much early and seeked so its sound lands exactly on time, whatever the
-- frame rate (a late one is seeked further in).
-- Night: each note plays on the day or the night instrument, more often the night
-- one as it gets dark (a chord's notes decide together), so there's no doubling.
-- Minor: a new note takes its minor pitch once the music is half way to minor.
-- LÖVE plays at most 64 sources at once, music and effects together, so the
-- sequencer keeps to MAX_VOICES, letting the quietest note go first.

local M = {}

M.MAX_VOICES = 36         -- notes sounding at once (the rest of LÖVE's 64 is for effects)
M.HARD_EXTRA = 8           -- notes still fading out on top of that; past it the quietest stops at once
M.MINOR_SWITCH = 0.5
M.TAIL = 0.06              -- a released note stops once it's this quiet (-24 dB)
M.LAYER_VOICES = 7         -- notes one layer may have sounding; the oldest makes way
M.STEAL_FADE = 0.04        -- s: how fast a note that makes way fades

local data

local function load()
  if data == nil then
    local ok, d = pcall(require, "assets.music.notes")
    data = ok and d or false
  end
  return data
end

local function bankOf(d)
  local bank = {}
  for name, inst in pairs(d.instruments) do
    local b = { release = inst.release, notes = inst.notes, drums = inst.drums, src = {} }
    for _, n in ipairs(inst.notes) do
      local ok, s = pcall(love.audio.newSource, ("assets/music/samples/%s_%d.ogg"):format(name, n), "static")
      if ok and s then b.src[n] = s end
    end
    bank[name] = b
  end
  return bank
end

--- The recorded note to play `n` from, and the pitch ratio.
function M.pick(inst, n)
  if inst.drums then return n, 1 end
  local best
  for _, k in ipairs(inst.notes) do
    if not best or math.abs(k - n) < math.abs(best - n) then best = k end
  end
  return best, 2 ^ ((n - best) / 12)
end

--- First event index (1-based, stride 5) whose start is > t.
local function after(ev, t)
  local lo, hi = 1, #ev / 5 + 1
  while lo < hi do
    local mid = math.floor((lo + hi) / 2)
    if ev[(mid - 1) * 5 + 1] > t then hi = mid else lo = mid + 1 end
  end
  return (lo - 1) * 5 + 1
end

--- 0..1 from an absolute beat: the same for every note of a chord.
local function chance(due)
  local x = math.sin(due * 12.9898 + 78.233) * 43758.5453
  return x - math.floor(x)
end

--- Playtest #7 (D107): does layer `id` sit out phrase `phrase` (8 bars)? The same for
-- every note of the phrase, different for each layer (so they don't all rest at once),
-- never more than 3 rests in a row for the melody (playtest #8: it rests the most),
-- never more than 2 for the others.
M.PHRASE = 48     -- eighths
local function hashStr(s) local h = 7; for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end; return h end
function M.resting(id, phrase, rest)
  if not rest or rest <= 0 then return false end
  local h = hashStr(id) * 0.0137
  local function r(p) local x = math.sin((p + 1) * 12.9898 + h) * 43758.5453; return x - math.floor(x) end
  local maxRun = id == "lead" and 3 or 2
  -- walk forward from a little earlier, so a long run of rests is broken where it really is
  local run = 0
  for p = phrase - 40, phrase do       -- (two walks agree from the first phrase both play)
    if r(p) < rest and run < maxRun then run = run + 1 else run = 0 end
  end
  return run > 0
end

--- A sequencer for the layers in `variants` (layer id -> variant, 0-based).
function M.new(variants, rests)
  local d = load()
  if not d or not (love and love.audio and love.audio.newSource) then return nil end
  local s = { voices = {}, layers = {}, bank = bankOf(d), upTo = nil, minor = 0, night = 0,
              stingLayer = { id = "stinger", gain = 0, cap = M.STINGER_VOICES } }
  for id, v in pairs(variants) do
    local L = d.layers[id]
    if L then s.layers[id] = { id = id, gain = 0, ver = L[v + 1], rest = (rests or {})[id] } end
  end
  -- a little room around the notes
  local fx = love.audio.isEffectsSupported and love.audio.isEffectsSupported()
  s.room = fx and pcall(love.audio.setEffect, "musicroom", { type = "reverb", gain = 0.32, decaytime = 1.6,
                                                            diffusion = 1, density = 0.8, highgain = 0.7 }) or false
  return s
end

local stingerNotes            -- (below)

local function start(s, layer, norm, track, i, due, beatSec, now)
  local ev = track.ev
  local inst = s.bank[track.inst]
  if not inst then return end
  local n = (s.minor >= M.MINOR_SWITCH) and ev[i + 4] or ev[i + 2]
  local key, ratio = M.pick(inst, n)
  local master = inst.src[key]
  if not master then return end
  -- make room: the layer's oldest note, or (over the total) the quietest anywhere, fades out fast
  local mine, oldest, live, qv = 0, nil, 0, nil
  for _, v in ipairs(s.voices) do
    if not v.kill then
      live = live + 1
      if v.layer == layer then mine = mine + 1; if not oldest or v.due < oldest.due then oldest = v end end
      if not qv or v.g < qv.g then qv = v end
    end
  end
  if mine >= (layer.cap or M.LAYER_VOICES) and oldest then oldest.kill = now
  elseif live >= M.MAX_VOICES and qv then qv.kill = now end
  if #s.voices >= M.MAX_VOICES + M.HARD_EXTRA then
    local qi, qg = 1, math.huge
    for k, v in ipairs(s.voices) do if v.g < qg then qi, qg = k, v.g end end
    pcall(function() s.voices[qi].src:stop() end)
    table.remove(s.voices, qi)
  end
  local src = master:clone()
  local early = (due - now) * beatSec               -- s until the note should sound
  local pos = (data.preroll - early) * ratio        -- (sample time runs `ratio` times as fast)
  local v = { src = src, layer = layer, inst = inst, amp = ev[i + 3] * norm, off = due + ev[i + 1], due = due, g = 0 }
  v.g = v.amp * layer.gain
  s.voices[#s.voices + 1] = v
  pcall(function()
    src:setPitch(ratio)
    if s.room then src:setEffect("musicroom") end
    src:seek(math.max(0, pos))
    src:setVolume(math.min(1, v.g))
    src:play()
  end)
end

--- Advance to `clock` (absolute beats, eighths). gains: layer id -> 0..1 (presence,
-- volume, ducking folded in); night, minor: 0..1.
function M.update(s, clock, bpm, gains, night, minor)
  if not s or not clock then return end
  s.minor, s.night = minor or 0, night or 0
  s.stingGain = gains.stinger or 0
  local beatSec = 60 / bpm
  local ahead = data.preroll * 0.8 / beatSec        -- start notes this many beats early
  local from = s.upTo or clock
  local to = clock + ahead
  if to - from > 8 or to < from then from = clock end   -- after a stall, skip what was missed
  local len = 96
  for _, L in pairs(s.layers) do
    L.gain = gains[L.id] or 0
    if L.gain > 0.001 and to > from then
      for _, which in ipairs({ "day", "night" }) do
        local part = L.ver[which]
        for _, track in ipairs(part.tracks) do
          local ev = track.ev
          for loop = math.floor(from / len), math.floor(to / len) do
            local base = loop * len
            local i = after(ev, from - base)
            while i <= #ev and base + ev[i] <= to do
              local due = base + ev[i]
              local nightNote = chance(due) < s.night
              if (which == "night") == nightNote and not M.resting(L.id, math.floor(due / M.PHRASE), L.rest) then
                start(s, L, part.norm, track, i, due, beatSec, clock)
              end
              i = i + 5
            end
          end
        end
      end
    end
  end
  if to > from then stingerNotes(s, from, to, beatSec, clock) end
  s.upTo = to
  -- levels and releases
  local keep = {}
  for _, v in ipairs(s.voices) do
    local env = 1
    if v.inst.release and clock > v.off then
      env = math.exp(-(clock - v.off) * beatSec / v.inst.release)
    end
    if v.kill then env = env * math.exp(-(clock - v.kill) * beatSec / M.STEAL_FADE) end
    v.g = v.amp * v.layer.gain * env
    local alive = env > M.TAIL and v.g > 0.002          -- a tail under the mix is let go
    if alive then
      local ok, playing = pcall(function() return v.src:isPlaying() end)
      alive = ok and playing
    end
    if alive then
      pcall(function() v.src:setVolume(math.min(1, v.g)) end)
      keep[#keep + 1] = v
    else
      pcall(function() v.src:stop() end)
    end
  end
  s.voices = keep
end

--- A stinger (D99): a short phrase for a big moment, from the next beat (3 eighths),
-- written for that beat of the song so it fits the chord. A lower-priority one doesn't
-- play over a higher one still sounding. Returns true if it will play.
M.STINGER_VOICES = 16
function M.stinger(s, name, clock)
  if not s or not clock then return false end
  local st = data.stingers and data.stingers[name]
  if not st then return false end
  if s.sting and clock < s.sting.untilT and st.prio <= s.sting.prio then return false end
  local beat = math.ceil((clock + 0.25) / 3) * 3     -- the next beat with time to start on it
  local pos = math.floor(beat % 96 / 3) + 1
  s.sting = { prio = st.prio, at = beat, untilT = beat + st.length, tracks = st.starts[pos], done = false }
  return true
end

stingerNotes = function(s, from, to, beatSec, clock)
  local sg = s.sting
  if not sg or sg.done then return end
  local L = s.stingLayer
  L.gain = s.stingGain or 0
  local last = true
  for _, track in ipairs(sg.tracks) do
    local ev = track.ev
    for i = 1, #ev, 5 do
      local due = sg.at + ev[i]
      if due > from and due <= to then start(s, L, 1, track, i, due, beatSec, clock)
      elseif due > to then last = false end
    end
  end
  sg.done = last
end

function M.stop(s)
  if not s then return end
  for _, v in ipairs(s.voices) do pcall(function() v.src:stop() end) end
  s.voices = {}
  s.upTo = nil
end

return M
