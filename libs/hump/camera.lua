local Camera = {}
Camera.__index = Camera

local function newCamera(x, y)
    return setmetatable({
        x = x or 0,
        y = y or 0,
        scale = 1,
        rot = 0
    }, Camera)
end

function Camera:lookAt(x, y)
    self.x = x
    self.y = y
end

function Camera:move(dx, dy)
    self.x = self.x + dx
    self.y = self.y + dy
end

function Camera:rotate(dr)
    self.rot = self.rot + dr
end

function Camera:zoomTo(scale)
    self.scale = scale
end

function Camera:attach()
    local w, h = love.graphics.getDimensions()
    love.graphics.push()
    love.graphics.translate(w * 0.5, h * 0.5)
    love.graphics.scale(self.scale)
    love.graphics.rotate(-self.rot)
    love.graphics.translate(-self.x, -self.y)
end

function Camera:detach()
    love.graphics.pop()
end

function Camera:worldCoords(x, y)
    local w, h = love.graphics.getDimensions()
    local tx = x - w * 0.5
    local ty = y - h * 0.5
    local cosr = math.cos(self.rot)
    local sinr = math.sin(self.rot)

    local rx = tx * cosr - ty * sinr
    local ry = tx * sinr + ty * cosr
    return (rx / self.scale) + self.x, (ry / self.scale) + self.y
end

return setmetatable(Camera, {
    __call = function(_, ...)
        return newCamera(...)
    end
})
