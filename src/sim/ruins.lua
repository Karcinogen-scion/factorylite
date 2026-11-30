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
  return d and d.stages[(e.stage or 0) + 1]
end

function M.restored(e) return (e.stage or 0) >= M.RESTORED end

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
  for _, e in pairs(f.entities) do if e.type == "ruin" then out[#out + 1] = e end end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end
M.list = list

--- Counts: restored ruins, and all ruins on the map.
function M.count(f)
  local r, n = 0, 0
  for _, e in ipairs(list(f)) do
    n = n + 1
    if M.restored(e) then r = r + 1 end
  end
  return r, n
end

M.POWER_EVERY = 1.0

--- Rewards that run all the time: the water wheel's power, the greenhouse's
-- seeds, the observatory's research speed.
function M.update(f, dt)
  f.ruinT = (f.ruinT or 0) + dt
  -- re-wire every second, and straight away when something is built or removed
  local repower = f.ruinT >= M.POWER_EVERY or f.powerVersion ~= f.version
  if repower then f.ruinT, f.powerVersion = 0, f.version end
  local Machines = require("src.sim.machines")
  local rate = 1
  local wheels = {}
  for _, e in ipairs(list(f)) do
    local d, st = DEFS[e.ruin], e.stage or 0
    if d.seeds and d.seeds[st] then
      e.seedT = (e.seedT or 0) + dt
      if e.seedT >= d.seeds[st] then e.seedT = e.seedT - d.seeds[st]; Factory.addItem(f, "pip_seed", 1) end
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
    if d.power and d.power[st] then wheels[#wheels + 1] = { e = e, p = d.power[st] } end
  end
  if f.research then f.research.coreRate = rate end
  if not repower then return end
  -- power: each restored wheel runs the nearest burning machines in range, up to its limit
  local burners = {}
  for _, e in pairs(f.entities) do
    e.powered = nil
    local def = Factory.def(e.type)
    if def.smog and Machines.isMachine(e) then burners[#burners + 1] = e end
  end
  for _, w in ipairs(wheels) do
    local cx, cy = w.e.x + w.e.size / 2, w.e.y + w.e.size / 2
    local near = {}
    for _, e in ipairs(burners) do
      if not e.powered then
        local d = math.sqrt((e.x + e.size / 2 - cx) ^ 2 + (e.y + e.size / 2 - cy) ^ 2)
        if d <= w.p.radius then near[#near + 1] = { e = e, d = d } end
      end
    end
    table.sort(near, function(a, b) return a.d < b.d or (a.d == b.d and a.e.id < b.e.id) end)
    for i = 1, math.min(#near, w.p.machines) do near[i].e.powered = true end
  end
end

return M
