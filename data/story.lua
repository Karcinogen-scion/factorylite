--- The Story Journal (D92, D103): every story scene. An entry unlocks the first
-- time you see it in play (src/app/profile.lua keeps which), and the pause menu's
-- STORY JOURNAL lets you read it again. The levels' openings come first, then every
-- journal page in the order it was written (data/journal.lua), so the history
-- assembles itself as you find them.

local JOURNAL = require("data.journal")

local out = {}
local function add(id, title, lines) if lines then out[#out + 1] = { id = id, title = title, lines = lines } end end

add("level_1", "Level 1: First Light", require("data.levels.level01").opening)
add("level_2", "Level 2: Copper Creek", require("data.levels.level02").opening)

local pages = {}
for id, p in pairs(JOURNAL.pages) do pages[#pages + 1] = { id = "page_" .. id, p = p } end
for id, p in pairs(JOURNAL.logs or {}) do pages[#pages + 1] = { id = "log_" .. id, p = p } end   -- D105
table.sort(pages, function(a, b) return a.p.date < b.p.date end)
for _, e in ipairs(pages) do add(e.id, e.p.title, e.p.lines) end

return out
