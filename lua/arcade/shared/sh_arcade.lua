-- Shared arcade functions
ARCADE.Players = ARCADE.Players or {}

function ARCADE:GetPlayerData(ply)
    if not IsValid(ply) then return nil end
    
    local steamid = ply:SteamID64()
    if not self.Players[steamid] then
        self.Players[steamid] = {
            coins = self.Config.StartingCoins,
            gamesPlayed = {},
            highScores = {},
            totalSpent = 0
        }
    end
    
    return self.Players[steamid]
end

function ARCADE:GetGameByID(gameID)
    for _, game in ipairs(self.Config.Games) do
        if game.id == gameID then
            return game
        end
    end
    return nil
end

function ARCADE:IsGameEnabled(gameID)
    local game = self:GetGameByID(gameID)
    return game and game.enabled
end

