--- Electricity (D89). Pure Lua.
--
-- Power only travels along Power Poles. A pole links to every pole within its
-- `wire` range (centre to centre), and links anything with a footprint within
-- `reach` tiles of it (its 5x5 square) into the same network: generators (Wind
-- Turbines; restored Old Water Wheels), Batteries and electric machines. There is
-- no radius from generators themselves.
--
-- Each tick a network's supply (generators) meets its demand (electric machines
-- that want to work). Spare power charges its Batteries; a shortfall is drawn from
-- them. Machines run at the share of their demand that's met (e.powerRatio).
-- f.wind (set by the weather, 1 if none) scales Wind Turbines.

local Factory = require("src.sim.factory")

local M = {}

M.REBUILD_EVERY = 1.0     -- s between network rebuilds (and straight away when something changes)

--- Power a generator makes right now.
function M.genOf(f, e)
  local def = Factory.def(e.type)
  if def.gen then return def.gen * (f.wind or 1) end
  if e.type == "ruin" then
    local d = require("data.ruins")[e.ruin]
    if d and d.power then return d.power[e.stage or 0] or 0 end
  end
  return 0
end

local function isPart(e)
  local def = Factory.def(e.type)
  if def.power or def.gen or def.store then return true end
  if e.type == "ruin" then
    local d = require("data.ruins")[e.ruin]
    return d and d.power ~= nil
  end
  return false
end

-- Does the square of `reach` around pole p touch entity e's footprint?
local function touches(p, reach, e)
  return e.x <= p.x + reach and e.x + e.size - 1 >= p.x - reach
     and e.y <= p.y + reach and e.y + e.size - 1 >= p.y - reach
end

--- Rebuild the networks: f.power = { nets = { {poles, parts}... } }, and e.net on each.
function M.rebuild(f)
  local poles, parts = {}, {}
  for _, e in pairs(f.entities) do
    e.net = nil
    if Factory.def(e.type).pole then poles[#poles + 1] = e elseif isPart(e) then parts[#parts + 1] = e end
  end
  table.sort(poles, function(a, b) return a.id < b.id end)
  table.sort(parts, function(a, b) return a.id < b.id end)
  -- poles into networks (flood fill along wires)
  local nets = {}
  for _, p in ipairs(poles) do
    if not p.net then
      local net = { poles = {}, parts = {} }
      nets[#nets + 1] = net
      p.net = #nets
      local stack = { p }
      while #stack > 0 do
        local q = table.remove(stack)
        net.poles[#net.poles + 1] = q
        local wq = Factory.def(q.type).pole.wire
        for _, o in ipairs(poles) do
          if not o.net then
            local wo = Factory.def(o.type).pole.wire
            local d2 = (o.x - q.x) ^ 2 + (o.y - q.y) ^ 2
            if d2 <= math.min(wq, wo) ^ 2 then o.net = #nets; stack[#stack + 1] = o end
          end
        end
      end
    end
  end
  -- the wires to draw: every pair of poles in range of each other
  local wires = {}
  for i = 1, #poles do
    local q = poles[i]
    local wq = Factory.def(q.type).pole.wire
    for j = i + 1, #poles do
      local o = poles[j]
      local w = math.min(wq, Factory.def(o.type).pole.wire)
      if (o.x - q.x) ^ 2 + (o.y - q.y) ^ 2 <= w * w then wires[#wires + 1] = { q, o } end
    end
  end
  -- everything else joins the first network whose pole reaches it
  for _, e in ipairs(parts) do
    for i, net in ipairs(nets) do
      for _, p in ipairs(net.poles) do
        if touches(p, Factory.def(p.type).pole.reach, e) then e.net = i; break end
      end
      if e.net then net.parts[#net.parts + 1] = e; break end
    end
  end
  f.power = { nets = nets, wires = wires, version = f.version, t = 0 }
end

--- Share power out for this tick. Call before machines run.
function M.update(f, dt)
  local P = f.power
  if not P or P.version ~= f.version or P.t >= M.REBUILD_EVERY then M.rebuild(f); P = f.power end
  P.t = P.t + dt
  for _, e in pairs(f.entities) do if Factory.def(e.type).power then e.powerRatio = 0 end end
  for _, net in ipairs(P.nets) do
    local supply, demand, bats = 0, 0, {}
    for _, e in ipairs(net.parts) do
      local def = Factory.def(e.type)
      if def.power then
        if e.wantsPower then demand = demand + def.power end
      elseif def.store then
        bats[#bats + 1] = e
        e.charge = e.charge or 0
      else
        supply = supply + M.genOf(f, e)
      end
    end
    local spare = (supply - demand) * dt
    local got = supply * dt
    if spare > 0 then                                -- charge the batteries
      for _, b in ipairs(bats) do
        local room = Factory.def(b.type).store - b.charge
        local put = math.min(room, spare)
        b.charge, spare = b.charge + put, spare - put
      end
    elseif spare < 0 then                            -- draw what's missing from them
      local need = -spare
      for _, b in ipairs(bats) do
        local take = math.min(b.charge, need)
        b.charge, need, got = b.charge - take, need - take, got + take
      end
    end
    net.supply, net.demand = supply, demand
    local stored, cap = 0, 0
    for _, b in ipairs(bats) do stored, cap = stored + b.charge, cap + Factory.def(b.type).store end
    net.stored, net.cap = stored, cap
    local ratio = demand > 0 and math.min(1, got / (demand * dt)) or 1
    net.ratio = ratio
    for _, e in ipairs(net.parts) do if Factory.def(e.type).power then e.powerRatio = ratio end end
  end
end

--- The network an entity is on (nil if none).
function M.netOf(f, e)
  return f.power and e.net and f.power.nets[e.net] or nil
end

return M
