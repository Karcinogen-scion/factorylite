--- Water (D63, docs/AGRICULTURE.md). Pure Lua.
--
-- Pipes join into NETWORKS. A network works like one long chest of water:
-- every pipe tile adds CAP of room, and the water isn't anywhere in particular,
-- there's just an amount. Pumps (on the shore) fill it; anything connected
-- takes from it: Irrigators, and the Core for watering by hand.
--
-- Underground pipes (pipe_ug) work like Factorio's: one faces into the ground
-- (its `rot`), and pairs with the first underground pipe facing back at it
-- within MAX_GAP tiles in a straight line; only its back side joins pipes.
-- Buildings join a network when one of their tiles touches a pipe's open side.

local World = require("src.sim.world")
local Factory = require("src.sim.factory")

local M = {}

M.CAP = 50                 -- water per pipe tile
M.PUMP_RATE = 20           -- water per second from a pump on the shore
M.MAX_GAP = 5              -- tiles between a pair of underground pipes
M.IRRIGATOR_RANGE = 2      -- tiles
M.IRRIGATE_EVERY = 0.25    -- s between tiles an irrigator waters
M.PIPES = { pipe = true, pipe_ug = true }
M.MEMBERS = { water_pump = true, irrigator = true, core = true }

local DIRS = World.DIRS

--- The underground pipe paired with `e` (or nil).
function M.partner(f, e)
  local d = DIRS[e.rot + 1]
  for k = 1, M.MAX_GAP + 1 do
    local o = Factory.at(f, e.x + d[1] * k, e.y + d[2] * k)
    if o and o.type == "pipe_ug" then
      if o.rot == (e.rot + 2) % 4 then return o end
    end
  end
  return nil
end

--- Can a pipe entity `e` connect toward side `side` (0..3)?
local function opensTo(e, side)
  if e.type == "pipe" then return true end
  return side == (e.rot + 2) % 4                -- underground: only its back
end

--- Pipe neighbours of a pipe entity.
local function pipeNeighbours(f, e)
  local out = {}
  for side = 0, 3 do
    if opensTo(e, side) then
      local d = DIRS[side + 1]
      local o = Factory.at(f, e.x + d[1], e.y + d[2])
      if o and M.PIPES[o.type] and opensTo(o, (side + 2) % 4) then out[#out + 1] = o end
    end
  end
  if e.type == "pipe_ug" then
    local p = M.partner(f, e)
    if p then out[#out + 1] = p end
  end
  return out
end

-- Save each network's amount back onto its pipes (so a rebuild can share it out).
local function writeBack(f)
  for _, net in ipairs(f.water and f.water.nets or {}) do
    local per = #net.pipes > 0 and net.amount / #net.pipes or 0
    for _, p in ipairs(net.pipes) do p.water = per end
  end
end

--- (Re)build networks when the layout changes.
function M.build(f)
  local st = f.water or { nets = {}, version = -1, netOf = {} }
  f.water = st
  if st.version == f.version then return st end
  writeBack(f)
  st.nets, st.netOf = {}, {}
  for _, e in ipairs(Factory.list(f)) do
    if M.PIPES[e.type] and not st.netOf[e.id] then
      local net = { pipes = {}, members = {}, amount = 0 }
      local stack = { e }
      st.netOf[e.id] = net
      while #stack > 0 do
        local p = table.remove(stack)
        net.pipes[#net.pipes + 1] = p
        net.amount = net.amount + (p.water or 0)
        for _, o in ipairs(pipeNeighbours(f, p)) do
          if not st.netOf[o.id] then st.netOf[o.id] = net; stack[#stack + 1] = o end
        end
      end
      net.cap = #net.pipes * M.CAP
      net.amount = math.min(net.amount, net.cap)
      st.nets[#st.nets + 1] = net
    end
  end
  -- buildings touching an open pipe side join that pipe's network
  for _, net in ipairs(st.nets) do
    for _, p in ipairs(net.pipes) do
      for side = 0, 3 do
        if opensTo(p, side) then
          local d = DIRS[side + 1]
          local o = Factory.at(f, p.x + d[1], p.y + d[2])
          if o and M.MEMBERS[o.type] and not st.netOf[o.id] then
            st.netOf[o.id] = net
            net.members[#net.members + 1] = o
          end
        end
      end
    end
  end
  st.version = f.version
  return st
end

function M.netOf(f, e)
  local st = M.build(f)
  return st.netOf[e.id]
end

--- Take `n` water from a network. Returns true if there was enough.
function M.take(net, n)
  if not net or net.amount < n then return false end
  net.amount = net.amount - n
  return true
end

--- The network the Core is connected to (for watering by hand), or nil.
function M.coreNet(f)
  return f.core and M.netOf(f, f.core) or nil
end

--- A water source for Farm.water: the Core's network.
function M.coreSource(f)
  return function(n) return M.take(M.coreNet(f), n) end
end

--- Is (x, y) next to water? (where a pump can go)
function M.shore(f, x, y)
  for _, d in ipairs(DIRS) do
    if World.tile(f.world, x + d[1], y + d[2]) == World.WATER then return true end
  end
  return false
end

-- Irrigators water the nearest dry farmland within range.
local function irrigate(f, e, net, dt)
  e.irrT = (e.irrT or 0) - dt
  if e.irrT > 0 then return end
  e.irrT = M.IRRIGATE_EVERY
  local Farm = require("src.sim.farm")
  local best, bd
  local r = M.IRRIGATOR_RANGE
  for y = e.y - r, e.y + r do
    for x = e.x - r, e.x + r do
      local t = Farm.tile(f, x, y)
      if t and not t.wet then
        local dd = (x - e.x) ^ 2 + (y - e.y) ^ 2
        if not bd or dd < bd then best, bd = { x, y }, dd end
      end
    end
  end
  if not best then e.status = "idle"; return end
  if Farm.water(f, best[1], best[2], function(n) return M.take(net, n) end) then
    e.status = "working"
    e.lastWater = best
  else
    e.status = "nofuel"                          -- (the panel says "no water")
  end
end

--- Pumps fill their networks; irrigators water farmland.
function M.update(f, dt)
  local st = M.build(f)
  for _, net in ipairs(st.nets) do
    for _, m in ipairs(net.members) do
      if m.type == "water_pump" then
        if M.shore(f, m.x, m.y) and net.amount < net.cap then
          net.amount = math.min(net.cap, net.amount + M.PUMP_RATE * dt)
          m.status = "working"
        else
          m.status = M.shore(f, m.x, m.y) and "idle" or "noore"
        end
      elseif m.type == "irrigator" then
        irrigate(f, m, net, dt)
      end
    end
  end
  for _, e in pairs(f.entities) do                 -- pumps/irrigators with no pipe
    if (e.type == "water_pump" or e.type == "irrigator") and not st.netOf[e.id] then e.status = "starved" end
  end
end

--- Before saving: write each network's water onto its pipes (saved with them).
function M.prepareSave(f) writeBack(f) end

return M
