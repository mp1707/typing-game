local InputHandler = {}

function InputHandler.textinput(play, t)
    if not t or t == "" then
        return
    end

    if play.mode == "crossroad" then
        play:handleCrossroadInput(t)
        return
    end

    if play.mode ~= "typing_node" and play.mode ~= "typing_branch" then
        return
    end

    local active = play.activeLetter
    if not active then
        return
    end

    if t == active.char then
        play:onCorrectInput()
    else
        play:onWrongInput(t)
    end
end

function InputHandler.keypressed(play, key)
    if key == "escape" then
        play:exitToMenu()
    end
end

return InputHandler
