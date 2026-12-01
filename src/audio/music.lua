--- Adaptive soundtrack (docs/MUSIC.md, D52/D54/D99/D100): the factory is the ensemble.
--
-- Every layer is a part written over one shared 16-bar song. The game plays the
-- notes itself from a small bank of recorded notes (src/audio/seq.lua); this
-- module decides how loud each layer is. Each layer fades with your distance from
-- the nearest *working* building of its group; the cello pulse always plays.
-- The variant of each layer is chosen per run, seeded by the run (D54).
-- Night: notes move over to the night instruments as it gets dark, the music slows
-- and gets simpler, and a choir comes in everywhere (D101). Minor: new
-- notes take their minor-key pitch near the Blight and in storms (D99).

local Rng = require("src.gen.rng")
local Seq = require("src.audio.seq")

local M = {}

M.NEAR, M.FAR = 3, 10        -- tiles: full volume within NEAR, silent beyond FAR
M.FADE = 1.5                 -- volume units per second (≈ 0.7 s fades)
M.NIGHT_FADE = 0.25          -- day <-> night arrangement change speed (per second)
M.MINOR_FADE = 0.35          -- major <-> minor change speed (per second; D99)
M.STINGER = 2.5              -- stinger level (D99)
M.NIGHT_TEMPO = 66 / 90      -- D101: at night the music slows from 90 to 66 dotted quarters a minute
M.NIGHT_GROUPS = 3           -- D101: at night only the nearest 3 building groups play
M.STING_DUCK = 0.6           -- the music under a stinger

local meta

local function getMeta()
  meta = meta or require("assets.music.music")
  return meta
end

--- Create the soundtrack for `seed` (variants are chosen from it).
function M.new(seed)
  getMeta()
  local m = { layers = {}, playing = false, volume = 1, duck = 1, nightMix = 0, minorMix = 0 }
  local rng = Rng.new(seed or 1)
  local variants, rests = {}, {}
  for _, L in ipairs(meta.layers) do
    rests[L.id] = L.rest
    local v = rng:int(0, meta.variants - 1)
    variants[L.id] = v
    m.layers[#m.layers + 1] = { id = L.id, buildings = L.buildings, always = L.always, cue = L.cue, gain = L.gain,
                                variant = v, cur = 0, target = 0 }
  end
  m.seq = Seq.new(variants, rests)
  return m
end

function M.start(m)
  if m.playing then return end
  m.lastT = love.timer and love.timer.getTime() or 0
  m.beat, m.rate = 0, 1
  m.playing = true
end

--- How fast the music runs now: 1 by day, NIGHT_TEMPO at night (D101).
function M.tempo(m)
  return m and m.rate or 1
end

--- Eighths per minute now.
function M.bpmNow(m)
  return M.bpm() * M.tempo(m)
end

function M.stop(m)
  Seq.stop(m.seq)
  m.playing = false
end

--- Distance (tiles) -> 0..1 presence, smooth.
function M.presence(dist, near, far)
  near, far = near or M.NEAR, far or M.FAR
  local k = (far - dist) / (far - near)
  k = math.max(0, math.min(1, k))
  return k * k * (3 - 2 * k)
end

--- mix: layer id -> 0..1 (presence etc. already folded in); night: 0..1 (darkness);
-- minor: 0..1, how far toward the minor key (near the Blight, in storms; D99).
function M.update(m, dt, mix, night, volume, minor)
  night, minor = night or 0, minor or 0
  local nd = night - m.nightMix                  -- the night arrangement comes in slowly
  m.nightMix = m.nightMix + math.max(-M.NIGHT_FADE * dt, math.min(M.NIGHT_FADE * dt, nd))
  if m.playing and love.timer then                 -- the clock runs at the tempo of the moment
    local now = love.timer.getTime()
    m.beat = m.beat + (now - m.lastT) * M.bpm() / 60 * m.rate
    m.lastT = now
    m.rate = 1 + (M.NIGHT_TEMPO - 1) * m.nightMix
  end
  local md = minor - m.minorMix
  m.minorMix = m.minorMix + math.max(-M.MINOR_FADE * dt, math.min(M.MINOR_FADE * dt, md))
  -- the music steps back a little while a stinger plays
  local stinging = m.seq and m.seq.sting and m.playing and M.beats(m) < m.seq.sting.untilT
  m.stingDuck = (m.stingDuck or 1) + ((stinging and M.STING_DUCK or 1) - (m.stingDuck or 1)) * math.min(1, dt * 6)
  local gains = { stinger = M.STINGER * (volume or 1) * m.duck }
  -- at night, fewer things at once: only the nearest few building groups (the Core's
  -- pad and melody are one group)
  local allowed
  if m.nightMix > 0.5 then
    local best = {}
    for _, l in ipairs(m.layers) do
      if l.buildings and (mix[l.id] or 0) > 0 then
        local key = l.buildings[1]
        best[key] = math.max(best[key] or 0, mix[l.id])
      end
    end
    local order = {}
    for key, p in pairs(best) do order[#order + 1] = { key = key, p = p } end
    table.sort(order, function(a, b) if a.p ~= b.p then return a.p > b.p end return a.key < b.key end)
    allowed = {}
    for i = 1, math.min(M.NIGHT_GROUPS, #order) do allowed[order[i].key] = true end
  end
  for _, l in ipairs(m.layers) do
    -- the beat carrier plays unless the mix says otherwise; everything else only when asked
    local p = mix[l.id] or (l.always and 1 or 0)      -- (cue layers: the game says from the weather etc.)
    if allowed and l.buildings and not allowed[l.buildings[1]] then p = 0 end
    l.target = math.min(1, p) * l.gain
    local d = l.target - l.cur
    local step = M.FADE * dt
    l.cur = l.cur + math.max(-step, math.min(step, d))
    gains[l.id] = l.cur * (volume or 1) * m.duck * m.stingDuck
  end
  if m.playing then Seq.update(m.seq, M.beats(m), M.bpmNow(m), gains, m.nightMix, m.minorMix) end
end

--- Play a stinger (D99) on the next beat. Returns true if it will play.
function M.stinger(m, name)
  if not (m and m.playing) then return false end
  return require("src.audio.seq").stinger(m.seq, name, M.beats(m))
end

-- Musical clock --------------------------------------------------------------------
-- Pitched sound effects are written on D; to sit in the music they're
-- transposed to the root of the chord that's playing (semitones from D, kept
-- within a tritone so they never sound far off). The minor key keeps the same roots.
M.CHORD_ROOTS = { 0, -5, -3, 5, 0, 5, 2, -5 }

--- Absolute musical time in beats (eighths) since the soundtrack started. nil when
-- no music is playing.
function M.beats(m)
  if not (m and m.playing and m.lastT and love.timer) then return nil end
  return m.beat + (love.timer.getTime() - m.lastT) * M.bpm() / 60 * m.rate
end

--- Chord root offset (semitones from D) at absolute beat `b`.
function M.chordAt(b)
  getMeta()
  local per = meta.beatsPerBar or 4
  local roots = meta.chordRoots or M.CHORD_ROOTS
  local bar = math.floor(b / per) % (meta.beats / per)
  return roots[bar + 1]
end

function M.bpm() return getMeta().bpm end

--- Sound-effect snap grid in beats (a 16th note: half an eighth).
function M.grid() return getMeta().grid or 0.25 end

--- Which variant each layer is using (for the debug overlay / tests).
function M.describe(m)
  local out = {}
  for _, l in ipairs(m.layers) do out[#out + 1] = ("%s%d"):format(l.id:sub(1, 3), l.variant) end
  out[#out + 1] = ("night %.2f tempo %.2f minor %.2f voices %d"):format(m.nightMix or 0, m.rate or 1, m.minorMix or 0,
                                                            m.seq and #m.seq.voices or 0)
  return table.concat(out, " ")
end

return M
