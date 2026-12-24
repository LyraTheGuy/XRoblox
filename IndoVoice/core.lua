-- FishZone/core.lua
-- Shared context: services, utilities, ESP, clicker, webhook, settings, sell, rewards, anti-idle
-- Modules are loaded separately via main.lua
return function(gui, config)
    local Players = game:GetService("Players")
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local TweenService = game:GetService("TweenService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local TextChatService = game:FindService("TextChatService")

    local lp = Players.LocalPlayer
    local mouse = lp:GetMouse()
    local cam = workspace.CurrentCamera

    local AUTO_SELL_INTERVAL = config.AutoSell and config.AutoSell.Interval or 300
    local AUTO_SELL_RARITIES = config.AutoSell and config.AutoSell.Rarities or
    { "Legend", "Epic", "Rare", "Uncommon", "Common" }
    local TOGGLE_KEY = config.Keys.ToggleClicker
    local HIDE_KEY = config.Keys.HideUI
    local PICK_KEY = config.Keys.PickPosition
    local DEFAULT_CPS = config.Clicker.DefaultCPS
    local POSITION_MODE = config.Clicker.PositionMode
    local FIXED_X, FIXED_Y = config.Clicker.FixedX, config.Clicker.FixedY
    local FISHING_ZONE_PATH = config.FishZone.Path
    local FLOAT_HEIGHT = config.FishZone.FloatHeight
    local BLACKLISTED_POSITIONS = config.FishZone.BlacklistedPositions
    local BLACKLIST_THRESHOLD = config.FishZone.BlacklistThreshold

    -- ═══════════════════════════════════════════
    -- SHARED MUTABLE STATE (ctx table)
    -- ═══════════════════════════════════════════
    -- All mutable booleans/state live in ctx so modules can read/write them in sync
    local ctx = {}

    ctx.gui = gui
    ctx.config = config
    ctx.THEME = gui.Theme
    ctx.lp = lp
    ctx.cam = cam
    ctx.mouse = mouse
    ctx.Players = Players
    ctx.UserInputService = UserInputService
    ctx.RunService = RunService
    ctx.TweenService = TweenService
    ctx.ReplicatedStorage = ReplicatedStorage
    ctx.TextChatService = TextChatService

    -- Mutable state flags
    ctx.clicking = false
    ctx.destroyed = false
    ctx.clickCPS = DEFAULT_CPS
    ctx.clickDelay = 1 / DEFAULT_CPS
    ctx.savedX = FIXED_X
    ctx.savedY = FIXED_Y
    ctx.autoTPEnabled = false
    ctx.autoSellEnabled = false
    ctx.autoFishEnabled = false
    ctx.autoMineEnabled = false
    ctx.autoSellOreEnabled = false
    ctx.autoGachaEnabled = false
    ctx.shopGachaEnabled = false
    ctx.autoClaimDailyRewardEnabled = false
    ctx.autoClaimSessionRewardEnabled = false
    ctx.antiIdleEnabled = false
    ctx.currentZone = nil
    ctx.frozenAnchor = nil
    ctx.frozenGyro = nil
    ctx.hideUI = false
    ctx.zoneESPOn = false
    ctx.minimized = false
    ctx.draggingUI = false
    ctx.draggingSlider = false
    ctx.dragStart = nil
    ctx.startPos = nil
    ctx.lastClick = 0
    ctx.activeTab = "Players"
    ctx.mineESPOn = false
    ctx.mineESPObjects = {}

    -- Mining defaults (module fills in behavior; declared here so Settings
    -- load/save works correctly even before modules/mining.lua has loaded)
    ctx.autoMineHotspotOnly = false
    ctx.autoMineTPEnabled = false
    ctx.ORE_SELL_INTERVAL = 3600
    ctx.oreSellRarities = {
        Common = true, Uncommon = true, Rare = true,
        Epic = true, Legend = true, Mythic = false, Ancient = false,
    }

    -- Performance/sell tracking
    ctx.perfStartTime = tick()
    ctx.perfRarityCounts = {}
    ctx.perfTotalSellValue = 0
    ctx.perfTotalEarnings = 0
    ctx.perfCatchCount = 0
    ctx.perfMinedCount = 0
    ctx.perfGachaCount = 0
    ctx.webhookSellEnabled = false

    -- Collections
    ctx.zoneObjects = {}
    ctx.connections = {}
    ctx.zoneAttributeConnections = {}
    ctx.antiIdleConnections = {}
    ctx.antiAfkConnections = {}

    -- Config values exposed for modules
    ctx.AUTO_SELL_INTERVAL = AUTO_SELL_INTERVAL
    ctx.AUTO_SELL_RARITIES = AUTO_SELL_RARITIES
    ctx.TOGGLE_KEY = TOGGLE_KEY
    ctx.HIDE_KEY = HIDE_KEY
    ctx.PICK_KEY = PICK_KEY
    ctx.DEFAULT_CPS = DEFAULT_CPS
    ctx.POSITION_MODE = POSITION_MODE
    ctx.FIXED_X = FIXED_X
    ctx.FIXED_Y = FIXED_Y
    ctx.FISHING_ZONE_PATH = FISHING_ZONE_PATH
    ctx.FLOAT_HEIGHT = FLOAT_HEIGHT
    ctx.BLACKLISTED_POSITIONS = BLACKLISTED_POSITIONS
    ctx.BLACKLIST_THRESHOLD = BLACKLIST_THRESHOLD

    local THEME = ctx.THEME

    -- TextButton state tone helper: keeps label text readable when a button
    -- switches between cranberry, holly green, gold, bronze and soft red.
    local function setBtnTone(btn, tone)
        if not btn then return end
        if tone == "success" then
            btn.BackgroundColor3 = THEME.success
            btn.TextColor3 = THEME.bg
        elseif tone == "danger" then
            btn.BackgroundColor3 = THEME.danger
            btn.TextColor3 = THEME.bg
        elseif tone == "warn" then
            btn.BackgroundColor3 = THEME.warn
            btn.TextColor3 = THEME.bg
        elseif tone == "accent" then
            btn.BackgroundColor3 = THEME.accent
            btn.TextColor3 = THEME.text
        elseif tone == "tp" then
            btn.BackgroundColor3 = THEME.tp
            btn.TextColor3 = THEME.text
        else
            btn.BackgroundColor3 = THEME.panel2
            btn.TextColor3 = THEME.dim
        end
    end
    ctx.setBtnTone = setBtnTone

    -- ═══════════════════════════════════════════
    -- UTILITY FUNCTIONS
    -- ═══════════════════════════════════════════
    local function bind(signal, fn)
        local c = signal:Connect(fn)
        table.insert(ctx.connections, c)
        return c
    end
    ctx.bind = bind

    local function disconnectList(list)
        for _, c in ipairs(list) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(list)
    end
    ctx.disconnectList = disconnectList

    -- ═══════════════════════════════════════════
    -- LOGGING SYSTEM
    -- ═══════════════════════════════════════════
    local logEntries = 0
    local MAX_LOG_ENTRIES = 200

    local function log(msg, color)
        color = color or THEME.dim
        logEntries = logEntries + 1
        if logEntries > MAX_LOG_ENTRIES then
            local children = gui.Logs.LogScroll:GetChildren()
            for _, child in ipairs(children) do
                if child:IsA("TextLabel") then
                    child:Destroy()
                    break
                end
            end
            logEntries = logEntries - 1
        end

        local timestamp = os.date("%H:%M:%S")
        local entry = Instance.new("TextLabel")
        entry.Size = UDim2.new(1, -8, 0, 16)
        entry.BackgroundTransparency = 1
        entry.Text = "[" .. timestamp .. "] " .. tostring(msg)
        entry.TextColor3 = color
        entry.Font = Enum.Font.Code
        entry.TextSize = 11
        entry.TextXAlignment = Enum.TextXAlignment.Left
        entry.TextWrapped = true
        entry.AutomaticSize = Enum.AutomaticSize.Y
        entry.Parent = gui.Logs.LogScroll

        gui.Logs.LogCount.Text = logEntries .. " entries"

        task.defer(function()
            gui.Logs.LogScroll.CanvasPosition = Vector2.new(0, gui.Logs.LogScroll.AbsoluteCanvasSize.Y)
        end)
    end
    ctx.log = log

    -- Log colors for item rarities (pet / blind box). Unknown rarities use grey.
    local RARITY_LOG_COLORS = {
        common = Color3.fromRGB(160, 170, 184),
        uncommon = Color3.fromRGB(88, 200, 110),
        rare = Color3.fromRGB(84, 156, 255),
        epic = Color3.fromRGB(176, 108, 255),
        mythic = Color3.fromRGB(235, 76, 76),
    }
    local function rarityColor(rarity)
        local key = string.lower(tostring(rarity or ""))
        return RARITY_LOG_COLORS[key] or RARITY_LOG_COLORS.common
    end
    ctx.rarityColor = rarityColor

    -- Clear logs button
    bind(gui.Logs.ClearLogsBtn.MouseButton1Click, function()
        for _, child in ipairs(gui.Logs.LogScroll:GetChildren()) do
            if child:IsA("TextLabel") then
                child:Destroy()
            end
        end
        logEntries = 0
        gui.Logs.LogCount.Text = "0 entries"
    end)

    local function getHRP(char)
        return char and char:FindFirstChild("HumanoidRootPart")
    end
    ctx.getHRP = getHRP

    local function getHum(char)
        return char and char:FindFirstChildOfClass("Humanoid")
    end
    ctx.getHum = getHum

    local function resolvePosition()
        if POSITION_MODE == "center" then
            local vp = cam.ViewportSize
            return vp.X / 2, vp.Y / 2
        elseif POSITION_MODE == "custom" then
            return FIXED_X or 960, FIXED_Y or 540
        else
            return ctx.savedX, ctx.savedY
        end
    end
    ctx.resolvePosition = resolvePosition

    local function lower(s)
        return string.lower(tostring(s or ""))
    end
    ctx.lower = lower

    local function isBlacklisted(part)
        for _, bpos in ipairs(BLACKLISTED_POSITIONS) do
            if (part.Position - bpos).Magnitude <= BLACKLIST_THRESHOLD then
                return true
            end
        end
        return false
    end
    ctx.isBlacklisted = isBlacklisted

    local function isActiveZone(part)
        return part and part:IsA("BasePart") and part:GetAttribute("IsActive") == true and not isBlacklisted(part)
    end
    ctx.isActiveZone = isActiveZone

    local function getZoneParts()
        local parts = {}
        for _, part in ipairs(FISHING_ZONE_PATH:GetChildren()) do
            if part:IsA("BasePart") then
                table.insert(parts, part)
            end
        end
        return parts
    end
    ctx.getZoneParts = getZoneParts

    local function getActiveZoneParts()
        local parts = {}
        for _, part in ipairs(getZoneParts()) do
            if isActiveZone(part) then
                table.insert(parts, part)
            end
        end
        return parts
    end
    ctx.getActiveZoneParts = getActiveZoneParts

    local function isInsidePart(hrp, part)
        if not hrp or not part then return false end
        local rel = part.CFrame:PointToObjectSpace(hrp.Position)
        local half = part.Size / 2
        return math.abs(rel.X) <= half.X
            and math.abs(rel.Y) <= half.Y + FLOAT_HEIGHT + 1.5
            and math.abs(rel.Z) <= half.Z
    end
    ctx.isInsidePart = isInsidePart

    local function isInsideAnyActiveZone(hrp)
        if not hrp then return false, nil end
        for _, part in ipairs(getActiveZoneParts()) do
            if isInsidePart(hrp, part) then
                return true, part
            end
        end
        return false, nil
    end
    ctx.isInsideAnyActiveZone = isInsideAnyActiveZone

    local function nearestActiveZonePart()
        local hrp = getHRP(lp.Character)
        if not hrp then return nil end
        local best, bestDist = nil, math.huge
        for _, part in ipairs(getActiveZoneParts()) do
            local d = (hrp.Position - part.Position).Magnitude
            if d < bestDist then
                bestDist = d
                best = part
            end
        end
        return best
    end
    ctx.nearestActiveZonePart = nearestActiveZonePart

    local VIM = pcall(function()
        return cloneref(game:GetService("VirtualInputManager"))
    end) and cloneref(game:GetService("VirtualInputManager")) or game:GetService("VirtualInputManager")
    ctx.VIM = VIM

    local useVIM = pcall(function()
        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 1)
    end)
    ctx.useVIM = useVIM

    local function silentClick(x, y)
        if useVIM then
            VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
            VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
        else
            local cx, cy = mouse.X, mouse.Y
            mousemoveabs(x, y)
            mouse1press()
            mouse1release()
            mousemoveabs(cx, cy)
        end
    end
    ctx.silentClick = silentClick

    local function unfreezeCharacter()
        if ctx.frozenAnchor and ctx.frozenAnchor.Parent then ctx.frozenAnchor:Destroy() end
        ctx.frozenAnchor = nil
        if ctx.frozenGyro and ctx.frozenGyro.Parent then ctx.frozenGyro:Destroy() end
        ctx.frozenGyro = nil
        local hum = getHum(lp.Character)
        if hum then hum.PlatformStand = false end
    end
    ctx.unfreezeCharacter = unfreezeCharacter

    local function freezeAt(pos)
        local char = lp.Character
        local hrp = getHRP(char)
        local hum = getHum(char)
        if not hrp then return end

        local rotCF = CFrame.new(pos) * CFrame.Angles(0, math.rad(89), 0)
        hrp.CFrame = rotCF
        if hum then hum.PlatformStand = true end

        if ctx.frozenAnchor and ctx.frozenAnchor.Parent then ctx.frozenAnchor:Destroy() end
        local bp = Instance.new("BodyPosition")
        bp.Name = "AhzencalZoneFreeze"
        bp.Position = pos
        bp.MaxForce = Vector3.new(1e6, 1e6, 1e6)
        bp.P = 2e4
        bp.D = 1200
        bp.Parent = hrp
        ctx.frozenAnchor = bp

        if ctx.frozenGyro and ctx.frozenGyro.Parent then ctx.frozenGyro:Destroy() end
        local bg = Instance.new("BodyGyro")
        bg.Name = "AhzencalZoneGyro"
        bg.CFrame = CFrame.Angles(0, math.rad(89), 0)
        bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
        bg.P = 1e5
        bg.D = 500
        bg.Parent = hrp
        ctx.frozenGyro = bg
    end
    ctx.freezeAt = freezeAt

    local function tpToZone(part)
        if not isActiveZone(part) then return false end
        local pos = part.Position + Vector3.new(0, part.Size.Y / 2 + FLOAT_HEIGHT, 0)
        freezeAt(pos)
        ctx.currentZone = part
        return true
    end
    ctx.tpToZone = tpToZone

    local function tpToPlayer(target)
        local hrp = getHRP(lp.Character)
        local targetHRP = getHRP(target.Character)
        if hrp and targetHRP then
            hrp.CFrame = targetHRP.CFrame
        end
    end
    ctx.tpToPlayer = tpToPlayer


    -- ═══════════════════════════════════════════
    -- PLAYER ESP / BEAM / ROWS
    -- ═══════════════════════════════════════════
    local function sendAdonisRefresh(msg)
        pcall(function()
            local defaultEvent = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
            local sayEvent = defaultEvent and defaultEvent:FindFirstChild("SayMessageRequest")
            if sayEvent then sayEvent:FireServer(msg, "All") end
        end)
        pcall(function()
            if TextChatService and TextChatService.TextChannels then
                local channel = TextChatService.TextChannels:FindFirstChild("RBXGeneral")
                if channel then channel:SendAsync(msg) end
            end
        end)
        pcall(function()
            game:GetService("Players"):Chat(msg)
        end)
    end

    local function refreshCharacterAdonis()
        unfreezeCharacter()
        task.spawn(function()
            task.wait(0.15)
            sendAdonisRefresh("!refresh")
            task.wait(0.4)
            sendAdonisRefresh("/refresh")
        end)
    end
    ctx.refreshCharacterAdonis = refreshCharacterAdonis

    -- ═══════════════════════════════════════════
    -- ZONE ESP
    -- ═══════════════════════════════════════════
    local function removeZoneESP(part)
        local obj = ctx.zoneObjects[part]
        if not obj then return end
        if obj.highlight then obj.highlight:Destroy() end
        if obj.billboard then obj.billboard:Destroy() end
        ctx.zoneObjects[part] = nil
    end
    ctx.removeZoneESP = removeZoneESP

    local function addZoneESP(part)
        if ctx.zoneObjects[part] or not isActiveZone(part) then return end

        local sb = Instance.new("SelectionBox")
        sb.Adornee = part
        sb.Color3 = THEME.accent
        sb.LineThickness = 0.06
        sb.SurfaceTransparency = 0.82
        sb.SurfaceColor3 = THEME.accent
        sb.Parent = workspace

        local bb = Instance.new("BillboardGui")
        bb.Adornee = part
        bb.AlwaysOnTop = true
        bb.Size = UDim2.new(0, 140, 0, 28)
        bb.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 4, 0)
        bb.Parent = workspace

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = "Active Zone"
        lbl.TextColor3 = THEME.accent
        lbl.TextStrokeTransparency = 0
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 13
        lbl.Parent = bb

        ctx.zoneObjects[part] = { highlight = sb, billboard = bb }
    end
    ctx.addZoneESP = addZoneESP

    local function refreshZoneESP()
        for _, part in ipairs(getZoneParts()) do
            if ctx.zoneESPOn and isActiveZone(part) then
                addZoneESP(part)
            else
                removeZoneESP(part)
            end
        end
    end
    ctx.refreshZoneESP = refreshZoneESP

    local function moveToNearestActiveZone()
        local nearest = nearestActiveZonePart()
        if nearest then
            tpToZone(nearest)
            return true, nearest
        end
        return false, nil
    end
    ctx.moveToNearestActiveZone = moveToNearestActiveZone

    local function stopAutoTP()
        ctx.autoTPEnabled = false
        ctx.currentZone = nil
        unfreezeCharacter()
        gui.FishZone.AutoTPBtn.Text = "Auto TP Active FishZone: OFF"
        setBtnTone(gui.FishZone.AutoTPBtn, "tp")
    end
    ctx.stopAutoTP = stopAutoTP

    local function startAutoTP()
        ctx.autoTPEnabled = true
        gui.FishZone.AutoTPBtn.Text = "Auto TP Active FishZone: ON"
        setBtnTone(gui.FishZone.AutoTPBtn, "success")
    end
    ctx.startAutoTP = startAutoTP


    -- ═══════════════════════════════════════════
    -- CLICKER UI HELPERS
    -- ═══════════════════════════════════════════
    local function updateClickerUI()
        if ctx.clicking then
            gui.Clicker.StatusLbl.Text = "Status: ON"
            gui.Clicker.StatusLbl.TextColor3 = THEME.success
            gui.Clicker.ToggleBtn.Text = "Stop [" .. tostring(ctx.TOGGLE_KEY):gsub("Enum.KeyCode.", "") .. "]"
            setBtnTone(gui.Clicker.ToggleBtn, "danger")
        else
            gui.Clicker.StatusLbl.Text = "Status: OFF"
            gui.Clicker.StatusLbl.TextColor3 = THEME.danger
            gui.Clicker.ToggleBtn.Text = "Start [" .. tostring(ctx.TOGGLE_KEY):gsub("Enum.KeyCode.", "") .. "]"
            setBtnTone(gui.Clicker.ToggleBtn, "accent")
        end

        gui.Clicker.MethodLbl.Text = useVIM and "Mode: Silent" or "Mode: Fallback"
        gui.Clicker.MethodLbl.TextColor3 = useVIM and THEME.success or THEME.warn

        local x, y = resolvePosition()
        if x and y then
            gui.Clicker.PosLbl.Text = string.format("Target: (%d, %d)", math.floor(x), math.floor(y))
            gui.Clicker.PosLbl.TextColor3 = THEME.success
        else
            gui.Clicker.PosLbl.Text = "Target: Not set (press " .. tostring(ctx.PICK_KEY):gsub("Enum.KeyCode.", "") .. ")"
            gui.Clicker.PosLbl.TextColor3 = THEME.dim
        end
    end
    ctx.updateClickerUI = updateClickerUI

    local function updateRewardButtons()
        if gui.Settings.AutoClaimDailyRewardBtn then
            gui.Settings.AutoClaimDailyRewardBtn.Text = ctx.autoClaimDailyRewardEnabled and "Auto Claim Daily Reward: ON" or
            "Auto Claim Daily Reward: OFF"
            setBtnTone(gui.Settings.AutoClaimDailyRewardBtn, ctx.autoClaimDailyRewardEnabled and "success" or "accent")
        end
        if gui.Settings.AutoClaimSessionRewardBtn then
            gui.Settings.AutoClaimSessionRewardBtn.Text = ctx.autoClaimSessionRewardEnabled and
            "Auto Claim Session Reward: ON" or "Auto Claim Session Reward: OFF"
            setBtnTone(gui.Settings.AutoClaimSessionRewardBtn, ctx.autoClaimSessionRewardEnabled and "success" or "tp")
        end
    end
    ctx.updateRewardButtons = updateRewardButtons

    local function toggleClicker()
        local x, y = resolvePosition()
        if not x or not y then
            gui.Clicker.PosLbl.Text = "Hover target and press " ..
            tostring(ctx.PICK_KEY):gsub("Enum.KeyCode.", "") .. " first"
            gui.Clicker.PosLbl.TextColor3 = THEME.warn
            log("Clicker: No target position set", THEME.warn)
            return
        end
        ctx.clicking = not ctx.clicking
        if ctx.clicking then
            log("Clicker: ON at (" .. math.floor(x) .. ", " .. math.floor(y) .. ") CPS=" .. ctx.clickCPS, THEME.success)
        else
            log("Clicker: OFF", THEME.danger)
        end
        updateClickerUI()
    end
    ctx.toggleClicker = toggleClicker

    local function applyTheme()
        gui.Main.BackgroundColor3 = THEME.bg
        gui.Header.BackgroundColor3 = THEME.bg2
        gui.HeaderMask.BackgroundColor3 = THEME.bg2
        gui.TabsBar.BackgroundColor3 = THEME.panel
        gui.Content.BackgroundColor3 = THEME.panel
        gui.DragBar.BackgroundColor3 = THEME.accent
        gui.Title.TextColor3 = THEME.text
        gui.Subtitle.TextColor3 = THEME.dim
        gui.MainStroke.Color = THEME.accent:Lerp(Color3.new(1, 1, 1), 0.75)
        gui.ContentStroke.Color = THEME.accent:Lerp(Color3.new(0, 0, 0), 0.45)
        -- The panel gradient holds a ColorSequence, which the per-key variant
        -- copy above cannot reach — repaint it so a variant switch is complete.
        if gui.MainGradient then
            gui.MainGradient.Color = ColorSequence.new(THEME.bg, THEME.bg2)
        end
        if gui.MainGlow then
            gui.MainGlow.Color = THEME.glow
        end
        gui.Settings.AccentPreview.BackgroundColor3 = THEME.accent
        gui.Clicker.SliderFill.BackgroundColor3 = THEME.accent

        -- Keep the two Christmas variant buttons in sync with the active theme
        -- (including profiles restored from older saved theme names).
        if gui.Settings and gui.Settings.DarkThemeBtn and gui.Settings.LightThemeBtn then
            local isSanta = (ctx.activeThemeVariant or "Santa") == "Santa"
            gui.Settings.DarkThemeBtn.BackgroundColor3 = isSanta and THEME.accent or THEME.panel2
            gui.Settings.DarkThemeBtn.TextColor3 = isSanta and THEME.text or THEME.dim
            gui.Settings.LightThemeBtn.BackgroundColor3 = (not isSanta) and THEME.accent or THEME.panel2
            gui.Settings.LightThemeBtn.TextColor3 = (not isSanta) and THEME.text or THEME.dim
        end

        for name, btn in pairs(gui.TabButtons) do
            if name == ctx.activeTab then
                btn.BackgroundColor3 = THEME.accent
                btn.TextColor3 = Color3.new(1, 1, 1)
            else
                btn.BackgroundColor3 = THEME.panel2
                btn.TextColor3 = THEME.dim
            end
        end

        for _, obj in pairs(ctx.zoneObjects) do
            if obj.highlight then
                obj.highlight.Color3 = THEME.accent
                obj.highlight.SurfaceColor3 = THEME.accent
            end
            if obj.billboard and obj.billboard:FindFirstChildOfClass("TextLabel") then
                obj.billboard:FindFirstChildOfClass("TextLabel").TextColor3 = THEME.accent
            end
        end

        updateClickerUI()
        updateRewardButtons()
    end
    ctx.applyTheme = applyTheme

    -- Apply a named theme variant from config.ThemeVariants (used by the
    -- Settings theme buttons and by saved-profile restoration).
    local THEME_ALIASES = {
        Frost = "Santa", Dark = "Santa",
        Snow = "Holly", Ember = "Holly",
    }
    ctx.applyThemeVariant = function(name)
        local variant = config.ThemeVariants and config.ThemeVariants[name]
        if not variant then return false end
        for k, v in pairs(variant) do
            THEME[k] = v
        end
        ctx.activeThemeVariant = THEME_ALIASES[name] or name
        applyTheme()
        return true
    end

    local function switchTab(name)
        ctx.activeTab = name
        for tabName, frame in pairs(gui.Tabs) do
            frame.Visible = (tabName == name)
        end
        applyTheme()
    end
    ctx.switchTab = switchTab

    local function beginDrag(input)
        ctx.draggingUI = true
        ctx.dragStart = input.Position
        ctx.startPos = gui.Main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                ctx.draggingUI = false
            end
        end)
    end
    ctx.beginDrag = beginDrag

    local function playCloseAnimation()
        task.spawn(function()
            local winSize = config.Window and config.Window.Size
            local W = (winSize and winSize.X) or 680
            local H = (winSize and winSize.Y) or 520
            local CloseGui = Instance.new("ScreenGui")
            CloseGui.Name = "LyraHubClose"
            CloseGui.ResetOnSpawn = false
            CloseGui.DisplayOrder = 9999
            CloseGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            pcall(function() CloseGui.Parent = game:GetService("CoreGui") end)
            if not CloseGui.Parent then CloseGui.Parent = lp:WaitForChild("PlayerGui") end

            -- Same uniform zoom as the hub window (config.UI.Scale)
            local CloseScale = Instance.new("UIScale")
            CloseScale.Scale = (config.UI and tonumber(config.UI.Scale)) or 1.2
            CloseScale.Parent = CloseGui

            -- Match the main window size and the gate/loading card chrome:
            -- evergreen gradient, rounded 14px corners, accent stroke and glow.
            local CloseFrame = Instance.new("Frame")
            CloseFrame.Size = UDim2.fromOffset(W, H)
            CloseFrame.AnchorPoint = Vector2.new(0.5, 0.5)
            CloseFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
            CloseFrame.BackgroundColor3 = THEME.bg
            CloseFrame.BackgroundTransparency = 1
            CloseFrame.BorderSizePixel = 0
            CloseFrame.ClipsDescendants = true
            CloseFrame.Parent = CloseGui
            Instance.new("UICorner", CloseFrame).CornerRadius = UDim.new(0, 14)
            local CloseGradient = Instance.new("UIGradient")
            CloseGradient.Color = ColorSequence.new(THEME.bg, THEME.bg2 or THEME.bg)
            CloseGradient.Rotation = 90
            CloseGradient.Parent = CloseFrame
            local CloseStroke = Instance.new("UIStroke", CloseFrame)
            CloseStroke.Color = THEME.accent
            CloseStroke.Thickness = 1.4
            CloseStroke.Transparency = 1
            local CloseGlow = Instance.new("UIStroke", CloseFrame)
            CloseGlow.Color = THEME.glow or THEME.accent
            CloseGlow.Thickness = 5
            CloseGlow.Transparency = 1

            -- Top strip with the same bauble, title and festive ribbon as
            -- the gate and main window.
            local CloseTop = Instance.new("Frame")
            CloseTop.Size = UDim2.new(1, 0, 0, 52)
            CloseTop.BackgroundColor3 = THEME.topbar or THEME.bg2 or THEME.bg
            CloseTop.BackgroundTransparency = 1
            CloseTop.BorderSizePixel = 0
            CloseTop.Parent = CloseFrame
            Instance.new("UICorner", CloseTop).CornerRadius = UDim.new(0, 14)

            local CloseDot = Instance.new("Frame")
            CloseDot.Size = UDim2.fromOffset(12, 12)
            CloseDot.AnchorPoint = Vector2.new(0.5, 0.5)
            CloseDot.Position = UDim2.fromOffset(23, 26)
            CloseDot.BackgroundColor3 = THEME.accent
            CloseDot.BackgroundTransparency = 1
            CloseDot.BorderSizePixel = 0
            CloseDot.Parent = CloseTop
            Instance.new("UICorner", CloseDot).CornerRadius = UDim.new(1, 0)
            local CloseDotStroke = Instance.new("UIStroke", CloseDot)
            CloseDotStroke.Color = THEME.glow or THEME.accent
            CloseDotStroke.Thickness = 1
            CloseDotStroke.Transparency = 1
            local CloseDotGlow = Instance.new("UIStroke", CloseDot)
            CloseDotGlow.Color = THEME.glow or THEME.accent
            CloseDotGlow.Thickness = 2
            CloseDotGlow.Transparency = 1
            local CloseCap = Instance.new("Frame")
            CloseCap.Name = "Cap"
            CloseCap.Size = UDim2.fromOffset(4, 3)
            CloseCap.AnchorPoint = Vector2.new(0.5, 1)
            CloseCap.Position = UDim2.new(0.5, 0, 0, 1)
            CloseCap.BackgroundColor3 = THEME.glow or THEME.accent
            CloseCap.BackgroundTransparency = 1
            CloseCap.BorderSizePixel = 0
            CloseCap.ZIndex = 2
            CloseCap.Parent = CloseDot
            Instance.new("UICorner", CloseCap).CornerRadius = UDim.new(1, 0)
            local CloseShine = Instance.new("Frame")
            CloseShine.Name = "Shine"
            CloseShine.Size = UDim2.fromOffset(2, 2)
            CloseShine.Position = UDim2.fromOffset(2, 3)
            CloseShine.BackgroundColor3 = THEME.text
            CloseShine.BackgroundTransparency = 1
            CloseShine.BorderSizePixel = 0
            CloseShine.ZIndex = 2
            CloseShine.Parent = CloseDot
            Instance.new("UICorner", CloseShine).CornerRadius = UDim.new(1, 0)

            local CloseTitle = Instance.new("TextLabel")
            CloseTitle.Text = (config.Window and config.Window.Title) or "LyraHub"
            CloseTitle.Size = UDim2.new(1, -70, 0, 18)
            CloseTitle.Position = UDim2.fromOffset(36, 10)
            CloseTitle.BackgroundTransparency = 1
            CloseTitle.TextColor3 = THEME.text
            CloseTitle.Font = Enum.Font.GothamBold
            CloseTitle.TextSize = 14
            CloseTitle.TextXAlignment = Enum.TextXAlignment.Left
            CloseTitle.TextTransparency = 1
            CloseTitle.Parent = CloseTop

            local CloseSubtitle = Instance.new("TextLabel")
            CloseSubtitle.Text = "UNLOADING"
            CloseSubtitle.Size = UDim2.new(1, -70, 0, 12)
            CloseSubtitle.Position = UDim2.fromOffset(36, 28)
            CloseSubtitle.BackgroundTransparency = 1
            CloseSubtitle.TextColor3 = THEME.faint
            CloseSubtitle.Font = Enum.Font.GothamBold
            CloseSubtitle.TextSize = 8
            CloseSubtitle.TextXAlignment = Enum.TextXAlignment.Left
            CloseSubtitle.TextTransparency = 1
            CloseSubtitle.Parent = CloseTop

            local CloseRibbon = Instance.new("Frame")
            CloseRibbon.Size = UDim2.new(1, -28, 0, 2)
            CloseRibbon.AnchorPoint = Vector2.new(0.5, 1)
            CloseRibbon.Position = UDim2.new(0.5, 0, 1, 0)
            CloseRibbon.BackgroundColor3 = THEME.accent
            CloseRibbon.BackgroundTransparency = 1
            CloseRibbon.BorderSizePixel = 0
            CloseRibbon.Parent = CloseTop
            local CloseRibbonGradient = Instance.new("UIGradient")
            CloseRibbonGradient.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, THEME.accent),
                ColorSequenceKeypoint.new(0.42, THEME.glow or THEME.accent),
                ColorSequenceKeypoint.new(0.72, THEME.accent),
                ColorSequenceKeypoint.new(1, THEME.success or THEME.accent),
            })
            CloseRibbonGradient.Parent = CloseRibbon

            local CloseText = Instance.new("TextLabel")
            CloseText.Text = "Unloaded. Stay safe."
            CloseText.Size = UDim2.new(1, -48, 0, 40)
            CloseText.AnchorPoint = Vector2.new(0.5, 0.5)
            CloseText.Position = UDim2.new(0.5, 0, 0.5, -14)
            CloseText.BackgroundTransparency = 1
            CloseText.TextColor3 = THEME.accentGlow or THEME.glow or THEME.accent
            CloseText.Font = Enum.Font.GothamBold
            CloseText.TextSize = 24
            CloseText.TextTransparency = 1
            CloseText.Parent = CloseFrame

            local CloseSub = Instance.new("TextLabel")
            CloseSub.Text = ((config.Window and config.Window.Subtitle) or "IndoVoice Automation")
                .. " · " .. (config.Build or "Christmas Edition")
            CloseSub.Size = UDim2.new(1, -48, 0, 20)
            CloseSub.AnchorPoint = Vector2.new(0.5, 0.5)
            CloseSub.Position = UDim2.new(0.5, 0, 0.5, 24)
            CloseSub.BackgroundTransparency = 1
            CloseSub.TextColor3 = THEME.dim
            CloseSub.Font = Enum.Font.Gotham
            CloseSub.TextSize = 10
            CloseSub.TextTransparency = 1
            CloseSub.Parent = CloseFrame

            local fadeIn = TweenInfo.new(0.25, Enum.EasingStyle.Quart)
            TweenService:Create(CloseFrame, fadeIn, { BackgroundTransparency = 0 }):Play()
            TweenService:Create(CloseStroke, fadeIn, { Transparency = 0.25 }):Play()
            TweenService:Create(CloseGlow, fadeIn, { Transparency = 0.9 }):Play()
            TweenService:Create(CloseTop, fadeIn, { BackgroundTransparency = 0 }):Play()
            TweenService:Create(CloseDot, fadeIn, { BackgroundTransparency = 0 }):Play()
            TweenService:Create(CloseDotStroke, fadeIn, { Transparency = 0.15 }):Play()
            TweenService:Create(CloseDotGlow, fadeIn, { Transparency = 0.55 }):Play()
            TweenService:Create(CloseCap, fadeIn, { BackgroundTransparency = 0 }):Play()
            TweenService:Create(CloseShine, fadeIn, { BackgroundTransparency = 0.3 }):Play()
            TweenService:Create(CloseTitle, fadeIn, { TextTransparency = 0 }):Play()
            TweenService:Create(CloseSubtitle, fadeIn, { TextTransparency = 0 }):Play()
            TweenService:Create(CloseRibbon, fadeIn, { BackgroundTransparency = 0.15 }):Play()
            task.wait(0.15)
            local textIn = TweenInfo.new(0.35, Enum.EasingStyle.Quart)
            TweenService:Create(CloseText, textIn, { TextTransparency = 0 }):Play()
            TweenService:Create(CloseSub, textIn, { TextTransparency = 0 }):Play()
            task.wait(0.8)
            local fadeOut = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            TweenService:Create(CloseFrame, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(CloseStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(CloseGlow, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(CloseTop, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(CloseDot, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(CloseDotStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(CloseDotGlow, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(CloseCap, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(CloseShine, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(CloseTitle, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(CloseSubtitle, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(CloseRibbon, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(CloseText, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(CloseSub, fadeOut, { TextTransparency = 1 }):Play()
            task.wait(0.5)
            CloseGui:Destroy()
        end)
    end
    ctx.playCloseAnimation = playCloseAnimation

    local function destroyAll()
        log("Script unloading...", THEME.danger)
        ctx.clicking = false
        ctx.destroyed = true
        ctx.autoTPEnabled = false
        ctx.autoSellEnabled = false
        ctx.autoFishEnabled = false
        ctx.autoMineEnabled = false
        ctx.autoSellOreEnabled = false
        ctx.autoGachaEnabled = false
        ctx.shopGachaEnabled = false
        ctx.autoClaimDailyRewardEnabled = false
        ctx.autoClaimSessionRewardEnabled = false
        ctx.antiIdleEnabled = false
        _G.__AhzencalESP_Destroy = nil
        unfreezeCharacter()
        disconnectList(ctx.connections)
        disconnectList(ctx.zoneAttributeConnections)
        disconnectList(ctx.antiIdleConnections)
        disconnectList(ctx.antiAfkConnections)
        for part in pairs(ctx.zoneObjects) do removeZoneESP(part) end
        -- Player Admin Menu (ESP / beam / camera) teardown
        pcall(function()
            if ctx.adminMenuCleanup then ctx.adminMenuCleanup() end
        end)
        -- Cleanup mine ESP
        pcall(function()
            if ctx.removeMineESP then
                for stone in pairs(ctx.mineESPObjects) do
                    ctx.removeMineESP(stone)
                end
            end
        end)
        playCloseAnimation()
        task.wait(0.05)
        pcall(function() gui.MainGui:Destroy() end)
    end
    ctx.destroyAll = destroyAll

    _G.__AhzencalESP_Destroy = destroyAll


    -- ═══════════════════════════════════════════
    -- SELL / REWARDS
    -- ═══════════════════════════════════════════
    ctx.SellRemote = nil
    ctx.DailyRewardRemote = nil
    ctx.SessionRewardRemote = nil

    task.spawn(function()
        local rf = ReplicatedStorage:WaitForChild("GameRemoteFunctions", 10)
        if rf then
            ctx.SellRemote = rf:WaitForChild("SellAllFishFunction", 10)
            ctx.DailyRewardRemote = rf:WaitForChild("CollectDailyRewardFunction", 10)
            ctx.SessionRewardRemote = rf:WaitForChild("CollectSessionRewardFunctionEvent", 10)
        end
    end)

    local function claimDailyReward()
        if not ctx.DailyRewardRemote then
            return false, "Daily reward remote not loaded"
        end
        local ok, a, b = pcall(function()
            return ctx.DailyRewardRemote:InvokeServer()
        end)
        if not ok then
            return false, tostring(a)
        end
        return a, b
    end
    ctx.claimDailyReward = claimDailyReward

    local function claimSessionReward()
        local rf = game:GetService("ReplicatedStorage"):FindFirstChild("GameRemoteFunctions")
        if not rf then
            return false, "GameRemoteFunctions folder not found"
        end

        local remote = rf:FindFirstChild("CollectSessionRewardFunctionEvent")
            or rf:FindFirstChild("CollectSessionRewardFunction")
            or rf:FindFirstChild("CollectSessionReward")

        if not remote then
            local names = {}
            for _, child in ipairs(rf:GetChildren()) do
                if string.find(string.lower(child.Name), "session") then
                    table.insert(names, child.Name .. " [" .. child.ClassName .. "]")
                end
            end
            local found = #names > 0 and table.concat(names, ", ") or "none with 'session'"
            return false, "Remote not found. Matches: " .. found
        end

        local claimed = 0
        local skipped = 0
        for slot = 1, 12 do
            local ok, result = pcall(function()
                if remote:IsA("RemoteFunction") then
                    return remote:InvokeServer(slot)
                elseif remote:IsA("RemoteEvent") then
                    remote:FireServer(slot)
                    return "fired"
                end
            end)
            if ok and result then
                claimed = claimed + 1
                log("Session slot " .. slot .. ": claimed", THEME.success)
            else
                skipped = skipped + 1
                log("Session slot " .. slot .. ": on cooldown", THEME.dim)
            end
            task.wait(1)
        end
        if claimed > 0 then
            return true, "Claimed " .. claimed .. "/12 (skipped " .. skipped .. ")"
        end
        return false, "All slots on cooldown (" .. skipped .. "/12)"
    end
    ctx.claimSessionReward = claimSessionReward

    local function performSell()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then
            return false, "No HumanoidRootPart found"
        end

        local char = lp.Character
        local isFishing = false
        local rodTool = nil

        if char then
            for _, obj in ipairs(char:GetChildren()) do
                if obj:IsA("Tool") and obj:FindFirstChild("Cast") then
                    rodTool = obj
                    break
                end
            end
        end

        if rodTool then
            local isCasting = rodTool:GetAttribute("IsCasting")
            local baitInWater = rodTool:GetAttribute("BaitLandedInWater")
            if isCasting == true or baitInWater == true then
                isFishing = true
            end
        end

        if isFishing then
            return false, "Cannot sell while casting or bait is in water"
        end

        local shopPart = nil
        local world = workspace:FindFirstChild("World")
        if world then
            for _, mapName in ipairs({ "Map_01", "Map_02", "Map_03" }) do
                local currentMap = world:FindFirstChild(mapName)
                if currentMap then
                    local s = currentMap:FindFirstChild("Asset")
                    if s then s = s:FindFirstChild("ShopNPC") end
                    if s then s = s:FindFirstChild("FishShop") end
                    if s then
                        shopPart = s
                        break
                    end
                end
            end
        end

        if not shopPart then
            return false, "FishShop not found!"
        end

        local shopPivot = shopPart:GetPivot()
        local wasAutoTP = ctx.autoTPEnabled
        ctx.autoTPEnabled = false
        local oldCFrame = hrp.CFrame
        local oldAnchorPos = ctx.frozenAnchor and ctx.frozenAnchor.Position
        local targetPos = (shopPivot * CFrame.new(0, 3, 12)).Position

        hrp.CFrame = CFrame.new(targetPos)
        if ctx.frozenAnchor and ctx.frozenAnchor.Parent then
            ctx.frozenAnchor.Position = targetPos
        end

        task.wait(0.3)

        local result
        local sold = false
        local success, err = pcall(function()
            if ctx.SellRemote then
                if ctx.SellRemote:IsA("RemoteFunction") then
                    result = ctx.SellRemote:InvokeServer(ctx.AUTO_SELL_RARITIES)
                    sold = true
                elseif ctx.SellRemote:IsA("RemoteEvent") then
                    ctx.SellRemote:FireServer(ctx.AUTO_SELL_RARITIES)
                    result = "Fired RemoteEvent Payload"
                    sold = true
                end
            end
        end)

        hrp.CFrame = oldCFrame
        if ctx.frozenAnchor and ctx.frozenAnchor.Parent and oldAnchorPos then
            ctx.frozenAnchor.Position = oldAnchorPos
        end
        ctx.autoTPEnabled = wasAutoTP

        if not success then
            return false, result or err
        end
        if not sold then
            -- Nothing was actually sold (remote nil or unexpected class) —
            -- don't report a false SUCCESS.
            return false, "Sell remote not available"
        end

        ctx.perfTotalSellValue = ctx.perfTotalSellValue + 1

        return true, result
    end
    ctx.performSell = performSell

    -- Sell interval input
    bind(gui.FishZone.SellIntervalInput.FocusLost, function()
        local val = tonumber(gui.FishZone.SellIntervalInput.Text)
        if val and val >= 10 then
            ctx.AUTO_SELL_INTERVAL = val
            log("Auto Sell interval: " .. val .. "s", THEME.dim)
        else
            gui.FishZone.SellIntervalInput.Text = tostring(ctx.AUTO_SELL_INTERVAL)
        end
    end)

    -- Set Auto Sell Fish to an explicit state (idempotent).
    ctx.setAutoSellFish = function(on)
        on = on and true or false
        if ctx.autoSellEnabled == on then return end
        ctx.autoSellEnabled = on
        if on then
            gui.FishZone.AutoSellBtn.Text = "Auto Sell Fish: ON"
            setBtnTone(gui.FishZone.AutoSellBtn, "success")
            log("Auto Sell: ON (interval " .. ctx.AUTO_SELL_INTERVAL .. "s)", THEME.success)
            task.spawn(function()
                while ctx.autoSellEnabled and not ctx.destroyed do
                    if ctx.SellRemote then
                        local ok, msg = performSell()
                        -- msg can be nil when the server returns no result (e.g.
                        -- nothing to sell) — log a friendly value instead of "nil".
                        log("Auto Sell executed: " .. tostring(msg or "ok"), ok and THEME.success or THEME.danger)
                    end
                    task.wait(ctx.AUTO_SELL_INTERVAL)
                end
            end)
        else
            gui.FishZone.AutoSellBtn.Text = "Auto Sell Fish: OFF"
            setBtnTone(gui.FishZone.AutoSellBtn, "warn")
            log("Auto Sell: OFF", THEME.dim)
        end
    end

    bind(gui.FishZone.AutoSellBtn.MouseButton1Click, function()
        ctx.setAutoSellFish(not ctx.autoSellEnabled)
    end)

    bind(gui.FishZone.SellNowBtn.MouseButton1Click, function()
        log("Sell Now: Attempting TP & sell...", THEME.warn)
        if not ctx.SellRemote then
            log("Sell Now: FAILED - remote not loaded", THEME.danger)
            return
        end
        local success, msg = performSell()
        if success then
            log("Sell Now: SUCCESS - " .. tostring(msg or "done"), THEME.success)
        else
            log("Sell Now: FAILED - " .. tostring(msg), THEME.danger)
        end
    end)

    -- Set Auto Claim Daily Reward to an explicit state (idempotent).
    ctx.setAutoClaimDaily = function(on)
        on = on and true or false
        if ctx.autoClaimDailyRewardEnabled == on then return end
        ctx.autoClaimDailyRewardEnabled = on
        updateRewardButtons()
        if on then
            log("Daily Reward: Auto-claim ON (every 1h)", THEME.success)
            task.spawn(function()
                while ctx.autoClaimDailyRewardEnabled and not ctx.destroyed do
                    local success, message = claimDailyReward()
                    if success then
                        log("Daily Reward: CLAIMED - " .. tostring(message), THEME.success)
                    else
                        log("Daily Reward: " .. tostring(message), THEME.dim)
                    end
                    task.wait(3600)
                end
            end)
        else
            log("Daily Reward: Auto-claim OFF", THEME.dim)
        end
    end

    if gui.Settings.AutoClaimDailyRewardBtn then
        bind(gui.Settings.AutoClaimDailyRewardBtn.MouseButton1Click, function()
            ctx.setAutoClaimDaily(not ctx.autoClaimDailyRewardEnabled)
        end)
    end

    -- Set Auto Claim Session Reward to an explicit state (idempotent).
    ctx.setAutoClaimSession = function(on)
        on = on and true or false
        if ctx.autoClaimSessionRewardEnabled == on then return end
        ctx.autoClaimSessionRewardEnabled = on
        updateRewardButtons()
        if on then
            log("Session Reward: Auto-claim ON (every 1h)", THEME.success)
            task.spawn(function()
                while ctx.autoClaimSessionRewardEnabled and not ctx.destroyed do
                    local success, message = claimSessionReward()
                    if success then
                        log("Session Reward: " .. tostring(message), THEME.success)
                    else
                        log("Session Reward: " .. tostring(message), THEME.dim)
                    end
                    task.wait(3600)
                end
            end)
        else
            log("Session Reward: Auto-claim OFF", THEME.dim)
        end
    end

    if gui.Settings.AutoClaimSessionRewardBtn then
        bind(gui.Settings.AutoClaimSessionRewardBtn.MouseButton1Click, function()
            ctx.setAutoClaimSession(not ctx.autoClaimSessionRewardEnabled)
        end)
    end

    -- ═══════════════════════════════════════════
    -- ANTI IDLE
    -- ═══════════════════════════════════════════
    local function enableAntiIdle()
        ctx.antiIdleEnabled = true
        local VirtualUser = game:GetService("VirtualUser")
        local success = pcall(function()
            if getconnections then
                for _, connection in pairs(getconnections(lp.Idled)) do
                    if connection["Disable"] then
                        connection["Disable"](connection)
                    elseif connection["Disconnect"] then
                        connection["Disconnect"](connection)
                    end
                end
            end
        end)
        if not success then
            local c = lp.Idled:Connect(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
            table.insert(ctx.antiIdleConnections, c)
        end
        gui.Settings.AntiIdleBtn.Text = "Anti Idle: ON"
        setBtnTone(gui.Settings.AntiIdleBtn, "success")
        log("Anti Idle: ON", THEME.success)
    end

    local function disableAntiIdle()
        ctx.antiIdleEnabled = false
        for _, c in ipairs(ctx.antiIdleConnections) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(ctx.antiIdleConnections)
        gui.Settings.AntiIdleBtn.Text = "Anti Idle: OFF"
        setBtnTone(gui.Settings.AntiIdleBtn, "warn")
        log("Anti Idle: OFF", THEME.dim)
    end

    -- Set Anti Idle to an explicit state (idempotent).
    ctx.setAntiIdle = function(on)
        on = on and true or false
        if ctx.antiIdleEnabled == on then return end
        if on then
            enableAntiIdle()
        else
            disableAntiIdle()
        end
    end

    if gui.Settings.AntiIdleBtn then
        bind(gui.Settings.AntiIdleBtn.MouseButton1Click, function()
            ctx.setAntiIdle(not ctx.antiIdleEnabled)
        end)
    end

    -- ═══════════════════════════════════════════
    -- AUTO-RECONNECT (works for private servers)
    -- ═══════════════════════════════════════════
    ctx.autoReconnectEnabled = false
    local savedJobId = game.JobId
    local savedPlaceId = game.PlaceId

    local function attemptReconnect()
        pcall(function()
            local TeleportService = game:GetService("TeleportService")
            TeleportService:TeleportToPlaceInstance(savedPlaceId, savedJobId, lp)
        end)
    end
    ctx.attemptReconnect = attemptReconnect

    -- Listen for kick/disconnect. Tracked in ctx.connections so destroyAll
    -- disconnects it on unload.
    task.spawn(function()
        local conn = ctx.bind(lp.OnTeleport, function(state)
            if state == Enum.TeleportState.Failed and ctx.autoReconnectEnabled then
                task.wait(5)
                attemptReconnect()
            end
        end)
        -- If the script was already unloaded before this spawn ran, undo it.
        if ctx.destroyed then
            pcall(function() conn:Disconnect() end)
        end
    end)


    -- ═══════════════════════════════════════════
    -- WEBHOOK & PERFORMANCE MONITOR
    -- ═══════════════════════════════════════════
    ctx.webhookEnabled = config.Webhook and config.Webhook.Enabled or false
    ctx.webhookURL = config.Webhook and config.Webhook.URL or ""
    ctx.webhookLogRarities = config.Webhook and config.Webhook.LogRarities or {"Ancient"}
    ctx.webhookLogSells = config.Webhook and config.Webhook.LogSells or false

    local function shouldLogRarity(rarity)
        for _, r in ipairs(ctx.webhookLogRarities) do
            if string.lower(r) == string.lower(tostring(rarity)) then
                return true
            end
        end
        return false
    end
    ctx.shouldLogRarity = shouldLogRarity

    local function sendWebhookRaw(payload)
        if not ctx.webhookEnabled or ctx.webhookURL == "" then return end
        task.spawn(function()
            local ok, err = pcall(function()
                local HttpService = game:GetService("HttpService")
                local data = HttpService:JSONEncode(payload)
                local request = (syn and syn.request) or (http and http.request) or http_request or request
                if request then
                    request({
                        Url = ctx.webhookURL,
                        Method = "POST",
                        Headers = {["Content-Type"] = "application/json"},
                        Body = data,
                    })
                end
            end)
            if not ok then
                log("Webhook error: " .. tostring(err), THEME.danger)
            end
        end)
    end
    ctx.sendWebhookRaw = sendWebhookRaw

    local function sendWebhook(title, description, color)
        sendWebhookRaw({
            embeds = {{
                title = title,
                description = description,
                color = color or 10181631,
                thumbnail = {url = "https://tr.rbxcdn.com/180DAY-0250e05e2ec3e54faf2791022401a956/150/150/Image/Webp/noFilter"},
                footer = {text = "LyraHub • " .. lp.Name .. " • " .. os.date("%m/%d/%Y %I:%M %p")},
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }}
        })
    end
    ctx.sendWebhook = sendWebhook

    local function webhookFishCaught(fishName, rarity, weight, price)
        -- Use ctx.shouldLogRarity (not the local captured at definition time) so
        -- the Settings webhook rarity toggles apply to fishing notifications too.
        if not ctx.shouldLogRarity(rarity) then return end
        local priceStr = price and ("Rp." .. tostring(math.floor(tonumber(price) or 0))) or "?"
        local weightStr = weight and (tostring(weight) .. " Kg") or "?"
        local colors = {ancient = 16711680, mythic = 16753920, legend = 16766720, epic = 10494192, secret = 10040115, rare = 3447003}
        local c = colors[string.lower(tostring(rarity))] or 10181631

        sendWebhookRaw({
            embeds = {{
                title = "LyraHub Fish caught!",
                description = "Congrats! **" .. lp.Name .. "** You obtained new **" .. tostring(rarity) .. "** here for full detail fish :",
                color = c,
                thumbnail = {url = "https://tr.rbxcdn.com/180DAY-0250e05e2ec3e54faf2791022401a956/150/150/Image/Webp/noFilter"},
                fields = {
                    {name = "Name Fish :", value = "```" .. tostring(fishName) .. "```", inline = false},
                    {name = "Rarity :", value = "```" .. tostring(rarity) .. "```", inline = false},
                    {name = "Weight :", value = "```" .. weightStr .. "```", inline = false},
                    {name = "Sell Price :", value = "```" .. priceStr .. "```", inline = false},
                },
                footer = {text = "LyraHub • " .. lp.Name .. " • " .. os.date("%m/%d/%Y %I:%M %p")},
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }}
        })
    end
    ctx.webhookFishCaught = webhookFishCaught

    local function formatNumber(n)
        n = tonumber(n) or 0
        if n >= 1e12 then return string.format("%.1fT", n / 1e12)
        elseif n >= 1e9 then return string.format("%.1fB", n / 1e9)
        elseif n >= 1e6 then return string.format("%.1fM", n / 1e6)
        elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
        else return tostring(math.floor(n))
        end
    end
    ctx.formatNumber = formatNumber

    local function updatePerfMonitor()
        local totalCaught = 0
        for _, count in pairs(ctx.perfRarityCounts) do
            totalCaught = totalCaught + count
        end

        -- Earnings per hour calculation
        local elapsed = tick() - ctx.perfStartTime
        local earningsPerHour = 0
        if elapsed > 0 then
            earningsPerHour = (ctx.perfTotalEarnings / elapsed) * 3600
        end

        pcall(function()
            gui.FishZone.FishTotalLbl.Text = "Total Fish: " .. tostring(totalCaught) .. " | Rp/hr: " .. formatNumber(earningsPerHour)
        end)

        local mythic = ctx.perfRarityCounts["Mythic"] or 0
        local legend = ctx.perfRarityCounts["Legend"] or 0
        local epic = ctx.perfRarityCounts["Epic"] or 0
        local rare = ctx.perfRarityCounts["Rare"] or 0
        local uncommon = ctx.perfRarityCounts["Uncommon"] or 0
        local common = ctx.perfRarityCounts["Common"] or 0
        local ancient = ctx.perfRarityCounts["Ancient"] or 0

        local statsText = "Mythic: " .. mythic .. " | Legend: " .. legend .. " | Epic: " .. epic
            .. "\nRare: " .. rare .. " | Uncommon: " .. uncommon .. " | Common: " .. common
        if ancient > 0 then
            statsText = "Ancient: " .. ancient .. "\n" .. statsText
        end
        statsText = statsText .. "\nTotal Earnings: Rp " .. formatNumber(ctx.perfTotalEarnings)

        pcall(function()
            gui.FishZone.FishRarityStats.Text = statsText
        end)
    end
    ctx.updatePerfMonitor = updatePerfMonitor

    -- ═══════════════════════════════════════════
    -- SETTINGS SAVE/LOAD (local file persistence)
    -- ═══════════════════════════════════════════
    local SETTINGS_FILE = "LyraHub_Settings.json"

    -- Sell rarity state
    ctx.sellRarities = {}
    for _, r in ipairs(ctx.AUTO_SELL_RARITIES) do
        ctx.sellRarities[r] = true
    end

    -- Webhook rarity state
    ctx.webhookRarityState = {}
    for _, r in ipairs(ctx.webhookLogRarities) do
        ctx.webhookRarityState[r] = true
    end

    local function getActiveSellRarities()
        local list = {}
        for r, on in pairs(ctx.sellRarities) do
            if on then table.insert(list, r) end
        end
        return list
    end
    ctx.getActiveSellRarities = getActiveSellRarities

    local function getActiveWebhookRarities()
        local list = {}
        for r, on in pairs(ctx.webhookRarityState) do
            if on then table.insert(list, r) end
        end
        return list
    end
    ctx.getActiveWebhookRarities = getActiveWebhookRarities

    -- Override shouldLogRarity to use dynamic state
    ctx.shouldLogRarity = function(rarity)
        return ctx.webhookRarityState[tostring(rarity)] == true
    end

    local function updateSellRarityUI()
        for rarity, btn in pairs(gui.FishZone.SellRarityButtons) do
            if ctx.sellRarities[rarity] then
                setBtnTone(btn, "success")
                btn.BackgroundTransparency = 0.2
            else
                setBtnTone(btn, "panel")
                btn.BackgroundTransparency = 0.6
            end
        end
    end
    ctx.updateSellRarityUI = updateSellRarityUI

    local function updateWebhookRarityUI()
        for rarity, btn in pairs(gui.Settings.WebhookRarityButtons) do
            if ctx.webhookRarityState[rarity] then
                btn.BackgroundColor3 = THEME.accent
                btn.BackgroundTransparency = 0.2
                btn.TextColor3 = Color3.new(1, 1, 1)
            else
                btn.BackgroundColor3 = THEME.panel2
                btn.BackgroundTransparency = 0.6
                btn.TextColor3 = THEME.dim
            end
        end
    end
    ctx.updateWebhookRarityUI = updateWebhookRarityUI

    -- Bind sell rarity toggles
    for rarity, btn in pairs(gui.FishZone.SellRarityButtons) do
        bind(btn.MouseButton1Click, function()
            ctx.sellRarities[rarity] = not ctx.sellRarities[rarity]
            updateSellRarityUI()
            ctx.AUTO_SELL_RARITIES = getActiveSellRarities()
        end)
    end

    -- Bind webhook rarity toggles
    for rarity, btn in pairs(gui.Settings.WebhookRarityButtons) do
        bind(btn.MouseButton1Click, function()
            ctx.webhookRarityState[rarity] = not ctx.webhookRarityState[rarity]
            updateWebhookRarityUI()
            ctx.webhookLogRarities = getActiveWebhookRarities()
        end)
    end

    -- NOTE: The old "Save All Settings"/"Load Config" button pair was removed —
    -- settings now persist through Saved Profiles (modules/SettingsProfiles.lua).
    -- The last saved/loaded profile auto-restores on the next run.

    local function profileStatus(msg, color)
        local lbl = gui.Settings.ProfileStatus
        if lbl and lbl.Parent then
            lbl.Text = msg
            lbl.TextColor3 = color or THEME.dim
        end
    end

    local function loadSettings()
        local ok, result = pcall(function()
            if isfile and isfile(SETTINGS_FILE) then
                local raw = readfile(SETTINGS_FILE)
                local HttpService = game:GetService("HttpService")
                return HttpService:JSONDecode(raw)
            end
            return nil
        end)
        if ok and result then
            if result.webhookURL then
                ctx.webhookURL = result.webhookURL
                gui.Settings.WebhookInput.Text = ctx.webhookURL
            end
            if result.webhookEnabled ~= nil then
                ctx.webhookEnabled = result.webhookEnabled
            end
            if result.webhookLogSells ~= nil then
                ctx.webhookLogSells = result.webhookLogSells
            end
            if result.webhookRarities then
                ctx.webhookRarityState = {}
                for _, r in ipairs(result.webhookRarities) do
                    ctx.webhookRarityState[r] = true
                end
                ctx.webhookLogRarities = result.webhookRarities
            end
            if result.sellRarities then
                ctx.sellRarities = {}
                for _, r in ipairs(result.sellRarities) do
                    ctx.sellRarities[r] = true
                end
                ctx.AUTO_SELL_RARITIES = result.sellRarities
            end
            if result.sellInterval then
                ctx.AUTO_SELL_INTERVAL = tonumber(result.sellInterval) or ctx.AUTO_SELL_INTERVAL
                gui.FishZone.SellIntervalInput.Text = tostring(ctx.AUTO_SELL_INTERVAL)
            end

            -- Mining: sell rarities + interval
            if result.oreSellRarities then
                ctx.oreSellRarities = {}
                for _, r in ipairs(result.oreSellRarities) do
                    ctx.oreSellRarities[r] = true
                end
                if ctx.updateOreSellRarityUI then ctx.updateOreSellRarityUI() end
            end
            if result.oreSellInterval and gui.Mining then
                ctx.ORE_SELL_INTERVAL = tonumber(result.oreSellInterval) or ctx.ORE_SELL_INTERVAL
                gui.Mining.SellIntervalInput.Text = tostring(ctx.ORE_SELL_INTERVAL)
            end

            -- Mining toggles
            if result.autoMineHotspotOnly ~= nil then
                ctx.autoMineHotspotOnly = result.autoMineHotspotOnly
                if ctx.updateHotspotBtnUI then ctx.updateHotspotBtnUI() end
            end
            if result.autoMineTPEnabled ~= nil then
                ctx.autoMineTPEnabled = result.autoMineTPEnabled
                if ctx.updateMineTPBtnUI then ctx.updateMineTPBtnUI() end
            end
            if result.mineESPOn ~= nil then
                ctx.mineESPOn = result.mineESPOn
                if gui.Mining then
                    if ctx.mineESPOn then
                        gui.Mining.ESPBtn.Text = "Hotspot ESP: ON"
                        setBtnTone(gui.Mining.ESPBtn, "success")
                    else
                        gui.Mining.ESPBtn.Text = "Hotspot ESP: OFF"
                        setBtnTone(gui.Mining.ESPBtn, "warn")
                    end
                end
            end

            -- Hotkeys persistence
            if result.keys and type(result.keys) == "table" then
                if result.keys.HideUI and Enum.KeyCode[result.keys.HideUI] then
                    ctx.config.Keys.HideUI = Enum.KeyCode[result.keys.HideUI]
                    ctx.HIDE_KEY = Enum.KeyCode[result.keys.HideUI]
                    if gui.Settings.HideKeyLbl then
                        gui.Settings.HideKeyLbl.Text = "Hide/Show UI: " .. result.keys.HideUI
                    end
                end
            end

            -- Settings tab: Anti-Idle / Auto Claim toggles are restored by calling
            -- the same enable logic used by their buttons (defined earlier in this scope).
            if result.antiIdleEnabled and not ctx.antiIdleEnabled then
                enableAntiIdle()
            end
            -- Anti AFK is applied by modules/antiafk.lua, which reads
            -- ctx.antiAfkEnabled when it loads (after this runs).
            if result.antiAfkEnabled ~= nil then
                ctx.antiAfkEnabled = result.antiAfkEnabled
            end
            if result.autoClaimDailyRewardEnabled and not ctx.autoClaimDailyRewardEnabled then
                ctx.autoClaimDailyRewardEnabled = true
                updateRewardButtons()
                log("Daily Reward: Auto-claim ON (restored, every 1h)", THEME.success)
                task.spawn(function()
                    while ctx.autoClaimDailyRewardEnabled and not ctx.destroyed do
                        local success, message = claimDailyReward()
                        if success then
                            log("Daily Reward: CLAIMED - " .. tostring(message), THEME.success)
                        else
                            log("Daily Reward: " .. tostring(message), THEME.dim)
                        end
                        task.wait(3600)
                    end
                end)
            end
            if result.autoClaimSessionRewardEnabled and not ctx.autoClaimSessionRewardEnabled then
                ctx.autoClaimSessionRewardEnabled = true
                updateRewardButtons()
                log("Session Reward: Auto-claim ON (restored, every 1h)", THEME.success)
                task.spawn(function()
                    while ctx.autoClaimSessionRewardEnabled and not ctx.destroyed do
                        local success, message = claimSessionReward()
                        if success then
                            log("Session Reward: " .. tostring(message), THEME.success)
                        else
                            log("Session Reward: " .. tostring(message), THEME.dim)
                        end
                        task.wait(3600)
                    end
                end)
            end

            -- Auto Clicker (Fun tab): CPS + keybind
            if result.clickCPS then
                ctx.clickCPS = tonumber(result.clickCPS) or ctx.clickCPS
                ctx.clickDelay = 1 / ctx.clickCPS
                if ctx.updateClickerSliderUI then ctx.updateClickerSliderUI() end
            end
            if result.toggleKey and Enum.KeyCode[result.toggleKey] then
                ctx.TOGGLE_KEY = Enum.KeyCode[result.toggleKey]
                if ctx.updateKeybindUI then ctx.updateKeybindUI() end
            end

            -- Load mining/fishing stats
            if result.perfRarityCounts and type(result.perfRarityCounts) == "table" then
                ctx.perfRarityCounts = result.perfRarityCounts
            end
            if result.perfTotalEarnings then
                ctx.perfTotalEarnings = tonumber(result.perfTotalEarnings) or 0
            end
            if result.perfCatchCount then
                ctx.perfCatchCount = tonumber(result.perfCatchCount) or 0
            end
            if result.perfMinedCount then
                ctx.perfMinedCount = tonumber(result.perfMinedCount) or 0
            end
            if result.perfGachaCount then
                ctx.perfGachaCount = tonumber(result.perfGachaCount) or 0
            end
            gui.Settings.WebhookToggleBtn.Text = ctx.webhookEnabled and "Webhook: ON" or "Webhook: OFF"
            setBtnTone(gui.Settings.WebhookToggleBtn, ctx.webhookEnabled and "success" or "panel")
            updateSellRarityUI()
            updateWebhookRarityUI()
            log("Settings loaded", THEME.dim)
            profileStatus("Loaded saved settings from " .. SETTINGS_FILE, THEME.success)
        else
            profileStatus("No saved settings found — save a profile", THEME.dim)
        end
    end
    ctx.loadSettings = loadSettings

    -- Webhook toggle button
    bind(gui.Settings.WebhookToggleBtn.MouseButton1Click, function()
        ctx.webhookEnabled = not ctx.webhookEnabled
        gui.Settings.WebhookToggleBtn.Text = ctx.webhookEnabled and "Webhook: ON" or "Webhook: OFF"
        setBtnTone(gui.Settings.WebhookToggleBtn, ctx.webhookEnabled and "success" or "panel")
        log("Webhook: " .. (ctx.webhookEnabled and "ON" or "OFF"), ctx.webhookEnabled and THEME.success or THEME.dim)
    end)

    -- Test webhook button
    bind(gui.Settings.WebhookTestBtn.MouseButton1Click, function()
        ctx.webhookURL = gui.Settings.WebhookInput.Text
        if ctx.webhookURL == "" then
            log("Webhook test: No URL set!", THEME.danger)
            return
        end
        local oldEnabled = ctx.webhookEnabled
        ctx.webhookEnabled = true
        sendWebhookRaw({
            embeds = {{
                title = "🧪 LyraHub Webhook Test",
                description = "Congrats! **" .. lp.Name .. "** your webhook is working!",
                color = 10181631,
                thumbnail = {url = "https://tr.rbxcdn.com/180DAY-0250e05e2ec3e54faf2791022401a956/150/150/Image/Webp/noFilter"},
                fields = {
                    {name = "Status :", value = "```Connected```", inline = true},
                    {name = "Log Rarities :", value = "```" .. table.concat(getActiveWebhookRarities(), ", ") .. "```", inline = false},
                },
                footer = {text = "LyraHub • " .. lp.Name .. " • " .. os.date("%m/%d/%Y %I:%M %p")},
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            }}
        })
        ctx.webhookEnabled = oldEnabled
        log("Webhook test sent!", THEME.success)
    end)

    -- Hotkey rebind listeners
    if gui.Settings.HideUIKeybind and gui.Settings.HideUIKeybind.OnChanged then
        gui.Settings.HideUIKeybind.OnChanged(function(keyCode)
            if typeof(keyCode) == "EnumItem" then
                ctx.config.Keys.HideUI = keyCode
                ctx.HIDE_KEY = keyCode
                local keyName = tostring(keyCode):gsub("Enum.KeyCode.", "")
                if gui.Settings.HideKeyLbl then
                    gui.Settings.HideKeyLbl.Text = "Hide/Show UI: " .. keyName
                end
            end
        end)
    end

    -- Webhook URL input
    bind(gui.Settings.WebhookInput.FocusLost, function()
        ctx.webhookURL = gui.Settings.WebhookInput.Text
    end)

    -- Auto-load settings on start (last saved profile, stored by
    -- modules/settingsintegration.lua, is auto-restored by that module).
    loadSettings()
    updateSellRarityUI()
    updateWebhookRarityUI()

    -- About tab: copy saweria link
    bind(gui.About.CopySaweriaBtn.MouseButton1Click, function()
        pcall(function()
            setclipboard("https://saweria.co/ahzencal")
        end)
        gui.About.CopySaweriaBtn.Text = "Copied!"
        setBtnTone(gui.About.CopySaweriaBtn, "success")
        task.delay(2, function()
            if gui.About.CopySaweriaBtn and gui.About.CopySaweriaBtn.Parent then
                gui.About.CopySaweriaBtn.Text = "Copy"
                setBtnTone(gui.About.CopySaweriaBtn, "accent")
            end
        end)
    end)

    -- ═══════════════════════════════════════════
    -- SAFETY & FAILSAFE SYSTEMS
    -- ═══════════════════════════════════════════
    local function setupSafetyFeatures()
        local safetyConfig = ctx.config.Safety or {}

        -- Staff / Admin Detector
        if safetyConfig.AdminDetector then
            local function checkPlayer(player)
                if player == lp then return end
                task.spawn(function()
                    local isStaff = false
                    pcall(function()
                        if player:GetRankInGroup(player.Parent == game:GetService("Players") and game.CreatorId or 0) > 100 then
                            isStaff = true
                        end
                    end)
                    if not isStaff and player.Character then
                        local tag = player.Character:FindFirstChild("AdminTag") or player.Character:FindFirstChild("ModTag")
                        if tag then isStaff = true end
                    end
                    if isStaff then
                        log("⚠️ Staff/Admin detected: " .. player.Name, THEME.danger)
                    end
                end)
            end
            for _, player in ipairs(Players:GetPlayers()) do
                checkPlayer(player)
            end
            Players.PlayerAdded:Connect(checkPlayer)
        end
    end
    task.spawn(setupSafetyFeatures)

    -- ═══════════════════════════════════════════
    -- SESSION STATS UPTIME LOOP
    -- ═══════════════════════════════════════════
    local startTime = os.time()
    task.spawn(function()
        while not ctx.destroyed do
            local elapsed = os.time() - startTime
            local hrs = math.floor(elapsed / 3600)
            local mins = math.floor((elapsed % 3600) / 60)
            local secs = elapsed % 60
            local timeStr = string.format("%02d:%02d:%02d", hrs, mins, secs)

            if gui.About and gui.About.DashSessionTime then
                gui.About.DashSessionTime.Text = "Uptime: " .. timeStr
            end
            if gui.About and gui.About.DashEarnings then
                gui.About.DashEarnings.Text = "Ropiah Earned: " .. tostring(ctx.perfTotalEarnings or 0)
            end
            if gui.About and gui.About.DashActions then
                local catches = ctx.perfCatchCount or 0
                local mined = ctx.perfMinedCount or 0
                local gachas = ctx.perfGachaCount or 0
                gui.About.DashActions.Text = string.format("Catches: %d  |  Mined: %d  |  Gachas: %d", catches, mined, gachas)
            end
            task.wait(1)
        end
    end)

    return ctx
end
