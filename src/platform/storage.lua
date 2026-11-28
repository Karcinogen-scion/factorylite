--- Crash-safe storage for settings, profile and runs (TECH.md §7, D24).
--
-- Values are plain Lua tables, serialised to Lua literals. Each record is
-- written to one of N rotating slots with a sequence number and checksum;
-- loading picks the newest slot whose checksum is intact, so a dead battery
-- in the middle of a write can only ever damage the slot being written.
--
-- The filesystem is injected (love.filesystem in the game, a table in tests).

local M = {}

-- Serialisation ------------------------------------------------------------------

local function isIdent(k)
  return type(k) == "string" and k:match("^[%a_][%w_]*$") ~= nil
end

local function ser(v, out)
  local t = type(v)
  if t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then error("cannot save non-finite number") end
    if math.floor(v) == v and math.abs(v) < 2 ^ 53 then out[#out + 1] = ("%d"):format(v)
    else out[#out + 1] = ("%.17g"):format(v) end
  elseif t == "string" then
    out[#out + 1] = ("%q"):format(v)
  elseif t == "boolean" then
    out[#out + 1] = v and "true" or "false"
  elseif t == "table" then
    out[#out + 1] = "{"
    local n = #v
    for i = 1, n do ser(v[i], out); out[#out + 1] = "," end
    local keys = {}
    for k in pairs(v) do
      if not (type(k) == "number" and k >= 1 and k <= n and math.floor(k) == k) then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
      if isIdent(k) then out[#out + 1] = k .. "=" else out[#out + 1] = "["; ser(k, out); out[#out + 1] = "]=" end
      ser(v[k], out)
      out[#out + 1] = ","
    end
    out[#out + 1] = "}"
  else
    error("cannot save a " .. t)
  end
end

function M.serialize(v)
  local out = {}
  ser(v, out)
  return table.concat(out)
end

function M.deserialize(s)
  local f, err = loadstring("return " .. s, "=save")
  if not f then return nil, err end
  setfenv(f, {})                        -- no access to anything: data only
  local ok, v = pcall(f)
  if not ok then return nil, v end
  return v
end

-- Adler-32 checksum (pure Lua, no bit ops needed).
function M.checksum(s)
  local a, b = 1, 0
  for i = 1, #s do
    a = (a + s:byte(i)) % 65521
    b = (b + a) % 65521
  end
  return b * 65536 + a
end

-- Slots ----------------------------------------------------------------------------

local MAGIC = "FLSAVE1"

local function slotName(name, i) return ("%s_%d.sav"):format(name, i) end

local function readSlot(fs, file)
  if not fs.getInfo(file) then return nil end
  local raw = fs.read(file)
  if not raw then return nil end
  local magic, seq, sum, payload = raw:match("^(%w+)\n(%d+)\n(%d+)\n(.*)$")
  if magic ~= MAGIC or not payload then return nil end
  if tonumber(sum) ~= M.checksum(payload) then return nil end
  local v = M.deserialize(payload)
  if v == nil then return nil end
  return tonumber(seq), v
end

--- Load the newest intact copy of record `name`. Returns value or nil.
function M.load(fs, name, slots)
  local bestSeq, best = -1, nil
  for i = 1, slots or 3 do
    local seq, v = readSlot(fs, slotName(name, i))
    if seq and seq > bestSeq then bestSeq, best = seq, v end
  end
  return best, bestSeq
end

--- Save `value` as record `name`, overwriting the oldest slot.
function M.save(fs, name, value, slots)
  slots = slots or 3
  -- first pass: newest sequence number across *all* slots
  local seqs, newest = {}, -1
  for i = 1, slots do
    seqs[i] = readSlot(fs, slotName(name, i))
    if seqs[i] and seqs[i] > newest then newest = seqs[i] end
  end
  -- target: an empty/corrupt slot if any, otherwise the oldest
  local target, oldestSeq = 1, math.huge
  for i = 1, slots do
    local seq = seqs[i] or -1
    if seq < oldestSeq then oldestSeq, target = seq, i end
  end
  local payload = M.serialize(value)
  local data = ("%s\n%d\n%d\n%s"):format(MAGIC, newest + 1, M.checksum(payload), payload)
  return fs.write(slotName(name, target), data)
end

--- Delete every slot of record `name`.
function M.clear(fs, name, slots)
  for i = 1, slots or 3 do
    local f = slotName(name, i)
    if fs.getInfo(f) then fs.remove(f) end
  end
end

return M
