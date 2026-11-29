--- Small shader effects (playtest #6): flowing water and trees swaying in a breeze.
-- Both are shaders, not frame animations. The water stays on the pixel grid; the
-- sway is deliberately smooth (playtest feedback: "smooth, not crisp").
-- If a device can't compile a shader, the effect is simply skipped.
--
-- Water: a flow map (one texel per tile, filtered so it bends smoothly round
-- meanders) says which way each water tile flows: along a river or creek, or not
-- at all in a pond. The shader draws short highlight streaks drifting along the
-- flow, and a slow twinkle on still water, away from the shore.
--
-- Sway: each tree or bush is drawn with a shader that slides its rows sideways
-- smoothly (blending between pixels, not snapping to them), more at the top than
-- at the trunk, with a slow gusting breeze.

local World = require("src.sim.world")
local P = require("src.gfx.palette")

local M = {}

local WATER_SRC = [[
extern Image flowMap;
extern vec2 mapPx;
extern float time;
extern vec4 hiCol;

float hash(float n) { return fract(sin(n) * 43758.5453); }

vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec2 wp = floor(tc * mapPx) + 0.5;               // this world pixel
  vec4 fm = Texel(flowMap, wp / mapPx);
  if (fm.b < 0.8) return vec4(0.0);                // land, or too near the shore
  vec2 f = fm.rg * 2.0 - 1.0;
  float sp = length(f);
  float a = 0.0;
  if (sp > 0.25) {                                 // running water: streaks drift downstream
    vec2 d = f / sp;
    vec2 n = vec2(-d.y, d.x);
    float along = dot(wp, d);
    float across = dot(wp, n);
    float lane = floor(across / 4.0);
    float s = fract((along - time * 13.0) / 30.0 + hash(lane * 12.9898));
    if (s < 0.16 && mod(floor(across), 4.0) < 1.0 && hash(lane * 7.31) > 0.35) a = 0.75;
  } else {                                         // still water: a slow twinkle
    vec2 cell = floor(wp / 7.0);
    float h = hash(dot(cell, vec2(12.9898, 78.233)) + floor(time * 1.1) * 3.71);
    vec2 inCell = mod(wp, 7.0);
    if (h > 0.93 && inCell.y < 1.0 && inCell.x < 3.0) a = 0.45;
  }
  return vec4(hiCol.rgb, a * hiCol.a);
}
]]

local SWAY_SRC = [[
extern float time;
extern float phase;
extern float amp;
extern vec4 quadUV;      // x, y, w, h of the sprite in the atlas (0..1)
extern vec2 texSize;

// One texel of the sprite, transparent outside it, premultiplied.
vec4 px(Image tex, float x, float y) {
  float u = (x + 0.5) / texSize.x;
  if (u < quadUV.x || u > quadUV.x + quadUV.z) return vec4(0.0);
  vec4 c = Texel(tex, vec2(u, y));
  return vec4(c.rgb * c.a, c.a);
}

vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  float yf = clamp((tc.y - quadUV.y) / quadUV.w, 0.0, 1.0);   // 0 at the top, 1 at the foot
  float k = pow(clamp((0.85 - yf) / 0.85, 0.0, 1.0), 1.3);   // the foot stays planted
  float gust = 0.55 + 0.45 * sin(time * 0.37 + phase * 0.13);
  float off = sin(time * 1.6 + phase + yf * 1.4) * amp * gust * k;
  // Smooth, not pixel-snapped: blend the two texels either side of the shifted spot.
  float x = tc.x * texSize.x - 0.5 - off;
  float x0 = floor(x);
  vec4 c = mix(px(tex, x0, tc.y), px(tex, x0 + 1.0, tc.y), x - x0);
  if (c.a <= 0.0) return vec4(0.0);
  return vec4(c.rgb / c.a, c.a) * color;
}
]]

local function compile(src)
  local ok, sh = pcall(love.graphics.newShader, src)
  if ok then return sh end
  print("fx: shader skipped: " .. tostring(sh))
  return nil
end

--- Flow per water tile: along the longer straight run of water through it
-- (rivers and creeks), still where it's as wide as it is long (ponds, lakes),
-- then smoothed so bends turn gently. Returns an Image (one texel per tile).
function M.flowMap(w)
  local W, H = w.w, w.h
  local function water(x, y) return World.tile(w, x, y) == World.WATER end
  local fx, fy = {}, {}
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local i = y * W + x + 1
      fx[i], fy[i] = 0, 0
      if water(x, y) then
        local h, v = 1, 1
        for k = 1, 7 do if water(x + k, y) then h = h + 1 else break end end
        for k = 1, 7 do if water(x - k, y) then h = h + 1 else break end end
        for k = 1, 7 do if water(x, y + k) then v = v + 1 else break end end
        for k = 1, 7 do if water(x, y - k) then v = v + 1 else break end end
        if h > v * 1.6 then fx[i] = 1 elseif v > h * 1.6 then fy[i] = 1 end
      end
    end
  end
  local data = love.image.newImageData(W, H)
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local sx, sy, n = 0, 0, 0
      if water(x, y) then
        for oy = -1, 1 do
          for ox = -1, 1 do
            local xx, yy = x + ox, y + oy
            if xx >= 0 and yy >= 0 and xx < W and yy < H and water(xx, yy) then
              local j = yy * W + xx + 1
              sx, sy, n = sx + fx[j], sy + fy[j], n + 1
            end
          end
        end
      end
      local vx, vy = n > 0 and sx / n or 0, n > 0 and sy / n or 0
      data:setPixel(x, y, 0.5 + vx * 0.5, 0.5 + vy * 0.5, water(x, y) and 1 or 0, 1)
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("linear", "linear")
  return img
end

--- Set up for a world (call when a run starts).
function M.init(w)
  M.water = M.water or compile(WATER_SRC)
  M.sway = M.sway or compile(SWAY_SRC)
  M.flow = nil
  if M.water then
    M.flow = M.flowMap(w)
    M.mapPx = { w.w * 16, w.h * 16 }
    M.mesh = M.mesh or love.graphics.newMesh(4, "fan", "stream")
  end
end

--- Draw the water's moving highlights over the visible world rectangle.
function M.drawWater(t, left, top, width, height)
  if not (M.water and M.flow) then return end
  local mw, mh = M.mapPx[1], M.mapPx[2]
  local x0, y0 = math.max(0, left), math.max(0, top)
  local x1, y1 = math.min(mw, left + width), math.min(mh, top + height)
  if x1 <= x0 or y1 <= y0 then return end
  M.mesh:setVertices({
    { x0, y0, x0 / mw, y0 / mh }, { x1, y0, x1 / mw, y0 / mh },
    { x1, y1, x1 / mw, y1 / mh }, { x0, y1, x0 / mw, y1 / mh },
  })
  local hi = P.C("water", 3)
  M.water:send("flowMap", M.flow)
  M.water:send("mapPx", M.mapPx)
  M.water:send("time", t)
  M.water:send("hiCol", { hi[1] * 0.4 + 0.6, hi[2] * 0.4 + 0.6, hi[3] * 0.4 + 0.6, 1 })
  love.graphics.setShader(M.water)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(M.mesh)
  love.graphics.setShader()
end

-- The sprite is drawn PAD pixels wider each side so the canopy can lean past its
-- own frame; the shader only ever samples inside the original sprite.
local PAD = 6
local padded = setmetatable({}, { __mode = "k" })

--- Draw a tree or bush sprite swaying. `amp`: pixels at the very top.
function M.drawSwaying(img, quad, x, y, t, phase, amp)
  if not M.sway then love.graphics.draw(img, quad, x, y); return end
  local qx, qy, qw, qh = quad:getViewport()
  local iw, ih = img:getDimensions()
  local wide = padded[quad]
  if not wide then
    wide = love.graphics.newQuad(qx - PAD, qy, qw + PAD * 2, qh, iw, ih)
    padded[quad] = wide
  end
  M.sway:send("time", t)
  M.sway:send("phase", phase)
  M.sway:send("amp", amp)
  M.sway:send("quadUV", { qx / iw, qy / ih, qw / iw, qh / ih })
  M.sway:send("texSize", { iw, ih })
  love.graphics.setShader(M.sway)
  love.graphics.draw(img, wide, x - PAD, y)
  love.graphics.setShader()
end

return M
