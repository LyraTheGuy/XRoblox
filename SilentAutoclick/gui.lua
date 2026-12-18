-- SilentAutoclick/gui.lua
-- LockedInFishing / MakeANewFruit style single-page GUI:
-- dark rounded window, 52px top bar with accent dot, card sections with
-- pill toggles, sliders and a compact bottom-right style minimized panel.
-- All handles used by core.lua and modules/* are preserved.
return function(config, components)
    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer

    local shared = components.shared
    local THEME = config.Theme
    local W, H = config.Window.Size.X, config.Window.Size.Y

    if _G.__SilentAutoclick_Destroy then
        pcall(_G.__SilentAutoclick_Destroy)
    end
    _G.__SilentAutoclick_Destroy = nil

    local view = {}

    -- ═══════════════════════════════════════════
    -- SCREEN GUI
    -- ═══════════════════════════════════════════
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "SilentHub_GUI"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.DisplayOrder = 999
    pcall(function() ScreenGui.Parent = game:GetService("CoreGui") end)
    if not ScreenGui.Parent then ScreenGui.Parent = lp:WaitForChild("PlayerGui") end
    view.ScreenGui = ScreenGui

    -- ═══════════════════════════════════════════
    -- MAIN WINDOW
    -- ═══════════════════════════════════════════
    local Main = Instance.new("Frame")
    Main.Name = "Main"
    Main.Size = UDim2.fromOffset(W, H)
    Main.AnchorPoint = Vector2.new(0.5, 0.5)
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    Main.BackgroundColor3 = THEME.bg
    Main.BorderSizePixel = 0
    Main.ZIndex = 2
    Main.ClipsDescendants = true
    Main.Parent = ScreenGui
    shared.corner(Main, UDim.new(0, 14))
    shared.stroke(Main, THEME.divider, 1, 0.8)
    shared.glow(Main, THEME.glow, 3, 0.9)
    shared.gradient(Main, THEME.bg, THEME.bg2, 90)
    view.Main = Main

    -- ═══════════════════════════════════════════
    -- TOP BAR (52px, drag hitbox + window buttons)
    -- ═══════════════════════════════════════════
    local TopBar = Instance.new("Frame")
    TopBar.Name = "TopBar"
    TopBar.Size = UDim2.new(1, 0, 0, 52)
    TopBar.BackgroundColor3 = THEME.topbar
    TopBar.BorderSizePixel = 0
    TopBar.ZIndex = 3
    TopBar.Parent = Main
    shared.corner(TopBar, UDim.new(0, 14))

    local topLine = Instance.new("Frame")
    topLine.Size = UDim2.new(1, 0, 0, 1)
    topLine.Position = UDim2.new(0, 0, 1, -1)
    topLine.BackgroundColor3 = THEME.divider
    topLine.BackgroundTransparency = 0.4
    topLine.BorderSizePixel = 0
    topLine.ZIndex = 4
    topLine.Parent = TopBar

    local logo = Instance.new("Frame")
    logo.Size = UDim2.fromOffset(9, 9)
    logo.Position = UDim2.fromOffset(18, 22)
    logo.BackgroundColor3 = THEME.accent
    logo.BorderSizePixel = 0
    logo.ZIndex = 4
    logo.Parent = TopBar
    shared.corner(logo, UDim.new(1, 0))
    shared.glow(logo, THEME.glow, 2, 0.45)

    local TopTitle = Instance.new("TextLabel")
    TopTitle.Text = config.Window.Title
    TopTitle.Size = UDim2.new(0, 230, 0, 18)
    TopTitle.Position = UDim2.fromOffset(36, 10)
    TopTitle.BackgroundTransparency = 1
    TopTitle.TextColor3 = THEME.text
    TopTitle.Font = Enum.Font.GothamBold
    TopTitle.TextSize = 14
    TopTitle.TextXAlignment = Enum.TextXAlignment.Left
    TopTitle.ZIndex = 4
    TopTitle.Parent = TopBar

    local TopSub = Instance.new("TextLabel")
    TopSub.Text = string.upper(config.Window.Subtitle or "")
    TopSub.Size = UDim2.new(0, 260, 0, 12)
    TopSub.Position = UDim2.fromOffset(36, 28)
    TopSub.BackgroundTransparency = 1
    TopSub.TextColor3 = THEME.faint
    TopSub.Font = Enum.Font.GothamBold
    TopSub.TextSize = 8
    TopSub.TextXAlignment = Enum.TextXAlignment.Left
    TopSub.ZIndex = 4
    TopSub.Parent = TopBar

    local minBtn = components.button({
        Parent = TopBar, Size = UDim2.fromOffset(28, 26), Position = UDim2.new(1, -72, 0, 13),
        Text = "—", TextSize = 12, Color = THEME.panel2, TextColor = THEME.text,
        HoverColor = THEME.accent2, CornerRadius = UDim.new(0, 8), ZIndex = 6, Glow = false,
    })
    local closeBtn = components.button({
        Parent = TopBar, Size = UDim2.fromOffset(28, 26), Position = UDim2.new(1, -40, 0, 13),
        Text = "✕", TextSize = 11, Color = THEME.danger:Lerp(THEME.panel, 0.72), TextColor = THEME.danger,
        HoverColor = THEME.danger:Lerp(THEME.panel, 0.4), CornerRadius = UDim.new(0, 8), ZIndex = 6, Glow = false,
    })
    view.MinBtn = minBtn.Instance
    view.CloseBtn = closeBtn.Instance

    local DragHit = Instance.new("TextButton")
    DragHit.Name = "DragHit"
    DragHit.Size = UDim2.new(1, -96, 1, 0)
    DragHit.Position = UDim2.new(0, 0, 0, 0)
    DragHit.BackgroundTransparency = 1
    DragHit.Text = ""
    DragHit.AutoButtonColor = false
    DragHit.BorderSizePixel = 0
    DragHit.ZIndex = 5
    DragHit.Parent = TopBar
    view.DragHit = DragHit

    -- ═══════════════════════════════════════════
    -- SCROLLABLE CONTENT
    -- ═══════════════════════════════════════════
    local scrollFrame = Instance.new("ScrollingFrame")
    scrollFrame.Name = "Content"
    scrollFrame.Size = UDim2.new(1, -24, 1, -66)
    scrollFrame.Position = UDim2.new(0, 12, 0, 62)
    scrollFrame.BackgroundTransparency = 1
    scrollFrame.BorderSizePixel = 0
    scrollFrame.ScrollBarThickness = 4
    scrollFrame.ScrollBarImageColor3 = THEME.accent
    scrollFrame.ScrollBarImageTransparency = 0.35
    scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollFrame.ZIndex = 3
    scrollFrame.Parent = Main
    view.Content = scrollFrame

    local contentLayout = Instance.new("UIListLayout")
    contentLayout.Padding = UDim.new(0, 10)
    contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
    contentLayout.Parent = scrollFrame

    local contentPadding = Instance.new("UIPadding")
    contentPadding.PaddingTop = UDim.new(0, 2)
    contentPadding.PaddingBottom = UDim.new(0, 8)
    contentPadding.Parent = scrollFrame

    -- ═══════════════════════════════════════════
    -- HELPERS (LockedInFishing card look)
    -- ═══════════════════════════════════════════
    local sectionOrder = 0
    local function makeSection(title)
        sectionOrder = sectionOrder + 1
        local section = Instance.new("Frame")
        section.Name = title
        section.Size = UDim2.new(1, 0, 0, 0)
        section.AutomaticSize = Enum.AutomaticSize.Y
        section.BackgroundColor3 = THEME.panel
        section.BackgroundTransparency = 0.1
        section.BorderSizePixel = 0
        section.LayoutOrder = sectionOrder
        section.ZIndex = 3
        section.Parent = scrollFrame
        shared.corner(section, UDim.new(0, 10))
        shared.stroke(section, THEME.divider, 1, 0.55)

        local sectionLayout = Instance.new("UIListLayout")
        sectionLayout.Padding = UDim.new(0, 0)
        sectionLayout.SortOrder = Enum.SortOrder.LayoutOrder
        sectionLayout.Parent = section

        local header = Instance.new("Frame")
        header.Name = "Header"
        header.Size = UDim2.new(1, 0, 0, 30)
        header.BackgroundTransparency = 1
        header.LayoutOrder = 0
        header.ZIndex = 4
        header.Parent = section

        local bar = Instance.new("Frame")
        bar.Size = UDim2.fromOffset(3, 11)
        bar.Position = UDim2.new(0, 12, 0.5, -5)
        bar.BackgroundColor3 = THEME.accent
        bar.BorderSizePixel = 0
        bar.ZIndex = 5
        bar.Parent = header
        shared.corner(bar, UDim.new(1, 0))

        local lbl = Instance.new("TextLabel")
        lbl.Text = string.upper(title)
        lbl.Size = UDim2.new(1, -34, 1, 0)
        lbl.Position = UDim2.fromOffset(22, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = THEME.accent2
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 10
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 5
        lbl.Parent = header

        local body = Instance.new("Frame")
        body.Name = "Body"
        body.Size = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize = Enum.AutomaticSize.Y
        body.BackgroundTransparency = 1
        body.LayoutOrder = 1
        body.ZIndex = 4
        body.Parent = section

        local list = Instance.new("UIListLayout")
        list.Padding = UDim.new(0, 6)
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Parent = body

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 2)
        pad.PaddingBottom = UDim.new(0, 10)
        pad.PaddingLeft = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 10)
        pad.Parent = body

        return body
    end

    local function makeLabel(parent, text, color, order, height)
        local lbl = Instance.new("TextLabel")
        lbl.Text = text
        lbl.Size = UDim2.new(1, 0, 0, height or 16)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = color or THEME.dim
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 10
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.LayoutOrder = order
        lbl.ZIndex = 4
        lbl.Parent = parent
        return lbl
    end

    local function makeControlRow(parent, order, text)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 30)
        row.BackgroundTransparency = 1
        row.LayoutOrder = order
        row.ZIndex = 4
        row.Parent = parent

        local lbl = Instance.new("TextLabel")
        lbl.Text = text
        lbl.Size = UDim2.new(1, -190, 1, 0)
        lbl.Position = UDim2.fromOffset(2, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = THEME.text
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.ZIndex = 5
        lbl.Parent = row
        return row, lbl
    end

    -- LockedInFishing pill toggle kept compatible with movement.lua:
    -- returns (clickableButton, toggle()) where toggle() flips state and
    -- returns the new boolean.
    local function makeToggle(parent, text, default, order)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 30)
        row.BackgroundTransparency = 1
        row.LayoutOrder = order
        row.ZIndex = 4
        row.Parent = parent

        local lbl = Instance.new("TextLabel")
        lbl.Text = text
        lbl.Size = UDim2.new(1, -64, 1, 0)
        lbl.Position = UDim2.fromOffset(2, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = THEME.text
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 5
        lbl.Parent = row

        local track = Instance.new("Frame")
        track.Size = UDim2.fromOffset(44, 22)
        track.AnchorPoint = Vector2.new(1, 0.5)
        track.Position = UDim2.new(1, -2, 0.5, 0)
        track.BackgroundColor3 = THEME.panel2
        track.BorderSizePixel = 0
        track.ZIndex = 5
        track.Parent = row
        shared.corner(track, UDim.new(1, 0))
        shared.stroke(track, THEME.divider, 1, 0.4)

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(16, 16)
        knob.Position = UDim2.fromOffset(3, 3)
        knob.BackgroundColor3 = THEME.dim
        knob.BorderSizePixel = 0
        knob.ZIndex = 6
        knob.Parent = track
        shared.corner(knob, UDim.new(1, 0))

        local btn = Instance.new("TextButton")
        btn.Name = text .. "Row"
        btn.Size = UDim2.new(1, 0, 1, 0)
        btn.BackgroundTransparency = 1
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.ZIndex = 7
        btn.Parent = row

        local state = default or false
        local function apply()
            local on = state
            shared.tween(track, { BackgroundColor3 = on and THEME.accent or THEME.panel2 }, 0.15)
            shared.tween(knob, {
                Position = on and UDim2.new(1, -19, 0, 3) or UDim2.fromOffset(3, 3),
                BackgroundColor3 = on and THEME.bg or THEME.dim,
            }, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
        apply()

        return btn, function()
            state = not state
            apply()
            return state
        end
    end

    local function makeActionButton(parent, text, color, order)
        local btn = Instance.new("TextButton")
        btn.Text = text
        btn.Size = UDim2.new(1, 0, 0, 34)
        btn.BackgroundColor3 = color or THEME.accent
        btn.TextColor3 = THEME.bg
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.LayoutOrder = order
        btn.ZIndex = 5
        btn.Parent = parent
        shared.corner(btn, UDim.new(0, 8))
        shared.stroke(btn, color or THEME.accent, 1, 0.5)
        local scale = Instance.new("UIScale")
        scale.Parent = btn
        btn.MouseEnter:Connect(function() shared.tween(btn, { BackgroundTransparency = 0.12 }, 0.12) end)
        btn.MouseLeave:Connect(function() shared.tween(btn, { BackgroundTransparency = 0 }, 0.18) end)
        btn.MouseButton1Down:Connect(function() shared.tween(scale, { Scale = 0.98 }, 0.06) end)
        btn.MouseButton1Up:Connect(function()
            shared.tween(scale, { Scale = 1 }, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        end)
        return btn
    end

    -- ═══════════════════════════════════════════
    -- SECTION 1: AUTO CLICKER
    -- ═══════════════════════════════════════════
    local clickerSection = makeSection("Auto Clicker")

    local statusRow = Instance.new("Frame")
    statusRow.Size = UDim2.new(1, 0, 0, 30)
    statusRow.BackgroundColor3 = THEME.panel2
    statusRow.BackgroundTransparency = 0.35
    statusRow.BorderSizePixel = 0
    statusRow.LayoutOrder = 1
    statusRow.ZIndex = 4
    statusRow.Parent = clickerSection
    shared.corner(statusRow, UDim.new(0, 8))

    local StatusLbl = Instance.new("TextLabel")
    StatusLbl.Size = UDim2.new(0.5, -12, 1, 0)
    StatusLbl.Position = UDim2.fromOffset(12, 0)
    StatusLbl.BackgroundTransparency = 1
    StatusLbl.Text = "Status: OFF"
    StatusLbl.TextColor3 = THEME.danger
    StatusLbl.Font = Enum.Font.GothamBold
    StatusLbl.TextSize = 11
    StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
    StatusLbl.ZIndex = 5
    StatusLbl.Parent = statusRow
    view.StatusLbl = StatusLbl

    local MethodLbl = Instance.new("TextLabel")
    MethodLbl.Size = UDim2.new(0.5, -12, 1, 0)
    MethodLbl.Position = UDim2.new(0.5, 0, 0, 0)
    MethodLbl.BackgroundTransparency = 1
    MethodLbl.Text = "Mode: -"
    MethodLbl.TextColor3 = THEME.warn
    MethodLbl.Font = Enum.Font.Gotham
    MethodLbl.TextSize = 10
    MethodLbl.TextXAlignment = Enum.TextXAlignment.Right
    MethodLbl.ZIndex = 5
    MethodLbl.Parent = statusRow
    view.MethodLbl = MethodLbl

    local modeRow = makeControlRow(clickerSection, 2, "Click Mode")
    local ModeDropdown = components.dropdown({
        Parent = modeRow, Size = UDim2.fromOffset(176, 28),
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0),
        Items = { "Follow Cursor", "Fixed Position" }, Default = "Follow Cursor", ItemHeight = 28,
        ZIndex = 14,
    })
    ModeDropdown.Instance.LayoutOrder = 0
    view.ModeDropdown = ModeDropdown

    local PosLbl = makeLabel(clickerSection, "Target: Not set (press P)", THEME.dim, 3, 16)
    PosLbl.Visible = false
    view.PosLbl = PosLbl

    local ToggleBtn = components.button({
        Parent = clickerSection, Size = UDim2.new(1, 0, 0, 36),
        Text = "Start [F]", TextSize = 12, Color = THEME.accent, TextColor = THEME.bg,
        HoverColor = THEME.accent2, CornerRadius = UDim.new(0, 8), LayoutOrder = 4, ZIndex = 5,
    })
    ToggleBtn.Instance.LayoutOrder = 4
    view.ToggleBtn = ToggleBtn

    local keyRow = makeControlRow(clickerSection, 5, "Toggle Key (click to rebind)")
    local KeybindBtn = components.keybind({
        Parent = keyRow, Size = UDim2.fromOffset(140, 28),
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0),
        Default = config.Keys.ToggleClicker, ZIndex = 5,
    })
    view.KeybindBtn = KeybindBtn

    -- ═══════════════════════════════════════════
    -- SECTION 2: CLICK TIMING
    -- ═══════════════════════════════════════════
    local timingSection = makeSection("Click Timing")

    local timingModeRow = makeControlRow(timingSection, 1, "Timing Mode")
    local TimingModeDropdown = components.dropdown({
        Parent = timingModeRow, Size = UDim2.fromOffset(176, 28),
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0),
        Items = { "Clicks per Second", "1 Click per X Seconds" }, Default = "Clicks per Second", ItemHeight = 28,
        ZIndex = 14,
    })
    view.TimingModeDropdown = TimingModeDropdown

    local TimingStatus = makeLabel(timingSection, "50 clicks/sec", THEME.accent2, 2, 16)
    TimingStatus.Font = Enum.Font.GothamBold
    view.TimingStatus = TimingStatus

    local CPSLbl = makeLabel(timingSection, "Clicks/sec: 50", THEME.text, 3, 16)
    CPSLbl.Font = Enum.Font.GothamBold
    view.CPSLbl = CPSLbl

    local CPSSlider = components.slider({
        Parent = timingSection, Size = UDim2.new(1, 0, 0, 8),
        Default = 0.444, LayoutOrder = 4, ZIndex = 5,
    })
    CPSSlider.Instance.LayoutOrder = 4
    view.CPSSlider = CPSSlider

    local PresetsRow = Instance.new("Frame")
    PresetsRow.Name = "PresetsRow"
    PresetsRow.Size = UDim2.new(1, 0, 0, 24)
    PresetsRow.BackgroundTransparency = 1
    PresetsRow.LayoutOrder = 5
    PresetsRow.ZIndex = 4
    PresetsRow.Parent = timingSection
    local presetsLayout = Instance.new("UIListLayout")
    presetsLayout.FillDirection = Enum.FillDirection.Horizontal
    presetsLayout.Padding = UDim.new(0, 6)
    presetsLayout.Parent = PresetsRow

    local presetBtns = {}
    for _, cps in ipairs({ 10, 20, 50, 100 }) do
        local btn = components.button({
            Parent = PresetsRow, Size = UDim2.new(0.25, -5, 0, 24),
            Text = tostring(cps), TextSize = 10, Color = THEME.panel2, TextColor = THEME.dim,
            HoverColor = THEME.accent, CornerRadius = UDim.new(0, 7), Glow = false, ZIndex = 5,
        })
        btn.Instance.LayoutOrder = cps
        presetBtns[cps] = btn.Instance
    end
    view.CPSPresetBtns = presetBtns

    local intervalRow = Instance.new("Frame")
    intervalRow.Name = "IntervalRow"
    intervalRow.Size = UDim2.new(1, 0, 0, 52)
    intervalRow.BackgroundTransparency = 1
    intervalRow.LayoutOrder = 6
    intervalRow.ZIndex = 4
    intervalRow.Visible = false
    intervalRow.Parent = timingSection

    local intervalLbl = Instance.new("TextLabel")
    intervalLbl.Text = "Interval (seconds)"
    intervalLbl.Size = UDim2.new(1, 0, 0, 16)
    intervalLbl.BackgroundTransparency = 1
    intervalLbl.TextColor3 = THEME.text
    intervalLbl.Font = Enum.Font.Gotham
    intervalLbl.TextSize = 11
    intervalLbl.TextXAlignment = Enum.TextXAlignment.Left
    intervalLbl.ZIndex = 5
    intervalLbl.Parent = intervalRow

    local IntervalInput = components.textinput({
        Parent = intervalRow, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 20),
        Default = tostring(config.Clicker.DefaultIntervalSeconds or 5), Placeholder = "1-900 seconds",
        CornerRadius = UDim.new(0, 7), ZIndex = 5,
    })
    view.IntervalInput = IntervalInput

    -- Module contract: clicker.lua flips .Visible on every item in these lists.
    view._intervalModeElements = { CPSLbl, CPSSlider.Instance, PresetsRow }
    view._cpsModeElements = { intervalRow }

    -- ═══════════════════════════════════════════
    -- SECTION 3: STATS
    -- ═══════════════════════════════════════════
    local statsSection = makeSection("Stats")

    local statsGrid = Instance.new("Frame")
    statsGrid.Name = "StatsGrid"
    statsGrid.Size = UDim2.new(1, 0, 0, 116)
    statsGrid.BackgroundTransparency = 1
    statsGrid.LayoutOrder = 1
    statsGrid.ZIndex = 4
    statsGrid.Parent = statsSection

    local statsLayout = Instance.new("UIGridLayout")
    statsLayout.CellSize = UDim2.new(0.5, -3, 0, 54)
    statsLayout.CellPadding = UDim2.new(0, 6, 0, 8)
    statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
    statsLayout.Parent = statsGrid

    local function makeStatTile(order, text)
        local card = Instance.new("Frame")
        card.Size = UDim2.new(0.5, -3, 0, 54)
        card.BackgroundColor3 = THEME.panel2
        card.BackgroundTransparency = 0.35
        card.BorderSizePixel = 0
        card.LayoutOrder = order
        card.ZIndex = 4
        card.Parent = statsGrid
        shared.corner(card, UDim.new(0, 8))
        shared.stroke(card, THEME.divider, 1, 0.5)

        local lbl = Instance.new("TextLabel")
        lbl.Text = text
        lbl.Size = UDim2.new(1, -20, 1, 0)
        lbl.Position = UDim2.fromOffset(10, 0)
        lbl.BackgroundTransparency = 1
        lbl.TextColor3 = THEME.text
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 5
        lbl.Parent = card
        return lbl
    end

    local statsValues = {
        TotalClicksVal = makeStatTile(1, "Clicks: 0"),
        ActualCPSVal = makeStatTile(2, "CPS: 0"),
        FPSVal = makeStatTile(3, "FPS: 0"),
        PingVal = makeStatTile(4, "Ping: 0 ms"),
    }
    view.Stats = statsValues
    -- Keep the original field names (core/stats.lua uses these keys).
    view.Stats = {
        TotalClicksVal = statsValues.TotalClicksVal,
        ActualCPSVal = statsValues.ActualCPSVal,
        FPSVal = statsValues.FPSVal,
        PingVal = statsValues.PingVal,
    }

    -- ═══════════════════════════════════════════
    -- SECTION 4: MOVEMENT
    -- ═══════════════════════════════════════════
    local moveSection = makeSection("Movement")

    local flyToggle, toggleFly = makeToggle(moveSection, "Fly", false, 1)
    local flySpeedLabel = makeLabel(moveSection, "Fly Speed: 50", THEME.dim, 2, 16)
    local noclipToggle, toggleNoClip = makeToggle(moveSection, "NoClip", false, 3)
    local infJumpToggle, toggleInfJump = makeToggle(moveSection, "Infinite Jump", false, 4)
    local speedLabel = makeLabel(moveSection, "Walk Speed: 16", THEME.dim, 5, 16)

    view.FlyToggle = { btn = flyToggle, toggle = toggleFly }
    view.FlySpeedLabel = flySpeedLabel
    view.NoClipToggle = { btn = noclipToggle, toggle = toggleNoClip }
    view.InfJumpToggle = { btn = infJumpToggle, toggle = toggleInfJump }
    view.SpeedLabel = speedLabel

    -- ═══════════════════════════════════════════
    -- SECTION 5: SCRIPT
    -- ═══════════════════════════════════════════
    local unloadSection = makeSection("Script")
    local unloadBtn = makeActionButton(unloadSection, "Unload Script", THEME.danger, 1)
    view.UnloadBtn = unloadBtn

    -- ═══════════════════════════════════════════
    -- MINIMIZED PANEL (compact LIF-style card)
    -- ═══════════════════════════════════════════
    local MinimizedPanel = Instance.new("Frame")
    MinimizedPanel.Name = "MinimizedPanel"
    MinimizedPanel.Size = UDim2.fromOffset(268, 70)
    MinimizedPanel.Position = UDim2.fromOffset(20, 20)
    MinimizedPanel.BackgroundColor3 = THEME.bg
    MinimizedPanel.BorderSizePixel = 0
    MinimizedPanel.Active = true
    MinimizedPanel.Visible = false
    MinimizedPanel.ZIndex = 5
    MinimizedPanel.Parent = ScreenGui
    shared.corner(MinimizedPanel, UDim.new(0, 12))
    shared.stroke(MinimizedPanel, THEME.divider, 1, 0.7)
    shared.glow(MinimizedPanel, THEME.glow, 3, 0.88)
    shared.gradient(MinimizedPanel, THEME.bg, THEME.bg2, 90)
    view.MinimizedPanel = MinimizedPanel

    local miniDot = Instance.new("Frame")
    miniDot.Size = UDim2.fromOffset(7, 7)
    miniDot.Position = UDim2.fromOffset(12, 11)
    miniDot.BackgroundColor3 = THEME.accent
    miniDot.BorderSizePixel = 0
    miniDot.ZIndex = 6
    miniDot.Parent = MinimizedPanel
    shared.corner(miniDot, UDim.new(1, 0))
    shared.glow(miniDot, THEME.glow, 2, 0.5)

    local MiniHeader = Instance.new("TextButton")
    MiniHeader.Name = "MiniHeader"
    MiniHeader.Text = config.Window.Title
    MiniHeader.Size = UDim2.new(1, -46, 0, 24)
    MiniHeader.Position = UDim2.fromOffset(24, 3)
    MiniHeader.BackgroundTransparency = 1
    MiniHeader.TextColor3 = THEME.text
    MiniHeader.Font = Enum.Font.GothamBold
    MiniHeader.TextSize = 10
    MiniHeader.TextXAlignment = Enum.TextXAlignment.Left
    MiniHeader.AutoButtonColor = false
    MiniHeader.BorderSizePixel = 0
    MiniHeader.ZIndex = 6
    MiniHeader.Parent = MinimizedPanel
    view.MiniHeader = MiniHeader

    local ExpandBtn = components.button({
        Parent = MinimizedPanel, Size = UDim2.fromOffset(22, 20),
        Position = UDim2.new(1, -28, 0, 4),
        Text = "▲", TextSize = 9, Color = THEME.panel2, TextColor = THEME.text,
        HoverColor = THEME.accent, CornerRadius = UDim.new(0, 6), ZIndex = 7, Glow = false,
    })
    view.ExpandBtn = ExpandBtn.Instance

    local MiniCardsRow = Instance.new("Frame")
    MiniCardsRow.Size = UDim2.new(1, -16, 0, 34)
    MiniCardsRow.Position = UDim2.fromOffset(8, 30)
    MiniCardsRow.BackgroundTransparency = 1
    MiniCardsRow.ZIndex = 6
    MiniCardsRow.Parent = MinimizedPanel
    local miniLayout = Instance.new("UIListLayout")
    miniLayout.FillDirection = Enum.FillDirection.Horizontal
    miniLayout.Padding = UDim.new(0, 4)
    miniLayout.SortOrder = Enum.SortOrder.LayoutOrder
    miniLayout.Parent = MiniCardsRow

    local function makeMiniCard(title, order)
        local card = Instance.new("Frame")
        card.Size = UDim2.new(0, 58, 1, 0)
        card.BackgroundColor3 = THEME.panel2
        card.BackgroundTransparency = 0.3
        card.BorderSizePixel = 0
        card.LayoutOrder = order
        card.ZIndex = 6
        card.Parent = MiniCardsRow
        shared.corner(card, UDim.new(0, 6))

        local t = Instance.new("TextLabel")
        t.Text = title
        t.Size = UDim2.new(1, -6, 0, 10)
        t.Position = UDim2.fromOffset(3, 3)
        t.BackgroundTransparency = 1
        t.TextColor3 = THEME.faint
        t.Font = Enum.Font.GothamBold
        t.TextSize = 7
        t.TextXAlignment = Enum.TextXAlignment.Center
        t.ZIndex = 7
        t.Parent = card

        local v = Instance.new("TextLabel")
        v.Text = "-"
        v.Size = UDim2.new(1, -6, 0, 14)
        v.Position = UDim2.fromOffset(3, 14)
        v.BackgroundTransparency = 1
        v.TextColor3 = THEME.text
        v.Font = Enum.Font.GothamBold
        v.TextSize = 11
        v.TextXAlignment = Enum.TextXAlignment.Center
        v.ZIndex = 7
        v.Parent = card
        return v
    end

    view.MiniStats = {
        StatusVal = makeMiniCard("STATUS", 1),
        CPSVal = makeMiniCard("CPS", 2),
        FPSVal = makeMiniCard("FPS", 3),
        PingVal = makeMiniCard("PING", 4),
    }

    view.Theme = THEME
    view.Toast = components.toast

    return view
end
