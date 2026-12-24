-- LyraHub/config.lua
-- Model layer: theme palette + window/default settings.
--
-- Christmas palette: deep evergreen backgrounds, cranberry red accents, warm
-- gold highlights and snow-white text. This mirrors IndoVoice/config.lua so
-- the shared kit widgets (toast, keybind, update chip) match the main UI.

local accentColor = Color3.fromRGB(190, 40, 53) -- cranberry red, shared by Theme + Defaults.tint

return {
    Window = {
        Title = "LyraHub",
        Subtitle = "MVC UI Kit · Christmas",
        Size = Vector2.new(620, 420), -- IndoVoice-style wide layout
    },

    -- Build marker compared by the update-checker against the live raw config
    Build = "v1.2",

    Keys = {
        HideUI = Enum.KeyCode.K,
    },

    Theme = {
        -- Backgrounds (deep evergreen / pine)
        bg = Color3.fromRGB(7, 18, 13),
        bg2 = Color3.fromRGB(12, 33, 23),
        panel = Color3.fromRGB(14, 38, 27),
        panel2 = Color3.fromRGB(20, 50, 36),
        sidebar = Color3.fromRGB(5, 13, 9),
        topbar = Color3.fromRGB(9, 25, 17),

        -- Text (snow white / frosted sage)
        text = Color3.fromRGB(247, 251, 248),
        dim = Color3.fromRGB(183, 202, 190),
        faint = Color3.fromRGB(127, 153, 137),

        -- Accents (cranberry red / warm gold with subtle glow)
        accent = accentColor,
        accent2 = Color3.fromRGB(243, 139, 137),
        glow = Color3.fromRGB(246, 201, 107),
        divider = Color3.fromRGB(47, 83, 64),

        -- Semantic colors
        success = Color3.fromRGB(93, 201, 138),
        danger = Color3.fromRGB(232, 96, 96),
        warn = Color3.fromRGB(246, 201, 107),
    },

    -- Demo defaults — single source of truth: the model seeds from here and
    -- the view builds every component with the matching initial state.
    Defaults = {
        enabled = true,
        notifications = true,
        bold = false,
        accent = "Gold",
        scale = 0.7,
        glow = 0.6,
        opacity = 1,
        keybind = Enum.KeyCode.K, -- UI toggle key (also config.Keys.HideUI)
        username = "Player",
        tint = accentColor, -- custom accent color
    },

    -- Accent presets used by the dropdown demo (ordered for display).
    -- All four colors come from the Christmas palette.
    AccentOrder = { "Gold", "Cranberry", "Holly", "Snow" },
    Accents = {
        Gold = Color3.fromRGB(246, 201, 107),
        Cranberry = Color3.fromRGB(190, 40, 53),
        Holly = Color3.fromRGB(93, 201, 138),
        Snow = Color3.fromRGB(247, 251, 248),
    },

    ComponentDefaults = {
        CornerRadius = UDim.new(0, 10),
        PressScale = 0.97,
    },
}
