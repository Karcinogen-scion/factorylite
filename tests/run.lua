--- Headless test runner. Plain LuaJIT, no LÖVE needed:
--   luajit tests/run.lua            run every tests/test_*.lua
--   luajit tests/run.lua input      run only files whose name contains "input"
--
-- A test file returns a table of name -> function. Use the helpers on `t`.

package.path = "./?.lua;./?/init.lua;" .. package.path

local filter = arg and arg[1]

local t = {}
function t.eq(actual, expected, msg)
  if actual ~= expected then
    error(("%sexpected %s, got %s"):format(msg and (msg .. ": ") or "", tostring(expected), tostring(actual)), 2)
  end
end
function t.ok(cond, msg)
  if not cond then error(msg or "expected a true value", 2) end
end
function t.near(actual, expected, eps, msg)
  if math.abs(actual - expected) > (eps or 1e-9) then
    error(("%sexpected ~%s, got %s"):format(msg and (msg .. ": ") or "", tostring(expected), tostring(actual)), 2)
  end
end

local function listTests()
  local files = {}
  local p = io.popen('ls tests/test_*.lua 2>/dev/null')
  for line in p:lines() do files[#files + 1] = line end
  p:close()
  table.sort(files)
  return files
end

local passed, failed = 0, 0
for _, file in ipairs(listTests()) do
  if not filter or file:find(filter, 1, true) then
    local suite = dofile(file)
    local names = {}
    for name in pairs(suite) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
      local ok, err = pcall(suite[name], t)
      if ok then
        passed = passed + 1
      else
        failed = failed + 1
        print(("FAIL %s :: %s\n     %s"):format(file, name, tostring(err)))
      end
    end
  end
end

print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
