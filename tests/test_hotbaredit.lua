local Builder = require("src.game.builder")
local HotbarEdit = require("src.ui.hotbaredit")
local Factory = require("src.sim.factory")
local World = require("src.sim.world")

-- a fake input: press `p` (a set of actions) for one update
local function input(p)
  p = p or {}
  return {
    pressed = function(_, a) return p[a] == true end,
    down = function(_, a) return p[a] == true end,
    released = function() return false end,
  }
end

local LEVEL = { researchCap = 1 }    -- D81: buildings come from the one catalog
local KITS = { "conveyor", "junction", "chest", "lamp", "burner_drill", "stone_furnace" }

local function setup()
  local b = Builder.new({ "conveyor", "burner_drill", "stone_furnace", false, false, false, false, false })
  local f = Factory.new(World.new(8, 8), { startingItems = {} })
  for _, id in ipairs(KITS) do f.kits[id] = 1 end
  return b, HotbarEdit.new(LEVEL, {}, b, f), f
end

local T = {}

T["hotbar tab: a building from the grid drops onto a build slot"] = function(t)
  local b, m = setup()
  t.eq(#m.list, 6, "a locked building shows if you hold its kit (D89: a gift, like the wheel's poles)")
  do
    local _, m3, f3 = setup()
    f3.kits.lamp = 0
    HotbarEdit.refresh(m3)
    t.eq(#m3.list, 5, "the locked lamp is hidden without a kit")
  end
  local _, m2, f2 = setup()
  f2.kits.junction = 0
  HotbarEdit.refresh(m2)
  t.eq(#m2.list, 5, "only kits you have (playtest #3)")
  m.row, m.col = 2, 5                     -- grid row (no tools yet), catalog order: chest is 5th
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  t.eq(m.held.id, "chest"); t.eq(m.row, 1, "jumps up to the build bar")
  m.col = 5
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  t.eq(b.hotbar[5], "chest"); t.eq(m.held, nil)
end

T["hotbar tab: no duplicates, slot-to-slot swaps, Y clears, B puts back"] = function(t)
  local b, m = setup()
  m.row, m.col = 2, 1                     -- grid: conveyor (already on slot 1)
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  m.col = 3                               -- drop on the furnace's slot
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  t.eq(b.hotbar[3], "conveyor"); t.eq(b.hotbar[1], "stone_furnace", "the two swapped")
  -- slot to slot
  m.row, m.col = 1, 2
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  m.col = 6
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  t.eq(b.hotbar[6], "burner_drill"); t.eq(b.hotbar[2], false)
  -- Y clears; an armed slot that empties is disarmed
  b.sel, b.armed = 6, true
  HotbarEdit.update(m, input({ rotate = true }), 0.016)
  t.eq(b.hotbar[6], false); t.eq(b.armed, false)
  -- B puts back what you hold
  m.col = 1
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  t.ok(m.held)
  t.eq(HotbarEdit.update(m, input({ cancel = true }), 0.016), true)
  t.eq(m.held, nil); t.eq(b.hotbar[1], "stone_furnace")
end

T["hotbar tab: tools only rearrange on the tool bar"] = function(t)
  local b, m = setup()
  for _, tool in ipairs(Builder.TOOLS) do b.opts.tools[tool] = true end
  m.row, m.col = 2, 1                     -- tool bar: till
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  m.row = 1                               -- a building slot refuses it
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  t.ok(m.held, "still held"); t.eq(m.msg, "Tools go on the Tool Bar")
  m.row, m.col = 2, 3
  HotbarEdit.update(m, input({ confirm = true }), 0.016)
  t.eq(b.toolbar[3], "till"); t.eq(b.toolbar[1], "plant")
  b.bar, b.toolSel, b.toolArmed = "tools", 3, true
  t.eq(Builder.handTool(b), "till", "the hand follows the slot")
end


T["the build bar empties when kits run out and fills back when they return"] = function(t)
  local b, _, f = setup()
  f.kits = { conveyor = 3, burner_drill = 0, stone_furnace = 1 }
  Builder.syncBar(b, f, true)
  t.eq(b.hotbar[2], false, "no drill kits: emptied at the start")
  t.eq(b.reserved[2], "burner_drill", "but its slot is kept for it")
  f.kits.stone_furnace = 0
  Builder.syncBar(b, f)
  t.eq(b.hotbar[3], false, "ran out: auto-empty")
  f.kits.chest = 2
  Builder.syncBar(b, f)
  t.eq(b.hotbar[2], "chest", "playtest #7: a new building takes the leftmost free slot")
  f.kits.burner_drill = 1
  Builder.syncBar(b, f)
  t.eq(b.hotbar[3], "burner_drill", "its old slot is taken: the next free one from the left")
  f.kits.stone_furnace = 2
  Builder.syncBar(b, f)
  t.eq(b.hotbar[4], "stone_furnace")
end

return T
