local HumpCamera = require("libs.hump.camera")

local CameraSystem = {}
CameraSystem.__index = CameraSystem

function CameraSystem.new(x, y)
    local self = setmetatable({}, CameraSystem)
    self.camera = HumpCamera(x or 0, y or 0)
    self.x = x or 0
    self.y = y or 0
    self.targetX = self.x
    self.targetY = self.y
    self.zoom = 1
    self.targetZoom = 1
    self.lerpSpeed = 5.5
    self.zoomLerp = 6
    self.paused = false
    return self
end

function CameraSystem:setTarget(x, y)
    self.targetX = x
    self.targetY = y
end

function CameraSystem:snapTo(x, y)
    self.x = x
    self.y = y
    self.targetX = x
    self.targetY = y
end

function CameraSystem:setPaused(paused)
    self.paused = paused and true or false
end

function CameraSystem:update(dt)
    if not self.paused then
        local follow = math.min(1, self.lerpSpeed * dt)
        self.x = self.x + (self.targetX - self.x) * follow
        self.y = self.y + (self.targetY - self.y) * follow
    end

    local zoomFollow = math.min(1, self.zoomLerp * dt)
    self.zoom = self.zoom + (self.targetZoom - self.zoom) * zoomFollow

    self.camera:lookAt(self.x, self.y)
    self.camera:zoomTo(self.zoom)
end

function CameraSystem:attach()
    self.camera:attach()
end

function CameraSystem:detach()
    self.camera:detach()
end

return CameraSystem
