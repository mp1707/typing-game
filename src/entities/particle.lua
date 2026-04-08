local Particle = {}
Particle.__index = Particle

function Particle.new(config)
    local self = setmetatable({}, Particle)
    self.char = config.char or "*"
    self.x = config.x or 0
    self.y = config.y or 0
    self.vx = config.vx or 0
    self.vy = config.vy or -80
    self.gravity = config.gravity or 900
    self.life = config.life or 1.2
    self.maxLife = self.life
    self.rotation = config.rotation or 0
    self.angularVelocity = config.angularVelocity or ((love.math.random() - 0.5) * 8)
    self.scale = config.scale or 1
    self.color = config.color or {1, 0, 0}
    return self
end

function Particle:update(dt)
    self.vy = self.vy + self.gravity * dt
    self.x = self.x + self.vx * dt
    self.y = self.y + self.vy * dt
    self.rotation = self.rotation + self.angularVelocity * dt
    self.life = self.life - dt
end

function Particle:isAlive()
    return self.life > 0
end

function Particle:draw(font)
    local alpha = math.max(0, self.life / self.maxLife)
    love.graphics.setFont(font)
    love.graphics.setColor(self.color[1], self.color[2], self.color[3], alpha)
    love.graphics.print(
        self.char,
        self.x,
        self.y,
        self.rotation,
        self.scale,
        self.scale,
        font:getWidth(self.char) * 0.5,
        font:getHeight() * 0.5
    )
end

return Particle
