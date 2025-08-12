if not CLIENT then return end

ARCADE = ARCADE or {}
ARCADE.Games = ARCADE.Games or {}
ARCADE.Games.Snake = ARCADE.Games.Snake or {}

-- Game configuration
local SNAKE_CONFIG = {
    GRID_SIZE = 20,
    GAME_WIDTH = 600,
    GAME_HEIGHT = 400,
    INITIAL_SPEED = 0.15,
    SPEED_INCREASE = 0.005,
    COLORS = {
        BACKGROUND = Color(15, 20, 30),
        GRID = Color(30, 35, 45, 100),
        SNAKE_HEAD = Color(100, 200, 255),
        SNAKE_BODY = Color(80, 160, 200),
        FOOD = Color(255, 69, 58),
        FOOD_GLOW = Color(255, 100, 80, 100),
        BORDER = Color(100, 200, 255, 150),
        TEXT = Color(255, 255, 255),
        SCORE_BG = Color(0, 0, 0, 150)
    }
}

-- Fonts for Snake game
surface.CreateFont("SnakeTitle", {
    font = "Roboto Condensed",
    size = 32,
    weight = 800,
    antialias = true,
})

surface.CreateFont("SnakeScore", {
    font = "Roboto",
    size = 20,
    weight = 700,
    antialias = true,
})

surface.CreateFont("SnakeText", {
    font = "Roboto",
    size = 16,
    weight = 500,
    antialias = true,
})

-- Snake Game Panel
local PANEL = {}

function PANEL:Init()
    self:SetSize(800, 600)
    self:Center()
    self:SetTitle("")
    self:SetDraggable(true)
    self:ShowCloseButton(false)
    self:MakePopup()
    
    self.gameState = "menu"
    self.score = 0
    self.highScore = 0
    self.speed = SNAKE_CONFIG.INITIAL_SPEED
    self.lastMove = 0
    
    self.snake = {{x = 10, y = 10}}
    self.direction = {x = 1, y = 0}
    self.nextDirection = {x = 1, y = 0}
    
    self.food = {x = 15, y = 15}
    
    self.gridWidth = math.floor(SNAKE_CONFIG.GAME_WIDTH / SNAKE_CONFIG.GRID_SIZE)
    self.gridHeight = math.floor(SNAKE_CONFIG.GAME_HEIGHT / SNAKE_CONFIG.GRID_SIZE)
    
    self.pulseTime = 0
    self.gameOverAnim = 0
    
    self:GenerateFood()
    self:LoadHighScore()
end

function PANEL:LoadHighScore()
    local saved = cookie.GetString("arcade_snake_highscore", "0")
    self.highScore = tonumber(saved) or 0
end

function PANEL:SaveHighScore()
    if self.score > self.highScore then
        self.highScore = self.score
        cookie.Set("arcade_snake_highscore", tostring(self.highScore))
    end
end

function PANEL:StartGame()
    self.gameState = "playing"
    self.score = 0
    self.speed = SNAKE_CONFIG.INITIAL_SPEED
    self.lastMove = CurTime()
    self.snake = {{x = 10, y = 10}}
    self.direction = {x = 1, y = 0}
    self.nextDirection = {x = 1, y = 0}
    self.gameOverAnim = 0
    self:GenerateFood()
end

function PANEL:GenerateFood()
    local attempts = 0
    repeat
        self.food = {
            x = math.random(0, self.gridWidth - 1),
            y = math.random(0, self.gridHeight - 1)
        }
        attempts = attempts + 1
    until not self:IsSnakePosition(self.food.x, self.food.y) or attempts > 100
end

function PANEL:IsSnakePosition(x, y)
    for _, segment in ipairs(self.snake) do
        if segment.x == x and segment.y == y then
            return true
        end
    end
    return false
end

function PANEL:OnKeyCodePressed(key)
    if self.gameState == "menu" then
        if key == KEY_SPACE or key == KEY_ENTER then
            self:StartGame()
        end
    elseif self.gameState == "playing" then
        if key == KEY_W and self.direction.y ~= 1 then
            self.nextDirection = {x = 0, y = -1}
        elseif key == KEY_S and self.direction.y ~= -1 then
            self.nextDirection = {x = 0, y = 1}
        elseif key == KEY_A and self.direction.x ~= 1 then
            self.nextDirection = {x = -1, y = 0}
        elseif key == KEY_D and self.direction.x ~= -1 then
            self.nextDirection = {x = 1, y = 0}
        elseif key == KEY_P then
            self.gameState = "paused"
        end
    elseif self.gameState == "paused" then
        if key == KEY_P then
            self.gameState = "playing"
        end
    elseif self.gameState == "gameover" then
        if key == KEY_SPACE or key == KEY_ENTER then
            self:StartGame()
        elseif key == KEY_ESCAPE then
            self:Close()
        end
    end
    
    if key == KEY_ESCAPE and self.gameState ~= "gameover" then
        self:Close()
    end
end

function PANEL:Think()
    self.pulseTime = self.pulseTime + FrameTime()
    
    if self.gameState == "playing" then
        if CurTime() - self.lastMove >= self.speed then
            self:UpdateGame()
            self.lastMove = CurTime()
        end
    elseif self.gameState == "gameover" then
        self.gameOverAnim = math.Approach(self.gameOverAnim, 1, FrameTime() * 2)
    end
end

function PANEL:UpdateGame()
    self.direction = table.Copy(self.nextDirection)
    
    local head = self.snake[1]
    local newHead = {
        x = head.x + self.direction.x,
        y = head.y + self.direction.y
    }
    
    if newHead.x < 0 or newHead.x >= self.gridWidth or 
       newHead.y < 0 or newHead.y >= self.gridHeight then
        self:GameOver()
        return
    end
    
    if self:IsSnakePosition(newHead.x, newHead.y) then
        self:GameOver()
        return
    end
    
    table.insert(self.snake, 1, newHead)
    
    if newHead.x == self.food.x and newHead.y == self.food.y then
        self.score = self.score + 10
        self.speed = math.max(0.05, self.speed - SNAKE_CONFIG.SPEED_INCREASE)
        self:GenerateFood()
    else
        table.remove(self.snake)
    end
end

function PANEL:GameOver()
    self.gameState = "gameover"
    self:SaveHighScore()
    
    local coinsEarned = math.floor(self.score / 10)
    if coinsEarned > 0 and net then
        net.Start("ARCADE_CoinReward")
        net.WriteUInt(coinsEarned, 16)
        net.WriteString("Snake Game - Score: " .. self.score)
        net.SendToServer()
    end
end

function PANEL:Paint(w, h)
    Derma_DrawBackgroundBlur(self, self.m_fCreateTime)
    
    for i = 0, h, 8 do
        local alpha = math.abs(math.sin((i/h + CurTime()) * 3)) * 15 + 25
        surface.SetDrawColor(0, 10, 20, alpha)
        surface.DrawRect(0, i, w, 8)
    end
    
    draw.RoundedBox(15, 0, 0, w, h, Color(20, 25, 35, 240))
    draw.RoundedBox(15, 5, 5, w-10, h-10, Color(0, 0, 0, 100))
    
    local glowAlpha = math.abs(math.sin(self.pulseTime * 2)) * 100 + 50
    for i = 1, 3 do
        draw.RoundedBox(15, -i, -i, w + i*2, h + i*2, Color(100, 200, 255, glowAlpha/i))
    end
    
    draw.RoundedBoxEx(15, 10, 10, w-20, 60, Color(100, 200, 255, 150), true, true, false, false)
    draw.SimpleText("SNAKE GAME", "SnakeTitle", w/2, 40, SNAKE_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    local closeX, closeY = w - 50, 20
    draw.RoundedBox(15, closeX, closeY, 30, 30, Color(255, 69, 58, 200))
    draw.SimpleText("×", "SnakeTitle", closeX + 15, closeY + 15, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    local gameX = (w - SNAKE_CONFIG.GAME_WIDTH) / 2
    local gameY = 90
    
    self:DrawGame(gameX, gameY)
    self:DrawUI(w, h, gameX, gameY)
end

function PANEL:DrawGame(startX, startY)
    draw.RoundedBox(8, startX - 5, startY - 5, SNAKE_CONFIG.GAME_WIDTH + 10, SNAKE_CONFIG.GAME_HEIGHT + 10, SNAKE_CONFIG.COLORS.BORDER)
    draw.RoundedBox(8, startX, startY, SNAKE_CONFIG.GAME_WIDTH, SNAKE_CONFIG.GAME_HEIGHT, SNAKE_CONFIG.COLORS.BACKGROUND)
    
    surface.SetDrawColor(SNAKE_CONFIG.COLORS.GRID.r, SNAKE_CONFIG.COLORS.GRID.g, SNAKE_CONFIG.COLORS.GRID.b, SNAKE_CONFIG.COLORS.GRID.a)
    for x = 0, self.gridWidth do
        surface.DrawLine(startX + x * SNAKE_CONFIG.GRID_SIZE, startY, startX + x * SNAKE_CONFIG.GRID_SIZE, startY + SNAKE_CONFIG.GAME_HEIGHT)
    end
    for y = 0, self.gridHeight do
        surface.DrawLine(startX, startY + y * SNAKE_CONFIG.GRID_SIZE, startX + SNAKE_CONFIG.GAME_WIDTH, startY + y * SNAKE_CONFIG.GRID_SIZE)
    end
    
    if self.gameState == "playing" or self.gameState == "paused" or self.gameState == "gameover" then
        local foodX = startX + self.food.x * SNAKE_CONFIG.GRID_SIZE
        local foodY = startY + self.food.y * SNAKE_CONFIG.GRID_SIZE
        local foodPulse = math.abs(math.sin(self.pulseTime * 4)) * 0.3 + 0.7
        
        for i = 1, 3 do
            draw.RoundedBox(4, foodX - i*2, foodY - i*2, SNAKE_CONFIG.GRID_SIZE + i*4, SNAKE_CONFIG.GRID_SIZE + i*4, 
                Color(SNAKE_CONFIG.COLORS.FOOD_GLOW.r, SNAKE_CONFIG.COLORS.FOOD_GLOW.g, SNAKE_CONFIG.COLORS.FOOD_GLOW.b, SNAKE_CONFIG.COLORS.FOOD_GLOW.a / i))
        end
        
        draw.RoundedBox(4, foodX + 2, foodY + 2, SNAKE_CONFIG.GRID_SIZE - 4, SNAKE_CONFIG.GRID_SIZE - 4, 
            Color(SNAKE_CONFIG.COLORS.FOOD.r * foodPulse, SNAKE_CONFIG.COLORS.FOOD.g * foodPulse, SNAKE_CONFIG.COLORS.FOOD.b * foodPulse))
        
        for i, segment in ipairs(self.snake) do
            local segX = startX + segment.x * SNAKE_CONFIG.GRID_SIZE
            local segY = startY + segment.y * SNAKE_CONFIG.GRID_SIZE
            
            if i == 1 then
                draw.RoundedBox(6, segX + 1, segY + 1, SNAKE_CONFIG.GRID_SIZE - 2, SNAKE_CONFIG.GRID_SIZE - 2, SNAKE_CONFIG.COLORS.SNAKE_HEAD)
                draw.RoundedBox(3, segX + 4, segY + 4, SNAKE_CONFIG.GRID_SIZE - 8, SNAKE_CONFIG.GRID_SIZE - 8, Color(255, 255, 255, 150))
            else
                local alpha = math.max(100, 255 - (i * 10))
                draw.RoundedBox(4, segX + 2, segY + 2, SNAKE_CONFIG.GRID_SIZE - 4, SNAKE_CONFIG.GRID_SIZE - 4, 
                    Color(SNAKE_CONFIG.COLORS.SNAKE_BODY.r, SNAKE_CONFIG.COLORS.SNAKE_BODY.g, SNAKE_CONFIG.COLORS.SNAKE_BODY.b, alpha))
            end
        end
    end
    
    if self.gameState == "menu" then
        self:DrawMenu(startX, startY)
    elseif self.gameState == "paused" then
        self:DrawPaused(startX, startY)
    elseif self.gameState == "gameover" then
        self:DrawGameOver(startX, startY)
    end
end

function PANEL:DrawMenu(startX, startY)
    local centerX = startX + SNAKE_CONFIG.GAME_WIDTH / 2
    local centerY = startY + SNAKE_CONFIG.GAME_HEIGHT / 2
    
    draw.RoundedBox(15, startX + 50, startY + 100, SNAKE_CONFIG.GAME_WIDTH - 100, SNAKE_CONFIG.GAME_HEIGHT - 200, Color(0, 0, 0, 200))
    
    draw.SimpleText("READY TO PLAY?", "SnakeTitle", centerX, centerY - 60, SNAKE_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Use WASD to move", "SnakeText", centerX, centerY - 20, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Press SPACE to start", "SnakeText", centerX, centerY + 10, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    if self.highScore > 0 then
        draw.SimpleText("High Score: " .. self.highScore, "SnakeScore", centerX, centerY + 50, Color(255, 193, 7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:DrawPaused(startX, startY)
    local centerX = startX + SNAKE_CONFIG.GAME_WIDTH / 2
    local centerY = startY + SNAKE_CONFIG.GAME_HEIGHT / 2
    
    draw.RoundedBox(15, startX + 100, centerY - 40, SNAKE_CONFIG.GAME_WIDTH - 200, 80, Color(0, 0, 0, 200))
    draw.SimpleText("PAUSED", "SnakeTitle", centerX, centerY, SNAKE_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:DrawGameOver(startX, startY)
    local centerX = startX + SNAKE_CONFIG.GAME_WIDTH / 2
    local centerY = startY + SNAKE_CONFIG.GAME_HEIGHT / 2
    
    local bgAlpha = self.gameOverAnim * 200
    draw.RoundedBox(15, startX + 50, startY + 80, SNAKE_CONFIG.GAME_WIDTH - 100, SNAKE_CONFIG.GAME_HEIGHT - 160, Color(0, 0, 0, bgAlpha))
    
    local textAlpha = self.gameOverAnim * 255
    draw.SimpleText("GAME OVER", "SnakeTitle", centerX, centerY - 40, Color(255, 69, 58, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Score: " .. self.score, "SnakeScore", centerX, centerY, Color(255, 255, 255, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    local coinsEarned = math.floor(self.score / 10)
    if coinsEarned > 0 then
        draw.SimpleText("Coins Earned: " .. coinsEarned, "SnakeText", centerX, centerY + 30, Color(255, 193, 7, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    draw.SimpleText("Press SPACE to play again", "SnakeText", centerX, centerY + 60, Color(180, 180, 180, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:DrawUI(w, h, gameX, gameY)
    local scoreY = gameY + SNAKE_CONFIG.GAME_HEIGHT + 20
    draw.RoundedBox(10, gameX, scoreY, SNAKE_CONFIG.GAME_WIDTH, 60, SNAKE_CONFIG.COLORS.SCORE_BG)
    
    draw.SimpleText("Score: " .. self.score, "SnakeScore", gameX + 20, scoreY + 30, SNAKE_CONFIG.COLORS.TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("High Score: " .. self.highScore, "SnakeScore", gameX + SNAKE_CONFIG.GAME_WIDTH - 20, scoreY + 30, Color(255, 193, 7), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

function PANEL:OnMousePressed(keyCode)
    if keyCode == MOUSE_LEFT then
        local x, y = self:CursorPos()
        local w, h = self:GetSize()
        
        if x >= w - 50 and x <= w - 20 and y >= 20 and y <= 50 then
            self:Close()
        end
    end
end

vgui.Register("ArcadeSnakeGame", PANEL, "DFrame")

-- Function to open Snake game
function ARCADE.Games.Snake:Open()
    if IsValid(ARCADE.Games.Snake.Panel) then
        ARCADE.Games.Snake.Panel:Remove()
    end
    
    ARCADE.Games.Snake.Panel = vgui.Create("ArcadeSnakeGame")
    print("[ARCADE] Snake game opened!")
end

print("[ARCADE] Snake game loaded!")
