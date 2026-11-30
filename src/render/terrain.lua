--- Terrain baker: draws the tile map into 32x32-tile chunk canvases using the
-- pre-rendered atlas from tools/export_tiles.py. Chunks are baked lazily the
-- first time they're visible, and re-baked when invalidated (e.g. Blight spreads).

local World = require("src.sim.world")
local Rng = require("src.gen.rng")
local bit = require("bit")

local T, CH = 16, 32            -- tile size, chunk size in tiles
local CPX = T * CH              -- chunk size in pixels

local Terrain = {}
Terrain.__index = Terrain

-- Each chunk canvas is 512x512 px (1 MB of video memory). Big Sandbox maps keep at
-- most this many and reuse the least recently drawn one for a new chunk.
Terrain.MAX_CHUNKS = 40

local atlasImage, atlasQuads, grassBase

local function loadAtlas()
  if atlasImage then return end
  atlasImage = love.graphics.newImage("assets/tiles/terrain.png")
  grassBase = love.graphics.newImage("assets/tiles/grass_base.png")
  grassBase:setWrap("repeat", "repeat")
  local meta = require("assets.tiles.terrain")
  atlasQuads = {}
  local aw, ah = atlasImage:getDimensions()
  for name, r in pairs(meta) do
    atlasQuads[name] = love.graphics.newQuad(r[1], r[2], r[3], r[4], aw, ah)
  end
end

function Terrain.new(world)
  loadAtlas()
  local self = setmetatable({ pending = {} }, Terrain)
  self.world = world
  self.chunks = {}
  self.used = {}                   -- chunk key -> frame it was last drawn
  self.count, self.frame = 0, 0
  self.cw = math.ceil(world.w / CH)
  self.ch = math.ceil(world.h / CH)
  self.baseQuad = love.graphics.newQuad(0, 0, CPX, CPX, grassBase:getDimensions())
  return self
end

function Terrain.quads() loadAtlas(); return atlasImage, atlasQuads end

local function variant(x, y, n, salt)
  return bit.band(Rng.hash(x * 3 + (salt or 0), y), 0x7FFFFFFF) % n
end

--- Bake a whole chunk now (or finish one that's half baked).
function Terrain:bake(cx, cy)
  local key = cy * self.cw + cx
  local from = (self.pending and self.pending[key]) or 0
  self:bakeRows(cx, cy, from, CH)
end

--- Bake rows [r0, r1) of a chunk (playtest: big Freeplay maps stuttered as each new
-- chunk baked in one frame; chunks near the view are now baked a few rows a frame
-- ahead of time, Terrain:prefetch). Row 0 clears the canvas and lays the grass.
function Terrain:bakeRows(cx, cy, r0, r1)
  local w = self.world
  local key = cy * self.cw + cx
  local canvas = self.chunks[key]
  if not canvas and self.count >= Terrain.MAX_CHUNKS then
    -- reuse the chunk drawn longest ago (not one on screen this frame)
    local old, oldT
    for k, t in pairs(self.used) do
      if self.chunks[k] and t < self.frame and (not oldT or t < oldT) then old, oldT = k, t end
    end
    if old then
      canvas = self.chunks[old]
      self.chunks[old], self.used[old] = nil, nil
      if self.dirty then self.dirty[old] = nil end
      if self.pending then self.pending[old] = nil end
      self.chunks[key] = canvas
    end
  end
  if not canvas then
    canvas = love.graphics.newCanvas(CPX, CPX)
    canvas:setFilter("nearest", "nearest")
    self.chunks[key] = canvas
    self.count = self.count + 1
  end
  self.used[key] = self.used[key] or self.frame
  self.pending = self.pending or {}
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.origin()
  love.graphics.setColor(1, 1, 1, 1)
  if r0 == 0 then
    love.graphics.clear(0, 0, 0, 0)
    -- seamless grass base, offset so it lines up across chunks
    self.baseQuad:setViewport(cx * CPX, cy * CPX, CPX, CPX)
    love.graphics.draw(grassBase, self.baseQuad, 0, 0)
    if self.dirty then self.dirty[key] = nil end      -- (an edit from now on re-dirties it)
  end

  local q = atlasQuads
  local isWater = function(x, y) return World.tile(w, x, y) == World.WATER end
  local notWater = function(x, y) return World.tile(w, x, y) ~= World.WATER end
  local notBlight = function(x, y) return not World.blight(w, x, y) and World.tile(w, x, y) ~= World.WATER end
  local isBlight = function(x, y) return World.blight(w, x, y) end
  -- withered ground (D68) blends into healthy land, not into the Blight next to it
  local notWithered = function(x, y)
    return not World.withered(w, x, y) and not World.blight(w, x, y) and World.tile(w, x, y) ~= World.WATER
  end
  local isDead = function(x, y) return World.blight(w, x, y) or World.withered(w, x, y) end

  for ty = cy * CH + r0, math.min(w.h, cy * CH + r1) - 1 do
    for tx = cx * CH, math.min(w.w, (cx + 1) * CH) - 1 do
      local px, py = (tx - cx * CH) * T, (ty - cy * CH) * T
      local t = World.tile(w, tx, ty)
      local blighted = World.blight(w, tx, ty)
      if t == World.SAND then
        love.graphics.draw(atlasImage, q["sand_" .. variant(tx, ty, 4)], px, py)
      elseif t == World.WATER then
        local m = World.mask(w, tx, ty, notWater, false)
        love.graphics.draw(atlasImage, q[("water_%d_%d"):format(m, variant(tx, ty, 2))], px, py)
      end
      if t ~= World.WATER then
        local withered = World.withered(w, tx, ty)
        if withered then
          local m = World.mask(w, tx, ty, notWithered, false)
          love.graphics.draw(atlasImage, q[("withered_%d_%d"):format(m, variant(tx, ty, 2, 6))], px, py)
        elseif blighted then
          -- next to withered ground, the Blight's soft edge sits on withered soil
          if World.mask(w, tx, ty, function(x, y) return World.withered(w, x, y) end, false) > 0 then
            love.graphics.draw(atlasImage, q["withered_0_0"], px, py)
          end
          local m = World.mask(w, tx, ty, notBlight, false)
          love.graphics.draw(atlasImage, q[("blight_%d_%d"):format(m, variant(tx, ty, 2, 5))], px, py)
        else
          if t == World.GRASS and variant(tx, ty, 100, 9) < 38 then
            love.graphics.draw(atlasImage, q["tuft_" .. variant(tx, ty, 10, 3)], px, py)
          elseif t == World.TALL then
            love.graphics.draw(atlasImage, q["tall_" .. variant(tx, ty, 4, 3)], px, py)
          end
          local wm = World.mask(w, tx, ty, isDead, false)
          if wm > 0 then love.graphics.draw(atlasImage, q["wither_" .. wm], px, py) end
          -- regrown ground (Level 2) keeps a couple of flowers
          if w.bloom and w.bloom[ty * w.w + tx + 1] then
            for k = 0, 1 do
              local fx, fy = 3 + variant(tx, ty, 10, 60 + k), 3 + variant(tx, ty, 10, 70 + k)
              love.graphics.setColor(k == 0 and { 0.97, 0.63, 0.72, 1 } or { 0.97, 0.88, 0.44, 1 })
              love.graphics.rectangle("fill", px + fx - 1, py + fy, 3, 1)
              love.graphics.rectangle("fill", px + fx, py + fy - 1, 1, 3)
              love.graphics.setColor(1, 1, 0.85, 1)
              love.graphics.rectangle("fill", px + fx, py + fy, 1, 1)
            end
            love.graphics.setColor(1, 1, 1, 1)
          end
        end
        local o = World.ore(w, tx, ty)
        if o > 0 then
          love.graphics.draw(atlasImage, q[("ore_%s_%d"):format(World.ORE_NAMES[o], variant(tx, ty, 4, 7))], px, py)
          -- richer ore glints (D69): 2 sparkles when rich, 4 when very rich
          local rich = World.richness(w, tx, ty)
          if rich > 1 then
            local n = rich >= 2 and 4 or 2
            for k = 1, n do
              local gx, gy = 2 + variant(tx, ty, 12, 20 + k), 2 + variant(tx, ty, 12, 40 + k)
              love.graphics.setColor(1, 1, 0.85, 1)
              love.graphics.rectangle("fill", px + gx, py + gy, 1, 1)
              love.graphics.setColor(1, 0.85, 0.35, 0.8)
              love.graphics.rectangle("fill", px + gx - 1, py + gy, 1, 1)
              love.graphics.rectangle("fill", px + gx + 1, py + gy, 1, 1)
              love.graphics.rectangle("fill", px + gx, py + gy - 1, 1, 1)
              love.graphics.rectangle("fill", px + gx, py + gy + 1, 1, 1)
            end
            love.graphics.setColor(1, 1, 1, 1)
          end
        end
      end
    end
  end
  love.graphics.pop()
  if r1 >= CH then self.pending[key] = nil else self.pending[key] = r1 end
end

Terrain.PREFETCH_ROWS = 2      -- rows (of 32 tiles) baked ahead per frame: enough for fast flight

--- Is chunk `key` ready to draw?
function Terrain:ready(key)
  return self.chunks[key] and not (self.dirty and self.dirty[key]) and not (self.pending and self.pending[key])
end

--- Bake a few rows of the nearest unready chunk around the view (one ring out), so
-- flying into it doesn't stall a frame. Call once a frame after Terrain:draw.
function Terrain:prefetch(left, top, width, height)
  local c0x, c0y = math.floor(left / CPX) - 1, math.floor(top / CPX) - 1
  local c1x, c1y = math.floor((left + width) / CPX) + 1, math.floor((top + height) / CPX) + 1
  local mx, my = (left + width / 2) / CPX, (top + height / 2) / CPX
  local best, bd
  for cy = math.max(0, c0y), math.min(self.ch - 1, c1y) do
    for cx = math.max(0, c0x), math.min(self.cw - 1, c1x) do
      local key = cy * self.cw + cx
      if not self:ready(key) then
        local d = (cx + 0.5 - mx) ^ 2 + (cy + 0.5 - my) ^ 2
        if not bd or d < bd then best, bd = key, d end
      end
    end
  end
  if not best then return end
  local cx, cy = best % self.cw, math.floor(best / self.cw)
  local from = (self.pending and self.pending[best]) or 0
  if self.dirty and self.dirty[best] then from = 0 end
  self.used[best] = self.frame                     -- (don't let the cache throw it away straight off)
  self:bakeRows(cx, cy, from, math.min(CH, from + Terrain.PREFETCH_ROWS))
end

--- Mark the chunk containing tile (tx, ty) (and neighbours' edges) for re-baking.
function Terrain:invalidate(tx, ty)
  self.dirty = self.dirty or {}
  for oy = -1, 1 do
    for ox = -1, 1 do
      local cx, cy = math.floor((tx + ox) / CH), math.floor((ty + oy) / CH)
      if cx >= 0 and cy >= 0 and cx < self.cw and cy < self.ch then self.dirty[cy * self.cw + cx] = true end
    end
  end
end

--- Draw the chunks overlapping the given world-pixel rectangle.
function Terrain:draw(left, top, width, height)
  local c0x, c0y = math.max(0, math.floor(left / CPX)), math.max(0, math.floor(top / CPX))
  local c1x = math.min(self.cw - 1, math.floor((left + width) / CPX))
  local c1y = math.min(self.ch - 1, math.floor((top + height) / CPX))
  love.graphics.setColor(1, 1, 1, 1)
  self.frame = self.frame + 1
  for cy = c0y, c1y do
    for cx = c0x, c1x do
      local key = cy * self.cw + cx
      self.used[key] = self.frame
      if not self:ready(key) then
        if self.dirty and self.dirty[key] then self.pending[key] = nil end
        self:bake(cx, cy)
      end
      love.graphics.draw(self.chunks[key], cx * CPX, cy * CPX)
    end
  end
end

--- Bake everything up front (call during loading).
-- Big maps bake as they come into view instead (see MAX_CHUNKS).
function Terrain:bakeAll()
  if self.cw * self.ch > Terrain.MAX_CHUNKS then return end
  for cy = 0, self.ch - 1 do for cx = 0, self.cw - 1 do self:bake(cx, cy) end end
end

return Terrain
