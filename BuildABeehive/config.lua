-- BuildABeehive/config.lua
-- Config table only (NOT a function wrapper)
-- Uses the LyraHub config shape so the LyraHub component factories work as-is.

return {
    Window = {
        Title = "Build A Beehive",
        Subtitle = "Honey automation · LyraHub UI v1.2",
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
        -- LockedInFishing Halloween palette (charcoal + honey gold)
        bg = Color3.fromRGB(12, 12, 12),
        bg2 = Color3.fromRGB(18, 18, 18),
        panel = Color3.fromRGB(20, 20, 20),
        panel2 = Color3.fromRGB(32, 30, 26),
        sidebar = Color3.fromRGB(10, 10, 10),
        topbar = Color3.fromRGB(16, 16, 16),

        -- Text
        text = Color3.fromRGB(255, 255, 255),
        dim = Color3.fromRGB(190, 190, 190),
        faint = Color3.fromRGB(138, 138, 138),

        -- Accents (honey gold identity)
        accent = Color3.fromRGB(255, 165, 0),
        accent2 = Color3.fromRGB(255, 190, 90),
        glow = Color3.fromRGB(255, 205, 80),
        divider = Color3.fromRGB(70, 55, 25),

        -- Semantic
        success = Color3.fromRGB(255, 205, 80),
        danger = Color3.fromRGB(210, 95, 55),
        warn = Color3.fromRGB(255, 165, 0),
    },

    ComponentDefaults = {
        CornerRadius = UDim.new(0, 10),
        PressScale = 0.97,
    },
}
