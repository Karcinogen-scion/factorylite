local Gen = require("src.gen.worldgen")
local World = require("src.sim.world")
local Rng = require("src.gen.rng")
local level = require("data.levels.level01")

local function fingerprint(w)
  local h = 0
  for i = 1, w.w * w.h do
    h = Rng.hash(h, w.tiles[i] * 7 + w.ore[i] * 31 + (w.blightMap[i] and 101 or 0))
  end
  return h .. ":" .. #w.decor .. ":" .. w.core.x .. "," .. w.core.y
end

local T = {}

T["rng is deterministic and spread"] = function(t)
  local a, b = Rng.new(42), Rng.new(42)
  for _ = 1, 100 do t.eq(a:random(), b:random()) end
  local r, sum = Rng.new(7), 0
  for _ = 1, 10000 do
    local v = r:random()
    t.ok(v >= 0 and v < 1)
    sum = sum + v
  end
  t.near(sum / 10000, 0.5, 0.02, "mean")
  local hits = {}
  for _ = 1, 1000 do hits[r:int(1, 6)] = true end
  for i = 1, 6 do t.ok(hits[i], "int covers " .. i) end
end

T["same seed, same map"] = function(t)
  local a = Gen.generate(level, 12345)
  local b = Gen.generate(level, 12345)
  t.eq(fingerprint(a), fingerprint(b))
  local c = Gen.generate(level, 12346)
  t.ok(fingerprint(a) ~= fingerprint(c), "different seeds differ")
end

T["the hash never hands the bit library numbers outside 32 bits (ARM: same world bug)"] = function(t)
  -- bit.tobit & co. are only defined for 32-bit-sized inputs; an ARM build clamped
  -- the old hash's huge products, so every seed made the same map (playtest #2)
  local bit = require("bit")
  local saved, bad = {}, nil
  for _, f in ipairs({ "tobit", "bxor", "lshift", "rshift", "band", "bor" }) do
    local o = bit[f]
    saved[f] = o
    bit[f] = function(a, b)
      if a < -2 ^ 31 or a >= 2 ^ 31 or (b and (b < -2 ^ 31 or b >= 2 ^ 31)) then bad = bad or (f .. " got " .. a) end
      return o(a, b)
    end
  end
  package.loaded["src.gen.rng"], package.loaded["src.gen.noise"], package.loaded["src.gen.worldgen"] = nil, nil, nil
  local G = require("src.gen.worldgen")
  local seen, n = {}, 0
  for _, seed in ipairs({ 1, 42, 777, 123456, 999999 }) do
    local fp = fingerprint(G.generate(level, seed))
    if not seen[fp] then seen[fp] = true; n = n + 1 end
  end
  for f, o in pairs(saved) do bit[f] = o end
  package.loaded["src.gen.rng"], package.loaded["src.gen.noise"], package.loaded["src.gen.worldgen"] = nil, nil, nil
  t.eq(bad, nil, "out-of-range input")
  t.eq(n, 5, "five seeds, five different maps")
end

T["300 seeds all satisfy Level 1's guarantees"] = function(t)
  local retries = 0
  for seed = 1, 300 do
    local w = Gen.generate(level, seed)
    local ok, why = Gen.validate(level, w)
    t.ok(ok, "seed " .. seed .. ": " .. tostring(why))
    retries = retries + (w.attempts - 1)
  end
  t.ok(retries < 300, "most seeds succeed first try (retries: " .. retries .. ")")
end

T["core footprint is clear land"] = function(t)
  local w = Gen.generate(level, 99)
  for y = w.core.y, w.core.y + 2 do
    for x = w.core.x, w.core.x + 2 do
      t.ok(World.tile(w, x, y) ~= World.WATER)
      t.eq(World.ore(w, x, y), 0)
    end
  end
end

T["mask helper"] = function(t)
  local w = World.new(3, 3)
  World.setTile(w, 1, 0, World.WATER)   -- north of centre
  World.setTile(w, 0, 1, World.WATER)   -- west of centre
  local m = World.mask(w, 1, 1, function(x, y) return World.tile(w, x, y) == World.WATER end, false)
  t.eq(m, 1 + 8)
end


T["Level 2: 60 seeds all have a clean pocket, a creek that cuts the copper off, and salt (D70)"] = function(t)
  local level2 = require("data.levels.level02")
  local retries = 0
  for seed = 1, 60 do
    local w = Gen.generate(level2, seed * 13)
    local ok, why = Gen.validate(level2, w)
    t.ok(ok, "seed " .. seed .. ": " .. tostring(why))
    t.ok(w.creek and w.copperPocket, "creek and copper pocket")
    t.ok(not Gen.homeBank(w, w.copperPocket.x, w.copperPocket.y), "copper across the creek")
    retries = retries + (w.attempts - 1)
  end
  t.ok(retries < 30, "most seeds succeed first try (retries: " .. retries .. ")")
end
return T
