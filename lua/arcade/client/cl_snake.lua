-- Simple Snake game loader
if CLIENT then
    ARCADE = ARCADE or {}
    ARCADE.Games = ARCADE.Games or {}
    ARCADE.Games.Snake = ARCADE.Games.Snake or {}
    
    function ARCADE.Games.Snake:Open()
        print("[ARCADE] Opening Snake game (simple version)!")
        
        local frame = vgui.Create("DFrame")
        frame:SetSize(400, 300)
        frame:Center()
        frame:SetTitle("Snake Game - Test")
        frame:MakePopup()
        
        local label = vgui.Create("DLabel", frame)
        label:SetText("Snake game loaded successfully!\nThis is a test version.")
        label:SetPos(50, 50)
        label:SizeToContents()
        
        print("[ARCADE] Simple Snake game opened!")
    end
    
    print("[ARCADE] Simple Snake game loaded!")
end
