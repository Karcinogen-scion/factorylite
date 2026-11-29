--- Recipe lines for ratio planning (D63): "2 PLATE → 1 SEED · 4 S".

local BUILDINGS = require("data.buildings")

local M = {}

local SHORT = { iron_ore = "IRON ORE", iron_plate = "PLATE", coal = "COAL", stone = "STONE",
                pip_seed = "SEED", copper_ore = "COPPER ORE", copper_plate = "COPPER",
                sprout_seed = "SPROUT", grass_seed = "GRASS SEED", salt_rock = "SALT ROCK" }

function M.name(id)
  local kit = id:match("^kit:(.+)$")
  if kit then return BUILDINGS[kit].name .. " KIT" end
  return SHORT[id] or id:upper():gsub("_", " ")
end

local function fmtTime(t)
  if t == math.floor(t) then return ("%d S"):format(t) end
  return ("%.1f S"):format(t)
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
