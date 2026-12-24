-- MakeANewFruit/gui.lua
-- View layer: LyraHub-style window with Farm / Shop / Player / Settings tabs.
-- Pure presentation. It builds the widgets, returns handles in `gui.Controls`,
-- and lets core.lua / modules/ bind the behavior.

return function(config, unload)
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local lp = Players.LocalPlayer
    local theme = config.Theme
    local win = config.Window
    local W, H = win.Size.X, win.Size.Y

    local gui = { Connections = {} }

    local function bind(signal, fn)
        local conn = signal:Connect(fn)
        table.insert(gui.Connections, conn)
        return conn
    end
    gui.Bind = bind

    local function corner(instance, radius)
        local c = Instance.new("UICorner")
        c.CornerRadius = radius or config.ComponentDefaults.CornerRadius
        c.Parent = instance
        return c
    end

    local function stroke(instance, color, thickness, transparency)
        local s = Instance.new("UIStroke")
        s.Color = color or theme.divider
        s.Thickness = thickness or 1
        s.Transparency = transparency or 0.55
        s.Parent = instance
        return s
    end

    local function glow(instance, color, thickness, transparency)
        local s = Instance.new("UIStroke")
        s.Color = color or theme.glow
        s.Thickness = thickness or 3
        s.Transparency = transparency or 0.9
        s.Parent = instance
        return s
    end

    local function tween(instance, goal, time, style, direction)
        local t = TweenService:Create(
            instance,
            TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
            goal
        )
        t:Play()
        return t
    end

    gui.Corner = corner
    gui.Stroke = stroke
    gui.Glow = glow
    gui.Tween = tween

    -- Christmas bauble logo with a gold cap and snow shine.
    local function ornament(parent, opts)
        opts = opts or {}
        local size = opts.Size or 12
        local bauble = Instance.new("Frame")
        bauble.Name = "Ornament"
        bauble.Size = UDim2.fromOffset(size, size)
        bauble.AnchorPoint = Vector2.new(0.5, 0.5)
        bauble.Position = opts.Position or UDim2.fromOffset(23, 24)
        bauble.BackgroundColor3 = theme.accent
        bauble.BorderSizePixel = 0
        bauble.ZIndex = opts.ZIndex or 1
        bauble.Parent = parent
        corner(bauble, UDim.new(1, 0))
        stroke(bauble, theme.glow, 1, 0.15)
        glow(bauble, theme.glow, 2, 0.55)
        local cap = Instance.new("Frame")
        cap.Name = "Cap"
        cap.Size = UDim2.fromOffset(math.max(4, math.floor(size * 0.36)), 3)
        cap.AnchorPoint = Vector2.new(0.5, 1)
        cap.Position = UDim2.new(0.5, 0, 0, 1)
        cap.BackgroundColor3 = theme.glow
        cap.BorderSizePixel = 0
        cap.Parent = bauble
        corner(cap, UDim.new(1, 0))
        local shine = Instance.new("Frame")
        shine.Name = "Shine"
        shine.Size = UDim2.fromOffset(3, 3)
        shine.Position = UDim2.fromOffset(3, 3)
        shine.BackgroundColor3 = theme.text
        shine.BackgroundTransparency = 0.3
        shine.BorderSizePixel = 0
        shine.Parent = bauble
        corner(shine, UDim.new(1, 0))
        return bauble
    end

    -- Thin cranberry -> gold -> holly ribbon for the top bar edge.
    local function festiveBand(parent, opts)
        opts = opts or {}
        local band = Instance.new("Frame")
        band.Name = "FestiveRibbon"
        band.Size = UDim2.new(1, -28, 0, 2)
        band.AnchorPoint = Vector2.new(0.5, 1)
        band.Position = UDim2.new(0.5, 0, 1, 0)
        band.BackgroundColor3 = theme.accent
        band.BackgroundTransparency = 0.15
        band.BorderSizePixel = 0
        band.ZIndex = opts.ZIndex or 3
        band.Parent = parent
        local gradient = Instance.new("UIGradient")
        gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, theme.accent),
            ColorSequenceKeypoint.new(0.42, theme.glow),
            ColorSequenceKeypoint.new(0.72, theme.accent),
            ColorSequenceKeypoint.new(1, theme.success),
        })
        gradient.Parent = band
        return band
    end

    local function label(opts)
        local l = Instance.new("TextLabel")
        l.Size = opts.Size or UDim2.new(0, 200, 0, 18)
        l.Position = opts.Position or UDim2.fromOffset(0, 0)
        l.AnchorPoint = opts.AnchorPoint or Vector2.new(0, 0)
        l.BackgroundTransparency = 1
        l.Text = opts.Text or ""
        l.TextColor3 = opts.Color or theme.text
        l.Font = opts.Font or Enum.Font.Gotham
        l.TextSize = opts.TextSize or 12
        l.TextXAlignment = opts.TextXAlignment or Enum.TextXAlignment.Left
        l.TextYAlignment = opts.TextYAlignment or Enum.TextYAlignment.Center
        l.TextWrapped = opts.Wrapped or false
        l.ZIndex = opts.ZIndex or 1
        l.Parent = opts.Parent
        return l
    end

    -- ========================================================================
    -- SCREEN GUI
    -- ========================================================================
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MakeANewFruit_Gui"
    screenGui.ResetOnSpawn = false
    screenGui.DisplayOrder = 100
    pcall(function() screenGui.Parent = gethui() end)
    if not screenGui.Parent then
        pcall(function() screenGui.Parent = game:GetService("CoreGui") end)
    end
    if not screenGui.Parent then
        screenGui.Parent = lp:WaitForChild("PlayerGui")
    end
    gui.ScreenGui = screenGui

    local canvas = Instance.new("CanvasGroup")
    canvas.Name = "Canvas"
    canvas.Size = UDim2.fromOffset(W, H)
    canvas.AnchorPoint = Vector2.new(0.5, 0.5)
    canvas.Position = UDim2.new(0.5, 0, 0.5, 0)
    canvas.BackgroundTransparency = 1
    canvas.Parent = screenGui
    gui.Canvas = canvas

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.fromOffset(W, H)
    main.BackgroundColor3 = theme.bg
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.Parent = canvas
    corner(main, UDim.new(0, 14))
    stroke(main, theme.divider, 1, 0.45)
    glow(main, theme.glow, 4, 0.93)
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new(theme.bg, theme.bg2)
    gradient.Rotation = 90
    gradient.Parent = main
    gui.Main = main

    -- Top bar (52px colored strip, same chrome as gate/loading/unload cards)
    local topbar = Instance.new("Frame")
    topbar.Name = "TopBar"
    topbar.Size = UDim2.new(1, 0, 0, 52)
    topbar.BackgroundColor3 = theme.topbar or theme.bg2
    topbar.BorderSizePixel = 0
    topbar.ZIndex = 2
    topbar.Parent = main
    corner(topbar, UDim.new(0, 14))

    ornament(topbar, { Size = 12, Position = UDim2.fromOffset(23, 26), ZIndex = 4 })

    label({
        Parent = topbar, Text = win.Title, Position = UDim2.fromOffset(36, 10),
        Size = UDim2.new(0, 300, 0, 18), TextSize = 14, Font = Enum.Font.GothamBold,
        ZIndex = 4,
    })
    label({
        Parent = topbar, Text = string.upper(win.Subtitle), Position = UDim2.fromOffset(36, 28),
        Size = UDim2.new(0, 300, 0, 12), TextSize = 8, Color = theme.faint,
        Font = Enum.Font.GothamBold, ZIndex = 4,
    })

    -- Window buttons (inside top bar, above DragHit so they stay clickable)
    local minButton = Instance.new("TextButton")
    minButton.Size = UDim2.fromOffset(28, 26)
    minButton.Position = UDim2.new(1, -72, 0, 13)
    minButton.BackgroundColor3 = theme.panel2
    minButton.Text = "—"
    minButton.TextColor3 = theme.text
    minButton.Font = Enum.Font.GothamBold
    minButton.TextSize = 14
    minButton.AutoButtonColor = false
    minButton.BorderSizePixel = 0
    minButton.ZIndex = 6
    minButton.Parent = topbar
    corner(minButton, UDim.new(0, 8))
    stroke(minButton, theme.divider, 1, 0.6)
    gui.MinBtn = minButton

    local closeButton = Instance.new("TextButton")
    closeButton.Size = UDim2.fromOffset(28, 26)
    closeButton.Position = UDim2.new(1, -40, 0, 13)
    closeButton.BackgroundColor3 = theme.danger:Lerp(theme.panel, 0.8)
    closeButton.Text = "✕"
    closeButton.TextColor3 = theme.danger:Lerp(theme.text, 0.55)
    closeButton.Font = Enum.Font.GothamBold
    closeButton.TextSize = 12
    closeButton.AutoButtonColor = false
    closeButton.BorderSizePixel = 0
    closeButton.ZIndex = 6
    closeButton.Parent = topbar
    corner(closeButton, UDim.new(0, 8))
    stroke(closeButton, theme.danger, 1, 0.75)
    gui.CloseBtn = closeButton

    local dragHit = Instance.new("TextButton")
    dragHit.Size = UDim2.new(1, -96, 1, 0)
    dragHit.BackgroundTransparency = 1
    dragHit.Text = ""
    dragHit.AutoButtonColor = false
    dragHit.BorderSizePixel = 0
    dragHit.ZIndex = 5
    dragHit.Parent = topbar
    gui.DragHit = dragHit

    festiveBand(topbar, { ZIndex = 3 })

    -- Sidebar
    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.fromOffset(150, H - 52)
    sidebar.Position = UDim2.fromOffset(0, 52)
    sidebar.BackgroundColor3 = theme.sidebar
    sidebar.BorderSizePixel = 0
    sidebar.Parent = main
    corner(sidebar, UDim.new(0, 10))
    stroke(sidebar, theme.divider, 1, 0.4)

    local chip = Instance.new("Frame")
    chip.Size = UDim2.fromOffset(126, 22)
    chip.Position = UDim2.new(0, 12, 1, -32)
    chip.BackgroundColor3 = theme.panel2
    chip.BackgroundTransparency = 0.55
    chip.BorderSizePixel = 0
    chip.Parent = sidebar
    corner(chip, UDim.new(1, 0))
    label({
        Parent = chip, Text = config.Build .. " · Christmas", Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.fromOffset(0, 0), TextSize = 8, Color = theme.faint,
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    local function makePage()
        local page = Instance.new("Frame")
        page.Name = "Page"
        page.Size = UDim2.fromOffset(W - 174, H - 76)
        page.Position = UDim2.fromOffset(162, 64)
        page.BackgroundColor3 = theme.panel
        page.BackgroundTransparency = 0.4
        page.BorderSizePixel = 0
        page.Visible = false
        page.Parent = main
        corner(page, UDim.new(0, 10))
        stroke(page, theme.divider, 1, 0.5)
        return page
    end

    -- ========================================================================
    -- WIDGETS
    -- ========================================================================
    local function makeToggle(parent, opts)
        local enabled = opts.Default and true or false
        local listeners = {}

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 34)
        row.Position = UDim2.fromOffset(0, opts.Y or 0)
        row.BackgroundColor3 = theme.panel2
        row.BackgroundTransparency = 0.4
        row.BorderSizePixel = 0
        row.Parent = parent
        corner(row, UDim.new(0, 8))
        stroke(row, theme.divider, 1, 0.65)

        label({
            Parent = row, Text = opts.Text or "Toggle", Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -80, 1, 0), TextSize = 12, Font = Enum.Font.GothamBold,
        })

        local track = Instance.new("TextButton")
        track.Size = UDim2.fromOffset(42, 22)
        track.AnchorPoint = Vector2.new(1, 0.5)
        track.Position = UDim2.new(1, -8, 0.5, 0)
        track.BackgroundColor3 = theme.panel
        track.AutoButtonColor = false
        track.Text = ""
        track.BorderSizePixel = 0
        track.Parent = row
        corner(track, UDim.new(1, 0))
        stroke(track, theme.divider, 1, 0.5)

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(16, 16)
        knob.AnchorPoint = Vector2.new(0, 0.5)
        knob.Position = UDim2.new(0, 3, 0.5, 0)
        knob.BackgroundColor3 = theme.dim
        knob.BorderSizePixel = 0
        knob.Parent = track
        corner(knob, UDim.new(1, 0))

        local function apply(animate)
            local goalKnob = enabled and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
            local goalTrack = enabled and theme.success or theme.panel
            local goalKnobColor = enabled and Color3.new(1, 1, 1) or theme.dim
            if animate then
                tween(knob, { Position = goalKnob, BackgroundColor3 = goalKnobColor }, 0.18)
                tween(track, { BackgroundColor3 = goalTrack }, 0.16)
            else
                knob.Position = goalKnob
                knob.BackgroundColor3 = goalKnobColor
                track.BackgroundColor3 = goalTrack
            end
        end

        local function notify()
            for _, fn in ipairs(listeners) do
                pcall(fn, enabled)
            end
            if opts.OnChanged then
                pcall(opts.OnChanged, enabled)
            end
        end

        bind(track.MouseButton1Click, function()
            enabled = not enabled
            apply(true)
            notify()
        end)
        bind(track.MouseEnter, function() tween(row, { BackgroundTransparency = 0.18 }, 0.12) end)
        bind(track.MouseLeave, function() tween(row, { BackgroundTransparency = 0.4 }, 0.18) end)

        apply(false)

        local view = { Instance = row, Track = track, Title = opts.Text }
        function view.Get()
            return enabled
        end
        function view.Set(value, notifyChange)
            value = value and true or false
            if value == enabled then
                return
            end
            enabled = value
            apply(true)
            if notifyChange ~= false then
                notify()
            end
        end
        function view.OnChanged(fn)
            if type(fn) == "function" then
                table.insert(listeners, fn)
            end
        end
        return view
    end

    local function makeSlider(parent, opts)
        local listeners = {}
        local minValue = opts.Min or 0
        local maxValue = opts.Max or 100
        local step = opts.Step or 1
        local value = math.clamp(opts.Default or minValue, minValue, maxValue)

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 46)
        row.Position = UDim2.fromOffset(0, opts.Y or 0)
        row.BackgroundColor3 = theme.panel2
        row.BackgroundTransparency = 0.4
        row.BorderSizePixel = 0
        row.Parent = parent
        corner(row, UDim.new(0, 8))
        stroke(row, theme.divider, 1, 0.65)

        label({
            Parent = row, Text = opts.Text or "Slider", Position = UDim2.fromOffset(12, 6),
            Size = UDim2.new(1, -110, 0, 14), TextSize = 11, Font = Enum.Font.GothamBold,
        })

        local valueLabel = label({
            Parent = row, Text = "", Position = UDim2.new(1, -96, 0, 6),
            Size = UDim2.fromOffset(84, 14), TextSize = 11, Color = theme.accent2,
            Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right,
        })

        local track = Instance.new("TextButton")
        track.Size = UDim2.new(1, -24, 0, 6)
        track.Position = UDim2.fromOffset(12, 30)
        track.BackgroundColor3 = theme.panel
        track.AutoButtonColor = false
        track.Text = ""
        track.BorderSizePixel = 0
        track.Parent = row
        corner(track, UDim.new(1, 0))

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = theme.accent
        fill.BorderSizePixel = 0
        fill.Size = UDim2.new(0, 0, 1, 0)
        fill.Parent = track
        corner(fill, UDim.new(1, 0))

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(14, 14)
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.BackgroundColor3 = Color3.new(1, 1, 1)
        knob.BorderSizePixel = 0
        knob.Parent = track
        corner(knob, UDim.new(1, 0))
        stroke(knob, theme.accent, 1.5, 0.25)

        local function ratioOf(v)
            if maxValue == minValue then
                return 0
            end
            return (v - minValue) / (maxValue - minValue)
        end

        local function paint()
            local ratio = math.clamp(ratioOf(value), 0, 1)
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            knob.Position = UDim2.new(ratio, 0, 0.5, 0)
            valueLabel.Text = tostring(math.floor(value + 0.5))
        end

        local function notify()
            for _, fn in ipairs(listeners) do
                pcall(fn, value)
            end
            if opts.OnChanged then
                pcall(opts.OnChanged, value)
            end
        end

        local function setFromX(x)
            local absX = track.AbsolutePosition.X
            local width = math.max(track.AbsoluteSize.X, 1)
            local ratio = math.clamp((x - absX) / width, 0, 1)
            local raw = minValue + (maxValue - minValue) * ratio
            if step > 0 then
                raw = math.floor(raw / step + 0.5) * step
            end
            value = math.clamp(raw, minValue, maxValue)
            paint()
            notify()
        end

        local dragging = false
        bind(track.MouseButton1Down, function(input)
            dragging = true
            setFromX(input.Position.X)
        end)
        bind(UserInputService.InputChanged, function(input)
            if not dragging then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                setFromX(input.Position.X)
            end
        end)
        bind(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)

        paint()

        local view = { Instance = row, Track = track, ValueLabel = valueLabel }
        function view.Get()
            return value
        end
        function view.Set(newValue, notifyChange)
            newValue = math.clamp(tonumber(newValue) or minValue, minValue, maxValue)
            if math.abs(newValue - value) < 0.001 then
                return
            end
            value = newValue
            paint()
            if notifyChange ~= false then
                notify()
            end
        end
        function view.OnChanged(fn)
            if type(fn) == "function" then
                table.insert(listeners, fn)
            end
        end
        return view
    end

    local function makeButton(parent, opts)
        local baseColor = opts.Color or theme.panel2
        local button = Instance.new("TextButton")
        button.Size = opts.Size or UDim2.fromOffset(150, 32)
        button.Position = opts.Position or UDim2.fromOffset(0, 0)
        button.BackgroundColor3 = baseColor
        button.Text = opts.Text or "Button"
        button.TextColor3 = opts.TextColor or theme.text
        button.Font = Enum.Font.GothamBold
        button.TextSize = opts.TextSize or 12
        button.AutoButtonColor = false
        button.BorderSizePixel = 0
        button.Parent = parent
        corner(button, UDim.new(0, 8))
        stroke(button, opts.StrokeColor or theme.divider, 1, 0.6)
        if opts.Glow ~= false then
            glow(button, theme.glow, 3, 0.92)
        end

        local hover = opts.HoverColor or theme.accent
        bind(button.MouseEnter, function() tween(button, { BackgroundColor3 = hover }, 0.12) end)
        bind(button.MouseLeave, function() tween(button, { BackgroundColor3 = baseColor }, 0.18) end)
        if opts.OnClick then
            bind(button.MouseButton1Click, opts.OnClick)
        end
        return { Instance = button }
    end

    local function sectionLabel(parent, text, y)
        return label({
            Parent = parent, Text = text, Position = UDim2.fromOffset(16, y),
            Size = UDim2.fromOffset(300, 18), TextSize = 13, Font = Enum.Font.GothamBold,
        })
    end

    local function hintLabel(parent, text, y)
        return label({
            Parent = parent, Text = text, Position = UDim2.fromOffset(16, y),
            Size = UDim2.new(1, -32, 0, 14), TextSize = 9, Color = theme.faint,
        })
    end

    local function statusLabel(parent, y)
        return label({
            Parent = parent, Text = "Ready.", Position = UDim2.fromOffset(16, y),
            Size = UDim2.new(1, -32, 0, 16), TextSize = 10, Color = theme.dim,
            Wrapped = true,
        })
    end

    -- ========================================================================
    -- FARM PAGE
    -- ========================================================================
    local farmPage = makePage()
    farmPage.Name = "FarmPage"

    sectionLabel(farmPage, "Farm", 14)
    hintLabel(farmPage, "Tween travel at a set speed. No fly, no teleport.", 36)

    local farmControls = {}
    farmControls.AutoFarm = makeToggle(farmPage, {
        Text = "Auto Farm", Y = 58, Default = config.Farm.AutoFarm,
    })
    farmControls.AutoSell = makeToggle(farmPage, {
        Text = "Auto Sell All", Y = 98, Default = config.Farm.AutoSell,
    })
    farmControls.RipeOnly = makeToggle(farmPage, {
        Text = "Ripe Fruit Only", Y = 138, Default = config.Farm.RipeOnly,
    })
    farmControls.TweenSpeed = makeSlider(farmPage, {
        Text = "Tween Speed (studs/sec)", Y = 180,
        Min = config.Farm.MinTweenSpeed, Max = config.Farm.MaxTweenSpeed,
        Default = config.Farm.TweenSpeed, Step = 1,
    })

    local statsPanel = Instance.new("Frame")
    statsPanel.Size = UDim2.new(1, -32, 0, 72)
    statsPanel.Position = UDim2.fromOffset(16, 236)
    statsPanel.BackgroundColor3 = theme.panel2
    statsPanel.BackgroundTransparency = 0.35
    statsPanel.BorderSizePixel = 0
    statsPanel.Parent = farmPage
    corner(statsPanel, UDim.new(0, 8))
    stroke(statsPanel, theme.divider, 1, 0.6)

    local function tile(name, x)
        local t = Instance.new("Frame")
        t.Size = UDim2.fromOffset(136, 56)
        t.Position = UDim2.fromOffset(x, 8)
        t.BackgroundTransparency = 1
        t.Parent = statsPanel
        label({
            Parent = t, Text = name, Position = UDim2.fromOffset(0, 2),
            Size = UDim2.new(1, 0, 0, 12), TextSize = 8, Color = theme.faint,
            Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center,
        })
        return label({
            Parent = t, Text = "-", Position = UDim2.fromOffset(0, 20),
            Size = UDim2.new(1, 0, 0, 24), TextSize = 16, Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Center,
        })
    end

    gui.Tiles = {
        Fruits = tile("HARVESTED", 8),
        Speed = tile("TWEEN SPEED", 148),
        Status = tile("STATE", 288),
    }

    -- The log line stops 10 px left of the Sell Now button, so they do not
    -- overlap. The stats panel ends at y 308 and the page at y 347.
    gui.LogLabel = statusLabel(farmPage, 316)
    gui.LogLabel.Size = UDim2.new(1, -132, 0, 16)
    farmControls.SellNow = makeButton(farmPage, {
        Text = "Sell Now", Position = UDim2.new(1, -106, 0, 310),
        Size = UDim2.fromOffset(90, 24), TextSize = 10,
        Color = theme.success:Lerp(theme.panel, 0.82), TextColor = theme.success:Lerp(theme.text, 0.35),
        HoverColor = theme.success:Lerp(theme.panel, 0.68), Glow = false,
    })

    gui.Tiles.Speed.Text = tostring(config.Farm.TweenSpeed)
    gui.Tiles.Status.Text = "IDLE"
    gui.Tiles.Fruits.Text = "0"

    -- ========================================================================
    -- SHOP PAGE
    -- ========================================================================
    local shopPage = makePage()
    shopPage.Name = "ShopPage"

    sectionLabel(shopPage, "Shop", 14)
    hintLabel(shopPage, "Opens the seed shop, then buys your picked seeds.", 34)

    local shopControls = {}
    -- Vertical layout of this page (page height 347). Gaps are 4 px so nothing
    -- sits on top of the next row:
    --   toggles 50..84 and 86..120 | slider 124..170 | search 174..196
    --   picker 200..286 | Buy Now 290..314 | status 320..336
    shopControls.AutoBuy = makeToggle(shopPage, {
        Text = "Auto Buy Seeds", Y = 50, Default = config.Shop.AutoBuySeeds,
    })
    shopControls.BuyAllSeeds = makeToggle(shopPage, {
        Text = "Buy Every Seed", Y = 86, Default = config.Shop.BuyAllSeeds,
    })
    shopControls.MaxBuys = makeSlider(shopPage, {
        Text = "Max Buys Per Pass", Y = 124,
        Min = config.Shop.MinBuysPerPass, Max = config.Shop.MaxBuysPerPassLimit,
        Default = config.Shop.MaxBuysPerPass, Step = 1,
    })

    shopControls.Refresh = makeButton(shopPage, {
        Text = "Refresh", Position = UDim2.new(1, -86, 0, 174),
        Size = UDim2.fromOffset(70, 22), TextSize = 10,
    })

    -- Seed picker: rows are rebuilt from ReplicatedStorage.Assets.Seeds.
    -- The search box above the list hides every seed that does not match.
    local seedPicker = (function()
        local listeners = {}
        local rows = {}
        local seedCount = 0

        local search = Instance.new("TextBox")
        search.Name = "SeedSearch"
        -- Ends 8 px left of the Refresh button at x = width - 86.
        search.Size = UDim2.new(1, -110, 0, 22)
        search.Position = UDim2.fromOffset(16, 174)
        search.BackgroundColor3 = theme.panel2
        search.BackgroundTransparency = 0.4
        search.BorderSizePixel = 0
        search.Text = ""
        search.PlaceholderText = "Search seeds"
        search.PlaceholderColor3 = theme.dim
        search.TextColor3 = theme.text
        search.Font = Enum.Font.Gotham
        search.TextSize = 10
        search.TextXAlignment = Enum.TextXAlignment.Left
        search.ClearTextOnFocus = false
        search.ZIndex = 2
        search.Parent = shopPage
        corner(search, UDim.new(0, 6))
        stroke(search, theme.divider, 1, 0.65)
        local searchPad = Instance.new("UIPadding")
        searchPad.PaddingLeft = UDim.new(0, 8)
        searchPad.PaddingRight = UDim.new(0, 8)
        searchPad.Parent = search

        local scroll = Instance.new("ScrollingFrame")
        scroll.Name = "SeedPicker"
        scroll.Size = UDim2.new(1, -32, 0, 86)
        scroll.Position = UDim2.fromOffset(16, 200)
        scroll.BackgroundColor3 = theme.panel2
        scroll.BackgroundTransparency = 0.4
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.ScrollBarImageColor3 = theme.accent
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.ClipsDescendants = true
        scroll.Parent = shopPage
        corner(scroll, UDim.new(0, 8))
        stroke(scroll, theme.divider, 1, 0.65)

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 4)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = scroll

        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, 6)
        padding.PaddingRight = UDim.new(0, 6)
        padding.PaddingTop = UDim.new(0, 6)
        padding.Parent = scroll

        bind(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 12)
        end)

        local emptyRow = label({
            Parent = scroll, Text = "No seeds found yet. Press Refresh.",
            Size = UDim2.new(1, -12, 0, 22), TextSize = 9, Color = theme.faint,
            Wrapped = true,
        })
        emptyRow.LayoutOrder = 0
        emptyRow.Visible = false
        rows["__empty"] = { Row = emptyRow, Label = emptyRow }

        local view = { Scroll = scroll, Rows = rows, Search = search }

        local function query()
            return string.lower(tostring(search.Text or "")):gsub("^%s+", ""):gsub("%s+$", "")
        end

        -- Shows the rows that contain the search text and hides the rest.
        local function applyFilter()
            local text = query()
            local shown = 0
            for name, entry in pairs(rows) do
                if name ~= "__empty" then
                    local visible = text == "" or string.find(string.lower(name), text, 1, true) ~= nil
                    entry.Row.Visible = visible
                    if visible then
                        shown = shown + 1
                    end
                end
            end
            local empty = rows["__empty"]
            if empty then
                if shown > 0 then
                    empty.Row.Visible = false
                else
                    empty.Row.Visible = true
                    empty.Label.Text = seedCount == 0
                        and "No seeds found yet. Press Refresh."
                        or ("No seed matches '" .. tostring(search.Text) .. "'.")
                end
            end
        end

        function view.SetFilter(text)
            search.Text = tostring(text or "")
            applyFilter()
        end

        bind(search:GetPropertyChangedSignal("Text"), applyFilter)

        local function fire(name, selected)
            for _, fn in ipairs(listeners) do
                pcall(fn, name, selected)
            end
        end

        function view.SetNames(names)
            for name, entry in pairs(rows) do
                if name ~= "__empty" then
                    entry.Row:Destroy()
                    rows[name] = nil
                end
            end
            seedCount = #names

            for index, name in ipairs(names) do
                local row = Instance.new("TextButton")
                row.Name = tostring(name)
                row.Size = UDim2.new(1, 0, 0, 22)
                row.BackgroundColor3 = theme.panel
                row.BackgroundTransparency = 0.15
                row.Text = ""
                row.AutoButtonColor = false
                row.BorderSizePixel = 0
                row.LayoutOrder = index
                row.Parent = scroll
                corner(row, UDim.new(0, 6))

                local nameLabel = label({
                    Parent = row, Text = tostring(name), Position = UDim2.fromOffset(8, 0),
                    Size = UDim2.new(1, -60, 1, 0), TextSize = 10, Color = theme.dim,
                })
                local stateLabel = label({
                    Parent = row, Text = "off", Position = UDim2.new(1, -52, 0, 0),
                    Size = UDim2.fromOffset(44, 22), TextSize = 9, Color = theme.faint,
                    Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right,
                })

                bind(row.MouseButton1Click, function()
                    fire(tostring(name), not rows[tostring(name)].Selected)
                end)

                rows[tostring(name)] = {
                    Row = row, Label = nameLabel, State = stateLabel, Selected = false,
                }
            end

            applyFilter()
        end

        function view.SetChosen(chosenSet)
            for name, entry in pairs(rows) do
                if name ~= "__empty" then
                    local selected = chosenSet and chosenSet[string.lower(name)] or false
                    entry.Selected = selected and true or false
                    if selected then
                        entry.Row.BackgroundColor3 = theme.accent
                        entry.Label.TextColor3 = theme.text
                        entry.State.Text = "on"
                        entry.State.TextColor3 = theme.text
                    else
                        entry.Row.BackgroundColor3 = theme.panel
                        entry.Label.TextColor3 = theme.dim
                        entry.State.Text = "off"
                        entry.State.TextColor3 = theme.faint
                    end
                end
            end
        end

        function view.IsSelected(name)
            local entry = rows[tostring(name)]
            return entry and entry.Selected or false
        end

        function view.OnToggle(fn)
            if type(fn) == "function" then
                table.insert(listeners, fn)
            end
        end

        return view
    end)()
    gui.SeedPicker = seedPicker

    shopControls.BuyNow = makeButton(shopPage, {
        Text = "Buy Now", Position = UDim2.fromOffset(16, 290),
        Size = UDim2.fromOffset(96, 24), TextSize = 11,
    })

    -- Starts at x = 120, right of the Buy Now button (which ends at x = 112).
    gui.SeedChosenLabel = label({
        Parent = shopPage, Text = "Picked: none", Position = UDim2.fromOffset(120, 290),
        Size = UDim2.new(1, -136, 0, 24), TextSize = 9, Color = theme.dim, Wrapped = true,
    })
    gui.ShopStatus = statusLabel(shopPage, 320)

    -- ========================================================================
    -- PLAYER PAGE
    -- ========================================================================
    local playerPage = makePage()
    playerPage.Name = "PlayerPage"

    sectionLabel(playerPage, "Player", 14)
    hintLabel(playerPage, "Anti-AFK, walk speed and the Lounge circle.", 36)

    local playerControls = {}
    playerControls.AntiAfk = makeToggle(playerPage, {
        Text = "Anti AFK", Y = 62, Default = config.Misc.AntiAfk,
    })
    playerControls.AutoLounge = makeToggle(playerPage, {
        Text = "Auto Lounge Click", Y = 102, Default = config.Misc.AutoLounge,
    })
    playerControls.WalkSpeed = makeSlider(playerPage, {
        Text = "Walk Speed", Y = 144, Min = 16, Max = config.Misc.MaxWalkSpeed,
        Default = config.Misc.WalkSpeed, Step = 1,
    })

    gui.PlayerStatus = statusLabel(playerPage, 200)

    -- ========================================================================
    -- SETTINGS PAGE
    -- ========================================================================
    local settingsPage = makePage()
    settingsPage.Name = "SettingsPage"

    sectionLabel(settingsPage, "Settings", 14)
    hintLabel(settingsPage, "Auto farm uses TweenService on the HumanoidRootPart.", 36)

    label({
        Parent = settingsPage,
        Text = "Travel time = distance / Tween Speed. The character stays on the ground plane, so nothing flies.",
        Position = UDim2.fromOffset(16, 62), Size = UDim2.new(1, -32, 0, 40),
        TextSize = 10, Color = theme.dim, Wrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
    })
    label({
        Parent = settingsPage, Text = "Hide / show UI: K", Position = UDim2.fromOffset(16, 112),
        Size = UDim2.fromOffset(300, 16), TextSize = 10, Color = theme.faint,
    })
    label({
        Parent = settingsPage, Text = "Build " .. config.Build, Position = UDim2.fromOffset(16, 132),
        Size = UDim2.fromOffset(300, 16), TextSize = 10, Color = theme.faint,
    })

    local settingsControls = {}
    settingsControls.Unload = makeButton(settingsPage, {
        Text = "Unload MakeANewFruit", Position = UDim2.fromOffset(16, 200),
        Size = UDim2.fromOffset(200, 32),
        Color = theme.danger:Lerp(theme.panel, 0.82), TextColor = theme.danger:Lerp(theme.text, 0.55),
        HoverColor = theme.danger:Lerp(theme.panel, 0.68), Glow = false,
    })
    label({
        Parent = settingsPage, Text = "Stops every loop and removes the UI.",
        Position = UDim2.fromOffset(228, 208), Size = UDim2.fromOffset(220, 16),
        TextSize = 9, Color = theme.faint,
    })

    settingsControls.Debug = makeButton(settingsPage, {
        Text = "Debug Print", Position = UDim2.fromOffset(16, 240),
        Size = UDim2.fromOffset(200, 32),
        Color = theme.panel2, TextColor = theme.accent2,
        HoverColor = theme.panel, Glow = false,
    })
    label({
        Parent = settingsPage, Text = "Prints the remotes and the PlayerGui names.",
        Position = UDim2.fromOffset(228, 248), Size = UDim2.fromOffset(220, 16),
        TextSize = 9, Color = theme.faint,
    })

    gui.Controls = {
        Farm = farmControls,
        Shop = shopControls,
        Player = playerControls,
        Settings = settingsControls,
    }

    -- ========================================================================
    -- TABS
    -- ========================================================================
    local tabOrder = { "Farm", "Shop", "Player", "Settings" }
    local pages = { Farm = farmPage, Shop = shopPage, Player = playerPage, Settings = settingsPage }
    gui.TabOrder = tabOrder
    gui.Tabs = {}

    function gui.SetActiveTab(name)
        for _, tabName in ipairs(tabOrder) do
            local tab = gui.Tabs[tabName]
            if tab then
                local active = tabName == name
                tab.Active = active
                tween(tab.Button, {
                    TextColor3 = active and Color3.new(1, 1, 1) or theme.dim,
                    BackgroundTransparency = active and 0.86 or 1,
                }, 0.14)
                tween(tab.Indicator, { BackgroundTransparency = active and 0 or 1 }, 0.14)
                if tab.Page then
                    tab.Page.Visible = active
                end
            end
        end
    end

    for index, name in ipairs(tabOrder) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -24, 0, 34)
        btn.Position = UDim2.fromOffset(12, 18 + (index - 1) * 42)
        btn.BackgroundTransparency = 1
        btn.Text = name
        btn.TextColor3 = theme.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.ZIndex = 2
        btn.Parent = sidebar
        corner(btn, UDim.new(0, 6))
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 12)
        pad.Parent = btn

        local indicator = Instance.new("Frame")
        indicator.Size = UDim2.fromOffset(3, 18)
        indicator.Position = UDim2.new(1, -9, 0.5, -9)
        indicator.BackgroundColor3 = theme.accent
        indicator.BackgroundTransparency = 1
        indicator.BorderSizePixel = 0
        indicator.Parent = btn
        corner(indicator, UDim.new(1, 0))

        gui.Tabs[name] = { Button = btn, Indicator = indicator, Page = pages[name], Active = false }
        bind(btn.MouseButton1Click, function() gui.SetActiveTab(name) end)
        bind(btn.MouseEnter, function()
            if not gui.Tabs[name].Active then
                tween(btn, { TextColor3 = theme.text, BackgroundTransparency = 0.92 }, 0.12)
            end
        end)
        bind(btn.MouseLeave, function()
            if not gui.Tabs[name].Active then
                tween(btn, { TextColor3 = theme.dim, BackgroundTransparency = 1 }, 0.18)
            end
        end)
    end
    gui.SetActiveTab("Farm")

    -- ========================================================================
    -- STATUS + TEARDOWN
    -- ========================================================================
    function gui.SetStatus(text, color)
        if gui.LogLabel then
            gui.LogLabel.Text = tostring(text)
            gui.LogLabel.TextColor3 = color or theme.dim
        end
    end

    function gui.SetState(text, color)
        gui.Tiles.Status.Text = tostring(text)
        gui.Tiles.Status.TextColor3 = color or theme.text
    end

    function gui.Destroy()
        for _, conn in ipairs(gui.Connections) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(gui.Connections)
        pcall(function() screenGui:Destroy() end)
    end

    -- Shared unload card from the LyraHub UI kit.
    gui.PlayUnload = function()
        if unload then unload(config, theme) end
    end

    return gui
end
