--- Tiny state machine. A state is a table with optional hooks:
--   enter(app, ...), leave(app), update(app, dt), draw(app), resize(app)
-- Only one state is active; menus that overlay gameplay will push sub-states
-- inside the gameplay state rather than here.

local App = {}
App.__index = App

function App.new(ctx)
  local self = setmetatable({}, App)
  self.ctx = ctx          -- shared services: input, layout, fonts, settings...
  self.state = nil
  return self
end

function App:switch(state, ...)
  if self.state and self.state.leave then self.state.leave(self) end
  self.state = state
  if state.enter then state.enter(self, ...) end
end

function App:update(dt)
  if self.state and self.state.update then self.state.update(self, dt) end
end

function App:draw()
  if self.state and self.state.draw then self.state.draw(self) end
end

--- Forward a named event (e.g. "suspend", "quit") to the current state, if it handles it.
function App:event(name, ...)
  if self.state and self.state[name] then return self.state[name](self, ...) end
end

function App:resize()
  if self.state and self.state.resize then self.state.resize(self) end
end

return App
