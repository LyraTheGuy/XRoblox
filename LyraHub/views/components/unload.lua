-- LyraHub/views/components/unload.lua
-- Shared unload card for all hubs. Returns function(config, theme).
-- Call it before destroying the main ScreenGui; the card manages its own GUI.

return function(config, theme)
    local TweenService = game:GetService("TweenService")
    local Players = game:GetService("Players")
    local win = (config and config.Window) or {}
    local T = theme or (config and config.Theme) or {}
    local bg = T.bg or Color3.fromRGB(7, 18, 13)
    local bg2 = T.bg2 or bg
    local accent = T.accent or Color3.fromRGB(190, 40, 53)
    local topbar = T.topbar or bg2
    local glowColor = T.glow or accent
    local heroColor = T.accentGlow or T.glow or accent
    local textColor = T.text or Color3.fromRGB(247, 251, 248)
    local dim = T.dim or textColor
    local faint = T.faint or dim
    local size = win.Size or Vector2.new(680, 520)
    local CW, CH = size.X, size.Y
    local titleText = win.Title or "LyraHub"
    local subtitleText = ((win.Subtitle) or titleText) .. " · " .. ((config and config.Build) or "Christmas Edition")

    task.spawn(function()
        local lp = Players.LocalPlayer
        local closeGui = Instance.new("ScreenGui")
        closeGui.Name = "LyraHubUnload"
        closeGui.ResetOnSpawn = false
        closeGui.DisplayOrder = 9999
        closeGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        pcall(function() closeGui.Parent = gethui() end)
        if not closeGui.Parent then
            pcall(function() closeGui.Parent = game:GetService("CoreGui") end)
        end
        if not closeGui.Parent then closeGui.Parent = lp:WaitForChild("PlayerGui") end

        local frame = Instance.new("Frame")
        frame.Size = UDim2.fromOffset(CW, CH)
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.Position = UDim2.new(0.5, 0, 0.5, 0)
        frame.BackgroundColor3 = bg
        frame.BackgroundTransparency = 1
        frame.BorderSizePixel = 0
        frame.ClipsDescendants = true
        frame.Parent = closeGui
        local fc = Instance.new("UICorner")
        fc.CornerRadius = UDim.new(0, 14)
        fc.Parent = frame
        local gradient = Instance.new("UIGradient")
        gradient.Color = ColorSequence.new(bg, bg2)
        gradient.Rotation = 90
        gradient.Parent = frame
        local frameStroke = Instance.new("UIStroke")
        frameStroke.Color = accent
        frameStroke.Thickness = 1.4
        frameStroke.Transparency = 1
        frameStroke.Parent = frame
        local frameGlow = Instance.new("UIStroke")
        frameGlow.Color = glowColor
        frameGlow.Thickness = 5
        frameGlow.Transparency = 1
        frameGlow.Parent = frame

        local top = Instance.new("Frame")
        top.Size = UDim2.new(1, 0, 0, 52)
        top.BackgroundColor3 = topbar
        top.BackgroundTransparency = 1
        top.BorderSizePixel = 0
        top.Parent = frame
        local tc = Instance.new("UICorner")
        tc.CornerRadius = UDim.new(0, 14)
        tc.Parent = top

        local dot = Instance.new("Frame")
        dot.Size = UDim2.fromOffset(12, 12)
        dot.AnchorPoint = Vector2.new(0.5, 0.5)
        dot.Position = UDim2.fromOffset(23, 26)
        dot.BackgroundColor3 = accent
        dot.BackgroundTransparency = 1
        dot.BorderSizePixel = 0
        dot.Parent = top
        local dc = Instance.new("UICorner")
        dc.CornerRadius = UDim.new(1, 0)
        dc.Parent = dot
        local dotStroke = Instance.new("UIStroke")
        dotStroke.Color = glowColor
        dotStroke.Thickness = 1
        dotStroke.Transparency = 1
        dotStroke.Parent = dot
        local dotGlow = Instance.new("UIStroke")
        dotGlow.Color = glowColor
        dotGlow.Thickness = 2
        dotGlow.Transparency = 1
        dotGlow.Parent = dot

        local cap = Instance.new("Frame")
        cap.Name = "Cap"
        cap.Size = UDim2.fromOffset(4, 3)
        cap.AnchorPoint = Vector2.new(0.5, 1)
        cap.Position = UDim2.new(0.5, 0, 0, 1)
        cap.BackgroundColor3 = glowColor
        cap.BackgroundTransparency = 1
        cap.BorderSizePixel = 0
        cap.ZIndex = 2
        cap.Parent = dot
        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(1, 0)
        cc.Parent = cap

        local shine = Instance.new("Frame")
        shine.Name = "Shine"
        shine.Size = UDim2.fromOffset(2, 2)
        shine.Position = UDim2.fromOffset(2, 3)
        shine.BackgroundColor3 = textColor
        shine.BackgroundTransparency = 1
        shine.BorderSizePixel = 0
        shine.ZIndex = 2
        shine.Parent = dot
        local sc = Instance.new("UICorner")
        sc.CornerRadius = UDim.new(1, 0)
        sc.Parent = shine

        local title = Instance.new("TextLabel")
        title.Text = titleText
        title.Size = UDim2.new(1, -70, 0, 18)
        title.Position = UDim2.fromOffset(36, 10)
        title.BackgroundTransparency = 1
        title.TextColor3 = textColor
        title.Font = Enum.Font.GothamBold
        title.TextSize = 14
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextTransparency = 1
        title.Parent = top

        local subtitle = Instance.new("TextLabel")
        subtitle.Text = "UNLOADING"
        subtitle.Size = UDim2.new(1, -70, 0, 12)
        subtitle.Position = UDim2.fromOffset(36, 28)
        subtitle.BackgroundTransparency = 1
        subtitle.TextColor3 = faint
        subtitle.Font = Enum.Font.GothamBold
        subtitle.TextSize = 8
        subtitle.TextXAlignment = Enum.TextXAlignment.Left
        subtitle.TextTransparency = 1
        subtitle.Parent = top

        local ribbon = Instance.new("Frame")
        ribbon.Size = UDim2.new(1, -28, 0, 2)
        ribbon.AnchorPoint = Vector2.new(0.5, 1)
        ribbon.Position = UDim2.new(0.5, 0, 1, 0)
        ribbon.BackgroundColor3 = accent
        ribbon.BackgroundTransparency = 1
        ribbon.BorderSizePixel = 0
        ribbon.ZIndex = 3
        ribbon.Parent = top
        local ribbonGradient = Instance.new("UIGradient")
        ribbonGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, accent),
            ColorSequenceKeypoint.new(0.42, glowColor),
            ColorSequenceKeypoint.new(0.72, accent),
            ColorSequenceKeypoint.new(1, T.success or accent),
        })
        ribbonGradient.Parent = ribbon

        local hero = Instance.new("TextLabel")
        hero.Text = "Unloaded. Stay safe."
        hero.Size = UDim2.new(1, -48, 0, 40)
        hero.AnchorPoint = Vector2.new(0.5, 0.5)
        hero.Position = UDim2.new(0.5, 0, 0.5, -14)
        hero.BackgroundTransparency = 1
        hero.TextColor3 = heroColor
        hero.Font = Enum.Font.GothamBold
        hero.TextSize = 24
        hero.TextTransparency = 1
        hero.Parent = frame

        local sub = Instance.new("TextLabel")
        sub.Text = subtitleText
        sub.Size = UDim2.new(1, -48, 0, 20)
        sub.AnchorPoint = Vector2.new(0.5, 0.5)
        sub.Position = UDim2.new(0.5, 0, 0.5, 24)
        sub.BackgroundTransparency = 1
        sub.TextColor3 = dim
        sub.Font = Enum.Font.Gotham
        sub.TextSize = 10
        sub.TextTransparency = 1
        sub.Parent = frame

        local fadeIn = TweenInfo.new(0.25, Enum.EasingStyle.Quart)
        local function start(obj, prop, value)
            TweenService:Create(obj, fadeIn, { [prop] = value }):Play()
        end
        start(frame, "BackgroundTransparency", 0)
        start(frameStroke, "Transparency", 0.25)
        start(frameGlow, "Transparency", 0.9)
        start(top, "BackgroundTransparency", 0)
        start(dot, "BackgroundTransparency", 0)
        start(dotStroke, "Transparency", 0.15)
        start(dotGlow, "Transparency", 0.55)
        start(cap, "BackgroundTransparency", 0)
        start(shine, "BackgroundTransparency", 0.3)
        start(title, "TextTransparency", 0)
        start(subtitle, "TextTransparency", 0)
        start(ribbon, "BackgroundTransparency", 0.15)
        task.wait(0.15)
        local textIn = TweenInfo.new(0.35, Enum.EasingStyle.Quart)
        TweenService:Create(hero, textIn, { TextTransparency = 0 }):Play()
        TweenService:Create(sub, textIn, { TextTransparency = 0 }):Play()
        task.wait(0.8)
        local fadeOut = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        local function stop(obj, prop, value)
            TweenService:Create(obj, fadeOut, { [prop] = value }):Play()
        end
        stop(frame, "BackgroundTransparency", 1)
        stop(frameStroke, "Transparency", 1)
        stop(frameGlow, "Transparency", 1)
        stop(top, "BackgroundTransparency", 1)
        stop(dot, "BackgroundTransparency", 1)
        stop(dotStroke, "Transparency", 1)
        stop(dotGlow, "Transparency", 1)
        stop(cap, "BackgroundTransparency", 1)
        stop(shine, "BackgroundTransparency", 1)
        stop(title, "TextTransparency", 1)
        stop(subtitle, "TextTransparency", 1)
        stop(ribbon, "BackgroundTransparency", 1)
        stop(hero, "TextTransparency", 1)
        stop(sub, "TextTransparency", 1)
        task.wait(0.5)
        closeGui:Destroy()
    end)
end
