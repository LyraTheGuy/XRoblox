-- IndoHangout/gate.lua
-- Password gate UI (Christmas card style). Must pass before the main UI loads.
-- Password is stored base64-encoded in config.Gate.Password and decoded here.
-- A successful unlock is remembered through the Session backend, so re-executing
-- (or rejoining) does not ask for the password again.
return function(config, Session)
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local lp = Players.LocalPlayer
    local T = (config and config.Theme) or {}
    local G = (config and config.Gate) or {}

    if G.Enabled == false then
        return true
    end

    local SESSION_KEY = "IndoHangoutUnlocked"

    local function readUnlocked()
        if not (Session and Session.Get) then return false end
        local ok, value = pcall(Session.Get, SESSION_KEY, false)
        return ok and value == true
    end

    local function rememberUnlocked()
        if not (Session and Session.Set) then return false end
        local ok = pcall(Session.Set, SESSION_KEY, true)
        return ok
    end

    if readUnlocked() then
        return true
    end

    local ENCODED_PASS = G.Password or ""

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

    local GateGui = Instance.new("ScreenGui")
    GateGui.Name = "IndoHangout_Gate"
    GateGui.ResetOnSpawn = false
    GateGui.DisplayOrder = 9999
    GateGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function() GateGui.Parent = game:GetService("CoreGui") end)
    if not GateGui.Parent then GateGui.Parent = lp:WaitForChild("PlayerGui") end

    local Overlay = Instance.new("Frame")
    Overlay.Size = UDim2.new(1, 0, 1, 0)
    Overlay.BackgroundColor3 = T.bg or Color3.fromRGB(7, 18, 13)
    Overlay.BackgroundTransparency = 0.12
    Overlay.BorderSizePixel = 0
    Overlay.Parent = GateGui

    -- Main card (Christmas rounded window)
    local Card = Instance.new("Frame")
    Card.Size = UDim2.fromOffset(400, 286)
    Card.AnchorPoint = Vector2.new(0.5, 0.5)
    Card.Position = UDim2.new(0.5, 0, 0.5, 0)
    Card.BackgroundColor3 = T.bg or Color3.fromRGB(7, 18, 13)
    Card.BorderSizePixel = 0
    Card.ClipsDescendants = true
    Card.Parent = GateGui
    local CardCorner = Instance.new("UICorner")
    CardCorner.CornerRadius = UDim.new(0, 14)
    CardCorner.Parent = Card

    local CardGradient = Instance.new("UIGradient")
    CardGradient.Color = ColorSequence.new(T.bg or Color3.fromRGB(7, 18, 13), T.bg2 or Color3.fromRGB(12, 33, 23))
    CardGradient.Rotation = 90
    CardGradient.Parent = Card

    local CardStroke = Instance.new("UIStroke")
    CardStroke.Color = T.accent or Color3.fromRGB(190, 40, 53)
    CardStroke.Thickness = 1.4
    CardStroke.Transparency = 0.25
    CardStroke.Parent = Card

    local CardGlow = Instance.new("UIStroke")
    CardGlow.Color = T.glow or T.accent or Color3.fromRGB(246, 201, 107)
    CardGlow.Thickness = 5
    CardGlow.Transparency = 0.9
    CardGlow.Parent = Card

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

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(1, -70, 0, 18)
    Title.Position = UDim2.fromOffset(36, 10)
    Title.BackgroundTransparency = 1
    Title.Text = G.Title or "IndoHangout"
    Title.TextColor3 = T.text or Color3.fromRGB(247, 251, 248)
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 14
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.Parent = TopStrip

    local Subtitle = Instance.new("TextLabel")
    Subtitle.Size = UDim2.new(1, -70, 0, 12)
    Subtitle.Position = UDim2.fromOffset(36, 28)
    Subtitle.BackgroundTransparency = 1
    Subtitle.Text = string.upper(G.Subtitle or "Access Gate")
    Subtitle.TextColor3 = T.faint or Color3.fromRGB(127, 153, 137)
    Subtitle.Font = Enum.Font.GothamBold
    Subtitle.TextSize = 8
    Subtitle.TextXAlignment = Enum.TextXAlignment.Left
    Subtitle.Parent = TopStrip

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

    local realInput = ""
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
    local InputCorner = Instance.new("UICorner")
    InputCorner.CornerRadius = UDim.new(0, 8)
    InputCorner.Parent = InputBox
    local InputStroke = Instance.new("UIStroke")
    InputStroke.Color = T.divider or T.border or Color3.fromRGB(47, 83, 64)
    InputStroke.Thickness = 1
    InputStroke.Transparency = 0.35
    InputStroke.Parent = InputBox
    local InputPad = Instance.new("UIPadding", InputBox)
    InputPad.PaddingLeft = UDim.new(0, 12)
    InputPad.PaddingRight = UDim.new(0, 12)

    InputBox:GetPropertyChangedSignal("Text"):Connect(function()
        local currentText = InputBox.Text
        local maskedLen = #realInput
        if #currentText > maskedLen then
            realInput = realInput .. string.sub(currentText, maskedLen + 1)
        elseif #currentText < maskedLen then
            realInput = string.sub(realInput, 1, #currentText)
        end
        local masked = string.rep("*", #realInput)
        if InputBox.Text ~= masked then
            InputBox.Text = masked
        end
    end)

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
    local EnterCorner = Instance.new("UICorner")
    EnterCorner.CornerRadius = UDim.new(0, 8)
    EnterCorner.Parent = EnterBtn
    local EnterStroke = Instance.new("UIStroke")
    EnterStroke.Color = T.accent or Color3.fromRGB(190, 40, 53)
    EnterStroke.Thickness = 1
    EnterStroke.Transparency = 0.45
    EnterStroke.Parent = EnterBtn

    local Footer = Instance.new("TextLabel")
    Footer.Size = UDim2.new(1, 0, 0, 18)
    Footer.Position = UDim2.new(0, 0, 1, -30)
    Footer.BackgroundTransparency = 1
    Footer.Text = G.Footer or "IndoHangout"
    Footer.TextColor3 = T.faint or Color3.fromRGB(127, 153, 137)
    Footer.Font = Enum.Font.Gotham
    Footer.TextSize = 9
    Footer.Parent = Card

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
    Footer.TextTransparency = 1
    CardStroke.Transparency = 1
    CardGlow.Transparency = 1
    InputStroke.Transparency = 1
    EnterStroke.Transparency = 1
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
    TweenService:Create(Footer, fadeIn, { TextTransparency = 0 }):Play()

    local authenticated = false

    local function tryAuth()
        if realInput == REAL_PASS then
            authenticated = true
            StatusLbl.Text = ""
            EnterBtn.Text = "Unlocked"
            EnterBtn.BackgroundColor3 = T.success or Color3.fromRGB(93, 201, 138)
            EnterBtn.TextColor3 = T.bg or Color3.fromRGB(7, 18, 13)
            EnterStroke.Color = T.success or Color3.fromRGB(93, 201, 138)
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
            TweenService:Create(Footer, fadeOut, { TextTransparency = 1 }):Play()
            rememberUnlocked()
            task.wait(0.4)
            GateGui:Destroy()
        else
            StatusLbl.Text = "Invalid password"
            StatusLbl.TextColor3 = T.danger or Color3.fromRGB(232, 96, 96)
            local orig = Card.Position
            for i = 1, 3 do
                Card.Position = orig + UDim2.new(0, 6, 0, 0)
                task.wait(0.04)
                Card.Position = orig + UDim2.new(0, -6, 0, 0)
                task.wait(0.04)
            end
            Card.Position = orig
        end
    end

    EnterBtn.MouseButton1Click:Connect(tryAuth)
    InputBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then tryAuth() end
    end)

    while not authenticated do
        task.wait(0.1)
    end

    return true
end
