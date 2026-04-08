local Gamestate = {
    current = nil
}

local function dispatch(method, ...)
    if Gamestate.current and Gamestate.current[method] then
        return Gamestate.current[method](Gamestate.current, ...)
    end
    return nil
end

function Gamestate.switch(nextState, ...)
    local previous = Gamestate.current
    if previous and previous.leave then
        previous:leave(nextState)
    end

    Gamestate.current = nextState

    if nextState and nextState.enter then
        nextState:enter(previous, ...)
    end
end

function Gamestate.update(dt)
    dispatch("update", dt)
end

function Gamestate.draw()
    dispatch("draw")
end

function Gamestate.keypressed(key, scancode, isrepeat)
    dispatch("keypressed", key, scancode, isrepeat)
end

function Gamestate.textinput(t)
    dispatch("textinput", t)
end

function Gamestate.resize(w, h)
    dispatch("resize", w, h)
end

return Gamestate
