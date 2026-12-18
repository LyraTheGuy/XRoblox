-- SilentAutoclick/config.lua
-- Config table: clicker + movement + utility

return {
    Window = {
        Title = "Silent Hub",
        Subtitle = "Universal Autoclicker",
        Size = Vector2.new(420, 520),
    },

    Build = "v3.0",

    Keys = {
        ToggleClicker = Enum.KeyCode.F,
        PickPosition = Enum.KeyCode.P,
        HideUI = Enum.KeyCode.K,
    },

    Clicker = {
        -- CPS mode: clicks per second (10-100)
        DefaultCPS = 50,
        MinCPS = 10,
        MaxCPS = 100,
        -- Interval mode: 1 click every N seconds
        DefaultIntervalSeconds = 5,
        MinIntervalSeconds = 1,
        MaxIntervalSeconds = 900,
    },

    Movement = {
        FlySpeed = 50,
        WalkSpeed = 16,
    },

    Theme = {
        -- MakeANewFruit palette (green accent on dark neutral)
        bg = Color3.fromRGB(10, 13, 10),
        bg2 = Color3.fromRGB(14, 18, 14),
        panel = Color3.fromRGB(18, 23, 18),
        panel2 = Color3.fromRGB(26, 33, 25),
        sidebar = Color3.fromRGB(7, 10, 7),
        topbar = Color3.fromRGB(12, 16, 12),
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(190, 202, 188),
        faint = Color3.fromRGB(120, 134, 118),
        accent = Color3.fromRGB(116, 219, 108),
        accent2 = Color3.fromRGB(170, 245, 152),
        glow = Color3.fromRGB(150, 245, 130),
        divider = Color3.fromRGB(40, 54, 38),
        success = Color3.fromRGB(116, 219, 108),
        danger = Color3.fromRGB(232, 96, 96),
        warn = Color3.fromRGB(240, 190, 90),
    },

    ComponentDefaults = {
        CornerRadius = UDim.new(0, 10),
        PressScale = 0.97,
    },
}
