-- MakeANewFruit/config.lua
-- Central configuration. Theme, window, game paths and every tunable value.
-- Must return a plain table: no logic, no service calls.

-- ----------------------------------------------------------------------------
-- THEME — minimalist dark with a fruit-green accent (LyraHub style).
-- ----------------------------------------------------------------------------
local THEME = {
    bg        = Color3.fromRGB(10, 13, 10),
    bg2       = Color3.fromRGB(14, 18, 14),
    sidebar   = Color3.fromRGB(7, 10, 7),
    topbar    = Color3.fromRGB(12, 16, 12),
    panel     = Color3.fromRGB(18, 23, 18),
    panel2    = Color3.fromRGB(26, 33, 25),

    accent    = Color3.fromRGB(116, 219, 108),
    accent2   = Color3.fromRGB(170, 245, 152),
    glow      = Color3.fromRGB(150, 245, 130),

    text      = Color3.fromRGB(255, 255, 255),
    dim       = Color3.fromRGB(190, 202, 188),
    faint     = Color3.fromRGB(120, 134, 118),

    border    = Color3.fromRGB(40, 54, 38),
    divider   = Color3.fromRGB(40, 54, 38),

    success   = Color3.fromRGB(116, 219, 108),
    danger    = Color3.fromRGB(232, 96, 96),
    warn      = Color3.fromRGB(240, 190, 90),
}

return {
    Window = {
        Title = "MakeANewFruit",
        Subtitle = "Tween Farm",
        Size = Vector2.new(640, 420),
    },

    Build = "v1.0.0",

    Theme = THEME,

    ComponentDefaults = {
        CornerRadius = UDim.new(0, 8),
        PressScale = 0.97,
    },

    Keys = {
        HideUI = Enum.KeyCode.K,
    },

    -- ------------------------------------------------------------------------
    -- GAME PATHS (verified against the reconstructed Mix 2 Fruit script)
    -- ------------------------------------------------------------------------
    Paths = {
        Gardens = "Gardens",          -- workspace.Gardens.<garden>.OwnerBoard.PlayerName
        Plants = "Plants",            -- workspace.Plants.<garden name>.<plant>.Fruits
        GardenOwnerLabel = "PlayerName",
        FruitsFolder = "Fruits",
        SeedShopGui = { "SeedShop", "Panel", "Body", "List" },
        SeedAssets = { "Assets", "Seeds" },        -- ReplicatedStorage.Assets.Seeds
        SeedRemote = { "Remotes", "BuySeed" },     -- InvokeServer(seedName)
        SellRemote = { "Remotes", "SellFruits" },  -- InvokeServer("All", false, false)
        OpenShopRemote = { "Remotes", "OpenShop" }, -- OnClientEvent("Seeds")
        LoungeGui = { "Lounge", "Circle" },
        RipeAttribute = "RipeAt",     -- number, compared with workspace:GetServerTimeNow()
    },

    -- ------------------------------------------------------------------------
    -- FARM
    -- ------------------------------------------------------------------------
    Farm = {
        AutoFarm = false,
        AutoSell = true,
        RipeOnly = true,

        -- Auto farm moves with TweenService on the HumanoidRootPart.
        -- TweenSpeed is in studs per second (distance / speed = tween time).
        -- No BodyVelocity, no fly, no teleport.
        TweenSpeed = 45,
        MinTweenSpeed = 10,
        MaxTweenSpeed = 150,

        HarvestKey = Enum.KeyCode.E, -- key the game uses to pick a fruit
        HarvestTimeout = 0.25,       -- wait for the pick to show after one input
        ClickDelay = 0.08,           -- wait after arriving before harvesting
        HarvestDelay = 0.08,         -- wait after each harvest
        IdleWait = 1,                -- wait when no ripe fruit is found
        MaxFruitsPerCycle = 12,      -- safety cap per loop pass
        SellAfterCycle = true,       -- sell once the ripe list is empty
        SellDelay = 2,               -- cooldown between sell calls
        -- Arguments for Remotes.SellFruits. Returns (true, message, count, coins).
        SellArgs = { "All", false, false },
    },

    -- ------------------------------------------------------------------------
    -- SHOP
    -- ------------------------------------------------------------------------
    Shop = {
        AutoBuySeeds = false,
        BuyInterval = 5,             -- seconds between buy passes
        BuyDelay = 0.25,             -- seconds between two seed buys in a pass
        OpenShop = true,             -- fire OpenShop once at the start of a pass
        RetryDelay = 0.4,            -- wait before the one retry of a failed buy

        -- Safeguards against overspending:
        BuyAllSeeds = false,         -- false = only the picked seeds get bought
        SeedWhitelist = {},          -- picked seed names (Shop tab writes this)
        MaxBuysPerPass = 3,          -- hard cap per pass, even with Buy Every Seed
        MinBuysPerPass = 1,
        MaxBuysPerPassLimit = 25,    -- slider maximum
    },

    -- ------------------------------------------------------------------------
    -- TRAVEL
    -- ------------------------------------------------------------------------
    Travel = {
        ToShop = true,       -- move near the shop before a buy pass or a sell
        ShopDistance = 12,   -- stop this many studs from the shop object
        -- Names looked for in the workspace, best first.
        ShopKeywords = { "seed shop", "seedshop", "shop", "market", "store" },
    },

    -- ------------------------------------------------------------------------
    -- MISC
    -- ------------------------------------------------------------------------
    Misc = {
        AntiAfk = false,
        WalkSpeedEnabled = false,
        WalkSpeed = 16,
        MaxWalkSpeed = 100,
        AutoLounge = false,
        LoungeInterval = 0.45,
    },
}
