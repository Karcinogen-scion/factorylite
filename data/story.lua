--- The story journal (D92): every story scene, in order. An entry unlocks the first
-- time you see it in play (src/app/profile.lua keeps which), and the pause menu's
-- STORY JOURNAL lets you read it again. Built from the levels' openings and the
-- ruins' and Landmarks' memories, so the text lives in one place.

local RUINS = require("data.ruins")

local out = {}
local function add(id, title, lines) if lines then out[#out + 1] = { id = id, title = title, lines = lines } end end

add("level_1", "LEVEL 1: FIRST LIGHT", require("data.levels.level01").opening)
for _, k in ipairs({ "water_wheel", "old_greenhouse", "observatory" }) do add("ruin_" .. k, RUINS[k].name, RUINS[k].memory) end
add("landmark_world_tree", RUINS.world_tree.name, RUINS.world_tree.memory)
add("level_2", "LEVEL 2: COPPER CREEK", require("data.levels.level02").opening)
for _, k in ipairs({ "pump_house", "apothecary" }) do add("ruin_" .. k, RUINS[k].name, RUINS[k].memory) end
add("landmark_old_fountain", RUINS.old_fountain.name, RUINS.old_fountain.memory)

return out
