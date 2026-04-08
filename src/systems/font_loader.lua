local FontLoader = {}

local FONT_PATH = "assets/fonts/RobotoMono-Regular.ttf"

function FontLoader.load(size)
    if love.filesystem.getInfo(FONT_PATH) then
        return love.graphics.newFont(FONT_PATH, size)
    end
    return love.graphics.newFont(size)
end

return FontLoader
