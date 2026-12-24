-- SilentAutoclick/config.lua
-- Config table: clicker + movement + utility

return {
    Window = {
        Title = "Silent Hub",
        Subtitle = "Universal Autoclicker · Christmas",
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
        -- Christmas palette (deep evergreen + cranberry red + warm gold)
        bg = Color3.fromRGB(7, 18, 13),
        bg2 = Color3.fromRGB(12, 33, 23),
        panel = Color3.fromRGB(14, 38, 27),
        panel2 = Color3.fromRGB(20, 50, 36),
        sidebar = Color3.fromRGB(5, 13, 9),
        topbar = Color3.fromRGB(9, 25, 17),
        text = Color3.fromRGB(247, 251, 248),
        dim = Color3.fromRGB(183, 202, 190),
        faint = Color3.fromRGB(127, 153, 137),
        accent = Color3.fromRGB(190, 40, 53),
        accent2 = Color3.fromRGB(243, 139, 137),
        glow = Color3.fromRGB(246, 201, 107),
        divider = Color3.fromRGB(47, 83, 64),
        success = Color3.fromRGB(93, 201, 138),
        danger = Color3.fromRGB(232, 96, 96),
        warn = Color3.fromRGB(246, 201, 107),
    },

    ComponentDefaults = {
        CornerRadius = UDim.new(0, 10),
        PressScale = 0.97,
    },
}
