-- BuildABeehive/config.lua
-- Config table only (NOT a function wrapper)
-- Uses the LyraHub config shape so the LyraHub component factories work as-is.

return {
    Window = {
        Title = "Build A Beehive",
        Subtitle = "Honey automation · Christmas UI",
        Size = Vector2.new(680, 480),
    },

    -- Build marker compared by the update-checker against the live raw config
    Build = "v1.2",

    AutoCollect = {
        SmartCollect = true, -- skip hives we can positively identify as empty
    },

    Keys = {
        HideUI = Enum.KeyCode.K,
    },

    Theme = {
        -- Christmas palette (deep evergreen + cranberry red + warm gold)
        bg = Color3.fromRGB(7, 18, 13),
        bg2 = Color3.fromRGB(12, 33, 23),
        panel = Color3.fromRGB(14, 38, 27),
        panel2 = Color3.fromRGB(20, 50, 36),
        sidebar = Color3.fromRGB(5, 13, 9),
        topbar = Color3.fromRGB(9, 25, 17),

        -- Text
        text = Color3.fromRGB(247, 251, 248),
        dim = Color3.fromRGB(183, 202, 190),
        faint = Color3.fromRGB(127, 153, 137),

        -- Accents
        accent = Color3.fromRGB(190, 40, 53),
        accent2 = Color3.fromRGB(243, 139, 137),
        glow = Color3.fromRGB(246, 201, 107),
        divider = Color3.fromRGB(47, 83, 64),

        -- Semantic
        success = Color3.fromRGB(93, 201, 138),
        danger = Color3.fromRGB(232, 96, 96),
        warn = Color3.fromRGB(246, 201, 107),
    },

    ComponentDefaults = {
        CornerRadius = UDim.new(0, 10),
        PressScale = 0.97,
    },
}
