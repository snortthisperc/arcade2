if not CLIENT then return end

ARCADE = ARCADE or {}
ARCADE.Games = ARCADE.Games or {}
ARCADE.Games.Pong = ARCADE.Games.Pong or {}

-- Game configuration
local PONG_CONFIG = {
    GAME_WIDTH = 800,
    GAME_HEIGHT = 500,
    PADDLE_WIDTH = 15,
    PADDLE_HEIGHT = 80,
    PADDLE_SPEED = 400,
    BALL_SIZE = 12,
    BALL_SPEED_INITIAL = 300,
    BALL_SPEED_INCREASE = 20,
    WINNING_SCORE = 10,
    AI_DIFFICULTY = 0.90, -- 0.0 = easy, 1.0 = impossible
    COLORS = {
        BACKGROUND = Color(5, 10, 15),
        FIELD_LINES = Color(40, 60, 80, 150),
        PADDLE_PLAYER = Color(100, 200, 255),
        PADDLE_AI = Color(255, 100, 100),
        BALL = Color(255, 255, 255),
        BALL_TRAIL = Color(255, 255, 255, 100),
        TEXT = Color(255, 255, 255),
        SCORE_GLOW = Color(100, 200, 255, 200),
        BORDER = Color(100, 200, 255, 150),
        PARTICLES = Color(255, 255, 255, 200)
    }
}

-- Fonts for Pong game
surface.CreateFont("PongTitle", {
    font = "Roboto Condensed",
    size = 36,
    weight = 800,
    antialias = true,
})

surface.CreateFont("PongScore", {
    font = "Roboto Mono",
    size = 48,
    weight = 700,
    antialias = true,
})

surface.CreateFont("PongText", {
    font = "Roboto",
    size = 18,
    weight = 500,
    antialias = true,
})

surface.CreateFont("PongSmall", {
    font = "Roboto",
    size = 14,
    weight = 400,
    antialias = true,
})

-- Pong Game Panel
local PANEL = {}

function PANEL:Init()
    self:SetSize(1000, 700)
    self:Center()
    self:SetTitle("")
    self:SetDraggable(true)
    self:ShowCloseButton(false)
    self:MakePopup()
    
    -- Game state
    self.gameState = "menu" -- menu, playing, paused, gameover
    self.playerScore = 0
    self.aiScore = 0
    self.highScore = 0
    self.winner = ""
    
    -- Game objects
    self.ball = {
        x = PONG_CONFIG.GAME_WIDTH / 2,
        y = PONG_CONFIG.GAME_HEIGHT / 2,
        vx = PONG_CONFIG.BALL_SPEED_INITIAL,
        vy = math.random(-100, 100),
        speed = PONG_CONFIG.BALL_SPEED_INITIAL,
        trail = {}
    }
    
    self.playerPaddle = {
        x = 30,
        y = PONG_CONFIG.GAME_HEIGHT / 2 - PONG_CONFIG.PADDLE_HEIGHT / 2,
        vy = 0
    }
    
    self.aiPaddle = {
        x = PONG_CONFIG.GAME_WIDTH - 30 - PONG_CONFIG.PADDLE_WIDTH,
        y = PONG_CONFIG.GAME_HEIGHT / 2 - PONG_CONFIG.PADDLE_HEIGHT / 2,
        vy = 0
    }
    
    -- Visual effects
    self.particles = {}
    self.screenShake = 0
    self.pulseTime = 0
    self.gameOverAnim = 0
    self.lastHitSide = ""
    
    -- Input
    self.keys = {}
    
    self:LoadHighScore()
    self:ResetBall()
end

function PANEL:LoadHighScore()
    local saved = cookie.GetString("arcade_pong_highscore", "0")
    self.highScore = tonumber(saved) or 0
end

function PANEL:SaveHighScore()
    local maxScore = math.max(self.playerScore, self.aiScore)
    if maxScore > self.highScore then
        self.highScore = maxScore
        cookie.Set("arcade_pong_highscore", tostring(self.highScore))
    end
end

function PANEL:StartGame()
    self.gameState = "playing"
    self.playerScore = 0
    self.aiScore = 0
    self.gameOverAnim = 0
    self.winner = ""
    self:ResetBall()
    self:ClearParticles()
end

function PANEL:ResetBall()
    self.ball.x = PONG_CONFIG.GAME_WIDTH / 2
    self.ball.y = PONG_CONFIG.GAME_HEIGHT / 2
    self.ball.speed = PONG_CONFIG.BALL_SPEED_INITIAL
    
    -- Random direction
    local angle = math.random() * math.pi/3 - math.pi/6 -- -30 to 30 degrees
    if math.random() > 0.5 then angle = angle + math.pi end -- Flip direction
    
    self.ball.vx = math.cos(angle) * self.ball.speed
    self.ball.vy = math.sin(angle) * self.ball.speed
    self.ball.trail = {}
end

function PANEL:OnKeyCodePressed(key)
    self.keys[key] = true
    
    if self.gameState == "menu" then
        if key == KEY_SPACE or key == KEY_ENTER then
            self:StartGame()
        end
    elseif self.gameState == "playing" then
        if key == KEY_P then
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

function PANEL:OnKeyCodeReleased(key)
    self.keys[key] = false
end

function PANEL:Think()
    local dt = FrameTime()
    self.pulseTime = self.pulseTime + dt
    
    if self.gameState == "playing" then
        self:UpdateGame(dt)
    elseif self.gameState == "gameover" then
        self.gameOverAnim = math.Approach(self.gameOverAnim, 1, dt * 2)
    end
    
    -- Update screen shake
    self.screenShake = math.Approach(self.screenShake, 0, dt * 10)
    
    -- Update particles
    self:UpdateParticles(dt)
end

function PANEL:UpdateGame(dt)
    -- Player paddle input
    if self.keys[KEY_W] or self.keys[KEY_UP] then
        self.playerPaddle.vy = -PONG_CONFIG.PADDLE_SPEED
    elseif self.keys[KEY_S] or self.keys[KEY_DOWN] then
        self.playerPaddle.vy = PONG_CONFIG.PADDLE_SPEED
    else
        self.playerPaddle.vy = 0
    end
    
    -- Update player paddle
    self.playerPaddle.y = self.playerPaddle.y + self.playerPaddle.vy * dt
    self.playerPaddle.y = math.Clamp(self.playerPaddle.y, 0, PONG_CONFIG.GAME_HEIGHT - PONG_CONFIG.PADDLE_HEIGHT)
    
    -- AI paddle logic
    local aiTarget = self.ball.y - PONG_CONFIG.PADDLE_HEIGHT / 2
    local aiCenter = self.aiPaddle.y + PONG_CONFIG.PADDLE_HEIGHT / 2
    local aiDiff = aiTarget - aiCenter
    
    -- Add some imperfection to AI
    local aiSpeed = PONG_CONFIG.PADDLE_SPEED * PONG_CONFIG.AI_DIFFICULTY
    if math.abs(aiDiff) > 10 then
        if aiDiff > 0 then
            self.aiPaddle.vy = aiSpeed
        else
            self.aiPaddle.vy = -aiSpeed
        end
    else
        self.aiPaddle.vy = 0
    end
    
    -- Update AI paddle
    self.aiPaddle.y = self.aiPaddle.y + self.aiPaddle.vy * dt
    self.aiPaddle.y = math.Clamp(self.aiPaddle.y, 0, PONG_CONFIG.GAME_HEIGHT - PONG_CONFIG.PADDLE_HEIGHT)
    
    -- Update ball trail
    table.insert(self.ball.trail, 1, {x = self.ball.x, y = self.ball.y, time = CurTime()})
    while #self.ball.trail > 10 do
        table.remove(self.ball.trail)
    end
    
    -- Update ball position
    self.ball.x = self.ball.x + self.ball.vx * dt
    self.ball.y = self.ball.y + self.ball.vy * dt
    
    -- Ball collision with top/bottom walls
    if self.ball.y <= PONG_CONFIG.BALL_SIZE/2 or self.ball.y >= PONG_CONFIG.GAME_HEIGHT - PONG_CONFIG.BALL_SIZE/2 then
        self.ball.vy = -self.ball.vy
        self.ball.y = math.Clamp(self.ball.y, PONG_CONFIG.BALL_SIZE/2, PONG_CONFIG.GAME_HEIGHT - PONG_CONFIG.BALL_SIZE/2)
        self:CreateParticles(self.ball.x, self.ball.y, 5)
        self:AddScreenShake(2)
    end
    
    -- Ball collision with paddles
    local ballLeft = self.ball.x - PONG_CONFIG.BALL_SIZE/2
    local ballRight = self.ball.x + PONG_CONFIG.BALL_SIZE/2
    local ballTop = self.ball.y - PONG_CONFIG.BALL_SIZE/2
    local ballBottom = self.ball.y + PONG_CONFIG.BALL_SIZE/2
    
    -- Player paddle collision
    if ballLeft <= self.playerPaddle.x + PONG_CONFIG.PADDLE_WIDTH and 
       ballRight >= self.playerPaddle.x and
       ballBottom >= self.playerPaddle.y and
       ballTop <= self.playerPaddle.y + PONG_CONFIG.PADDLE_HEIGHT and
       self.ball.vx < 0 then
        
        self:HitPaddle(self.playerPaddle, "player")
    end
    
    -- AI paddle collision
    if ballRight >= self.aiPaddle.x and 
       ballLeft <= self.aiPaddle.x + PONG_CONFIG.PADDLE_WIDTH and
       ballBottom >= self.aiPaddle.y and
       ballTop <= self.aiPaddle.y + PONG_CONFIG.PADDLE_HEIGHT and
       self.ball.vx > 0 then
        
        self:HitPaddle(self.aiPaddle, "ai")
    end
    
    -- Ball out of bounds (scoring)
    if self.ball.x < -PONG_CONFIG.BALL_SIZE then
        self.aiScore = self.aiScore + 1
        self:CreateParticles(0, self.ball.y, 15)
        self:AddScreenShake(5)
        self:CheckWin()
    elseif self.ball.x > PONG_CONFIG.GAME_WIDTH + PONG_CONFIG.BALL_SIZE then
        self.playerScore = self.playerScore + 1
        self:CreateParticles(PONG_CONFIG.GAME_WIDTH, self.ball.y, 15)
        self:AddScreenShake(5)
        self:CheckWin()
    end
end

function PANEL:HitPaddle(paddle, side)
    -- Calculate hit position on paddle (0 to 1)
    local hitPos = (self.ball.y - paddle.y) / PONG_CONFIG.PADDLE_HEIGHT
    hitPos = math.Clamp(hitPos, 0, 1)
    
    -- Convert to angle (-45 to 45 degrees)
    local angle = (hitPos - 0.5) * math.pi/2
    
    -- Increase ball speed
    self.ball.speed = math.min(self.ball.speed + PONG_CONFIG.BALL_SPEED_INCREASE, 600)
    
    -- Set new velocity
    if side == "player" then
        self.ball.vx = math.cos(angle) * self.ball.speed
        self.ball.x = self.playerPaddle.x + PONG_CONFIG.PADDLE_WIDTH + PONG_CONFIG.BALL_SIZE/2
    else
        self.ball.vx = -math.cos(angle) * self.ball.speed
        self.ball.x = self.aiPaddle.x - PONG_CONFIG.BALL_SIZE/2
    end
    
    self.ball.vy = math.sin(angle) * self.ball.speed
    
    -- Effects
    self:CreateParticles(self.ball.x, self.ball.y, 8)
    self:AddScreenShake(3)
    self.lastHitSide = side
end

function PANEL:CheckWin()
    if self.playerScore >= PONG_CONFIG.WINNING_SCORE then
        self.winner = "player"
        self:GameOver()
    elseif self.aiScore >= PONG_CONFIG.WINNING_SCORE then
        self.winner = "ai"
        self:GameOver()
    else
        timer.Simple(1, function()
            if IsValid(self) then
                self:ResetBall()
            end
        end)
    end
end

function PANEL:GameOver()
    self.gameState = "gameover"
    self:SaveHighScore()
    
    -- Award coins based on player score
    local coinsEarned = self.playerScore * 2
    if self.winner == "player" then
        coinsEarned = coinsEarned + 20 -- Bonus for winning
    end
    
    if coinsEarned > 0 and net then
        net.Start("ARCADE_CoinReward")
        net.WriteUInt(coinsEarned, 16)
        net.WriteString("Pong Game - Score: " .. self.playerScore .. " vs " .. self.aiScore)
        net.SendToServer()
    end
end

function PANEL:CreateParticles(x, y, count)
    for i = 1, count do
        table.insert(self.particles, {
            x = x,
            y = y,
            vx = math.random(-100, 100),
            vy = math.random(-100, 100),
            life = 1,
            maxLife = 1,
            size = math.random(2, 6)
        })
    end
end

function PANEL:UpdateParticles(dt)
    for i = #self.particles, 1, -1 do
        local p = self.particles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.life = p.life - dt * 2
        
        if p.life <= 0 then
            table.remove(self.particles, i)
        end
    end
end

function PANEL:ClearParticles()
    self.particles = {}
end

function PANEL:AddScreenShake(intensity)
    self.screenShake = math.max(self.screenShake, intensity)
end

function PANEL:Paint(w, h)
    -- Background
    Derma_DrawBackgroundBlur(self, self.m_fCreateTime)
    
    -- Animated background pattern
    for i = 0, h, 12 do
        local alpha = math.abs(math.sin((i/h + CurTime()) * 2)) * 20 + 30
        surface.SetDrawColor(0, 5, 15, alpha)
        surface.DrawRect(0, i, w, 12)
    end
    
    -- Main border
    draw.RoundedBox(15, 0, 0, w, h, Color(15, 20, 30, 240))
    draw.RoundedBox(15, 5, 5, w-10, h-10, Color(0, 0, 0, 120))
    
    -- Glowing border effect
    local glowAlpha = math.abs(math.sin(self.pulseTime * 2)) * 100 + 50
    for i = 1, 3 do
        draw.RoundedBox(15, -i, -i, w + i*2, h + i*2, Color(100, 200, 255, glowAlpha/i))
    end
    
    -- Title bar
    draw.RoundedBoxEx(15, 10, 10, w-20, 70, Color(100, 200, 255, 150), true, true, false, false)
    draw.SimpleText("PONG GAME", "PongTitle", w/2, 45, PONG_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Close button
    local closeX, closeY = w - 60, 25
    draw.RoundedBox(15, closeX, closeY, 35, 35, Color(255, 69, 58, 200))
    draw.SimpleText("×", "PongTitle", closeX + 17, closeY + 17, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Game area
    local gameX = (w - PONG_CONFIG.GAME_WIDTH) / 2
    local gameY = 100
    
    -- Apply screen shake
    if self.screenShake > 0 then
        gameX = gameX + math.random(-self.screenShake, self.screenShake)
        gameY = gameY + math.random(-self.screenShake, self.screenShake)
    end
    
    self:DrawGame(gameX, gameY)
    self:DrawUI(w, h, gameX, gameY)
end

function PANEL:DrawGame(startX, startY)
    -- Game background
    draw.RoundedBox(8, startX - 5, startY - 5, PONG_CONFIG.GAME_WIDTH + 10, PONG_CONFIG.GAME_HEIGHT + 10, PONG_CONFIG.COLORS.BORDER)
    draw.RoundedBox(8, startX, startY, PONG_CONFIG.GAME_WIDTH, PONG_CONFIG.GAME_HEIGHT, PONG_CONFIG.COLORS.BACKGROUND)
    
    -- Center line
    local centerX = startX + PONG_CONFIG.GAME_WIDTH / 2
    surface.SetDrawColor(PONG_CONFIG.COLORS.FIELD_LINES.r, PONG_CONFIG.COLORS.FIELD_LINES.g, PONG_CONFIG.COLORS.FIELD_LINES.b, PONG_CONFIG.COLORS.FIELD_LINES.a)
    for y = 0, PONG_CONFIG.GAME_HEIGHT, 20 do
        surface.DrawRect(centerX - 2, startY + y, 4, 10)
    end
    
    if self.gameState == "playing" or self.gameState == "paused" or self.gameState == "gameover" then
        -- Draw ball trail
        for i, trail in ipairs(self.ball.trail) do
            local alpha = (1 - (i / #self.ball.trail)) * 100
            local size = PONG_CONFIG.BALL_SIZE * (1 - (i / #self.ball.trail))
            draw.RoundedBox(size/2, startX + trail.x - size/2, startY + trail.y - size/2, size, size, 
                Color(PONG_CONFIG.COLORS.BALL_TRAIL.r, PONG_CONFIG.COLORS.BALL_TRAIL.g, PONG_CONFIG.COLORS.BALL_TRAIL.b, alpha))
        end
        
        -- Draw ball
        local ballGlow = math.abs(math.sin(self.pulseTime * 8)) * 50 + 200
        for i = 1, 3 do
            draw.RoundedBox(PONG_CONFIG.BALL_SIZE/2 + i, 
                startX + self.ball.x - PONG_CONFIG.BALL_SIZE/2 - i, 
                startY + self.ball.y - PONG_CONFIG.BALL_SIZE/2 - i, 
                PONG_CONFIG.BALL_SIZE + i*2, PONG_CONFIG.BALL_SIZE + i*2, 
                Color(255, 255, 255, ballGlow/i))
        end
        draw.RoundedBox(PONG_CONFIG.BALL_SIZE/2, 
            startX + self.ball.x - PONG_CONFIG.BALL_SIZE/2, 
            startY + self.ball.y - PONG_CONFIG.BALL_SIZE/2, 
            PONG_CONFIG.BALL_SIZE, PONG_CONFIG.BALL_SIZE, PONG_CONFIG.COLORS.BALL)
        
        -- Draw paddles with glow
        local playerGlow = self.lastHitSide == "player" and 255 or 100
        local aiGlow = self.lastHitSide == "ai" and 255 or 100
        
        -- Player paddle
        for i = 1, 2 do
            draw.RoundedBox(4, startX + self.playerPaddle.x - i, startY + self.playerPaddle.y - i, 
                PONG_CONFIG.PADDLE_WIDTH + i*2, PONG_CONFIG.PADDLE_HEIGHT + i*2, 
                Color(PONG_CONFIG.COLORS.PADDLE_PLAYER.r, PONG_CONFIG.COLORS.PADDLE_PLAYER.g, PONG_CONFIG.COLORS.PADDLE_PLAYER.b, playerGlow/i))
        end
        draw.RoundedBox(4, startX + self.playerPaddle.x, startY + self.playerPaddle.y, 
            PONG_CONFIG.PADDLE_WIDTH, PONG_CONFIG.PADDLE_HEIGHT, PONG_CONFIG.COLORS.PADDLE_PLAYER)
        
        -- AI paddle
        for i = 1, 2 do
            draw.RoundedBox(4, startX + self.aiPaddle.x - i, startY + self.aiPaddle.y - i, 
                PONG_CONFIG.PADDLE_WIDTH + i*2, PONG_CONFIG.PADDLE_HEIGHT + i*2, 
                Color(PONG_CONFIG.COLORS.PADDLE_AI.r, PONG_CONFIG.COLORS.PADDLE_AI.g, PONG_CONFIG.COLORS.PADDLE_AI.b, aiGlow/i))
        end
        draw.RoundedBox(4, startX + self.aiPaddle.x, startY + self.aiPaddle.y, 
            PONG_CONFIG.PADDLE_WIDTH, PONG_CONFIG.PADDLE_HEIGHT, PONG_CONFIG.COLORS.PADDLE_AI)
        
        -- Draw particles
        for _, p in ipairs(self.particles) do
            local alpha = (p.life / p.maxLife) * 255
            draw.RoundedBox(p.size/2, startX + p.x - p.size/2, startY + p.y - p.size/2, p.size, p.size, 
                Color(PONG_CONFIG.COLORS.PARTICLES.r, PONG_CONFIG.COLORS.PARTICLES.g, PONG_CONFIG.COLORS.PARTICLES.b, alpha))
        end
    end
    
    -- Game state overlays
    if self.gameState == "menu" then
        self:DrawMenu(startX, startY)
    elseif self.gameState == "paused" then
        self:DrawPaused(startX, startY)
    elseif self.gameState == "gameover" then
        self:DrawGameOver(startX, startY)
    end
end

function PANEL:DrawMenu(startX, startY)
    local centerX = startX + PONG_CONFIG.GAME_WIDTH / 2
    local centerY = startY + PONG_CONFIG.GAME_HEIGHT / 2
    
    draw.RoundedBox(15, startX + 100, startY + 120, PONG_CONFIG.GAME_WIDTH - 200, PONG_CONFIG.GAME_HEIGHT - 240, Color(0, 0, 0, 200))
    
    draw.SimpleText("READY TO PLAY?", "PongTitle", centerX, centerY - 80, PONG_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Use W/S or Arrow Keys to move", "PongText", centerX, centerY - 30, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("First to " .. PONG_CONFIG.WINNING_SCORE .. " points wins!", "PongText", centerX, centerY, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Press SPACE to start", "PongText", centerX, centerY + 30, Color(100, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    if self.highScore > 0 then
        draw.SimpleText("High Score: " .. self.highScore, "PongScore", centerX, centerY + 70, Color(255, 193, 7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:DrawPaused(startX, startY)
    local centerX = startX + PONG_CONFIG.GAME_WIDTH / 2
    local centerY = startY + PONG_CONFIG.GAME_HEIGHT / 2
    
    draw.RoundedBox(15, startX + 150, centerY - 50, PONG_CONFIG.GAME_WIDTH - 300, 100, Color(0, 0, 0, 200))
    draw.SimpleText("PAUSED", "PongTitle", centerX, centerY - 15, PONG_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Press P to continue", "PongText", centerX, centerY + 20, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:DrawGameOver(startX, startY)
    local centerX = startX + PONG_CONFIG.GAME_WIDTH / 2
    local centerY = startY + PONG_CONFIG.GAME_HEIGHT / 2
    
    local bgAlpha = self.gameOverAnim * 200
    draw.RoundedBox(15, startX + 100, startY + 100, PONG_CONFIG.GAME_WIDTH - 200, PONG_CONFIG.GAME_HEIGHT - 200, Color(0, 0, 0, bgAlpha))
    
    local textAlpha = self.gameOverAnim * 255
    
    if self.winner == "player" then
        draw.SimpleText("YOU WIN!", "PongTitle", centerX, centerY - 60, Color(100, 255, 100, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText("YOU LOSE!", "PongTitle", centerX, centerY - 60, Color(255, 100, 100, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    draw.SimpleText("Final Score: " .. self.playerScore .. " - " .. self.aiScore, "PongText", centerX, centerY - 20, Color(255, 255, 255, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    local coinsEarned = self.playerScore * 2
    if self.winner == "player" then
        coinsEarned = coinsEarned + 20
    end
    
    if coinsEarned > 0 then
        draw.SimpleText("Coins Earned: " .. coinsEarned, "PongText", centerX, centerY + 10, Color(255, 193, 7, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    draw.SimpleText("Press SPACE to play again", "PongText", centerX, centerY + 50, Color(180, 180, 180, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Press ESC to exit", "PongSmall", centerX, centerY + 80, Color(180, 180, 180, textAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:DrawUI(w, h, gameX, gameY)
    -- Score display
    local scoreY = gameY + PONG_CONFIG.GAME_HEIGHT + 20
    draw.RoundedBox(10, gameX, scoreY, PONG_CONFIG.GAME_WIDTH, 80, Color(0, 0, 0, 150))
    
    -- Player score (left)
    local playerScoreX = gameX + PONG_CONFIG.GAME_WIDTH / 4
    draw.SimpleText("PLAYER", "PongText", playerScoreX, scoreY + 20, PONG_CONFIG.COLORS.PADDLE_PLAYER, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Score glow effect
    for i = 1, 3 do
        draw.SimpleText(tostring(self.playerScore), "PongScore", playerScoreX, scoreY + 50, 
            Color(PONG_CONFIG.COLORS.SCORE_GLOW.r, PONG_CONFIG.COLORS.SCORE_GLOW.g, PONG_CONFIG.COLORS.SCORE_GLOW.b, 100/i), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    draw.SimpleText(tostring(self.playerScore), "PongScore", playerScoreX, scoreY + 50, PONG_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- AI score (right)
    local aiScoreX = gameX + (PONG_CONFIG.GAME_WIDTH * 3) / 4
    draw.SimpleText("COMPUTER", "PongText", aiScoreX, scoreY + 20, PONG_CONFIG.COLORS.PADDLE_AI, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    for i = 1, 3 do
        draw.SimpleText(tostring(self.aiScore), "PongScore", aiScoreX, scoreY + 50, 
            Color(PONG_CONFIG.COLORS.SCORE_GLOW.r, PONG_CONFIG.COLORS.SCORE_GLOW.g, PONG_CONFIG.COLORS.SCORE_GLOW.b, 100/i), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    draw.SimpleText(tostring(self.aiScore), "PongScore", aiScoreX, scoreY + 50, PONG_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Center divider
    local centerX = gameX + PONG_CONFIG.GAME_WIDTH / 2
    surface.SetDrawColor(PONG_CONFIG.COLORS.FIELD_LINES.r, PONG_CONFIG.COLORS.FIELD_LINES.g, PONG_CONFIG.COLORS.FIELD_LINES.b, PONG_CONFIG.COLORS.FIELD_LINES.a)
    surface.DrawRect(centerX - 1, scoreY + 10, 2, 60)
    
    -- Game info
    if self.gameState == "playing" then
        local ballSpeed = math.floor(self.ball.speed)
        draw.SimpleText("Ball Speed: " .. ballSpeed, "PongSmall", centerX, scoreY + 15, Color(100, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("First to " .. PONG_CONFIG.WINNING_SCORE, "PongSmall", centerX, scoreY + 65, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    -- High score display
    if self.highScore > 0 then
        draw.SimpleText("High Score: " .. self.highScore, "PongSmall", gameX + PONG_CONFIG.GAME_WIDTH - 10, scoreY + 10, Color(255, 193, 7), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end
end

function PANEL:OnMousePressed(keyCode)
    if keyCode == MOUSE_LEFT then
        local x, y = self:CursorPos()
        local w, h = self:GetSize()
        
        -- Close button
        if x >= w - 60 and x <= w - 25 and y >= 25 and y <= 60 then
            self:Close()
        end
    end
end

vgui.Register("ArcadePongGame", PANEL, "DFrame")

-- Function to open Pong game
function ARCADE.Games.Pong:Open()
    if IsValid(ARCADE.Games.Pong.Panel) then
        ARCADE.Games.Pong.Panel:Remove()
    end
    
    ARCADE.Games.Pong.Panel = vgui.Create("ArcadePongGame")
    print("[ARCADE] Pong game opened!")
end

print("[ARCADE] Pong game loaded!")
