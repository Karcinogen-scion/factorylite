--- Recipe lines for ratio planning (D63): "2 Plate → 1 Seed · 4 s".

local BUILDINGS = require("data.buildings")

local M = {}

local SHORT = { iron_ore = "Iron Ore", iron_plate = "Plate", coal = "Coal", stone = "Stone",
                pip_seed = "Seed", copper_ore = "Copper Ore", copper_plate = "Copper",
                sprout_seed = "Sprout", grass_seed = "Grass Seed", salt_rock = "Salt Rock" }

function M.name(id)
  local kit = id:match("^kit:(.+)$")
  if kit then return BUILDINGS[kit].name end
  return SHORT[id] or (id:gsub("_", " "):gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end))
end

local function fmtTime(t)
  if t == math.floor(t) then return ("%d s"):format(t) end
  return ("%.1f s"):format(t)
end

--- Just what goes in, and how long (playtest #7: the name and icon already say what comes out).
function M.inputs(inputs, time)
  local parts, keys = {}, {}
  for id in pairs(inputs or {}) do keys[#keys + 1] = id end
  table.sort(keys)
  for _, id in ipairs(keys) do parts[#parts + 1] = ("%d %s"):format(inputs[id], M.name(id)) end
  return ("%s · %s"):format(#parts > 0 and table.concat(parts, " + ") or "Free", fmtTime(time))
end

--- inputs: item -> count (may be empty); output item, its count, seconds.
function M.line(inputs, output, outN, time)
  local parts = {}
  local keys = {}
  for id in pairs(inputs or {}) do keys[#keys + 1] = id end
  table.sort(keys)
  for _, id in ipairs(keys) do parts[#parts + 1] = ("%d %s"):format(inputs[id], M.name(id)) end
  local lhs = #parts > 0 and (table.concat(parts, " + ") .. " → ") or "→ "
  return ("%s%d %s · %s"):format(lhs, outN or 1, M.name(output), fmtTime(time))
end

return M
