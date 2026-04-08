local ok, utf8Lib = pcall(require, "utf8")
local utf8 = ok and utf8Lib or _G.utf8
local Letter = require("src.entities.letter")

local TextParser = {}

local DEFAULT_SPACING = 15

local function atan2(y, x)
    if math.atan2 then
        return math.atan2(y, x)
    end

    if x > 0 then
        return math.atan(y / x)
    elseif x < 0 and y >= 0 then
        return math.atan(y / x) + math.pi
    elseif x < 0 and y < 0 then
        return math.atan(y / x) - math.pi
    elseif x == 0 and y > 0 then
        return math.pi * 0.5
    elseif x == 0 and y < 0 then
        return -math.pi * 0.5
    end
    return 0
end

local function degToRad(deg)
    return deg * math.pi / 180
end

local function cloneCursor(cursor)
    return {
        x = cursor.x,
        y = cursor.y,
        angle = cursor.angle
    }
end

local function rotate(x, y, angle)
    local c = math.cos(angle)
    local s = math.sin(angle)
    return x * c - y * s, x * s + y * c
end

local function toChars(text)
    if not utf8 or not utf8.codes then
        local chars = {}
        for i = 1, #text do
            chars[#chars + 1] = text:sub(i, i)
        end
        return chars
    end

    local chars = {}
    for _, codepoint in utf8.codes(text) do
        chars[#chars + 1] = utf8.char(codepoint)
    end
    return chars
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

local function resolveLineAngle(node, cursor)
    if node.angle then
        return degToRad(node.angle)
    end

    if node.direction == "right" then
        return 0
    elseif node.direction == "left" then
        return math.pi
    elseif node.direction == "up" then
        return -math.pi * 0.5
    elseif node.direction == "down" then
        return math.pi * 0.5
    elseif node.direction == "inward_to_center" then
        return atan2(-cursor.y, -cursor.x)
    end

    return cursor.angle or 0
end

local function resolveArcSide(node)
    if node.arcDirection and string.find(node.arcDirection, "up", 1, true) then
        return -1
    end
    return 1
end

local function addLetter(output, char, x, y, rotation, nodeId, branchId, effect)
    output.idCounter = output.idCounter + 1
    local letter = Letter.new({
        char = char,
        x = x,
        y = y,
        rotation = rotation,
        state = "untyped",
        nodeId = nodeId,
        branchId = branchId,
        effect = effect,
        index = output.idCounter
    })
    output.letters[#output.letters + 1] = letter
    return letter
end

local function buildLine(chars, node, cursor, context, output, distanceScale)
    local spacing = (node.spacing or DEFAULT_SPACING) * distanceScale
    local angle = resolveLineAngle(node, cursor)
    local cosA = math.cos(angle)
    local sinA = math.sin(angle)
    local startX, startY = cursor.x, cursor.y
    local letters = {}

    for i, char in ipairs(chars) do
        local x = startX + (i - 1) * spacing * cosA
        local y = startY + (i - 1) * spacing * sinA
        letters[#letters + 1] = addLetter(output, char, x, y, angle, context.nodeId, context.branchId, node.effect)
    end

    local endCursor = {
        x = startX + (#chars) * spacing * cosA,
        y = startY + (#chars) * spacing * sinA,
        angle = angle
    }
    return letters, endCursor
end

local function buildArc(chars, node, cursor, context, output, distanceScale)
    local spacing = (node.spacing or DEFAULT_SPACING) * distanceScale
    local radius = (node.radius or 220) * distanceScale
    local heading = cursor.angle or 0
    local side = resolveArcSide(node)
    local normalX = -math.sin(heading)
    local normalY = math.cos(heading)
    local centerX = cursor.x + normalX * radius * side
    local centerY = cursor.y + normalY * radius * side
    local startRVX = cursor.x - centerX
    local startRVY = cursor.y - centerY
    local stepTheta = side * (spacing / radius)
    local letters = {}
    local prevX, prevY

    for i, char in ipairs(chars) do
        local theta = stepTheta * (i - 1)
        local rvx, rvy = rotate(startRVX, startRVY, theta)
        local x = centerX + rvx
        local y = centerY + rvy
        local rotation = heading
        if prevX then
            rotation = atan2(y - prevY, x - prevX)
        end
        letters[#letters + 1] = addLetter(output, char, x, y, rotation, context.nodeId, context.branchId, node.effect)
        prevX, prevY = x, y
    end

    local endTheta = stepTheta * #chars
    local endRVX, endRVY = rotate(startRVX, startRVY, endTheta)
    local endCursor = {
        x = centerX + endRVX,
        y = centerY + endRVY,
        angle = heading + endTheta
    }
    return letters, endCursor
end

local function buildSine(chars, node, cursor, context, output, distanceScale)
    local spacing = (node.spacing or DEFAULT_SPACING) * distanceScale
    local amplitude = (node.amplitude or 30) * distanceScale
    local frequency = node.frequency or 0.1
    local angle = cursor.angle or 0
    if node.angle then
        angle = degToRad(node.angle)
    end

    local tangentX = math.cos(angle)
    local tangentY = math.sin(angle)
    local normalX = -math.sin(angle)
    local normalY = math.cos(angle)
    local letters = {}

    for i, char in ipairs(chars) do
        local p = i - 1
        local u = spacing * p
        local v = amplitude * math.sin(p * frequency)
        local x = cursor.x + tangentX * u + normalX * v
        local y = cursor.y + tangentY * u + normalY * v

        local du = spacing
        local dv = amplitude * frequency * math.cos(p * frequency)
        local dx = tangentX * du + normalX * dv
        local dy = tangentY * du + normalY * dv
        local rotation = atan2(dy, dx)

        letters[#letters + 1] = addLetter(output, char, x, y, rotation, context.nodeId, context.branchId, node.effect)
    end

    local pEnd = #chars
    local uEnd = spacing * pEnd
    local vEnd = amplitude * math.sin(pEnd * frequency)
    local endX = cursor.x + tangentX * uEnd + normalX * vEnd
    local endY = cursor.y + tangentY * uEnd + normalY * vEnd

    local duEnd = spacing
    local dvEnd = amplitude * frequency * math.cos(pEnd * frequency)
    local dxEnd = tangentX * duEnd + normalX * dvEnd
    local dyEnd = tangentY * duEnd + normalY * dvEnd

    local endCursor = {
        x = endX,
        y = endY,
        angle = atan2(dyEnd, dxEnd)
    }
    return letters, endCursor
end

local function buildSegment(chars, node, cursor, context, output, distanceScale)
    if node.shape == "arc" then
        return buildArc(chars, node, cursor, context, output, distanceScale)
    elseif node.shape == "sine_wave" then
        return buildSine(chars, node, cursor, context, output, distanceScale)
    end
    return buildLine(chars, node, cursor, context, output, distanceScale)
end

function TextParser.parse(level, options)
    options = options or {}
    local distanceScale = math.max(0.01, options.distanceScale or 1)

    local output = {
        idCounter = 0,
        letters = {},
        nodeLetters = {},
        crossroads = {}
    }

    local visited = {}

    local function parseNode(nodeId, cursor)
        if not nodeId or visited[nodeId] then
            return
        end

        local node = level.nodes[nodeId]
        if not node then
            return
        end
        visited[nodeId] = true

        if node.type == "branch" then
            local cross = {
                id = nodeId,
                anchor = cloneCursor(cursor),
                branches = {}
            }
            output.crossroads[nodeId] = cross

            for _, key in ipairs(sortedKeys(node.branches)) do
                local branch = node.branches[key]
                local chars = toChars(branch.text)
                local branchLetters, branchEnd = buildSegment(
                    chars,
                    branch,
                    cloneCursor(cursor),
                    { nodeId = nodeId, branchId = key },
                    output,
                    distanceScale
                )
                cross.branches[key] = {
                    key = key,
                    letters = branchLetters,
                    nextNode = branch.nextNode
                }

                if branch.nextNode then
                    parseNode(branch.nextNode, branchEnd)
                end
            end
            return
        end

        local chars = toChars(node.text or "")
        local letters, endCursor = buildSegment(
            chars,
            node,
            cloneCursor(cursor),
            { nodeId = nodeId, branchId = nil },
            output,
            distanceScale
        )
        output.nodeLetters[nodeId] = letters

        if node.nextNode then
            parseNode(node.nextNode, endCursor)
        end
    end

    parseNode(level.startNode, { x = 0, y = 0, angle = 0 })

    return output
end

return TextParser
