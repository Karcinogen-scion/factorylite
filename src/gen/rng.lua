--- Deterministic PRNG (xorshift32) so a seed always makes the same map on every
-- device (D23). Uses LuaJIT's `bit` library; LÖVE always runs LuaJIT.

local bit = require("bit")
local bxor, lshift, rshift, band = bit.bxor, bit.lshift, bit.rshift, bit.band

local Rng = {}
Rng.__index = Rng

local TWO32 = 4294967296

--- Any integer (|n| < 2^53) as a signed 32-bit value, wrapping, without tobit().
local function wrap32(n)
  n = n % TWO32                                -- 0 .. 2^32-1
  if n >= 2147483648 then n = n - TWO32 end
  return n
end
Rng.wrap32 = wrap32

--- (a * b) mod 2^32 as a signed 32-bit value, exactly, on every platform.
-- Every intermediate stays below 2^53, and nothing outside the signed 32-bit
-- range ever reaches the bit library. (The old hash fed bit.tobit products of
-- ~2^61. Its result is only defined within ±2^51: x86 LuaJIT wraps, but an ARM
-- build can clamp, which made every seed hash alike, so every run got the same
-- world on the RG Rotate. Playtest #2.)
local function mul32(a, b)
  a, b = a % TWO32, b % TWO32                 -- 0 .. 2^32-1 (exact: |a|, |b| < 2^53)
  local al, ah = a % 65536, math.floor(a / 65536)
  local lo = al * b                           -- < 2^48
  local hi = (ah * (b % 65536)) % 65536       -- the only part of ah * b that survives mod 2^32
  return wrap32(lo + hi * 65536)
end
Rng.mul32 = mul32

--- (a * K) mod 2^32, signed, for a constant 0 <= K < 2^32 given as its 16-bit halves
-- (kl, kh unused beyond kl). Same result as mul32, with less arithmetic: the hash
-- runs millions of times on a big map (Sandbox). `a` must already be a signed
-- 32-bit integer, so splitting it with the bit library is safe.
local function mulK(a, k, kl)
  local al, ah = band(a, 0xFFFF), rshift(a, 16)       -- 0 .. 65535 each
  return wrap32(al * k + ah * kl * 65536)             -- both terms < 2^48: exact
end

local K1, K2, K3 = 374761393, 668265263, 1274126177
local K1L, K2L, K3L = K1 % 65536, K2 % 65536, K3 % 65536
local I32 = 2147483648

--- Mix an integer (or two) into a well-spread 32-bit value.
function Rng.hash(a, b)
  b = b or 0
  local x, y
  if a >= -I32 and a < I32 and a == math.floor(a) then x = mulK(a, K1, K1L) else x = mul32(a, K1) end
  if b >= -I32 and b < I32 and b == math.floor(b) then y = mulK(b, K2, K2L) else y = mul32(b, K2) end
  local h = wrap32(x + y)
  h = bxor(h, rshift(h, 13))
  h = mulK(h, K3, K3L)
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
