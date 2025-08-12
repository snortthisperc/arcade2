if not CLIENT then return end

ARCADE = ARCADE or {}
ARCADE.Games = ARCADE.Games or {}
ARCADE.Games.Tetris = ARCADE.Games.Tetris or {}

-- Game configuration
local TETRIS_CONFIG = {
    BOARD_WIDTH = 10,
    BOARD_HEIGHT = 20,
    CELL_SIZE = 25,
    PREVIEW_SIZE = 20,
    INITIAL_FALL_TIME = 1.0,
    MIN_FALL_TIME = 0.05,
    SPEED_INCREASE = 0.05,
    LINES_PER_LEVEL = 10,
    COLORS = {
        BACKGROUND = Color(5, 10, 20),
        GRID = Color(40, 60, 80, 100),
        BORDER = Color(100, 200, 255, 150),
        GHOST = Color(255, 255, 255, 50),
        TEXT = Color(255, 255, 255),
        LEVEL_UP = Color(255, 193, 7),
        LINE_CLEAR = Color(100, 255, 100),
        GAME_OVER = Color(255, 100, 100),
        HOLD_BOX = Color(0, 0, 0, 150),
        NEXT_BOX = Color(0, 0, 0, 150)
    },
    PIECE_COLORS = {
        [1] = Color(0, 240, 240),    -- I - Cyan
        [2] = Color(0, 0, 240),      -- J - Blue  
        [3] = Color(240, 160, 0),    -- L - Orange
        [4] = Color(240, 240, 0),    -- O - Yellow
        [5] = Color(0, 240, 0),      -- S - Green
        [6] = Color(160, 0, 240),    -- T - Purple
        [7] = Color(240, 0, 0)       -- Z - Red
    }
}

-- Tetris piece definitions
local PIECES = {
    -- I piece
    {
        {{0,0,0,0}, {1,1,1,1}, {0,0,0,0}, {0,0,0,0}},
        {{0,0,1,0}, {0,0,1,0}, {0,0,1,0}, {0,0,1,0}},
        {{0,0,0,0}, {0,0,0,0}, {1,1,1,1}, {0,0,0,0}},
        {{0,1,0,0}, {0,1,0,0}, {0,1,0,0}, {0,1,0,0}}
    },
    -- J piece
    {
        {{2,0,0}, {2,2,2}, {0,0,0}},
        {{0,2,2}, {0,2,0}, {0,2,0}},
        {{0,0,0}, {2,2,2}, {0,0,2}},
        {{0,2,0}, {0,2,0}, {2,2,0}}
    },
    -- L piece
    {
        {{0,0,3}, {3,3,3}, {0,0,0}},
        {{0,3,0}, {0,3,0}, {0,3,3}},
        {{0,0,0}, {3,3,3}, {3,0,0}},
        {{3,3,0}, {0,3,0}, {0,3,0}}
    },
    -- O piece
    {
        {{0,4,4,0}, {0,4,4,0}, {0,0,0,0}, {0,0,0,0}},
        {{0,4,4,0}, {0,4,4,0}, {0,0,0,0}, {0,0,0,0}},
        {{0,4,4,0}, {0,4,4,0}, {0,0,0,0}, {0,0,0,0}},
        {{0,4,4,0}, {0,4,4,0}, {0,0,0,0}, {0,0,0,0}}
    },
    -- S piece
    {
        {{0,5,5}, {5,5,0}, {0,0,0}},
        {{0,5,0}, {0,5,5}, {0,0,5}},
        {{0,0,0}, {0,5,5}, {5,5,0}},
        {{5,0,0}, {5,5,0}, {0,5,0}}
    },
    -- T piece
    {
        {{0,6,0}, {6,6,6}, {0,0,0}},
        {{0,6,0}, {0,6,6}, {0,6,0}},
        {{0,0,0}, {6,6,6}, {0,6,0}},
        {{0,6,0}, {6,6,0}, {0,6,0}}
    },
    -- Z piece
    {
        {{7,7,0}, {0,7,7}, {0,0,0}},
        {{0,0,7}, {0,7,7}, {0,7,0}},
        {{0,0,0}, {7,7,0}, {0,7,7}},
        {{0,7,0}, {7,7,0}, {7,0,0}}
    }
}

-- Fonts for Tetris
surface.CreateFont("TetrisTitle", {
    font = "Roboto Condensed",
    size = 36,
    weight = 800,
    antialias = true,
})

surface.CreateFont("TetrisScore", {
    font = "Roboto Mono",
    size = 24,
    weight = 700,
    antialias = true,
})

surface.CreateFont("TetrisText", {
    font = "Roboto",
    size = 16,
    weight = 500,
    antialias = true,
})

surface.CreateFont("TetrisSmall", {
    font = "Roboto",
    size = 12,
    weight = 400,
    antialias = true,
})

surface.CreateFont("TetrisHuge", {
    font = "Roboto Condensed",
    size = 48,
    weight = 900,
    antialias = true,
})

-- Tetris Game Panel
local PANEL = {}

function PANEL:Init()
    self:SetSize(1200, 800)
    self:Center()
    self:SetTitle("")
    self:SetDraggable(true)
    self:ShowCloseButton(false)
    self:MakePopup()
    
    -- Game state
    self.gameState = "menu" -- menu, playing, paused, gameover
    self.score = 0
    self.lines = 0
    self.level = 1
    self.highScore = 0
    
    -- Game board
    self.board = {}
    for y = 1, TETRIS_CONFIG.BOARD_HEIGHT do
        self.board[y] = {}
        for x = 1, TETRIS_CONFIG.BOARD_WIDTH do
            self.board[y][x] = 0
        end
    end
    
    -- Current piece
    self.currentPiece = nil
    self.currentX = 0
    self.currentY = 0
    self.currentRotation = 1
    
    -- Next pieces
    self.nextPieces = {}
    self.holdPiece = nil
    self.canHold = true
    
    -- Timing
    self.fallTimer = 0
    self.fallTime = TETRIS_CONFIG.INITIAL_FALL_TIME
    self.lockDelay = 0
    self.lockDelayMax = 0.5
    
    -- Visual effects
    self.particles = {}
    self.screenShake = 0
    self.linesClearingAnim = {}
    self.levelUpAnim = 0
    self.gameOverAnim = 0
    self.pulseTime = 0
    
    -- Input
    self.keys = {}
    self.keyRepeat = {}
    
    self:LoadHighScore()
    self:GenerateNextPieces()
    self:SpawnNewPiece()
end

function PANEL:LoadHighScore()
    local saved = cookie.GetString("arcade_tetris_highscore", "0")
    self.highScore = tonumber(saved) or 0
end

function PANEL:SaveHighScore()
    if self.score > self.highScore then
        self.highScore = self.score
        cookie.Set("arcade_tetris_highscore", tostring(self.highScore))
    end
end

function PANEL:StartGame()
    self.gameState = "playing"
    self.score = 0
    self.lines = 0
    self.level = 1
    self.fallTime = TETRIS_CONFIG.INITIAL_FALL_TIME
    self.gameOverAnim = 0
    
    -- Clear board
    for y = 1, TETRIS_CONFIG.BOARD_HEIGHT do
        for x = 1, TETRIS_CONFIG.BOARD_WIDTH do
            self.board[y][x] = 0
        end
    end
    
    self:ClearParticles()
    self.linesClearingAnim = {}
    self:GenerateNextPieces()
    self:SpawnNewPiece()
end

function PANEL:GenerateNextPieces()
    while #self.nextPieces < 5 do
        table.insert(self.nextPieces, math.random(1, 7))
    end
end

function PANEL:SpawnNewPiece()
    if #self.nextPieces == 0 then
        self:GenerateNextPieces()
    end
    
    self.currentPiece = table.remove(self.nextPieces, 1)
    self.currentX = math.floor(TETRIS_CONFIG.BOARD_WIDTH / 2) - 1
    self.currentY = 1
    self.currentRotation = 1
    self.canHold = true
    self.lockDelay = 0
    
    self:GenerateNextPieces()
    
    -- Check for game over
    if not self:IsValidPosition(self.currentPiece, self.currentX, self.currentY, self.currentRotation) then
        self:GameOver()
    end
end

function PANEL:OnKeyCodePressed(key)
    self.keys[key] = true
    self.keyRepeat[key] = 0
    
    if self.gameState == "menu" then
        if key == KEY_SPACE or key == KEY_ENTER then
            self:StartGame()
        end
    elseif self.gameState == "playing" then
        if key == KEY_A or key == KEY_LEFT then
            self:MovePiece(-1, 0)
        elseif key == KEY_D or key == KEY_RIGHT then
            self:MovePiece(1, 0)
        elseif key == KEY_S or key == KEY_DOWN then
            self:SoftDrop()
        elseif key == KEY_W or key == KEY_UP then
            self:RotatePiece()
        elseif key == KEY_SPACE then
            self:HardDrop()
        elseif key == KEY_C then
            self:HoldPiece()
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

function PANEL:OnKeyCodeReleased(key)
    self.keys[key] = false
    self.keyRepeat[key] = 0
end

function PANEL:Think()
    local dt = FrameTime()
    self.pulseTime = self.pulseTime + dt
    
    if self.gameState == "playing" then
        self:UpdateGame(dt)
    elseif self.gameState == "gameover" then
        self.gameOverAnim = math.Approach(self.gameOverAnim, 1, dt * 2)
    end
    
    -- Update visual effects
    self.screenShake = math.Approach(self.screenShake, 0, dt * 10)
    self.levelUpAnim = math.Approach(self.levelUpAnim, 0, dt * 3)
    self:UpdateParticles(dt)
    self:UpdateLineClearAnimation(dt)
    
    -- Handle key repeat
    for key, time in pairs(self.keyRepeat) do
        if self.keys[key] then
            self.keyRepeat[key] = time + dt
            if time > 0.3 and time % 0.05 < dt then -- Initial delay then repeat
                if key == KEY_A or key == KEY_LEFT then
                    self:MovePiece(-1, 0)
                elseif key == KEY_D or key == KEY_RIGHT then
                    self:MovePiece(1, 0)
                elseif key == KEY_S or key == KEY_DOWN then
                    self:SoftDrop()
                end
            end
        end
    end
end

function PANEL:UpdateGame(dt)
    -- Update fall timer
    self.fallTimer = self.fallTimer + dt
    
    if self.fallTimer >= self.fallTime then
        self.fallTimer = 0
        
        if self:IsValidPosition(self.currentPiece, self.currentX, self.currentY + 1, self.currentRotation) then
            self.currentY = self.currentY + 1
            self.lockDelay = 0
        else
            -- Start lock delay
            self.lockDelay = self.lockDelay + self.fallTime
            if self.lockDelay >= self.lockDelayMax then
                self:LockPiece()
            end
        end
    end
end

function PANEL:MovePiece(dx, dy)
    if self:IsValidPosition(self.currentPiece, self.currentX + dx, self.currentY + dy, self.currentRotation) then
        self.currentX = self.currentX + dx
        self.currentY = self.currentY + dy
        
        if dy > 0 then
            self.lockDelay = 0 -- Reset lock delay on successful move down
        end
        
        return true
    end
    return false
end

function PANEL:RotatePiece()
    local newRotation = (self.currentRotation % 4) + 1
    
    -- Try basic rotation
    if self:IsValidPosition(self.currentPiece, self.currentX, self.currentY, newRotation) then
        self.currentRotation = newRotation
        self.lockDelay = 0
        return
    end
    
    -- Try wall kicks
    local kicks = {{-1,0}, {1,0}, {0,-1}, {-1,-1}, {1,-1}}
    for _, kick in ipairs(kicks) do
        if self:IsValidPosition(self.currentPiece, self.currentX + kick[1], self.currentY + kick[2], newRotation) then
            self.currentX = self.currentX + kick[1]
            self.currentY = self.currentY + kick[2]
            self.currentRotation = newRotation
            self.lockDelay = 0
            return
        end
    end
end

function PANEL:SoftDrop()
    if self:MovePiece(0, 1) then
        self.score = self.score + 1
    end
end

function PANEL:HardDrop()
    local dropDistance = 0
    while self:IsValidPosition(self.currentPiece, self.currentX, self.currentY + 1, self.currentRotation) do
        self.currentY = self.currentY + 1
        dropDistance = dropDistance + 1
    end
    
    self.score = self.score + dropDistance * 2
    self:LockPiece()
end

function PANEL:HoldPiece()
    if not self.canHold then return end
    
    if self.holdPiece == nil then
        self.holdPiece = self.currentPiece
        self:SpawnNewPiece()
    else
        local temp = self.holdPiece
        self.holdPiece = self.currentPiece
        self.currentPiece = temp
        self.currentX = math.floor(TETRIS_CONFIG.BOARD_WIDTH / 2) - 1
        self.currentY = 1
        self.currentRotation = 1
    end
    
    self.canHold = false
end

function PANEL:LockPiece()
    -- Place piece on board
    local piece = PIECES[self.currentPiece][self.currentRotation]
    for py = 1, #piece do
        for px = 1, #piece[py] do
            if piece[py][px] ~= 0 then
                local boardX = self.currentX + px
                local boardY = self.currentY + py - 1
                if boardY >= 1 and boardY <= TETRIS_CONFIG.BOARD_HEIGHT and 
                   boardX >= 1 and boardX <= TETRIS_CONFIG.BOARD_WIDTH then
                    self.board[boardY][boardX] = piece[py][px]
                end
            end
        end
    end
    
    -- Create lock particles
    self:CreateLockParticles()
    
    -- Check for line clears
    local clearedLines = self:CheckLineClears()
    if #clearedLines > 0 then
        self:ClearLines(clearedLines)
    else
        self:SpawnNewPiece()
    end
end

function PANEL:CheckLineClears()
    local clearedLines = {}
    
    for y = 1, TETRIS_CONFIG.BOARD_HEIGHT do
        local fullLine = true
        for x = 1, TETRIS_CONFIG.BOARD_WIDTH do
            if self.board[y][x] == 0 then
                fullLine = false
                break
            end
        end
        
        if fullLine then
            table.insert(clearedLines, y)
        end
    end
    
    return clearedLines
end

function PANEL:ClearLines(clearedLines)
    -- Start line clear animation
    for _, line in ipairs(clearedLines) do
        self.linesClearingAnim[line] = {
            time = 0,
            maxTime = 0.5
        }
        
        -- Create line clear particles
        for x = 1, TETRIS_CONFIG.BOARD_WIDTH do
            self:CreateParticles(x * TETRIS_CONFIG.CELL_SIZE, line * TETRIS_CONFIG.CELL_SIZE, 8)
        end
    end
    
    -- Calculate score
    local lineCount = #clearedLines
    local baseScore = {[1] = 100, [2] = 300, [3] = 500, [4] = 800}
    self.score = self.score + (baseScore[lineCount] or 0) * self.level
    
    -- Update lines and level
    self.lines = self.lines + lineCount
    local newLevel = math.floor(self.lines / TETRIS_CONFIG.LINES_PER_LEVEL) + 1
    if newLevel > self.level then
        self.level = newLevel
        self.fallTime = math.max(TETRIS_CONFIG.MIN_FALL_TIME, 
            TETRIS_CONFIG.INITIAL_FALL_TIME - (self.level - 1) * TETRIS_CONFIG.SPEED_INCREASE)
        self.levelUpAnim = 1
        self:CreateParticles(400, 300, 20)
    end
    
    self:AddScreenShake(5)
    
    -- Delay before actually removing lines
    timer.Simple(0.3, function()
        if IsValid(self) then
            self:RemoveLines(clearedLines)
        end
    end)
end

function PANEL:RemoveLines(clearedLines)
    -- Remove cleared lines from board
    for i = #clearedLines, 1, -1 do
        local line = clearedLines[i]
        table.remove(self.board, line)
        
        -- Add empty line at top
        local newLine = {}
        for x = 1, TETRIS_CONFIG.BOARD_WIDTH do
            newLine[x] = 0
        end
        table.insert(self.board, 1, newLine)
        
        -- Adjust other clearing animations
        for otherLine, anim in pairs(self.linesClearingAnim) do
            if otherLine < line then
                self.linesClearingAnim[otherLine + 1] = anim
                self.linesClearingAnim[otherLine] = nil
            end
        end
    end
    
    self.linesClearingAnim = {}
    self:SpawnNewPiece()
end

function PANEL:IsValidPosition(pieceType, x, y, rotation)
    if not pieceType or not PIECES[pieceType] or not PIECES[pieceType][rotation] then
        return false
    end
    
    local piece = PIECES[pieceType][rotation]
    
    for py = 1, #piece do
        for px = 1, #piece[py] do
            if piece[py][px] ~= 0 then
                local boardX = x + px
                local boardY = y + py - 1
                
                -- Check bounds
                if boardX < 1 or boardX > TETRIS_CONFIG.BOARD_WIDTH or 
                   boardY > TETRIS_CONFIG.BOARD_HEIGHT then
                    return false
                end
                
                -- Check collision with placed pieces
                if boardY >= 1 and self.board[boardY][boardX] ~= 0 then
                    return false
                end
            end
        end
    end
    
    return true
end

function PANEL:GetGhostPosition()
    local ghostY = self.currentY
    while self:IsValidPosition(self.currentPiece, self.currentX, ghostY + 1, self.currentRotation) do
        ghostY = ghostY + 1
    end
    return ghostY
end

function PANEL:GameOver()
    self.gameState = "gameover"
    self:SaveHighScore()
    
    -- Award coins based on score
    local coinsEarned = math.floor(self.score / 1000) + self.lines
    if coinsEarned > 0 and net then
        net.Start("ARCADE_CoinReward")
        net.WriteUInt(coinsEarned, 16)
        net.WriteString("Tetris Game - Score: " .. self.score .. ", Lines: " .. self.lines)
        net.SendToServer()
    end
end

function PANEL:CreateParticles(x, y, count)
    for i = 1, count do
        table.insert(self.particles, {
            x = x,
            y = y,
            vx = math.random(-150, 150),
            vy = math.random(-150, 150),
            life = 1,
            maxLife = 1,
            size = math.random(2, 8),
            color = TETRIS_CONFIG.PIECE_COLORS[math.random(1, 7)]
        })
    end
end

function PANEL:CreateLockParticles()
    local piece = PIECES[self.currentPiece][self.currentRotation]
    for py = 1, #piece do
        for px = 1, #piece[py] do
            if piece[py][px] ~= 0 then
                local worldX = (self.currentX + px - 1) * TETRIS_CONFIG.CELL_SIZE
                local worldY = (self.currentY + py - 2) * TETRIS_CONFIG.CELL_SIZE
                self:CreateParticles(worldX, worldY, 3)
            end
        end
    end
end

function PANEL:UpdateParticles(dt)
    for i = #self.particles, 1, -1 do
        local p = self.particles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.vy = p.vy + 300 * dt -- Gravity
        p.life = p.life - dt * 2
        
        if p.life <= 0 then
            table.remove(self.particles, i)
        end
    end
end

function PANEL:UpdateLineClearAnimation(dt)
    for line, anim in pairs(self.linesClearingAnim) do
        anim.time = anim.time + dt
        if anim.time >= anim.maxTime then
            self.linesClearingAnim[line] = nil
        end
    end
end

function PANEL:ClearParticles()
    self.particles = {}
end

function PANEL:AddScreenShake(intensity)
    self.screenShake = math.max(self.screenShake, intensity)
end

function PANEL:DrawBlock(x, y, size, pieceType, alpha)
    alpha = alpha or 255
    local color = TETRIS_CONFIG.PIECE_COLORS[pieceType]
    
    -- Main block
    draw.RoundedBox(4, x + 1, y + 1, size - 2, size - 2, Color(color.r, color.g, color.b, alpha))
    
    -- Highlight
    draw.RoundedBox(2, x + 2, y + 2, size - 8, size - 8, Color(255, 255, 255, alpha * 0.3))
    
    -- Shadow
    surface.SetDrawColor(0, 0, 0, alpha * 0.5)
    surface.DrawRect(x + size - 3, y + 3, 3, size - 3)
    surface.DrawRect(x + 3, y + size - 3, size - 3, 3)
end

function PANEL:DrawPiece(startX, startY, pieceType, x, y, rotation, isGhost)
    if not pieceType or not PIECES[pieceType] or not PIECES[pieceType][rotation] then
        return
    end
    
    local piece = PIECES[pieceType][rotation]
    local alpha = isGhost and 80 or 255
    
    for py = 1, #piece do
        for px = 1, #piece[py] do
            if piece[py][px] ~= 0 then
                local blockX = startX + (x + px - 1) * TETRIS_CONFIG.CELL_SIZE
                local blockY = startY + (y + py - 2) * TETRIS_CONFIG.CELL_SIZE
                
                if isGhost then
                    surface.SetDrawColor(255, 255, 255, alpha)
                    surface.DrawOutlinedRect(blockX + 2, blockY + 2, TETRIS_CONFIG.CELL_SIZE - 4, TETRIS_CONFIG.CELL_SIZE - 4, 2)
                else
                    self:DrawBlock(blockX, blockY, TETRIS_CONFIG.CELL_SIZE, piece[py][px], alpha)
                end
            end
        end
    end
end

function PANEL:DrawUI(startX, startY, boardW, boardH, w, h)
    local uiX = startX + boardW + 30
    
    -- Score panel
    draw.RoundedBox(10, uiX, startY, 200, 120, TETRIS_CONFIG.COLORS.HOLD_BOX)
    draw.SimpleText("SCORE", "TetrisText", uiX + 100, startY + 15, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(string.Comma(self.score), "TetrisScore", uiX + 100, startY + 40, Color(255, 193, 7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    draw.SimpleText("LINES: " .. self.lines, "TetrisText", uiX + 100, startY + 70, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("LEVEL: " .. self.level, "TetrisText", uiX + 100, startY + 90, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- High score
    draw.RoundedBox(10, uiX, startY + 140, 200, 60, TETRIS_CONFIG.COLORS.HOLD_BOX)
    draw.SimpleText("HIGH SCORE", "TetrisText", uiX + 100, startY + 155, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(string.Comma(self.highScore), "TetrisScore", uiX + 100, startY + 175, Color(100, 255, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Hold piece
    draw.RoundedBox(10, uiX, startY + 220, 200, 100, TETRIS_CONFIG.COLORS.HOLD_BOX)
    draw.SimpleText("HOLD (C)", "TetrisText", uiX + 100, startY + 235, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    if self.holdPiece then
        self:DrawPiece(uiX + 50, startY + 270, self.holdPiece, 0, 0, 1, false)
    end
    
    -- Next pieces
    draw.RoundedBox(10, uiX, startY + 340, 200, 200, TETRIS_CONFIG.COLORS.NEXT_BOX)
    draw.SimpleText("NEXT", "TetrisText", uiX + 100, startY + 355, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    for i = 1, math.min(3, #self.nextPieces) do
        local nextY = startY + 370 + (i - 1) * 50
        self:DrawPiece(uiX + 50, nextY, self.nextPieces[i], 0, 0, 1, false)
    end
    
    -- Controls
    local controlsY = startY + 560
    draw.SimpleText("CONTROLS:", "TetrisText", uiX, controlsY, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("A/D or ←/→ - Move", "TetrisSmall", uiX, controlsY + 20, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("W or ↑ - Rotate", "TetrisSmall", uiX, controlsY + 35, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("S or ↓ - Soft Drop", "TetrisSmall", uiX, controlsY + 50, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("SPACE - Hard Drop", "TetrisSmall", uiX, controlsY + 65, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("C - Hold Piece", "TetrisSmall", uiX, controlsY + 80, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("P - Pause", "TetrisSmall", uiX, controlsY + 95, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    
    -- Level up animation
    if self.levelUpAnim > 0 then
        local alpha = self.levelUpAnim * 255
        draw.SimpleText("LEVEL UP!", "TetrisHuge", w/2, h/2 - 50, Color(255, 193, 7, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:DrawMenu(startX, startY, boardW, boardH)
    local centerX = startX + boardW/2
    local centerY = startY + boardH/2
    
    -- Semi-transparent overlay
    draw.RoundedBox(8, startX, startY, boardW, boardH, Color(0, 0, 0, 180))
    
    -- Animated title
    local titleY = centerY - 100 + math.sin(self.pulseTime * 2) * 5
    draw.SimpleText("TETRIS", "TetrisHuge", centerX, titleY, Color(100, 200, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Subtitle with glow effect
    for i = 1, 3 do
        draw.SimpleText("Classic Block Puzzle", "TetrisText", centerX, titleY + 60, Color(255, 255, 255, 100/i), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    -- Start instruction
    local startAlpha = math.abs(math.sin(self.pulseTime * 3)) * 255
    draw.SimpleText("Press SPACE or ENTER to Start", "TetrisScore", centerX, centerY + 50, Color(255, 193, 7, startAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- High score display
    if self.highScore > 0 then
        draw.SimpleText("High Score: " .. string.Comma(self.highScore), "TetrisText", centerX, centerY + 100, Color(100, 255, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    -- Instructions
    draw.SimpleText("Use WASD or Arrow Keys to play", "TetrisSmall", centerX, centerY + 130, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("SPACE for hard drop, C to hold pieces", "TetrisSmall", centerX, centerY + 145, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:DrawPaused(startX, startY, boardW, boardH)
    local centerX = startX + boardW/2
    local centerY = startY + boardH/2
    
    -- Semi-transparent overlay
    draw.RoundedBox(8, startX, startY, boardW, boardH, Color(0, 0, 0, 200))
    
    -- Paused text with pulse effect
    local alpha = math.abs(math.sin(self.pulseTime * 4)) * 255 + 100
    draw.SimpleText("PAUSED", "TetrisHuge", centerX, centerY - 30, Color(255, 193, 7, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("Press P to Resume", "TetrisText", centerX, centerY + 30, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function PANEL:DrawGameOver(startX, startY, boardW, boardH)
    local centerX = startX + boardW/2
    local centerY = startY + boardH/2
    
    -- Animated overlay
    local overlayAlpha = self.gameOverAnim * 220
    draw.RoundedBox(8, startX, startY, boardW, boardH, Color(0, 0, 0, overlayAlpha))
    
    if self.gameOverAnim > 0.5 then
        -- Game Over text with shake effect
        local shakeX = math.random(-2, 2)
        local shakeY = math.random(-2, 2)
        
        draw.SimpleText("GAME OVER", "TetrisHuge", centerX + shakeX, centerY - 60 + shakeY, TETRIS_CONFIG.COLORS.GAME_OVER, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        
        -- Final score
        draw.SimpleText("Final Score: " .. string.Comma(self.score), "TetrisScore", centerX, centerY - 10, Color(255, 193, 7), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Lines Cleared: " .. self.lines, "TetrisText", centerX, centerY + 15, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Level Reached: " .. self.level, "TetrisText", centerX, centerY + 35, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        
        -- New high score
        if self.score >= self.highScore and self.score > 0 then
            local glowAlpha = math.abs(math.sin(self.pulseTime * 5)) * 255
            draw.SimpleText("NEW HIGH SCORE!", "TetrisScore", centerX, centerY + 65, Color(100, 255, 100, glowAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        
        -- Restart instruction
        local restartAlpha = math.abs(math.sin(self.pulseTime * 3)) * 255
        draw.SimpleText("Press SPACE to Play Again", "TetrisText", centerX, centerY + 100, Color(255, 255, 255, restartAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Press ESC to Exit", "TetrisSmall", centerX, centerY + 125, Color(180, 180, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

function PANEL:Paint(w, h)
    -- Background
    Derma_DrawBackgroundBlur(self, self.m_fCreateTime)
    
    -- Animated background
    for i = 0, h, 15 do
        local alpha = math.abs(math.sin((i/h + CurTime()) * 3)) * 30 + 20
        surface.SetDrawColor(0, 5, 15, alpha)
        surface.DrawRect(0, i, w, 15)
    end
    
    -- Main border
    draw.RoundedBox(15, 0, 0, w, h, Color(15, 20, 30, 240))
    draw.RoundedBox(15, 5, 5, w-10, h-10, Color(0, 0, 0, 120))
    
    -- Glowing border
    local glowAlpha = math.abs(math.sin(self.pulseTime * 2)) * 100 + 50
    for i = 1, 3 do
        draw.RoundedBox(15, -i, -i, w + i*2, h + i*2, Color(100, 200, 255, glowAlpha/i))
    end
    
    -- Title bar
    draw.RoundedBoxEx(15, 10, 10, w-20, 70, Color(100, 200, 255, 150), true, true, false, false)
    draw.SimpleText("TETRIS", "TetrisTitle", w/2, 45, TETRIS_CONFIG.COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Close button
    local closeX, closeY = w - 60, 25
    draw.RoundedBox(15, closeX, closeY, 35, 35, Color(255, 69, 58, 200))
    draw.SimpleText("×", "TetrisTitle", closeX + 17, closeY + 17, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    
    -- Game area
    local gameX = 100
    local gameY = 100
    
    -- Apply screen shake
    if self.screenShake > 0 then
        gameX = gameX + math.random(-self.screenShake, self.screenShake)
        gameY = gameY + math.random(-self.screenShake, self.screenShake)
    end
    
    self:DrawGame(gameX, gameY, w, h)
end

function PANEL:DrawGame(startX, startY, w, h)
    local boardW = TETRIS_CONFIG.BOARD_WIDTH * TETRIS_CONFIG.CELL_SIZE
    local boardH = TETRIS_CONFIG.BOARD_HEIGHT * TETRIS_CONFIG.CELL_SIZE
    
    -- Game board background
    draw.RoundedBox(8, startX - 5, startY - 5, boardW + 10, boardH + 10, TETRIS_CONFIG.COLORS.BORDER)
    draw.RoundedBox(8, startX, startY, boardW, boardH, TETRIS_CONFIG.COLORS.BACKGROUND)
    
    -- Draw grid
    surface.SetDrawColor(TETRIS_CONFIG.COLORS.GRID.r, TETRIS_CONFIG.COLORS.GRID.g, TETRIS_CONFIG.COLORS.GRID.b, TETRIS_CONFIG.COLORS.GRID.a)
    for x = 0, TETRIS_CONFIG.BOARD_WIDTH do
        surface.DrawRect(startX + x * TETRIS_CONFIG.CELL_SIZE, startY, 1, boardH)
    end
    for y = 0, TETRIS_CONFIG.BOARD_HEIGHT do
        surface.DrawRect(startX, startY + y * TETRIS_CONFIG.CELL_SIZE, boardW, 1)
    end
    
    if self.gameState == "playing" or self.gameState == "paused" or self.gameState == "gameover" then
        -- Draw placed pieces
        for y = 1, TETRIS_CONFIG.BOARD_HEIGHT do
            for x = 1, TETRIS_CONFIG.BOARD_WIDTH do
                if self.board[y][x] ~= 0 then
                    local isClearing = self.linesClearingAnim[y] ~= nil
                    local alpha = 255
                    
                    if isClearing then
                        local anim = self.linesClearingAnim[y]
                        alpha = 255 * (1 - anim.time / anim.maxTime)
                    end
                    
                    self:DrawBlock(startX + (x-1) * TETRIS_CONFIG.CELL_SIZE, 
                                 startY + (y-1) * TETRIS_CONFIG.CELL_SIZE, 
                                 TETRIS_CONFIG.CELL_SIZE, self.board[y][x], alpha)
                end
            end
        end
        
        -- Draw ghost piece
        if self.currentPiece and self.gameState == "playing" then
            local ghostY = self:GetGhostPosition()
            if ghostY ~= self.currentY then
                self:DrawPiece(startX, startY, self.currentPiece, self.currentX, ghostY, self.currentRotation, true)
            end
        end
        
        -- Draw current piece
        if self.currentPiece then
            self:DrawPiece(startX, startY, self.currentPiece, self.currentX, self.currentY, self.currentRotation, false)
        end
        
        -- Draw particles
        for _, p in ipairs(self.particles) do
            local alpha = (p.life / p.maxLife) * 255
            local color = Color(p.color.r, p.color.g, p.color.b, alpha)
            draw.RoundedBox(p.size/2, startX + p.x - p.size/2, startY + p.y - p.size/2, p.size, p.size, color)
        end
    end
    
    -- Draw UI panels
    self:DrawUI(startX, startY, boardW, boardH, w, h)
    
    -- Game state overlays
    if self.gameState == "menu" then
        self:DrawMenu(startX, startY, boardW, boardH)
    elseif self.gameState == "paused" then
        self:DrawPaused(startX, startY, boardW, boardH)
    elseif self.gameState == "gameover" then
        self:DrawGameOver(startX, startY, boardW, boardH)
    end
end

function PANEL:OnMousePressed(mouseCode)
    if mouseCode == MOUSE_LEFT then
        local w, h = self:GetSize()
        local closeX, closeY = w - 60, 25
        local x, y = self:CursorPos()
        
        if x >= closeX and x <= closeX + 35 and y >= closeY and y <= closeY + 35 then
            self:Close()
        end
    end
end

vgui.Register("TetrisGame", PANEL, "DFrame")

-- Register the game with the arcade system
ARCADE.Games.Tetris.Name = "Tetris"
ARCADE.Games.Tetris.Description = "Classic falling blocks puzzle game"
ARCADE.Games.Tetris.Icon = "🧩"
ARCADE.Games.Tetris.Cost = 15
ARCADE.Games.Tetris.Category = "Puzzle"

function ARCADE.Games.Tetris.Launch()
    local frame = vgui.Create("TetrisGame")
    return frame
end

-- Add to games list
if not ARCADE.GamesList then
    ARCADE.GamesList = {}
end