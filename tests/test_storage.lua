local Storage = require("src.platform.storage")

-- in-memory stand-in for love.filesystem
local function memfs()
  local files = {}
  return {
    files = files,
    getInfo = function(f) return files[f] and { type = "file" } or nil end,
    read = function(f) return files[f] end,
    write = function(f, d) files[f] = d; return true end,
    remove = function(f) files[f] = nil; return true end,
  }
end

local T = {}

T["round-trips nested tables"] = function(t)
  local v = { level = 1, name = "first light", list = { 1, 2.5, -3 }, flags = { a = true, b = false },
              ["odd key"] = "x", [10] = "sparse" }
  local back = Storage.deserialize(Storage.serialize(v))
  t.eq(back.level, 1); t.eq(back.name, "first light"); t.eq(back.list[2], 2.5); t.eq(back.list[3], -3)
  t.eq(back.flags.a, true); t.eq(back.flags.b, false); t.eq(back["odd key"], "x"); t.eq(back[10], "sparse")
end

T["deserialize can't run code"] = function(t)
  local v, err = Storage.deserialize("os.exit(1)")
  t.eq(v, nil)
  local v2 = Storage.deserialize("(function() return os end)()")
  t.eq(v2, nil, "no access to globals")
end

T["save then load"] = function(t)
  local fs = memfs()
  Storage.save(fs, "run", { x = 1 })
  local v = Storage.load(fs, "run")
  t.eq(v.x, 1)
end

T["newest wins and slots rotate"] = function(t)
  local fs = memfs()
  for i = 1, 5 do Storage.save(fs, "run", { n = i }) end
  t.eq(Storage.load(fs, "run").n, 5)
  local count = 0
  for _ in pairs(fs.files) do count = count + 1 end
  t.eq(count, 3, "only 3 slots on disk")
end

T["a corrupted newest slot falls back to the previous save"] = function(t)
  local fs = memfs()
  Storage.save(fs, "run", { n = 1 })
  Storage.save(fs, "run", { n = 2 })
  -- simulate a write cut off by a dead battery: find the newest slot and truncate it
  for name, data in pairs(fs.files) do
    if data:find("n=2") then fs.files[name] = data:sub(1, #data - 4) end
  end
  t.eq(Storage.load(fs, "run").n, 1)
end

T["an empty early slot never makes a new save look older"] = function(t)
  local fs = memfs()
  for i = 1, 4 do Storage.save(fs, "run", { n = i }) end
  fs.files["run_1.sav"] = nil              -- e.g. slot 1 lost
  Storage.save(fs, "run", { n = 99 })
  t.eq(Storage.load(fs, "run").n, 99)
end

T["clear removes all slots"] = function(t)
  local fs = memfs()
  Storage.save(fs, "run", { n = 1 }); Storage.save(fs, "run", { n = 2 })
  Storage.clear(fs, "run")
  t.eq(Storage.load(fs, "run"), nil)
end

return T
