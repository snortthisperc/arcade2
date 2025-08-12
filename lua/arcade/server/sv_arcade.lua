-- Server-side arcade management
util.AddNetworkString("ARCADE_OpenUI")
util.AddNetworkString("ARCADE_BuyCoins")
util.AddNetworkString("ARCADE_PlayGame")
util.AddNetworkString("ARCADE_UpdateCoins")

resource.AddFile("materials/arcade/ui/icons/coin.png")
resource.AddFile("materials/arcade/ui/icons/games.png")
resource.AddFile("materials/arcade/ui/icons/stats.png")
resource.AddFile("materials/arcade/ui/icons/settings.png")
resource.AddFile("materials/arcade/ui/shop/small_pack.png")
resource.AddFile("materials/arcade/ui/shop/medium_pack.png")
resource.AddFile("materials/arcade/ui/shop/large_pack.png")

-- Load player data
function ARCADE:LoadPlayerData(ply)
    local steamid = ply:SteamID64()
    -- Here you would load from database
    -- For now, we'll use default values
    self.Players[steamid] = {
        coins = self.Config.StartingCoins,
        gamesPlayed = {},
        highScores = {},
        totalSpent = 0
    }
end

-- Save player data
function ARCADE:SavePlayerData(ply)
    local steamid = ply:SteamID64()
    local data = self.Players[steamid]
    if not data then return end
    
    -- Here you would save to database
    -- For now, we'll just print
    print("[Arcade] Saving data for " .. ply:Name())
end

-- Player connected
hook.Add("PlayerInitialSpawn", "ARCADE_PlayerSpawn", function(ply)
    timer.Simple(1, function()
        if IsValid(ply) then
            ARCADE:LoadPlayerData(ply)
        end
    end)
end)

-- Player disconnected
hook.Add("PlayerDisconnected", "ARCADE_PlayerDisconnect", function(ply)
    ARCADE:SavePlayerData(ply)
end)

-- Buy coins network handler
net.Receive("ARCADE_BuyCoins", function(len, ply)
    local coins = net.ReadInt(32)
    local cost = coins * ARCADE.Config.CoinCost
    
    if not ply:canAfford(cost) then
        ply:ChatPrint("You don't have enough money!")
        return
    end
    
    ply:addMoney(-cost)
    
    local data = ARCADE:GetPlayerData(ply)
    data.coins = data.coins + coins
    
    ply:ChatPrint("Purchased " .. coins .. " coins for $" .. cost)
    
    -- Update client
    net.Start("ARCADE_UpdateCoins")
    net.WriteInt(data.coins, 32)
    net.Send(ply)
end)

-- Play game network handler
net.Receive("ARCADE_PlayGame", function(len, ply)
    local gameID = net.ReadString()
    local game = ARCADE:GetGameByID(gameID)
    
    if not game or not game.enabled then
        return
    end
    
    local data = ARCADE:GetPlayerData(ply)
    if data.coins < game.cost then
        ply:ChatPrint("Not enough coins!")
        return
    end
    
    data.coins = data.coins - game.cost
    data.totalSpent = data.totalSpent + game.cost
    
    ply:ChatPrint("Started playing " .. game.name .. " (-" .. game.cost .. " coins)")
    
    -- Update client
    net.Start("ARCADE_UpdateCoins")
    net.WriteInt(data.coins, 32)
    net.Send(ply)
end)
