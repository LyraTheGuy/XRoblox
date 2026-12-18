-- LyraHub/views/components/toast.lua
-- LockedInFishing-style notification toasts: bottom-right card stack with a
-- colored glyph tile, small uppercase title, body text and a left accent bar.
-- API unchanged: toast.show({ Text, Variant, Duration, Size, ScreenGui }).

return function(theme, shared)
    if theme.Theme then
        theme = setmetatable({ ComponentDefaults = theme.ComponentDefaults }, { __index = theme.Theme })
    end

    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer

    local VARIANTS = {
        info    = { icon = "i", color = theme.accent2 or theme.accent, title = "NOTICE" },
        warn    = { icon = "!", color = theme.warn or theme.accent, title = "WARNING" },
        error   = { icon = "×", color = theme.danger, title = "ERROR" },
        success = { icon = "✓", color = theme.success, title = "SUCCESS" },
    }

    local stacks = {}

    local function stackFor(gui, opts)
        local stack = stacks[gui]
        if stack and stack.Parent then
            return stack
        end
        stack = gui:FindFirstChild("LyraToastStack")
        if not stack then
            stack = Instance.new("Frame")
            stack.Name = "LyraToastStack"
            stack.Size = opts.StackSize or UDim2.new(0, 320, 0, 0)
            stack.Position = opts.StackPosition or UDim2.new(1, -16, 1, -16)
            stack.AnchorPoint = opts.StackAnchor or Vector2.new(1, 1)
            stack.BackgroundTransparency = 1
            stack.BorderSizePixel = 0
            stack.AutomaticSize = Enum.AutomaticSize.Y
            stack.ZIndex = 10
            stack.Parent = gui

            local layout = Instance.new("UIListLayout")
            layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
            layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
            layout.Padding = UDim.new(0, 8)
            layout.SortOrder = Enum.SortOrder.LayoutOrder
            layout.Parent = stack
        end
        stacks[gui] = stack
        return stack
    end

    local function ensureGui(opts)
        local gui = opts.ScreenGui
        if gui then
            return gui
        end
        gui = Instance.new("ScreenGui")
        gui.Name = "LyraKitToast"
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 9998
        pcall(function() gui.Parent = game:GetService("CoreGui") end)
        if not gui.Parent then
            gui.Parent = lp:WaitForChild("PlayerGui")
        end
        return gui
    end

    local function show(opts)
        opts = opts or {}
        local variant = VARIANTS[opts.Variant or "warn"] or VARIANTS.warn
        local duration = opts.Duration or 10
        local gui = ensureGui(opts)
        local stack = stackFor(gui, opts)

        local toast = Instance.new("TextButton")
        toast.Name = "Toast"
        -- Layout has a title row plus a two-line body area; clamp custom
        -- heights so short sizes cannot clip the text or glyph tile.
        local toastSize = opts.Size or UDim2.new(1, 0, 0, 62)
        if toastSize.Y.Scale == 0 and toastSize.Y.Offset < 62 then
            toastSize = UDim2.new(toastSize.X.Scale, toastSize.X.Offset, 0, 62)
        end
        toast.Size = toastSize
        toast.BackgroundColor3 = theme.panel2 or Color3.fromRGB(32, 30, 26)
        toast.BackgroundTransparency = 0.04
        toast.AutoButtonColor = false
        toast.BorderSizePixel = 0
        toast.Text = ""
        toast.Active = true
        toast.ZIndex = 11
        toast.Parent = stack
        shared.corner(toast, UDim.new(0, 10))
        local stroke = shared.stroke(toast, variant.color, 1, 0.72)
        local scale = Instance.new("UIScale")
        scale.Scale = 0.96
        scale.Parent = toast

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 3, 1, -16)
        bar.Position = UDim2.new(0, 0, 0.5, 0)
        bar.AnchorPoint = Vector2.new(0, 0.5)
        bar.BackgroundColor3 = variant.color
        bar.BorderSizePixel = 0
        bar.Parent = toast
        shared.corner(bar, UDim.new(1, 0))

        local glyphTile = Instance.new("Frame")
        glyphTile.Size = UDim2.fromOffset(26, 26)
        glyphTile.Position = UDim2.fromOffset(12, 12)
        glyphTile.BackgroundColor3 = variant.color
        glyphTile.BackgroundTransparency = 0.86
        glyphTile.BorderSizePixel = 0
        glyphTile.Parent = toast
        shared.corner(glyphTile, UDim.new(0, 7))
        shared.stroke(glyphTile, variant.color, 1, 0.55)

        local icon = Instance.new("TextLabel")
        icon.Text = variant.icon
        icon.Size = UDim2.new(1, 0, 1, 0)
        icon.BackgroundTransparency = 1
        icon.TextColor3 = variant.color
        icon.Font = Enum.Font.GothamBold
        icon.TextSize = 13
        icon.Parent = glyphTile

        local title = Instance.new("TextLabel")
        title.Text = opts.Title or variant.title
        title.Size = UDim2.new(1, -60, 0, 12)
        title.Position = UDim2.fromOffset(46, 9)
        title.BackgroundTransparency = 1
        title.TextColor3 = variant.color
        title.Font = Enum.Font.GothamBold
        title.TextSize = 9
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Parent = toast

        local text = Instance.new("TextLabel")
        text.Text = opts.Text or ""
        text.Size = UDim2.new(1, -58, 1, -26)
        text.Position = UDim2.fromOffset(46, 21)
        text.BackgroundTransparency = 1
        text.TextColor3 = theme.text or Color3.new(1, 1, 1)
        text.Font = Enum.Font.Gotham
        text.TextSize = opts.TextSize or 11
        text.TextWrapped = true
        text.TextXAlignment = Enum.TextXAlignment.Left
        text.TextYAlignment = Enum.TextYAlignment.Top
        text.Parent = toast

        toast.BackgroundTransparency = 1
        stroke.Transparency = 1
        text.TextTransparency = 1
        title.TextTransparency = 1
        icon.TextTransparency = 1
        bar.BackgroundTransparency = 1
        glyphTile.BackgroundTransparency = 1

        task.spawn(function()
            if not toast.Parent then return end
            shared.tween(scale, { Scale = 1 }, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            shared.tween(toast, { BackgroundTransparency = 0.04 }, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            shared.tween(stroke, { Transparency = 0.72 }, 0.2)
            shared.tween(text, { TextTransparency = 0 }, 0.22)
            shared.tween(title, { TextTransparency = 0 }, 0.22)
            shared.tween(icon, { TextTransparency = 0 }, 0.22)
            shared.tween(bar, { BackgroundTransparency = 0 }, 0.22)
            shared.tween(glyphTile, { BackgroundTransparency = 0.86 }, 0.22)
        end)

        local closed = false
        local function close()
            if closed then
                return
            end
            closed = true
            if not toast.Parent then
                pcall(function() toast:Destroy() end)
                return
            end
            shared.tween(toast, { BackgroundTransparency = 1 }, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            shared.tween(stroke, { Transparency = 1 }, 0.22)
            shared.tween(text, { TextTransparency = 1 }, 0.2)
            shared.tween(title, { TextTransparency = 1 }, 0.2)
            shared.tween(icon, { TextTransparency = 1 }, 0.2)
            shared.tween(bar, { BackgroundTransparency = 1 }, 0.2)
            shared.tween(glyphTile, { BackgroundTransparency = 1 }, 0.2)
            task.delay(0.26, function()
                pcall(function() toast:Destroy() end)
            end)
        end

        toast.MouseButton1Click:Connect(close)
        task.delay(duration, close)

        return { Instance = toast, Close = close }
    end

    return {
        Show = show,
        show = show,
        CloseAll = function(gui)
            local stack = gui and stacks[gui]
            if not stack then
                return
            end
            for _, child in ipairs(stack:GetChildren()) do
                pcall(function() child:Destroy() end)
            end
        end,
    }
end
