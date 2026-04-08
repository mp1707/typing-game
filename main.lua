local Gamestate = require("libs.hump.gamestate")
local Flux = require("libs.flux")
local MenuState = require("src.states.menu")

function love.load()
    love.graphics.setBackgroundColor(0, 0, 0, 1)
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.keyboard.setKeyRepeat(false)
    Gamestate.switch(MenuState)
end

function love.update(dt)
    Flux.update(dt)
    Gamestate.update(dt)
end

function love.draw()
    Gamestate.draw()
end

function love.keypressed(key, scancode, isrepeat)
    Gamestate.keypressed(key, scancode, isrepeat)
end

function love.textinput(t)
    Gamestate.textinput(t)
end

function love.resize(w, h)
    Gamestate.resize(w, h)
end
