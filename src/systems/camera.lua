local HumpCamera = require("libs.hump.camera")

local CameraSystem = {}
CameraSystem.__index = CameraSystem

local function normalizeAngle(angle)
    return math.atan2(math.sin(angle), math.cos(angle))
end

local function shortestDelta(fromAngle, toAngle)
    return normalizeAngle(toAngle - fromAngle)
end

function CameraSystem.new(x, y, zoom)
    local self = setmetatable({}, CameraSystem)
    self.camera = HumpCamera(x or 0, y or 0)
    self.x = x or 0
    self.y = y or 0
    self.renderX = self.x
    self.renderY = self.y
    self.targetX = self.x
    self.targetY = self.y
    self.zoom = zoom or 3
    self.targetZoom = self.zoom
    self.lerpSpeed = 5.5
    self.zoomLerp = 6
    self.rotation = 0
    self.targetRotation = 0
    self.rotationLerp = 3.2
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

function CameraSystem:setTargetRotation(angle)
    local base = self.targetRotation or self.rotation
    self.targetRotation = base + shortestDelta(base, angle or 0)
end

function CameraSystem:snapRotation(angle)
    local normalized = normalizeAngle(angle or 0)
    self.rotation = normalized
    self.targetRotation = normalized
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

    local rotationFollow = math.min(1, self.rotationLerp * dt)
    self.rotation = self.rotation + (self.targetRotation - self.rotation) * rotationFollow

    local safeZoom = math.max(self.zoom, 0.0001)
    self.renderX = math.floor(self.x * safeZoom + 0.5) / safeZoom
    self.renderY = math.floor(self.y * safeZoom + 0.5) / safeZoom

    self.camera:lookAt(self.renderX, self.renderY)
    self.camera:zoomTo(self.zoom)
    self.camera.rot = self.rotation
end

function CameraSystem:attach()
    self.camera:attach()
end

function CameraSystem:detach()
    self.camera:detach()
end

return CameraSystem
