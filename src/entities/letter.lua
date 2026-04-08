local Letter = {}
Letter.__index = Letter

local GRAVITY = 980

local function round(value)
    if value >= 0 then
        return math.floor(value + 0.5)
    end
    return math.ceil(value - 0.5)
end

function Letter.new(config)
    local self = setmetatable({}, Letter)
    self.char = config.char or ""
    self.x = config.x or 0
    self.y = config.y or 0
    self.baseX = self.x
    self.baseY = self.y
    self.rotation = config.rotation or 0
    self.scale = config.scale or 1
    self.alpha = config.alpha or 1
    self.state = config.state or "untyped"
    self.effect = config.effect
    self.nodeId = config.nodeId
    self.branchId = config.branchId
    self.index = config.index or 0

    self.vx = 0
    self.vy = 0
    self.angularVelocity = 0
    self.time = 0
    self.pop = 0
    return self
end

function Letter:setState(state)
    self.state = state
end

function Letter:markTyped()
    self.state = "typed"
    self.alpha = 1
    self.pop = 1
end

function Letter:activate()
    self.state = "active"
    self.alpha = 1
end

function Letter:shatter()
    self.state = "shattered"
    self.vx = (love.math.random() - 0.5) * 220
    self.vy = -love.math.random() * 160
    self.angularVelocity = (love.math.random() - 0.5) * 12
    self.alpha = 1
end

function Letter:update(dt)
    self.time = self.time + dt
    self.pop = math.max(0, self.pop - dt * 7.5)

    if self.state == "shattered" then
        self.vy = self.vy + GRAVITY * dt
        self.x = self.x + self.vx * dt
        self.y = self.y + self.vy * dt
        self.rotation = self.rotation + self.angularVelocity * dt
        self.alpha = math.max(0, self.alpha - dt * 0.6)
    end
end

function Letter:draw(font, palette, clock, visibilityAlpha)
    local color = palette.untyped
    local alpha = 1

    if self.state == "untyped" then
        color = palette.untyped
    elseif self.state == "active" then
        color = palette.active
        alpha = 0.7 + 0.3 * (0.5 + 0.5 * math.sin(clock * 8))
    elseif self.state == "typed" then
        color = palette.typed
        alpha = self.alpha
    elseif self.state == "shattered" then
        color = palette.error
        alpha = self.alpha
    end

    local jitterX, jitterY = 0, 0
    if self.effect == "vibrate" and self.state ~= "shattered" then
        jitterX = round(math.sin(clock * 32 + self.index) * 0.8)
        jitterY = round(math.cos(clock * 28 + self.index) * 0.8)
    end

    local visibility = visibilityAlpha or 1
    alpha = alpha * visibility
    if alpha <= 0 then
        return
    end

    love.graphics.setFont(font)

    local drawX = round(self.x + jitterX)
    local drawY = round(self.y + jitterY)
    local originX = round(font:getWidth(self.char) * 0.5)
    local originY = round(font:getHeight() * 0.5)

    love.graphics.setColor(color[1], color[2], color[3], alpha)
    love.graphics.print(
        self.char,
        drawX,
        drawY,
        self.rotation,
        self.scale,
        self.scale,
        originX,
        originY
    )
end

return Letter
