--- Sequenced music (prototype, D99): the game plays the notes itself from a
-- small bank of recorded notes, instead of playing pre-recorded loops.
--
-- assets/music/seq.lua (made by tools/music/sampler.py) holds every note of the
-- sequenced layers: all variants, day and night, each note with its minor-key
-- pitch. assets/music/samples/<inst>_<note>.ogg holds one recorded note every
-- few semitones; a note between them is pitched from the nearest one.
--
-- Timing: the music clock comes from the recorded loops still playing (the
-- cello), so both kinds stay together. Every sample starts with PREROLL s of
-- silence, so a note is started up to PREROLL early and seeked so its sound
-- lands exactly on time, whatever the frame rate (and a late one is seeked
-- further in). LÖVE plays at most 64 sources at once, music and effects
-- together, so the sequencer keeps to MAX_VOICES.

local M = {}

M.MAX_VOICES = 22          -- notes sounding at once (the rest of the 64 is loops and effects)
M.MINOR_SWITCH = 0.5       -- a new note takes its minor pitch once the music is this far toward minor

local data

local function bankOf(d)
  local bank = {}
  for name, inst in pairs(d.instruments) do
    local b = { release = inst.release, drums = inst.drums, notes = inst.notes, src = {} }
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

--- Is the sequenced music available (data and samples shipped)?
function M.available()
  if data == nil then
    local ok, d = pcall(require, "assets.music.seq")
    data = ok and d or false
  end
  return data ~= false
end

function M.layers()
  return M.available() and data.layers or {}
end

--- A sequencer for the layers listed in `variants` (layer id -> variant).
function M.new(variants)
  if not M.available() or not (love.audio and love.audio.newSource) then return nil end
  local s = { voices = {}, layers = {}, bank = bankOf(data), upTo = nil, clock = nil }
  for id, v in pairs(variants) do
    local L = data.layers[id]
    if L then
      s.layers[id] = { id = id, gain = 0,
        day = { inst = L.day.inst, ev = L.day.variants[v + 1], norm = L.day.norm[v + 1] },
        night = { inst = L.night.inst, ev = L.night.variants[v + 1], norm = L.night.norm[v + 1] } }
    end
  end
  -- a little room around the notes (the loops have theirs baked in)
  s.reverb = pcall(love.audio.setEffect, "seqroom", { type = "reverb", gain = 0.32, decaytime = 1.6,
                                                     diffusion = 1, density = 0.8, highgain = 0.7 })
  return s
end

local function start(s, layer, part, which, i, due, beatSec, now)
  local ev = part.ev
  local inst = s.bank[part.inst]
  local n = (s.minor >= M.MINOR_SWITCH) and ev[i + 4] or ev[i + 2]
  local key, ratio = M.pick(inst, n)
  local master = inst.src[key]
  if not master then return end
  if #s.voices >= M.MAX_VOICES then                -- steal the quietest voice
    local qi, qg = 1, math.huge
    for k, v in ipairs(s.voices) do if v.g < qg then qi, qg = k, v.g end end
    pcall(function() s.voices[qi].src:stop() end)
    table.remove(s.voices, qi)
  end
  local src = master:clone()
  src:setPitch(ratio)
  if s.reverb then pcall(function() src:setEffect("seqroom") end) end
  local early = (due - now) * beatSec               -- s until the note should sound
  local pos = (data.preroll - early) * ratio        -- (sample time runs `ratio` times as fast)
  local v = { src = src, layer = layer, which = which, norm = part.norm, inst = inst,
              amp = (ev[i + 3] / data.vel) ^ 2, off = due + ev[i + 1], g = 0 }
  s.voices[#s.voices + 1] = v
  pcall(function() src:seek(math.max(0, pos)); src:setVolume(0); src:play() end)
end

--- Advance to `clock` (absolute beats, eighths). gains: layer id -> 0..1 (presence,
-- volume, ducking folded in); w: day/night weights (Music.weights); minor: 0..1.
function M.update(s, clock, bpm, gains, w, minor)
  if not s or not clock then return end
  s.minor = minor or 0
  local beatSec = 60 / bpm
  local ahead = data.preroll * 0.8 / beatSec        -- start notes this many beats early
  local from = s.upTo or clock
  local to = clock + ahead
  if to - from > 8 then from = to - ahead end       -- after a stall, don't play a pile of old notes
  local len = 96
  for id, L in pairs(s.layers) do
    L.gain = gains[id] or 0
    if L.gain > 0.001 then
      for _, which in ipairs({ "day", "night" }) do
        local wt = which == "day" and w.dayAll or w.nightAll
        local part = L[which]
        if wt > 0.02 and part.ev then
          local ev = part.ev
          for loop = math.floor(from / len), math.floor(to / len) do
            local base = loop * len
            for i = 1, #ev, 5 do
              local due = base + ev[i]
              if due > from and due <= to then start(s, L, part, which, i, due, beatSec, clock) end
            end
          end
        end
      end
    end
  end
  s.upTo = to
  -- levels and releases
  local keep = {}
  for _, v in ipairs(s.voices) do
    local alive = true
    local env = 1
    if clock > v.off then
      env = math.exp(-(clock - v.off) * beatSec / v.inst.release)
      if env < 0.003 then alive = false end
    end
    local wt = v.which == "day" and w.dayAll or w.nightAll
    v.g = v.amp * v.norm * v.layer.gain * wt * env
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

function M.stop(s)
  if not s then return end
  for _, v in ipairs(s.voices) do pcall(function() v.src:stop() end) end
  s.voices = {}
end

return M
