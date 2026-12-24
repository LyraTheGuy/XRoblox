-- LyraHub/gui.lua
-- Wide sleek GUI with the Christmas theme, draggable from top bar + bottom line.
-- Consumes the LyraHub UI kit (raw GitHub link) for primitives; the palette
-- comes from config.Theme. Modules still drive raw widgets, so the return
-- contract is unchanged.
return function(config, components)
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local lp = Players.LocalPlayer

    -- LyraHub kit primitives (corner/stroke/glow/gradient/shadow/tween)
    local shared = components and components.shared
    -- Christmas theme palette — from config, not hardcoded
    local LYRA = config.Theme

    if _G.__LyraHub_Destroy then
        pcall(_G.__LyraHub_Destroy)
    end
    _G.__LyraHub_Destroy = nil

    local function tweenProp(obj, props, t, style, dir)
        style = style or Enum.EasingStyle.Quart
        dir = dir or Enum.EasingDirection.Out
        TweenService:Create(obj, TweenInfo.new(t, style, dir), props):Play()
    end

    -- Kit-style hover animation for chrome buttons (their colors never change
    -- programmatically, so restoring the captured base color is safe)
    local function hoverButton(btn, base, over)
        btn.MouseEnter:Connect(function() shared.tween(btn, { BackgroundColor3 = over }, 0.12) end)
        btn.MouseLeave:Connect(function() shared.tween(btn, { BackgroundColor3 = base }, 0.2) end)
    end

    -- ═══════════════════════════════════════════
    -- LOADING SCREEN
    -- ═══════════════════════════════════════════
    -- Scoped so loader locals do not stay active for the whole file.
    do
    local LoadGui = Instance.new("ScreenGui")
    LoadGui.Name = "LyraLoader"
    LoadGui.ResetOnSpawn = false
    LoadGui.DisplayOrder = 9999
    LoadGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() LoadGui.Parent = game:GetService("CoreGui") end)
    if not LoadGui.Parent then LoadGui.Parent = lp:WaitForChild("PlayerGui") end

    -- Same uniform zoom as the hub window (config.UI.Scale)
    local LoadScale = Instance.new("UIScale")
    LoadScale.Scale = (config.UI and tonumber(config.UI.Scale)) or 1.2
    LoadScale.Parent = LoadGui

    local loadW = (config.Window and config.Window.Size and config.Window.Size.X) or 680
    local loadH = (config.Window and config.Window.Size and config.Window.Size.Y) or 520
    local LoadBG = Instance.new("Frame")
    LoadBG.Size = UDim2.fromOffset(loadW, loadH)
    LoadBG.AnchorPoint = Vector2.new(0.5, 0.5)
    LoadBG.Position = UDim2.new(0.5, 0, 0.5, 0)
    LoadBG.BackgroundColor3 = LYRA.bg
    LoadBG.BackgroundTransparency = 1
    LoadBG.BorderSizePixel = 0
    LoadBG.ClipsDescendants = true
    LoadBG.Parent = LoadGui
    shared.corner(LoadBG, UDim.new(0, 14))
    shared.gradient(LoadBG, LYRA.bg, LYRA.bg2, 90)
    local LoadStroke = shared.stroke(LoadBG, LYRA.accent, 1.4, 1)
    local LoadGlow = shared.glow(LoadBG, LYRA.glow, 5, 1)

    -- Top strip: same bauble, title/subtitle, and festive ribbon as gate,
    -- main window, and unload card.
    local LoadTop = Instance.new("Frame")
    LoadTop.Size = UDim2.new(1, 0, 0, 52)
    LoadTop.BackgroundColor3 = LYRA.topbar
    LoadTop.BackgroundTransparency = 1
    LoadTop.BorderSizePixel = 0
    LoadTop.Parent = LoadBG
    shared.corner(LoadTop, UDim.new(0, 14))

    local LoadDot = Instance.new("Frame")
    LoadDot.Size = UDim2.fromOffset(12, 12)
    LoadDot.AnchorPoint = Vector2.new(0.5, 0.5)
    LoadDot.Position = UDim2.fromOffset(23, 26)
    LoadDot.BackgroundColor3 = LYRA.accent
    LoadDot.BackgroundTransparency = 1
    LoadDot.BorderSizePixel = 0
    LoadDot.Parent = LoadTop
    shared.corner(LoadDot, UDim.new(1, 0))
    local LoadDotStroke = shared.stroke(LoadDot, LYRA.glow, 1, 1)
    local LoadDotGlow = shared.glow(LoadDot, LYRA.glow, 2, 1)
    local LoadCap = Instance.new("Frame")
    LoadCap.Name = "Cap"
    LoadCap.Size = UDim2.fromOffset(4, 3)
    LoadCap.AnchorPoint = Vector2.new(0.5, 1)
    LoadCap.Position = UDim2.new(0.5, 0, 0, 1)
    LoadCap.BackgroundColor3 = LYRA.glow
    LoadCap.BackgroundTransparency = 1
    LoadCap.BorderSizePixel = 0
    LoadCap.ZIndex = 2
    LoadCap.Parent = LoadDot
    shared.corner(LoadCap, UDim.new(1, 0))
    local LoadShine = Instance.new("Frame")
    LoadShine.Name = "Shine"
    LoadShine.Size = UDim2.fromOffset(2, 2)
    LoadShine.Position = UDim2.fromOffset(2, 3)
    LoadShine.BackgroundColor3 = LYRA.text
    LoadShine.BackgroundTransparency = 1
    LoadShine.BorderSizePixel = 0
    LoadShine.ZIndex = 2
    LoadShine.Parent = LoadDot
    shared.corner(LoadShine, UDim.new(1, 0))

    local LoadTitle = Instance.new("TextLabel")
    LoadTitle.Text = config.Window.Title or "LyraHub"
    LoadTitle.Size = UDim2.new(1, -70, 0, 18)
    LoadTitle.Position = UDim2.fromOffset(36, 10)
    LoadTitle.BackgroundTransparency = 1
    LoadTitle.TextColor3 = LYRA.text
    LoadTitle.Font = Enum.Font.GothamBold
    LoadTitle.TextSize = 14
    LoadTitle.TextXAlignment = Enum.TextXAlignment.Left
    LoadTitle.TextTransparency = 1
    LoadTitle.Parent = LoadTop

    local LoadSubtitle = Instance.new("TextLabel")
    LoadSubtitle.Text = "LOADING"
    LoadSubtitle.Size = UDim2.new(1, -70, 0, 12)
    LoadSubtitle.Position = UDim2.fromOffset(36, 28)
    LoadSubtitle.BackgroundTransparency = 1
    LoadSubtitle.TextColor3 = LYRA.faint
    LoadSubtitle.Font = Enum.Font.GothamBold
    LoadSubtitle.TextSize = 8
    LoadSubtitle.TextXAlignment = Enum.TextXAlignment.Left
    LoadSubtitle.TextTransparency = 1
    LoadSubtitle.Parent = LoadTop

    local LoadRibbon = Instance.new("Frame")
    LoadRibbon.Size = UDim2.new(1, -28, 0, 2)
    LoadRibbon.AnchorPoint = Vector2.new(0.5, 1)
    LoadRibbon.Position = UDim2.new(0.5, 0, 1, 0)
    LoadRibbon.BackgroundColor3 = LYRA.accent
    LoadRibbon.BackgroundTransparency = 1
    LoadRibbon.BorderSizePixel = 0
    LoadRibbon.Parent = LoadTop
    local LoadRibbonGradient = Instance.new("UIGradient")
    LoadRibbonGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, LYRA.accent),
        ColorSequenceKeypoint.new(0.42, LYRA.glow),
        ColorSequenceKeypoint.new(0.72, LYRA.accent),
        ColorSequenceKeypoint.new(1, LYRA.success),
    })
    LoadRibbonGradient.Parent = LoadRibbon

    -- Centered hero and progress block, mirroring the unload card layout.
    local LoadHero = Instance.new("TextLabel")
    LoadHero.Text = config.Window.Subtitle or "IndoVoice Automation"
    LoadHero.Size = UDim2.new(1, -48, 0, 34)
    LoadHero.AnchorPoint = Vector2.new(0.5, 0.5)
    LoadHero.Position = UDim2.new(0.5, 0, 0.5, -14)
    LoadHero.BackgroundTransparency = 1
    LoadHero.TextColor3 = LYRA.accentGlow
    LoadHero.Font = Enum.Font.GothamBold
    LoadHero.TextSize = 24
    LoadHero.TextXAlignment = Enum.TextXAlignment.Center
    LoadHero.TextTransparency = 1
    LoadHero.Parent = LoadBG

    local LoadQuote = Instance.new("TextLabel")
    LoadQuote.Text = config.Build or "Christmas Edition"
    LoadQuote.Size = UDim2.new(1, -48, 0, 20)
    LoadQuote.AnchorPoint = Vector2.new(0.5, 0.5)
    LoadQuote.Position = UDim2.new(0.5, 0, 0.5, 16)
    LoadQuote.BackgroundTransparency = 1
    LoadQuote.TextColor3 = LYRA.dim
    LoadQuote.Font = Enum.Font.Gotham
    LoadQuote.TextSize = 10
    LoadQuote.TextXAlignment = Enum.TextXAlignment.Center
    LoadQuote.TextTransparency = 1
    LoadQuote.Parent = LoadBG

    local BarTrack = Instance.new("Frame")
    BarTrack.Size = UDim2.new(0, 320, 0, 4)
    BarTrack.AnchorPoint = Vector2.new(0.5, 0)
    BarTrack.Position = UDim2.new(0.5, 0, 0.5, 52)
    BarTrack.BackgroundColor3 = LYRA.panel2
    BarTrack.BackgroundTransparency = 1
    BarTrack.BorderSizePixel = 0
    BarTrack.Parent = LoadBG
    shared.corner(BarTrack, UDim.new(1, 0))

    local BarFill = Instance.new("Frame")
    BarFill.Size = UDim2.new(0, 0, 1, 0)
    BarFill.BackgroundColor3 = LYRA.accent
    BarFill.BackgroundTransparency = 1
    BarFill.BorderSizePixel = 0
    BarFill.Parent = BarTrack
    shared.corner(BarFill, UDim.new(1, 0))

    local LoadStatus = Instance.new("TextLabel")
    LoadStatus.Text = "Initializing..."
    LoadStatus.Size = UDim2.new(1, -48, 0, 20)
    LoadStatus.AnchorPoint = Vector2.new(0.5, 0.5)
    LoadStatus.Position = UDim2.new(0.5, 0, 0.5, 72)
    LoadStatus.BackgroundTransparency = 1
    LoadStatus.TextColor3 = LYRA.dim
    LoadStatus.Font = Enum.Font.Gotham
    LoadStatus.TextSize = 9
    LoadStatus.TextXAlignment = Enum.TextXAlignment.Center
    LoadStatus.TextTransparency = 1
    LoadStatus.Parent = LoadBG

    task.spawn(function()
        local stages = {
            {text = "Loading modules...", pct = 0.20},
            {text = "Setting up ESP...", pct = 0.45},
            {text = "Connecting FishZone...", pct = 0.65},
            {text = "Building GUI...", pct = 0.85},
            {text = "Welcome.", pct = 1.00},
        }
        -- Fade in the card chrome (same entrance as the gate and unload card).
        tweenProp(LoadBG, {BackgroundTransparency = 0}, 0.25)
        tweenProp(LoadStroke, {Transparency = 0.25}, 0.25)
        tweenProp(LoadGlow, {Transparency = 0.9}, 0.25)
        tweenProp(LoadTop, {BackgroundTransparency = 0}, 0.25)
        tweenProp(LoadDot, {BackgroundTransparency = 0}, 0.25)
        tweenProp(LoadDotStroke, {Transparency = 0.15}, 0.25)
        tweenProp(LoadDotGlow, {Transparency = 0.55}, 0.25)
        tweenProp(LoadCap, {BackgroundTransparency = 0}, 0.25)
        tweenProp(LoadShine, {BackgroundTransparency = 0.3}, 0.25)
        tweenProp(LoadTitle, {TextTransparency = 0}, 0.25)
        tweenProp(LoadSubtitle, {TextTransparency = 0}, 0.25)
        tweenProp(LoadRibbon, {BackgroundTransparency = 0.15}, 0.25)
        task.wait(0.15)
        tweenProp(LoadHero, {TextTransparency = 0}, 0.3)
        tweenProp(LoadQuote, {TextTransparency = 0}, 0.3)
        tweenProp(LoadStatus, {TextTransparency = 0}, 0.3)
        tweenProp(BarTrack, {BackgroundTransparency = 0}, 0.3)
        tweenProp(BarFill, {BackgroundTransparency = 0}, 0.3)
        task.wait(0.1)
        for _, stage in ipairs(stages) do
            LoadStatus.Text = stage.text
            tweenProp(BarFill, {Size = UDim2.new(stage.pct, 0, 1, 0)}, 0.25, Enum.EasingStyle.Quint)
            task.wait(0.15)
        end
        tweenProp(LoadBG, {BackgroundTransparency = 1}, 0.25)
        tweenProp(LoadStroke, {Transparency = 1}, 0.25)
        tweenProp(LoadGlow, {Transparency = 1}, 0.25)
        tweenProp(LoadTop, {BackgroundTransparency = 1}, 0.25)
        tweenProp(LoadDot, {BackgroundTransparency = 1}, 0.25)
        tweenProp(LoadDotStroke, {Transparency = 1}, 0.25)
        tweenProp(LoadDotGlow, {Transparency = 1}, 0.25)
        tweenProp(LoadCap, {BackgroundTransparency = 1}, 0.25)
        tweenProp(LoadShine, {BackgroundTransparency = 1}, 0.25)
        tweenProp(LoadTitle, {TextTransparency = 1}, 0.2)
        tweenProp(LoadSubtitle, {TextTransparency = 1}, 0.2)
        tweenProp(LoadRibbon, {BackgroundTransparency = 1}, 0.2)
        tweenProp(LoadHero, {TextTransparency = 1}, 0.2)
        tweenProp(LoadQuote, {TextTransparency = 1}, 0.2)
        tweenProp(LoadStatus, {TextTransparency = 1}, 0.2)
        tweenProp(BarTrack, {BackgroundTransparency = 1}, 0.2)
        tweenProp(BarFill, {BackgroundTransparency = 1}, 0.2)
        task.wait(0.25)
        pcall(function() LoadGui:Destroy() end)
    end)
    end

    -- ═══════════════════════════════════════════
    -- MAIN GUI
    -- ═══════════════════════════════════════════
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "LyraHub_Main"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.DisplayOrder = 999
    pcall(function() ScreenGui.Parent = game:GetService("CoreGui") end)
    if not ScreenGui.Parent then ScreenGui.Parent = lp:WaitForChild("PlayerGui") end

    -- Uniform zoom for the whole hub. A UIScale on the ScreenGui multiplies the
    -- size and offsets of every descendant (window, tabs, admin menu, drop
    -- shadow), so the 680x520 layout below renders config.UI.Scale times larger
    -- without rescaling each offset by hand.
    local HUB_SCALE = (config.UI and tonumber(config.UI.Scale)) or 1.2
    local HubScale = Instance.new("UIScale")
    HubScale.Name = "LyraHubScale"
    HubScale.Scale = HUB_SCALE
    HubScale.Parent = ScreenGui

    -- Main frame: wider (620x420 design size; HUB_SCALE renders it larger)
    local Main = Instance.new("Frame")
    Main.Size = UDim2.new(0, config.Window.Size.X, 0, config.Window.Size.Y)
    Main.Position = UDim2.new(0.5, -config.Window.Size.X / 2, 0.5, -config.Window.Size.Y / 2)
    Main.BackgroundColor3 = LYRA.bg
    Main.BorderSizePixel = 0
    Main.ClipsDescendants = true
    Main.ZIndex = 2
    Main.Parent = ScreenGui
    shared.corner(Main, UDim.new(0, 14))
    -- Kept on the gui table so core.applyTheme can repaint it when the user
    -- switches theme variants (the gradient is a ColorSequence, not a color).
    local MainGradient = shared.gradient(Main, LYRA.bg, LYRA.bg2, 90)
    local MainGlow = shared.glow(Main, LYRA.glow, 3, 0.9)
    local MainStroke = shared.stroke(Main, LYRA.divider, 1, 0.15)
    -- Soft drop shadow behind the window (follows on drag, hides on minimize)
    local MainShadow = shared.shadow(Main, { ExtendX = 10, ExtendY = 10, Transparency = 0.72, OffsetY = 0 })

    -- ═══════════════════════════════════════════
    -- TOP BAR (draggable)
    -- ═══════════════════════════════════════════
    local TopBar = Instance.new("Frame")
    TopBar.Size = UDim2.new(1, 0, 0, 52)
    TopBar.Position = UDim2.new(0, 0, 0, 0)
    TopBar.BackgroundColor3 = LYRA.topbar
    TopBar.BorderSizePixel = 0
    TopBar.Parent = Main
    shared.corner(TopBar, UDim.new(0, 14))

    shared.ornament(TopBar, {
        Name = "AccentDot", Size = 12, Position = UDim2.fromOffset(23, 26), ZIndex = 3,
    })

    local TopBarSub = Instance.new("TextLabel")
    TopBarSub.Name = "TopBarSubtitle"
    TopBarSub.Text = string.upper(config.Window.Subtitle or "IndoVoice Automation")
    TopBarSub.Size = UDim2.new(0, 340, 0, 12)
    TopBarSub.Position = UDim2.fromOffset(36, 28)
    TopBarSub.BackgroundTransparency = 1
    TopBarSub.TextColor3 = LYRA.faint
    TopBarSub.Font = Enum.Font.GothamBold
    TopBarSub.TextSize = 8
    TopBarSub.TextXAlignment = Enum.TextXAlignment.Left
    TopBarSub.Parent = TopBar

    shared.festiveBand(TopBar, { ZIndex = 2 })

    local TopBarTitle = Instance.new("TextLabel")
    TopBarTitle.Text = config.Window.Title or "LyraHub"
    TopBarTitle.Size = UDim2.new(0, 320, 0, 18)
    TopBarTitle.Position = UDim2.new(0, 36, 0, 10)
    TopBarTitle.BackgroundTransparency = 1
    TopBarTitle.TextColor3 = LYRA.text
    TopBarTitle.Font = Enum.Font.GothamBold
    TopBarTitle.TextSize = 14
    TopBarTitle.TextXAlignment = Enum.TextXAlignment.Left
    TopBarTitle.Parent = TopBar

    -- Minimize button
    local MinBtn = Instance.new("TextButton")
    MinBtn.Text = "—"
    MinBtn.Size = UDim2.new(0, 28, 0, 26)
    MinBtn.Position = UDim2.new(1, -72, 0, 13)
    MinBtn.BackgroundColor3 = LYRA.panel2
    MinBtn.TextColor3 = LYRA.text
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.TextSize = 14
    MinBtn.BorderSizePixel = 0
    MinBtn.AutoButtonColor = false
    MinBtn.Parent = TopBar
    shared.corner(MinBtn, UDim.new(0, 8))
    -- Read LYRA.accent on each hover so the color follows Santa / Holly.
    MinBtn.MouseEnter:Connect(function() shared.tween(MinBtn, { BackgroundColor3 = LYRA.accent }, 0.12) end)
    MinBtn.MouseLeave:Connect(function() shared.tween(MinBtn, { BackgroundColor3 = LYRA.panel2 }, 0.2) end)

    -- Close button
    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Text = "✕"
    CloseBtn.Size = UDim2.new(0, 28, 0, 26)
    CloseBtn.Position = UDim2.new(1, -40, 0, 13)
    CloseBtn.BackgroundColor3 = LYRA.danger:Lerp(LYRA.panel, 0.74)
    CloseBtn.TextColor3 = LYRA.danger:Lerp(LYRA.text, 0.55)
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.TextSize = 13
    CloseBtn.BorderSizePixel = 0
    CloseBtn.AutoButtonColor = false
    CloseBtn.Parent = TopBar
    shared.corner(CloseBtn, UDim.new(0, 8))
    hoverButton(CloseBtn, LYRA.danger:Lerp(LYRA.panel, 0.74), LYRA.danger:Lerp(LYRA.panel, 0.58))

    -- ═══════════════════════════════════════════
    -- DRAG LOGIC (top bar + bottom line)
    -- ═══════════════════════════════════════════
    local dragging, dragStart, startPos

    local function beginDrag(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = Main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end

    local function updateDrag(input)
        if dragging then
            -- Offsets are in unscaled layout units, so divide the cursor delta
            -- by HUB_SCALE to keep the window under the pointer.
            local delta = (input.Position - dragStart) / HUB_SCALE
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            if MainShadow then
                MainShadow.Position = UDim2.new(Main.Position.X.Scale, Main.Position.X.Offset - 5, Main.Position.Y.Scale, Main.Position.Y.Offset - 5)
            end
        end
    end

    TopBar.InputBegan:Connect(beginDrag)
    UserInputService.InputChanged:Connect(updateDrag)

    -- Bottom drag line
    local DragBar = Instance.new("Frame")
    DragBar.Size = UDim2.new(0, 80, 0, 4)
    DragBar.AnchorPoint = Vector2.new(0.5, 0)
    DragBar.Position = UDim2.new(0.5, 0, 1, -10)
    DragBar.BackgroundColor3 = LYRA.accentDark
    DragBar.BorderSizePixel = 0
    DragBar.Parent = Main
    shared.corner(DragBar, UDim.new(1, 0))

    local DragHit = Instance.new("TextButton")
    DragHit.Size = UDim2.new(0, 140, 0, 16)
    DragHit.AnchorPoint = Vector2.new(0.5, 0)
    DragHit.Position = UDim2.new(0.5, 0, 1, -14)
    DragHit.Text = ""
    DragHit.BackgroundTransparency = 1
    DragHit.Parent = Main
    DragHit.InputBegan:Connect(beginDrag)

    -- Minimized orb (circular "L" button, hidden by default)
    local MinimizedOrb = Instance.new("TextButton")
    MinimizedOrb.Size = UDim2.new(0, 172, 0, 40)
    MinimizedOrb.Position = UDim2.new(1, -192, 1, -64)
    MinimizedOrb.AnchorPoint = Vector2.new(0, 0)
    MinimizedOrb.BackgroundColor3 = LYRA.accent
    MinimizedOrb.Text = "LyraHub"
    MinimizedOrb.TextColor3 = LYRA.text
    MinimizedOrb.Font = Enum.Font.GothamBold
    MinimizedOrb.TextSize = 12
    MinimizedOrb.BorderSizePixel = 0
    MinimizedOrb.AutoButtonColor = false
    MinimizedOrb.Visible = false
    MinimizedOrb.Parent = ScreenGui
    shared.corner(MinimizedOrb, UDim.new(1, 0))
    local OrbStroke = shared.stroke(MinimizedOrb, LYRA.accentGlow, 1.5, 0)

    -- ═══════════════════════════════════════════
    -- SIDEBAR (wider: 130px)
    -- ═══════════════════════════════════════════
    local Sidebar = Instance.new("Frame")
    Sidebar.Size = UDim2.new(0, 160, 1, -52)
    Sidebar.Position = UDim2.new(0, 0, 0, 52)
    Sidebar.BackgroundColor3 = LYRA.sidebar
    Sidebar.BorderSizePixel = 0
    Sidebar.Parent = Main

    -- Hub name in sidebar
    local Title = Instance.new("TextLabel")
    Title.Text = "LyraHub"
    Title.Size = UDim2.new(1, -28, 0, 18)
    Title.Position = UDim2.new(0, 14, 0, 12)
    Title.BackgroundTransparency = 1
    Title.TextColor3 = LYRA.accentGlow
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = Sidebar

    local Subtitle = Instance.new("TextLabel")
    Subtitle.Text = string.upper(config.Build or "Christmas Edition")
    Subtitle.Size = UDim2.new(1, -28, 0, 12)
    Subtitle.TextTruncate = Enum.TextTruncate.AtEnd
    Subtitle.Position = UDim2.new(0, 14, 0, 32)
    Subtitle.BackgroundTransparency = 1
    Subtitle.TextColor3 = LYRA.dim
    Subtitle.Font = Enum.Font.Gotham
    Subtitle.Font = Enum.Font.GothamBold
    Subtitle.TextSize = 8
    Subtitle.TextXAlignment = Enum.TextXAlignment.Left
    Subtitle.Parent = Sidebar

    -- Sidebar separator
    local SepLine = Instance.new("Frame")
    SepLine.Size = UDim2.new(1, -28, 0, 1)
    SepLine.AnchorPoint = Vector2.new(0.5, 0)
    SepLine.Position = UDim2.new(0.5, 0, 0, 58)
    SepLine.BackgroundColor3 = LYRA.divider
    SepLine.BorderSizePixel = 0
    SepLine.Parent = Sidebar

    -- Header / HeaderMask (API contract)
    local Header = Instance.new("Frame")
    Header.Size = UDim2.new(1, 0, 0, 64)
    Header.Position = UDim2.new(0, 0, 0, 0)
    Header.BackgroundTransparency = 1
    Header.BorderSizePixel = 0
    Header.Parent = Sidebar

    local HeaderMask = Instance.new("Frame")
    HeaderMask.Size = UDim2.new(1, 0, 0, 1)
    HeaderMask.Position = UDim2.new(0, 0, 0, 64)
    HeaderMask.BackgroundTransparency = 1
    HeaderMask.BorderSizePixel = 0
    HeaderMask.Parent = Sidebar

    -- TabsBar (nav area)
    local TabsBar = Instance.new("Frame")
    TabsBar.Size = UDim2.new(1, 0, 1, -70)
    TabsBar.Position = UDim2.new(0, 0, 0, 64)
    TabsBar.BackgroundTransparency = 1
    TabsBar.BorderSizePixel = 0
    TabsBar.ClipsDescendants = true
    TabsBar.Parent = Sidebar

    -- Sidebar nav buttons (full text, vertical)
    local tabNames = {"About", "Players", "Fishing", "Mining", "Fun", "Settings", "Logs"}
    local tabIcons = {"About", "Players", "Fishing", "Mining", "Fun", "Settings", "Logs"}
    local TabButtons = {}

    for i, name in ipairs(tabNames) do
        local btn = Instance.new("TextButton")
        btn.Text = tabIcons[i]
        btn.Size = UDim2.new(1, -24, 0, 36)
        btn.Position = UDim2.new(0, 12, 0, (i - 1) * 42)
        btn.BackgroundColor3 = (i == 1) and LYRA.accent or LYRA.panel2
        btn.BackgroundTransparency = (i == 1) and 0 or 1
        btn.TextColor3 = (i == 1) and LYRA.text or LYRA.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.BorderSizePixel = 0
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.BackgroundColor3 = LYRA.panel2
        btn.AutoButtonColor = false
        btn.Parent = TabsBar
        local tabPad = Instance.new("UIPadding")
        tabPad.PaddingLeft = UDim.new(0, 14)
        tabPad.Parent = btn
        local indicator = Instance.new("Frame")
        indicator.Name = "Indicator"
        indicator.Size = UDim2.fromOffset(3, 16)
        indicator.Position = UDim2.new(0, 0, 0.5, -8)
        indicator.BackgroundColor3 = LYRA.accent
        indicator.BackgroundTransparency = (i == 1) and 0 or 1
        indicator.BorderSizePixel = 0
        indicator.Parent = btn
        shared.corner(indicator, UDim.new(1, 0))
        local tabName = name
        btn.MouseButton1Click:Connect(function()
            for otherName, otherBtn in pairs(TabButtons) do
                local ind = otherBtn:FindFirstChild("Indicator")
                if ind then ind.BackgroundTransparency = (otherName == tabName) and 0 or 1 end
            end
        end)
        shared.corner(btn, UDim.new(0, 8))
        TabButtons[name] = btn
    end

    -- ═══════════════════════════════════════════
    -- CONTENT AREA
    -- ═══════════════════════════════════════════
    local Content = Instance.new("Frame")
    Content.Size = UDim2.new(1, -184, 1, -76)
    Content.Position = UDim2.new(0, 172, 0, 64)
    Content.BackgroundColor3 = LYRA.panel
    Content.BackgroundTransparency = 0.3
    Content.BorderSizePixel = 0
    Content.ClipsDescendants = true
    Content.Parent = Main
    shared.corner(Content, UDim.new(0, 12))
    local ContentStroke = shared.stroke(Content, LYRA.divider, 1, 0.35)

    -- Tab content frames
    local Tabs = {}
    for i, name in ipairs(tabNames) do
        local f = Instance.new("Frame")
        f.Name = name .. "Tab"
        f.Size = UDim2.new(1, 0, 1, 0)
        f.BackgroundTransparency = 1
        f.Visible = (i == 1)
        f.Parent = Content
        Tabs[name] = f
    end

    -- ═══════════════════════════════════════════
    -- ABOUT TAB
    -- ═══════════════════════════════════════════
    local AboutTitle = Instance.new("TextLabel")
    AboutTitle.Size = UDim2.new(1, -24, 0, 28)
    AboutTitle.Position = UDim2.new(0, 12, 0, 16)
    AboutTitle.BackgroundTransparency = 1
    AboutTitle.Text = "LyraHub"
    AboutTitle.TextColor3 = LYRA.accentGlow
    AboutTitle.Font = Enum.Font.GothamBold
    AboutTitle.TextSize = 20
    AboutTitle.TextXAlignment = Enum.TextXAlignment.Left
    AboutTitle.Parent = Tabs.About

    local AboutSub = Instance.new("TextLabel")
    AboutSub.Size = UDim2.new(1, -24, 0, 18)
    AboutSub.Position = UDim2.new(0, 12, 0, 44)
    AboutSub.BackgroundTransparency = 1
    AboutSub.Text = "Automation tools for IndoVoice"
    AboutSub.TextColor3 = LYRA.dim
    AboutSub.Font = Enum.Font.Gotham
    AboutSub.TextSize = 12
    AboutSub.TextXAlignment = Enum.TextXAlignment.Left
    AboutSub.Parent = Tabs.About

    local AboutSep = Instance.new("Frame")
    AboutSep.Size = UDim2.new(1, -24, 0, 1)
    AboutSep.Position = UDim2.new(0, 12, 0, 68)
    AboutSep.BackgroundColor3 = LYRA.divider
    AboutSep.BorderSizePixel = 0
    AboutSep.Parent = Tabs.About

    local AboutDiscord = Instance.new("TextLabel")
    AboutDiscord.Size = UDim2.new(1, -20, 0, 20)
    AboutDiscord.Position = UDim2.new(0, 12, 0, 80)
    AboutDiscord.BackgroundTransparency = 1
    AboutDiscord.Text = "Discord: Ahzencal"
    AboutDiscord.TextColor3 = LYRA.text
    AboutDiscord.Font = Enum.Font.GothamBold
    AboutDiscord.TextSize = 13
    AboutDiscord.TextXAlignment = Enum.TextXAlignment.Left
    AboutDiscord.Parent = Tabs.About

    local AboutSaweria = Instance.new("TextLabel")
    AboutSaweria.Size = UDim2.new(1, -110, 0, 20)
    AboutSaweria.Position = UDim2.new(0, 12, 0, 104)
    AboutSaweria.BackgroundTransparency = 1
    AboutSaweria.Text = "Saweria: saweria.co/ahzencal"
    AboutSaweria.TextColor3 = LYRA.text
    AboutSaweria.Font = Enum.Font.GothamBold
    AboutSaweria.TextSize = 13
    AboutSaweria.TextXAlignment = Enum.TextXAlignment.Left
    AboutSaweria.Parent = Tabs.About

    local CopySaweriaBtn = Instance.new("TextButton")
    CopySaweriaBtn.Size = UDim2.new(0, 80, 0, 26)
    CopySaweriaBtn.Position = UDim2.new(1, -92, 0, 102)
    CopySaweriaBtn.BackgroundColor3 = LYRA.accent
    CopySaweriaBtn.Text = "Copy"
    CopySaweriaBtn.TextColor3 = LYRA.text
    CopySaweriaBtn.Font = Enum.Font.GothamBold
    CopySaweriaBtn.TextSize = 11
    CopySaweriaBtn.BorderSizePixel = 0
    CopySaweriaBtn.AutoButtonColor = false
    CopySaweriaBtn.Parent = Tabs.About
    shared.corner(CopySaweriaBtn, UDim.new(0, 8))

    local AboutSep2 = Instance.new("Frame")
    AboutSep2.Size = UDim2.new(1, -20, 0, 1)
    AboutSep2.Position = UDim2.new(0, 12, 0, 138)
    AboutSep2.BackgroundColor3 = LYRA.divider
    AboutSep2.BorderSizePixel = 0
    AboutSep2.Parent = Tabs.About

    local AboutDesc = Instance.new("TextLabel")
    AboutDesc.Size = UDim2.new(1, -20, 0, 60)
    AboutDesc.Position = UDim2.new(0, 12, 0, 146)
    AboutDesc.BackgroundTransparency = 1
    AboutDesc.Text = "LyraHub is a multi-feature automation hub for IndoVoice. Features include auto fishing, auto mining, zone TP, ore/fish selling, gacha rolling, player ESP/TP/beam, hotspot ESP, auto clicker, webhook logging, and more — all in a custom UI with persistent settings."
    AboutDesc.TextColor3 = LYRA.dim
    AboutDesc.Font = Enum.Font.Gotham
    AboutDesc.TextSize = 11
    AboutDesc.TextWrapped = true
    AboutDesc.TextXAlignment = Enum.TextXAlignment.Left
    AboutDesc.TextYAlignment = Enum.TextYAlignment.Top
    AboutDesc.Parent = Tabs.About

    local AboutCreator = Instance.new("TextLabel")
    AboutCreator.Size = UDim2.new(1, -20, 0, 36)
    AboutCreator.Position = UDim2.new(0, 12, 0, 210)
    AboutCreator.BackgroundTransparency = 1
    AboutCreator.Text = "Created By: Ahzencal\nLyraHub est. 2026"
    AboutCreator.TextColor3 = LYRA.dim
    AboutCreator.Font = Enum.Font.Gotham
    AboutCreator.TextSize = 11
    AboutCreator.TextXAlignment = Enum.TextXAlignment.Left
    AboutCreator.TextYAlignment = Enum.TextYAlignment.Top
    AboutCreator.Parent = Tabs.About

    -- ── Session Stats Dashboard ──
    local DashboardCard = Instance.new("Frame")
    DashboardCard.Size = UDim2.new(1, -24, 0, 76)
    DashboardCard.Position = UDim2.new(0, 12, 0, 252)
    DashboardCard.BackgroundColor3 = LYRA.panel2
    DashboardCard.BorderSizePixel = 0
    DashboardCard.Parent = Tabs.About
    shared.corner(DashboardCard, UDim.new(0, 10))
    shared.stroke(DashboardCard, LYRA.divider, 1, 0.55)

    local DashTitle = Instance.new("TextLabel")
    DashTitle.Size = UDim2.new(1, -16, 0, 18)
    DashTitle.Position = UDim2.new(0, 8, 0, 6)
    DashTitle.BackgroundTransparency = 1
    DashTitle.Text = "SESSION OVERVIEW"
    DashTitle.TextColor3 = LYRA.accentGlow
    DashTitle.Font = Enum.Font.GothamBold
    DashTitle.TextSize = 11
    DashTitle.TextXAlignment = Enum.TextXAlignment.Left
    DashTitle.Parent = DashboardCard

    local DashEarnings = Instance.new("TextLabel")
    DashEarnings.Size = UDim2.new(0.5, -8, 0, 16)
    DashEarnings.Position = UDim2.new(0, 8, 0, 26)
    DashEarnings.BackgroundTransparency = 1
    DashEarnings.Text = "Ropiah Earned: 0"
    DashEarnings.TextColor3 = LYRA.text
    DashEarnings.Font = Enum.Font.Gotham
    DashEarnings.TextSize = 10
    DashEarnings.TextXAlignment = Enum.TextXAlignment.Left
    DashEarnings.Parent = DashboardCard

    local DashSessionTime = Instance.new("TextLabel")
    DashSessionTime.Size = UDim2.new(0.5, -8, 0, 16)
    DashSessionTime.Position = UDim2.new(0.5, 0, 0, 26)
    DashSessionTime.BackgroundTransparency = 1
    DashSessionTime.Text = "Uptime: 00:00:00"
    DashSessionTime.TextColor3 = LYRA.dim
    DashSessionTime.Font = Enum.Font.Gotham
    DashSessionTime.TextSize = 10
    DashSessionTime.TextXAlignment = Enum.TextXAlignment.Left
    DashSessionTime.Parent = DashboardCard

    local DashActions = Instance.new("TextLabel")
    DashActions.Size = UDim2.new(1, -16, 0, 16)
    DashActions.Position = UDim2.new(0, 8, 0, 46)
    DashActions.BackgroundTransparency = 1
    DashActions.Text = "Catches: 0  |  Mined: 0  |  Gachas: 0"
    DashActions.TextColor3 = LYRA.dim
    DashActions.Font = Enum.Font.Gotham
    DashActions.TextSize = 10
    DashActions.TextXAlignment = Enum.TextXAlignment.Left
    DashActions.Parent = DashboardCard

    local AboutVersion = Instance.new("TextLabel")
    AboutVersion.Size = UDim2.new(1, -20, 0, 20)
    AboutVersion.Position = UDim2.new(0, 10, 1, -24)
    AboutVersion.BackgroundTransparency = 1
    AboutVersion.Text = "Christmas Edition | LyraHub UI"
    AboutVersion.TextColor3 = LYRA.dim
    AboutVersion.Font = Enum.Font.Code
    AboutVersion.TextSize = 10
    AboutVersion.TextXAlignment = Enum.TextXAlignment.Left
    AboutVersion.Parent = Tabs.About

    -- ═══════════════════════════════════════════
    -- PLAYERS TAB
    -- ═══════════════════════════════════════════
    -- Admin menu container.
    -- The Player Admin Menu module (modules/adminmenu.lua) builds the target
    -- list + ESP / BEAM / VIEW / TP controls inside this frame, replacing the
    -- old one-row-per-player buttons (ESP / Beam / TP / View).
    local Admin = Instance.new("Frame")
    Admin.Name = "AdminMenu"
    Admin.Size = UDim2.new(1, 0, 1, 0)
    Admin.BackgroundTransparency = 1
    Admin.BorderSizePixel = 0
    Admin.Parent = Tabs.Players

    -- ═══════════════════════════════════════════
    -- FISHING TAB (combined FishZone + AutoFish)
    -- ═══════════════════════════════════════════
    local function makeActionButton(parent, text, y, color)
        local b = Instance.new("TextButton")
        b.Text = text
        b.Size = UDim2.new(1, -20, 0, 32)
        b.Position = UDim2.new(0, 10, 0, y)
        b.BackgroundColor3 = color
        local brightness = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
        b.TextColor3 = brightness > 0.5 and LYRA.bg or LYRA.text
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.BorderSizePixel = 0
        b.Parent = parent
        shared.corner(b, UDim.new(0, 8))
        b.AutoButtonColor = false
        b.TextXAlignment = Enum.TextXAlignment.Left
        local bpad = Instance.new("UIPadding")
        bpad.PaddingLeft = UDim.new(0, 14)
        bpad.Parent = b
        shared.stroke(b, LYRA.divider, 1, 0.55)
        local bscale = Instance.new("UIScale")
        bscale.Parent = b
        b.MouseEnter:Connect(function() shared.tween(b, { BackgroundTransparency = 0.1 }, 0.12) end)
        b.MouseLeave:Connect(function() shared.tween(b, { BackgroundTransparency = 0 }, 0.18) end)
        b.MouseButton1Down:Connect(function() shared.tween(bscale, { Scale = 0.985 }, 0.06) end)
        b.MouseButton1Up:Connect(function() shared.tween(bscale, { Scale = 1 }, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end)
        return b
    end

    local function pageCard(parent, y, height)
        local c = Instance.new("Frame")
        c.Name = "SectionCard"
        c.Size = UDim2.new(1, -12, 0, height)
        c.Position = UDim2.new(0, 6, 0, y)
        c.BackgroundColor3 = LYRA.panel2
        c.BackgroundTransparency = 0.55
        c.BorderSizePixel = 0
        c.ZIndex = 0
        c.Parent = parent
        shared.corner(c, UDim.new(0, 10))
        shared.stroke(c, LYRA.divider, 1, 0.65)
        return c
    end

    local FishScroll = Instance.new("ScrollingFrame")
    FishScroll.Size = UDim2.new(1, 0, 1, 0)
    FishScroll.BackgroundTransparency = 1
    FishScroll.BorderSizePixel = 0
    FishScroll.ScrollBarThickness = 4
    FishScroll.ScrollBarImageColor3 = LYRA.accent
    FishScroll.ScrollBarImageTransparency = 0.35
    FishScroll.CanvasSize = UDim2.new(0, 0, 0, 760)
    FishScroll.Parent = Tabs.Fishing

    local FishingTitle = Instance.new("TextLabel")
    FishingTitle.Size = UDim2.new(1, -100, 0, 16)
    FishingTitle.Position = UDim2.new(0, 10, 0, 8)
    FishingTitle.BackgroundTransparency = 1
    FishingTitle.Text = "AUTO FISHING"
    FishingTitle.TextColor3 = LYRA.accentGlow
    FishingTitle.Font = Enum.Font.GothamBold
    FishingTitle.TextSize = 11
    FishingTitle.TextXAlignment = Enum.TextXAlignment.Left
    FishingTitle.Parent = FishScroll

    local FishingBadge = Instance.new("Frame")
    FishingBadge.Size = UDim2.new(0, 68, 0, 18)
    FishingBadge.Position = UDim2.new(1, -78, 0, 8)
    FishingBadge.BackgroundColor3 = LYRA.panel2
    FishingBadge.BorderSizePixel = 0
    FishingBadge.Parent = FishScroll
    shared.corner(FishingBadge, UDim.new(0, 9))
    shared.stroke(FishingBadge, LYRA.divider, 1, 0.5)

    local FishingBadgeText = Instance.new("TextLabel")
    FishingBadgeText.Size = UDim2.new(1, 0, 1, 0)
    FishingBadgeText.BackgroundTransparency = 1
    FishingBadgeText.Text = "LIVE"
    FishingBadgeText.TextColor3 = LYRA.accentGlow
    FishingBadgeText.Font = Enum.Font.GothamBold
    FishingBadgeText.TextSize = 9
    FishingBadgeText.Parent = FishingBadge

    -- Buttons
    local ZoneESPBtn = makeActionButton(FishScroll, "FishZone ESP: OFF", 34, LYRA.accent)
    local AutoTPBtn = makeActionButton(FishScroll, "Auto TP Active FishZone: OFF", 68, LYRA.tp)
    local AutoFishToggleBtn = makeActionButton(FishScroll, "Auto Fish: OFF", 102, LYRA.accent)
    local AutoSellBtn = makeActionButton(FishScroll, "Auto Sell Fish: OFF", 136, LYRA.warn)
    local SellNowBtn = makeActionButton(FishScroll, "Sell All Now", 170, LYRA.accent)
    local FollowBtn = makeActionButton(FishScroll, "Follow: OFF", 204, LYRA.danger)

    -- Follow UI built via helper to keep local count under 200
    local function makeFollowUI(parent, yPos, selectedY)
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1, -20, 0, 120)
        f.Position = UDim2.new(0, 10, 0, yPos)
        f.BackgroundColor3 = LYRA.panel2
        f.BorderSizePixel = 0
        f.ClipsDescendants = true
        f.Parent = parent
        shared.corner(f, UDim.new(0, 8))
        shared.stroke(f, LYRA.divider, 1, 0.6)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 20)
        lbl.BackgroundTransparency = 1
        lbl.Text = "Select Player:"
        lbl.TextColor3 = LYRA.dim
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 10
        lbl.Parent = f

        local list = Instance.new("ScrollingFrame")
        list.Size = UDim2.new(1, -8, 1, -22)
        list.Position = UDim2.new(0, 4, 0, 20)
        list.BackgroundTransparency = 1
        list.BorderSizePixel = 0
        list.ScrollBarThickness = 3
        list.AutomaticCanvasSize = Enum.AutomaticSize.Y
        list.Active = true -- Enable input for child buttons
        list.Parent = f
        Instance.new("UIListLayout", list).Padding = UDim.new(0, 2)

        local sel = Instance.new("TextLabel")
        sel.Size = UDim2.new(1, -20, 0, 14)
        sel.Position = UDim2.new(0, 10, 0, selectedY)
        sel.BackgroundTransparency = 1
        sel.Text = "Following: None"
        sel.TextColor3 = LYRA.warn
        sel.Font = Enum.Font.GothamBold
        sel.TextSize = 10
        sel.TextXAlignment = Enum.TextXAlignment.Left
        sel.Parent = parent

        return f, list, sel
    end

    local FollowDropdownFrame, FollowPlayerList, FollowSelectedLbl = makeFollowUI(FishScroll, 238, 362)

    -- AutoFish Status
    local AutoFishStatus = Instance.new("TextLabel")
    AutoFishStatus.Size = UDim2.new(1, -200, 0, 18)
    AutoFishStatus.Position = UDim2.new(0, 10, 0, 380)
    AutoFishStatus.BackgroundTransparency = 1
    AutoFishStatus.TextColor3 = LYRA.dim
    AutoFishStatus.Text = "Fish: Idle"
    AutoFishStatus.Font = Enum.Font.GothamBold
    AutoFishStatus.TextSize = 11
    AutoFishStatus.TextXAlignment = Enum.TextXAlignment.Left
    AutoFishStatus.TextTruncate = Enum.TextTruncate.AtEnd
    AutoFishStatus.Parent = FishScroll

    -- Rolling cycle stats (avg / min-max / samples), right-aligned on the stage
    -- row. Filled by modules/fishing.lua from the last CycleStatsWindow fish.
    local AutoFishPacing = Instance.new("TextLabel")
    AutoFishPacing.Size = UDim2.new(0, 170, 0, 18)
    AutoFishPacing.Position = UDim2.new(1, -180, 0, 380)
    AutoFishPacing.BackgroundTransparency = 1
    AutoFishPacing.TextColor3 = LYRA.dim
    AutoFishPacing.Text = "avg - | - | n0"
    AutoFishPacing.Font = Enum.Font.Gotham
    AutoFishPacing.TextSize = 10
    AutoFishPacing.TextXAlignment = Enum.TextXAlignment.Right
    AutoFishPacing.Parent = FishScroll

    local AutoFishLastCatch = Instance.new("TextLabel")
    AutoFishLastCatch.Size = UDim2.new(1, -20, 0, 16)
    AutoFishLastCatch.Position = UDim2.new(0, 10, 0, 400)
    AutoFishLastCatch.BackgroundTransparency = 1
    AutoFishLastCatch.TextColor3 = LYRA.dim
    AutoFishLastCatch.Text = "Last: -"
    AutoFishLastCatch.Font = Enum.Font.Gotham
    AutoFishLastCatch.TextSize = 10
    AutoFishLastCatch.TextXAlignment = Enum.TextXAlignment.Left
    AutoFishLastCatch.Parent = FishScroll

    -- Zone Status
    local ZoneStatus = Instance.new("TextLabel")
    ZoneStatus.Size = UDim2.new(1, -20, 0, 16)
    ZoneStatus.Position = UDim2.new(0, 10, 0, 418)
    ZoneStatus.BackgroundTransparency = 1
    ZoneStatus.TextColor3 = LYRA.text
    ZoneStatus.Text = "Zone: Idle"
    ZoneStatus.Font = Enum.Font.Gotham
    ZoneStatus.TextSize = 10
    ZoneStatus.TextXAlignment = Enum.TextXAlignment.Left
    ZoneStatus.Parent = FishScroll

    -- Separator
    local FishSep1 = Instance.new("Frame")
    FishSep1.Size = UDim2.new(1, -20, 0, 1)
    FishSep1.Position = UDim2.new(0, 10, 0, 442)
    FishSep1.BackgroundColor3 = LYRA.panel2
    FishSep1.BorderSizePixel = 0
    FishSep1.Parent = FishScroll

    -- Config section
    local SellIntervalLbl = Instance.new("TextLabel")
    SellIntervalLbl.Size = UDim2.new(0, 100, 0, 20)
    SellIntervalLbl.Position = UDim2.new(0, 10, 0, 450)
    SellIntervalLbl.BackgroundTransparency = 1
    SellIntervalLbl.Text = "Sell Interval (s):"
    SellIntervalLbl.TextColor3 = LYRA.dim
    SellIntervalLbl.Font = Enum.Font.Gotham
    SellIntervalLbl.TextSize = 10
    SellIntervalLbl.TextXAlignment = Enum.TextXAlignment.Left
    SellIntervalLbl.Parent = FishScroll

    local SellIntervalInput = Instance.new("TextBox")
    SellIntervalInput.Size = UDim2.new(0, 76, 0, 24)
    SellIntervalInput.Position = UDim2.new(0, 126, 0, 448)
    SellIntervalInput.BackgroundColor3 = LYRA.panel2
    SellIntervalInput.TextColor3 = LYRA.text
    SellIntervalInput.Text = tostring(config.AutoSell and config.AutoSell.Interval or 3600)
    SellIntervalInput.Font = Enum.Font.Code
    SellIntervalInput.TextSize = 10
    SellIntervalInput.ClearTextOnFocus = false
    SellIntervalInput.BorderSizePixel = 0
    SellIntervalInput.Parent = FishScroll
    shared.corner(SellIntervalInput, UDim.new(0, 6))
    shared.stroke(SellIntervalInput, LYRA.divider, 1, 0.5)

    -- Sell Rarity selection (moved from Settings)
    local SellRarityTitle = Instance.new("TextLabel")
    SellRarityTitle.Size = UDim2.new(1, -20, 0, 16)
    SellRarityTitle.Position = UDim2.new(0, 10, 0, 478)
    SellRarityTitle.BackgroundTransparency = 1
    SellRarityTitle.Text = "Sell Rarities:"
    SellRarityTitle.TextColor3 = LYRA.dim
    SellRarityTitle.Font = Enum.Font.Gotham
    SellRarityTitle.TextSize = 10
    SellRarityTitle.TextXAlignment = Enum.TextXAlignment.Left
    SellRarityTitle.Parent = FishScroll

    local allRarities = {"Common", "Uncommon", "Rare", "Epic", "Legend", "Mythic", "Ancient"}
    local SellRarityButtons = {}
    for i, rarity in ipairs(allRarities) do
        local btn = Instance.new("TextButton")
        btn.Text = rarity
        btn.Size = UDim2.new(0, 56, 0, 20)
        btn.Position = UDim2.new(0, 10 + ((i - 1) % 5) * 62, 0, 496 + math.floor((i - 1) / 5) * 24)
        btn.BackgroundColor3 = LYRA.success
        btn.BackgroundTransparency = 0.2
        btn.TextColor3 = LYRA.bg
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 9
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Parent = FishScroll
        shared.corner(btn, UDim.new(0, 5))
        SellRarityButtons[rarity] = btn
    end

    -- Separator 2
    local FishSep2 = Instance.new("Frame")
    FishSep2.Size = UDim2.new(1, -20, 0, 1)
    FishSep2.Position = UDim2.new(0, 10, 0, 556)
    FishSep2.BackgroundColor3 = LYRA.panel2
    FishSep2.BorderSizePixel = 0
    FishSep2.Parent = FishScroll

    -- Fish Caught Stats
    local FishStatsTitle = Instance.new("TextLabel")
    FishStatsTitle.Size = UDim2.new(1, -20, 0, 18)
    FishStatsTitle.Position = UDim2.new(0, 10, 0, 564)
    FishStatsTitle.BackgroundTransparency = 1
    FishStatsTitle.Text = "CATCH STATS"
    FishStatsTitle.TextColor3 = LYRA.accentGlow
    FishStatsTitle.Font = Enum.Font.GothamBold
    FishStatsTitle.TextSize = 11
    FishStatsTitle.TextXAlignment = Enum.TextXAlignment.Left
    FishStatsTitle.Parent = FishScroll

    local FishTotalLbl = Instance.new("TextLabel")
    FishTotalLbl.Size = UDim2.new(1, -20, 0, 16)
    FishTotalLbl.Position = UDim2.new(0, 10, 0, 586)
    FishTotalLbl.BackgroundTransparency = 1
    FishTotalLbl.Text = "Total Fish: 0"
    FishTotalLbl.TextColor3 = LYRA.text
    FishTotalLbl.Font = Enum.Font.GothamBold
    FishTotalLbl.TextSize = 11
    FishTotalLbl.TextXAlignment = Enum.TextXAlignment.Left
    FishTotalLbl.Parent = FishScroll

    local FishRarityStats = Instance.new("TextLabel")
    FishRarityStats.Size = UDim2.new(1, -20, 0, 100)
    FishRarityStats.Position = UDim2.new(0, 10, 0, 606)
    FishRarityStats.BackgroundTransparency = 1
    FishRarityStats.TextColor3 = LYRA.dim
    FishRarityStats.Text = "Mythic: 0 | Legend: 0 | Epic: 0\nRare: 0 | Uncommon: 0 | Common: 0"
    FishRarityStats.Font = Enum.Font.Code
    FishRarityStats.TextSize = 10
    FishRarityStats.TextWrapped = true
    FishRarityStats.TextXAlignment = Enum.TextXAlignment.Left
    FishRarityStats.TextYAlignment = Enum.TextYAlignment.Top
    FishRarityStats.Parent = FishScroll

    pageCard(FishScroll, 0, 444)
    pageCard(FishScroll, 446, 100)
    pageCard(FishScroll, 550, 164)

    -- Hidden elements for API compatibility
    local AutoFishCasts = Instance.new("StringValue")
    AutoFishCasts.Value = ""
    local AFPerfStats = Instance.new("Frame")
    AFPerfStats.Visible = false

    -- ═══════════════════════════════════════════
    -- MINING TAB
    -- ═══════════════════════════════════════════
    local MiningScroll = Instance.new("ScrollingFrame")
    MiningScroll.Size = UDim2.new(1, 0, 1, 0)
    MiningScroll.BackgroundTransparency = 1
    MiningScroll.BorderSizePixel = 0
    MiningScroll.ScrollBarThickness = 4
    MiningScroll.ScrollBarImageColor3 = LYRA.accent
    MiningScroll.ScrollBarImageTransparency = 0.35
    MiningScroll.CanvasSize = UDim2.new(0, 0, 0, 724)
    MiningScroll.Parent = Tabs.Mining

    local MiningTitle = Instance.new("TextLabel")
    MiningTitle.Size = UDim2.new(1, -100, 0, 16)
    MiningTitle.Position = UDim2.new(0, 10, 0, 8)
    MiningTitle.BackgroundTransparency = 1
    MiningTitle.Text = "AUTO MINING"
    MiningTitle.TextColor3 = LYRA.accentGlow
    MiningTitle.Font = Enum.Font.GothamBold
    MiningTitle.TextSize = 11
    MiningTitle.TextXAlignment = Enum.TextXAlignment.Left
    MiningTitle.Parent = MiningScroll

    local MiningBadge = Instance.new("Frame")
    MiningBadge.Size = UDim2.new(0, 68, 0, 18)
    MiningBadge.Position = UDim2.new(1, -78, 0, 8)
    MiningBadge.BackgroundColor3 = LYRA.panel2
    MiningBadge.BorderSizePixel = 0
    MiningBadge.Parent = MiningScroll
    shared.corner(MiningBadge, UDim.new(0, 9))
    shared.stroke(MiningBadge, LYRA.divider, 1, 0.5)

    local MiningBadgeText = Instance.new("TextLabel")
    MiningBadgeText.Size = UDim2.new(1, 0, 1, 0)
    MiningBadgeText.BackgroundTransparency = 1
    MiningBadgeText.Text = "LIVE"
    MiningBadgeText.TextColor3 = LYRA.accentGlow
    MiningBadgeText.Font = Enum.Font.GothamBold
    MiningBadgeText.TextSize = 9
    MiningBadgeText.Parent = MiningBadge

    -- Buttons (same style as fishing)
    local AutoMineESPBtn = makeActionButton(MiningScroll, "Hotspot ESP: OFF", 34, LYRA.warn)
    local AutoMineTPBtn = makeActionButton(MiningScroll, "Auto TP Stone Hotspot: OFF", 68, LYRA.tp)
    local AutoMineToggleBtn = makeActionButton(MiningScroll, "Auto Mine: OFF", 102, LYRA.accent)
    local AutoSellOreBtn = makeActionButton(MiningScroll, "Auto Sell Ore: OFF", 136, LYRA.warn)
    local SellOreNowBtn = makeActionButton(MiningScroll, "Sell Ore Now", 170, LYRA.accent)
    local MineFollowBtn = makeActionButton(MiningScroll, "Follow: OFF", 204, LYRA.danger)
    local MineFollowDropdownFrame, MineFollowPlayerList, MineFollowSelectedLbl = makeFollowUI(MiningScroll, 238, 362)

    -- Status labels
    local AutoMineStatus = Instance.new("TextLabel")
    AutoMineStatus.Size = UDim2.new(1, -200, 0, 18)
    AutoMineStatus.Position = UDim2.new(0, 10, 0, 380)
    AutoMineStatus.BackgroundTransparency = 1
    AutoMineStatus.TextColor3 = LYRA.dim
    AutoMineStatus.Text = "Mine: Idle"
    AutoMineStatus.Font = Enum.Font.GothamBold
    AutoMineStatus.TextSize = 11
    AutoMineStatus.TextXAlignment = Enum.TextXAlignment.Left
    AutoMineStatus.TextTruncate = Enum.TextTruncate.AtEnd
    AutoMineStatus.Parent = MiningScroll

    -- Rolling cycle stats (avg / min-max / samples), right-aligned on the stage
    -- row. Filled by modules/mining.lua from the last CycleStatsWindow crystals.
    local AutoMinePacing = Instance.new("TextLabel")
    AutoMinePacing.Size = UDim2.new(0, 170, 0, 18)
    AutoMinePacing.Position = UDim2.new(1, -180, 0, 380)
    AutoMinePacing.BackgroundTransparency = 1
    AutoMinePacing.TextColor3 = LYRA.dim
    AutoMinePacing.Text = "avg - | - | n0"
    AutoMinePacing.Font = Enum.Font.Gotham
    AutoMinePacing.TextSize = 10
    AutoMinePacing.TextXAlignment = Enum.TextXAlignment.Right
    AutoMinePacing.Parent = MiningScroll

    local AutoMineLastOre = Instance.new("TextLabel")
    AutoMineLastOre.Size = UDim2.new(1, -20, 0, 16)
    AutoMineLastOre.Position = UDim2.new(0, 10, 0, 400)
    AutoMineLastOre.BackgroundTransparency = 1
    AutoMineLastOre.TextColor3 = LYRA.dim
    AutoMineLastOre.Text = "Last: —"
    AutoMineLastOre.Font = Enum.Font.Gotham
    AutoMineLastOre.TextSize = 10
    AutoMineLastOre.TextXAlignment = Enum.TextXAlignment.Left
    AutoMineLastOre.Parent = MiningScroll

    -- Separator
    local MineSep1 = Instance.new("Frame")
    MineSep1.Size = UDim2.new(1, -20, 0, 1)
    MineSep1.Position = UDim2.new(0, 10, 0, 430)
    MineSep1.BackgroundColor3 = LYRA.panel2
    MineSep1.BorderSizePixel = 0
    MineSep1.Parent = MiningScroll

    -- Sell interval
    local OreSellIntervalLbl = Instance.new("TextLabel")
    OreSellIntervalLbl.Size = UDim2.new(0, 100, 0, 20)
    OreSellIntervalLbl.Position = UDim2.new(0, 10, 0, 458)
    OreSellIntervalLbl.BackgroundTransparency = 1
    OreSellIntervalLbl.Text = "Sell Interval (s):"
    OreSellIntervalLbl.TextColor3 = LYRA.dim
    OreSellIntervalLbl.Font = Enum.Font.Gotham
    OreSellIntervalLbl.TextSize = 10
    OreSellIntervalLbl.TextXAlignment = Enum.TextXAlignment.Left
    OreSellIntervalLbl.Parent = MiningScroll

    local OreSellIntervalInput = Instance.new("TextBox")
    OreSellIntervalInput.Size = UDim2.new(0, 76, 0, 24)
    OreSellIntervalInput.Position = UDim2.new(0, 126, 0, 456)
    OreSellIntervalInput.BackgroundColor3 = LYRA.panel2
    OreSellIntervalInput.TextColor3 = LYRA.text
    OreSellIntervalInput.Text = "3600"
    OreSellIntervalInput.Font = Enum.Font.Code
    OreSellIntervalInput.TextSize = 10
    OreSellIntervalInput.ClearTextOnFocus = false
    OreSellIntervalInput.BorderSizePixel = 0
    OreSellIntervalInput.Parent = MiningScroll
    shared.corner(OreSellIntervalInput, UDim.new(0, 6))
    shared.stroke(OreSellIntervalInput, LYRA.divider, 1, 0.5)

    -- Sell Rarities
    local OreSellRarityTitle = Instance.new("TextLabel")
    OreSellRarityTitle.Size = UDim2.new(1, -20, 0, 16)
    OreSellRarityTitle.Position = UDim2.new(0, 10, 0, 486)
    OreSellRarityTitle.BackgroundTransparency = 1
    OreSellRarityTitle.Text = "Sell Rarities:"
    OreSellRarityTitle.TextColor3 = LYRA.dim
    OreSellRarityTitle.Font = Enum.Font.Gotham
    OreSellRarityTitle.TextSize = 10
    OreSellRarityTitle.TextXAlignment = Enum.TextXAlignment.Left
    OreSellRarityTitle.Parent = MiningScroll

    local oreRarities = {"Common", "Uncommon", "Rare", "Epic", "Legend", "Mythic", "Ancient"}
    local OreSellRarityButtons = {}
    for i, rarity in ipairs(oreRarities) do
        local btn = Instance.new("TextButton")
        btn.Text = rarity
        btn.Size = UDim2.new(0, 56, 0, 20)
        btn.Position = UDim2.new(0, 10 + ((i - 1) % 5) * 62, 0, 506 + math.floor((i - 1) / 5) * 24)
        btn.BackgroundColor3 = LYRA.success
        btn.BackgroundTransparency = 0.2
        btn.TextColor3 = LYRA.bg
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 9
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Parent = MiningScroll
        shared.corner(btn, UDim.new(0, 5))
        OreSellRarityButtons[rarity] = btn
    end

    -- Separator 2
    local MineSep2 = Instance.new("Frame")
    MineSep2.Size = UDim2.new(1, -20, 0, 1)
    MineSep2.Position = UDim2.new(0, 10, 0, 559)
    MineSep2.BackgroundColor3 = LYRA.panel2
    MineSep2.BorderSizePixel = 0
    MineSep2.Parent = MiningScroll

    -- Mine Stats
    local MineStatsTitle = Instance.new("TextLabel")
    MineStatsTitle.Size = UDim2.new(1, -20, 0, 18)
    MineStatsTitle.Position = UDim2.new(0, 10, 0, 570)
    MineStatsTitle.BackgroundTransparency = 1
    MineStatsTitle.Text = "MINE STATS"
    MineStatsTitle.TextColor3 = LYRA.accentGlow
    MineStatsTitle.Font = Enum.Font.GothamBold
    MineStatsTitle.TextSize = 11
    MineStatsTitle.TextXAlignment = Enum.TextXAlignment.Left
    MineStatsTitle.Parent = MiningScroll

    local MineOreStats = Instance.new("TextLabel")
    MineOreStats.Size = UDim2.new(1, -20, 0, 100)
    MineOreStats.Position = UDim2.new(0, 10, 0, 592)
    MineOreStats.BackgroundTransparency = 1
    MineOreStats.TextColor3 = LYRA.dim
    MineOreStats.Text = "Total Mined: 0"
    MineOreStats.Font = Enum.Font.Code
    MineOreStats.TextSize = 10
    MineOreStats.TextWrapped = true
    MineOreStats.TextXAlignment = Enum.TextXAlignment.Left
    MineOreStats.TextYAlignment = Enum.TextYAlignment.Top
    MineOreStats.Parent = MiningScroll

    -- ═══════════════════════════════════════════
    pageCard(MiningScroll, 0, 444)
    pageCard(MiningScroll, 448, 108)
    pageCard(MiningScroll, 562, 150)

    -- FUN THINGS TAB (Auto Clicker + Auto Gacha)
    -- ═══════════════════════════════════════════
    local FunScroll = Instance.new("ScrollingFrame")
    FunScroll.Size = UDim2.new(1, 0, 1, 0)
    FunScroll.Position = UDim2.new(0, 0, 0, 0)
    FunScroll.BackgroundTransparency = 1
    FunScroll.BorderSizePixel = 0
    FunScroll.ScrollBarThickness = 4
    FunScroll.ScrollBarImageColor3 = LYRA.accent
    FunScroll.ScrollBarImageTransparency = 0.35
    FunScroll.CanvasSize = UDim2.new(0, 0, 0, 520)
    FunScroll.Parent = Tabs.Fun

    -- ── Auto Clicker Section ──
    local ClickerTitle = Instance.new("TextLabel")
    ClickerTitle.Size = UDim2.new(1, -100, 0, 16)
    ClickerTitle.Position = UDim2.new(0, 10, 0, 8)
    ClickerTitle.BackgroundTransparency = 1
    ClickerTitle.Text = "AUTO CLICKER"
    ClickerTitle.TextColor3 = LYRA.accentGlow
    ClickerTitle.Font = Enum.Font.GothamBold
    ClickerTitle.TextSize = 11
    ClickerTitle.TextXAlignment = Enum.TextXAlignment.Left
    ClickerTitle.Parent = FunScroll

    local ClickerBadge = Instance.new("Frame")
    ClickerBadge.Size = UDim2.new(0, 68, 0, 18)
    ClickerBadge.Position = UDim2.new(1, -78, 0, 8)
    ClickerBadge.BackgroundColor3 = LYRA.panel2
    ClickerBadge.BorderSizePixel = 0
    ClickerBadge.Parent = FunScroll
    shared.corner(ClickerBadge, UDim.new(0, 9))
    shared.stroke(ClickerBadge, LYRA.divider, 1, 0.5)

    local ClickerBadgeText = Instance.new("TextLabel")
    ClickerBadgeText.Size = UDim2.new(1, 0, 1, 0)
    ClickerBadgeText.BackgroundTransparency = 1
    ClickerBadgeText.Text = "LIVE"
    ClickerBadgeText.TextColor3 = LYRA.accentGlow
    ClickerBadgeText.Font = Enum.Font.GothamBold
    ClickerBadgeText.TextSize = 9
    ClickerBadgeText.Parent = ClickerBadge

    -- Row: Status + Mode
    local StatusLbl = Instance.new("TextLabel")
    StatusLbl.Size = UDim2.new(0.5, -10, 0, 14)
    StatusLbl.Position = UDim2.new(0, 10, 0, 28)
    StatusLbl.BackgroundTransparency = 1
    StatusLbl.Text = "Status: OFF"
    StatusLbl.TextColor3 = LYRA.danger
    StatusLbl.Font = Enum.Font.GothamBold
    StatusLbl.TextSize = 10
    StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
    StatusLbl.Parent = FunScroll

    local MethodLbl = Instance.new("TextLabel")
    MethodLbl.Size = UDim2.new(0.5, -10, 0, 14)
    MethodLbl.Position = UDim2.new(0.5, 0, 0, 28)
    MethodLbl.BackgroundTransparency = 1
    MethodLbl.Text = "Mode: Loading..."
    MethodLbl.TextColor3 = LYRA.warn
    MethodLbl.Font = Enum.Font.Gotham
    MethodLbl.TextSize = 10
    MethodLbl.TextXAlignment = Enum.TextXAlignment.Left
    MethodLbl.Parent = FunScroll

    local PosLbl = Instance.new("TextLabel")
    PosLbl.Size = UDim2.new(1, -20, 0, 14)
    PosLbl.Position = UDim2.new(0, 10, 0, 44)
    PosLbl.BackgroundTransparency = 1
    PosLbl.Text = "Target: Not set (press P)"
    PosLbl.TextColor3 = LYRA.dim
    PosLbl.Font = Enum.Font.Gotham
    PosLbl.TextSize = 10
    PosLbl.TextXAlignment = Enum.TextXAlignment.Left
    PosLbl.Parent = FunScroll

    -- CPS slider
    local CPSLbl = Instance.new("TextLabel")
    CPSLbl.Size = UDim2.new(0, 60, 0, 14)
    CPSLbl.Position = UDim2.new(0, 10, 0, 62)
    CPSLbl.BackgroundTransparency = 1
    CPSLbl.Text = "CPS: " .. tostring(config.Clicker.DefaultCPS)
    CPSLbl.TextColor3 = LYRA.text
    CPSLbl.Font = Enum.Font.GothamBold
    CPSLbl.TextSize = 10
    CPSLbl.TextXAlignment = Enum.TextXAlignment.Left
    CPSLbl.Parent = FunScroll

    local SliderTrack = Instance.new("Frame")
    SliderTrack.Size = UDim2.new(1, -90, 0, 6)
    SliderTrack.Position = UDim2.new(0, 70, 0, 66)
    SliderTrack.BackgroundColor3 = LYRA.bg2
    SliderTrack.BorderSizePixel = 0
    SliderTrack.Parent = FunScroll
    shared.corner(SliderTrack, UDim.new(1, 0))

    local ratio = math.clamp(config.Clicker.DefaultCPS / 100, 0, 1)
    local SliderFill = Instance.new("Frame")
    SliderFill.Size = UDim2.new(ratio, 0, 1, 0)
    SliderFill.BackgroundColor3 = LYRA.accent
    SliderFill.BorderSizePixel = 0
    SliderFill.Parent = SliderTrack
    shared.corner(SliderFill, UDim.new(1, 0))

    local SliderKnob = Instance.new("Frame")
    SliderKnob.Size = UDim2.new(0, 14, 0, 14)
    SliderKnob.Position = UDim2.new(ratio, -7, 0.5, -7)
    SliderKnob.BackgroundColor3 = LYRA.accentGlow
    SliderKnob.BorderSizePixel = 0
    SliderKnob.Parent = SliderTrack
    shared.corner(SliderKnob, UDim.new(1, 0))

    -- Start + Keybind buttons (side by side)
    local ToggleBtn = Instance.new("TextButton")
    ToggleBtn.Text = "Start [F]"
    ToggleBtn.Size = UDim2.new(0.55, -14, 0, 28)
    ToggleBtn.Position = UDim2.new(0, 10, 0, 84)
    ToggleBtn.BackgroundColor3 = LYRA.accent
    ToggleBtn.TextColor3 = Color3.new(1, 1, 1)
    ToggleBtn.Font = Enum.Font.GothamBold
    ToggleBtn.TextSize = 11
    ToggleBtn.BorderSizePixel = 0
    ToggleBtn.AutoButtonColor = false
    ToggleBtn.Parent = FunScroll
    shared.corner(ToggleBtn, UDim.new(0, 6))

    local KeybindBtn = Instance.new("TextButton")
    KeybindBtn.Text = "Key: F"
    KeybindBtn.Size = UDim2.new(0.45, -14, 0, 28)
    KeybindBtn.Position = UDim2.new(0.55, 4, 0, 84)
    KeybindBtn.BackgroundColor3 = LYRA.panel2
    KeybindBtn.TextColor3 = LYRA.dim
    KeybindBtn.Font = Enum.Font.Gotham
    KeybindBtn.TextSize = 10
    KeybindBtn.BorderSizePixel = 0
    KeybindBtn.AutoButtonColor = false
    KeybindBtn.Parent = FunScroll
    shared.corner(KeybindBtn, UDim.new(0, 6))

    -- ── Auto Gacha Section ──
    local GachaSep = Instance.new("Frame")
    GachaSep.Size = UDim2.new(1, -20, 0, 1)
    GachaSep.Position = UDim2.new(0, 10, 0, 122)
    GachaSep.BackgroundColor3 = LYRA.panel2
    GachaSep.BorderSizePixel = 0
    GachaSep.Parent = FunScroll

    local GachaTitle = Instance.new("TextLabel")
    GachaTitle.Size = UDim2.new(1, -20, 0, 18)
    GachaTitle.Position = UDim2.new(0, 10, 0, 130)
    GachaTitle.BackgroundTransparency = 1
    GachaTitle.Text = "AUTO GACHA (10x BLINDBOX)"
    GachaTitle.TextColor3 = LYRA.accentGlow
    GachaTitle.Font = Enum.Font.GothamBold
    GachaTitle.TextSize = 12
    GachaTitle.TextXAlignment = Enum.TextXAlignment.Left
    GachaTitle.Parent = FunScroll

    local GachaToggleBtn = makeActionButton(FunScroll, "Auto Gacha: OFF", 152, LYRA.accent)

    local GachaStatus = Instance.new("TextLabel")
    GachaStatus.Size = UDim2.new(1, -20, 0, 18)
    GachaStatus.Position = UDim2.new(0, 10, 0, 190)
    GachaStatus.BackgroundTransparency = 1
    GachaStatus.Text = "Status: Idle | Rolls: 0"
    GachaStatus.TextColor3 = LYRA.dim
    GachaStatus.Font = Enum.Font.Gotham
    GachaStatus.TextSize = 11
    GachaStatus.TextXAlignment = Enum.TextXAlignment.Left
    GachaStatus.Parent = FunScroll

    local GachaLastResult = Instance.new("TextLabel")
    GachaLastResult.Size = UDim2.new(1, -20, 0, 18)
    GachaLastResult.Position = UDim2.new(0, 10, 0, 210)
    GachaLastResult.BackgroundTransparency = 1
    GachaLastResult.Text = "Last: -"
    GachaLastResult.TextColor3 = LYRA.dim
    GachaLastResult.Font = Enum.Font.Gotham
    GachaLastResult.TextSize = 11
    GachaLastResult.TextXAlignment = Enum.TextXAlignment.Left
    GachaLastResult.Parent = FunScroll

    -- Box selection (auto-detected from ReplicatedStorage.Content.BlindBox)
    local GachaBoxTitle = Instance.new("TextLabel")
    GachaBoxTitle.Size = UDim2.new(1, -20, 0, 16)
    GachaBoxTitle.Position = UDim2.new(0, 10, 0, 234)
    GachaBoxTitle.BackgroundTransparency = 1
    GachaBoxTitle.Text = "Select Box:"
    GachaBoxTitle.TextColor3 = LYRA.text
    GachaBoxTitle.Font = Enum.Font.GothamBold
    GachaBoxTitle.TextSize = 10
    GachaBoxTitle.TextXAlignment = Enum.TextXAlignment.Left
    GachaBoxTitle.Parent = FunScroll

    -- Read available boxes
    local availableBoxes = {}
    pcall(function()
        local blindBoxFolder = game:GetService("ReplicatedStorage"):FindFirstChild("Content")
        blindBoxFolder = blindBoxFolder and blindBoxFolder:FindFirstChild("BlindBox")
        if blindBoxFolder then
            for _, child in ipairs(blindBoxFolder:GetChildren()) do
                table.insert(availableBoxes, child.Name)
            end
        end
    end)

    local GachaBoxButtons = {}
    local GachaSelectedBox = Instance.new("StringValue")
    GachaSelectedBox.Value = availableBoxes[1] or ""

    for i, boxName in ipairs(availableBoxes) do
        local btn = Instance.new("TextButton")
        btn.Text = boxName
        btn.Size = UDim2.new(0, 90, 0, 22)
        btn.Position = UDim2.new(0, 10 + ((i - 1) % 3) * 96, 0, 254 + math.floor((i - 1) / 3) * 28)
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = (i == 1) and LYRA.accent or LYRA.panel2
        btn.BackgroundTransparency = (i == 1) and 0.2 or 0.6
        btn.TextColor3 = (i == 1) and Color3.new(1, 1, 1) or LYRA.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 9
        btn.BorderSizePixel = 0
        btn.Parent = FunScroll
        shared.corner(btn, UDim.new(0, 6))
        GachaBoxButtons[boxName] = btn
    end

    -- Calculate Y offset based on number of box rows
    local boxRows = math.ceil(#availableBoxes / 3)
    local stopY = 254 + boxRows * 28 + 10

    -- Stop rarity selection
    local GachaStopTitle = Instance.new("TextLabel")
    GachaStopTitle.Size = UDim2.new(1, -20, 0, 16)
    GachaStopTitle.Position = UDim2.new(0, 10, 0, stopY)
    GachaStopTitle.BackgroundTransparency = 1
    GachaStopTitle.Text = "Stop when rarity obtained:"
    GachaStopTitle.TextColor3 = LYRA.text
    GachaStopTitle.Font = Enum.Font.GothamBold
    GachaStopTitle.TextSize = 10
    GachaStopTitle.TextXAlignment = Enum.TextXAlignment.Left
    GachaStopTitle.Parent = FunScroll

    local gachaRarities = {"Common", "Uncommon", "Rare", "Epic", "Legend", "Mythic"}
    local GachaStopButtons = {}
    for i, rarity in ipairs(gachaRarities) do
        local btn = Instance.new("TextButton")
        btn.Text = rarity
        btn.Size = UDim2.new(0, 62, 0, 22)
        btn.Position = UDim2.new(0, 10 + ((i - 1) % 4) * 68, 0, stopY + 20 + math.floor((i - 1) / 4) * 28)
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = LYRA.panel2
        btn.BackgroundTransparency = 0.6
        btn.TextColor3 = LYRA.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 9
        btn.BorderSizePixel = 0
        btn.Parent = FunScroll
        shared.corner(btn, UDim.new(0, 6))
        GachaStopButtons[rarity] = btn
    end

    -- Update canvas size to fit everything
    local shopGachaY = stopY + 100

    -- ── Shop Gacha Section (Pet / Aura / Trail) ──
    local ShopGachaSep = Instance.new("Frame")
    ShopGachaSep.Size = UDim2.new(1, -20, 0, 1)
    ShopGachaSep.Position = UDim2.new(0, 10, 0, stopY + 90)
    ShopGachaSep.BackgroundColor3 = LYRA.panel2
    ShopGachaSep.BorderSizePixel = 0
    ShopGachaSep.Parent = FunScroll

    local ShopGachaTitle = Instance.new("TextLabel")
    ShopGachaTitle.Size = UDim2.new(1, -20, 0, 18)
    ShopGachaTitle.Position = UDim2.new(0, 10, 0, shopGachaY)
    ShopGachaTitle.BackgroundTransparency = 1
    ShopGachaTitle.Text = "SHOP GACHA (10x ROLL)"
    ShopGachaTitle.TextColor3 = LYRA.accentGlow
    ShopGachaTitle.Font = Enum.Font.GothamBold
    ShopGachaTitle.TextSize = 12
    ShopGachaTitle.TextXAlignment = Enum.TextXAlignment.Left
    ShopGachaTitle.Parent = FunScroll

    local ShopGachaToggleBtn = makeActionButton(FunScroll, "Shop Gacha: OFF", shopGachaY + 24, LYRA.accent)

    local ShopGachaStatus = Instance.new("TextLabel")
    ShopGachaStatus.Size = UDim2.new(1, -20, 0, 18)
    ShopGachaStatus.Position = UDim2.new(0, 10, 0, shopGachaY + 64)
    ShopGachaStatus.BackgroundTransparency = 1
    ShopGachaStatus.Text = "Status: Idle | Rolls: 0"
    ShopGachaStatus.TextColor3 = LYRA.dim
    ShopGachaStatus.Font = Enum.Font.Gotham
    ShopGachaStatus.TextSize = 11
    ShopGachaStatus.TextXAlignment = Enum.TextXAlignment.Left
    ShopGachaStatus.Parent = FunScroll

    local ShopGachaLastResult = Instance.new("TextLabel")
    ShopGachaLastResult.Size = UDim2.new(1, -20, 0, 18)
    ShopGachaLastResult.Position = UDim2.new(0, 10, 0, shopGachaY + 84)
    ShopGachaLastResult.BackgroundTransparency = 1
    ShopGachaLastResult.Text = "Last: -"
    ShopGachaLastResult.TextColor3 = LYRA.dim
    ShopGachaLastResult.Font = Enum.Font.Gotham
    ShopGachaLastResult.TextSize = 11
    ShopGachaLastResult.TextXAlignment = Enum.TextXAlignment.Left
    ShopGachaLastResult.Parent = FunScroll

    -- Type selection: Pet / Aura / Trail
    local ShopGachaTypeTitle = Instance.new("TextLabel")
    ShopGachaTypeTitle.Size = UDim2.new(1, -20, 0, 16)
    ShopGachaTypeTitle.Position = UDim2.new(0, 10, 0, shopGachaY + 108)
    ShopGachaTypeTitle.BackgroundTransparency = 1
    ShopGachaTypeTitle.Text = "Roll Type:"
    ShopGachaTypeTitle.TextColor3 = LYRA.text
    ShopGachaTypeTitle.Font = Enum.Font.GothamBold
    ShopGachaTypeTitle.TextSize = 10
    ShopGachaTypeTitle.TextXAlignment = Enum.TextXAlignment.Left
    ShopGachaTypeTitle.Parent = FunScroll

    local shopGachaTypes = {"Pet", "Aura", "Trail"}
    local ShopGachaTypeButtons = {}
    for i, typeName in ipairs(shopGachaTypes) do
        local btn = Instance.new("TextButton")
        btn.Text = typeName
        btn.Size = UDim2.new(0, 80, 0, 26)
        btn.Position = UDim2.new(0, 10 + (i - 1) * 88, 0, shopGachaY + 128)
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = (i == 1) and LYRA.accent or LYRA.panel2
        btn.BackgroundTransparency = (i == 1) and 0.2 or 0.6
        btn.TextColor3 = (i == 1) and Color3.new(1, 1, 1) or LYRA.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.BorderSizePixel = 0
        btn.Parent = FunScroll
        shared.corner(btn, UDim.new(0, 6))
        ShopGachaTypeButtons[typeName] = btn
    end

    -- Stop rarity selection for shop gacha
    local ShopGachaStopTitle = Instance.new("TextLabel")
    ShopGachaStopTitle.Size = UDim2.new(1, -20, 0, 16)
    ShopGachaStopTitle.Position = UDim2.new(0, 10, 0, shopGachaY + 162)
    ShopGachaStopTitle.BackgroundTransparency = 1
    ShopGachaStopTitle.Text = "Stop when rarity:"
    ShopGachaStopTitle.TextColor3 = LYRA.text
    ShopGachaStopTitle.Font = Enum.Font.GothamBold
    ShopGachaStopTitle.TextSize = 10
    ShopGachaStopTitle.TextXAlignment = Enum.TextXAlignment.Left
    ShopGachaStopTitle.Parent = FunScroll

    local shopGachaRarities = {"Common", "Uncommon", "Rare", "Epic"}
    local ShopGachaStopButtons = {}
    for i, rarity in ipairs(shopGachaRarities) do
        local btn = Instance.new("TextButton")
        btn.Text = rarity
        btn.Size = UDim2.new(0, 62, 0, 22)
        btn.Position = UDim2.new(0, 10 + ((i - 1) % 4) * 68, 0, shopGachaY + 182 + math.floor((i - 1) / 4) * 28)
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = LYRA.panel2
        btn.BackgroundTransparency = 0.6
        btn.TextColor3 = LYRA.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 9
        btn.BorderSizePixel = 0
        btn.Parent = FunScroll
        shared.corner(btn, UDim.new(0, 6))
        ShopGachaStopButtons[rarity] = btn
    end

    -- ── Token Shop Section (LuckTicket I - VI) ──
    -- Helper like Settings/Logs to keep outer-scope locals under 200
    local tokenShopY = shopGachaY + 250
    local function buildTokenShopSection(scroll, yPos)
        local sep = Instance.new("Frame")
        sep.Size = UDim2.new(1, -20, 0, 1)
        sep.Position = UDim2.new(0, 10, 0, yPos - 10)
        sep.BackgroundColor3 = LYRA.panel2
        sep.BorderSizePixel = 0
        sep.Parent = scroll

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -160, 0, 18)
        title.Position = UDim2.new(0, 10, 0, yPos)
        title.BackgroundTransparency = 1
        title.Text = "BUY LUCKTICKET (TOKENS)"
        title.TextColor3 = LYRA.accentGlow
        title.Font = Enum.Font.GothamBold
        title.TextSize = 12
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Parent = scroll

        -- Opens the game's own TokenShop GUI (BindableFunction ShowFunction)
        local openBtn = Instance.new("TextButton")
        openBtn.Size = UDim2.new(0, 130, 0, 18)
        openBtn.Position = UDim2.new(1, -140, 0, yPos + 1)
        openBtn.BackgroundColor3 = LYRA.accent
        openBtn.Text = "Open TokenShop GUI"
        openBtn.TextColor3 = Color3.new(1, 1, 1)
        openBtn.Font = Enum.Font.GothamBold
        openBtn.TextSize = 9
        openBtn.BorderSizePixel = 0
        openBtn.AutoButtonColor = false
        openBtn.Parent = scroll
        shared.corner(openBtn, UDim.new(0, 4))

        local searchBox = Instance.new("TextBox")
        searchBox.Size = UDim2.new(1, -20, 0, 22)
        searchBox.Position = UDim2.new(0, 10, 0, yPos + 22)
        searchBox.BackgroundColor3 = LYRA.bg2
        searchBox.TextColor3 = LYRA.text
        searchBox.PlaceholderText = "Search luck ticket..."
        searchBox.PlaceholderColor3 = LYRA.dim
        searchBox.Text = ""
        searchBox.Font = Enum.Font.Gotham
        searchBox.TextSize = 10
        searchBox.ClearTextOnFocus = false
        searchBox.BorderSizePixel = 0
        searchBox.Parent = scroll
        shared.corner(searchBox, UDim.new(0, 4))

        local status = Instance.new("TextLabel")
        status.Size = UDim2.new(1, -20, 0, 16)
        status.Position = UDim2.new(0, 10, 0, yPos + 48)
        status.BackgroundTransparency = 1
        status.Text = ""
        status.TextColor3 = LYRA.dim
        status.Font = Enum.Font.Gotham
        status.TextSize = 10
        status.TextXAlignment = Enum.TextXAlignment.Left
        status.Parent = scroll

        -- Ticket list (client sends item id only; server validates tokens)
        local listFrame = Instance.new("Frame")
        listFrame.Size = UDim2.new(1, -20, 0, 100)
        listFrame.Position = UDim2.new(0, 10, 0, yPos + 68)
        listFrame.BackgroundColor3 = LYRA.bg2
        listFrame.BorderSizePixel = 0
        listFrame.ClipsDescendants = true
        listFrame.Parent = scroll
        shared.corner(listFrame, UDim.new(0, 6))

        local listScroll = Instance.new("ScrollingFrame")
        listScroll.Size = UDim2.new(1, 0, 1, 0)
        listScroll.BackgroundTransparency = 1
        listScroll.BorderSizePixel = 0
        listScroll.ScrollBarThickness = 3
        listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        listScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        listScroll.Parent = listFrame
        Instance.new("UIListLayout", listScroll).Padding = UDim.new(0, 2)

        local buyButtons, rows = {}, {}
        for _, ticket in ipairs({"I", "II", "III", "IV", "V", "VI"}) do
            local itemName = "UseableItem_ServerLuckTicket" .. ticket
            local row = Instance.new("Frame")
            row.Name = itemName
            row.Size = UDim2.new(1, -4, 0, 26)
            row.BackgroundColor3 = LYRA.panel2
            row.BackgroundTransparency = 0.5
            row.BorderSizePixel = 0
            row.Parent = listScroll
            shared.corner(row, UDim.new(0, 4))

            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, -70, 1, 0)
            lbl.Position = UDim2.new(0, 6, 0, 0)
            lbl.BackgroundTransparency = 1
            lbl.Text = "LuckTicket " .. ticket
            lbl.TextColor3 = LYRA.text
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 10
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.Parent = row

            local buyBtn = Instance.new("TextButton")
            buyBtn.Size = UDim2.new(0, 50, 0, 20)
            buyBtn.Position = UDim2.new(1, -54, 0.5, -10)
            buyBtn.BackgroundColor3 = LYRA.accent
            buyBtn.Text = "Buy"
            buyBtn.TextColor3 = Color3.new(1, 1, 1)
            buyBtn.Font = Enum.Font.GothamBold
            buyBtn.TextSize = 9
            buyBtn.BorderSizePixel = 0
            buyBtn.AutoButtonColor = false
            buyBtn.Parent = row
            shared.corner(buyBtn, UDim.new(0, 4))

            buyButtons[itemName] = buyBtn
            rows[itemName] = row
        end

        -- Shown when the search filter matches nothing
        local emptyHint = Instance.new("TextLabel")
        emptyHint.Size = UDim2.new(1, -4, 0, 26)
        emptyHint.BackgroundTransparency = 1
        emptyHint.Visible = false
        emptyHint.Text = "No tickets match your search"
        emptyHint.TextColor3 = LYRA.dim
        emptyHint.Font = Enum.Font.Gotham
        emptyHint.TextSize = 10
        emptyHint.Parent = listScroll

        return {
            OpenBtn = openBtn,
            SearchBox = searchBox,
            Status = status,
            TicketScroll = listScroll,
            BuyButtons = buyButtons,
            Rows = rows,
            EmptyHint = emptyHint,
        }
    end

    -- ── Rod Shop Section ──
    local rodShopY = tokenShopY + 186

    local RodShopSep = Instance.new("Frame")
    RodShopSep.Size = UDim2.new(1, -20, 0, 1)
    RodShopSep.Position = UDim2.new(0, 10, 0, rodShopY - 10)
    RodShopSep.BackgroundColor3 = LYRA.panel2
    RodShopSep.BorderSizePixel = 0
    RodShopSep.Parent = FunScroll

    local RodShopTitle = Instance.new("TextLabel")
    RodShopTitle.Size = UDim2.new(1, -20, 0, 18)
    RodShopTitle.Position = UDim2.new(0, 10, 0, rodShopY)
    RodShopTitle.BackgroundTransparency = 1
    RodShopTitle.Text = "BUY ROD (ROPIAH)"
    RodShopTitle.TextColor3 = LYRA.accentGlow
    RodShopTitle.Font = Enum.Font.GothamBold
    RodShopTitle.TextSize = 12
    RodShopTitle.TextXAlignment = Enum.TextXAlignment.Left
    RodShopTitle.Parent = FunScroll

    -- Search bar
    local RodSearchBox = Instance.new("TextBox")
    RodSearchBox.Size = UDim2.new(1, -20, 0, 22)
    RodSearchBox.Position = UDim2.new(0, 10, 0, rodShopY + 22)
    RodSearchBox.BackgroundColor3 = LYRA.bg2
    RodSearchBox.TextColor3 = LYRA.text
    RodSearchBox.PlaceholderText = "Search rod..."
    RodSearchBox.PlaceholderColor3 = LYRA.dim
    RodSearchBox.Text = ""
    RodSearchBox.Font = Enum.Font.Gotham
    RodSearchBox.TextSize = 10
    RodSearchBox.ClearTextOnFocus = false
    RodSearchBox.BorderSizePixel = 0
    RodSearchBox.Parent = FunScroll
    shared.corner(RodSearchBox, UDim.new(0, 4))

    local RodShopStatus = Instance.new("TextLabel")
    RodShopStatus.Size = UDim2.new(1, -20, 0, 16)
    RodShopStatus.Position = UDim2.new(0, 10, 0, rodShopY + 48)
    RodShopStatus.BackgroundTransparency = 1
    RodShopStatus.Text = ""
    RodShopStatus.TextColor3 = LYRA.dim
    RodShopStatus.Font = Enum.Font.Gotham
    RodShopStatus.TextSize = 10
    RodShopStatus.TextXAlignment = Enum.TextXAlignment.Left
    RodShopStatus.Parent = FunScroll

    -- Scan for rods (exclude gold-only: only include if rod uses script/Ropiah)
    local availableRods = {}
    local rarityOrder = {Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legend = 5, Mythic = 6}
    pcall(function()
        local toolFolder = game:GetService("ReplicatedStorage"):FindFirstChild("Content")
        toolFolder = toolFolder and toolFolder:FindFirstChild("Tool")
        if toolFolder then
            for _, category in ipairs(toolFolder:GetChildren()) do
                if category:IsA("Folder") then
                    for _, rarity in ipairs(category:GetChildren()) do
                        if rarity:IsA("Folder") then
                            for _, rod in ipairs(rarity:GetChildren()) do
                                if string.find(rod.Name, "Rod$") then
                                    -- Only include rods with positive Ropiah price
                                    local shouldInclude = false
                                    local price = 0
                                    pcall(function()
                                        local data = nil
                                        if rod:IsA("ModuleScript") then
                                            data = require(rod)
                                        else
                                            local ms = rod:FindFirstChildOfClass("ModuleScript")
                                            if ms then data = require(ms) end
                                        end
                                        if not data then data = require(rod) end
                                        if data and type(data) == "table" then
                                            price = tonumber(data.Price) or 0
                                            local goldPrice = tonumber(data.GoldPrice) or 0
                                            -- Include only if price > 0 (buyable with Ropiah)
                                            if price > 0 then
                                                shouldInclude = true
                                            end
                                        end
                                    end)
                                    -- If we couldn't read the data at all, skip it
                                    if shouldInclude then
                                        table.insert(availableRods, {
                                            name = rod.Name,
                                            category = category.Name,
                                            rarity = rarity.Name,
                                            order = rarityOrder[rarity.Name] or 99,
                                            price = price,
                                        })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end)

    -- Sort by rarity (highest first)
    table.sort(availableRods, function(a, b) return a.order > b.order end)

    -- Rod list
    local RodListFrame = Instance.new("Frame")
    RodListFrame.Size = UDim2.new(1, -20, 0, 180)
    RodListFrame.Position = UDim2.new(0, 10, 0, rodShopY + 68)
    RodListFrame.BackgroundColor3 = LYRA.bg2
    RodListFrame.BorderSizePixel = 0
    RodListFrame.ClipsDescendants = true
    RodListFrame.Parent = FunScroll
    shared.corner(RodListFrame, UDim.new(0, 6))

    local RodListScroll = Instance.new("ScrollingFrame")
    RodListScroll.Size = UDim2.new(1, 0, 1, 0)
    RodListScroll.BackgroundTransparency = 1
    RodListScroll.BorderSizePixel = 0
    RodListScroll.ScrollBarThickness = 3
    RodListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    RodListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    RodListScroll.Parent = RodListFrame
    Instance.new("UIListLayout", RodListScroll).Padding = UDim.new(0, 2)

    local RodBuyButtons = {}
    local RodRows = {}
    for _, rod in ipairs(availableRods) do
        local row = Instance.new("Frame")
        row.Name = rod.name
        row.Size = UDim2.new(1, -4, 0, 26)
        row.BackgroundColor3 = LYRA.panel2
        row.BackgroundTransparency = 0.5
        row.BorderSizePixel = 0
        row.Parent = RodListScroll
        shared.corner(row, UDim.new(0, 4))

        local displayName = rod.name:gsub("Tool_", ""):gsub("Rod$", "")
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -70, 1, 0)
        lbl.Position = UDim2.new(0, 6, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = displayName .. " [" .. rod.rarity .. "]"
        lbl.TextColor3 = LYRA.text
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 10
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Parent = row

        local buyBtn = Instance.new("TextButton")
        buyBtn.Size = UDim2.new(0, 50, 0, 20)
        buyBtn.Position = UDim2.new(1, -54, 0.5, -10)
        buyBtn.BackgroundColor3 = LYRA.accent
        buyBtn.Text = "Buy"
        buyBtn.TextColor3 = Color3.new(1, 1, 1)
        buyBtn.Font = Enum.Font.GothamBold
        buyBtn.TextSize = 9
        buyBtn.BorderSizePixel = 0
        buyBtn.AutoButtonColor = false
        buyBtn.Parent = row
        shared.corner(buyBtn, UDim.new(0, 4))

        RodBuyButtons[rod.name] = buyBtn
        RodRows[rod.name] = row
    end

    -- Final canvas size
    FunScroll.CanvasSize = UDim2.new(0, 0, 0, rodShopY + 68 + 180 + 20)

    -- ═══════════════════════════════════════════
    -- SETTINGS + LOGS tabs extracted into helpers to keep local count under 200
    local function buildSettingsTab()
        local scroll = Instance.new("ScrollingFrame")
        scroll.Size = UDim2.new(1, 0, 1, 0)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.ScrollBarImageColor3 = LYRA.accent
        scroll.ScrollBarImageTransparency = 0.35
        -- No fixed CanvasSize: AutomaticSize.Y auto-fits to the last widget
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.Parent = Tabs.Settings

        local hideKeyLbl = Instance.new("TextLabel")
        hideKeyLbl.Size = UDim2.new(1, -20, 0, 22)
        hideKeyLbl.Position = UDim2.new(0, 10, 0, 10)
        hideKeyLbl.BackgroundTransparency = 1
        hideKeyLbl.Text = "Hide/Show UI: " .. tostring(config.Keys.HideUI):gsub("Enum.KeyCode.", "")
        hideKeyLbl.TextColor3 = LYRA.text
        hideKeyLbl.Font = Enum.Font.GothamBold
        hideKeyLbl.TextSize = 12
        hideKeyLbl.TextXAlignment = Enum.TextXAlignment.Left
        hideKeyLbl.Parent = scroll

        local hotkeysTitle = Instance.new("TextLabel")
        hotkeysTitle.Size = UDim2.new(1, -20, 0, 18)
        hotkeysTitle.Position = UDim2.new(0, 10, 0, 38)
        hotkeysTitle.BackgroundTransparency = 1
        hotkeysTitle.Text = "Hotkeys"
        hotkeysTitle.TextColor3 = LYRA.accentGlow
        hotkeysTitle.Font = Enum.Font.GothamBold
        hotkeysTitle.TextSize = 13
        hotkeysTitle.TextXAlignment = Enum.TextXAlignment.Left
        hotkeysTitle.Parent = scroll

        local function makeHotkeyRow(label, y, default)
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(0.6, -10, 0, 14)
            lbl.Position = UDim2.new(0, 10, 0, y)
            lbl.BackgroundTransparency = 1
            lbl.Text = label
            lbl.TextColor3 = LYRA.dim
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 10
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.Parent = scroll
            local defaultKey = (type(default) == "string" and Enum.KeyCode[default]) or default
            return components.keybind({
                Parent = scroll,
                Size = UDim2.fromOffset(70, 22),
                Position = UDim2.new(1, -80, 0, y - 2),
                Default = defaultKey,
            })
        end

        local hideUIKey = makeHotkeyRow("Toggle UI", 58, tostring(config.Keys.HideUI):gsub("Enum.KeyCode.", "") or "K")

        local unloadBtn = makeActionButton(scroll, "Unload Script", 120, LYRA.danger)
        local autoClaimDailyRewardBtn = makeActionButton(scroll, "Auto Claim Daily Reward: OFF", 160, LYRA.accent)
        local autoClaimSessionRewardBtn = makeActionButton(scroll, "Auto Claim Session Reward: OFF", 200, LYRA.tp)
        local antiIdleBtn = makeActionButton(scroll, "Anti Idle: OFF", 240, LYRA.warn)
        antiIdleBtn.Size = UDim2.new(0.48, -10, 0, 30)
        antiIdleBtn.Position = UDim2.new(0, 10, 0, 240)
        local antiAfkBtn = makeActionButton(scroll, "Anti AFK: OFF", 240, LYRA.warn)
        antiAfkBtn.Size = UDim2.new(0.48, -10, 0, 30)
        antiAfkBtn.Position = UDim2.new(0.5, 5, 0, 240)

        local webhookSep = Instance.new("Frame")
        webhookSep.Size = UDim2.new(1, -20, 0, 1)
        webhookSep.Position = UDim2.new(0, 10, 0, 280)
        webhookSep.BackgroundColor3 = LYRA.panel2
        webhookSep.BorderSizePixel = 0
        webhookSep.Parent = scroll

        local webhookTitle = Instance.new("TextLabel")
        webhookTitle.Size = UDim2.new(1, -20, 0, 18)
        webhookTitle.Position = UDim2.new(0, 10, 0, 288)
        webhookTitle.BackgroundTransparency = 1
        webhookTitle.Text = "Webhook (Fish Caught)"
        webhookTitle.TextColor3 = LYRA.text
        webhookTitle.Font = Enum.Font.GothamBold
        webhookTitle.TextSize = 11
        webhookTitle.TextXAlignment = Enum.TextXAlignment.Left
        webhookTitle.Parent = scroll

        local webhookURLLabel = Instance.new("TextLabel")
        webhookURLLabel.Size = UDim2.new(0, 34, 0, 22)
        webhookURLLabel.Position = UDim2.new(0, 10, 0, 310)
        webhookURLLabel.BackgroundTransparency = 1
        webhookURLLabel.Text = "URL:"
        webhookURLLabel.TextColor3 = LYRA.dim
        webhookURLLabel.Font = Enum.Font.Gotham
        webhookURLLabel.TextSize = 10
        webhookURLLabel.TextXAlignment = Enum.TextXAlignment.Left
        webhookURLLabel.Parent = scroll

        local webhookInput = Instance.new("TextBox")
        webhookInput.Size = UDim2.new(1, -60, 0, 22)
        webhookInput.Position = UDim2.new(0, 46, 0, 310)
        webhookInput.BackgroundColor3 = LYRA.panel2
        webhookInput.TextColor3 = LYRA.text
        webhookInput.PlaceholderText = "https://discord.com/api/webhooks/..."
        webhookInput.PlaceholderColor3 = LYRA.dim
        webhookInput.Text = config.Webhook and config.Webhook.URL or ""
        webhookInput.Font = Enum.Font.Code
        webhookInput.TextSize = 9
        webhookInput.TextXAlignment = Enum.TextXAlignment.Left
        webhookInput.ClearTextOnFocus = false
        webhookInput.BorderSizePixel = 0
        webhookInput.ClipsDescendants = true
        webhookInput.Parent = scroll
        shared.corner(webhookInput, UDim.new(0, 6))
        Instance.new("UIPadding", webhookInput).PaddingLeft = UDim.new(0, 6)

        local webhookRarityTitle = Instance.new("TextLabel")
        webhookRarityTitle.Size = UDim2.new(1, -20, 0, 16)
        webhookRarityTitle.Position = UDim2.new(0, 10, 0, 338)
        webhookRarityTitle.BackgroundTransparency = 1
        webhookRarityTitle.Text = "Log Rarities (tap to toggle)"
        webhookRarityTitle.TextColor3 = LYRA.dim
        webhookRarityTitle.Font = Enum.Font.Gotham
        webhookRarityTitle.TextSize = 10
        webhookRarityTitle.TextXAlignment = Enum.TextXAlignment.Left
        webhookRarityTitle.Parent = scroll

        local webhookRarityButtons = {}
        for i, rarity in ipairs(allRarities) do
            local btn = Instance.new("TextButton")
            btn.Text = rarity
            btn.Size = UDim2.new(0, 62, 0, 22)
            btn.Position = UDim2.new(0, 10 + ((i - 1) % 4) * 68, 0, 358 + math.floor((i - 1) / 4) * 28)
            btn.AutoButtonColor = false
            btn.BackgroundColor3 = LYRA.panel2
            btn.BackgroundTransparency = 0.4
            btn.TextColor3 = LYRA.dim
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 9
            btn.BorderSizePixel = 0
            btn.Parent = scroll
            shared.corner(btn, UDim.new(0, 6))
            webhookRarityButtons[rarity] = btn
        end

        local webhookToggleBtn = makeActionButton(scroll, "Webhook: OFF", 420, LYRA.panel2)
        webhookToggleBtn.Size = UDim2.new(0.48, -10, 0, 28)
        webhookToggleBtn.Position = UDim2.new(0, 10, 0, 420)
        local webhookTestBtn = makeActionButton(scroll, "Test Webhook", 420, LYRA.warn)
        webhookTestBtn.Size = UDim2.new(0.48, -10, 0, 28)
        webhookTestBtn.Position = UDim2.new(0.5, 5, 0, 420)
        -- NOTE: the old "Save All Settings"/"Load Config" row was removed —
        -- saving/loading now lives in the Saved Profiles section below.
        -- Status feedback for legacy auto-load also reports there (ProfileStatus).

        local themeSep = Instance.new("Frame")
        themeSep.Size = UDim2.new(1, -20, 0, 1)
        themeSep.Position = UDim2.new(0, 10, 0, 490)
        themeSep.BackgroundColor3 = LYRA.panel2
        themeSep.BorderSizePixel = 0
        themeSep.Parent = scroll

        local colorTitle = Instance.new("TextLabel")
        colorTitle.Size = UDim2.new(1, -20, 0, 18)
        colorTitle.Position = UDim2.new(0, 10, 0, 498)
        colorTitle.BackgroundTransparency = 1
        colorTitle.Text = "Theme"
        colorTitle.TextColor3 = LYRA.text
        colorTitle.Font = Enum.Font.GothamBold
        colorTitle.TextSize = 11
        colorTitle.TextXAlignment = Enum.TextXAlignment.Left
        colorTitle.Parent = scroll

        local accentPreview = Instance.new("Frame")
        accentPreview.Size = UDim2.new(0, 18, 0, 18)
        accentPreview.Position = UDim2.new(1, -30, 0, 498)
        accentPreview.BackgroundColor3 = LYRA.accent
        accentPreview.BorderSizePixel = 0
        accentPreview.Parent = scroll
        shared.corner(accentPreview, UDim.new(0, 4))

        local darkThemeBtn = Instance.new("TextButton")
        darkThemeBtn.Text = "Santa (Red & Gold)"
        darkThemeBtn.Size = UDim2.new(0.48, -10, 0, 28)
        darkThemeBtn.Position = UDim2.new(0, 10, 0, 522)
        darkThemeBtn.BackgroundColor3 = LYRA.accent
        darkThemeBtn.TextColor3 = Color3.new(1, 1, 1)
        darkThemeBtn.Font = Enum.Font.GothamBold
        darkThemeBtn.TextSize = 11
        darkThemeBtn.BorderSizePixel = 0
        darkThemeBtn.AutoButtonColor = false
        darkThemeBtn.Parent = scroll
        shared.corner(darkThemeBtn, UDim.new(0, 6))

        local lightThemeBtn = Instance.new("TextButton")
        lightThemeBtn.Text = "Holly (Green & Gold)"
        lightThemeBtn.Size = UDim2.new(0.48, -10, 0, 28)
        lightThemeBtn.Position = UDim2.new(0.5, 5, 0, 522)
        lightThemeBtn.BackgroundColor3 = LYRA.panel2
        lightThemeBtn.TextColor3 = LYRA.dim
        lightThemeBtn.Font = Enum.Font.GothamBold
        lightThemeBtn.TextSize = 11
        lightThemeBtn.BorderSizePixel = 0
        lightThemeBtn.AutoButtonColor = false
        lightThemeBtn.Parent = scroll
        shared.corner(lightThemeBtn, UDim.new(0, 6))

        local settingsInfo = Instance.new("TextLabel")
        settingsInfo.Size = UDim2.new(1, -20, 0, 30)
        settingsInfo.Position = UDim2.new(0, 10, 0, 560)
        settingsInfo.BackgroundTransparency = 1
        settingsInfo.Text = "Settings auto-load on next run. Save them into a profile below."
        settingsInfo.TextColor3 = LYRA.dim
        settingsInfo.Font = Enum.Font.Gotham
        settingsInfo.TextSize = 11
        settingsInfo.TextWrapped = true
        settingsInfo.TextXAlignment = Enum.TextXAlignment.Left
        settingsInfo.TextYAlignment = Enum.TextYAlignment.Top
        settingsInfo.Parent = scroll

        -- ── Saved Settings Profiles ───────────────────────────────────
        -- Storage/CRUD lives in modules/SettingsProfiles.lua and is wired by
        -- modules/settingsintegration.lua. This block only builds the widgets
        -- and returns structured references (no FindFirstChild lookups).
        local profSep = Instance.new("Frame")
        profSep.Size = UDim2.new(1, -20, 0, 1)
        profSep.Position = UDim2.new(0, 10, 0, 600)
        profSep.BackgroundColor3 = LYRA.panel2
        profSep.BorderSizePixel = 0
        profSep.Parent = scroll

        local profTitle = Instance.new("TextLabel")
        profTitle.Size = UDim2.new(1, -20, 0, 18)
        profTitle.Position = UDim2.new(0, 10, 0, 608)
        profTitle.BackgroundTransparency = 1
        profTitle.Text = "Saved Profiles"
        profTitle.TextColor3 = LYRA.accentGlow
        profTitle.Font = Enum.Font.GothamBold
        profTitle.TextSize = 12
        profTitle.TextXAlignment = Enum.TextXAlignment.Left
        profTitle.Parent = scroll

        local profCurrent = Instance.new("TextLabel")
        profCurrent.Size = UDim2.new(1, -20, 0, 16)
        profCurrent.Position = UDim2.new(0, 10, 0, 628)
        profCurrent.BackgroundTransparency = 1
        profCurrent.Text = "Current Profile: —"
        profCurrent.TextColor3 = LYRA.dim
        profCurrent.Font = Enum.Font.Gotham
        profCurrent.TextSize = 10
        profCurrent.TextXAlignment = Enum.TextXAlignment.Left
        profCurrent.Parent = scroll

        local profNameInput = Instance.new("TextBox")
        profNameInput.Size = UDim2.new(1, -20, 0, 24)
        profNameInput.Position = UDim2.new(0, 10, 0, 648)
        profNameInput.BackgroundColor3 = LYRA.panel2
        profNameInput.TextColor3 = LYRA.text
        profNameInput.PlaceholderText = "Profile name… (for Create / Rename)"
        profNameInput.PlaceholderColor3 = LYRA.faint
        profNameInput.Text = ""
        profNameInput.Font = Enum.Font.Gotham
        profNameInput.TextSize = 10
        profNameInput.ClearTextOnFocus = false
        profNameInput.BorderSizePixel = 0
        profNameInput.Parent = scroll
        shared.corner(profNameInput, UDim.new(0, 4))
        shared.stroke(profNameInput, LYRA.divider, 1, 0.4)
        Instance.new("UIPadding", profNameInput).PaddingLeft = UDim.new(0, 6)

        local profDropdown = Instance.new("TextButton")
        profDropdown.Size = UDim2.new(1, -20, 0, 26)
        profDropdown.Position = UDim2.new(0, 10, 0, 678)
        profDropdown.BackgroundColor3 = LYRA.panel2
        profDropdown.TextColor3 = LYRA.text
        profDropdown.Font = Enum.Font.GothamBold
        profDropdown.TextSize = 10
        profDropdown.Text = "Select profile…   ▼"
        profDropdown.TextXAlignment = Enum.TextXAlignment.Left
        profDropdown.AutoButtonColor = false
        profDropdown.BorderSizePixel = 0
        profDropdown.Parent = scroll
        shared.corner(profDropdown, UDim.new(0, 6))
        local profDropdownStroke = shared.stroke(profDropdown, LYRA.divider, 1, 0.4)
        Instance.new("UIPadding", profDropdown).PaddingLeft = UDim.new(0, 8)

        -- Opaque list so it cleanly covers the action buttons while open.
        -- When open, this opaque panel covers the Create/Rename/Delete row and
        -- the whole status line below the dropdown (list spans y 705–820).
        local profList = Instance.new("ScrollingFrame")
        profList.Size = UDim2.new(1, -20, 0, 115)
        profList.Position = UDim2.new(0, 10, 0, 705)
        profList.BackgroundColor3 = LYRA.panel2
        profList.BorderSizePixel = 0
                profList.ScrollBarThickness = 3
        profList.AutomaticCanvasSize = Enum.AutomaticSize.Y
        profList.CanvasSize = UDim2.new(0, 0, 0, 0)
        -- Keep the list non-scrollable so it never swallows a row press as a
        -- drag gesture (which would prevent the row's click from registering).
        profList.ScrollingEnabled = false
        profList.Visible = false
        profList.ZIndex = 30
        profList.Parent = scroll
        shared.corner(profList, UDim.new(0, 6))
        shared.stroke(profList, LYRA.accentGlow, 1, 0.3)
        Instance.new("UIListLayout", profList).Padding = UDim.new(0, 2)

        local profEmpty = Instance.new("TextLabel")
        profEmpty.Size = UDim2.new(1, -8, 0, 24)
        profEmpty.Position = UDim2.new(0, 4, 0, 4)
        profEmpty.BackgroundTransparency = 1
        profEmpty.Text = "No saved profiles yet"
        profEmpty.TextColor3 = LYRA.dim
        profEmpty.Font = Enum.Font.Gotham
        profEmpty.TextSize = 10
        profEmpty.ZIndex = 31
        profEmpty.Visible = false
        profEmpty.Parent = profList

        local profSaveBtn = makeActionButton(scroll, "Save Current Settings", 724, LYRA.accent)
        profSaveBtn.Size = UDim2.new(0.48, -10, 0, 28)
        profSaveBtn.Position = UDim2.new(0, 10, 0, 724)
        profSaveBtn.TextSize = 10

        local profLoadBtn = makeActionButton(scroll, "Load Selected Profile", 724, LYRA.tp)
        profLoadBtn.Size = UDim2.new(0.48, -10, 0, 28)
        profLoadBtn.Position = UDim2.new(0.5, 5, 0, 724)
        profLoadBtn.TextSize = 10

        local profCreateBtn = makeActionButton(scroll, "Create New Profile", 758, LYRA.success)
        profCreateBtn.Size = UDim2.new(0.32, -9, 0, 28)
        profCreateBtn.Position = UDim2.new(0, 10, 0, 758)
        profCreateBtn.TextSize = 9

        local profRenameBtn = makeActionButton(scroll, "Rename Profile", 758, LYRA.warn)
        profRenameBtn.Size = UDim2.new(0.32, -9, 0, 28)
        profRenameBtn.Position = UDim2.new(0.33, 3, 0, 758)
        profRenameBtn.TextSize = 9

                local profDeleteBtn = makeActionButton(scroll, "Delete Profile", 758, LYRA.danger)
        profDeleteBtn.Size = UDim2.new(0.32, -9, 0, 28)
        profDeleteBtn.Position = UDim2.new(0.66, -2, 0, 758)
        profDeleteBtn.TextSize = 9

        -- Explicit AutoLoad picker + Refresh (multi-account / cross-session).
        local profAutoLoadBtn = makeActionButton(scroll, "Set AutoLoad (Selected)", 790, LYRA.tp)
        profAutoLoadBtn.Size = UDim2.new(0.48, -10, 0, 28)
        profAutoLoadBtn.Position = UDim2.new(0, 10, 0, 790)
        profAutoLoadBtn.TextSize = 9

        local profRefreshBtn = makeActionButton(scroll, "Refresh Profiles", 790, LYRA.warn)
        profRefreshBtn.Size = UDim2.new(0.48, -10, 0, 28)
        profRefreshBtn.Position = UDim2.new(0.5, 5, 0, 790)
        profRefreshBtn.TextSize = 9

        -- Shared status line for profiles AND and legacy set/loaded feedback
        -- (core.lua and settingsintegration.lua both write through ref ProfileStatus).
        local profStatus = Instance.new("TextLabel")
        profStatus.Size = UDim2.new(1, -20, 0, 30)
        profStatus.Position = UDim2.new(0, 10, 0, 822)
        profStatus.BackgroundTransparency = 1
        profStatus.Text = ""
        profStatus.TextColor3 = LYRA.dim
        profStatus.Font = Enum.Font.Gotham
        profStatus.TextSize = 10
        profStatus.TextWrapped = true
        profStatus.TextXAlignment = Enum.TextXAlignment.Left
        profStatus.TextYAlignment = Enum.TextYAlignment.Top
        profStatus.Parent = scroll

        pageCard(scroll, 4, 84)
        pageCard(scroll, 98, 184)
        pageCard(scroll, 286, 176)
        pageCard(scroll, 486, 112)
        pageCard(scroll, 602, 258)

        return {
            HideKeyLbl = hideKeyLbl, HideUIKeybind = hideUIKey,
            UnloadBtn = unloadBtn, AutoClaimDailyRewardBtn = autoClaimDailyRewardBtn,
            AutoClaimSessionRewardBtn = autoClaimSessionRewardBtn,
            AntiIdleBtn = antiIdleBtn, AntiAfkBtn = antiAfkBtn,
            WebhookInput = webhookInput, WebhookToggleBtn = webhookToggleBtn,
            WebhookTestBtn = webhookTestBtn, WebhookRarityButtons = webhookRarityButtons,
            ColorTitle = colorTitle,
            AccentPreview = accentPreview, ColorButtons = {},
            DarkThemeBtn = darkThemeBtn, LightThemeBtn = lightThemeBtn,
            SettingsInfo = settingsInfo, ProfileStatus = profStatus,
            Profiles = {
                Dropdown = profDropdown,
                DropdownStroke = profDropdownStroke,
                DropdownList = profList,
                Empty = profEmpty,
                NameInput = profNameInput,
                CurrentLabel = profCurrent,
                SaveButton = profSaveBtn,
                LoadButton = profLoadBtn,
                CreateButton = profCreateBtn,
                                RenameButton = profRenameBtn,
                DeleteButton = profDeleteBtn,
                AutoLoadButton = profAutoLoadBtn,
                RefreshButton = profRefreshBtn,
                StatusLabel = profStatus,
            },
        }
    end
    local S = buildSettingsTab()

    local function buildLogsTab()
        local logScroll = Instance.new("ScrollingFrame")
        logScroll.Size = UDim2.new(1, -20, 1, -50)
        logScroll.Position = UDim2.new(0, 10, 0, 10)
        logScroll.BackgroundColor3 = LYRA.panel2
        logScroll.BorderSizePixel = 0
        logScroll.ScrollBarThickness = 4
        logScroll.ScrollBarImageColor3 = LYRA.accent
        logScroll.ScrollBarImageTransparency = 0.35
        logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        logScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        logScroll.Parent = Tabs.Logs
        shared.corner(logScroll, UDim.new(0, 10))
        shared.stroke(logScroll, LYRA.divider, 1, 0.5)
        Instance.new("UIListLayout", logScroll).Padding = UDim.new(0, 2)

        local clearLogsBtn = Instance.new("TextButton")
        clearLogsBtn.Text = "Clear Logs"
        clearLogsBtn.Size = UDim2.new(0, 100, 0, 26)
        clearLogsBtn.Position = UDim2.new(1, -110, 1, -36)
        clearLogsBtn.BackgroundColor3 = LYRA.danger
        clearLogsBtn.TextColor3 = LYRA.bg
        clearLogsBtn.Font = Enum.Font.GothamBold
        clearLogsBtn.TextSize = 11
        clearLogsBtn.BorderSizePixel = 0
        clearLogsBtn.AutoButtonColor = false
        clearLogsBtn.Parent = Tabs.Logs
        shared.corner(clearLogsBtn, UDim.new(0, 8))

        local logCount = Instance.new("TextLabel")
        logCount.Size = UDim2.new(0, 200, 0, 26)
        logCount.Position = UDim2.new(0, 10, 1, -36)
        logCount.BackgroundTransparency = 1
        logCount.TextColor3 = LYRA.dim
        logCount.Font = Enum.Font.Gotham
        logCount.TextSize = 10
        logCount.TextXAlignment = Enum.TextXAlignment.Left
        logCount.Parent = Tabs.Logs

        return { LogScroll = logScroll, ClearLogsBtn = clearLogsBtn, LogCount = logCount }
    end
    local L = buildLogsTab()

    -- Auto-contrast text on stateful buttons: bright ON states get dark text.
    do
        local function bindContrast(btn)
            if btn == CloseBtn then return end
            local function apply()
                local c = btn.BackgroundColor3
                local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
                btn.TextColor3 = (lum > 0.5) and LYRA.bg or LYRA.text
            end
            apply()
            btn:GetPropertyChangedSignal("BackgroundColor3"):Connect(apply)
        end
        for _, obj in ipairs(ScreenGui:GetDescendants()) do
            if obj:IsA("TextButton") then
                bindContrast(obj)
            end
        end
    end

    -- RETURN TABLE (API contract preserved)
    -- ═══════════════════════════════════════════
    return {
        Theme = LYRA,
        Toast = components.toast, -- kit toast component (gui.Toast.show({ Text=..., Variant=... }))
        MainGui = ScreenGui,
        Scale = HUB_SCALE, -- UIScale factor applied to MainGui (config.UI.Scale)
        Main = Main,
        MainShadow = MainShadow,
        Header = Header,
        HeaderMask = HeaderMask,
        MainStroke = MainStroke,
        MainGradient = MainGradient,
        MainGlow = MainGlow,
        Content = Content,
        ContentStroke = ContentStroke,
        TabsBar = TabsBar,
        DragBar = DragBar,
        DragHit = DragHit,
        MinimizedOrb = MinimizedOrb,
        Title = Title,
        Subtitle = Subtitle,
        MinBtn = MinBtn,
        CloseBtn = CloseBtn,
        TabButtons = TabButtons,
        Tabs = Tabs,
        About = {
            CopySaweriaBtn = CopySaweriaBtn,
            DashEarnings = DashEarnings,
            DashSessionTime = DashSessionTime,
            DashActions = DashActions,
        },
        Players = {
            Admin = Admin,
        },
        FishZone = {
            ZoneESPBtn = ZoneESPBtn,
            AutoTPBtn = AutoTPBtn,
            FollowBtn = FollowBtn,
            FollowPlayerList = FollowPlayerList,
            FollowSelectedLbl = FollowSelectedLbl,
            FollowDropdownFrame = FollowDropdownFrame,
            AutoSellBtn = AutoSellBtn,
            SellNowBtn = SellNowBtn,
            ZoneStatus = ZoneStatus,
            SellIntervalInput = SellIntervalInput,
            SellRarityButtons = SellRarityButtons,
            FishTotalLbl = FishTotalLbl,
            FishRarityStats = FishRarityStats,
        },
        AutoFish = {
            ToggleBtn = AutoFishToggleBtn,
            Status = AutoFishStatus,
            Pacing = AutoFishPacing,
            Casts = AutoFishCasts,
            LastCatch = AutoFishLastCatch,
            PerfStats = AFPerfStats,
        },
        Clicker = {
            StatusLbl = StatusLbl,
            PosLbl = PosLbl,
            MethodLbl = MethodLbl,
            CPSLbl = CPSLbl,
            SliderTrack = SliderTrack,
            SliderFill = SliderFill,
            SliderKnob = SliderKnob,
            ToggleBtn = ToggleBtn,
            KeybindBtn = KeybindBtn,
        },
        Gacha = {
            ToggleBtn = GachaToggleBtn,
            Status = GachaStatus,
            LastResult = GachaLastResult,
            StopButtons = GachaStopButtons,
            BoxButtons = GachaBoxButtons,
            SelectedBox = GachaSelectedBox,
        },
        ShopGacha = {
            ToggleBtn = ShopGachaToggleBtn,
            Status = ShopGachaStatus,
            LastResult = ShopGachaLastResult,
            TypeButtons = ShopGachaTypeButtons,
            StopButtons = ShopGachaStopButtons,
        },
        TokenShop = buildTokenShopSection(FunScroll, tokenShopY),
        RodShop = {
            BuyButtons = RodBuyButtons,
            RodRows = RodRows,
            Status = RodShopStatus,
            SearchBox = RodSearchBox,
        },
        Mining = {
            ToggleBtn = AutoMineToggleBtn,
            Status = AutoMineStatus,
            Pacing = AutoMinePacing,
            LastOre = AutoMineLastOre,
            FollowBtn = MineFollowBtn,
            FollowPlayerList = MineFollowPlayerList,
            FollowSelectedLbl = MineFollowSelectedLbl,
            FollowDropdownFrame = MineFollowDropdownFrame,
            TPBtn = AutoMineTPBtn,
            ESPBtn = AutoMineESPBtn,
            OreStats = MineOreStats,
            AutoSellBtn = AutoSellOreBtn,
            SellNowBtn = SellOreNowBtn,
            SellIntervalInput = OreSellIntervalInput,
            SellRarityButtons = OreSellRarityButtons,
        },
        Settings = {
            HideKeyLbl = S.HideKeyLbl,
            HideUIKeybind = S.HideUIKeybind,
            UnloadBtn = S.UnloadBtn,
            AutoClaimDailyRewardBtn = S.AutoClaimDailyRewardBtn,
            AutoClaimSessionRewardBtn = S.AutoClaimSessionRewardBtn,
            AntiIdleBtn = S.AntiIdleBtn,
            AntiAfkBtn = S.AntiAfkBtn,
            WebhookInput = S.WebhookInput,
            WebhookToggleBtn = S.WebhookToggleBtn,
            WebhookTestBtn = S.WebhookTestBtn,
            WebhookRarityButtons = S.WebhookRarityButtons,
            ProfileStatus = S.ProfileStatus,
            ColorTitle = S.ColorTitle,
            AccentPreview = S.AccentPreview,
            ColorButtons = S.ColorButtons,
            DarkThemeBtn = S.DarkThemeBtn,
            LightThemeBtn = S.LightThemeBtn,
            SettingsInfo = S.SettingsInfo,
            Profiles = S.Profiles,
        },
        Logs = {
            LogScroll = L.LogScroll,
            ClearLogsBtn = L.ClearLogsBtn,
            LogCount = L.LogCount,
        },
    }
end
