local Gamestate = require("libs.hump.gamestate")
local FontLoader = require("src.systems.font_loader")
local RenderScale = require("src.systems.render_scale")

local GameOverState = {}

function GameOverState:enter(_, payload)
    payload = payload or {}
    self.levelPath = payload.levelPath or "levels.level_01"
    self.title = payload.title or "The Glass Orbit"
    self.endingText = payload.endingText or ""
    self.branch = payload.branch or "?"

    self.uiScale = RenderScale.getUIScale()
    self.titleFont = FontLoader.load(48 * self.uiScale)
    self.bodyFont = FontLoader.load(22 * self.uiScale)
    self.smallFont = FontLoader.load(18 * self.uiScale)
end

function GameOverState:keypressed(key)
    if key == "return" or key == "kpenter" or key == "r" then
        local PlayState = require("src.states.play")
        Gamestate.switch(PlayState, { level = self.levelPath })
        return
    end

    if key == "escape" or key == "m" then
        local MenuState = require("src.states.menu")
        Gamestate.switch(MenuState)
    end
end

function GameOverState:draw()
    local ui = self.uiScale
    local w, h = love.graphics.getDimensions()
    love.graphics.clear(0, 0, 0, 1)

    love.graphics.setFont(self.titleFont)
    love.graphics.setColor(1, 1, 1, 1)
    local header = "END OF ORBIT"
    love.graphics.print(header, (w - self.titleFont:getWidth(header)) * 0.5, h * 0.16)

    love.graphics.setFont(self.bodyFont)
    love.graphics.setColor(0, 1, 1, 1)
    local branchLine = "Chosen Path: " .. tostring(self.branch)
    love.graphics.print(branchLine, (w - self.bodyFont:getWidth(branchLine)) * 0.5, h * 0.34)

    love.graphics.setColor(0.9, 0.9, 0.9, 1)
    local maxWidth = math.floor(w * 0.72)
    local _, wrapped = self.bodyFont:getWrap(self.endingText, maxWidth)
    local y = h * 0.42
    for _, line in ipairs(wrapped) do
        love.graphics.print(line, (w - self.bodyFont:getWidth(line)) * 0.5, y)
        y = y + self.bodyFont:getHeight() + (4 * ui)
    end

    love.graphics.setFont(self.smallFont)
    love.graphics.setColor(0.6, 0.6, 0.6, 1)
    local prompt = "Press Enter to replay • Press M or Esc for menu"
    love.graphics.print(prompt, (w - self.smallFont:getWidth(prompt)) * 0.5, h * 0.84)
end

return GameOverState
