-- LÖVE configuration. Runs before main.lua.

function love.conf(t)
  t.identity = "factorylite"          -- save folder name (kept from the working title so saves carry over)
  t.version = "11.5"
  t.console = false
  t.accelerometerjoystick = false     -- Android: don't expose the accelerometer as a joystick
  t.gammacorrect = false

  t.window.title = "Sprout & Sprocket"
  t.window.width = 720                -- RG Rotate's native size; desktop window is resizable
  t.window.height = 720
  t.window.resizable = true
  t.window.minwidth = 240
  t.window.minheight = 240
  t.window.vsync = 1
  t.window.highdpi = false
  t.window.usedpiscale = false        -- we do our own integer scaling

  t.modules.physics = false           -- not used
  t.modules.video = false
end
