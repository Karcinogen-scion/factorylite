--- Developer tool: render whole generated maps to PNG files, then quit.
--   FL_STATE=mapdump FL_DUMP=/path/prefix FL_SEEDS=1,2,3 love .

local Gen = require("src.gen.worldgen")
local Terrain = require("src.render.terrain")

local S = {}

function S.enter(app)
  local level = require(os.getenv("FL_LEVEL") == "2" and "data.levels.level02" or "data.levels.level01")
  if os.getenv("FL_SANDBOX") then                  -- "size=3,ore=1,...": a Sandbox map
    local SB = require("data.levels.sandbox")
    local o = SB.defaults()
    for k, v in os.getenv("FL_SANDBOX"):gmatch("(%w+)=(%d+)") do o[k] = tonumber(v) end
    level = SB.level(o)
  end
  local prefix = os.getenv("FL_DUMP") or "map"
  local core = love.graphics.newImage("assets/sprites/core.png")
  local atlas, quads = Terrain.quads()
  for seedStr in (os.getenv("FL_SEEDS") or "1"):gmatch("[^,]+") do
    local w = Gen.generate(level, tonumber(seedStr))
    local terrain = Terrain.new(w)
    local canvas = love.graphics.newCanvas(w.w * 16, w.h * 16)
    love.graphics.push("all")
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)
    terrain:draw(0, 0, w.w * 16, w.h * 16)
    love.graphics.setCanvas(canvas)
    for _, d in ipairs(w.decor) do
      if d.kind == "tree" then love.graphics.draw(atlas, quads["tree_" .. d.v], d.x * 16 - 9, d.y * 16 - 22)
      else love.graphics.draw(atlas, quads["bush_" .. d.v], d.x * 16, d.y * 16 + 3) end
    end
    love.graphics.draw(core, w.core.x * 16, w.core.y * 16)
    love.graphics.setCanvas()
    love.graphics.pop()
    local data = canvas:newImageData()
    local f = assert(io.open(("%s_%s.png"):format(prefix, seedStr), "wb"))
    f:write(data:encode("png"):getString())
    f:close()
  end
  love.event.quit()
end

function S.draw(app) end

return S
