-- IndoVoice/gate.lua
-- Password gate UI — must pass before main loads (Christmas card style).
--
-- PASSWORD BYPASS SUPPORT (session persistence):
--   The factory now accepts an optional second argument `opts`:
--     gateFactory(config, { trusted = true })
--   When `trusted` is true the gate UI is skipped entirely and the function
--   returns true immediately. main.lua sets this when a saved session shows
--   the password was already typed once before (see session.lua).
return function(config, opts)
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local lp = Players.LocalPlayer
    -- Centralized Christmas theme (config.Theme) — no hardcoded colors here.
    local T = (config and config.Theme) or {}

    -- ------------------------------------------------------------------
    -- PASSWORD BYPASS: skip the whole gate UI when main.lua already
    -- verified a saved session for this place (password typed once before).
    -- ------------------------------------------------------------------
    opts = (type(opts) == "table") and opts or {}
    if opts.trusted == true then
        -- No GUI is built, no blocking loop runs — instant pass-through.
        return true
    end

    local ENCODED_PASS = config.Gate and config.Gate.Password or ""

    -- Simple base64 decode
    local b64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local function base64decode(data)
        data = string.gsub(data, "[^" .. b64 .. "=]", "")
        return (data:gsub(".", function(x)
            if x == "=" then return "" end
            local r, f = "", (b64:find(x) - 1)
            for i = 6, 1, -1 do
                r = r .. (f % 2 ^ i - f % 2 ^ (i - 1) > 0 and "1" or "0")
            end
            return r
        end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(x)
            if #x ~= 8 then return "" end
            local c = 0
            for i = 1, 8 do
                c = c + (x:sub(i, i) == "1" and 2 ^ (8 - i) or 0)
            end
            return string.char(c)
        end))
    end

    local REAL_PASS = base64decode(ENCODED_PASS)

    -- Create Gate GUI
    local GateGui = Instance.new("ScreenGui")
    GateGui.Name = "LyraHub_Gate"
    GateGui.ResetOnSpawn = false
    GateGui.DisplayOrder = 9999
    GateGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() GateGui.Parent = game:GetService("CoreGui") end)
    if not GateGui.Parent then GateGui.Parent = lp:WaitForChild("PlayerGui") end

    -- Same uniform zoom as the hub window (config.UI.Scale), so the gate card
    -- matches the size of the hub it unlocks.
    local GateScale = Instance.new("UIScale")
    GateScale.Scale = (config.UI and tonumber(config.UI.Scale)) or 1.2
    GateScale.Parent = GateGui

    -- Background overlay
    local Overlay = Instance.new("Frame")
    Overlay.Size = UDim2.new(1, 0, 1, 0)
    Overlay.BackgroundColor3 = T.bg or Color3.fromRGB(7, 18, 13)
    Overlay.BackgroundTransparency = 0.12
    Overlay.BorderSizePixel = 0
    Overlay.Parent = GateGui

    -- Main card (Christmas rounded window)
    local Card = Instance.new("Frame")
    Card.Size = UDim2.fromOffset(400, 342)
    Card.AnchorPoint = Vector2.new(0.5, 0.5)
    Card.Position = UDim2.new(0.5, 0, 0.5, 0)
    Card.BackgroundColor3 = T.bg or Color3.fromRGB(7, 18, 13)
    Card.BorderSizePixel = 0
    Card.ClipsDescendants = true
    Card.Parent = GateGui
    Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 14)

    local CardGradient = Instance.new("UIGradient")
    CardGradient.Color = ColorSequence.new(T.bg or Color3.fromRGB(7, 18, 13), T.bg2 or Color3.fromRGB(12, 33, 23))
    CardGradient.Rotation = 90
    CardGradient.Parent = Card

    local CardStroke = Instance.new("UIStroke", Card)
    CardStroke.Color = T.accent or Color3.fromRGB(190, 40, 53)
    CardStroke.Thickness = 1.4
    CardStroke.Transparency = 0.25

    local CardGlow = Instance.new("UIStroke", Card)
    CardGlow.Color = T.glow or T.accent or Color3.fromRGB(246, 201, 107)
    CardGlow.Thickness = 5
    CardGlow.Transparency = 0.9

    -- Top bar strip
    local TopStrip = Instance.new("Frame")
    TopStrip.Size = UDim2.new(1, 0, 0, 52)
    TopStrip.BackgroundColor3 = T.topbar or T.bg2 or Color3.fromRGB(9, 25, 17)
    TopStrip.BorderSizePixel = 0
    TopStrip.Parent = Card

    local TopLine = Instance.new("Frame")
    TopLine.Size = UDim2.new(1, -28, 0, 2)
    TopLine.AnchorPoint = Vector2.new(0.5, 1)
    TopLine.Position = UDim2.new(0.5, 0, 1, 0)
    TopLine.BackgroundColor3 = T.accent or Color3.fromRGB(190, 40, 53)
    TopLine.BackgroundTransparency = 0.15
    TopLine.BorderSizePixel = 0
    TopLine.Parent = TopStrip
    local TopLineGradient = Instance.new("UIGradient")
    TopLineGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, T.accent or Color3.fromRGB(190, 40, 53)),
        ColorSequenceKeypoint.new(0.42, T.glow or Color3.fromRGB(246, 201, 107)),
        ColorSequenceKeypoint.new(0.72, T.accent or Color3.fromRGB(190, 40, 53)),
        ColorSequenceKeypoint.new(1, T.success or Color3.fromRGB(93, 201, 138)),
    })
    TopLineGradient.Parent = TopLine

    -- Bauble ornament: same 12px glass + gold cap + shine as the main top bar
    local AccentDot = Instance.new("Frame")
    AccentDot.Size = UDim2.fromOffset(12, 12)
    AccentDot.AnchorPoint = Vector2.new(0.5, 0.5)
    AccentDot.Position = UDim2.fromOffset(23, 26)
    AccentDot.BackgroundColor3 = T.accent or Color3.fromRGB(190, 40, 53)
    AccentDot.BorderSizePixel = 0
    AccentDot.Parent = TopStrip
    Instance.new("UICorner", AccentDot).CornerRadius = UDim.new(1, 0)
    local AccentStroke = Instance.new("UIStroke")
    AccentStroke.Color = T.glow or Color3.fromRGB(246, 201, 107)
    AccentStroke.Thickness = 1
    AccentStroke.Transparency = 0.15
    AccentStroke.Parent = AccentDot
    local AccentGlow = Instance.new("UIStroke")
    AccentGlow.Color = T.glow or Color3.fromRGB(246, 201, 107)
    AccentGlow.Thickness = 2
    AccentGlow.Transparency = 0.55
    AccentGlow.Parent = AccentDot
    local AccentCap = Instance.new("Frame")
    AccentCap.Name = "Cap"
    AccentCap.Size = UDim2.fromOffset(4, 3)
    AccentCap.AnchorPoint = Vector2.new(0.5, 1)
    AccentCap.Position = UDim2.new(0.5, 0, 0, 1)
    AccentCap.BackgroundColor3 = T.glow or Color3.fromRGB(246, 201, 107)
    AccentCap.BorderSizePixel = 0
    AccentCap.ZIndex = 2
    AccentCap.Parent = AccentDot
    Instance.new("UICorner", AccentCap).CornerRadius = UDim.new(1, 0)
    local AccentShine = Instance.new("Frame")
    AccentShine.Name = "Shine"
    AccentShine.Size = UDim2.fromOffset(2, 2)
    AccentShine.Position = UDim2.fromOffset(2, 3)
    AccentShine.BackgroundColor3 = T.text or Color3.fromRGB(247, 251, 248)
    AccentShine.BackgroundTransparency = 0.3
    AccentShine.BorderSizePixel = 0
    AccentShine.ZIndex = 2
    AccentShine.Parent = AccentDot
    Instance.new("UICorner", AccentShine).CornerRadius = UDim.new(1, 0)

    -- Title
    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -70, 0, 18)
    Title.Position = UDim2.fromOffset(36, 10)
    Title.BackgroundTransparency = 1
    Title.Text = config.Window and config.Window.Title or "LyraHub"
    Title.TextColor3 = T.text or Color3.fromRGB(247, 251, 248)
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = TopStrip

    local Subtitle = Instance.new("TextLabel")
    Subtitle.Size = UDim2.new(1, -70, 0, 12)
    Subtitle.Position = UDim2.fromOffset(36, 28)
    Subtitle.BackgroundTransparency = 1
    Subtitle.Text = "ACCESS GATE · CHRISTMAS"
    Subtitle.TextColor3 = T.faint or Color3.fromRGB(127, 153, 137)
    Subtitle.Font = Enum.Font.GothamBold
    Subtitle.TextSize = 8
    Subtitle.TextXAlignment = Enum.TextXAlignment.Left
    Subtitle.Parent = TopStrip

    -- Body heading
    local Heading = Instance.new("TextLabel")
    Heading.Size = UDim2.new(1, -52, 0, 20)
    Heading.Position = UDim2.fromOffset(26, 68)
    Heading.BackgroundTransparency = 1
    Heading.Text = "Enter your access password"
    Heading.TextColor3 = T.text or Color3.fromRGB(247, 251, 248)
    Heading.Font = Enum.Font.GothamBold
    Heading.TextSize = 13
    Heading.TextXAlignment = Enum.TextXAlignment.Left
    Heading.Parent = Card

    local Hint = Instance.new("TextLabel")
    Hint.Size = UDim2.new(1, -52, 0, 14)
    Hint.Position = UDim2.fromOffset(26, 90)
    Hint.BackgroundTransparency = 1
    Hint.Text = "This build is protected. Enter the password to continue."
    Hint.TextColor3 = T.dim or Color3.fromRGB(183, 202, 190)
    Hint.Font = Enum.Font.Gotham
    Hint.TextSize = 10
    Hint.TextXAlignment = Enum.TextXAlignment.Left
    Hint.Parent = Card

    -- Password input
    local realInput = "" -- store actual password text
    local InputBox = Instance.new("TextBox")
    InputBox.Size = UDim2.new(1, -52, 0, 36)
    InputBox.Position = UDim2.fromOffset(26, 114)
    InputBox.BackgroundColor3 = T.panel2 or Color3.fromRGB(20, 50, 36)
    InputBox.TextColor3 = T.text or Color3.fromRGB(247, 251, 248)
    InputBox.PlaceholderText = "Password"
    InputBox.PlaceholderColor3 = T.dim or Color3.fromRGB(183, 202, 190)
    InputBox.Text = ""
    InputBox.Font = Enum.Font.Gotham
    InputBox.TextSize = 12
    InputBox.TextXAlignment = Enum.TextXAlignment.Left
    InputBox.ClearTextOnFocus = false
    InputBox.BorderSizePixel = 0
    InputBox.Parent = Card
    Instance.new("UICorner", InputBox).CornerRadius = UDim.new(0, 8)
    local InputStroke = Instance.new("UIStroke", InputBox)
    InputStroke.Color = T.divider or Color3.fromRGB(47, 83, 64)
    InputStroke.Thickness = 1
    InputStroke.Transparency = 0.35
    local InputPad = Instance.new("UIPadding", InputBox)
    InputPad.PaddingLeft = UDim.new(0, 12)
    InputPad.PaddingRight = UDim.new(0, 12)

    -- Mask password input with asterisks
    InputBox:GetPropertyChangedSignal("Text"):Connect(function()
        local currentText = InputBox.Text
        local maskedLen = #realInput

        if #currentText > maskedLen then
            -- New character(s) added
            local newChars = string.sub(currentText, maskedLen + 1)
            realInput = realInput .. newChars
        elseif #currentText < maskedLen then
            -- Character(s) deleted
            realInput = string.sub(realInput, 1, #currentText)
        end

        -- Replace visible text with asterisks
        local masked = string.rep("*", #realInput)
        if InputBox.Text ~= masked then
            InputBox.Text = masked
        end
    end)

    -- Status label
    local StatusLbl = Instance.new("TextLabel")
    StatusLbl.Size = UDim2.new(1, -52, 0, 16)
    StatusLbl.Position = UDim2.fromOffset(26, 156)
    StatusLbl.BackgroundTransparency = 1
    StatusLbl.Text = ""
    StatusLbl.TextColor3 = T.danger or Color3.fromRGB(232, 96, 96)
    StatusLbl.Font = Enum.Font.Gotham
    StatusLbl.TextSize = 10
    StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
    StatusLbl.Parent = Card

    -- Enter button
    local EnterBtn = Instance.new("TextButton")
    EnterBtn.Size = UDim2.new(1, -52, 0, 38)
    EnterBtn.Position = UDim2.fromOffset(26, 176)
    EnterBtn.BackgroundColor3 = T.accent or Color3.fromRGB(190, 40, 53)
    EnterBtn.TextColor3 = T.text or Color3.fromRGB(247, 251, 248)
    EnterBtn.Font = Enum.Font.GothamBold
    EnterBtn.TextSize = 12
    EnterBtn.Text = "Enter"
    EnterBtn.AutoButtonColor = false
    EnterBtn.BorderSizePixel = 0
    EnterBtn.Parent = Card
    Instance.new("UICorner", EnterBtn).CornerRadius = UDim.new(0, 8)
    local EnterStroke = Instance.new("UIStroke", EnterBtn)
    EnterStroke.Color = T.accent or Color3.fromRGB(190, 40, 53)
    EnterStroke.Thickness = 1
    EnterStroke.Transparency = 0.45

    -- Discord button
    local DiscordBtn = Instance.new("TextButton")
    DiscordBtn.Size = UDim2.new(0.5, -30, 0, 32)
    DiscordBtn.Position = UDim2.fromOffset(26, 228)
    DiscordBtn.BackgroundColor3 = T.panel2 or Color3.fromRGB(20, 50, 36)
    DiscordBtn.TextColor3 = T.text or Color3.fromRGB(247, 251, 248)
    DiscordBtn.Font = Enum.Font.GothamBold
    DiscordBtn.TextSize = 11
    DiscordBtn.Text = "DM Ahzencal"
    DiscordBtn.AutoButtonColor = false
    DiscordBtn.BorderSizePixel = 0
    DiscordBtn.Parent = Card
    Instance.new("UICorner", DiscordBtn).CornerRadius = UDim.new(0, 8)
    local DiscordStroke = Instance.new("UIStroke", DiscordBtn)
    DiscordStroke.Color = T.divider or Color3.fromRGB(47, 83, 64)
    DiscordStroke.Thickness = 1
    DiscordStroke.Transparency = 0.45

    -- Saweria button
    local SaweriaBtn = Instance.new("TextButton")
    SaweriaBtn.Size = UDim2.new(0.5, -30, 0, 32)
    SaweriaBtn.Position = UDim2.new(0.5, 4, 0, 228)
    SaweriaBtn.BackgroundColor3 = T.panel2 or Color3.fromRGB(20, 50, 36)
    SaweriaBtn.TextColor3 = T.accent2 or Color3.fromRGB(243, 139, 137)
    SaweriaBtn.Font = Enum.Font.GothamBold
    SaweriaBtn.TextSize = 11
    SaweriaBtn.Text = "Saweria"
    SaweriaBtn.AutoButtonColor = false
    SaweriaBtn.BorderSizePixel = 0
    SaweriaBtn.Parent = Card
    Instance.new("UICorner", SaweriaBtn).CornerRadius = UDim.new(0, 8)
    local SaweriaStroke = Instance.new("UIStroke", SaweriaBtn)
    SaweriaStroke.Color = T.divider or Color3.fromRGB(47, 83, 64)
    SaweriaStroke.Thickness = 1
    SaweriaStroke.Transparency = 0.45

    -- Footer
    local Footer = Instance.new("TextLabel")
    Footer.Size = UDim2.new(1, 0, 0, 18)
    Footer.Position = UDim2.new(0, 0, 1, -30)
    Footer.BackgroundTransparency = 1
    Footer.Text = "LyraHub est. 2026 • by Ahzencal"
    Footer.TextColor3 = T.faint or Color3.fromRGB(127, 153, 137)
    Footer.Font = Enum.Font.Gotham
    Footer.TextSize = 9
    Footer.Parent = Card

    -- Animate in
    Card.BackgroundTransparency = 1
    Title.TextTransparency = 1
    Subtitle.TextTransparency = 1
    Heading.TextTransparency = 1
    Hint.TextTransparency = 1
    InputBox.BackgroundTransparency = 1
    InputBox.TextTransparency = 1
    StatusLbl.TextTransparency = 1
    EnterBtn.BackgroundTransparency = 1
    EnterBtn.TextTransparency = 1
    DiscordBtn.BackgroundTransparency = 1
    DiscordBtn.TextTransparency = 1
    SaweriaBtn.BackgroundTransparency = 1
    SaweriaBtn.TextTransparency = 1
    Footer.TextTransparency = 1
    CardStroke.Transparency = 1
    CardGlow.Transparency = 1
    InputStroke.Transparency = 1
    EnterStroke.Transparency = 1
    DiscordStroke.Transparency = 1
    SaweriaStroke.Transparency = 1
    TopStrip.BackgroundTransparency = 1
    TopLine.BackgroundTransparency = 1
    AccentDot.BackgroundTransparency = 1
    AccentStroke.Transparency = 1
    AccentGlow.Transparency = 1
    AccentCap.BackgroundTransparency = 1
    AccentShine.BackgroundTransparency = 1

    local fadeIn = TweenInfo.new(0.4, Enum.EasingStyle.Quart)
    TweenService:Create(Card, fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(CardStroke, fadeIn, { Transparency = 0.25 }):Play()
    TweenService:Create(CardGlow, fadeIn, { Transparency = 0.9 }):Play()
    TweenService:Create(TopStrip, fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(TopLine, fadeIn, { BackgroundTransparency = 0.15 }):Play()
    TweenService:Create(AccentDot, fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(AccentStroke, fadeIn, { Transparency = 0.15 }):Play()
    TweenService:Create(AccentGlow, fadeIn, { Transparency = 0.55 }):Play()
    TweenService:Create(AccentCap, fadeIn, { BackgroundTransparency = 0 }):Play()
    TweenService:Create(AccentShine, fadeIn, { BackgroundTransparency = 0.3 }):Play()
    task.wait(0.15)
    TweenService:Create(Title, fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(Subtitle, fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(Heading, fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(Hint, fadeIn, { TextTransparency = 0 }):Play()
    task.wait(0.1)
    TweenService:Create(InputBox, fadeIn, { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
    TweenService:Create(InputStroke, fadeIn, { Transparency = 0.35 }):Play()
    TweenService:Create(StatusLbl, fadeIn, { TextTransparency = 0 }):Play()
    TweenService:Create(EnterBtn, fadeIn, { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
    TweenService:Create(EnterStroke, fadeIn, { Transparency = 0.45 }):Play()
    task.wait(0.1)
    TweenService:Create(DiscordBtn, fadeIn, { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
    TweenService:Create(DiscordStroke, fadeIn, { Transparency = 0.45 }):Play()
    TweenService:Create(SaweriaBtn, fadeIn, { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
    TweenService:Create(SaweriaStroke, fadeIn, { Transparency = 0.45 }):Play()
    TweenService:Create(Footer, fadeIn, { TextTransparency = 0 }):Play()

    -- Logic
    local authenticated = false

    DiscordBtn.MouseButton1Click:Connect(function()
        pcall(function() setclipboard("Ahzencal") end)
        DiscordBtn.Text = "Copied!"
        task.delay(2, function()
            if DiscordBtn and DiscordBtn.Parent then
                DiscordBtn.Text = "DM Ahzencal"
            end
        end)
    end)

    SaweriaBtn.MouseButton1Click:Connect(function()
        pcall(function() setclipboard("https://saweria.co/ahzencal") end)
        SaweriaBtn.Text = "Copied!"
        task.delay(2, function()
            if SaweriaBtn and SaweriaBtn.Parent then
                SaweriaBtn.Text = "Saweria"
            end
        end)
    end)

    local function tryAuth()
        local input = realInput
        if input == REAL_PASS then
            authenticated = true
            StatusLbl.Text = ""
            EnterBtn.Text = "Unlocked"
            EnterBtn.BackgroundColor3 = T.success or Color3.fromRGB(93, 201, 138)
            EnterBtn.TextColor3 = T.bg or Color3.fromRGB(7, 18, 13)
            EnterStroke.Color = T.success or Color3.fromRGB(93, 201, 138)
            -- Fade out
            task.wait(0.3)
            local fadeOut = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            TweenService:Create(Card, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(CardStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(CardGlow, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(Overlay, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(TopStrip, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(TopLine, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(AccentDot, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(AccentStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(AccentGlow, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(AccentCap, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(AccentShine, fadeOut, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(Title, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(Subtitle, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(Heading, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(Hint, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(InputBox, fadeOut, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
            TweenService:Create(InputStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(StatusLbl, fadeOut, { TextTransparency = 1 }):Play()
            TweenService:Create(EnterBtn, fadeOut, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
            TweenService:Create(EnterStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(DiscordBtn, fadeOut, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
            TweenService:Create(DiscordStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(SaweriaBtn, fadeOut, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
            TweenService:Create(SaweriaStroke, fadeOut, { Transparency = 1 }):Play()
            TweenService:Create(Footer, fadeOut, { TextTransparency = 1 }):Play()
            task.wait(0.4)
            GateGui:Destroy()
        else
            StatusLbl.Text = "Invalid password"
            StatusLbl.TextColor3 = T.danger or Color3.fromRGB(232, 96, 96)
            -- Shake animation
            local orig = Card.Position
            for i = 1, 3 do
                Card.Position = orig + UDim2.new(0, 6, 0, 0)
                task.wait(0.04)
                Card.Position = orig + UDim2.new(0, -6, 0, 0)
                task.wait(0.04)
            end
            Card.Position = orig
            -- Kick player after brief delay
            task.wait(0.5)
            pcall(function() GateGui:Destroy() end)
            lp:Kick("Access Denied")
        end
    end

    EnterBtn.MouseButton1Click:Connect(tryAuth)
    InputBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            tryAuth()
        end
    end)

    -- Block until authenticated
    while not authenticated do
        task.wait(0.1)
    end

    return true
end
