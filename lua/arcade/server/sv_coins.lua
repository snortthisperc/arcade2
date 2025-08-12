-- Initialize ARCADE table
ARCADE = ARCADE or {}
ARCADE.Coins = ARCADE.Coins or {}

-- Database/storage system
ARCADE.Coins.PlayerData = ARCADE.Coins.PlayerData or {}

-- Configuration
ARCADE.Coins.Config = {
    StartingCoins = 100,
    SaveInterval = 300, -- Save every 5 minutes
    DatabaseFile = "arcade_coins.txt"
}

-- Utility functions
util.AddNetworkString("ARCADE_UpdateCoins")
util.AddNetworkString("ARCADE_RequestCoins")
util.AddNetworkString("ARCADE_CoinTransaction")
util.AddNetworkString("ARCADE_PlayGame")

util.AddNetworkString("ARCADE_CoinReward")

-- Player data management
function ARCADE.Coins:GetPlayerData(ply)
    if not IsValid(ply) then return nil end
    
    local steamid = ply:SteamID64()
    if not self.PlayerData[steamid] then
        self.PlayerData[steamid] = {
            coins = self.Config.StartingCoins,
            totalEarned = 0,
            totalSpent = 0,
            lastSeen = os.time()
        }
    end
    
    return self.PlayerData[steamid]
end

function ARCADE.Coins:GetCoins(ply)
    local data = self:GetPlayerData(ply)
    return data and data.coins or 0
end

function ARCADE.Coins:SetCoins(ply, amount)
    if not IsValid(ply) or not isnumber(amount) then return false end
    
    local data = self:GetPlayerData(ply)
    if not data then return false end
    
    data.coins = math.max(0, math.floor(amount))
    self:SyncToClient(ply)
    return true
end

function ARCADE.Coins:AddCoins(ply, amount, reason)
    if not IsValid(ply) or not isnumber(amount) then return false end
    
    local data = self:GetPlayerData(ply)
    if not data then return false end
    
    amount = math.floor(amount)
    data.coins = data.coins + amount
    
    if amount > 0 then
        data.totalEarned = data.totalEarned + amount
    end
    
    self:SyncToClient(ply)
    
    -- Log transaction
    print(string.format("[ARCADE] %s gained %d coins (%s). New balance: %d", 
        ply:Name(), amount, reason or "Unknown", data.coins))
    
    return true
end

function ARCADE.Coins:RemoveCoins(ply, amount, reason)
    if not IsValid(ply) or not isnumber(amount) then return false end
    
    local data = self:GetPlayerData(ply)
    if not data then return false end
    
    amount = math.floor(amount)
    
    if data.coins < amount then
        return false -- Not enough coins
    end
    
    data.coins = data.coins - amount
    data.totalSpent = data.totalSpent + amount
    
    self:SyncToClient(ply)
    
    -- Log transaction
    print(string.format("[ARCADE] %s spent %d coins (%s). New balance: %d", 
        ply:Name(), amount, reason or "Unknown", data.coins))
    
    return true
end

function ARCADE.Coins:CanAfford(ply, amount)
    return self:GetCoins(ply) >= amount
end

-- Network functions
function ARCADE.Coins:SyncToClient(ply)
    if not IsValid(ply) then return end
    
    local data = self:GetPlayerData(ply)
    if not data then return end
    
    net.Start("ARCADE_UpdateCoins")
    net.WriteUInt(data.coins, 32)
    net.WriteUInt(data.totalEarned, 32)
    net.WriteUInt(data.totalSpent, 32)
    net.Send(ply)
end

-- Data persistence
function ARCADE.Coins:SaveData()
    local data = util.TableToJSON(self.PlayerData)
    if not data then
        print("[ARCADE] Failed to serialize coin data!")
        return false
    end
    
    file.Write(self.Config.DatabaseFile, data)
    print("[ARCADE] Coin data saved successfully!")
    return true
end

function ARCADE.Coins:LoadData()
    if not file.Exists(self.Config.DatabaseFile, "DATA") then
        print("[ARCADE] No coin data file found, starting fresh")
        return
    end
    
    local data = file.Read(self.Config.DatabaseFile, "DATA")
    if not data then
        print("[ARCADE] Failed to read coin data file!")
        return
    end
    
    local decoded = util.JSONToTable(data)
    if not decoded then
        print("[ARCADE] Failed to decode coin data!")
        return
    end
    
    self.PlayerData = decoded
    print("[ARCADE] Coin data loaded successfully!")
end

-- Player events
hook.Add("PlayerInitialSpawn", "ARCADE_CoinsPlayerSpawn", function(ply)
    timer.Simple(1, function()
        if IsValid(ply) then
            ARCADE.Coins:GetPlayerData(ply) -- Initialize data
            ARCADE.Coins:SyncToClient(ply)
        end
    end)
end)

hook.Add("PlayerDisconnected", "ARCADE_CoinsPlayerDisconnect", function(ply)
    local data = ARCADE.Coins:GetPlayerData(ply)
    if data then
        data.lastSeen = os.time()
    end
    ARCADE.Coins:SaveData()
end)

-- Network receivers
net.Receive("ARCADE_RequestCoins", function(len, ply)
    ARCADE.Coins:SyncToClient(ply)
end)

net.Receive("ARCADE_CoinReward", function(len, ply)
    local coins = net.ReadUInt(16)
    local reason = net.ReadString()
    
    ARCADE.Coins:AddCoins(ply, coins, reason)
    ply:ChatPrint("You earned " .. coins .. " coins! " .. reason)
end)

net.Receive("ARCADE_PlayGame", function(len, ply)
    local gameID = net.ReadString()
    
    -- Get game info (you'll need to implement this based on your game config)
    local gameCost = 10 -- Default cost, replace with actual game cost lookup
    
    if ARCADE.Coins:CanAfford(ply, gameCost) then
        if ARCADE.Coins:RemoveCoins(ply, gameCost, "Played game: " .. gameID) then
            ply:ChatPrint("Game started! Cost: " .. gameCost .. " coins")
            -- Here you would start the actual game
        else
            ply:ChatPrint("Failed to deduct coins!")
        end
    else
        ply:ChatPrint("Not enough coins! You need " .. gameCost .. " coins.")
    end
end)

-- Auto-save timer
timer.Create("ARCADE_CoinsSave", ARCADE.Coins.Config.SaveInterval, 0, function()
    ARCADE.Coins:SaveData()
end)

-- Console commands for admins
concommand.Add("arcade_coins_give", function(ply, cmd, args)
    if not ply:IsAdmin() then return end
    
    local target = args[1]
    local amount = tonumber(args[2])
    
    if not target or not amount then
        ply:ChatPrint("Usage: arcade_coins_give <player> <amount>")
        return
    end
    
    local targetPly = nil
    for _, p in ipairs(player.GetAll()) do
        if string.find(string.lower(p:Name()), string.lower(target)) then
            targetPly = p
            break
        end
    end
    
    if not targetPly then
        ply:ChatPrint("Player not found!")
        return
    end
    
    ARCADE.Coins:AddCoins(targetPly, amount, "Admin gave")
    ply:ChatPrint(string.format("Gave %d coins to %s", amount, targetPly:Name()))
end)

concommand.Add("arcade_coins_set", function(ply, cmd, args)
    if not ply:IsAdmin() then return end
    
    local target = args[1]
    local amount = tonumber(args[2])
    
    if not target or not amount then
        ply:ChatPrint("Usage: arcade_coins_set <player> <amount>")
        return
    end
    
    local targetPly = nil
    for _, p in ipairs(player.GetAll()) do
        if string.find(string.lower(p:Name()), string.lower(target)) then
            targetPly = p
            break
        end
    end
    
    if not targetPly then
        ply:ChatPrint("Player not found!")
        return
    end
    
    ARCADE.Coins:SetCoins(targetPly, amount)
    ply:ChatPrint(string.format("Set %s's coins to %d", targetPly:Name(), amount))
end)

-- Initialize on server start
hook.Add("Initialize", "ARCADE_CoinsInit", function()
    ARCADE.Coins:LoadData()
    print("[ARCADE] Coin system initialized!")
end)

-- Shutdown save
hook.Add("ShutDown", "ARCADE_CoinsSave", function()
    ARCADE.Coins:SaveData()
end)

print("[ARCADE] Server coin system loaded!")
