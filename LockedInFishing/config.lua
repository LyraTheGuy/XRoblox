-- LockedInFishing/config.lua
-- Single source of truth for every tunable value:
--   * window + save location
--   * theme presets (Halloween / Sangaskara / Clean)
--   * default feature settings (toggles, keybinds, sliders)
--   * game hooks (fish lists, rarity colors, timing windows)
-- Nothing in gui.lua or core.lua hard-codes a tunable.

local config = {}

config.Version = "v2.0"

-- Where profiles and auto-saved settings live on disk (executor workspace folder)
config.SaveFolder = "LockedInFishing"
config.SettingsFile = "settings.json"

-- Loader used by queue_on_teleport to reload the script after rejoin / server hop
config.LoaderUrl = "https://raw.githubusercontent.com/LyraTheGuy/XRoblox/refs/heads/main/LockedInFishing/bootstrap.lua"
config.Reload = {
    Enabled = true,        -- queue the loader again after each teleport
}

config.Window = {
    Title = "LOCKED IN FISHING",
    Subtitle = "TIDAL AUTOMATION SUITE · v2.0",
    Size = Vector2.new(680, 520),
    SidebarWidth = 160,
    TopBarHeight = 52,
}

config.Components = {
    CornerRadius = UDim.new(0, 10),
    PressScale = 0.97,
}

--------------------------------------------------------------------------------
-- THEME PRESETS (switch with config.ThemeName)
--------------------------------------------------------------------------------
config.ThemeName = "Halloween"

config.Themes = {
    -- black / charcoal base, gold + warm-orange accents, white text
    Halloween = {
        bg = Color3.fromRGB(12, 12, 12),
        bg2 = Color3.fromRGB(18, 18, 18),
        panel = Color3.fromRGB(20, 20, 20),
        panel2 = Color3.fromRGB(32, 30, 26),
        sidebar = Color3.fromRGB(10, 10, 10),
        topbar = Color3.fromRGB(16, 16, 16),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(190, 190, 190),
        faint = Color3.fromRGB(138, 138, 138),
        accent = Color3.fromRGB(255, 165, 0),
        accent2 = Color3.fromRGB(255, 190, 90),
        glow = Color3.fromRGB(255, 205, 80),
        divider = Color3.fromRGB(70, 55, 25),
        success = Color3.fromRGB(255, 205, 80),
        danger = Color3.fromRGB(210, 95, 55),
        warn = Color3.fromRGB(255, 165, 0),
        logOk = Color3.fromRGB(126, 224, 129),
        logWarn = Color3.fromRGB(255, 205, 90),
        logErr = Color3.fromRGB(255, 110, 110),
        logInfo = Color3.fromRGB(170, 180, 190),
    },
    -- black / white with white-fire accents
    Sangaskara = {
        bg = Color3.fromRGB(8, 8, 8),
        bg2 = Color3.fromRGB(14, 14, 14),
        panel = Color3.fromRGB(16, 16, 16),
        panel2 = Color3.fromRGB(30, 30, 30),
        sidebar = Color3.fromRGB(6, 6, 6),
        topbar = Color3.fromRGB(12, 12, 12),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(200, 200, 200),
        faint = Color3.fromRGB(130, 130, 130),
        accent = Color3.fromRGB(255, 255, 255),
        accent2 = Color3.fromRGB(222, 222, 222),
        glow = Color3.fromRGB(255, 255, 255),
        divider = Color3.fromRGB(72, 72, 72),
        success = Color3.fromRGB(255, 255, 255),
        danger = Color3.fromRGB(200, 70, 70),
        warn = Color3.fromRGB(230, 200, 120),
        logOk = Color3.fromRGB(126, 224, 129),
        logWarn = Color3.fromRGB(255, 210, 120),
        logErr = Color3.fromRGB(255, 110, 110),
        logInfo = Color3.fromRGB(180, 180, 180),
    },
    -- neutral high-contrast minimalist
    Clean = {
        bg = Color3.fromRGB(22, 22, 24),
        bg2 = Color3.fromRGB(28, 28, 31),
        panel = Color3.fromRGB(32, 32, 35),
        panel2 = Color3.fromRGB(42, 42, 46),
        sidebar = Color3.fromRGB(18, 18, 20),
        topbar = Color3.fromRGB(25, 25, 27),
        text = Color3.fromRGB(245, 245, 245),
        dim = Color3.fromRGB(185, 185, 185),
        faint = Color3.fromRGB(125, 125, 125),
        accent = Color3.fromRGB(230, 230, 235),
        accent2 = Color3.fromRGB(255, 255, 255),
        glow = Color3.fromRGB(255, 255, 255),
        divider = Color3.fromRGB(80, 80, 86),
        success = Color3.fromRGB(110, 220, 140),
        danger = Color3.fromRGB(230, 100, 100),
        warn = Color3.fromRGB(240, 200, 110),
        logOk = Color3.fromRGB(110, 220, 140),
        logWarn = Color3.fromRGB(240, 200, 110),
        logErr = Color3.fromRGB(230, 100, 100),
        logInfo = Color3.fromRGB(170, 180, 190),
    },
}

config.Theme = config.Themes[config.ThemeName] or config.Themes.Halloween

config.ThemeOrder = { "Halloween", "Sangaskara", "Clean" }

--------------------------------------------------------------------------------
-- DEFAULT SETTINGS (saved / loaded per profile)
--------------------------------------------------------------------------------
config.Defaults = {
    -- Automation
    AutoHook = true,
    AutoReel = true,
    ReelDelay = 1,          -- ms between reel clicks
    AutoCast = false,
    CastDelay = 1500,       -- ms between automatic casts
    AutoTwitch = false,
    TwitchDelay = 500,      -- ms between twitch clicks
    AntiAFK = false,        -- sends small key taps + look nudge so the game does not kick for idle
    AntiAFKInterval = 60,   -- seconds between anti-idle actions

    -- World visuals
    Fullbright = false,
    NoFog = false,
    NoShadows = false,
    ClearWater = false,
    AntiBlur = false,
    MaxZoom = false,

    -- Camera
    DisableFightCam = false,

    -- Zone inspector
    ZoneInspector = false,

    -- ESP
    DevESP = true,
    SpecialFishESP = true,

    -- Fish auto TP
    LockDuration = 2,       -- seconds the character stays locked on a fish
    TPHeight = 5,           -- studs above the fish pivot

    -- Keybinds (Enum.KeyCode names). Empty string = no key bound.
    ToggleUI = "",
    TwitchKeybind = "",
    AutoCastKeybind = "",

    -- Config behaviour
    Theme = "Halloween",
    AutoLoadConfig = false,

    -- Waypoints: name -> { x, y, z }
    TPPoints = {},
}

--------------------------------------------------------------------------------
-- GAME HOOKS / TUNING
--------------------------------------------------------------------------------
config.Combat = {
    HookClicks = 5,         -- clicks fired on a Bite event
    HookInterval = 0.01,    -- seconds between hook clicks
    CastWindup = 0.2,       -- seconds after equip before Cast
    ReequipDelay = 0.3,     -- seconds after returning to Idle before re-equip
    FightWords = { "fight", "reel", "pull", "minigame" },
    IdleWords = { "idle", "none" },
}

config.Visuals = {
    MaxZoomDistance = 100000,
    MinZoomDistance = 0.5,
    RefreshInterval = 0.25,              -- seconds between visual enforcement ticks
    WaterCleanupInterval = 1,            -- seconds between ocean bypass attempts
}

config.AntiAFK = {
    Interval = 60,          -- default seconds between anti-idle actions
    MinInterval = 15,       -- slider lower bound (seconds)
    MaxInterval = 180,      -- slider upper bound (seconds)
    Key = "RightShift",     -- harmless key tapped to reset the idle timer
}

config.ServerHop = {
    Pages = 4,
    PageLimit = 100,
    PageDelay = 0.6,
}

config.Zones = {
    Folder = "FishingZones",
    DefaultName = "Open Water",
    UpdateInterval = 0.3,
    RedrawDebounce = 0.5,
    NearDistance = 450,
    LabelFarDistance = 6000,
    StackCellSize = 35,
    StackBaseOffset = 18,
    StackStep = 14,
    DensityRadius = 70,
    DefaultDensity = 0.4,
    DefaultHabitatMultiplier = 1,
    DefaultPool = {},
    RarityColors = {
        Common = "#ffffff",
        Uncommon = "#7ee081",
        Rare = "#5fb4ff",
        Epic = "#c27bff",
        Legendary = "#ffc94d",
        Mythic = "#ff7700",
        Exotic = "#ff8fd1",
    },
}

config.SpecialFishESP = {
    "Arapaima",
    "Blue Marlin",
    "Ocean Sunfish",
    "Sawfish",
    "Goblin Shark",
    "Sixgill Shark",
    "Oarfish",
}

config.FishTP = {
    Mythic = { "Sawfish", "Blue Marlin", "Ocean Sunfish", "Arapaima", "Goblin Shark", "Sixgill Shark", "Oarfish" },
    Legendary = { "Clown Knifefish", "Silver Arowana", "Snakehead", "Tripletail" },
}

config.FishESPColors = {
    default = Color3.fromRGB(255, 215, 0),
}

return config
