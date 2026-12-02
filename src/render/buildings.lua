--- Draws placed buildings, the placement ghost and machine facing markers.

local Factory = require("src.sim.factory")
local Build = require("src.sim.build")
local Icons = require("src.ui.icons")
local P = require("src.gfx.palette")
local C = P.C

local M = {}

local image, quads, FRAMES

function M.load()
  if image then return end
  image = love.graphics.newImage("assets/sprites/buildings.png")
  local meta = require("assets.sprites.buildings")
  FRAMES = meta.FRAMES
  quads = {}
  local w, h = image:getDimensions()
  for name, r in pairs(meta.quads) do quads[name] = love.graphics.newQuad(r[1], r[2], r[3], r[4], w, h) end
end

function M.quad(name) M.load(); return image, quads[name] end

--- The sprite that stands for building `id` in menus and the hotbar.
function M.iconName(id)
  if id == "conveyor" then return "conveyor_1_straight_0" end
  if id == "fast_belt" then return "fastbelt_1_straight_0" end
  M.load()
  if quads[id .. "_icon"] then return id .. "_icon" end   -- 3x3 buildings have a small icon
  return id .. "_0"
end

--- Sprite name for an entity at animation time t.
function M.spriteName(f, e, t, working)
  if e.type == "conveyor" then
    local shape = Build.beltShape(f, e)
    if e.tier == 2 then return ("fastbelt_%d_%s_%d"):format(e.rot, shape, math.floor(t * 24) % 8) end
    return ("conveyor_%d_%s_%d"):format(e.rot, shape, math.floor(t * 12) % 8)
  end
  if e.type == "bramble_hedge" then                -- joins neighbouring hedges
    local m = 0
    for i, d in ipairs(Factory.DIRS) do
      local o = Factory.at(f, e.x + d[1], e.y + d[2])
      if o and o.type == "bramble_hedge" then m = m + 2 ^ (i - 1) end
    end
    return "hedge_" .. m
  end
  if e.type == "pebble_thrower" and e.aim then     -- head turned toward its target
    return "pebble_thrower_a" .. (math.floor(e.aim / (math.pi / 4) + 0.5) % 8)
  end
  if e.type == "lamp" then return working and "lamp_1" or "lamp_0" end
  -- D91: decorations
  if e.type == "flower_bed" then                   -- blooms in its colour, nodding in the breeze
    local col = e.recipe and e.recipe:match("^(%a+)_flower$")
    if not col then return "flower_bed_0" end
    return ("flower_bed_%s_%d"):format(col, math.floor(t * 1.5 + e.x * 0.37 + e.y * 0.61) % 2)
  end
  if e.type == "fence" then                        -- joins neighbouring fences
    local m = 0
    for i, d in ipairs(Factory.DIRS) do
      local o = Factory.at(f, e.x + d[1], e.y + d[2])
      if o and o.type == "fence" then m = m + 2 ^ (i - 1) end
    end
    return "fence_m" .. m
  end
  if e.type == "stone_path" then return "stone_path_v" .. (e.x * 7 + e.y * 3) % 4 end
  if e.type == "fountain" then return "fountain_" .. math.floor(t * 4) % 3 end
  if e.type == "beehive" then return "beehive_" .. (e.busy and math.floor(t * 4) % 2 or 0) end   -- D92
  if e.type == "wind_turbine" then                 -- D89: turns with the wind
    return "wind_turbine_" .. math.floor(t * 8 * (f.wind or 1)) % (FRAMES.wind_turbine or 1)
  end
  if e.type == "battery" then                      -- lit cells show its charge (4 cells, D98)
    local cap = Factory.def("battery").store
    local lit = math.min(4, math.floor((e.charge or 0) / cap * 4 + 0.5))
    return (e.rot % 2 == 1 and "battery_v_" or "battery_") .. lit
  end
  if e.ruin then return ("ruin_%s_%d"):format(e.ruin, math.min(3, e.stage or 0)) end   -- ruins and Landmarks
  if e.type == "pipe" then                         -- joins pipes and the buildings it feeds
    local m = 0
    for i, d in ipairs(Factory.DIRS) do
      local o = Factory.at(f, e.x + d[1], e.y + d[2])
      if o and (o.type == "pipe" or (o.type == "pipe_ug" and (o.rot + 2) % 4 == (i + 1) % 4)
                or o.type == "water_pump" or o.type == "irrigator" or o.type == "core") then
        m = m + 2 ^ (i - 1)
      end
    end
    return "pipe_m" .. m
  end
  if e.type == "pipe_ug" then return "pipe_ug_r" .. e.rot end
  if e.type == "belt_ug" then return "belt_ug_r" .. e.rot end
  if e.type == "splitter" then return "splitter_r" .. e.rot end
  local kind = e.kitType or e.type                  -- a Geared Drill looks like one (Level 2)
  local n = FRAMES[kind] or 1
  local frame = 0
  if e.type == "core" then frame = math.floor(t * 2) % n
  elseif working then frame = math.floor(t * 10 * (e.tier or 1)) % n end
  if Factory.oblong(kind) and e.rot % 2 == 1 then return ("%s_v_%d"):format(kind, frame) end   -- (D98: on its side)
  return ("%s_%d"):format(kind, frame)
end

local function rect(x, y, w, h, col)
  love.graphics.setColor(col)
  love.graphics.rectangle("fill", x, y, w, h)
end

--- Front spout (gold) and back intake grille (dark) on a machine (D46).
function M.drawFacing(x, y, size, rot, alpha, reach, h)
  local sw, sh = size * 16, (h or size) * 16           -- (D98: w, h for a non-square building)
  local cx, cy = x + sw / 2, y + sh / 2
  local ink, gold, light = C("ink", 0), C("sun", 2), C("sun", 4)
  local a = alpha or 1
  local function col(c) return { c[1], c[2], c[3], a } end
  -- spout on the front edge: 8 x 5, sticking 1 px out past the edge (playtest #2:
  -- the old 6 x 3 one was hard to read)
  local fx, fy, fw, fh
  if rot == 0 then fx, fy, fw, fh = cx - 4, y - 1, 8, 5
  elseif rot == 1 then fx, fy, fw, fh = x + sw - 4, cy - 4, 5, 8
  elseif rot == 2 then fx, fy, fw, fh = cx - 4, y + sh - 4, 8, 5
  else fx, fy, fw, fh = x - 1, cy - 4, 5, 8 end
  rect(fx, fy, fw, fh, col(ink))
  rect(fx + 1, fy + 1, fw - 2, fh - 2, col(gold))
  rect(fx + 1, fy + 1, 1, 1, col(light))
  -- the dark mouth on the outer edge
  if rot == 0 then rect(fx + 2, fy + 1, fw - 4, 1, col(C("sun", 0)))
  elseif rot == 1 then rect(fx + fw - 2, fy + 2, 1, fh - 4, col(C("sun", 0)))
  elseif rot == 2 then rect(fx + 2, fy + fh - 2, fw - 4, 1, col(C("sun", 0)))
  else rect(fx + 1, fy + 2, 1, fh - 4, col(C("sun", 0))) end
  -- intake grille on the back edge
  local back = (rot + 2) % 4
  local gx, gy, gw, gh
  if back == 0 then gx, gy, gw, gh = cx - 6, y, 12, 3
  elseif back == 1 then gx, gy, gw, gh = x + sw - 3, cy - 6, 3, 12
  elseif back == 2 then gx, gy, gw, gh = cx - 6, y + sh - 3, 12, 3
  else gx, gy, gw, gh = x, cy - 6, 3, 12 end
  rect(gx, gy, gw, gh, col(ink))
  local slot = col(C("stone", 2))
  if gw > gh then
    for k = gx + 1, gx + gw - 2, 2 do rect(k, gy + 1, 1, 1, slot) end
  else
    for k = gy + 1, gy + gh - 2, 2 do rect(gx + 1, k, 1, 1, slot) end
  end
  -- Reach 2 (Long Suction, D36): two teal bars on the grille
  if (reach or 1) >= 2 then
    local t = col(C("teal", 3))
    if gw > gh then rect(gx + 2, gy + 1, 1, 1, t); rect(gx + gw - 3, gy + 1, 1, 1, t)
    else rect(gx + 1, gy + 2, 1, 1, t); rect(gx + 1, gy + gh - 3, 1, 1, t) end
  end
end

--- Flat things (belts, junctions) — drawn right after the terrain.
--- Farmland and crops (D63), drawn on the ground under everything else.
function M.drawFarm(f, left, top, right, bottom)
  M.load()
  if not f.farm then return end
  local Farm = require("src.sim.farm")
  local w = f.world.w
  love.graphics.setColor(1, 1, 1, 1)
  for idx, tile in pairs(f.farm.tiles) do
    local x, y = (idx - 1) % w, math.floor((idx - 1) / w)
    local px, py = x * 16, y * 16
    if px + 16 > left and px < right and py + 16 > top and py < bottom then
      local v = (x * 7 + y * 3) % 4
      love.graphics.draw(image, quads[(tile.wet and "soil_wet_" or "soil_dry_") .. v], px, py)
      if tile.fert then M.drawFlecks(px, py, x, y) end   -- fertilized with Minerals (Level 2)
      if tile.crop then
        local kind = tile.crop.id == "sprout" and "sprout_plant_" or "pip_plant_"
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(image, quads[kind .. Farm.stage(tile.crop)], px, py - 2)
      end
    end
  end
  -- withered ground being regrown (Level 2): damp soil once watered, green flecks once fertilized
  if f.regrow then
    for idx, p in pairs(f.regrow.prep) do
      local x, y = (idx - 1) % w, math.floor((idx - 1) / w)
      local px, py = x * 16, y * 16
      if px + 16 > left and px < right and py + 16 > top and py < bottom then
        if p.wet then                              -- damp: the withered soil darkened, with a wet sheen
          local d = C("earth", 0)
          love.graphics.setColor(d[1], d[2], d[3], 0.45)
          love.graphics.rectangle("fill", px, py, 16, 16)
          local wcol = C("water", 3)
          love.graphics.setColor(wcol[1], wcol[2], wcol[3], 0.6)
          love.graphics.rectangle("fill", px + (x * 3) % 9 + 2, py + (y * 5) % 9 + 3, 3, 1)
          love.graphics.rectangle("fill", px + (x * 7) % 9 + 3, py + (y * 3) % 9 + 5, 2, 1)
        end
        if p.fert then M.drawFlecks(px, py, x, y) end
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

--- Minerals in the soil: a few green flecks.
function M.drawFlecks(px, py, x, y)
  local g, l = C("leaf", 3), C("leaf", 4)
  for k = 0, 4 do
    local fx = (x * 5 + y * 11 + k * 7) % 13 + 1
    local fy = (x * 3 + y * 7 + k * 5) % 13 + 1
    love.graphics.setColor(k % 2 == 0 and g or l)
    love.graphics.rectangle("fill", px + fx, py + fy, 1, 1)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

local FLAT = { conveyor = true, junction = true, pipe = true, pipe_ug = true, belt_ug = true, splitter = true,
               stone_path = true }

-- D91: painted buildings keep their shading, tinted toward the dye's colour
M.PAINT = { red = { 0.92, 0.25, 0.25 }, yellow = { 1.0, 0.85, 0.2 }, blue = { 0.25, 0.55, 1.0 } }
function M.drawPaint(e, name, x, y)
  local c = M.PAINT[e.paint or ""]
  if not c then return end
  love.graphics.setColor(c[1], c[2], c[3], 0.55)
  love.graphics.draw(image, quads[name], x, y)
  love.graphics.setColor(1, 1, 1, 1)
end
M.FLAT = FLAT

function M.drawFlat(f, t, left, top, right, bottom)
  M.load()
  love.graphics.setColor(1, 1, 1, 1)
  for _, e in pairs(f.entities) do
    if FLAT[e.type] then
      local px, py = e.x * 16, e.y * 16
      if px + 16 > left and px < right and py + 16 > top and py < bottom then
        local name = M.spriteName(f, e, t)
        love.graphics.draw(image, quads[name], px, py)
        if e.paint then M.drawPaint(e, name, px, py) end
      end
    end
  end
end

--- Power lines (D89): two sagging wires between every pair of linked poles, drawn
-- over everything else (the pole sprite's insulators are 12 px above its tile).
function M.drawWires(f, left, top, right, bottom)
  local P = f.power
  if not P or P.version ~= f.version then          -- (paused: build it for the picture)
    require("src.sim.power").rebuild(f); P = f.power
  end
  local ink = C("ink", 0)
  for _, w in ipairs(P.wires) do
    local a, b = w[1], w[2]
    local ax, ay, bx, by = a.x * 16, a.y * 16 - 10, b.x * 16, b.y * 16 - 10
    if math.max(ax, bx) + 16 > left and math.min(ax, bx) < right and math.max(ay, by) + 16 > top and math.min(ay, by) < bottom then
      for _, off in ipairs({ 3, 13 }) do
        local pts = {}
        local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
        for k = 0, 8 do
          local s = k / 8
          pts[#pts + 1] = ax + off + (bx - ax) * s
          pts[#pts + 1] = ay + (by - ay) * s + math.sin(s * math.pi) * len * 0.06   -- a little sag
        end
        love.graphics.setLineWidth(1)
        love.graphics.setColor(ink[1], ink[2], ink[3], 0.85)
        love.graphics.line(pts)
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

--- Tall things, for the y-sorted prop list: returns {y=, draw=fn} entries.
function M.props(f, t, left, top, right, bottom, out)
  M.load()
  local ink = C("ink", 0)
  for _, e in pairs(f.entities) do
    if not FLAT[e.type] then
      local px, py, sw, sh = e.x * 16, e.y * 16, e.w * 16, e.h * 16
      if px + sw > left and px < right and py + sh > top and py < bottom then
        local name = M.spriteName(f, e, t, e.status == "working")
        local _, _, _, qh = quads[name]:getViewport()
        local oy = math.max(0, qh - sh)              -- tall sprites (ruins) rise above their footprint
        out[#out + 1] = {
          y = py + sh,
          draw = function()
            love.graphics.setColor(ink[1], ink[2], ink[3], 0.35)
            love.graphics.draw(image, quads[name], px + 2, py + 2 - oy)
            if (e.hitT or 0) > 0 then love.graphics.setColor(1, 0.6, 0.6, 1)    -- being bitten
            else love.graphics.setColor(1, 1, 1, 1) end
            love.graphics.draw(image, quads[name], px, py - oy)
            if e.paint then M.drawPaint(e, name, px, py - oy) end
            if Factory.def(e.type).rotates then M.drawFacing(px, py, e.w, e.rot, nil, e.reach, e.h) end
          end,
        }
      end
    end
  end
end

local DIRS = Factory.DIRS

--- Pixel position of an item on a belt: from the edge it entered by, through
-- the tile centre, to the exit edge (so items follow corners).
function M.itemPos(e, it)
  local cx, cy = e.x * 16 + 8, e.y * 16 + 8
  local fd, od = DIRS[it.from + 1], DIRS[e.rot + 1]
  local p = it.p
  if p < 0.5 then
    local k = p * 2
    return cx + fd[1] * 8 * (1 - k), cy + fd[2] * 8 * (1 - k)
  end
  local k = (p - 0.5) * 2
  return cx + od[1] * 8 * k, cy + od[2] * 8 * k
end

--- Items riding the belts.
function M.drawItems(f, left, top, right, bottom)
  for _, e in pairs(f.entities) do
    if e.items and #e.items > 0 then
      local px, py = e.x * 16, e.y * 16
      if px + 16 > left and px < right and py + 16 > top and py < bottom then
        for _, it in ipairs(e.items) do
          local x, y = M.itemPos(e, it)
          Icons.item(it.id, math.floor(x - 4), math.floor(y - 4))
        end
      end
    end
  end
end

--- Status badges on machines that aren't working (CONTROLS_UX §9).
function M.drawBadges(f, t, left, top, right, bottom)
  local blink = math.floor(t * 2) % 2 == 0
  for _, e in pairs(f.entities) do
    local st = e.status
    if st and st ~= "working" and st ~= "idle" and st ~= "corefull" then   -- (resting is fine, D112)
      local px, py, sw, sh = e.x * 16, e.y * 16, e.w * 16, e.h * 16
      if px + sw > left and px < right and py + sh > top and py < bottom then
        local bx, by = px + sw - 10, py - 3
        local bg = (st == "nofuel" or st == "nopower" or st == "blocked" or st == "noore") and C("red", 1) or C("cream", 2)
        rect(bx, by, 11, 11, C("ink", 0))
        rect(bx + 1, by + 1, 9, 9, blink and bg or C("ink", 1))
        if st == "nofuel" then
          Icons.item("coal", bx + 1, by + 1)
        elseif st == "nopower" then                -- D89: a lightning bolt
          love.graphics.setColor(C("sun", 3))
          love.graphics.polygon("fill", bx + 6, by + 1, bx + 2, by + 5, bx + 4, by + 5, bx + 3, by + 9, bx + 8, by + 4, bx + 6, by + 4, bx + 7, by + 1)
          love.graphics.setColor(1, 1, 1, 1)
        elseif st == "starved" then
          local R = require("src.sim.machines")
          local r = R.recipe(e)
          local need = r and next(r.inputs or {}) or nil
                       or (e.type == "pebble_thrower" and "stone")
          if need then Icons.item(need, bx + 1, by + 1) end
        else
          rect(bx + 4, by + 2, 2, 4, P.white); rect(bx + 4, by + 7, 2, 2, P.white)   -- "!"
        end
      end
    end
  end
end

local DIRS = { [0] = { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

--- A filled 7 x 4 arrowhead with its tip at (ax, ay), pointing along `rot` (0 up, 1 right...).
local function chevron(ax, ay, rot, fill, a)
  local dx, dy = DIRS[rot][1], DIRS[rot][2]
  local sx, sy = -dy, dx                         -- sideways
  local ink = C("ink", 0)
  for pass = 1, 2 do                             -- an ink outline first, then the colour
    local c = pass == 1 and ink or fill
    love.graphics.setColor(c[1], c[2], c[3], a)
    for k = 0, 3 do                              -- k: rows from the tip back
      for j = -k, k do
        local px = math.floor(ax - dx * k + sx * j)
        local py = math.floor(ay - dy * k + sy * j)
        if pass == 1 then love.graphics.rectangle("fill", px - 1, py - 1, 3, 3)
        else love.graphics.rectangle("fill", px, py, 1, 1) end
      end
    end
  end
end

--- While a machine is in hand: arrows show where it spits out (gold, in front)
-- and where it takes in (cream, behind), before it's put down (playtest #2).
function M.drawFacingArrows(x, y, size, rot, t, h)
  local sw, sh = size * 16, (h or size) * 16
  local cx, cy = x + sw / 2, y + sh / 2
  local half = (rot % 2 == 0) and sh / 2 or sw / 2  -- (D98: along the facing)
  local nudge = math.floor(t * 4) % 2              -- a little step outwards
  local d = DIRS[rot]
  local out = half + 7 + nudge                      -- tip, out in front of the spout
  chevron(math.floor(cx + d[1] * out), math.floor(cy + d[2] * out), rot, C("sun", 2), 1)
  local b = DIRS[(rot + 2) % 4]
  local inn = half + 2 - nudge                      -- behind, pointing in: the way things flow
  chevron(math.floor(cx + b[1] * inn), math.floor(cy + b[2] * inn), rot, C("cream", 3), 0.9)
end

--- The placement ghost: teal when OK, red when not (CONTROLS_UX §4).
function M.drawGhost(f, g, t)
  if not g then return end
  M.load()
  local def = Factory.def(g.type)
  local name
  if g.type == "conveyor" then
    name = ("conveyor_%d_straight_%d"):format(g.rot, math.floor(t * 12) % 8)
  elseif g.type == "fast_belt" then
    name = ("fastbelt_%d_straight_%d"):format(g.rot, math.floor(t * 24) % 8)
  elseif g.type == "pipe_ug" or g.type == "belt_ug" or g.type == "splitter" then
    name = ("%s_r%d"):format(g.type, g.rot or 1)
  elseif Factory.oblong(g.type) and (g.rot or 0) % 2 == 1 then
    name = g.type .. "_v_0"                       -- (D98: on its side)
  else
    name = g.type .. "_0"
  end
  local gw, gh = Factory.dims(g.type, g.rot)
  local px, py = g.x * 16, g.y * 16
  if def.pole then                                 -- D89: what it powers, and the poles it links to
    local r = def.pole.reach
    love.graphics.setColor(C("teal", 3)[1], C("teal", 3)[2], C("teal", 3)[3], 0.18)
    love.graphics.rectangle("fill", (g.x - r) * 16, (g.y - r) * 16, (2 * r + 1) * 16, (2 * r + 1) * 16)
    love.graphics.setColor(C("teal", 3)[1], C("teal", 3)[2], C("teal", 3)[3], 0.7)
    love.graphics.rectangle("line", (g.x - r) * 16 + 0.5, (g.y - r) * 16 + 0.5, (2 * r + 1) * 16 - 1, (2 * r + 1) * 16 - 1)
    for _, o in pairs(f.entities) do
      local od = Factory.def(o.type).pole
      if od then
        local w = math.min(def.pole.wire, od.wire)
        if (o.x - g.x) ^ 2 + (o.y - g.y) ^ 2 <= w * w and not (o.x == g.x and o.y == g.y) then
          love.graphics.setColor(C("sun", 3))
          love.graphics.line(px + 8, py - 2, o.x * 16 + 8, o.y * 16 - 2)
        end
      end
    end
  end
  local _, _, _, qh = quads[name]:getViewport()
  local rise = math.max(0, qh - gh * 16)           -- tall sprites stand on their footprint
  if g.ok then love.graphics.setColor(0.6, 1, 0.9, 0.62) else love.graphics.setColor(1, 0.45, 0.45, 0.62) end
  love.graphics.draw(image, quads[name], px, py - rise)
  if def.rotates and g.type ~= "conveyor" then
    M.drawFacing(px, py, gw, g.rot, 0.8, nil, gh)
    if not FLAT[g.type] then M.drawFacingArrows(px, py, gw, g.rot, t, gh) end
  end
  -- outline the footprint
  love.graphics.setColor(g.ok and C("teal", 3) or C("red", 2))
  love.graphics.rectangle("line", px + 0.5, py + 0.5, gw * 16 - 1, gh * 16 - 1)
end

return M
