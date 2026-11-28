--- In-game tuning menu for the flight feel (hold SELECT, press START).
-- Lets us dial in the numbers together on the RG Rotate during playtesting.
--   D-pad up/down: pick a value   left/right: change it (hold to repeat)
--   A: reset the value            B: close

local U = require("src.ui.draw")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

-- target: "drone" or "camera"; step and min/max per value
M.ITEMS = {
  { "drone", "maxSpeed", "SPEED", 8, 32, 320, "%d" },
  { "drone", "boostMul", "BOOST X", 0.1, 1, 3, "%.1f" },
  { "drone", "accelTime", "ACCEL S", 0.01, 0.01, 0.6, "%.2f" },
  { "drone", "decelTime", "GLIDE S", 0.01, 0.01, 0.8, "%.2f" },
  { "drone", "snapDelay", "SNAP DELAY", 0.01, 0, 0.5, "%.2f" },
  { "drone", "snapSpeed", "SNAP BELOW", 2, 0, 64, "%d" },
  { "drone", "snapTime", "SNAP S", 0.01, 0.02, 0.5, "%.2f" },
  { "drone", "buildRange", "BUILD RANGE", 1, 1, 15, "%d" },
  { "camera", "smoothTime", "CAM FOLLOW S", 0.01, 0.01, 0.6, "%.2f" },
  { "camera", "lookAhead", "LOOK AHEAD", 0.25, 0, 6, "%.2f" },
  { "camera", "lookTime", "LOOK S", 0.05, 0.05, 2, "%.2f" },
}

function M.new(targets, defaults)
  return { open = false, sel = 1, targets = targets, defaults = defaults, rep = 0, repDir = 0 }
end

local function adjust(m, dir)
  local it = M.ITEMS[m.sel]
  local tbl = m.targets[it[1]]
  local v = tbl[it[2]] + dir * it[4]
  v = math.max(it[5], math.min(it[6], v))
  tbl[it[2]] = math.floor(v / it[4] + 0.5) * it[4]
end

function M.update(m, input, dt)
  if input:pressed("up") then m.sel = (m.sel - 2) % #M.ITEMS + 1 end
  if input:pressed("down") then m.sel = m.sel % #M.ITEMS + 1 end
  local dir = (input:down("right") and 1 or 0) - (input:down("left") and 1 or 0)
  if dir ~= m.repDir then
    m.repDir = dir
    m.rep = 0.25
    if dir ~= 0 then adjust(m, dir) end
  elseif dir ~= 0 then
    m.rep = m.rep - dt
    while m.rep <= 0 do adjust(m, dir); m.rep = m.rep + 0.05 end
  end
  if input:pressed("confirm") then
    local it = M.ITEMS[m.sel]
    m.targets[it[1]][it[2]] = m.defaults[it[1]][it[2]]
  end
  if input:pressed("cancel") then m.open = false end
end

function M.draw(m, fonts, viewW)
  local w, rowH = 176, 10
  local h = 18 + #M.ITEMS * rowH + 12
  local x, y = math.floor((viewW - w) / 2), 22
  U.window(x, y, w, h)
  U.text(fonts.text, "TUNING", x + 6, y + 5, C("leaf", 1))
  for i, it in ipairs(M.ITEMS) do
    local ry = y + 16 + (i - 1) * rowH
    if i == m.sel then U.rect(x + 2, ry - 1, w - 4, rowH, C("leaf", 4)) end
    local v = m.targets[it[1]][it[2]]
    local changed = math.abs(v - m.defaults[it[1]][it[2]]) > 1e-9
    U.text(fonts.text, it[3], x + 6, ry, C("ink", 0))
    local s = (it[7]):format(v)
    U.text(fonts.text, s, x + w - 6 - fonts.text:getWidth(s), ry, changed and C("sun", 0) or C("ink", 2))
  end
  U.text(fonts.text, "A RESET  B CLOSE", x + 6, y + h - 11, C("ink", 2))
end

return M
