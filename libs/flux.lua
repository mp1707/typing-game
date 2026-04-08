local flux = {}

local tweens = {}

flux.easing = {
    linear = function(t)
        return t
    end,
    quadin = function(t)
        return t * t
    end,
    quadout = function(t)
        return 1 - (1 - t) * (1 - t)
    end,
    quadinout = function(t)
        if t < 0.5 then
            return 2 * t * t
        end
        return 1 - ((-2 * t + 2) ^ 2) * 0.5
    end
}

local Tween = {}
Tween.__index = Tween

function Tween:ease(easing)
    if type(easing) == "function" then
        self.easeFn = easing
    elseif flux.easing[easing] then
        self.easeFn = flux.easing[easing]
    end
    return self
end

function Tween:oncomplete(callback)
    self.complete = callback
    return self
end

function Tween:delay(seconds)
    self.delayTime = seconds or 0
    return self
end

function flux.to(obj, duration, vars)
    local tween = setmetatable({
        obj = obj,
        duration = math.max(duration or 0.001, 0.001),
        elapsed = 0,
        vars = vars,
        starts = {},
        easeFn = flux.easing.linear,
        delayTime = 0,
        complete = nil
    }, Tween)

    for key, target in pairs(vars) do
        if type(target) == "number" then
            tween.starts[key] = tonumber(obj[key]) or 0
        end
    end

    table.insert(tweens, tween)
    return tween
end

function flux.clear(obj)
    for i = #tweens, 1, -1 do
        if tweens[i].obj == obj then
            table.remove(tweens, i)
        end
    end
end

function flux.update(dt)
    for i = #tweens, 1, -1 do
        local tween = tweens[i]

        if tween.delayTime > 0 then
            tween.delayTime = tween.delayTime - dt
        else
            tween.elapsed = tween.elapsed + dt
            local t = math.min(1, tween.elapsed / tween.duration)
            local eased = tween.easeFn(t)

            for key, target in pairs(tween.vars) do
                local start = tween.starts[key]
                if start ~= nil then
                    tween.obj[key] = start + (target - start) * eased
                end
            end

            if t >= 1 then
                if tween.complete then
                    tween.complete()
                end
                table.remove(tweens, i)
            end
        end
    end
end

return flux
