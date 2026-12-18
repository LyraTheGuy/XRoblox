-- BuildABeehive/gui.lua
-- LockedInFishing-style layout: dark rounded window, 52px top bar, 160px
-- sidebar with pill tabs, card-based pages and pill/row controls.
-- Keeps the full external contract (Stats.*, ActionStats.*, CollectButton,
-- *IntervalInput, FlowerCheckListHost, MinimizedPanel, ...) so core/modules
-- stay intact.

return function(config, components)
    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer

    local shared = components.shared
    local theme = config.Theme or {}
    local W, H = config.Window.Size.X, config.Window.Size.Y

    if _G.__BuildABeehive_Destroy then
        pcall(_G.__BuildABeehive_Destroy)
    end
    _G.__BuildABeehive_Destroy = nil

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "BuildABeehive_GUI"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 999
    pcall(function()
        screenGui.Parent = game:GetService("CoreGui")
    end)
    if not screenGui.Parent then
        screenGui.Parent = lp:WaitForChild("PlayerGui")
    end

    local function label(opts)
        local l = Instance.new("TextLabel")
        l.Size = opts.Size or UDim2.new(0, 200, 0, 20)
        l.Position = opts.Position or UDim2.new(0, 0, 0, 0)
        l.AnchorPoint = opts.AnchorPoint or Vector2.new(0, 0)
        l.BackgroundTransparency = 1
        l.Text = opts.Text or ""
        l.TextColor3 = opts.Color or theme.text
        l.Font = opts.Font or Enum.Font.Gotham
        l.TextSize = opts.TextSize or 12
        l.TextXAlignment = opts.TextXAlignment or Enum.TextXAlignment.Left
        l.TextYAlignment = opts.TextYAlignment or Enum.TextYAlignment.Center
        l.ZIndex = opts.ZIndex or 2
        l.TextWrapped = opts.Wrapped or false
        if opts.TextTruncate then l.TextTruncate = opts.TextTruncate end
        if opts.LayoutOrder then l.LayoutOrder = opts.LayoutOrder end
        if opts.Visible ~= nil then l.Visible = opts.Visible end
        l.Parent = opts.Parent
        return l
    end

    local function card(parent, pos, size, order)
        local f = Instance.new("Frame")
        f.Position = pos
        f.Size = size
        if order then f.LayoutOrder = order end
        f.BackgroundColor3 = theme.panel
        f.BackgroundTransparency = 0.08
        f.BorderSizePixel = 0
        f.ZIndex = 2
        f.Parent = parent
        shared.corner(f, UDim.new(0, 10))
        shared.stroke(f, theme.divider or theme.panel2, 1, 0.5)
        return f
    end

    local function sectionHeader(parent, text, subText, rightInset)
        local bar = Instance.new("Frame")
        bar.Size = UDim2.fromOffset(3, 16)
        bar.Position = UDim2.fromOffset(0, 5)
        bar.BackgroundColor3 = theme.accent
        bar.BorderSizePixel = 0
        bar.ZIndex = 3
        bar.Parent = parent
        shared.corner(bar, UDim.new(1, 0))
        local width = -(12 + (rightInset or 0))

        label({
            Parent = parent, Text = text, Position = UDim2.fromOffset(12, 2),
            Size = UDim2.new(1, width, 0, 22), TextSize = 16, Font = Enum.Font.GothamBold,
            Color = theme.text,
        })
        if subText then
            label({
                Parent = parent, Text = subText, Position = UDim2.fromOffset(12, 24),
                Size = UDim2.new(1, width, 0, 14), TextSize = 10, Color = theme.dim,
            })
        end
    end

    -- ═══════════════════════════════════════════
    -- MAIN WINDOW
    -- ═══════════════════════════════════════════
    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.fromOffset(W, H)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.BackgroundColor3 = theme.bg or Color3.fromRGB(12, 12, 12)
    main.BorderSizePixel = 0
    main.ZIndex = 2
    main.ClipsDescendants = true
    main.Parent = screenGui
    shared.corner(main, UDim.new(0, 14))
    shared.stroke(main, theme.divider or theme.panel2, 1, 0.85)
    shared.glow(main, theme.glow or theme.accent, 3, 0.92)
    shared.gradient(main, theme.bg, theme.bg2, 90)

    local shadow = shared.shadow(main)

    -- ═══════════════════════════════════════════
    -- TOP BAR (52px)
    -- ═══════════════════════════════════════════
    local topBar = Instance.new("Frame")
    topBar.Name = "TopBar"
    topBar.Size = UDim2.new(1, 0, 0, 52)
    topBar.BackgroundColor3 = theme.topbar or theme.bg2
    topBar.BorderSizePixel = 0
    topBar.ZIndex = 3
    topBar.Parent = main
    shared.corner(topBar, UDim.new(0, 14))

    local topLine = Instance.new("Frame")
    topLine.Size = UDim2.new(1, 0, 0, 1)
    topLine.Position = UDim2.new(0, 0, 1, -1)
    topLine.BackgroundColor3 = theme.divider or theme.panel2
    topLine.BackgroundTransparency = 0.4
    topLine.BorderSizePixel = 0
    topLine.ZIndex = 4
    topLine.Parent = topBar

    local logo = Instance.new("Frame")
    logo.Size = UDim2.fromOffset(9, 9)
    logo.Position = UDim2.fromOffset(18, 22)
    logo.BackgroundColor3 = theme.accent
    logo.BorderSizePixel = 0
    logo.ZIndex = 4
    logo.Parent = topBar
    shared.corner(logo, UDim.new(1, 0))
    shared.glow(logo, theme.glow or theme.accent, 2, 0.45)

    label({
        Parent = topBar, Text = config.Window.Title, Position = UDim2.fromOffset(36, 10),
        Size = UDim2.fromOffset(320, 18), TextSize = 14, Font = Enum.Font.GothamBold,
        Color = theme.text, ZIndex = 4,
    })
    label({
        Parent = topBar, Text = string.upper(config.Window.Subtitle or ""), Position = UDim2.fromOffset(36, 28),
        Size = UDim2.fromOffset(340, 12), TextSize = 8, Font = Enum.Font.GothamBold,
        Color = theme.faint or theme.dim, ZIndex = 4,
    })

    local minBtn = components.button({
        Parent = topBar, Size = UDim2.fromOffset(28, 26), Position = UDim2.new(1, -72, 0, 13),
        Text = "—", TextSize = 12, Color = theme.panel2, TextColor = theme.text,
        HoverColor = theme.accent2, CornerRadius = UDim.new(0, 8), ZIndex = 6, Glow = false,
    })
    local closeBtn = components.button({
        Parent = topBar, Size = UDim2.fromOffset(28, 26), Position = UDim2.new(1, -40, 0, 13),
        Text = "✕", TextSize = 11, Color = theme.danger:Lerp(theme.panel, 0.72), TextColor = theme.danger,
        HoverColor = theme.danger:Lerp(theme.panel, 0.4), CornerRadius = UDim.new(0, 8), ZIndex = 6, Glow = false,
    })

    local dragHit = Instance.new("TextButton")
    dragHit.Name = "DragHit"
    dragHit.Size = UDim2.new(1, -96, 1, 0)
    dragHit.BackgroundTransparency = 1
    dragHit.Text = ""
    dragHit.AutoButtonColor = false
    dragHit.BorderSizePixel = 0
    dragHit.ZIndex = 5
    dragHit.Parent = topBar

    -- ═══════════════════════════════════════════
    -- SIDEBAR
    -- ═══════════════════════════════════════════
    local sidebar = Instance.new("Frame")
    sidebar.Name = "Sidebar"
    sidebar.Size = UDim2.new(0, 160, 1, -64)
    sidebar.Position = UDim2.new(0, 0, 0, 52)
    sidebar.BackgroundColor3 = theme.sidebar or theme.bg2
    sidebar.BorderSizePixel = 0
    sidebar.ZIndex = 2
    sidebar.Parent = main
    shared.corner(sidebar, UDim.new(0, 0))
    shared.stroke(sidebar, theme.divider or theme.panel2, 1, 0.35)

    label({
        Parent = sidebar, Text = "NAVIGATION", Position = UDim2.fromOffset(18, 16),
        Size = UDim2.new(1, -36, 0, 12), TextSize = 8, Font = Enum.Font.GothamBold,
        Color = theme.faint or theme.dim,
    })

    local tabButtons = {}
    local tabActive = {}
    local tabIndicators = {}

    local function makeTabButton(name, y)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -20, 0, 36)
        btn.Position = UDim2.fromOffset(10, y)
        btn.BackgroundColor3 = theme.panel2
        btn.BackgroundTransparency = 1
        btn.Text = name
        btn.TextColor3 = theme.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.ZIndex = 3
        btn.Parent = sidebar
        shared.corner(btn, UDim.new(0, 8))
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 14)
        pad.Parent = btn

        local indicator = Instance.new("Frame")
        indicator.Size = UDim2.fromOffset(3, 16)
        indicator.Position = UDim2.new(0, 0, 0.5, -8)
        indicator.BackgroundColor3 = theme.accent
        indicator.BackgroundTransparency = 1
        indicator.BorderSizePixel = 0
        indicator.ZIndex = 4
        indicator.Parent = btn
        shared.corner(indicator, UDim.new(1, 0))

        btn.MouseEnter:Connect(function()
            if not tabActive[btn] then
                shared.tween(btn, { TextColor3 = theme.text, BackgroundTransparency = 0.55 }, 0.12)
            end
        end)
        btn.MouseLeave:Connect(function()
            if not tabActive[btn] then
                shared.tween(btn, { TextColor3 = theme.dim, BackgroundTransparency = 1 }, 0.18)
            end
        end)

        tabButtons[name] = btn
        tabActive[btn] = false
        tabIndicators[name] = indicator
        return btn
    end

    local tabOverviewBtn = makeTabButton("Overview", 40)
    local tabActionsBtn = makeTabButton("Actions", 82)
    local tabBuyBtn = makeTabButton("Buy", 124)
    local tabSettingsBtn = makeTabButton("Settings", 166)

    -- Sidebar footer chip
    local sideChip = Instance.new("Frame")
    sideChip.Size = UDim2.new(1, -20, 0, 24)
    sideChip.Position = UDim2.new(0, 10, 1, -34)
    sideChip.BackgroundColor3 = theme.panel2
    sideChip.BackgroundTransparency = 0.5
    sideChip.BorderSizePixel = 0
    sideChip.ZIndex = 3
    sideChip.Parent = sidebar
    shared.corner(sideChip, UDim.new(1, 0))
    label({
        Parent = sideChip, Text = "v1.2 · LYRAHUB UI", Size = UDim2.new(1, 0, 1, 0),
        TextSize = 8, Font = Enum.Font.GothamBold, Color = theme.faint or theme.dim,
        TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4,
    })

    -- ═══════════════════════════════════════════
    -- CONTENT + TAB PAGES
    -- ═══════════════════════════════════════════
    local content = Instance.new("Frame")
    content.Name = "Content"
    content.Size = UDim2.new(1, -184, 1, -76)
    content.Position = UDim2.fromOffset(172, 64)
    content.BackgroundTransparency = 1
    content.ClipsDescendants = true
    content.ZIndex = 2
    content.Parent = main

    local overviewTab = Instance.new("Frame")
    overviewTab.Name = "OverviewTab"
    overviewTab.Size = UDim2.new(1, 0, 1, 0)
    overviewTab.BackgroundTransparency = 1
    overviewTab.ZIndex = 2
    overviewTab.Parent = content

    local actionsTab = Instance.new("Frame")
    actionsTab.Name = "ActionsTab"
    actionsTab.Size = UDim2.new(1, 0, 1, 0)
    actionsTab.BackgroundTransparency = 1
    actionsTab.Visible = false
    actionsTab.ZIndex = 2
    actionsTab.Parent = content

    local buyTab = Instance.new("Frame")
    buyTab.Name = "BuyTab"
    buyTab.Size = UDim2.new(1, 0, 1, 0)
    buyTab.BackgroundTransparency = 1
    buyTab.Visible = false
    buyTab.ZIndex = 2
    buyTab.Parent = content

    local settingsTab = Instance.new("ScrollingFrame")
    settingsTab.Name = "SettingsTab"
    settingsTab.Size = UDim2.new(1, 0, 1, 0)
    settingsTab.BackgroundTransparency = 1
    settingsTab.BorderSizePixel = 0
    settingsTab.Visible = false
    settingsTab.ScrollBarThickness = 4
    settingsTab.ScrollBarImageColor3 = theme.accent
    settingsTab.ScrollBarImageTransparency = 0.35
    settingsTab.CanvasSize = UDim2.new(0, 0, 0, 0)
    settingsTab.AutomaticCanvasSize = Enum.AutomaticSize.Y
    settingsTab.ZIndex = 2
    settingsTab.Parent = content

    local function applyTab(activeTab)
        local states = {
            Overview = activeTab == "Overview",
            Actions = activeTab == "Actions",
            Buy = activeTab == "Buy",
            Settings = activeTab == "Settings",
        }
        overviewTab.Visible = states.Overview
        actionsTab.Visible = states.Actions
        buyTab.Visible = states.Buy
        settingsTab.Visible = states.Settings

        for name, btn in pairs(tabButtons) do
            local active = states[name]
            tabActive[btn] = active
            shared.tween(btn, {
                BackgroundColor3 = active and theme.panel2 or theme.panel2,
                BackgroundTransparency = active and 0 or 1,
                TextColor3 = active and theme.text or theme.dim,
            }, 0.14)
            shared.tween(tabIndicators[name], { BackgroundTransparency = active and 0 or 1 }, 0.14)
        end
    end

    local function setTab(tabName)
        applyTab(tabName)
    end

    -- ═══════════════════════════════════════════
    -- OVERVIEW TAB
    -- ═══════════════════════════════════════════
    sectionHeader(overviewTab, "Overview", "Live session stats and total actions performed.", 134)

    local statusBadge = Instance.new("Frame")
    statusBadge.Size = UDim2.fromOffset(122, 28)
    statusBadge.AnchorPoint = Vector2.new(1, 0)
    statusBadge.Position = UDim2.new(1, 0, 0, 4)
    statusBadge.BackgroundColor3 = theme.panel2
    statusBadge.BackgroundTransparency = 0.1
    statusBadge.BorderSizePixel = 0
    statusBadge.ZIndex = 3
    statusBadge.Parent = overviewTab
    shared.corner(statusBadge, UDim.new(1, 0))
    shared.stroke(statusBadge, theme.divider or theme.panel2, 1, 0.5)

    local status = label({
        Parent = statusBadge, Text = "Status: OFF", Size = UDim2.new(1, 0, 1, 0),
        TextSize = 10, Font = Enum.Font.GothamBold, Color = theme.danger,
        TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4,
    })

    local statsFrame = card(overviewTab, UDim2.fromOffset(0, 52), UDim2.new(1, 0, 0, 164))
    local statsGrid = Instance.new("UIGridLayout")
    statsGrid.CellPadding = UDim2.new(0, 8, 0, 8)
    statsGrid.CellSize = UDim2.new(0.5, -4, 0, 70)
    statsGrid.SortOrder = Enum.SortOrder.LayoutOrder
    statsGrid.Parent = statsFrame

    local statsPadding = Instance.new("UIPadding")
    statsPadding.PaddingTop = UDim.new(0, 8)
    statsPadding.PaddingBottom = UDim.new(0, 8)
    statsPadding.PaddingLeft = UDim.new(0, 8)
    statsPadding.PaddingRight = UDim.new(0, 8)
    statsPadding.Parent = statsFrame

    local function makeStatCard(labelText, order, parent)
        local c = Instance.new("Frame")
        c.BackgroundColor3 = theme.panel2
        c.BackgroundTransparency = 0.35
        c.BorderSizePixel = 0
        c.LayoutOrder = order
        c.ZIndex = 3
        c.Parent = parent or statsFrame
        shared.corner(c, UDim.new(0, 8))
        shared.stroke(c, theme.divider or theme.panel2, 1, 0.5)
        local compact = parent ~= nil and parent ~= statsFrame

        local dot = Instance.new("Frame")
        dot.Size = UDim2.fromOffset(4, compact and 10 or 12)
        dot.Position = UDim2.fromOffset(10, compact and 10 or 12)
        dot.BackgroundColor3 = theme.accent
        dot.BorderSizePixel = 0
        dot.ZIndex = 4
        dot.Parent = c
        shared.corner(dot, UDim.new(1, 0))

        label({
            Parent = c, Text = labelText, Position = UDim2.fromOffset(20, compact and 8 or 10),
            Size = UDim2.new(1, -30, 0, compact and 12 or 14), TextSize = 8, Color = theme.dim,
            Font = Enum.Font.GothamBold, ZIndex = 4,
        })
        return label({
            Parent = c, Text = "0", Position = UDim2.fromOffset(10, compact and 23 or 32),
            Size = UDim2.new(1, -20, 0, compact and 17 or 26),
            TextSize = compact and 14 or 20, Font = Enum.Font.GothamBold, ZIndex = 4,
        })
    end

    local fpsValue = makeStatCard("FPS", 1)
    local pingValue = makeStatCard("PING", 2)
    local playerCountValue = makeStatCard("PLAYER COUNT", 3)
    local totalHiveValue = makeStatCard("TOTAL HIVE", 4)

    local actionCard = card(overviewTab, UDim2.fromOffset(0, 228), UDim2.new(1, 0, 0, 148))
    label({
        Parent = actionCard, Text = "ACTIONS PERFORMED", Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -110, 0, 16), TextSize = 9, Color = theme.accent2,
        Font = Enum.Font.GothamBold, ZIndex = 4,
    })

    local resetCountersBtn = components.button({
        Parent = actionCard, Size = UDim2.fromOffset(68, 22), Position = UDim2.new(1, -80, 0, 8),
        Text = "Reset", TextSize = 9, Color = theme.panel2, TextColor = theme.dim,
        HoverColor = theme.accent, CornerRadius = UDim.new(0, 6), ZIndex = 5, Glow = false,
    })

    local actionStatsFrame = Instance.new("Frame")
    actionStatsFrame.Size = UDim2.new(1, -20, 0, 100)
    actionStatsFrame.Position = UDim2.fromOffset(10, 38)
    actionStatsFrame.BackgroundTransparency = 1
    actionStatsFrame.ZIndex = 3
    actionStatsFrame.Parent = actionCard

    local actionStatsGrid = Instance.new("UIGridLayout")
    actionStatsGrid.CellPadding = UDim2.new(0, 8, 0, 8)
    actionStatsGrid.CellSize = UDim2.new(0.5, -4, 0, 44)
    actionStatsGrid.SortOrder = Enum.SortOrder.LayoutOrder
    actionStatsGrid.Parent = actionStatsFrame

    local collectVal = makeStatCard("COLLECTED", 1, actionStatsFrame)
    local sellVal = makeStatCard("SOLD", 2, actionStatsFrame)
    local auroraVal = makeStatCard("AURORA", 3, actionStatsFrame)
    local buySeedVal = makeStatCard("SEEDS BOUGHT", 4, actionStatsFrame)

    -- ═══════════════════════════════════════════
    -- ACTIONS TAB
    -- ═══════════════════════════════════════════
    sectionHeader(actionsTab, "Actions", "Each automation runs on its own interval.")

    -- Raw action buttons preserved for core.setButtonState (writes Text and
    -- BackgroundColor3). The visible state comes from a synced left accent bar.
    local function makeActionButton(shell, text, defaultColor)
        local accent = Instance.new("Frame")
        accent.Size = UDim2.new(0, 3, 1, -14)
        accent.Position = UDim2.new(0, 10, 0.5, 0)
        accent.AnchorPoint = Vector2.new(0, 0.5)
        accent.BackgroundColor3 = defaultColor
        accent.BorderSizePixel = 0
        accent.ZIndex = 5
        accent.Parent = shell
        shared.corner(accent, UDim.new(1, 0))
        shared.glow(accent, defaultColor, 2, 0.6)

        local button = Instance.new("TextButton")
        button.Size = UDim2.new(1, 0, 1, 0)
        button.BackgroundTransparency = 1
        button.AutoButtonColor = false
        button.BackgroundColor3 = defaultColor
        button.Text = text
        button.TextColor3 = theme.text
        button.Font = Enum.Font.GothamBold
        button.TextSize = 11
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.BorderSizePixel = 0
        button.ZIndex = 6
        button.Parent = shell

        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, 26)
        padding.PaddingRight = UDim.new(0, 12)
        padding.Parent = button

        button:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
            shared.tween(accent, { BackgroundColor3 = button.BackgroundColor3 }, 0.15)
        end)

        local scale = Instance.new("UIScale")
        scale.Parent = button
        button.MouseEnter:Connect(function()
            shared.tween(shell, { BackgroundColor3 = theme.panel }, 0.12)
            shared.tween(scale, { Scale = 1.015 }, 0.12)
        end)
        button.MouseLeave:Connect(function()
            shared.tween(shell, { BackgroundColor3 = theme.panel2 }, 0.18)
            shared.tween(scale, { Scale = 1 }, 0.18)
        end)
        button.MouseButton1Down:Connect(function()
            shared.tween(scale, { Scale = 0.98 }, 0.06)
        end)
        button.MouseButton1Up:Connect(function()
            shared.tween(scale, { Scale = 1 }, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        end)
        return button
    end

    local function makeActionCard(order, title, desc, placeholder, defaultVal)
        local c = card(actionsTab, UDim2.new(0, 0, 0, 54 + (order - 1) * 104), UDim2.new(1, 0, 0, 94), order)
        label({
            Parent = c, Text = title, Position = UDim2.fromOffset(14, 10),
            Size = UDim2.new(1, -190, 0, 18), TextSize = 12, Font = Enum.Font.GothamBold,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
        })
        label({
            Parent = c, Text = desc, Position = UDim2.fromOffset(14, 28),
            Size = UDim2.new(1, -150, 0, 14), TextSize = 9, Color = theme.dim,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
        })

        local intervalLbl = label({
            Parent = c, Text = "Interval (s)", Position = UDim2.new(1, -170, 0, 12),
            Size = UDim2.fromOffset(66, 12), TextSize = 8, Color = theme.faint or theme.dim,
            TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4,
        })

        local input = components.textinput({
            Parent = c, Size = UDim2.fromOffset(82, 26), Position = UDim2.new(1, -94, 0, 8),
            Default = defaultVal, Placeholder = placeholder, CornerRadius = UDim.new(0, 7), ZIndex = 5,
        })

        local shell = Instance.new("Frame")
        shell.Size = UDim2.new(1, -28, 0, 34)
        shell.Position = UDim2.fromOffset(14, 50)
        shell.BackgroundColor3 = theme.panel2
        shell.BackgroundTransparency = 0.1
        shell.BorderSizePixel = 0
        shell.ZIndex = 4
        shell.Parent = c
        shared.corner(shell, UDim.new(0, 8))
        shared.stroke(shell, theme.divider or theme.panel2, 1, 0.5)

        return input, shell, intervalLbl
    end

    local collectIntervalInput, collectShell = makeActionCard(1, "Auto Collect", "Collects honey from your hives on a timer.", "2", "2")
    local collectButton = makeActionButton(collectShell, "Collect: OFF", theme.danger)

    local sellIntervalInput, sellShell = makeActionCard(2, "Auto Sell", "Sells stored honey on a timer.", "5", "5")
    local sellButton = makeActionButton(sellShell, "Sell: OFF", theme.danger)

    local auroraIntervalInput, auroraShell = makeActionCard(3, "Deposit Aurora", "Deposits Aurora energy on a timer.", "5", "5")
    local depositAuroraButton = makeActionButton(auroraShell, "Aurora: OFF", theme.danger)

    -- ═══════════════════════════════════════════
    -- BUY TAB
    -- ═══════════════════════════════════════════
    sectionHeader(buyTab, "Buy Seeds", "Buys the selected flowers on a timer.")

    local buyCard = card(buyTab, UDim2.fromOffset(0, 52), UDim2.new(1, 0, 0, 158))
    label({
        Parent = buyCard, Text = "Buys every selected flower each interval. If the stock value is missing, it still tries to buy.",
        Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 26), TextSize = 10,
        Color = theme.dim, Wrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4,
    })

    label({
        Parent = buyCard, Text = "Flower / Seed ID", Position = UDim2.fromOffset(14, 44),
        Size = UDim2.new(1, -170, 0, 26), TextSize = 11, Color = theme.text, ZIndex = 4,
    })
    local buySeedInput = components.textinput({
        Parent = buyCard, Size = UDim2.fromOffset(132, 26), Position = UDim2.new(1, -146, 0, 44),
        Default = "Bamboo", Placeholder = "Bamboo", CornerRadius = UDim.new(0, 7), ZIndex = 5,
    })

    label({
        Parent = buyCard, Text = "Buy Interval (s)", Position = UDim2.fromOffset(14, 78),
        Size = UDim2.new(1, -120, 0, 26), TextSize = 11, Color = theme.text, ZIndex = 4,
    })
    local buySeedIntervalInput = components.textinput({
        Parent = buyCard, Size = UDim2.fromOffset(84, 26), Position = UDim2.new(1, -98, 0, 78),
        Default = "120", Placeholder = "120", CornerRadius = UDim.new(0, 7), ZIndex = 5,
    })

    local buyButtonShell = Instance.new("Frame")
    buyButtonShell.Size = UDim2.new(1, -28, 0, 34)
    buyButtonShell.Position = UDim2.fromOffset(14, 114)
    buyButtonShell.BackgroundColor3 = theme.panel2
    buyButtonShell.BackgroundTransparency = 0.1
    buyButtonShell.BorderSizePixel = 0
    buyButtonShell.ZIndex = 4
    buyButtonShell.Parent = buyCard
    shared.corner(buyButtonShell, UDim.new(0, 8))
    shared.stroke(buyButtonShell, theme.divider or theme.panel2, 1, 0.5)

    local buySeedButton = makeActionButton(buyButtonShell, "Buy Seed: OFF", theme.danger)

    local flowerCheckListHost = card(buyTab, UDim2.fromOffset(0, 220), UDim2.new(1, 0, 0, 176))
    flowerCheckListHost.Name = "FlowerCheckListHost"

    -- ═══════════════════════════════════════════
    -- SETTINGS TAB
    -- ═══════════════════════════════════════════
    sectionHeader(settingsTab, "Settings", "Theme and hotkey overview.")

    local themeCard = card(settingsTab, UDim2.fromOffset(0, 52), UDim2.new(1, 0, 0, 74))
    label({
        Parent = themeCard, Text = "Appearance", Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -28, 0, 16), TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 4,
    })
    label({
        Parent = themeCard, Text = "Halloween palette · honey gold accent · charcoal cards",
        Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -140, 0, 16), TextSize = 9,
        Color = theme.dim, ZIndex = 4, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    for i, swatchColor in ipairs({ theme.accent, theme.accent2, theme.glow, theme.danger }) do
        local sw = Instance.new("Frame")
        sw.Size = UDim2.fromOffset(16, 16)
        sw.Position = UDim2.new(1, -34 - (4 - i) * 22, 0, 30)
        sw.BackgroundColor3 = swatchColor
        sw.BorderSizePixel = 0
        sw.ZIndex = 4
        sw.Parent = themeCard
        shared.corner(sw, UDim.new(1, 0))
    end

    local hotkeyCard = card(settingsTab, UDim2.fromOffset(0, 138), UDim2.new(1, 0, 0, 178))
    label({
        Parent = hotkeyCard, Text = "Hotkeys", Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -28, 0, 16), TextSize = 12, Font = Enum.Font.GothamBold, ZIndex = 4,
    })

    local hotkeys = {
        { "Toggle UI", "K", 32 },
        { "Collect", "C", 64 },
        { "Sell", "X", 96 },
        { "Aurora", "Z", 128 },
    }
    for _, hk in ipairs(hotkeys) do
        label({
            Parent = hotkeyCard, Text = hk[1], Position = UDim2.fromOffset(14, hk[3]),
            Size = UDim2.new(1, -120, 0, 26), TextSize = 11, Color = theme.dim, ZIndex = 4,
        })
        components.keybind({
            Parent = hotkeyCard, Size = UDim2.fromOffset(86, 26), Position = UDim2.new(1, -100, 0, hk[3] - 1),
            Default = hk[2], ZIndex = 5,
        })
    end

    -- ═══════════════════════════════════════════
    -- MINIMIZED PANEL
    -- ═══════════════════════════════════════════
    local mini = Instance.new("Frame")
    mini.Name = "MinimizedPanel"
    mini.Size = UDim2.fromOffset(276, 120)
    mini.Position = UDim2.fromOffset(20, 20)
    mini.BackgroundColor3 = theme.bg
    mini.BorderSizePixel = 0
    mini.Visible = false
    mini.Active = true
    mini.ZIndex = 5
    mini.Parent = screenGui
    shared.corner(mini, UDim.new(0, 12))
    shared.stroke(mini, theme.divider, 1, 0.7)
    shared.glow(mini, theme.glow or theme.accent, 3, 0.9)
    shared.gradient(mini, theme.bg, theme.bg2, 90)

    local miniLogo = Instance.new("Frame")
    miniLogo.Size = UDim2.fromOffset(7, 7)
    miniLogo.Position = UDim2.fromOffset(12, 12)
    miniLogo.BackgroundColor3 = theme.accent
    miniLogo.BorderSizePixel = 0
    miniLogo.ZIndex = 6
    miniLogo.Parent = mini
    shared.corner(miniLogo, UDim.new(1, 0))
    shared.glow(miniLogo, theme.glow or theme.accent, 2, 0.5)

    local miniHeader = label({
        Parent = mini, Text = config.Window.Title, Position = UDim2.fromOffset(24, 4),
        Size = UDim2.new(1, -60, 0, 22), TextSize = 10, Font = Enum.Font.GothamBold,
        Color = theme.text, ZIndex = 6,
    })

    local miniExpand = components.button({
        Parent = mini, Size = UDim2.fromOffset(22, 20), Position = UDim2.new(1, -28, 0, 5),
        Text = "▲", TextSize = 9, Color = theme.panel2, TextColor = theme.text,
        HoverColor = theme.accent, CornerRadius = UDim.new(0, 6), ZIndex = 8, Glow = false,
    })

    local miniDragHit = Instance.new("TextButton")
    miniDragHit.Name = "MiniDragHit"
    miniDragHit.Size = UDim2.new(1, -36, 0, 28)
    miniDragHit.BackgroundTransparency = 1
    miniDragHit.Text = ""
    miniDragHit.AutoButtonColor = false
    miniDragHit.BorderSizePixel = 0
    miniDragHit.ZIndex = 7
    miniDragHit.Parent = mini

    local function makeMiniCard(labelText, order, parent)
        local c = Instance.new("Frame")
        c.Size = UDim2.new(0, 60, 1, 0)
        c.BackgroundColor3 = theme.panel2
        c.BackgroundTransparency = 0.2
        c.BorderSizePixel = 0
        c.LayoutOrder = order
        c.ZIndex = 6
        c.Parent = parent
        shared.corner(c, UDim.new(0, 6))
        shared.stroke(c, theme.divider or theme.panel2, 1, 0.5)

        label({
            Parent = c, Text = labelText, Position = UDim2.new(0, 2, 0, 3),
            Size = UDim2.new(1, -4, 0, 10), TextSize = 7, Color = theme.faint or theme.dim,
            Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7,
        })
        return label({
            Parent = c, Text = "0", Position = UDim2.new(0, 2, 0, 14),
            Size = UDim2.new(1, -4, 0, 17), TextSize = 12, Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7,
        })
    end

    local miniCards = Instance.new("Frame")
    miniCards.Size = UDim2.new(1, -16, 0, 34)
    miniCards.Position = UDim2.new(0, 8, 0, 28)
    miniCards.BackgroundTransparency = 1
    miniCards.ZIndex = 6
    miniCards.Parent = mini

    local miniLayout = Instance.new("UIListLayout")
    miniLayout.FillDirection = Enum.FillDirection.Horizontal
    miniLayout.Padding = UDim.new(0, 4)
    miniLayout.SortOrder = Enum.SortOrder.LayoutOrder
    miniLayout.Parent = miniCards

    local miniFps = makeMiniCard("FPS", 1, miniCards)
    local miniPing = makeMiniCard("PING", 2, miniCards)
    local miniPlayers = makeMiniCard("PLAYERS", 3, miniCards)
    local miniHive = makeMiniCard("HIVE", 4, miniCards)

    local miniActionCards = Instance.new("Frame")
    miniActionCards.Size = UDim2.new(1, -16, 0, 34)
    miniActionCards.Position = UDim2.new(0, 8, 0, 68)
    miniActionCards.BackgroundTransparency = 1
    miniActionCards.ZIndex = 6
    miniActionCards.Parent = mini

    local miniActionLayout = Instance.new("UIListLayout")
    miniActionLayout.FillDirection = Enum.FillDirection.Horizontal
    miniActionLayout.Padding = UDim.new(0, 4)
    miniActionLayout.SortOrder = Enum.SortOrder.LayoutOrder
    miniActionLayout.Parent = miniActionCards

    local miniCollectVal = makeMiniCard("COLL", 1, miniActionCards)
    local miniSellVal = makeMiniCard("SELL", 2, miniActionCards)
    local miniAuroraVal = makeMiniCard("AURA", 3, miniActionCards)
    local miniBuySeedVal = makeMiniCard("SEED", 4, miniActionCards)

    -- ═══════════════════════════════════════════
    -- TAB WIRING
    -- ═══════════════════════════════════════════
    tabOverviewBtn.MouseButton1Click:Connect(function() setTab("Overview") end)
    tabActionsBtn.MouseButton1Click:Connect(function() setTab("Actions") end)
    tabBuyBtn.MouseButton1Click:Connect(function() setTab("Buy") end)
    tabSettingsBtn.MouseButton1Click:Connect(function() setTab("Settings") end)

    setTab("Overview")

    return {
        Theme = theme,
        Toast = components.toast,
        ScreenGui = screenGui,
        Main = main,
        Frame = main,
        Shadow = shadow,
        SetTab = setTab,
        TabButtons = {
            Overview = tabOverviewBtn,
            Actions = tabActionsBtn,
            Buy = tabBuyBtn,
            Settings = tabSettingsBtn,
        },
        MinBtn = minBtn.Instance,
        CloseBtn = closeBtn.Instance,
        DragHit = dragHit,
        StatusLbl = status,
        Stats = {
            FPSVal = fpsValue,
            PingVal = pingValue,
            PlayerCountVal = playerCountValue,
            TotalHiveVal = totalHiveValue,
        },
        ActionStats = {
            CollectVal = collectVal,
            SellVal = sellVal,
            AuroraVal = auroraVal,
            BuySeedVal = buySeedVal,
        },
        ResetCountersBtn = resetCountersBtn.Instance,
        CollectButton = collectButton,
        SellButton = sellButton,
        DepositAuroraButton = depositAuroraButton,
        BuySeedButton = buySeedButton,
        CollectIntervalInput = collectIntervalInput,
        SellIntervalInput = sellIntervalInput,
        AuroraIntervalInput = auroraIntervalInput,
        BuySeedIntervalInput = buySeedIntervalInput,
        BuySeedInput = buySeedInput,
        FlowerCheckListHost = flowerCheckListHost,
        MinimizedPanel = mini,
        MiniHeader = miniHeader,
        MiniExpand = miniExpand.Instance,
        MiniDragHit = miniDragHit,
        MiniStats = {
            FPSVal = miniFps,
            PingVal = miniPing,
            PlayerCountVal = miniPlayers,
            TotalHiveVal = miniHive,
        },
        MiniActionStats = {
            CollectVal = miniCollectVal,
            SellVal = miniSellVal,
            AuroraVal = miniAuroraVal,
            BuySeedVal = miniBuySeedVal,
        },
    }
end
