local Gamestate = require("libs.hump.gamestate")
local Flux = require("libs.flux")
local FontLoader = require("src.systems.font_loader")
local CameraSystem = require("src.systems.camera")
local RenderScale = require("src.systems.render_scale")
local TextParser = require("src.systems.text_parser")
local InputHandler = require("src.systems.input_handler")
local Particle = require("src.entities.particle")
local GameOverState = require("src.states.gameover")

local PlayState = {}
local STORY_LAYOUT_SCALE = 4
local BASE_STORY_FONT_SIZE = 26

local function addParticle(list, config)
    list[#list + 1] = Particle.new(config)
end

local function sortedKeys(tbl)
    local keys = {}
    for key in pairs(tbl) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

function PlayState:enter(_, options)
    options = options or {}
    self.levelPath = options.level or "levels.level_01"
    self.level = require(self.levelPath)
    self.storyLayoutScale = STORY_LAYOUT_SCALE
    self.parsed = TextParser.parse(self.level, {
        distanceScale = self.storyLayoutScale
    })

    self.uiScale = RenderScale.getUIScale()
    self.storyFont = FontLoader.load(math.floor(BASE_STORY_FONT_SIZE * self.storyLayoutScale + 0.5))
    self.uiFont = FontLoader.load(18 * self.uiScale)
    self.bigUIFont = FontLoader.load(24 * self.uiScale)

    self.palette = {
        bg = { 0, 0, 0 },
        untyped = { 0.16, 0.16, 0.16 },
        active = { 1, 1, 1 },
        typed = { 1.0, 0.75, 0.08 },
        spark = { 1.0, 0.84, 0.3 },
        error = { 0.8627, 0.0784, 0.2353 }
    }

    self.cameraZooms = {
        typing = 1,
        crossroad = 1
    }

    self.cameraSystem = CameraSystem.new(0, 0, self.cameraZooms.typing)
    self.cameraInitialized = false
    self.clock = 0

    self.mode = "typing_node"
    self.currentNodeId = self.level.startNode
    self.currentLetters = {}
    self.currentLetterIndex = 1
    self.activeLetter = nil
    self.pendingCrossroadId = nil
    self.currentBranch = nil
    self.selectedBranch = nil
    self.finished = false

    self.typedLetters = {}
    self.tailHoldLetters = 12
    self.tailFadeLetters = 26

    self.lookaheadVisibleLetters = 22
    self.lookaheadFadeLetters = 16
    self.crossroadVisibleLetters = 26
    self.crossroadFadeLetters = 16
    self.visibleLetters = {}

    self.particles = {}

    self:beginNode(self.currentNodeId)
    self:rebuildVisibleLetters()
end

function PlayState:exitToMenu()
    local MenuState = require("src.states.menu")
    Gamestate.switch(MenuState)
end

function PlayState:setActiveLetter(letter)
    if self.activeLetter and self.activeLetter.state == "active" then
        self.activeLetter:setState("untyped")
    end
    self.activeLetter = letter

    if self.activeLetter then
        self.activeLetter:activate()
        self.cameraSystem:setTarget(self.activeLetter.x, self.activeLetter.y)
        self.cameraSystem:setTargetRotation(self.activeLetter.rotation)
    end
end

function PlayState:refreshTail()
    local total = #self.typedLetters
    for i, letter in ipairs(self.typedLetters) do
        local age = total - i
        if age < self.tailHoldLetters then
            letter.alpha = 1
        elseif age < (self.tailHoldLetters + self.tailFadeLetters) then
            letter.alpha = 1 - ((age - self.tailHoldLetters) / self.tailFadeLetters)
        else
            letter.alpha = 0
        end
    end
end

local function setVisibility(map, letter, alpha)
    if alpha <= 0 then
        return
    end
    local previous = map[letter]
    if not previous or alpha > previous then
        map[letter] = alpha
    end
end

function PlayState:rebuildVisibleLetters()
    local visible = {}

    for _, letter in ipairs(self.parsed.letters) do
        if letter.state == "shattered" then
            setVisibility(visible, letter, letter.alpha)
        end
    end

    for _, letter in ipairs(self.typedLetters) do
        setVisibility(visible, letter, letter.alpha)
    end

    if self.mode == "typing_node" or self.mode == "typing_branch" then
        local maxDistance = self.lookaheadVisibleLetters + self.lookaheadFadeLetters
        for i = self.currentLetterIndex, #self.currentLetters do
            local distance = i - self.currentLetterIndex
            if distance > maxDistance then
                break
            end

            local alpha = 1
            if distance > self.lookaheadVisibleLetters then
                alpha = 1 - ((distance - self.lookaheadVisibleLetters) / self.lookaheadFadeLetters)
            end
            setVisibility(visible, self.currentLetters[i], alpha)
        end
    elseif self.mode == "crossroad" then
        local crossroad = self.parsed.crossroads[self.pendingCrossroadId]
        if crossroad then
            local maxDistance = self.crossroadVisibleLetters + self.crossroadFadeLetters
            for _, key in ipairs(sortedKeys(crossroad.branches)) do
                local branch = crossroad.branches[key]
                for i, letter in ipairs(branch.letters) do
                    local distance = i - 1
                    if distance > maxDistance then
                        break
                    end

                    local alpha = 1
                    if distance > self.crossroadVisibleLetters then
                        alpha = 1 - ((distance - self.crossroadVisibleLetters) / self.crossroadFadeLetters)
                    end
                    setVisibility(visible, letter, alpha)
                end
            end
        end
    end

    self.visibleLetters = visible
end

function PlayState:beginNode(nodeId)
    self.currentNodeId = nodeId
    local node = self.level.nodes[nodeId]
    if not node then
        return
    end

    if node.type == "branch" then
        self:enterCrossroad(nodeId)
        return
    end

    self.mode = "typing_node"
    self.currentLetters = self.parsed.nodeLetters[nodeId] or {}
    self.currentLetterIndex = 1

    if #self.currentLetters == 0 then
        self:completeNode()
        return
    end

    for _, letter in ipairs(self.currentLetters) do
        if letter.state ~= "typed" and letter.state ~= "shattered" then
            letter:setState("untyped")
        end
    end

    self:setActiveLetter(self.currentLetters[1])
    if self.activeLetter and not self.cameraInitialized then
        self.cameraSystem:snapTo(self.activeLetter.x, self.activeLetter.y)
        self.cameraSystem:snapRotation(self.activeLetter.rotation)
        self.cameraInitialized = true
    end
end

function PlayState:enterCrossroad(crossroadId)
    local crossroad = self.parsed.crossroads[crossroadId]
    if not crossroad then
        return
    end

    self.mode = "crossroad"
    self.pendingCrossroadId = crossroadId
    self.currentLetters = {}
    self.currentLetterIndex = 1
    self:setActiveLetter(nil)
    self.cameraSystem:setPaused(true)
    self.cameraSystem:setTargetRotation(0)
    Flux.to(self.cameraSystem, 0.4, { targetZoom = self.cameraZooms.crossroad }):ease("quadout")

    for _, key in ipairs(sortedKeys(crossroad.branches)) do
        local branch = crossroad.branches[key]
        for i, letter in ipairs(branch.letters) do
            if i == 1 then
                letter:activate()
            else
                letter:setState("untyped")
            end
        end
    end
end

function PlayState:resolveBranchSelection(input)
    local crossroad = self.parsed.crossroads[self.pendingCrossroadId]
    if not crossroad then
        return nil
    end

    local normalized = string.lower(input)

    for key in pairs(crossroad.branches) do
        if string.lower(key) == normalized then
            return key
        end
    end

    local matches = {}
    for key, branch in pairs(crossroad.branches) do
        if branch.letters[1] and string.lower(branch.letters[1].char) == normalized then
            matches[#matches + 1] = key
        end
    end
    if #matches == 1 then
        return matches[1]
    end

    return nil
end

function PlayState:selectBranch(key)
    local crossroad = self.parsed.crossroads[self.pendingCrossroadId]
    if not crossroad then
        return
    end

    local selected = crossroad.branches[key]
    if not selected then
        return
    end

    for branchKey, branch in pairs(crossroad.branches) do
        if branchKey == key then
            for _, letter in ipairs(branch.letters) do
                letter:setState("untyped")
            end
        else
            for _, letter in ipairs(branch.letters) do
                letter:shatter()
            end
        end
    end

    self.selectedBranch = key
    self.currentBranch = selected
    self.pendingCrossroadId = nil
    self.mode = "typing_branch"
    self.cameraSystem:setPaused(false)
    Flux.to(self.cameraSystem, 0.35, { targetZoom = self.cameraZooms.typing }):ease("quadout")

    self.currentLetters = selected.letters
    self.currentLetterIndex = 1
    if #self.currentLetters == 0 then
        self:completeBranch()
        return
    end
    self:setActiveLetter(self.currentLetters[1])
end

function PlayState:handleCrossroadInput(t)
    local selectedKey = self:resolveBranchSelection(t)
    local crossroad = self.parsed.crossroads[self.pendingCrossroadId]
    if selectedKey then
        self:selectBranch(selectedKey)
        return
    end

    if crossroad then
        addParticle(self.particles, {
            char = t,
            x = crossroad.anchor.x,
            y = crossroad.anchor.y - 20,
            vx = (love.math.random() - 0.5) * 100,
            vy = -love.math.random() * 120,
            color = self.palette.error,
            life = 1.0,
            gravity = 1000
        })
    end
end

function PlayState:onCorrectInput()
    local letter = self.activeLetter
    if not letter then
        return
    end

    letter:markTyped()
    self.typedLetters[#self.typedLetters + 1] = letter
    self:refreshTail()

    local burstCount = love.math.random(10, 16)
    for i = 1, burstCount do
        local angle = love.math.random() * math.pi * 2
        local speed = love.math.random(70, 220)
        addParticle(self.particles, {
            kind = "spark",
            x = letter.x,
            y = letter.y,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed - love.math.random(20, 80),
            color = self.palette.spark,
            life = love.math.random(18, 35) * 0.01,
            gravity = 220,
            drag = 4.5,
            size = love.math.random(6, 18) * 0.1,
            shrink = 3.5
        })
    end

    self.currentLetterIndex = self.currentLetterIndex + 1
    local nextLetter = self.currentLetters[self.currentLetterIndex]
    if nextLetter then
        self:setActiveLetter(nextLetter)
        return
    end

    self:setActiveLetter(nil)
    if self.mode == "typing_branch" then
        self:completeBranch()
    else
        self:completeNode()
    end
end

function PlayState:onWrongInput(inputChar)
    if not self.activeLetter then
        return
    end

    addParticle(self.particles, {
        char = inputChar,
        x = self.activeLetter.x,
        y = self.activeLetter.y - 12,
        vx = (love.math.random() - 0.5) * 120,
        vy = -love.math.random() * 150,
        color = self.palette.error,
        life = 1.1,
        gravity = 1150
    })
end

function PlayState:completeNode()
    local node = self.level.nodes[self.currentNodeId]
    if not node then
        return
    end

    if node.isEnd then
        self:finish(node)
        return
    end

    local nextNodeId = node.nextNode
    if not nextNodeId then
        self:finish(node)
        return
    end

    local nextNode = self.level.nodes[nextNodeId]
    if nextNode and nextNode.type == "branch" then
        self:enterCrossroad(nextNodeId)
    else
        self:beginNode(nextNodeId)
    end
end

function PlayState:completeBranch()
    local nextNodeId = self.currentBranch and self.currentBranch.nextNode or nil
    self.currentBranch = nil

    if not nextNodeId then
        local node = self.level.nodes[self.currentNodeId] or {}
        self:finish(node)
        return
    end

    self:beginNode(nextNodeId)
end

function PlayState:finish(endingNode)
    if self.finished then
        return
    end
    self.finished = true

    Gamestate.switch(GameOverState, {
        levelPath = self.levelPath,
        title = self.level.title,
        endingText = endingNode.text or "",
        branch = self.selectedBranch or "None"
    })
end

function PlayState:update(dt)
    self.clock = self.clock + dt

    if self.activeLetter and self.mode ~= "crossroad" then
        self.cameraSystem:setTarget(self.activeLetter.x, self.activeLetter.y)
        self.cameraSystem:setTargetRotation(self.activeLetter.rotation)
    end

    self.cameraSystem:update(dt)

    for _, letter in ipairs(self.parsed.letters) do
        letter:update(dt)
    end

    for i = #self.particles, 1, -1 do
        local particle = self.particles[i]
        particle:update(dt)
        if not particle:isAlive() then
            table.remove(self.particles, i)
        end
    end

    self:rebuildVisibleLetters()
end

function PlayState:keypressed(key, scancode, isrepeat)
    InputHandler.keypressed(self, key, scancode, isrepeat)
end

function PlayState:textinput(t)
    InputHandler.textinput(self, t)
end

function PlayState:drawWorld()
    for _, letter in ipairs(self.parsed.letters) do
        local alpha = self.visibleLetters[letter] or 0
        if alpha > 0.01 then
            letter:draw(self.storyFont, self.palette, self.clock, alpha)
        end
    end

    for _, particle in ipairs(self.particles) do
        particle:draw(self.storyFont)
    end
end

function PlayState:drawUI()
    local ui = self.uiScale
    local w = love.graphics.getWidth()
    love.graphics.setFont(self.bigUIFont)
    love.graphics.setColor(0.7, 0.7, 0.7, 1)
    love.graphics.print(self.level.title, 24 * ui, 18 * ui)

    love.graphics.setFont(self.uiFont)
    love.graphics.setColor(0.35, 0.35, 0.35, 1)
    local hint = "Esc: Menu"
    love.graphics.print(hint, w - self.uiFont:getWidth(hint) - (24 * ui), 22 * ui)

    if self.mode == "crossroad" then
        love.graphics.setColor(1, 1, 1, 1)
        local text = "Crossroads: choose branch with A or B"
        love.graphics.print(text, (w - self.uiFont:getWidth(text)) * 0.5, 22 * ui)
    end
end

function PlayState:draw()
    love.graphics.clear(self.palette.bg[1], self.palette.bg[2], self.palette.bg[3], 1)

    self.cameraSystem:attach()
    self:drawWorld()
    self.cameraSystem:detach()

    self:drawUI()
end

return PlayState
