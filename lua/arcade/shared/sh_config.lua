ARCADE.Config = ARCADE.Config or {}

-- General Settings
ARCADE.Config.CoinCost = 100 -- Cost in money to buy 1 coin
ARCADE.Config.StartingCoins = 0
ARCADE.Config.MaxCoins = 10000

-- UI Settings
ARCADE.Config.UI = {
    PrimaryColor = Color(41, 128, 185),
    SecondaryColor = Color(52, 73, 94),
    AccentColor = Color(231, 76, 60),
    TextColor = Color(255, 255, 255),
    BackgroundColor = Color(44, 62, 80, 200),
    
    -- Screen resolution
    ScreenWidth = 1200,
    ScreenHeight = 800,
}

-- Game Settings
ARCADE.Config.Games = {
    {
        id = "snake",
        name = "Snake",
        description = "Classic snake game",
        cost = 5,
        icon = "arcade/games/snake_icon.png",
        enabled = true
    },
    {
        id = "pong",
        name = "Pong",
        description = "Classic pong game",
        cost = 3,
        icon = "arcade/games/pong_icon.png",
        enabled = true
    },
    {
        id = "tetris",
        name = "Tetris",
        description = "Block puzzle game",
        cost = 8,
        icon = "arcade/games/tetris_icon.png",
        enabled = true
    }
}

-- Machine Settings
ARCADE.Config.Machine = {
    UseDistance = 100,
    Model = "models/props_lab/monitor01a.mdl"
}
