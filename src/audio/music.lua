--- Adaptive soundtrack (docs/MUSIC.md, D52/D54): the factory is the ensemble.
--
-- Every layer is a loop of identical length over one shared progression. All
-- chosen layers start together (love.audio.play with a table starts them in the
-- same instant) and loop forever, so they stay sample-locked; the game only
-- moves their volumes. Each building type's layer fades with your distance from
-- the nearest *working* building of that type; the piano pulse always plays.
-- The variant of each layer is chosen per building type, seeded by the run (D54).
-- Each layer also has a NIGHT twin (same notes, softer instruments) that plays in
-- lock-step and is crossfaded in as it gets dark (playtest #1).

local Rng = require("src.gen.rng")

local M = {}

M.NEAR, M.FAR = 3, 10        -- tiles: full volume within NEAR, silent beyond FAR
M.FADE = 1.5                 -- volume units per second (≈ 0.7 s fades)
M.NIGHT_FADE = 0.25          -- day <-> night arrangement crossfade speed (per second)

local meta

local function audioOk()
  return love.audio ~= nil and love.audio.newSource ~= nil
end

--- Create the soundtrack for `seed` (variants are chosen from it).
function M.new(seed)
  meta = meta or require("assets.music.music")
  local m = { layers = {}, playing = false, volume = 1, duck = 1, nightMix = 0 }
  if not audioOk() then return m end
  local rng = Rng.new(seed or 1)
  local function load(name)
    local ok, src = pcall(love.audio.newSource, ("assets/music/%s.ogg"):format(name), "static")
    if ok and src then src:setLooping(true); src:setVolume(0); return src end
  end
  for _, L in ipairs(meta.layers) do
    local v = rng:int(0, meta.variants - 1)
    local src = load(("%s_%d"):format(L.id, v))
    if src then
      m.layers[#m.layers + 1] = { id = L.id, building = L.building, gain = L.gain, variant = v,
                                  src = src, night = meta.night and load(("%s_n%d"):format(L.id, v)) or nil,
                                  cur = 0, target = 0 }
    end
  end
  return m
end

function M.start(m)
  if m.playing or #m.layers == 0 then return end
  local srcs = {}
  for _, l in ipairs(m.layers) do
    srcs[#srcs + 1] = l.src
    if l.night then srcs[#srcs + 1] = l.night end
  end
  pcall(love.audio.play, srcs)              -- all layers start in the same instant
  m.playing = true
end

function M.stop(m)
  for _, l in ipairs(m.layers) do
    pcall(function() l.src:stop() end)
    if l.night then pcall(function() l.night:stop() end) end
  end
  m.playing = false
end

--- Distance (tiles) -> 0..1 presence, smooth.
function M.presence(dist)
  local k = (M.FAR - dist) / (M.FAR - M.NEAR)
  k = math.max(0, math.min(1, k))
  return k * k * (3 - 2 * k)
end

--- mix: layer id -> 0..1 (presence etc. already folded in); night: 0..1 (darkness)
function M.update(m, dt, mix, night, volume)
  night = night or 0
  local nd = night - m.nightMix                  -- the night arrangement fades in slowly
  m.nightMix = m.nightMix + math.max(-M.NIGHT_FADE * dt, math.min(M.NIGHT_FADE * dt, nd))
  local k = m.nightMix
  for _, l in ipairs(m.layers) do
    -- layers without a building (the beat carrier) always play unless the mix says otherwise
    local p = mix[l.id] or (l.building == nil and 1 or 0)
    l.target = math.min(1, p) * l.gain
    local d = l.target - l.cur
    local step = M.FADE * dt
    l.cur = l.cur + math.max(-step, math.min(step, d))
    local v = l.cur * (volume or 1) * m.duck
    if l.night then
      -- equal-power crossfade between the day and night arrangements
      local dayV, nightV = math.cos(k * math.pi / 2), math.sin(k * math.pi / 2)
      pcall(function() l.src:setVolume(v * dayV); l.night:setVolume(v * nightV) end)
    else
      pcall(function() l.src:setVolume(v) end)
    end
  end
end

-- Musical clock --------------------------------------------------------------------
-- Pitched sound effects are written on D; to sit in the music they're
-- transposed to the root of the chord that's playing (semitones from D, kept
-- within a tritone so they never sound far off). Progression: D A/C# Bm G D/F# G Em7 A.
M.CHORD_ROOTS = { 0, -5, -3, 5, 0, 5, 2, -5 }

--- Absolute musical time in beats since the soundtrack started (keeps counting
-- across loops). nil when no music is playing.
function M.beats(m)
  local l = m.layers[1]
  if not (m.playing and l) then return nil end
  local ok, pos = pcall(function() return l.src:tell("seconds") end)
  if not ok or not pos then return nil end
  meta = meta or require("assets.music.music")
  local loopLen = meta.loopSamples / meta.sampleRate
  if m.lastPos and pos < m.lastPos - loopLen / 2 then m.loops = (m.loops or 0) + 1 end
  m.lastPos = pos
  return ((m.loops or 0) * loopLen + pos) * meta.bpm / 60
end

--- Chord root offset (semitones from D) at absolute beat `b`.
function M.chordAt(b)
  meta = meta or require("assets.music.music")
  local per = meta.beatsPerBar or 4
  local roots = meta.chordRoots or M.CHORD_ROOTS
  local bar = math.floor(b / per) % (meta.beats / per)
  return roots[bar + 1]
end

function M.bpm() meta = meta or require("assets.music.music"); return meta.bpm end

--- Sound-effect snap grid in beats (a 16th note: 0.25 of a quarter, 0.5 of an eighth).
function M.grid() meta = meta or require("assets.music.music"); return meta.grid or 0.25 end

--- Which variant each layer is using (for the debug overlay / tests).
function M.describe(m)
  local out = {}
  for _, l in ipairs(m.layers) do out[#out + 1] = ("%s%d"):format(l.id:sub(1, 3), l.variant) end
  out[#out + 1] = ("night %.2f"):format(m.nightMix or 0)
  return table.concat(out, " ")
end

return M
