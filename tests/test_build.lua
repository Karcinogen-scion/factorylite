local World = require("src.sim.world")
local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Builder = require("src.game.builder")
local Storage = require("src.platform.storage")

-- a 20x20 grass world with the Core at (8,8), some iron at (2..3, 2..3), water at (15,15)
local function setup(kits, items)
  local w = World.new(20, 20)
  w.core = { x = 8, y = 8 }
  for y = 2, 3 do for x = 2, 3 do World.setOre(w, x, y, World.IRON) end end
  World.setTile(w, 15, 15, World.WATER)
  World.setBlight(w, 18, 1, true)
  local f = Factory.new(w, { startingKits = kits or { conveyor = 20, burner_drill = 1, stone_furnace = 1 },
                             startingItems = items or {} })
  return f, w
end

-- fake input driven by a table of held actions
local function fakeInput()
  local i = { held = {}, prev = {} }
  function i:down(a) return self.held[a] == true end
  function i:pressed(a) return self.held[a] == true and not self.prev[a] end
  function i:released(a) return not self.held[a] and self.prev[a] == true end
  function i:frame(fn)  -- call after each builder update
    self.prev = {}
    for k, v in pairs(self.held) do self.prev[k] = v end
  end
  return i
end

local T = {}

T["placement rules and reasons"] = function(t)
  local f = setup()
  t.ok(Build.check(f, "conveyor", 1, 1))
  local ok, why = Build.check(f, "conveyor", 15, 15); t.eq(why, "Water")
  ok, why = Build.check(f, "conveyor", 9, 9); t.eq(why, "Occupied", "the Core is in the way")
  ok, why = Build.check(f, "conveyor", 18, 1); t.eq(why, "Blighted")
  ok, why = Build.check(f, "burner_drill", 5, 5); t.eq(why, "Needs ore")
  t.ok(Build.check(f, "burner_drill", 2, 2), "drill on iron")
  ok, why = Build.check(f, "fabricator", 4, 4); t.eq(why, "None left")
  ok, why = Build.check(f, "bramble_hedge", 4, 4); t.eq(why, "Needs research")
  ok, why = Build.check(f, "conveyor", 20, 3); t.eq(why, "Edge of map")
end

T["placing uses a kit; deconstructing gives it back; the Core stays"] = function(t)
  local f = setup()
  local e = Build.place(f, "burner_drill", 2, 2, 1)
  t.ok(e); t.eq(Factory.kitCount(f, "burner_drill"), 0)
  t.eq(Factory.at(f, 3, 3).id, e.id, "2x2 footprint")
  local ok, why = Build.check(f, "burner_drill", 2, 2); t.eq(why, "Occupied")
  t.ok(Build.deconstruct(f, e)); t.eq(Factory.kitCount(f, "burner_drill"), 1)
  t.eq(Factory.at(f, 3, 3), nil)
  t.ok(not Build.deconstruct(f, f.core), "can't remove the Core")
end

T["resources are never spent at placement"] = function(t)
  local f = setup({ conveyor = 0 }, { iron_plate = 50 })
  local e, why = Build.place(f, "conveyor", 1, 1, 1)
  t.eq(e, nil); t.eq(why, "None left"); t.eq(Factory.count(f, "iron_plate"), 50)
end

T["hand-craft queue: pays when ordered, one beat (0.67 s) per kit, refundable"] = function(t)
  local f = setup({}, { iron_plate = 10 })
  t.ok(Factory.queueCraft(f, "conveyor")); t.ok(Factory.queueCraft(f, "conveyor"))
  t.eq(Factory.count(f, "iron_plate"), 8, "paid on order")
  local ok, why = Factory.queueCraft(f, "fabricator"); t.eq(why, "Need Iron Plate")
  local beat = Factory.CRAFT_TIME
  t.near(beat, 2 / 3, 1e-9, "one beat of the music")
  Factory.update(f, beat - 0.05); t.eq(Factory.kitCount(f, "conveyor"), 0)
  Factory.update(f, 0.1); t.eq(Factory.kitCount(f, "conveyor"), 1)
  t.ok(Factory.cancelCraft(f, "conveyor")); t.eq(Factory.count(f, "iron_plate"), 9, "refunded")
  Factory.update(f, 5); t.eq(Factory.kitCount(f, "conveyor"), 1); t.eq(#f.queue, 0)
end

T["painting a turn makes a corner"] = function(t)
  local f = setup()
  local s = Build.newStroke("conveyor", 1)
  Build.strokeTo(f, s, 1, 5); Build.strokeTo(f, s, 2, 5); Build.strokeTo(f, s, 3, 5)
  Build.strokeTo(f, s, 3, 6); Build.strokeTo(f, s, 3, 7)
  t.eq(Factory.at(f, 1, 5).rot, 1); t.eq(Factory.at(f, 2, 5).rot, 1)
  t.eq(Factory.at(f, 3, 5).rot, 2, "corner tile points down after turning")
  t.eq(Factory.at(f, 3, 7).rot, 2)
  t.eq(Build.beltShape(f, Factory.at(f, 3, 6)), "straight")
  t.eq(Build.beltShape(f, Factory.at(f, 3, 5)), "right", "fed from its right-hand side (west)")
  t.eq(Factory.kitCount(f, "conveyor"), 15)
end

T["diagonal moves stay connected"] = function(t)
  local f = setup()
  local s = Build.newStroke("conveyor", 1)
  Build.strokeTo(f, s, 1, 12); Build.strokeTo(f, s, 2, 13)
  t.ok(Factory.at(f, 2, 12) or Factory.at(f, 1, 13), "an in-between tile was filled")
  t.eq(Factory.kitCount(f, "conveyor"), 17)
end

T["painting skips obstacles and stops when out of kits"] = function(t)
  local f = setup({ conveyor = 3 })
  local s = Build.newStroke("conveyor", 1)
  for x = 5, 12 do Build.strokeTo(f, s, x, 9) end       -- runs into the Core at x=8..10
  t.eq(Factory.kitCount(f, "conveyor"), 0)
  t.eq(Factory.at(f, 7, 9).type, "conveyor")
  t.eq(Factory.at(f, 11, 9), nil, "ran out before passing the Core")
end

T["machines auto-face with their back to a belt"] = function(t)
  local f = setup()
  Build.place(f, "conveyor", 5, 4, 1)                    -- belt north of a 2x2 at (5,5)
  t.eq(Build.autoFacing(f, "stone_furnace", 5, 5), 2, "back to the north belt, spout south")
end

T["builder: B empties the hand; with an empty hand it removes (D65)"] = function(t)
  local f = setup()
  local b = Builder.new({ "conveyor" })
  local inp = fakeInput()
  Build.place(f, "conveyor", 1, 1, 1)
  b.armed = true
  inp.held.cancel = true; Builder.update(b, f, inp, 0.05, 1, 1, true); inp:frame()
  inp.held.cancel = nil; Builder.update(b, f, inp, 0.01, 1, 1, false); inp:frame()
  t.ok(not b.armed, "B emptied the hand")
  t.ok(Factory.at(f, 1, 1), "...and removed nothing")
  inp.held.cancel = true; Builder.update(b, f, inp, 0.05, 1, 1, false); inp:frame()
  inp.held.cancel = nil; Builder.update(b, f, inp, 0.01, 1, 1, false); inp:frame()
  t.eq(Factory.at(f, 1, 1), nil, "empty hand: B removed it")
end

T["builder: hold A and fly paints; Y tap rotates; Y hold copies"] = function(t)
  local f = setup()
  local b = Builder.new({ "conveyor", "burner_drill" })
  local inp = fakeInput()
  inp.held.next = true; Builder.update(b, f, inp, 0.01, 1, 1, false); inp:frame(); inp.held.next = nil
  t.eq(Builder.handType(b), "conveyor", "first press arms the current slot")
  Builder.update(b, f, inp, 0.01, 1, 1, false); inp:frame()
  inp.held.prev = true; Builder.update(b, f, inp, 0.01, 1, 1, false); inp:frame(); inp.held.prev = nil
  t.eq(Builder.handType(b), "burner_drill", "prev wraps past empty slots")
  inp.held.next = true; Builder.update(b, f, inp, 0.01, 1, 1, false); inp:frame(); inp.held.next = nil
  t.eq(Builder.handType(b), "conveyor")
  inp.held.confirm = true
  for x = 1, 4 do Builder.update(b, f, inp, 0.05, x, 1, true); inp:frame() end
  inp.held.confirm = nil; Builder.update(b, f, inp, 0.01, 4, 1, false); inp:frame()
  t.eq(Factory.kitCount(f, "conveyor"), 16)
  -- rotate the hand with a Y tap
  inp.held.rotate = true; Builder.update(b, f, inp, 0.05, 6, 6, false); inp:frame()
  inp.held.rotate = nil; Builder.update(b, f, inp, 0.05, 6, 6, false); inp:frame()
  t.eq(b.rot, 2); t.ok(b.manualRot)
  -- empty hand, then hold Y over a belt to copy it
  b.armed = false
  inp.held.rotate = true
  for _ = 1, 10 do Builder.update(b, f, inp, 0.05, 2, 1, false); inp:frame() end
  inp.held.rotate = nil; Builder.update(b, f, inp, 0.05, 2, 1, false); inp:frame()
  t.eq(Builder.handType(b), "conveyor"); t.eq(b.rot, 1)
  -- B tap with an empty hand, standing still, removes what's under the cursor
  b.armed = false
  inp.held.cancel = true; Builder.update(b, f, inp, 0.05, 2, 1, false); inp:frame()
  inp.held.cancel = nil; Builder.update(b, f, inp, 0.01, 2, 1, false); inp:frame()
  t.eq(Factory.at(f, 2, 1), nil); t.eq(Factory.kitCount(f, "conveyor"), 17)
end

T["builder: hold B and move to erase a path; Select flips to the tool bar once tools exist"] = function(t)
  local f = setup()
  local b = Builder.new({ "conveyor" })
  local inp = fakeInput()
  for x = 1, 5 do Build.place(f, "conveyor", x, 3, 1) end
  inp.held.cancel = true
  for x = 1, 4 do Builder.update(b, f, inp, 0.05, x, 3, true); inp:frame() end   -- (flying or precision cursor)
  inp.held.cancel = nil; Builder.update(b, f, inp, 0.01, 4, 3, false); inp:frame()
  t.eq(Factory.at(f, 1, 3), nil); t.eq(Factory.at(f, 4, 3), nil)
  t.ok(Factory.at(f, 5, 3), "stopped where B was let go")
  -- Select with no tools researched: a hint, and the bar stays
  t.eq(Builder.toggleBar(b), false); t.eq(b.bar, "build"); t.eq(b.msg, "Research Cultivation for tools")
  -- with tools: Select flips, L1/R1 picks a tool, A paints it along the path
  local used = {}
  b.opts.tools = { till = true, water = true }
  b.opts.toolAct = function(tool, _, tx, ty) used[#used + 1] = tool .. tx .. "," .. ty; return true end
  t.ok(Builder.toggleBar(b)); t.eq(b.bar, "tools")
  inp.held.next = true; Builder.update(b, f, inp, 0.01, 1, 1, false); inp:frame(); inp.held.next = nil
  t.eq(Builder.handTool(b), "till")
  inp.held.confirm = true
  for x = 7, 9 do Builder.update(b, f, inp, 0.05, x, 7, true); inp:frame() end
  inp.held.confirm = nil; Builder.update(b, f, inp, 0.01, 9, 7, false); inp:frame()
  t.eq(table.concat(used, " "), "till7,7 till8,7 till9,7")
end

T["factory state survives save/load"] = function(t)
  local f, w = setup({ conveyor = 5 }, { coal = 7 })
  Build.place(f, "conveyor", 1, 1, 2)
  Factory.queueCraft(f, "conveyor")   -- can't afford: no iron
  local data = Storage.deserialize(Storage.serialize(Factory.serialize(f)))
  local g = Factory.restore(w, data)
  t.eq(Factory.at(g, 1, 1).rot, 2); t.eq(Factory.kitCount(g, "conveyor"), 4)
  t.eq(Factory.count(g, "coal"), 7); t.ok(Factory.at(g, 9, 9) and Factory.at(g, 9, 9).type == "core")
end

return T
