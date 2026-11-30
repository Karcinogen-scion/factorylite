-- D81: buildings, recipes and mechanics are the same in every level. A level is a
-- map, a research tree, a story and its goals; it never sets its own buildings,
-- recipes, ores, machine speeds, ore richness or Blight tuning.
local BUILDINGS = require("data.buildings")
local ITEMS = require("data.items")
local R = require("data.recipes")
local CATALOG = require("data.catalog")
local TECH = require("data.research")
local Catalog = require("src.game.catalog")

local T = {}

local FORBIDDEN = { "buildings", "minable", "hotbar", "machineSpeed", "richBands", "threats", "coreResearch",
                    "coreItem", "recipes", "kits", "speed" }

local function levels()
  local SB = require("data.levels.sandbox")
  return {
    level00 = require("data.levels.level00"), level01 = require("data.levels.level01"),
    level02 = require("data.levels.level02"), freeplay = SB.level(SB.defaults()),
  }
end

T["no level sets its own buildings, recipes or mechanics"] = function(t)
  for name, lv in pairs(levels()) do
    for _, k in ipairs(FORBIDDEN) do t.eq(lv[k], nil, name .. " sets '" .. k .. "'") end
  end
end

T["every buildable building is in the one catalog, once"] = function(t)
  local seen = {}
  for _, b in ipairs(CATALOG) do
    t.ok(BUILDINGS[b.id], "catalog lists an unknown building: " .. b.id)
    t.ok(not seen[b.id], "listed twice: " .. b.id)
    seen[b.id] = true
  end
  for id, def in pairs(BUILDINGS) do
    if def.kit then t.ok(seen[id], id .. " has a kit but isn't in data/catalog.lua") end
  end
end

T["every recipe uses real items, and the Fabricator can make every kit"] = function(t)
  local function real(id) return ITEMS[id] or (id:match("^kit:(.+)$") and BUILDINGS[id:match("^kit:(.+)$")]) end
  for machine, list in pairs(R) do
    if type(list) == "table" and type(list[1]) == "table" then
      for _, r in ipairs(list) do
        t.ok(real(r.output), machine .. ": unknown output " .. tostring(r.output))
        for id in pairs(r.inputs or {}) do t.ok(real(id), machine .. ": unknown input " .. id) end
      end
    end
  end
  local fab = {}
  for _, r in ipairs(R.fabricator) do fab[r.output] = true end
  for _, b in ipairs(CATALOG) do t.ok(fab["kit:" .. b.id], "no Fabricator recipe for " .. b.id) end
end

T["research pays in real items, and unlocks only real buildings or recipe keys"] = function(t)
  -- unlock keys that aren't buildings: recipes research opens up, and Long Suction's Reach
  local recipeKeys = { copper_plate = true, gear = true, minerals = true, salt = true, sprout_seed = true, grass_seed = true,
                       long_suction = true, riverbank_sample = true }
  for id, tech in pairs(TECH) do
    if tech.seed then t.ok(ITEMS[tech.seed], id .. " pays in an unknown item " .. tech.seed) end
    for _, u in ipairs(tech.unlocks or {}) do
      t.ok(BUILDINGS[u] or recipeKeys[u], id .. " unlocks an unknown thing: " .. u)
    end
  end
end

T["what a level offers grows with its research cap, from the same catalog"] = function(t)
  local l0, l1, l2 = Catalog.buildings(0), Catalog.buildings(1), Catalog.buildings(2)
  t.ok(#l0 < #l1 and #l1 < #l2)
  for i, id in ipairs(l0) do t.eq(l1[i], id, "Level 1 starts with Level 0's buildings") end
  local m = Catalog.minable({})
  t.ok(m[1] and m[2] and m[3] and not m[4] and not m[5], "copper and salt need research")
  t.ok(Catalog.minable({ copper_plate = true })[4])
end

T["recipes have at most 3 ingredients, and no more than the machine's back is wide (D84)"] = function(t)
  for machine, list in pairs(R) do
    if type(list) == "table" and type(list[1]) == "table" and BUILDINGS[machine] then
      for _, r in ipairs(list) do
        local n = 0
        for _ in pairs(r.inputs or {}) do n = n + 1 end
        t.ok(n <= 3, machine .. " " .. r.id .. ": " .. n .. " ingredients")
        t.ok(n <= BUILDINGS[machine].size, machine .. " " .. r.id .. ": " .. n .. " ingredients but a "
             .. BUILDINGS[machine].size .. "-wide back")
      end
    end
  end
  for id, def in pairs(BUILDINGS) do                 -- kits are made in the (3-wide) Fabricator
    local n = 0
    for _ in pairs(def.kit or {}) do n = n + 1 end
    t.ok(n <= 3, id .. " kit has " .. n .. " ingredients")
  end
end

T["every Nature Sample is a seed + a Stone Brick (the pot) + one intermediate (D83)"] = function(t)
  for _, r in ipairs(R.fabricator) do
    if r.output:match("_sample$") then
      local n, seed = 0, false
      for id in pairs(r.inputs) do n = n + 1; if id:match("_seed$") then seed = true end end
      t.eq(n, 3, r.output .. " has three ingredients")
      t.ok(seed, r.output .. " starts from a seed")
      t.eq(r.inputs.stone_brick, 1, r.output .. " has its Stone Brick pot")
    end
  end
end

T["every research node is paid in a Nature Sample (D82), except the tutorial's one Victory"] = function(t)
  for id, tech in pairs(TECH) do
    if tech.cost > 0 and tech.level >= 1 then
      t.ok(tech.seed and tech.seed:match("_sample$"), id .. " is paid in " .. tostring(tech.seed))
      local made = false
      for _, r in ipairs(R.fabricator) do if r.output == tech.seed then made = true end end
      t.ok(made, tech.seed .. " has a Fabricator recipe")
    end
  end
end

return T
