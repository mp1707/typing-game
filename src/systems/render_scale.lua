local RenderScale = {}

local UI_SCALE = 1

function RenderScale.init()
    -- Render directly to the native backbuffer for maximum responsiveness.
end

function RenderScale.resize()
    -- No dynamic viewport transform is needed in direct rendering mode.
end

function RenderScale.beginFrame()
    -- Intentionally empty: states own their clear/draw lifecycle.
end

function RenderScale.endFrame()
    -- Intentionally empty in direct rendering mode.
end

function RenderScale.getUIScale()
    return UI_SCALE
end

return RenderScale
