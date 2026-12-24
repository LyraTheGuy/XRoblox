-- IndoHangout/views/components/shared.lua
-- View layer: presentational primitives — corners, strokes, gradients, glow,
-- soft drop shadows and tween helpers. Pure helpers; no state or business logic.
-- Ported from LyraHub/views/components/shared.lua (kept API-compatible).

return function(theme)
    -- Accept the full config table (colors nested under .Theme) or a flat
    -- theme table. Kit convention: factory(config, shared).
    if theme.Theme then
        theme = setmetatable({ ComponentDefaults = theme.ComponentDefaults }, { __index = theme.Theme })
    end

    local TweenService = game:GetService("TweenService")

    local shared = {}

    local function defaultRadius()
        return theme.ComponentDefaults and theme.ComponentDefaults.CornerRadius or UDim.new(0, 8)
    end

    -- Rounded corners
    function shared.corner(instance, radius)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = radius or defaultRadius()
        corner.Parent = instance
        return corner
    end

    -- Outlined stroke
    function shared.stroke(instance, color, thickness, transparency)
        local stroke = Instance.new("UIStroke")
        stroke.Color = color or theme.divider
        stroke.Thickness = thickness or 1
        stroke.Transparency = transparency or 0.55
        stroke.Parent = instance
        return stroke
    end

    -- Soft glow: a thick, faint stroke (reads as a subtle bloom on dark UI)
    function shared.glow(instance, color, thickness, transparency)
        local glow = Instance.new("UIStroke")
        glow.Color = color or theme.glow
        glow.Thickness = thickness or 3
        glow.Transparency = transparency or 0.85
        glow.Parent = instance
        return glow
    end

    -- Linear gradient (Rotation 90 = top-to-bottom)
    function shared.gradient(instance, colorA, colorB, rotation)
        local gradient = Instance.new("UIGradient")
        gradient.Color = ColorSequence.new(colorA, colorB)
        gradient.Rotation = rotation or 90
        gradient.Parent = instance
        return gradient
    end

    -- Soft drop shadow: an offset, slightly larger rounded frame placed behind
    -- the element in the same parent. Requires the parent not to clip it.
    function shared.shadow(instance, opts)
        opts = opts or {}
        local extendX = opts.ExtendX or 8
        local extendY = opts.ExtendY or 8
        local pos = instance.Position
        local size = instance.Size
        local shadow = Instance.new("Frame")
        shadow.Name = "Shadow"
        shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        shadow.BackgroundTransparency = opts.Transparency or 0.72
        shadow.BorderSizePixel = 0
        shadow.ZIndex = math.max((instance.ZIndex or 1) - 1, 1)
        shadow.Size = UDim2.new(size.X.Scale, size.X.Offset + extendX, size.Y.Scale, size.Y.Offset + extendY)
        shadow.Position = UDim2.new(
            pos.X.Scale, pos.X.Offset - extendX / 2 + (opts.OffsetX or 0),
            pos.Y.Scale, pos.Y.Offset - extendY / 2 + (opts.OffsetY or 4)
        )
        shared.corner(shadow, (opts.Radius or defaultRadius()) + UDim.new(0, 2))
        shadow.Parent = instance.Parent
        return shadow
    end

    -- Christmas bauble: accent glass with a gold cap and small snow highlight.
    -- Drop-in replacement for the plain logo dot in window chrome.
    function shared.ornament(parent, opts)
        opts = opts or {}
        local size = opts.Size or 11
        local bauble = Instance.new("Frame")
        bauble.Name = opts.Name or "Ornament"
        bauble.Size = UDim2.fromOffset(size, size)
        bauble.AnchorPoint = Vector2.new(0.5, 0.5)
        bauble.Position = opts.Position or UDim2.fromOffset(23, 26)
        bauble.BackgroundColor3 = opts.Color or theme.accent
        bauble.BorderSizePixel = 0
        bauble.ZIndex = opts.ZIndex or ((parent.ZIndex or 1) + 2)
        bauble.Parent = parent
        shared.corner(bauble, UDim.new(1, 0))
        shared.stroke(bauble, opts.RingColor or theme.glow, 1, 0.15)
        shared.glow(bauble, theme.glow, 2, 0.55)

        local cap = Instance.new("Frame")
        cap.Name = "Cap"
        cap.Size = UDim2.fromOffset(math.max(4, math.floor(size * 0.36)), 3)
        cap.AnchorPoint = Vector2.new(0.5, 1)
        cap.Position = UDim2.new(0.5, 0, 0, 1)
        cap.BackgroundColor3 = theme.glow
        cap.BorderSizePixel = 0
        cap.ZIndex = 2
        cap.Parent = bauble
        shared.corner(cap, UDim.new(1, 0))

        local shine = Instance.new("Frame")
        shine.Name = "Shine"
        shine.Size = UDim2.fromOffset(math.max(2, math.floor(size * 0.22)), math.max(2, math.floor(size * 0.22)))
        shine.Position = UDim2.fromOffset(math.max(2, math.floor(size * 0.2)), math.max(2, math.floor(size * 0.24)))
        shine.BackgroundColor3 = theme.text
        shine.BackgroundTransparency = 0.3
        shine.BorderSizePixel = 0
        shine.ZIndex = 2
        shine.Parent = bauble
        shared.corner(shine, UDim.new(1, 0))
        return bauble
    end

    -- Thin festive ribbon: cranberry -> gold -> holly gradient for window trim.
    function shared.festiveBand(parent, opts)
        opts = opts or {}
        local height = opts.Height or 2
        local band = Instance.new("Frame")
        band.Name = opts.Name or "FestiveRibbon"
        band.Size = opts.Size or UDim2.new(1, -28, 0, height)
        band.AnchorPoint = opts.AnchorPoint or Vector2.new(0.5, 1)
        band.Position = opts.Position or UDim2.new(0.5, 0, 1, -1)
        band.BackgroundColor3 = theme.accent
        band.BackgroundTransparency = opts.Transparency or 0.15
        band.BorderSizePixel = 0
        band.ZIndex = opts.ZIndex or ((parent.ZIndex or 1) + 1)
        band.Parent = parent

        local gradient = Instance.new("UIGradient")
        gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, theme.accent),
            ColorSequenceKeypoint.new(0.42, theme.glow),
            ColorSequenceKeypoint.new(0.72, theme.accent),
            ColorSequenceKeypoint.new(1, theme.success),
        })
        gradient.Rotation = 0
        gradient.Parent = band
        return band
    end

    -- One-shot smooth tween
    function shared.tween(instance, goal, time, style, direction)
        local tween = TweenService:Create(
            instance,
            TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
            goal
        )
        tween:Play()
        return tween
    end

    return shared
end
