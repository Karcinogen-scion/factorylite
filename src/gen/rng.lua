--- Deterministic PRNG (xorshift32) so a seed always makes the same map on every
-- device (D23). Uses LuaJIT's `bit` library; LÖVE always runs LuaJIT.

local bit = require("bit")
local bxor, lshift, rshift, band, tobit = bit.bxor, bit.lshift, bit.rshift, bit.band, bit.tobit

local Rng = {}
Rng.__index = Rng

--- Mix an integer (or two) into a well-spread 32-bit value.
function Rng.hash(a, b)
  local h = tobit(a * 374761393 + (b or 0) * 668265263)
  h = bxor(h, rshift(h, 13))
  h = tobit(h * 1274126177)
  h = bxor(h, rshift(h, 16))
  return h
end

function Rng.new(seed)
  local s = Rng.hash(seed or 1, 0x9E37)
  if s == 0 then s = 0x6D2B79F5 end
  return setmetatable({ s = s }, Rng)
end

local function step(self)
  local x = self.s
  x = bxor(x, lshift(x, 13))
  x = bxor(x, rshift(x, 17))
  x = bxor(x, lshift(x, 5))
  self.s = x
  return x
end

--- Float in [0, 1).
function Rng:random()
  return band(step(self), 0x7FFFFFFF) / 2147483648
end

--- Integer in [a, b] inclusive.
function Rng:int(a, b)
  return a + math.floor(self:random() * (b - a + 1))
end

function Rng:range(a, b)
  return a + self:random() * (b - a)
end

return Rng
