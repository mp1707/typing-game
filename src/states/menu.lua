local Gamestate = require("libs.hump.gamestate")
local FontLoader = require("src.systems.font_loader")
local RenderScale = require("src.systems.render_scale")
local PlayState = require("src.states.play")

local MenuState = {}

function MenuState:enter()
    self.uiScale = RenderScale.getUIScale()
    self.titleFont = FontLoader.load(54 * self.uiScale)
    self.bodyFont = FontLoader.load(22 * self.uiScale)
    self.blinkClock = 0
end

function MenuState:update(dt)
    self.blinkClock = self.blinkClock + dt
end

function MenuState:keypressed(key)
    if key == "return" or key == "kpenter" or key == "space" then
        Gamestate.switch(PlayState, { level = "levels.level_01" })
        return
    end

    if key == "escape" then
        love.event.quit()
    end
end

function MenuState:draw()
    local ui = self.uiScale
    local w, h = love.graphics.getDimensions()
    love.graphics.clear(0, 0, 0, 1)

    love.graphics.setFont(self.titleFont)
    love.graphics.setColor(1, 1, 1, 1)
    local title = "THE GLASS ORBIT"
    love.graphics.print(title, (w - self.titleFont:getWidth(title)) * 0.5, h * 0.25)

    love.graphics.setFont(self.bodyFont)
    love.graphics.setColor(0.7, 0.7, 0.7, 1)
    local subtitle = "Experimental Narrative Typing Prototype"
    love.graphics.print(subtitle, (w - self.bodyFont:getWidth(subtitle)) * 0.5, h * 0.25 + (80 * ui))

    local blink = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(self.blinkClock * 3))
    love.graphics.setColor(0.0, 1.0, 1.0, blink)
    local prompt = "Press Enter to Drift Into The Void"
    love.graphics.print(prompt, (w - self.bodyFont:getWidth(prompt)) * 0.5, h * 0.6)

    love.graphics.setColor(0.5, 0.5, 0.5, 1)
    local controls = "Type exact characters. At crossroads, choose with A/B."
    love.graphics.print(controls, (w - self.bodyFont:getWidth(controls)) * 0.5, h * 0.72)
end

return MenuState
