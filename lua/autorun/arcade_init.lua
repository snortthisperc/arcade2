-- Arcade System Initialization
ARCADE = ARCADE or {}
ARCADE.Version = "1.0.0"

-- Load shared configuration first
include("arcade/shared/sh_config.lua")

if SERVER then
    -- Add client files
    AddCSLuaFile("arcade/shared/sh_config.lua")
    AddCSLuaFile("arcade/shared/sh_arcade.lua")
    AddCSLuaFile("arcade/client/cl_arcade.lua")
    AddCSLuaFile("arcade/client/cl_ui.lua")
    AddCSLuaFile("arcade/client/cl_games.lua")
    
    -- Force download of materials
    resource.AddFile("materials/arcade/ui/icons/games.png")
    resource.AddFile("materials/arcade/ui/icons/shop.png")
    resource.AddFile("materials/arcade/ui/icons/stats.png")
    resource.AddFile("materials/arcade/ui/icons/settings.png")
    resource.AddFile("materials/arcade/ui/shop/small_pack.png")
    resource.AddFile("materials/arcade/ui/shop/medium_pack.png")
    resource.AddFile("materials/arcade/ui/shop/large_pack.png")
    resource.AddFile("materials/arcade/ui/shop/mega_pack.png")
    resource.AddFile("materials/arcade/games/test1.png")
    resource.AddFile("materials/arcade/games/test2.png")
    
    -- Network strings
    util.AddNetworkString("ARCADE_OpenUI")
    util.AddNetworkString("ARCADE_PlayGame")
    
    -- Load server files
    include("arcade/shared/sh_config.lua")
    include("arcade/shared/sh_arcade.lua")
    include("arcade/server/sv_arcade.lua")
    include("arcade/server/sv_coins.lua")
    include("arcade/server/sv_games.lua")
    
    print("[ARCADE] Server files loaded successfully!")
    
elseif CLIENT then
    -- Load client files
    include("arcade/shared/sh_config.lua")
    include("arcade/shared/sh_arcade.lua")
    include("arcade/client/cl_arcade.lua")
    include("arcade/client/cl_ui.lua")
    include("arcade/client/cl_games.lua")
    
    print("[ARCADE] Client files loaded successfully!")
end

print("[Arcade System] Loaded version " .. ARCADE.Version)
