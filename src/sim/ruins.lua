--- Ruins (D79/D80): restoring old-world buildings in stages. Pure Lua.
-- A ruin is an entity (type "ruin", e.ruin = its kind in data/ruins.lua) with
-- e.stage = stages finished (0 ruined, 1 cleared, 2 restored, 3 improved) and
-- e.got = items delivered toward the next stage. It takes deliveries like the
-- Core: from belts and machine spouts, or from the Core when you press Y.
-- Finished stages are queued in f.ruinEvents for the play state.

local Factory = require("src.sim.factory")
local DEFS = require("data.ruins")

local M = {}

M.DEFS = DEFS
M.RESTORED = 2          -- the stage that restores it (and earns the Victory Point)

function M.def(e) return DEFS[e.ruin] end

--- The stage being worked on (nil when every stage is done).
function M.nextStage(e)
  local d = DEFS[e.ruin]
  local st = d and d.stages[(e.stage or 0) + 1]
  if not st or not e.scale or e.scale == 1 then return st end
  local needs = {}                                 -- D113: costs grow in later levels
  for id, n in pairs(st.needs) do needs[id] = math.ceil(n * e.scale) end
  return { name = st.name, needs = needs }
end

--- The stage that restores it: REBUILD (2) for a ruin, the last stage for a Landmark (D92).
function M.restoredAt(e)
  local d = DEFS[e.ruin]
  return d and d.landmark and #d.stages or M.RESTORED
end

function M.restored(e) return (e.stage or 0) >= M.restoredAt(e) end
function M.isLandmark(e) local d = DEFS[e.ruin]; return d and d.landmark == true end

--- How many more of `id` the current stage needs.
function M.need(e, id)
  local st = M.nextStage(e)
  if not st or not st.needs[id] then return 0 end
  return st.needs[id] - ((e.got or {})[id] or 0)
end

local function finishIfDone(f, e)
  local st = M.nextStage(e)
  if not st then return end
  for id, n in pairs(st.needs) do if ((e.got or {})[id] or 0) < n then return end end
  e.stage = (e.stage or 0) + 1
  e.got = {}
  local d = DEFS[e.ruin]
  for id, n in pairs((d.gives or {})[e.stage] or {}) do f.kits[id] = (f.kits[id] or 0) + n end   -- D89
  f.ruinEvents = f.ruinEvents or {}
  f.ruinEvents[#f.ruinEvents + 1] = { kind = "ruin", e = e, stage = e.stage }
  f.version = f.version + 1
end

--- A restored ruin that makes something (the Apothecary, D86): how many more of
-- `id` it would hold for that (two batches' worth).
function M.wantsForMaking(e, id)
  local d = DEFS[e.ruin]
  if not (d and d.makes and M.restored(e)) then return 0 end
  local want = d.makes.inputs[id]
  if not want then return 0 end
  return want * 2 - ((e.inbuf or {})[id] or 0)
end

--- One item arrives (from a belt or a spout). Returns true if it was wanted.
function M.accept(f, e, id)
  if M.need(e, id) <= 0 then
    if M.wantsForMaking(e, id) > 0 then
      e.inbuf = e.inbuf or {}
      e.inbuf[id] = (e.inbuf[id] or 0) + 1
      return true
    end
    return false
  end
  e.got = e.got or {}
  e.got[id] = (e.got[id] or 0) + 1
  finishIfDone(f, e)
  return true
end

--- Give what the Core has toward the current stage. Returns how many items moved.
function M.giveFromCore(f, e)
  local st = M.nextStage(e)
  local moved = 0
  local d = DEFS[e.ruin]
  if d.makes and M.restored(e) then                 -- what it makes, from the Core too
    e.inbuf = e.inbuf or {}
    for id in pairs(d.makes.inputs) do
      local n = math.min(M.wantsForMaking(e, id), Factory.count(f, id))
      if n > 0 and Factory.takeItem(f, id, n) then e.inbuf[id] = (e.inbuf[id] or 0) + n; moved = moved + n end
    end
  end
  if not st then return moved end
  e.got = e.got or {}
  for id in pairs(st.needs) do
    local n = math.min(M.need(e, id), Factory.count(f, id))
    if n > 0 and Factory.takeItem(f, id, n) then
      e.got[id] = (e.got[id] or 0) + n
      moved = moved + n
    end
  end
  finishIfDone(f, e)
  return moved
end

local function list(f)
  local out = {}
  for _, e in pairs(f.entities) do if e.ruin then out[#out + 1] = e end end   -- (D92: Landmarks too)
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end
M.list = list

--- Counts: restored ruins, and all ruins on the map (not Landmarks).
function M.count(f)
  local r, n = 0, 0
  for _, e in ipairs(list(f)) do
    if M.isLandmark(e) then goto continue end
    n = n + 1
    if M.restored(e) then r = r + 1 end
    ::continue::
  end
  return r, n
end

--- Rewards that run all the time: the greenhouse's seeds, the observatory's
-- research speed, the pump house's watering, the apothecary's brewing. (A water
-- wheel's power goes through Power Poles: src/sim/power.lua, D89.)
function M.update(f, dt)
  local rate = 1
  for _, e in ipairs(list(f)) do
    local d, st = DEFS[e.ruin], e.stage or 0
    if d.seeds and d.seeds[st] then
      e.seedT = (e.seedT or 0) + dt
      if e.seedT >= d.seeds[st] then e.seedT = e.seedT - d.seeds[st]; if Factory.room(f, "pip_seed") > 0 then Factory.addItem(f, "pip_seed", 1) end end
    end
    if d.research and d.research[st] then rate = math.max(rate, d.research[st]) end
    if d.makes and d.makes.time[st] then           -- the Apothecary brews into the Core (D86)
      e.inbuf = e.inbuf or {}
      local ready = true
      for id, n in pairs(d.makes.inputs) do if (e.inbuf[id] or 0) < n then ready = false end end
      if ready then
        e.brewT = (e.brewT or 0) + dt
        if e.brewT >= d.makes.time[st] then
          e.brewT = 0
          for id, n in pairs(d.makes.inputs) do e.inbuf[id] = e.inbuf[id] - n end
          Factory.addItem(f, d.makes.item, 1)
          f.ruinEvents = f.ruinEvents or {}
          f.ruinEvents[#f.ruinEvents + 1] = { kind = "made", e = e, item = d.makes.item }
        end
      else
        e.brewT = 0
      end
    end
    if d.waters and d.waters[st] then                -- the Pump House: farmland around it stays wet
      e.waterT = (e.waterT or 0) + dt
      if e.waterT >= 2 then
        e.waterT = 0
        local Farm = require("src.sim.farm")
        local r, cx, cy = d.waters[st], e.x + 1.5, e.y + 1.5
        for y = math.floor(cy - r), math.ceil(cy + r) do
          for x = math.floor(cx - r), math.ceil(cx + r) do
            if (x + 0.5 - cx) ^ 2 + (y + 0.5 - cy) ^ 2 <= r * r and Farm.tile(f, x, y) then
              Farm.water(f, x, y, function() return true end)
            end
          end
        end
      end
    end
  end
  if f.research then f.research.coreRate = rate end
end

return M
