-- Console command to open arcade UI
concommand.Add("arcade_open", function()
    ARCADE:OpenUI()
end)

-- Chat command
hook.Add("OnPlayerChat", "ARCADE_ChatCommand", function(ply, text)
    if ply == LocalPlayer() and string.lower(text) == "!arcade" then
        ARCADE:OpenUI()
        return true -- Hide the chat message
    end
end)