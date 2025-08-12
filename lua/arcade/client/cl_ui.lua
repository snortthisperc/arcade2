-- Initialize ARCADE table first
ARCADE = ARCADE or {}
ARCADE.UI = ARCADE.UI or {}
ARCADE.UI.Materials = ARCADE.UI.Materials or {}
ARCADE.UI.HexPattern = ARCADE.UI.HexPattern or {}
ARCADE.UI.Bubbles = ARCADE.UI.Bubbles or {}
ARCADE.Games = ARCADE.Games or {}
ARCADE.Games.Snake = ARCADE.Games.Snake or {}

-- Futuristic fonts
surface.CreateFont("ArcadeTitleFuture", {
    font = "Roboto Condensed",
    extended = false,
    size = 48,
    weight = 900,
    antialias = true,
})

surface.CreateFont("ArcadeHeaderFuture", {
    font = "Roboto Condensed",
    extended = false,
    size = 28,
    weight = 800,
    antialias = true,
})

surface.CreateFont("ArcadeTextFuture", {
    font = "Roboto",
    extended = false,
    size = 16,
    weight = 500,
    antialias = true,
})

surface.CreateFont("ArcadeTextBoldFuture", {
    font = "Roboto",
    extended = false,
    size = 16,
    weight = 700,
    antialias = true,
})

-- Client-side coin data
ARCADE.ClientCoins = ARCADE.ClientCoins or {
    coins = 0,
    totalEarned = 0,
    totalSpent = 0
}

-- Network receivers for coin updates
net.Receive("ARCADE_UpdateCoins", function()
    ARCADE.ClientCoins.coins = net.ReadUInt(32)
    ARCADE.ClientCoins.totalEarned = net.ReadUInt(32)
    ARCADE.ClientCoins.totalSpent = net.ReadUInt(32)
    
    print("[ARCADE] Coins updated: " .. ARCADE.ClientCoins.coins)
end)

-- Request coins from server when UI opens
function ARCADE:RequestCoinsFromServer()
    net.Start("ARCADE_RequestCoins")
    net.SendToServer()
end

-- Bubble system
function ARCADE.UI:CreateBubble()
    return {
        x = math.random(-50, ScrW() + 50),
        y = ScrH() + 50,
        vx = math.random(-30, 30),
        vy = math.random(-120, -60),
        size = math.random(15, 45),
        life = math.random(8, 15),
        alpha = math.random(30, 80),
        pulseSpeed = math.random(1, 3),
        time = 0
    }
end

function ARCADE.UI:UpdateBubbles()
    if not self.Bubbles then
        self.Bubbles = {}
        return
    end

    local frameTime = FrameTime()

    for i = #self.Bubbles, 1, -1 do
        local bubble = self.Bubbles[i]
        if bubble then
            bubble.x = bubble.x + bubble.vx * frameTime
            bubble.y = bubble.y + bubble.vy * frameTime
            bubble.life = bubble.life - frameTime
            bubble.time = bubble.time + frameTime
            
            bubble.currentAlpha = bubble.alpha + math.sin(bubble.time * bubble.pulseSpeed) * 20

            if bubble.life <= 0 or bubble.y < -100 then
                table.remove(self.Bubbles, i)
            end
        end
    end

    if #self.Bubbles < 20 and math.random() < 0.15 then
        table.insert(self.Bubbles, self:CreateBubble())
    end
end

function ARCADE.UI:DrawBubbles()
    if not self.Bubbles then return end

    for _, bubble in ipairs(self.Bubbles) do
        if bubble and bubble.currentAlpha > 0 then
            -- Draw outer glow circle
            local segments = 32
            local outerRadius = bubble.size + 3
            local points = {}
            for i = 0, segments do
                local angle = (i / segments) * math.pi * 2
                table.insert(points, {
                    x = bubble.x + math.cos(angle) * outerRadius,
                    y = bubble.y + math.sin(angle) * outerRadius
                })
            end
            surface.SetDrawColor(100, 200, 255, bubble.currentAlpha * 0.3)
            surface.DrawPoly(points)
            
            -- Draw main circle
            points = {}
            for i = 0, segments do
                local angle = (i / segments) * math.pi * 2
                table.insert(points, {
                    x = bubble.x + math.cos(angle) * bubble.size,
                    y = bubble.y + math.sin(angle) * bubble.size
                })
            end
            surface.SetDrawColor(150, 220, 255, bubble.currentAlpha)
            surface.DrawPoly(points)
            
            -- Draw inner highlight
            local innerRadius = bubble.size * 0.3
            points = {}
            for i = 0, segments do
                local angle = (i / segments) * math.pi * 2
                table.insert(points, {
                    x = bubble.x - bubble.size * 0.3 + math.cos(angle) * innerRadius,
                    y = bubble.y - bubble.size * 0.3 + math.sin(angle) * innerRadius
                })
            end
            surface.SetDrawColor(200, 240, 255, bubble.currentAlpha * 0.6)
            surface.DrawPoly(points)
        end
    end
end

-- Hexagonal pattern system
function ARCADE.UI:CreateHex()
    return {
        x = math.random(0, ScrW()),
        y = math.random(0, ScrH()),
        size = math.random(30, 80),
        rotation = math.random(0, 360),
        rotSpeed = math.random(-30, 30),
        alpha = math.random(10, 40),
        pulseSpeed = math.random(1, 3),
        time = 0
    }
end

function ARCADE.UI:UpdateHexPattern()
    if not self.HexPattern then
        self.HexPattern = {}
        return
    end

    local frameTime = FrameTime()

    for _, hex in ipairs(self.HexPattern) do
        if hex then
            hex.rotation = hex.rotation + hex.rotSpeed * frameTime
            hex.time = hex.time + frameTime
            hex.alpha = math.abs(math.sin(hex.time * hex.pulseSpeed)) * 30 + 10
        end
    end
end

function ARCADE.UI:DrawHexagon(x, y, size, rotation, alpha)
    local points = {}
    for i = 0, 5 do
        local angle = math.rad(rotation + i * 60)
        table.insert(points, {
            x = x + math.cos(angle) * size,
            y = y + math.sin(angle) * size
        })
    end
    
    surface.SetDrawColor(100, 200, 255, alpha)
    surface.DrawPoly(points)
end

function ARCADE.UI:DrawHexPattern()
    if not self.HexPattern then return end

    for _, hex in ipairs(self.HexPattern) do
        if hex then
            self:DrawHexagon(hex.x, hex.y, hex.size, hex.rotation, hex.alpha)
        end
    end
end

function ARCADE.UI:EnsurePatternsExist()
    if not self.HexPattern or #self.HexPattern == 0 then
        self.HexPattern = {}
        for i = 1, 12 do
            table.insert(self.HexPattern, self:CreateHex())
        end
    end

    if not self.Bubbles or #self.Bubbles == 0 then
        self.Bubbles = {}
        for i = 1, 15 do
            local bubble = self:CreateBubble()
            bubble.y = math.random(0, ScrH())
            table.insert(self.Bubbles, bubble)
        end
    end
end

-- Call it immediately
ARCADE.UI:EnsurePatternsExist()

-- Core functions
function ARCADE:GetPlayerData(ply)
    return {
        coins = ARCADE.ClientCoins.coins or 0,
        gamesPlayed = 0,
        totalWins = 0,
        totalEarned = ARCADE.ClientCoins.totalEarned or 0,
        totalSpent = ARCADE.ClientCoins.totalSpent or 0
    }
end

function ARCADE:GetGameByID(gameID)
    for _, game in ipairs(self.Config.Games) do
        if game.id == gameID then
            return game
        end
    end
    return nil
end

function ARCADE:GetGameByID(gameID)
    if not self.Config or not self.Config.Games then
        return {
            id = gameID,
            name = "Test Game",
            cost = 10,
            description = "A test game"
        }
    end
    
    for _, game in ipairs(self.Config.Games) do
        if game.id == gameID then
            return game
        end
    end
    
    return nil
end

-- Initialize Config
ARCADE.Config = ARCADE.Config or {}
ARCADE.Config.Games = ARCADE.Config.Games

-- Main UI Panel
local PANEL = {}

function PANEL:Init()
    self:SetSize(ScrW(), ScrH())
    self:SetPos(0, 0)
    self:SetTitle("")
    self:SetDraggable(false)
    self:ShowCloseButton(false)
    self:MakePopup()

    self.currentPage = "games"
    self.animationTime = 0
    
    -- Request fresh coin data from server
    ARCADE:RequestCoinsFromServer()
    
    -- Wait a moment then get player data
    timer.Simple(0.1, function()
        if IsValid(self) then
            self.playerData = ARCADE:GetPlayerData(LocalPlayer())
        end
    end)

    self:CreateInterface()
end

function PANEL:CreateInterface()
    -- Top navigation bar
    self.navbar = vgui.Create("DPanel", self)
    self.navbar:SetSize(ScrW(), 80)
    self.navbar:SetPos(0, 0)
    
    local mainPanel = self
    
    self.navbar.Paint = function(s, w, h)
        for i = 0, h do
            local alpha = (1 - i/h) * 120
            surface.SetDrawColor(0, 0, 0, alpha)
            surface.DrawRect(0, i, w, 1)
        end
        
        draw.SimpleText("ARCADE SYSTEM", "ArcadeTitleFuture", 50, h/2, Color(100, 200, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        
        local coins = 0
        if IsValid(mainPanel) and mainPanel.playerData then
            coins = mainPanel.playerData.coins or 0
        end
        
        -- Coin icon
        local coinMat = Material("arcade/ui/icons/coin.png")
        if coinMat and not coinMat:IsError() then
            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(coinMat)
            surface.DrawTexturedRect(w - 200, h/2 - 15, 30, 30)
        end
        
        local coinText = string.Comma(coins)
        draw.SimpleText(coinText, "ArcadeTextBoldFuture", w - 160, h/2, Color(255, 193, 7), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        
        draw.RoundedBox(20, w - 50, h/2 - 20, 40, 40, Color(255, 69, 58, 200))
        draw.SimpleText("X", "ArcadeHeaderFuture", w - 30, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    self.navbar.OnMousePressed = function(s, keyCode)
        if keyCode == MOUSE_LEFT then
            local x, y = s:CursorPos()
            if x > s:GetWide() - 50 then
                mainPanel:Close()
            end
        end
    end

    -- Tab navigation
    self.tabContainer = vgui.Create("DPanel", self)
    self.tabContainer:SetSize(ScrW(), 60)
    self.tabContainer:SetPos(0, 80)
    
    self.tabContainer.Paint = function(s, w, h)
        surface.SetDrawColor(0, 0, 0, 100)
        surface.DrawRect(0, 0, w, h)
        
        surface.SetDrawColor(100, 200, 255, 50)
        surface.DrawRect(0, h-2, w, 2)
    end

    self:CreateTabs()
    self:CreateContentPages()
end

function PANEL:CreateTabs()
    local tabs = {
        {text = "GAMES", page = "games", color = Color(100, 200, 255), icon = "arcade/ui/icons/games.png"},
        {text = "SHOP", page = "shop", color = Color(255, 193, 7), icon = "arcade/ui/icons/coin.png"},
        {text = "STATS", page = "stats", color = Color(52, 199, 89), icon = "arcade/ui/icons/stats.png"},
        {text = "SETTINGS", page = "settings", color = Color(142, 142, 147), icon = "arcade/ui/icons/settings.png"}
    }

    local tabWidth = ScrW() / #tabs
    local mainPanel = self

    for i, tab in ipairs(tabs) do
        local tabBtn = vgui.Create("DButton", self.tabContainer)
        tabBtn:SetSize(tabWidth, 60)
        tabBtn:SetPos((i-1) * tabWidth, 0)
        tabBtn:SetText("")
        tabBtn.hoverAnim = 0

        tabBtn.Paint = function(s, w, h)
            if s:IsHovered() then
                s.hoverAnim = math.Approach(s.hoverAnim, 1, FrameTime() * 8)
            else
                s.hoverAnim = math.Approach(s.hoverAnim, 0, FrameTime() * 8)
            end

            local isActive = IsValid(mainPanel) and mainPanel.currentPage == tab.page
            
            if isActive then
                surface.SetDrawColor(tab.color.r, tab.color.g, tab.color.b, 150)
                surface.DrawRect(0, 0, w, h)
                
                surface.SetDrawColor(tab.color.r, tab.color.g, tab.color.b, 255)
                surface.DrawRect(0, h-4, w, 4)
            elseif s.hoverAnim > 0 then
                surface.SetDrawColor(255, 255, 255, s.hoverAnim * 30)
                surface.DrawRect(0, 0, w, h)
            end

            -- Load icon
            local iconMat = Material(tab.icon)
            if iconMat and not iconMat:IsError() then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(iconMat)
                surface.DrawTexturedRect(w/2 - 16, h/2 - 25, 32, 32)
                
                local textColor = isActive and Color(255, 255, 255) or Color(200, 200, 200)
                draw.SimpleText(tab.text, "ArcadeTextFuture", w/2, h/2 + 15, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                local textColor = isActive and Color(255, 255, 255) or Color(200, 200, 200)
                draw.SimpleText(tab.text, "ArcadeTextBoldFuture", w/2, h/2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        tabBtn.DoClick = function()
            mainPanel:SwitchPage(tab.page)
        end
    end
end

function PANEL:CreateContentPages()
    self.contentArea = vgui.Create("DPanel", self)
    self.contentArea:SetSize(ScrW(), ScrH() - 140)
    self.contentArea:SetPos(0, 140)
    self.contentArea.Paint = function() end

    self:CreateGamesPage()
    self:CreateShopPage()
    self:CreateStatsPage()
end

function PANEL:CreateGamesPage()
    self.gamesPage = vgui.Create("DScrollPanel", self.contentArea)
    self.gamesPage:SetSize(self.contentArea:GetWide(), self.contentArea:GetTall())
    self.gamesPage:SetPos(0, 0)

    local sbar = self.gamesPage:GetVBar()
    sbar:SetHideButtons(true)
    sbar.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(0, 0, 0, 100))
    end
    sbar.btnGrip.Paint = function(s, w, h)
        draw.RoundedBox(8, 2, 0, w-4, h, Color(100, 200, 255, 200))
    end

    if not ARCADE or not ARCADE.Config or not ARCADE.Config.Games then
        local errorPanel = vgui.Create("DPanel", self.gamesPage)
        errorPanel:SetSize(600, 200)
        errorPanel:SetPos(ScrW()/2 - 300, 100)
        errorPanel.Paint = function(s, w, h)
            draw.RoundedBox(15, 0, 0, w, h, Color(0, 0, 0, 150))
            draw.SimpleText("NO GAMES AVAILABLE", "ArcadeHeaderFuture", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    local gameW, gameH = 320, 240
    local padding = 30
    local startX = 50
    local cols = math.floor((ScrW() - startX * 2) / (gameW + padding))

    for i, game in ipairs(ARCADE.Config.Games) do
        if game.enabled then
            local row = math.floor((i-1) / cols)
            local col = (i-1) % cols

            local gameCard = vgui.Create("DPanel", self.gamesPage)
            gameCard:SetSize(gameW, gameH)
            gameCard:SetPos(startX + col * (gameW + padding), 30 + row * (gameH + padding))
            gameCard.hoverAnim = 0
            gameCard.glowAnim = 0

            local mainPanel = self

            gameCard.Paint = function(s, w, h)
                if s:IsHovered() then
                    s.hoverAnim = math.Approach(s.hoverAnim, 1, FrameTime() * 6)
                    s.glowAnim = math.Approach(s.glowAnim, 1, FrameTime() * 4)
                else
                    s.hoverAnim = math.Approach(s.hoverAnim, 0, FrameTime() * 6)
                    s.glowAnim = math.Approach(s.glowAnim, 0, FrameTime() * 4)
                end

                if s.glowAnim > 0 then
                    for i = 1, 5 do
                        local alpha = (s.glowAnim * 30) / i
                        draw.RoundedBox(15, -i*2, -i*2, w + i*4, h + i*4, Color(100, 200, 255, alpha))
                    end
                end

                local cardColor = Color(20, 25, 35, 200 + s.hoverAnim * 55)
                draw.RoundedBox(15, 0, 0, w, h, cardColor)

                draw.RoundedBoxEx(15, 0, 0, w, 80, Color(100, 200, 255, 100), true, true, false, false)
                
                draw.SimpleText(game.name, "ArcadeHeaderFuture", w/2, 40, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                draw.SimpleText(game.description, "ArcadeTextFuture", w/2, 135, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                local costY = h - 50 + math.sin(CurTime() * 2) * 2
                
                -- Draw coin icon next to cost
                local coinMat = Material("arcade/ui/icons/coin.png")
                if coinMat and not coinMat:IsError() then
                    surface.SetDrawColor(255, 255, 255, 255)
                    surface.SetMaterial(coinMat)
                    surface.DrawTexturedRect(w/2 - 50, costY - 12, 24, 24)
                end
                
                local costText = game.cost
                draw.SimpleText(costText, "ArcadeTextBoldFuture", w/2 - 20, costY, Color(255, 193, 7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                if s.hoverAnim > 0.5 then
                    local btnAlpha = (s.hoverAnim - 0.5) * 2 * 255
                    draw.RoundedBox(15, w/2 - 40, h/2 + 20, 80, 35, Color(52, 199, 89, btnAlpha))
                    draw.SimpleText("PLAY", "ArcadeTextBoldFuture", w/2, h/2 + 37, Color(255, 255, 255, btnAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

            gameCard.OnMousePressed = function(s, keyCode)
                if keyCode == MOUSE_LEFT then
                    mainPanel:PlayGame(game.id)
                end
            end
        end
    end
end

function PANEL:CreateShopPage()
    self.shopPage = vgui.Create("DScrollPanel", self.contentArea)
    self.shopPage:SetSize(self.contentArea:GetWide(), self.contentArea:GetTall())
    self.shopPage:SetPos(0, 0)
    self.shopPage:SetVisible(false)

    local sbar = self.shopPage:GetVBar()
    sbar:SetHideButtons(true)
    sbar.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(0, 0, 0, 100))
    end
    sbar.btnGrip.Paint = function(s, w, h)
        draw.RoundedBox(8, 2, 0, w-4, h, Color(255, 193, 7, 200))
    end

    -- Only 3 packages now
    local packages = {
        {coins = 100, cost = 1000, popular = false, color = Color(100, 200, 255), icon = "arcade/ui/shop/small_pack.png"},
        {coins = 500, cost = 4500, popular = false, color = Color(255, 193, 7), icon = "arcade/ui/shop/medium_pack.png"},
        {coins = 1000, cost = 8000, popular = false, color = Color(52, 199, 89), icon = "arcade/ui/shop/large_pack.png"}
    }

    for i, pkg in ipairs(packages) do
        local shopCard = vgui.Create("DButton", self.shopPage)
        shopCard:SetSize(600, 180)
        shopCard:SetPos(ScrW()/2 - 300, 50 + (i-1) * 220)
        shopCard:SetText("")
        shopCard.hoverAnim = 0
        shopCard.pulseAnim = 0

        shopCard.Paint = function(s, w, h)
            if s:IsHovered() then
                s.hoverAnim = math.Approach(s.hoverAnim, 1, FrameTime() * 6)
            else
                s.hoverAnim = math.Approach(s.hoverAnim, 0, FrameTime() * 6)
            end

            s.pulseAnim = s.pulseAnim + FrameTime() * 3

            if pkg.popular then
                local pulseAlpha = math.abs(math.sin(s.pulseAnim)) * 100 + 50
                draw.RoundedBox(20, -3, -3, w+6, h+6, Color(255, 193, 7, pulseAlpha))
            end

            local cardAlpha = 180 + s.hoverAnim * 75
            draw.RoundedBox(20, 0, 0, w, h, Color(30, 35, 45, cardAlpha))

            if pkg.popular then
                draw.RoundedBoxEx(15, 0, 0, 120, 40, Color(255, 69, 58), true, false, false, false)
                draw.SimpleText("POPULAR", "ArcadeTextBoldFuture", 60, 20, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            local iconSize = 100
            local iconX, iconY = 40, h/2 - iconSize/2
            
            if s.hoverAnim > 0 then
                draw.RoundedBox(iconSize/2, iconX - 5, iconY - 5, iconSize + 10, iconSize + 10, Color(pkg.color.r, pkg.color.g, pkg.color.b, s.hoverAnim * 100))
            end
            
            local shopMat = Material(pkg.icon)
            if shopMat and not shopMat:IsError() then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(shopMat)
                surface.DrawTexturedRect(iconX, iconY, iconSize, iconSize)
            else
                draw.RoundedBox(iconSize/2, iconX, iconY, iconSize, iconSize, pkg.color)
                draw.SimpleText("PACK", "ArcadeTextBoldFuture", iconX + iconSize/2, iconY + iconSize/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            -- Draw coin icon next to amount
            local coinMat = Material("arcade/ui/icons/coin.png")
            if coinMat and not coinMat:IsError() then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(coinMat)
                surface.DrawTexturedRect(180, h/2 - 35, 30, 30)
            end
            
            draw.SimpleText(pkg.coins, "ArcadeHeaderFuture", 220, h/2 - 20, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText("$" .. string.Comma(pkg.cost), "ArcadeTextFuture", 180, h/2 + 10, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local btnW, btnH = 120, 60
            local btnX, btnY = w - btnW - 30, h/2 - btnH/2
            
            draw.RoundedBox(25, btnX, btnY, btnW, btnH, Color(52, 199, 89, 200 + s.hoverAnim * 55))
            draw.SimpleText("BUY", "ArcadeTextBoldFuture", btnX + btnW/2, btnY + btnH/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        shopCard.DoClick = function()
            print("[ARCADE] Attempting to buy " .. pkg.coins .. " coins for $" .. pkg.cost)
        end
    end
end

function PANEL:CreateStatsPage()
    self.statsPage = vgui.Create("DPanel", self.contentArea)
    self.statsPage:SetSize(self.contentArea:GetWide(), self.contentArea:GetTall())
    self.statsPage:SetPos(0, 0)
    self.statsPage:SetVisible(false)

    self.statsPage.Paint = function(s, w, h)
        draw.RoundedBox(20, w/2 - 300, h/2 - 150, 600, 300, Color(20, 25, 35, 200))
        
        draw.SimpleText("STATISTICS", "ArcadeHeaderFuture", w/2, h/2 - 100, Color(52, 199, 89), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Advanced statistics coming soon...", "ArcadeTextFuture", w/2, h/2 - 50, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        
        local barY = h/2
        for i = 1, 3 do
            local progress = math.abs(math.sin(CurTime() * 2 + i)) * 200
            draw.RoundedBox(10, w/2 - 200, barY + i * 30, 400, 20, Color(40, 40, 40))
            draw.RoundedBox(10, w/2 - 200, barY + i * 30, progress, 20, Color(52, 199, 89, 150))
        end
    end
end

function PANEL:SwitchPage(page)
    if self.currentPage == page then return end
    self.currentPage = page

    if IsValid(self.gamesPage) then self.gamesPage:SetVisible(false) end
    if IsValid(self.shopPage) then self.shopPage:SetVisible(false) end
    if IsValid(self.statsPage) then self.statsPage:SetVisible(false) end

    if page == "games" and IsValid(self.gamesPage) then
        self.gamesPage:SetVisible(true)
    elseif page == "shop" and IsValid(self.shopPage) then
        self.shopPage:SetVisible(true)
    elseif page == "stats" and IsValid(self.statsPage) then
        self.statsPage:SetVisible(true)
    end
end

function PANEL:PlayGame(gameID)
    -- Initialize Games table if it doesn't exist
    if not ARCADE.Games then
        ARCADE.Games = {}
    end
    
    local game = ARCADE:GetGameByID(gameID)
    if not game then
        Derma_Message("Game not found!", "Error", "OK")
        return
    end

    if not self.playerData then
        Derma_Message("Player data not loaded yet, please try again!", "Error", "OK")
        return
    end

    if self.playerData.coins < game.cost then
        Derma_Message("Not enough coins! You need " .. game.cost .. " coins to play this game.", "Insufficient Coins", "OK")
        return
    end

    -- Deduct coins first
    if net then
        net.Start("ARCADE_PlayGame")
        net.WriteString(gameID)
        net.SendToServer()
    end

    -- Launch the specific game with error checking
    if gameID == "snake" then
        if not ARCADE.Games.Snake then
            Derma_Message("Snake game not loaded! Please restart GMod.", "Error", "OK")
            return
        end
        
        if not ARCADE.Games.Snake.Open then
            Derma_Message("Snake game Open function missing!", "Error", "OK")
            return
        end
        
        ARCADE.Games.Snake:Open()
    elseif gameID == "pong" then
        if not ARCADE.Games.Pong then
            Derma_Message("Pong game not loaded! Please restart GMod.", "Error", "OK")
            return
        end
        
        if not ARCADE.Games.Pong.Open then
            Derma_Message("Pong game Open function missing!", "Error", "OK")
            return
        end
        
        ARCADE.Games.Pong:Open()
    elseif gameID == "tetris" then  -- Fixed: was "gameId", now "gameID"
        if ARCADE.Games.Tetris and ARCADE.Games.Tetris.Launch then
            local gamePanel = ARCADE.Games.Tetris.Launch()  -- Added 'local' for good practice
        else
            Derma_Message("Tetris game not loaded! Please restart GMod.", "Error", "OK")
            return
        end
    else
        Derma_Message("Game '" .. gameID .. "' not implemented yet!", "Error", "OK")
        return
    end

    self:Close()
end

function PANEL:Think()
    if not self.animationTime then self.animationTime = 0 end
    self.animationTime = self.animationTime + FrameTime()

    if ARCADE and ARCADE.UI then
        -- Ensure patterns exist - but check if function exists first
        if ARCADE.UI.EnsurePatternsExist then
            ARCADE.UI:EnsurePatternsExist()
        end
        
        if ARCADE.UI.UpdateHexPattern then
            ARCADE.UI:UpdateHexPattern()
        end
        
        if ARCADE.UI.UpdateBubbles then
            ARCADE.UI:UpdateBubbles()
        end
    end
end

function PANEL:Paint(w, h)
    Derma_DrawBackgroundBlur(self, self.m_fCreateTime)
    Derma_DrawBackgroundBlur(self, self.m_fCreateTime)

    for i = 0, h, 4 do
        local alpha = math.abs(math.sin((i/h + CurTime()) * 2)) * 20 + 40
        surface.SetDrawColor(0, 10, 20, alpha)
        surface.DrawRect(0, i, w, 4)
    end

    if ARCADE and ARCADE.UI and ARCADE.UI.DrawHexPattern then
        ARCADE.UI:DrawHexPattern()
    end
    
    if ARCADE and ARCADE.UI and ARCADE.UI.DrawBubbles then
        ARCADE.UI:DrawBubbles()
    end
end

function PANEL:OnRemove()
    if ARCADE and ARCADE.UI then
        ARCADE.UI.HexPattern = {}
        ARCADE.UI.Bubbles = {}
    end
end

vgui.Register("ArcadeMainMenu", PANEL, "DFrame")

-- Main ARCADE functions
function ARCADE:OpenUI()
    if IsValid(self.UI) then
        self.UI:Remove()
    end
    self.UI = nil

    self.UI = vgui.Create("ArcadeMainMenu")

    if not IsValid(self.UI) then
        print("[ARCADE] Failed to create UI panel!")
        return
    end
    
    print("[ARCADE] UI opened successfully!")
end

-- Network receivers
if net then
    net.Receive("ARCADE_OpenUI", function()
        if ARCADE and ARCADE.OpenUI then
            ARCADE:OpenUI()
        else
            print("[ARCADE] Error: ARCADE.OpenUI not available!")
        end
    end)
else
    print("[ARCADE] Warning: Network library not available")
end

-- Console command
concommand.Add("arcade_open", function()
    if ARCADE and ARCADE.OpenUI then
        ARCADE:OpenUI()
    else
        print("[ARCADE] Error: ARCADE system not properly initialized!")
    end
end)

-- Chat command
hook.Add("OnPlayerChat", "ARCADE_ChatCommand", function(ply, text)
    if ply == LocalPlayer() and string.lower(text) == "!arcade" then
        if ARCADE and ARCADE.OpenUI then
            ARCADE:OpenUI()
            return true
        else
            print("[ARCADE] Error: ARCADE system not available!")
        end
    end
end)

-- Debug command
concommand.Add("arcade_test", function()
    print("[ARCADE] Testing UI system...")
    print("ARCADE table exists:", ARCADE ~= nil)
    print("ARCADE.UI table exists:", ARCADE and ARCADE.UI ~= nil)
    print("ARCADE.OpenUI exists:", ARCADE and ARCADE.OpenUI ~= nil)
    print("ARCADE.Config exists:", ARCADE and ARCADE.Config ~= nil)
    
    if ARCADE and ARCADE.OpenUI then
        ARCADE:OpenUI()
        print("[ARCADE] Test UI opened!")
    else
        print("[ARCADE] Test failed - system not ready!")
    end
end)

timer.Simple(1, function()
    if ARCADE and ARCADE.UI and ARCADE.UI.EnsurePatternsExist then
        ARCADE.UI:EnsurePatternsExist()
        print("[ARCADE] Background patterns initialized!")
    end
end)

-- Initialize everything
timer.Simple(0.5, function()
    print("[ARCADE] Client UI system loaded successfully!")
    print("[ARCADE] Available commands: arcade_open, arcade_test, !arcade")
    print("[ARCADE] Material loading system initialized")
end)

function ARCADE:LoadGames()
    local gameFiles = file.Find("arcade/client/games/*.lua", "LUA")
    local loadedCount = 0
    
    print("[ARCADE] Found " .. #gameFiles .. " game file(s) to load...")
    
    for _, gameFile in ipairs(gameFiles) do
        print("[ARCADE] Attempting to load: " .. gameFile)
        
        local success, err = pcall(function()
            include("arcade/client/games/" .. gameFile)
        end)
        
        if success then
            print("[ARCADE] ✓ Successfully loaded: " .. gameFile)
            loadedCount = loadedCount + 1
        else
            print("[ARCADE] ✗ Failed to load " .. gameFile .. ": " .. tostring(err))
        end
    end
    
    print("[ARCADE] Game loading complete: " .. loadedCount .. "/" .. #gameFiles .. " loaded")
    
    -- Verify Snake game loaded properly
    timer.Simple(0.1, function()
        if ARCADE.Games and ARCADE.Games.Snake and ARCADE.Games.Snake.Open then
            print("[ARCADE] ✓ Snake game verified and ready!")
        else
            print("[ARCADE] ✗ Snake game failed to load properly!")
            print("ARCADE.Games exists:", ARCADE.Games ~= nil)
            print("ARCADE.Games.Snake exists:", ARCADE.Games and ARCADE.Games.Snake ~= nil)
            print("Snake.Open exists:", ARCADE.Games and ARCADE.Games.Snake and ARCADE.Games.Snake.Open ~= nil)
        end
    end)
    
    return loadedCount
end

-- Load games when UI system initializes
timer.Simple(0.5, function()
    ARCADE:LoadGames()
end)

concommand.Add("arcade_test_snake", function()
    print("[ARCADE] Testing Snake game...")
    
    if not ARCADE then
        print("✗ ARCADE table missing!")
        return
    end
    
    if not ARCADE.Games then
        print("✗ ARCADE.Games table missing!")
        return
    end
    
    if not ARCADE.Games.Snake then
        print("✗ ARCADE.Games.Snake table missing!")
        return
    end
    
    if not ARCADE.Games.Snake.Open then
        print("✗ ARCADE.Games.Snake.Open function missing!")
        return
    end
    
    print("✓ All checks passed! Opening Snake game...")
    ARCADE.Games.Snake:Open()
end)

concommand.Add("arcade_debug_files", function()
    print("[ARCADE] Checking game files...")
    
    local gameFiles = file.Find("arcade/client/games/*.lua", "LUA")
    print("Found " .. #gameFiles .. " files:")
    
    for i, gameFile in ipairs(gameFiles) do
        print("  " .. i .. ". " .. gameFile)
        
        local exists = file.Exists("arcade/client/games/" .. gameFile, "LUA")
        print("     Exists: " .. tostring(exists))
        
        if exists then
            local content = file.Read("arcade/client/games/" .. gameFile, "LUA")
            print("     Size: " .. (content and #content or 0) .. " bytes")
        end
    end
    
    print("\nChecking ARCADE.Games structure:")
    print("ARCADE exists:", ARCADE ~= nil)
    print("ARCADE.Games exists:", ARCADE and ARCADE.Games ~= nil)
    print("ARCADE.Games.Snake exists:", ARCADE and ARCADE.Games and ARCADE.Games.Snake ~= nil)
    
    if ARCADE and ARCADE.Games and ARCADE.Games.Snake then
        print("Snake functions:")
        for k, v in pairs(ARCADE.Games.Snake) do
            print("  " .. k .. " = " .. type(v))
        end
    end
end)

concommand.Add("arcade_force_load_snake", function()
    print("[ARCADE] Force loading Snake game...")
    
    if file.Exists("arcade/client/games/cl_snake.lua", "LUA") then
        print("File exists, attempting to include...")
        
        local success, err = pcall(function()
            include("arcade/client/games/cl_snake.lua")
        end)
        
        if success then
            print("✓ Include successful!")
        else
            print("✗ Include failed: " .. tostring(err))
        end
        
        timer.Simple(0.1, function()
            if ARCADE.Games and ARCADE.Games.Snake and ARCADE.Games.Snake.Open then
                print("✓ Snake game loaded and ready!")
                ARCADE.Games.Snake:Open()
            else
                print("✗ Snake game still not ready after include")
            end
        end)
    else
        print("✗ cl_snake.lua file not found!")
    end
end)