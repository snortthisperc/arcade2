-- Server-side game management
ARCADE = ARCADE or {}
ARCADE.Games = ARCADE.Games or {}

-- Game configuration (server-side validation)
ARCADE.Games.Config = {
    snake = {
        id = "snake",
        name = "Snake",
        cost = 5,
        enabled = true,
        maxReward = 50, -- Maximum coins that can be earned per game
        rewardRate = 0.1 -- 1 coin per 10 points
    },
    pong = {
        id = "pong",
        name = "Pong",
        cost = 5,
        enabled = true,
        maxReward = 50, -- Maximum coins that can be earned per game
        rewardRate = 0.1 -- 1 coin per 10 points
    },
    tetris = {
        id = "tetris",
        name = "Tetris",
        cost = 5,
        enabled = true,
        maxReward = 50, -- Maximum coins that can be earned per game
        rewardRate = 0.1 -- 1 coin per 10 points
    },
    -- Add more games here as you create them
}

-- Network strings
util.AddNetworkString("ARCADE_PlayGame")
util.AddNetworkString("ARCADE_GameResult")
util.AddNetworkString("ARCADE_CoinReward")

-- Validate game exists and is enabled
function ARCADE.Games:IsValidGame(gameID)
    local game = self.Config[gameID]
    return game and game.enabled
end

function ARCADE.Games:GetGameCost(gameID)
    local game = self.Config[gameID]
    return game and game.cost or 0
end

function ARCADE.Games:CalculateReward(gameID, score)
    local game = self.Config[gameID]
    if not game then return 0 end
    
    local reward = math.floor(score * game.rewardRate)
    return math.min(reward, game.maxReward)
end

-- Handle game start requests
net.Receive("ARCADE_PlayGame", function(len, ply)
    local gameID = net.ReadString()
    
    if not IsValid(ply) then return end
    
    -- Validate game
    if not ARCADE.Games:IsValidGame(gameID) then
        ply:ChatPrint("[ARCADE] This game is not available!")
        return
    end
    
    -- Get game cost
    local cost = ARCADE.Games:GetGameCost(gameID)
    
    -- Check if player has enough coins
    if not ARCADE.Coins:CanAfford(ply, cost) then
        ply:ChatPrint("[ARCADE] Not enough coins! You need " .. cost .. " coins to play " .. ARCADE.Games.Config[gameID].name)
        return
    end
    
    -- Deduct coins
    if ARCADE.Coins:RemoveCoins(ply, cost, "Started game: " .. ARCADE.Games.Config[gameID].name) then
        ply:ChatPrint("[ARCADE] Game started! " .. cost .. " coins deducted.")
        
        -- Log game start
        print(string.format("[ARCADE] %s started playing %s (Cost: %d coins)", 
            ply:Name(), ARCADE.Games.Config[gameID].name, cost))
    else
        ply:ChatPrint("[ARCADE] Failed to start game. Please try again.")
    end
end)

-- Handle coin rewards from games
net.Receive("ARCADE_CoinReward", function(len, ply)
    local coins = net.ReadUInt(16)
    local reason = net.ReadString()
    
    if not IsValid(ply) then return end
    
    -- Extract game ID and score from reason for validation
    local gameID = string.match(reason, "(%w+) Game")
    if gameID then
        gameID = string.lower(gameID)
        local score = tonumber(string.match(reason, "Score: (%d+)")) or 0
        
        -- Validate reward amount
        local expectedReward = ARCADE.Games:CalculateReward(gameID, score)
        coins = math.min(coins, expectedReward) -- Prevent cheating
    end
    
    -- Cap maximum reward per game session
    coins = math.min(coins, 100)
    
    if coins > 0 then
        ARCADE.Coins:AddCoins(ply, coins, reason)
        ply:ChatPrint("[ARCADE] You earned " .. coins .. " coins! " .. reason)
        
        -- Log reward
        print(string.format("[ARCADE] %s earned %d coins: %s", ply:Name(), coins, reason))
    end
end)

-- Admin commands for game management
concommand.Add("arcade_game_enable", function(ply, cmd, args)
    if not ply:IsAdmin() then return end
    
    local gameID = args[1]
    if not gameID or not ARCADE.Games.Config[gameID] then
        ply:ChatPrint("Usage: arcade_game_enable <game_id>")
        ply:ChatPrint("Available games: " .. table.concat(table.GetKeys(ARCADE.Games.Config), ", "))
        return
    end
    
    ARCADE.Games.Config[gameID].enabled = true
    ply:ChatPrint("Game '" .. gameID .. "' enabled!")
end)

concommand.Add("arcade_game_disable", function(ply, cmd, args)
    if not ply:IsAdmin() then return end
    
    local gameID = args[1]
    if not gameID or not ARCADE.Games.Config[gameID] then
        ply:ChatPrint("Usage: arcade_game_disable <game_id>")
        return
    end
    
    ARCADE.Games.Config[gameID].enabled = false
    ply:ChatPrint("Game '" .. gameID .. "' disabled!")
end)

concommand.Add("arcade_game_setcost", function(ply, cmd, args)
    if not ply:IsAdmin() then return end
    
    local gameID = args[1]
    local cost = tonumber(args[2])
    
    if not gameID or not cost or not ARCADE.Games.Config[gameID] then
        ply:ChatPrint("Usage: arcade_game_setcost <game_id> <cost>")
        return
    end
    
    ARCADE.Games.Config[gameID].cost = math.max(0, cost)
    ply:ChatPrint("Game '" .. gameID .. "' cost set to " .. cost .. " coins!")
end)

concommand.Add("arcade_games_list", function(ply, cmd, args)
    if not ply:IsAdmin() then return end
    
    ply:ChatPrint("=== ARCADE GAMES ===")
    for gameID, game in pairs(ARCADE.Games.Config) do
        local status = game.enabled and "ENABLED" or "DISABLED"
        ply:ChatPrint(string.format("%s: %s (Cost: %d) [%s]", 
            gameID, game.name, game.cost, status))
    end
end)

-- Player statistics tracking (optional)
ARCADE.Games.PlayerStats = ARCADE.Games.PlayerStats or {}

function ARCADE.Games:TrackGamePlay(ply, gameID, score)
    if not IsValid(ply) then return end
    
    local steamid = ply:SteamID64()
    if not self.PlayerStats[steamid] then
        self.PlayerStats[steamid] = {}
    end
    
    if not self.PlayerStats[steamid][gameID] then
        self.PlayerStats[steamid][gameID] = {
            gamesPlayed = 0,
            totalScore = 0,
            bestScore = 0
        }
    end
    
    local stats = self.PlayerStats[steamid][gameID]
    stats.gamesPlayed = stats.gamesPlayed + 1
    stats.totalScore = stats.totalScore + score
    stats.bestScore = math.max(stats.bestScore, score)
end

-- Hook into coin rewards to track stats
hook.Add("ARCADE_CoinReward", "ARCADE_TrackStats", function(ply, coins, reason)
    local gameID = string.match(reason, "(%w+) Game")
    if gameID then
        gameID = string.lower(gameID)
        local score = tonumber(string.match(reason, "Score: (%d+)")) or 0
        ARCADE.Games:TrackGamePlay(ply, gameID, score)
    end
end)

-- Initialize
hook.Add("Initialize", "ARCADE_GamesInit", function()
    print("[ARCADE] Game management system initialized!")
    print("[ARCADE] Available games:")
    for gameID, game in pairs(ARCADE.Games.Config) do
        local status = game.enabled and "ENABLED" or "DISABLED"
        print(string.format("  - %s: %s (Cost: %d coins) [%s]", 
            gameID, game.name, game.cost, status))
    end
end)

print("[ARCADE] Server games system loaded!")
