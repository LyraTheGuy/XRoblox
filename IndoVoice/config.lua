-- IndoVoice/config.lua
-- Config table only (NOT a function wrapper)

-- ============================================================================
-- CHRISTMAS THEME PALETTE (centralized)
-- ============================================================================
-- Santa: deep evergreen surfaces, cranberry red accents, warm gold trims and
-- snow-white text. Every UI file must read colors from config.Theme (never
-- hardcode them in gui.lua / core.lua / modules).
--
-- The variant tables below are the single source of truth for the palette.
-- `Theme` is the active palette the whole UI reads; `ThemeVariants` holds the
-- two Christmas variants the Settings theme buttons switch between.
-- ============================================================================
local SANTA = {
    Background = Color3.fromRGB(7, 18, 13),     -- deep evergreen
    Secondary  = Color3.fromRGB(12, 33, 23),    -- raised pine
    Panel      = Color3.fromRGB(14, 38, 27),    -- card / panel surface
    Surface    = Color3.fromRGB(20, 50, 36),    -- raised card surface
    Sidebar    = Color3.fromRGB(5, 13, 9),      -- darkest pine
    Topbar     = Color3.fromRGB(9, 25, 17),     -- title bar
    Accent     = Color3.fromRGB(190, 40, 53),   -- cranberry red
    AccentSoft = Color3.fromRGB(243, 139, 137), -- holly-berry highlight
    AccentDark = Color3.fromRGB(70, 22, 27),    -- deep cranberry
    Snow       = Color3.fromRGB(246, 201, 107), -- warm gold accent
    Ice        = Color3.fromRGB(93, 201, 138),  -- holly green (success / ON)
    Frost      = Color3.fromRGB(246, 201, 107), -- warm gold (warn / waiting)
    Danger     = Color3.fromRGB(232, 96, 96),   -- soft red (errors and close)
    Text       = Color3.fromRGB(247, 251, 248), -- snow white
    SubText    = Color3.fromRGB(183, 202, 190), -- frosted sage
    Faint      = Color3.fromRGB(127, 153, 137), -- muted pine
    Border     = Color3.fromRGB(47, 83, 64),    -- pine edge
    Bone       = Color3.fromRGB(120, 86, 28),   -- bronze-gold (TP buttons)
    Beam       = Color3.fromRGB(246, 201, 107), -- warm gold
}

-- Holly variant for the alternate theme button: the same evergreen base with
-- holly-green accents and warm gold highlights for a second Christmas look.
local HOLLY = {
    Background = Color3.fromRGB(7, 20, 13),
    Secondary  = Color3.fromRGB(11, 35, 22),
    Panel      = Color3.fromRGB(13, 41, 26),
    Surface    = Color3.fromRGB(18, 54, 35),
    Sidebar    = Color3.fromRGB(5, 14, 9),
    Topbar     = Color3.fromRGB(8, 27, 17),
    Accent     = Color3.fromRGB(40, 122, 77),   -- holly green
    AccentSoft = Color3.fromRGB(126, 217, 164), -- holly highlight
    AccentDark = Color3.fromRGB(24, 73, 46),
    Snow       = Color3.fromRGB(246, 201, 107), -- warm gold accent
    Ice        = Color3.fromRGB(93, 201, 138),  -- success / ON
    Frost      = Color3.fromRGB(246, 201, 107), -- warn / waiting
    Danger     = Color3.fromRGB(232, 96, 96),
    Text       = Color3.fromRGB(247, 251, 248),
    SubText    = Color3.fromRGB(183, 202, 190),
    Faint      = Color3.fromRGB(127, 153, 137),
    Border     = Color3.fromRGB(42, 88, 62),
    Bone       = Color3.fromRGB(120, 86, 28),
    Beam       = Color3.fromRGB(246, 201, 107),
}

-- Maps a palette variant to the flat key set the UI historically reads
-- (lowercase) plus the documented capitalized aliases. Keeping both means no
-- existing module has to change how it looks colors up.
local function toTheme(v)
    return {
        -- Documented (capitalized) theme aliases
        Background = v.Background,
        Panel      = v.Panel,
        Accent     = v.Accent,
        Gold       = v.Snow, -- snow-white accent (key name kept for compatibility)
        Text       = v.Text,
        SubText    = v.SubText,
        Border     = v.Border,
        Secondary  = v.Secondary,

        -- Keys read across the existing codebase
        accent = v.Accent,
        accent2 = v.AccentSoft,
        accentDark = v.AccentDark,
        accentGlow = v.Snow,
        glow = v.AccentSoft,
        bg = v.Background,
        bg2 = v.Secondary,
        panel = v.Panel,
        panel2 = v.Surface,
        surface = v.Surface,
        sidebar = v.Sidebar,
        topbar = v.Topbar,
        text = v.Text,
        dim = v.SubText,
        faint = v.Faint,
        divider = v.Border,
        border = v.Border,
        success = v.Ice,
        danger = v.Danger,
        warn = v.Frost,
        tp = v.Bone,
        beam = v.Beam,
    }
end

return {
    Gate = {
        Password = "V0lOVEVSSVNDT01JTkc=", -- base64 encoded password
        -- Password bypass: after one successful login the session is saved
        -- per place (executor filesystem / getgenv). Rejoins in the SAME
        -- place skip the gate and auto-execute. 0 = never expire.
        SessionTTL = 7 * 24 * 60 * 60, -- 7 days (seconds)
    },

    Keys = {
        ToggleClicker = Enum.KeyCode.F,
        HideUI = Enum.KeyCode.K,
        PickPosition = Enum.KeyCode.P,
        ESP = Enum.KeyCode.E,
    },

    Safety = {
        AdminDetector = true,
        NotifyOnStaffJoin = true,
    },

    Window = {
        Title = "LyraHub",
        Subtitle = "IndoVoice Automation",
        Size = Vector2.new(680, 520), -- wide hub layout
    },

    -- Version marker compared by the update-checker against the live raw config
    Build = "Christmas Edition",

    Clicker = {
        DefaultCPS = 20,
        PositionMode = "pick",
        FixedX = nil,
        FixedY = nil,
    },

    FishZone = {
        Path = workspace:WaitForChild("Main"):WaitForChild("FishingZone"),
        FloatHeight = 10,
        BlacklistThreshold = 2,
        BlacklistedPositions = {
            Vector3.new(-198, 16.5000153, -5079),
            Vector3.new(-629.866821, 19.5, 4640.11377),
            Vector3.new(-625, 16.5000153, -4902),
        },
    },

    -- Auto Fish timing values. Kept here (instead of hardcoded inside
    -- modules/fishing.lua) so they are part of the persisted settings and can
    -- be restored from a saved profile. Defaults match the previous hardcoded
    -- constants exactly, so behaviour is unchanged.
    FishTiming = {
        PreCastDelay = 0.3,
        CastHoldMin = 0.4,
        CastHoldMax = 0.6,
        VerifyCastTimeout = 2.5,
        BaitLandedTimeout = 30,
        MinigameTimeout = 30,
        PostEndDelay = 0.3,
        BreakInterval = 3600, -- 60 min
        BreakDuration = 300,  -- 5 min

        -- Pacing: after the bite, the fish is let go of in a random 5-7 s
        -- (measured from the bite, so a slow minigame GUI doesn't shorten it).
        -- The cast wait (release -> bite) is a separate 1-3 s, so one full fish
        -- takes roughly 6-10 s.
        CycleMinSeconds = 5,
        CycleMaxSeconds = 7,
        CastWaitMinSeconds = 1,
        CastWaitMaxSeconds = 3,

        -- Rolling pacing readout in the Auto Fish panel: average (plus min and
        -- max) over the last N completed fish cycles. 0/absent falls back to
        -- the module default.
        CycleStatsWindow = 20,

        -- Distance argument for the backup cast (Cast:InvokeServer(distance,
        -- timestamp)). The loop casts with the mouse first, so this only runs
        -- when the click produced no BaitLanded and no fishing animation.
        CastDistance = 1.1,

        -- How long to wait for BaitLanded / the fishing animation after the
        -- backup Cast call before the attempt counts as a timeout.
        CastSignalWait = 1.5,
    },

    -- Auto Mine pacing. Once the game starts the crystal's minigame, the mining
    -- effect plays and MineResult fires inside a random 5-7 s window measured
    -- from that minigame start (same anchor as Auto Fish's bite). The 2-3 s
    -- reset pause comes after the window.
    MineTiming = {
        CycleMinSeconds = 5,
        CycleMaxSeconds = 7,
        -- Pacing break: after this many mined ores, pause BreakSeconds so the
        -- server's "Mining is temporarily disabled" rate limit isn't hit.
        BreakEveryOres = 10,
        BreakSeconds = 30,

        -- Rolling pacing readout in the Auto Mine panel: average (plus min and
        -- max) over the last N completed crystal cycles. 0/absent falls back to
        -- the module default.
        CycleStatsWindow = 20,
    },

    -- Wheel event notifier (modules/wheel.lua). When the game's wheel remotes
    -- (WinterWheelEvent / SpinWheelEvent) fire, a small toast pops up in the
    -- bottom-right corner with what the wheel picked.
    WheelToast = {
        Enabled = true,
        DurationSeconds = 6, -- how long a toast stays before fading out
        Width = 250,         -- toast width in pixels
    },

    -- ========================================================================
    -- SAVED SETTINGS PROFILES (see modules/SettingsProfiles.lua)
    -- ========================================================================
    Profiles = {
        Folder = "LyraHubProfiles",   -- executor workspace folder
        Format = "LyraHubProfile",    -- on-disk format marker
        Version = 1,                  -- data format version
        MaxNameLength = 24,
        MaxProfiles = 50,
        DefaultName = "Default",
    },

    -- ========================================================================
    -- UI SCALE
    -- ========================================================================
    -- Uniform zoom for every hub screen: the main window (gui.lua), the loading
    -- screen (gui.lua), the unload animation (core.lua) and the password gate
    -- (gate.lua). Each puts a single UIScale with this factor on its ScreenGui,
    -- which multiplies every descendant (window, tabs, admin menu, drop shadow),
    -- so the fixed-pixel layouts render 1.2x larger without rescaling each
    -- offset. Raise it if the hub still feels cramped at 1080p; 1.0 is the
    -- original size.
    UI = {
        Scale = 1.2,
    },

    -- ========================================================================
    -- THEME
    -- ========================================================================
    Theme = toTheme(SANTA),

    -- Theme buttons in Settings switch between these Christmas variants.
    -- Legacy keys (Frost / Snow / Dark / Ember) keep older saved profiles working.
    ThemeVariants = {
        Santa = toTheme(SANTA),
        Holly = toTheme(HOLLY),
        Frost = toTheme(SANTA), -- legacy alias -> Santa
        Dark = toTheme(SANTA),  -- legacy alias -> Santa
        Snow = toTheme(HOLLY),  -- legacy alias -> Holly
        Ember = toTheme(HOLLY), -- legacy alias -> Holly
    },

    -- Christmas swatches used by the Players tab beam + ESP colour pickers.
    ThemePresets = {
        Color3.fromRGB(247, 251, 248), -- snow white
        Color3.fromRGB(246, 201, 107), -- warm gold
        Color3.fromRGB(190, 40, 53),   -- cranberry red
        Color3.fromRGB(93, 201, 138),  -- holly green
        Color3.fromRGB(243, 139, 137), -- holly-berry pink
        Color3.fromRGB(47, 83, 64),    -- pine edge
    },

    AutoSell = {
        Interval = 3600,
        Rarities = {
            "Legend",
            "Epic",
            "Rare",
            "Uncommon",
            "Common"
        }
    },

    Webhook = {
        Enabled = false,
        URL = "", -- Paste your Discord webhook URL here
        LogRarities = {"Ancient"}, -- Only log these rarities
        LogSells = true,
    },

    ComponentDefaults = {
        CornerRadius = UDim.new(0, 10),
        PressScale = 0.97,
    },
}
