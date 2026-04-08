local FontLoader = {}

local FONT_PATH = "assets/fonts/RobotoMono-Regular.ttf"

local function configureFont(font)
    if font.setHinting then
        font:setHinting("normal")
    end
    if font.setFilter then
        font:setFilter("nearest", "nearest")
    end
    return font
end

function FontLoader.load(size)
    if love.filesystem.getInfo(FONT_PATH) then
        return configureFont(love.graphics.newFont(FONT_PATH, size))
    end
    return configureFont(love.graphics.newFont(size))
end

return FontLoader
