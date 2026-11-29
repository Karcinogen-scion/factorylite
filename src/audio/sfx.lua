--- Sound effects: small pools of cloned sources, volume from settings, world
-- sounds quieter with distance from the camera.

local M = {}

local sounds = {}     -- name -> {base = Source, pool = {...}}
local loaded = false
local MAX_VOICES = 4

function M.load()
  if loaded then return end
  loaded = true
  if not (love.audio and love.audio.newSource) then return end
  local names = require("assets.sfx.sfx")
  for name in pairs(names) do
    local ok, src = pcall(love.audio.newSource, "assets/sfx/" .. name .. ".ogg", "static")
    if ok and src then sounds[name] = { base = src, pool = { src } } end
  end
end

--- Play `name` at `vol` (0..1, before the settings volume) and pitch `pitch`.
function M.play(name, vol, pitch, master, offset)
  M.load()
  local s = sounds[name]
  if not s then return end
  local voice
  for _, v in ipairs(s.pool) do
    if not v:isPlaying() then voice = v; break end
  end
  if not voice then
    if #s.pool >= MAX_VOICES then return end    -- too many at once: skip
    voice = s.base:clone()
    s.pool[#s.pool + 1] = voice
  end
  pcall(function()
    voice:setVolume((vol or 1) * (master or 1))
    voice:setPitch(pitch or 1)
    voice:seek(offset or 0, "seconds")
    voice:play()
  end)
end

-- Beat-synced sounds -------------------------------------------------------------
-- Factory sounds wait for the next grid step of the music (a 16th note) and are
-- transposed to the chord playing then, so the factory plays along. If a frame
-- boundary makes one a little late, it starts that far into its attack so it
-- still lands on the grid.
M.pending = {}
M.MAX_PENDING = 24

--- Queue `name` for the next grid step after beat `now` (grid in beats).
-- `semis`: extra semitones on top of the chord transposition (melodies, playtest).
function M.queue(name, vol, now, grid, pitched, master, semis)
  if #M.pending >= M.MAX_PENDING then return end
  local target = math.floor(now / grid + 1) * grid
  -- one of each sound per grid step: a busy factory makes a groove, not a roar
  for _, p in ipairs(M.pending) do
    if p.name == name and p.at == target and (p.semis or 0) == (semis or 0) then p.vol = math.max(p.vol, vol); return end
  end
  M.pending[#M.pending + 1] = { name = name, vol = vol, at = target, pitched = pitched, master = master, semis = semis }
end

--- Play queued sounds whose beat has arrived. `chordAt(beat)` -> semitones.
function M.flush(now, bpm, chordAt)
  local keep = {}
  for _, p in ipairs(M.pending) do
    if now >= p.at then
      local late = (now - p.at) * 60 / bpm
      if late < 0.08 then
        local pitch = p.pitched and 2 ^ ((chordAt(p.at) + (p.semis or 0)) / 12) or 1
        M.play(p.name, p.vol, pitch, p.master, late)
      end
    else
      keep[#keep + 1] = p
    end
  end
  M.pending = keep
end

--- A world sound at pixel (x, y), attenuated by distance from (cx, cy).
function M.at(name, x, y, cx, cy, vol, master)
  local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2) / 16
  if d > 12 then return end
  local att = 1 - d / 12
  M.play(name, (vol or 1) * att * att, 0.96 + math.random() * 0.08, master)
end

return M
