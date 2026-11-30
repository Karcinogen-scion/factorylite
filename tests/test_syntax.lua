-- Every Lua file compiles (catches syntax errors in files the other tests never
-- load, like the play state and the UI).
local T = {}

T["every Lua file in the game compiles"] = function(t)
  local p = io.popen("find src data main.lua conf.lua -name '*.lua' 2>/dev/null")
  local n = 0
  for path in p:lines() do
    local f, err = loadfile(path)
    t.ok(f, err)
    n = n + 1
  end
  p:close()
  t.ok(n > 40, "found the game's files: " .. n)
end

return T
