-- LockedInFishing/gui.lua
-- View layer. Builds the whole interface from config.lua and returns a view
-- table. No gameplay logic lives here: core.lua binds handlers through
-- view.Controls[*]:OnChanged / :OnClick and pushes state through view.Set*.

return function(config)
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local lp = Players.LocalPlayer

    local theme = config.Theme
    local win = config.Window
    local W, H = win.Size.X, win.Size.Y
    local SIDEBAR_W = win.SidebarWidth
    local TOP_H = win.TopBarHeight
    local CORNER = config.Components.CornerRadius
    local PRESS = config.Components.PressScale
    local DEFAULTS = config.Defaults

    local view = { Controls = {}, Callbacks = {} }
    local controls = view.Controls
    local conns = {}
    local gui -- assigned after widgets are declared

    local function bind(conn)
        table.insert(conns, conn)
        return conn
    end

    ----------------------------------------------------------------------------
    -- Style helpers
    ----------------------------------------------------------------------------
    local function corner(obj, radius)
        local c = Instance.new("UICorner")
        c.CornerRadius = radius or CORNER
        c.Parent = obj
        return c
    end

    local function stroke(obj, color, thickness, transparency)
        local s = Instance.new("UIStroke")
        s.Color = color or theme.divider
        s.Thickness = thickness or 1
        s.Transparency = transparency or 0.5
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.Parent = obj
        return s
    end

    local function glow(obj, color, thickness, transparency)
        local s = Instance.new("UIStroke")
        s.Color = color or theme.glow
        s.Thickness = thickness or 3
        s.Transparency = transparency or 0.85
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.Parent = obj
        return s
    end

    local function tween(obj, goal, time, style, dir)
        local t = TweenService:Create(
            obj,
            TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
            goal
        )
        t:Play()
        return t
    end

    local function newLabel(parent, props)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.BorderSizePixel = 0
        l.Font = props.Font or Enum.Font.GothamMedium
        l.TextSize = props.TextSize or 12
        l.TextColor3 = props.Color or theme.text
        l.Text = props.Text or ""
        l.TextXAlignment = props.XAlign or Enum.TextXAlignment.Left
        l.TextYAlignment = props.YAlign or Enum.TextYAlignment.Center
        l.TextWrapped = props.Wrapped or false
        l.Size = props.Size or UDim2.new(0, 200, 0, 20)
        l.Position = props.Position or UDim2.new(0, 0, 0, 0)
        l.AnchorPoint = props.AnchorPoint or Vector2.new(0, 0)
        l.ZIndex = props.ZIndex or 2
        l.LayoutOrder = props.LayoutOrder or 0
        l.RichText = props.RichText or false
        l.AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.None
        l.Parent = parent
        return l
    end

    local function keyEnum(name, fallback)
        if type(name) == "string" and name ~= "" then
            local ok, k = pcall(function()
                return Enum.KeyCode[name]
            end)
            if ok and k and k ~= Enum.KeyCode.Unknown then
                return k
            end
        end
        return fallback or Enum.KeyCode.Unknown
    end

    ----------------------------------------------------------------------------
    -- Widget: Button
    ----------------------------------------------------------------------------
    local BUTTON_STYLES = {
        primary = { bg = theme.accent, text = Color3.fromRGB(16, 16, 16), hover = theme.accent2 },
        ghost = { bg = theme.panel, text = theme.text, hover = theme.accent },
        soft = { bg = theme.panel, text = theme.dim, hover = theme.panel2 },
        danger = { bg = Color3.fromRGB(64, 28, 34), text = theme.danger, hover = Color3.fromRGB(96, 38, 46) },
    }

    local function makeButton(opts)
        opts = opts or {}
        local style = BUTTON_STYLES[opts.Kind or "ghost"] or BUTTON_STYLES.ghost
        local baseBg = opts.Color or style.bg
        local hoverBg = opts.HoverColor or style.hover

        local button = Instance.new("TextButton")
        button.Name = "Btn"
        button.Size = opts.Size or UDim2.fromOffset(120, 30)
        button.Position = opts.Position or UDim2.new(0, 0, 0, 0)
        button.AnchorPoint = opts.AnchorPoint or Vector2.new(0, 0)
        button.BackgroundColor3 = baseBg
        button.BackgroundTransparency = opts.BackgroundTransparency or 0
        button.Text = opts.Text or "Button"
        button.TextColor3 = opts.TextColor or style.text
        button.Font = opts.Font or Enum.Font.GothamBold
        button.TextSize = opts.TextSize or 12
        button.AutoButtonColor = false
        button.BorderSizePixel = 0
        button.ZIndex = opts.ZIndex or 2
        button.LayoutOrder = opts.LayoutOrder or 0
        button.Parent = opts.Parent
        corner(button, opts.CornerRadius or UDim.new(0, 8))
        stroke(button, opts.StrokeColor or theme.divider, 1, opts.StrokeTransparency or 0.55)

        local scale = Instance.new("UIScale")
        scale.Parent = button

        local listeners = {}
        button.MouseButton1Click:Connect(function()
            for _, fn in ipairs(listeners) do
                pcall(fn)
            end
        end)
        button.MouseEnter:Connect(function()
            tween(button, { BackgroundColor3 = hoverBg }, 0.12)
        end)
        button.MouseLeave:Connect(function()
            tween(button, { BackgroundColor3 = baseBg }, 0.2)
        end)
        button.MouseButton1Down:Connect(function()
            tween(scale, { Scale = PRESS }, 0.06)
        end)
        button.MouseButton1Up:Connect(function()
            tween(scale, { Scale = 1 }, 0.14, Enum.EasingStyle.Back)
        end)

        local api = { Instance = button }
        function api.OnClick(fn)
            table.insert(listeners, fn)
        end
        return api
    end

    ----------------------------------------------------------------------------
    -- Widget: Toggle
    ----------------------------------------------------------------------------
    local function makeToggle(parent, opts)
        opts = opts or {}
        local listeners = {}
        local enabled = opts.Default and true or false
        local knobPad = 2
        local knobSize = 20

        local track = Instance.new("TextButton")
        track.Name = "Toggle"
        track.Size = UDim2.fromOffset(46, 24)
        track.Position = opts.Position or UDim2.new(1, 0, 0.5, 0)
        track.AnchorPoint = opts.AnchorPoint or Vector2.new(1, 0.5)
        track.BackgroundColor3 = theme.panel
        track.AutoButtonColor = false
        track.BorderSizePixel = 0
        track.Text = ""
        track.ZIndex = 2
        track.Parent = parent
        corner(track, UDim.new(1, 0))
        stroke(track, theme.divider, 1, 0.5)
        local trackGlow = glow(track, theme.glow, 2, 0.95)

        local knob = Instance.new("Frame")
        knob.Name = "Knob"
        knob.Size = UDim2.fromOffset(knobSize, knobSize)
        knob.AnchorPoint = Vector2.new(0, 0.5)
        knob.Position = UDim2.new(0, knobPad, 0.5, 0)
        knob.BackgroundColor3 = theme.dim
        knob.BorderSizePixel = 0
        knob.ZIndex = 3
        knob.Parent = track
        corner(knob, UDim.new(1, 0))

        local function notify()
            for _, fn in ipairs(listeners) do
                pcall(fn, enabled)
            end
        end

        local function apply()
            local goalPos = enabled
                and UDim2.new(1, -(knobPad + knobSize), 0.5, 0)
                or UDim2.new(0, knobPad, 0.5, 0)
            tween(track, { BackgroundColor3 = enabled and theme.accent or theme.panel }, 0.16)
            tween(knob, {
                Position = goalPos,
                BackgroundColor3 = enabled and Color3.new(1, 1, 1) or theme.dim,
            }, 0.18)
            tween(trackGlow, { Transparency = enabled and 0.78 or 0.95 }, 0.18)
        end

        track.MouseButton1Click:Connect(function()
            enabled = not enabled
            apply()
            notify()
        end)
        track.MouseEnter:Connect(function()
            tween(track, { BackgroundTransparency = 0.05 }, 0.12)
        end)
        track.MouseLeave:Connect(function()
            tween(track, { BackgroundTransparency = 0 }, 0.18)
        end)

        apply()

        local api = { Instance = track }
        function api.Get()
            return enabled
        end
        function api.Set(value, notifyChange)
            value = value and true or false
            if value == enabled then
                return
            end
            enabled = value
            apply()
            if notifyChange ~= false then
                notify()
            end
        end
        function api.Toggle()
            api.Set(not enabled)
        end
        function api.OnChanged(fn)
            table.insert(listeners, fn)
        end
        return api
    end

    ----------------------------------------------------------------------------
    -- Widget: Slider (range values, snapped to Step, formatted value label)
    ----------------------------------------------------------------------------
    local function makeSlider(parent, opts)
        opts = opts or {}
        local minV = opts.Min or 0
        local maxV = opts.Max or 100
        local step = opts.Step or 1
        local format = opts.Format or function(v)
            return tostring(v) .. (opts.Suffix or "")
        end
        local listeners = {}

        local holder = Instance.new("Frame")
        holder.Name = "SliderHolder"
        holder.Size = UDim2.new(1, 0, 1, 0)
        holder.BackgroundTransparency = 1
        holder.Parent = parent

        local valueLabel = newLabel(holder, {
            Text = "-",
            Size = UDim2.new(0, 54, 0, 16),
            Position = UDim2.new(1, 0, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            Color = theme.accent2,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            XAlign = Enum.TextXAlignment.Right,
        })

        local track = Instance.new("TextButton")
        track.Name = "Track"
        track.Size = UDim2.new(1, -60, 0, 20)
        track.Position = UDim2.new(0, 0, 0.5, 0)
        track.AnchorPoint = Vector2.new(0, 0.5)
        track.BackgroundTransparency = 1
        track.AutoButtonColor = false
        track.Text = ""
        track.BorderSizePixel = 0
        track.ZIndex = 2
        track.Parent = holder

        local bar = Instance.new("Frame")
        bar.Name = "Bar"
        bar.Size = UDim2.new(1, 0, 0, 6)
        bar.Position = UDim2.new(0, 0, 0.5, 0)
        bar.AnchorPoint = Vector2.new(0, 0.5)
        bar.BackgroundColor3 = theme.panel
        bar.BorderSizePixel = 0
        bar.Parent = track
        corner(bar, UDim.new(1, 0))
        stroke(bar, theme.divider, 1, 0.6)

        local fill = Instance.new("Frame")
        fill.Name = "Fill"
        fill.BackgroundColor3 = theme.accent
        fill.BorderSizePixel = 0
        fill.AnchorPoint = Vector2.new(0, 0.5)
        fill.Position = UDim2.new(0, 0, 0.5, 0)
        fill.Size = UDim2.new(0, 0, 1, 0)
        fill.Parent = bar
        corner(fill, UDim.new(1, 0))

        local knob = Instance.new("Frame")
        knob.Name = "Knob"
        knob.Size = UDim2.fromOffset(14, 14)
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.BackgroundColor3 = Color3.new(1, 1, 1)
        knob.BorderSizePixel = 0
        knob.ZIndex = 3
        knob.Parent = track
        corner(knob, UDim.new(1, 0))
        stroke(knob, theme.accent, 1.5, 0.2)

        local function ratioOf(v)
            if maxV == minV then
                return 0
            end
            return (v - minV) / (maxV - minV)
        end

        local function snap(raw)
            local v = minV + raw * (maxV - minV)
            v = math.floor((v - minV) / step + 0.5) * step + minV
            v = math.clamp(v, minV, maxV)
            return math.floor(v * 100000 + 0.5) / 100000
        end

        local value = snap(math.clamp(ratioOf(opts.Default or minV), 0, 1))

        local function apply()
            local r = ratioOf(value)
            fill.Size = UDim2.new(r, 0, 1, 0)
            knob.Position = UDim2.new(r, 0, 0.5, 0)
            valueLabel.Text = format(value)
        end

        local function notify()
            for _, fn in ipairs(listeners) do
                pcall(fn, value)
            end
        end

        local function setFromInput(position)
            local absPos = track.AbsolutePosition
            local absSize = track.AbsoluteSize
            local raw = math.clamp((position.X - absPos.X) / math.max(absSize.X, 1), 0, 1)
            local snapped = snap(raw)
            if snapped == value then
                return
            end
            value = snapped
            apply()
            notify()
        end

        local dragging = false
        local moveConn, endConn
        local function beginDrag(input)
            dragging = true
            setFromInput(input.Position)
            if not moveConn then
                moveConn = UserInputService.InputChanged:Connect(function(i)
                    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                        setFromInput(i.Position)
                    end
                end)
            end
            if not endConn then
                endConn = UserInputService.InputEnded:Connect(function(i)
                    if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                        dragging = false
                        if moveConn then
                            moveConn:Disconnect()
                            moveConn = nil
                        end
                        if endConn then
                            endConn:Disconnect()
                            endConn = nil
                        end
                    end
                end)
            end
        end

        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                beginDrag(input)
            end
        end)

        apply()

        local api = { Instance = track, Knob = knob }
        function api.Get()
            return value
        end
        function api.Set(v, notifyChange)
            local snapped = snap(math.clamp(ratioOf(tonumber(v) or minV), 0, 1))
            local changed = snapped ~= value
            value = snapped
            apply()
            if changed and notifyChange ~= false then
                notify()
            end
        end
        function api.OnChanged(fn)
            table.insert(listeners, fn)
        end
        return api
    end

    ----------------------------------------------------------------------------
    -- Widget: Keybind (click, then press a key; Esc cancels)
    ----------------------------------------------------------------------------
    local capturingCount = 0
    local lastCaptureAt = -10

    local function makeKeybind(parent, opts)
        opts = opts or {}
        local listeners = {}
        local current = opts.Default or Enum.KeyCode.Unknown
        local listening = false
        local captureConn = nil
        local scrim = nil

        local button = Instance.new("TextButton")
        button.Name = "Keybind"
        button.Size = opts.Size or UDim2.new(0, 110, 0, 28)
        button.Position = opts.Position or UDim2.new(1, 0, 0.5, 0)
        button.AnchorPoint = opts.AnchorPoint or Vector2.new(1, 0.5)
        button.BackgroundColor3 = theme.panel
        button.TextColor3 = theme.text
        button.Font = Enum.Font.GothamBold
        button.TextSize = 11
        button.Text = current.Name
        button.AutoButtonColor = false
        button.BorderSizePixel = 0
        button.ZIndex = 2
        button.Parent = parent
        corner(button, UDim.new(0, 8))
        local buttonStroke = stroke(button, theme.divider, 1, 0.55)

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 12)
        pad.PaddingRight = UDim.new(0, 18)
        pad.Parent = button

        local recDot = Instance.new("Frame")
        recDot.Name = "RecDot"
        recDot.Size = UDim2.fromOffset(6, 6)
        recDot.AnchorPoint = Vector2.new(1, 0.5)
        recDot.Position = UDim2.new(1, -8, 0.5, 0)
        recDot.BackgroundColor3 = theme.danger
        recDot.BorderSizePixel = 0
        recDot.Visible = false
        recDot.ZIndex = 3
        recDot.Parent = button
        corner(recDot, UDim.new(1, 0))

        local function keyLabel(key)
            if key and key ~= Enum.KeyCode.Unknown then
                return key.Name
            end
            return "None"
        end

        local function refresh()
            button.Text = listening and "Press a key…" or keyLabel(current)
        end

        local function notify()
            for _, fn in ipairs(listeners) do
                pcall(fn, current)
            end
        end

        local stopListening

        local function hideScrim()
            if scrim then
                scrim:Destroy()
                scrim = nil
            end
        end

        local function showScrim()
            if scrim or not gui then
                return
            end
            scrim = Instance.new("TextButton")
            scrim.Name = "KeybindScrim"
            scrim.Size = UDim2.new(1, 0, 1, 0)
            scrim.BackgroundTransparency = 1
            scrim.Text = ""
            scrim.AutoButtonColor = false
            scrim.BorderSizePixel = 0
            scrim.ZIndex = 900
            scrim.Parent = gui
            bind(scrim.MouseButton1Click:Connect(function()
                if stopListening then
                    stopListening()
                end
            end))
        end

        stopListening = function()
            if not listening then
                return
            end
            listening = false
            capturingCount = math.max(capturingCount - 1, 0)
            refresh()
            recDot.Visible = false
            hideScrim()
            tween(button, { BackgroundColor3 = theme.panel }, 0.15)
            tween(buttonStroke, { Transparency = 0.55, Color = theme.divider }, 0.15)
            if captureConn then
                captureConn:Disconnect()
                captureConn = nil
            end
        end

        local function startListening()
            if listening then
                return
            end
            listening = true
            capturingCount = capturingCount + 1
            refresh()
            recDot.Visible = true
            showScrim()
            tween(button, { BackgroundColor3 = theme.panel2 }, 0.15)
            tween(buttonStroke, { Transparency = 0.2, Color = theme.accent }, 0.15)
            captureConn = bind(UserInputService.InputBegan:Connect(function(input)
                if not listening then
                    return
                end
                if input.UserInputType ~= Enum.UserInputType.Keyboard then
                    return
                end
                local key = input.KeyCode
                if key == Enum.KeyCode.Unknown then
                    return
                end
                if key == Enum.KeyCode.Escape then
                    stopListening()
                    return
                end
                if key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete then
                    current = Enum.KeyCode.Unknown
                    lastCaptureAt = os.clock()
                    stopListening()
                    refresh()
                    notify()
                    return
                end
                current = key
                lastCaptureAt = os.clock()
                stopListening()
                refresh()
                notify()
            end))
        end

        button.MouseButton1Click:Connect(function()
            if listening then
                stopListening()
            else
                startListening()
            end
        end)
        button.MouseButton2Click:Connect(function()
            if listening then
                return
            end
            if current ~= Enum.KeyCode.Unknown then
                current = Enum.KeyCode.Unknown
                refresh()
                notify()
            end
        end)
        button.MouseEnter:Connect(function()
            if not listening then
                tween(button, { BackgroundColor3 = theme.panel2 }, 0.12)
            end
        end)
        button.MouseLeave:Connect(function()
            if not listening then
                tween(button, { BackgroundColor3 = theme.panel }, 0.2)
            end
        end)

        refresh()

        local api = { Instance = button }
        function api.Get()
            return current
        end
        function api.Set(key, notifyChange)
            if type(key) == "string" then
                key = keyEnum(key, current)
            end
            if key == current then
                return
            end
            current = key
            if not listening then
                refresh()
            end
            if notifyChange ~= false then
                notify()
            end
        end
        function api.Cancel()
            stopListening()
        end
        function api.Clear()
            stopListening()
            if current ~= Enum.KeyCode.Unknown then
                current = Enum.KeyCode.Unknown
                refresh()
                notify()
            end
        end
        function api.OnChanged(fn)
            table.insert(listeners, fn)
        end
        return api
    end

    ----------------------------------------------------------------------------
    -- Widget: Text input
    ----------------------------------------------------------------------------
    local function makeInput(parent, opts)
        opts = opts or {}
        local listeners = {}

        local box = Instance.new("TextBox")
        box.Name = "Input"
        box.Size = opts.Size or UDim2.new(1, 0, 0, 30)
        box.Position = opts.Position or UDim2.new(1, 0, 0.5, 0)
        box.AnchorPoint = opts.AnchorPoint or Vector2.new(1, 0.5)
        box.BackgroundColor3 = theme.panel
        box.Text = opts.Default or ""
        box.PlaceholderText = opts.Placeholder or ""
        box.PlaceholderColor3 = theme.faint
        box.TextColor3 = theme.text
        box.Font = Enum.Font.Gotham
        box.TextSize = 11
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.ClearTextOnFocus = false
        box.BorderSizePixel = 0
        box.ZIndex = 2
        box.Parent = parent
        corner(box, UDim.new(0, 8))
        local boxStroke = stroke(box, theme.divider, 1, 0.55)
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 10)
        pad.Parent = box

        local function notify()
            for _, fn in ipairs(listeners) do
                pcall(fn, box.Text)
            end
        end

        box.Focused:Connect(function()
            tween(boxStroke, { Color = theme.accent, Transparency = 0.15 }, 0.12)
        end)
        box.FocusLost:Connect(function()
            tween(boxStroke, { Color = theme.divider, Transparency = 0.55 }, 0.15)
            notify()
        end)

        local api = { Instance = box }
        function api.GetText()
            return box.Text
        end
        function api.SetText(text, notifyChange)
            box.Text = tostring(text or "")
            if notifyChange ~= false then
                notify()
            end
        end
        function api.OnChanged(fn)
            table.insert(listeners, fn)
        end
        return api
    end

    ----------------------------------------------------------------------------
    -- Widget: Dropdown (fixed item height 28, opens upward near the viewport edge)
    ----------------------------------------------------------------------------
    local DROPDOWN_ITEM_H = 28

    local function makeDropdown(parent, opts)
        opts = opts or {}
        local listeners = {}
        local items = opts.Items or {}
        local selected = opts.Default or items[1]
        local viewport = opts.Viewport
        local open = false

        local frame = Instance.new("Frame")
        frame.Name = "Dropdown"
        frame.Size = opts.Size or UDim2.new(1, 0, 0, 30)
        frame.Position = opts.Position or UDim2.new(1, 0, 0.5, 0)
        frame.AnchorPoint = opts.AnchorPoint or Vector2.new(1, 0.5)
        frame.BackgroundTransparency = 1
        frame.BorderSizePixel = 0
        frame.ZIndex = 20
        frame.Parent = parent

        local header = Instance.new("TextButton")
        header.Name = "Header"
        header.Size = UDim2.new(1, 0, 1, 0)
        header.BackgroundColor3 = theme.panel
        header.Text = tostring(selected or "")
        header.TextColor3 = theme.text
        header.Font = Enum.Font.GothamMedium
        header.TextSize = 11
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.AutoButtonColor = false
        header.BorderSizePixel = 0
        header.ZIndex = 20
        header.Parent = frame
        corner(header, UDim.new(0, 8))
        stroke(header, theme.divider, 1, 0.55)
        local headerPad = Instance.new("UIPadding")
        headerPad.PaddingLeft = UDim.new(0, 10)
        headerPad.PaddingRight = UDim.new(0, 26)
        headerPad.Parent = header

        local chevron = newLabel(header, {
            Text = "▾",
            Size = UDim2.fromOffset(20, 20),
            Position = UDim2.new(1, -24, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            Color = theme.dim,
            Font = Enum.Font.Gotham,
            TextSize = 13,
            XAlign = Enum.TextXAlignment.Center,
            ZIndex = 21,
        })

        local list = Instance.new("Frame")
        list.Name = "List"
        list.Size = UDim2.new(1, 0, 0, 0)
        list.Position = UDim2.new(0, 0, 1, 6)
        list.BackgroundColor3 = theme.panel
        list.BackgroundTransparency = 0.04
        list.BorderSizePixel = 0
        list.ClipsDescendants = true
        list.Visible = false
        list.ZIndex = 25
        list.Parent = frame
        corner(list, UDim.new(0, 8))
        stroke(list, theme.divider, 1, 0.4)

        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 2)
        listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = list

        local itemButtons = {}

        local function refresh()
            for item, row in pairs(itemButtons) do
                local isSelected = item == selected
                row.BackgroundColor3 = isSelected and theme.accent or theme.panel2
                row.BackgroundTransparency = isSelected and 0.55 or 0.5
                row.TextColor3 = isSelected and Color3.new(1, 1, 1) or theme.dim
            end
            if selected ~= nil then
                header.Text = tostring(selected)
            end
        end

        local function notify()
            for _, fn in ipairs(listeners) do
                pcall(fn, selected)
            end
        end

        local function listHeight()
            if #items == 0 then
                return 8
            end
            return #items * DROPDOWN_ITEM_H + (#items - 1) * 2 + 8
        end

        local close

        local function rebuild()
            for _, row in pairs(itemButtons) do
                row:Destroy()
            end
            itemButtons = {}
            for i, item in ipairs(items) do
                local row = Instance.new("TextButton")
                row.Name = "Item"
                row.Size = UDim2.new(1, -8, 0, DROPDOWN_ITEM_H)
                row.BackgroundColor3 = theme.panel2
                row.BackgroundTransparency = 0.5
                row.Text = tostring(item)
                row.TextColor3 = theme.dim
                row.Font = Enum.Font.Gotham
                row.TextSize = 11
                row.TextXAlignment = Enum.TextXAlignment.Left
                row.AutoButtonColor = false
                row.BorderSizePixel = 0
                row.LayoutOrder = i
                row.ZIndex = 26
                row.Parent = list
                corner(row, UDim.new(0, 6))
                local rowPad = Instance.new("UIPadding")
                rowPad.PaddingLeft = UDim.new(0, 10)
                rowPad.Parent = row

                row.MouseEnter:Connect(function()
                    tween(row, { BackgroundTransparency = 0.15, TextColor3 = theme.text }, 0.1)
                end)
                row.MouseLeave:Connect(function()
                    local isSelected = item == selected
                    tween(row, {
                        BackgroundTransparency = isSelected and 0.55 or 0.5,
                        TextColor3 = isSelected and Color3.new(1, 1, 1) or theme.dim,
                    }, 0.15)
                end)
                row.MouseButton1Click:Connect(function()
                    selected = item
                    refresh()
                    if close then
                        close()
                    end
                    notify()
                end)
                itemButtons[item] = row
            end
            refresh()
        end

        local function openList()
            if open then
                return
            end
            open = true
            local total = listHeight()
            list.Visible = true
            local openUp = false
            if viewport then
                local bottomLimit = viewport.AbsolutePosition.Y + viewport.AbsoluteSize.Y
                if header.AbsolutePosition.Y + header.AbsoluteSize.Y + 6 + total > bottomLimit then
                    openUp = true
                end
            end
            list.Position = openUp and UDim2.new(0, 0, 0, -(total + 6)) or UDim2.new(0, 0, 1, 6)
            list.Size = UDim2.new(1, 0, 0, 0)
            tween(list, { Size = UDim2.new(1, 0, 0, total) }, 0.16)
            tween(chevron, { Rotation = 180 }, 0.16)
        end

        close = function()
            if not open then
                return
            end
            open = false
            tween(list, { Size = UDim2.new(1, 0, 0, 0) }, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            tween(chevron, { Rotation = 0 }, 0.12)
            task.delay(0.13, function()
                if not open and list.Parent then
                    list.Visible = false
                end
            end)
        end

        header.MouseButton1Click:Connect(function()
            if open then
                close()
            else
                openList()
            end
        end)
        header.MouseEnter:Connect(function()
            tween(header, { BackgroundColor3 = theme.panel2 }, 0.12)
        end)
        header.MouseLeave:Connect(function()
            tween(header, { BackgroundColor3 = theme.panel }, 0.2)
        end)

        rebuild()

        local api = { Instance = frame, Header = header }
        function api.GetSelected()
            return selected
        end
        function api.SetSelected(item, notifyChange)
            selected = item
            refresh()
            if notifyChange ~= false then
                notify()
            end
        end
        function api.SetItems(newItems, preferred)
            items = newItems or {}
            if preferred ~= nil then
                selected = preferred
            elseif not table.find(items, selected) then
                selected = items[1]
            end
            rebuild()
            if open then
                local total = listHeight()
                list.Size = UDim2.new(1, 0, 0, total)
            end
        end
        function api.Close()
            if close then
                close()
            end
        end
        function api.OnSelected(fn)
            table.insert(listeners, fn)
        end
        return api
    end

    ----------------------------------------------------------------------------
    -- ScreenGui + window chrome
    ----------------------------------------------------------------------------
    gui = Instance.new("ScreenGui")
    gui.Name = "LockedInFishing_UI"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 100
    pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not gui.Parent then
        gui.Parent = lp:WaitForChild("PlayerGui")
    end

    local canvas = Instance.new("Frame")
    canvas.Name = "Canvas"
    canvas.Size = UDim2.fromOffset(W, H)
    canvas.AnchorPoint = Vector2.new(0.5, 0.5)
    canvas.Position = UDim2.new(0.5, 0, 0.5, 0)
    canvas.BackgroundTransparency = 1
    canvas.ClipsDescendants = false
    canvas.Parent = gui

    local shadow = Instance.new("Frame")
    shadow.Name = "Shadow"
    shadow.Size = UDim2.fromOffset(W + 10, H + 10)
    shadow.AnchorPoint = Vector2.new(0.5, 0.5)
    shadow.Position = UDim2.new(0.5, 0, 0.5, 5)
    shadow.BackgroundColor3 = Color3.new(0, 0, 0)
    shadow.BackgroundTransparency = 0.65
    shadow.BorderSizePixel = 0
    shadow.ZIndex = 1
    shadow.Parent = canvas
    corner(shadow, UDim.new(0, 16))

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.fromOffset(W, H)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.BackgroundColor3 = theme.bg
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.ZIndex = 2
    main.Parent = canvas
    corner(main, UDim.new(0, 14))
    stroke(main, theme.divider, 1, 0.45)
    glow(main, theme.glow, 4, 0.92)
    local bgGradient = Instance.new("UIGradient")
    bgGradient.Color = ColorSequence.new(theme.bg, theme.bg2)
    bgGradient.Rotation = 90
    bgGradient.Parent = main

    -- Top bar -----------------------------------------------------------------
    local topbar = Instance.new("Frame")
    topbar.Name = "TopBar"
    topbar.Size = UDim2.new(1, 0, 0, TOP_H)
    topbar.BackgroundTransparency = 1
    topbar.ZIndex = 3
    topbar.Parent = main

    local logo = Instance.new("Frame")
    logo.Name = "Logo"
    logo.Size = UDim2.fromOffset(10, 10)
    logo.Position = UDim2.fromOffset(20, TOP_H / 2 - 5)
    logo.BackgroundColor3 = theme.accent
    logo.BorderSizePixel = 0
    logo.ZIndex = 4
    logo.Parent = topbar
    corner(logo, UDim.new(1, 0))
    glow(logo, theme.glow, 2, 0.5)

    newLabel(topbar, {
        Text = win.Title,
        Size = UDim2.fromOffset(300, 20),
        Position = UDim2.fromOffset(40, 10),
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        Color = theme.text,
        ZIndex = 4,
    })
    newLabel(topbar, {
        Text = string.upper(win.Subtitle),
        Size = UDim2.fromOffset(320, 12),
        Position = UDim2.fromOffset(40, 30),
        Font = Enum.Font.GothamBold,
        TextSize = 8,
        Color = theme.faint,
        ZIndex = 4,
    })

    local dragHit = Instance.new("TextButton")
    dragHit.Name = "DragHit"
    dragHit.Size = UDim2.new(1, 0, 0, TOP_H)
    dragHit.BackgroundTransparency = 1
    dragHit.Text = ""
    dragHit.AutoButtonColor = false
    dragHit.BorderSizePixel = 0
    dragHit.ZIndex = 5
    dragHit.Parent = main

    local minBtn = makeButton({
        Parent = main,
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.fromOffset(W - 76, 12),
        Text = "—",
        Kind = "soft",
        CornerRadius = UDim.new(0, 8),
        TextSize = 12,
        ZIndex = 6,
    })
    local closeBtn = makeButton({
        Parent = main,
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.fromOffset(W - 40, 12),
        Text = "✕",
        Kind = "danger",
        CornerRadius = UDim.new(0, 8),
        TextSize = 12,
        ZIndex = 6,
    })

    local divider = Instance.new("Frame")
    divider.Name = "Divider"
    divider.Size = UDim2.new(1, 0, 0, 1)
    divider.Position = UDim2.fromOffset(0, TOP_H)
    divider.BackgroundColor3 = theme.divider
    divider.BorderSizePixel = 0
    divider.ZIndex = 3
    divider.Parent = main

    -- Drag handling -----------------------------------------------------------
    local dragConn, dragEndConn
    dragHit.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local startPos = canvas.Position
        local startMouse = input.Position
        if dragConn then
            dragConn:Disconnect()
            dragConn = nil
        end
        if dragEndConn then
            dragEndConn:Disconnect()
            dragEndConn = nil
        end
        dragConn = UserInputService.InputChanged:Connect(function(i)
            if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local delta = i.Position - startMouse
            canvas.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end)
        dragEndConn = UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                if dragConn then
                    dragConn:Disconnect()
                    dragConn = nil
                end
                if dragEndConn then
                    dragEndConn:Disconnect()
                    dragEndConn = nil
                end
            end
        end)
    end)

    ----------------------------------------------------------------------------
    -- Sidebar: tabs + live status chip + unload
    ----------------------------------------------------------------------------
    local tabNames = { "Dashboard", "Fishing", "Visuals", "Zones", "ESP & TP", "Teleport" }
    local tabs = {}
    local pages = {}

    local sidebar = Instance.new("Frame")
    sidebar.Name = "Sidebar"
    sidebar.Size = UDim2.fromOffset(SIDEBAR_W, H - TOP_H - 1)
    sidebar.Position = UDim2.fromOffset(0, TOP_H + 1)
    sidebar.BackgroundColor3 = theme.sidebar
    sidebar.BorderSizePixel = 0
    sidebar.ZIndex = 3
    sidebar.Parent = main
    corner(sidebar, UDim.new(0, 12))
    stroke(sidebar, theme.divider, 1, 0.45)

    local function makeTabButton(name, index)
        local btn = Instance.new("TextButton")
        btn.Name = "Tab_" .. name
        btn.Size = UDim2.new(1, -24, 0, 34)
        btn.Position = UDim2.fromOffset(12, 14 + (index - 1) * 38)
        btn.BackgroundColor3 = theme.accent
        btn.BackgroundTransparency = 1
        btn.Text = name
        btn.TextColor3 = theme.dim
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.ZIndex = 4
        btn.Parent = sidebar
        corner(btn, UDim.new(0, 8))
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 16)
        pad.Parent = btn

        local indicator = Instance.new("Frame")
        indicator.Name = "Indicator"
        indicator.Size = UDim2.fromOffset(3, 16)
        indicator.Position = UDim2.new(0, 6, 0.5, -8)
        indicator.BackgroundColor3 = theme.accent
        indicator.BackgroundTransparency = 1
        indicator.BorderSizePixel = 0
        indicator.ZIndex = 5
        indicator.Parent = btn
        corner(indicator, UDim.new(1, 0))

        local entry = { Button = btn, Indicator = indicator, Active = false }
        tabs[name] = entry

        btn.MouseEnter:Connect(function()
            if not entry.Active then
                tween(btn, { TextColor3 = theme.text, BackgroundTransparency = 0.92 }, 0.12)
            end
        end)
        btn.MouseLeave:Connect(function()
            if not entry.Active then
                tween(btn, { TextColor3 = theme.dim, BackgroundTransparency = 1 }, 0.18)
            end
        end)
        btn.MouseButton1Click:Connect(function()
            view.SetActiveTab(name)
        end)
        return btn
    end

    for i, name in ipairs(tabNames) do
        makeTabButton(name, i)
    end

    local chip = Instance.new("Frame")
    chip.Name = "StatusChip"
    chip.Size = UDim2.fromOffset(SIDEBAR_W - 24, 26)
    chip.Position = UDim2.new(0, 12, 1, -82)
    chip.BackgroundColor3 = theme.panel2
    chip.BackgroundTransparency = 0.35
    chip.BorderSizePixel = 0
    chip.ZIndex = 4
    chip.Parent = sidebar
    corner(chip, UDim.new(1, 0))
    stroke(chip, theme.divider, 1, 0.6)

    local sidebarDot = Instance.new("Frame")
    sidebarDot.Name = "StatusDot"
    sidebarDot.Size = UDim2.fromOffset(6, 6)
    sidebarDot.Position = UDim2.fromOffset(10, 10)
    sidebarDot.BackgroundColor3 = theme.faint
    sidebarDot.BorderSizePixel = 0
    sidebarDot.ZIndex = 5
    sidebarDot.Parent = chip
    corner(sidebarDot, UDim.new(1, 0))

    local sidebarStatusLabel = newLabel(chip, {
        Text = "IDLE",
        Size = UDim2.new(1, -26, 1, 0),
        Position = UDim2.fromOffset(22, 0),
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        Color = theme.dim,
        ZIndex = 5,
    })

    local sidebarUnload = makeButton({
        Parent = sidebar,
        Size = UDim2.new(1, -24, 0, 30),
        Position = UDim2.new(0, 12, 1, -48),
        Text = "Unload Script",
        Kind = "danger",
        TextSize = 11,
        ZIndex = 4,
    })
    controls.Unload = sidebarUnload
    sidebarUnload.OnClick(function()
        if view.Callbacks.Unload then
            view.Callbacks.Unload()
        else
            view.Destroy()
        end
    end)

    closeBtn.OnClick(function()
        if view.Callbacks.Unload then
            view.Callbacks.Unload()
        else
            view.Destroy()
        end
    end)
    minBtn.OnClick(function()
        view.SetMinimized(true)
    end)

    ----------------------------------------------------------------------------
    -- Pages + layout helpers
    ----------------------------------------------------------------------------
    local pageRoot = Instance.new("Frame")
    pageRoot.Name = "Pages"
    pageRoot.Position = UDim2.fromOffset(SIDEBAR_W + 12, TOP_H + 12)
    pageRoot.Size = UDim2.new(1, -(SIDEBAR_W + 24), 1, -(TOP_H + 24))
    pageRoot.BackgroundTransparency = 1
    pageRoot.ZIndex = 1
    pageRoot.Parent = main

    local function buildPage(name)
        local page = Instance.new("Frame")
        page.Name = name .. "Page"
        page.Size = UDim2.new(1, 0, 1, 0)
        page.BackgroundTransparency = 1
        page.Visible = false
        page.Parent = pageRoot

        local scroll = Instance.new("ScrollingFrame")
        scroll.Name = "Scroll"
        scroll.Size = UDim2.new(1, 0, 1, 0)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.ScrollBarImageColor3 = theme.divider
        scroll.ScrollBarImageTransparency = 0.2
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.ScrollingDirection = Enum.ScrollingDirection.Y
        scroll.ElasticBehavior = Enum.ElasticBehavior.Never
        scroll.Parent = page

        local content = Instance.new("Frame")
        content.Name = "Content"
        content.Size = UDim2.new(1, -12, 0, 0)
        content.Position = UDim2.fromOffset(0, 4)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.BackgroundTransparency = 1
        content.Parent = scroll
        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 10)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = content

        pages[name] = { Page = page, Content = content, Scroll = scroll }
        return content, scroll
    end

    local cardOrder = setmetatable({}, { __mode = "k" })

    local function makeCard(parent, title, subtitle)
        local card = Instance.new("Frame")
        card.Name = "Card_" .. tostring(title):gsub("%s+", "")
        card.Size = UDim2.new(1, 0, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.BackgroundColor3 = theme.panel2
        card.BackgroundTransparency = 0.25
        card.BorderSizePixel = 0
        cardOrder[parent] = (cardOrder[parent] or 0) + 1
        card.LayoutOrder = cardOrder[parent]
        card.Parent = parent
        corner(card, UDim.new(0, 10))
        stroke(card, theme.divider, 1, 0.45)

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 14)
        pad.PaddingRight = UDim.new(0, 14)
        pad.PaddingTop = UDim.new(0, 12)
        pad.PaddingBottom = UDim.new(0, 12)
        pad.Parent = card

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 8)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = card

        local order = 0
        local function add(child)
            order = order + 1
            child.LayoutOrder = order
            child.Parent = card
            return child
        end

        if title then
            add(newLabel(card, {
                Text = title,
                Size = UDim2.new(1, 0, 0, 18),
                Font = Enum.Font.GothamBold,
                TextSize = 13,
                Color = theme.text,
            }))
        end
        if subtitle then
            add(newLabel(card, {
                Text = subtitle,
                Size = UDim2.new(1, 0, 0, 14),
                Font = Enum.Font.Gotham,
                TextSize = 10,
                Color = theme.faint,
            }))
        end
        return card, add
    end

    local ROW_H = 40
    local HINT_ROW_H = 46

    local function addControlRow(add, title, hint, controlWidth)
        local h = hint and HINT_ROW_H or ROW_H
        local row = Instance.new("Frame")
        row.Name = "Row_" .. tostring(title):gsub("%s+", "")
        row.Size = UDim2.new(1, 0, 0, h)
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        add(row)

        newLabel(row, {
            Text = title,
            Size = UDim2.new(1, -(controlWidth + 14), 0, hint and 16 or h),
            Position = UDim2.fromOffset(0, 0),
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            Color = theme.text,
            YAlign = hint and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        })
        if hint then
            newLabel(row, {
                Text = hint,
                Size = UDim2.new(1, -(controlWidth + 14), 0, 16),
                Position = UDim2.fromOffset(0, 20),
                Font = Enum.Font.Gotham,
                TextSize = 10,
                Color = theme.faint,
            })
        end

        local holder = Instance.new("Frame")
        holder.Name = "Holder"
        holder.Size = UDim2.new(0, controlWidth, 1, 0)
        holder.Position = UDim2.new(1, 0, 0, 0)
        holder.AnchorPoint = Vector2.new(1, 0)
        holder.BackgroundTransparency = 1
        holder.BorderSizePixel = 0
        holder.ZIndex = 2
        holder.Parent = row
        return holder
    end

    local function addToggleRow(add, title, hint, key, default)
        local holder = addControlRow(add, title, hint, 54)
        local t = makeToggle(holder, {
            Default = default,
            Position = UDim2.new(1, 0, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
        })
        controls[key] = t
        return t
    end

    local function addSliderRow(add, title, hint, key, opts)
        local holder = addControlRow(add, title, hint, 204)
        local s = makeSlider(holder, opts)
        controls[key] = s
        return s
    end

    local function addKeybindRow(add, title, hint, key, defaultEnum)
        local holder = addControlRow(add, title, hint, 116)
        local k = makeKeybind(holder, {
            Default = defaultEnum,
            Size = UDim2.new(0, 110, 0, 28),
            Position = UDim2.new(1, 0, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
        })
        controls[key] = k
        return k
    end

    local function addButtonRow(add, title, hint, key, spec, width)
        local bw = width or 130
        local holder = addControlRow(add, title, hint, bw)
        local b = makeButton({
            Parent = holder,
            Size = UDim2.new(1, 0, 0, 30),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Text = spec.Text,
            Kind = spec.Kind or "ghost",
            TextSize = 11,
        })
        controls[key] = b
        return b
    end

    local function addButtonStrip(add, specs)
        local row = Instance.new("Frame")
        row.Name = "ButtonStrip"
        row.Size = UDim2.new(1, 0, 0, 32)
        row.BackgroundTransparency = 1
        add(row)
        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, 8)
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = row
        local n = #specs
        for i, spec in ipairs(specs) do
            local b = makeButton({
                Parent = row,
                Size = UDim2.new(1 / n, -(8 * (n - 1)) / n, 0, 30),
                Text = spec.Text,
                Kind = spec.Kind or "ghost",
                TextSize = 11,
                LayoutOrder = i,
            })
            controls[spec.Key] = b
        end
    end

    local function addInputRow(add, title, hint, key, opts)
        opts = opts or {}
        local holder = addControlRow(add, title, hint, 190)
        local input = makeInput(holder, {
            Placeholder = opts.Placeholder or "",
            Default = opts.Default or "",
            Size = UDim2.new(1, 0, 0, 30),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
        })
        controls[key] = input
        return input
    end

    local function addDropdownRow(add, title, hint, key, opts)
        opts = opts or {}
        local holder = addControlRow(add, title, hint, 168)
        local d = makeDropdown(holder, {
            Items = opts.Items,
            Default = opts.Default,
            Viewport = opts.Viewport,
            Size = UDim2.new(1, 0, 0, 30),
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
        })
        controls[key] = d
        return d
    end

    local function addNote(card, add, text, height)
        local lbl = newLabel(card, {
            Text = text,
            Size = UDim2.new(1, 0, 0, height or 32),
            Font = Enum.Font.Gotham,
            TextSize = 10,
            Color = theme.dim,
            Wrapped = true,
            YAlign = Enum.TextYAlignment.Top,
        })
        add(lbl)
        return lbl
    end

    local function addSubHeader(card, add, text, color)
        local lbl = newLabel(card, {
            Text = text,
            Size = UDim2.new(1, 0, 0, 14),
            Font = Enum.Font.GothamBold,
            TextSize = 9,
            Color = color or theme.accent,
        })
        add(lbl)
        return lbl
    end

    ----------------------------------------------------------------------------
    -- Page: Dashboard
    ----------------------------------------------------------------------------
    local dash, dashScroll = buildPage("Dashboard")
    do
        local card, add = makeCard(dash, "Session Overview", "Live fishing phase and counters for this session")

        local tilesRow = Instance.new("Frame")
        tilesRow.Name = "Tiles"
        tilesRow.Size = UDim2.new(1, 0, 0, 62)
        tilesRow.BackgroundTransparency = 1
        add(tilesRow)
        local tilesLayout = Instance.new("UIListLayout")
        tilesLayout.FillDirection = Enum.FillDirection.Horizontal
        tilesLayout.Padding = UDim.new(0, 8)
        tilesLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        tilesLayout.SortOrder = Enum.SortOrder.LayoutOrder
        tilesLayout.Parent = tilesRow

        local statValues = {}
        local function makeTile(caption, key, order, valueSize)
            local tile = Instance.new("Frame")
            tile.Name = "Tile_" .. key
            tile.Size = UDim2.new(0.25, -6, 0, 62)
            tile.LayoutOrder = order
            tile.BackgroundColor3 = theme.panel
            tile.BackgroundTransparency = 0.15
            tile.BorderSizePixel = 0
            tile.Parent = tilesRow
            corner(tile, UDim.new(0, 8))
            stroke(tile, theme.divider, 1, 0.6)
            newLabel(tile, {
                Text = string.upper(caption),
                Size = UDim2.new(1, 0, 0, 12),
                Position = UDim2.fromOffset(0, 9),
                Font = Enum.Font.GothamBold,
                TextSize = 8,
                Color = theme.faint,
                XAlign = Enum.TextXAlignment.Center,
            })
            statValues[key] = newLabel(tile, {
                Text = "-",
                Size = UDim2.new(1, -8, 0, 24),
                Position = UDim2.fromOffset(4, 27),
                Font = Enum.Font.GothamBold,
                TextSize = valueSize or 17,
                Color = theme.text,
                XAlign = Enum.TextXAlignment.Center,
            })
            return tile
        end
        makeTile("Phase", "Phase", 1, 13)
        makeTile("Hooks", "Hooks", 2, 17)
        makeTile("Casts", "Casts", 3, 17)
        makeTile("Uptime", "Uptime", 4, 15)

        local phaseDetail = newLabel(card, {
            Text = "Standing by — waiting for the fishing system.",
            Size = UDim2.new(1, 0, 0, 16),
            Font = Enum.Font.Gotham,
            TextSize = 10,
            Color = theme.dim,
        })
        add(phaseDetail)

        local PHASE_TONES = {
            idle = theme.faint,
            active = theme.accent,
            fight = theme.accent2,
            bite = theme.logOk,
            unknown = theme.dim,
        }

        function view.SetStat(key, value)
            local lbl = statValues[key]
            if lbl then
                lbl.Text = tostring(value)
            end
        end

        function view.SetPhase(label, detail, tone)
            local text = tostring(label or "Unknown")
            local color = PHASE_TONES[tone or "unknown"] or theme.dim
            local lbl = statValues.Phase
            if lbl then
                lbl.Text = text
                lbl.TextColor3 = color
            end
            if phaseDetail and detail then
                phaseDetail.Text = detail
            end
            sidebarStatusLabel.Text = string.upper(text)
            sidebarStatusLabel.TextColor3 = color
            sidebarDot.BackgroundColor3 = color
        end

        -- Quick actions --------------------------------------------------------
        local _, addActions = makeCard(dash, "Quick Actions", "One-tap controls for the current session")
        addButtonStrip(addActions, {
            { Key = "EquipRod", Text = "Equip Rod", Kind = "ghost" },
            { Key = "CastNow", Text = "Cast Now", Kind = "primary" },
            { Key = "StopAutomation", Text = "Stop Automation", Kind = "soft" },
            { Key = "ResetVisuals", Text = "Reset Visuals", Kind = "soft" },
        })

        -- Anti AFK + interface keybind -----------------------------------------
        local _, addInterface = makeCard(dash, "Anti AFK & Interface", "Stay in the server and control the window from the keyboard")
        addToggleRow(addInterface, "Anti AFK", "Sends key taps and a tiny look nudge so the game does not kick you for idling", "AntiAFK", DEFAULTS.AntiAFK)
        addSliderRow(addInterface, "Anti AFK Interval", "Seconds between anti-idle actions", "AntiAFKInterval", {
            Min = config.AntiAFK.MinInterval or 15,
            Max = config.AntiAFK.MaxInterval or 180,
            Step = 5,
            Default = DEFAULTS.AntiAFKInterval,
            Suffix = " s",
        })
        addKeybindRow(addInterface, "Hide GUI Key", "Esc cancels · Backspace or right-click clears", "ToggleUI", keyEnum(DEFAULTS.ToggleUI, Enum.KeyCode.Unknown))

        -- Appearance ------------------------------------------------------------
        local _, addTheme = makeCard(dash, "Appearance", "Window colour theme — a new theme applies after the script reloads")
        local themeOrder = {}
        for _, name in ipairs(config.ThemeOrder or {}) do
            if config.Themes[name] then
                table.insert(themeOrder, name)
            end
        end
        addDropdownRow(addTheme, "Theme", "Saved automatically and restored on the next start", "Theme", {
            Items = themeOrder,
            Default = config.ThemeName,
            Viewport = dashScroll,
        })

        -- Activity log ----------------------------------------------------------
        local _, addLog = makeCard(dash, "Activity", "Colour-coded session log — newest at the bottom")
        local logScroll = Instance.new("ScrollingFrame")
        logScroll.Name = "Log"
        logScroll.Size = UDim2.new(1, 0, 0, 156)
        logScroll.BackgroundColor3 = theme.panel
        logScroll.BackgroundTransparency = 0.1
        logScroll.BorderSizePixel = 0
        logScroll.ScrollBarThickness = 3
        logScroll.ScrollBarImageColor3 = theme.divider
        logScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        logScroll.ScrollingDirection = Enum.ScrollingDirection.Y
        logScroll.ElasticBehavior = Enum.ElasticBehavior.Never
        addLog(logScroll)
        corner(logScroll, UDim.new(0, 8))
        stroke(logScroll, theme.divider, 1, 0.65)
        local logPad = Instance.new("UIPadding")
        logPad.PaddingLeft = UDim.new(0, 10)
        logPad.PaddingRight = UDim.new(0, 10)
        logPad.PaddingTop = UDim.new(0, 8)
        logPad.PaddingBottom = UDim.new(0, 8)
        logPad.Parent = logScroll
        local logLayout = Instance.new("UIListLayout")
        logLayout.Padding = UDim.new(0, 3)
        logLayout.SortOrder = Enum.SortOrder.LayoutOrder
        logLayout.Parent = logScroll

        local LOG_COLORS = {
            ok = theme.logOk,
            warn = theme.logWarn,
            err = theme.logErr,
            info = theme.logInfo,
        }
        local logCount = 0
        local logOrder = 0
        local MAX_LOG_LINES = 80

        function view.Log(text, level)
            if not logScroll.Parent then
                return
            end
            logCount = logCount + 1
            logOrder = logOrder + 1
            local lbl = Instance.new("TextLabel")
            lbl.Name = "LogLine"
            lbl.BackgroundTransparency = 1
            lbl.BorderSizePixel = 0
            lbl.Font = Enum.Font.Code
            lbl.TextSize = 11
            lbl.TextColor3 = LOG_COLORS[level] or LOG_COLORS.info
            lbl.TextWrapped = true
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextYAlignment = Enum.TextYAlignment.Top
            lbl.AutomaticSize = Enum.AutomaticSize.Y
            lbl.Size = UDim2.new(1, -6, 0, 0)
            lbl.LayoutOrder = logOrder
            lbl.Text = ("%s  %s"):format(os.date("%H:%M:%S"), tostring(text))
            lbl.Parent = logScroll
            if logCount > MAX_LOG_LINES then
                for _, child in ipairs(logScroll:GetChildren()) do
                    if child:IsA("TextLabel") then
                        child:Destroy()
                        logCount = logCount - 1
                        if logCount <= MAX_LOG_LINES then
                            break
                        end
                    end
                end
            end
            task.defer(function()
                if logScroll.Parent then
                    local bottom = math.max(logScroll.AbsoluteCanvasSize.Y - logScroll.AbsoluteWindowSize.Y, 0)
                    logScroll.CanvasPosition = Vector2.new(0, bottom)
                end
            end)
        end
    end

    ----------------------------------------------------------------------------
    -- Page: Fishing
    ----------------------------------------------------------------------------
    local fishingPage = buildPage("Fishing")
    do
        local _, add = makeCard(fishingPage, "Auto Fishing", "Hooks, reels and casts through the game's Action remote")
        addToggleRow(add, "Auto Hook", "Clicks when a fish bites", "AutoHook", DEFAULTS.AutoHook)
        addToggleRow(add, "Auto Reel", "Clicks during the fight minigame", "AutoReel", DEFAULTS.AutoReel)
        addSliderRow(add, "Reel Delay", "Delay between reel clicks", "ReelDelay", {
            Min = 1, Max = 300, Step = 1, Default = DEFAULTS.ReelDelay, Suffix = " ms",
        })
        addToggleRow(add, "Auto Cast", "Casts again when the rod is idle", "AutoCast", DEFAULTS.AutoCast)
        addSliderRow(add, "Cast Delay", "Pause between automatic casts", "CastDelay", {
            Min = 300, Max = 5000, Step = 50, Default = DEFAULTS.CastDelay, Suffix = " ms",
        })
        addKeybindRow(add, "Auto Cast Key", "Esc cancels · Backspace or right-click clears", "AutoCastKeybind", keyEnum(DEFAULTS.AutoCastKeybind, Enum.KeyCode.Unknown))

        local _, add2 = makeCard(fishingPage, "Auto Twitch", "Right-click and twitch pulses while a fish is active")
        addToggleRow(add2, "Auto Twitch", "Sends RightClick + Twitch during a fight", "AutoTwitch", DEFAULTS.AutoTwitch)
        addSliderRow(add2, "Twitch Delay", "Delay between twitch pulses", "TwitchDelay", {
            Min = 50, Max = 2000, Step = 50, Default = DEFAULTS.TwitchDelay, Suffix = " ms",
        })
        addKeybindRow(add2, "Twitch Key", "Esc cancels · Backspace or right-click clears", "TwitchKeybind", keyEnum(DEFAULTS.TwitchKeybind, Enum.KeyCode.Unknown))
    end

    ----------------------------------------------------------------------------
    -- Page: Visuals
    ----------------------------------------------------------------------------
    local visualsPage = buildPage("Visuals")
    do
        local _, add = makeCard(visualsPage, "World", "Lighting, water and post-processing overrides")
        addToggleRow(add, "Fullbright", "White ambient light and maximum brightness", "Fullbright", DEFAULTS.Fullbright)
        addToggleRow(add, "No Fog", "Removes distance fog and atmosphere haze", "NoFog", DEFAULTS.NoFog)
        addToggleRow(add, "No Shadows", "Turns global shadows off", "NoShadows", DEFAULTS.NoShadows)
        addToggleRow(add, "Anti Blur", "Disables blur, depth of field and colour correction", "AntiBlur", DEFAULTS.AntiBlur)
        addToggleRow(add, "Clear Water", "Clears water rendering and underwater effects", "ClearWater", DEFAULTS.ClearWater)

        local _, add2 = makeCard(visualsPage, "Camera", "Zoom range and the fight lock-on camera")
        addToggleRow(add2, "Max Zoom", "Removes the camera zoom-out limit", "MaxZoom", DEFAULTS.MaxZoom)
        addToggleRow(add2, "Disable FightCam", "Stops the game steering the camera during a fight", "DisableFightCam", DEFAULTS.DisableFightCam)
        addButtonRow(add2, "Restore default visuals", "Resets every visual toggle and lighting value", "ResetVisualsPage", { Text = "Reset Visuals", Kind = "soft" })
    end

    ----------------------------------------------------------------------------
    -- Page: Zones
    ----------------------------------------------------------------------------
    local zonesPage = buildPage("Zones")
    do
        local card, add = makeCard(zonesPage, "Zone Inspector", "Fish pools, rarity odds and conditions for the zone you stand in")
        addToggleRow(add, "Zone Inspector", "Shows the HUD panel and 3D zone labels", "ZoneInspector", DEFAULTS.ZoneInspector)
        addNote(card, add, "Reads MapDebugZones attributes and FishingSystem.Config. While it is on you get a HUD panel with the current zone, its fish pool and drop chances, fish density and live conditions. 3D labels appear over each zone, and the HUD swaps to the full fish list when you get close.", 68)
    end

    ----------------------------------------------------------------------------
    -- Page: ESP & TP
    ----------------------------------------------------------------------------
    local espPage = buildPage("ESP & TP")
    do
        local _, add = makeCard(espPage, "ESP", "Highlights that stay visible through the world")
        addToggleRow(add, "Dev Fish ESP", "Server-side fish ESP through the Action remote", "DevESP", DEFAULTS.DevESP)
        addToggleRow(add, "Special Fish Highlight", "Gold tags over the rare species list", "SpecialFishESP", DEFAULTS.SpecialFishESP)

        local card2, add2 = makeCard(espPage, "Fish Auto TP", "Holds your position on a target fish for the lock duration")
        addSliderRow(add2, "Lock Duration", "How long to hold on one fish", "LockDuration", {
            Min = 1, Max = 5, Step = 0.5, Default = DEFAULTS.LockDuration,
            Format = function(v)
                return string.format("%.1f s", v)
            end,
        })
        addSliderRow(add2, "TP Height", "Height above the fish pivot", "TPHeight", {
            Min = 0, Max = 15, Step = 1, Default = DEFAULTS.TPHeight, Suffix = " st",
        })
        addSubHeader(card2, add2, "MYTHIC FISH", theme.accent)
        for _, fish in ipairs(config.FishTP.Mythic) do
            addToggleRow(add2, "TP " .. fish, nil, "FishTP_" .. fish, false)
        end
        addSubHeader(card2, add2, "LEGENDARY FISH", theme.accent2)
        for _, fish in ipairs(config.FishTP.Legendary) do
            addToggleRow(add2, "TP " .. fish, nil, "FishTP_" .. fish, false)
        end
    end

    ----------------------------------------------------------------------------
    -- Page: Teleport & profiles
    ----------------------------------------------------------------------------
    local teleportContent, teleportScroll = buildPage("Teleport")
    local waypointList
    do
        local _, add = makeCard(teleportContent, "Waypoints", "Save and jump back to your fishing spots")
        addInputRow(add, "Waypoint name", "Leave empty to auto-name the spot", "WaypointName", { Placeholder = "e.g. Coral Reef" })
        addButtonRow(add, "Save current position", "Stores your current location as a waypoint", "SaveWaypoint", { Text = "Save Spot", Kind = "primary" }, 130)

        waypointList = Instance.new("Frame")
        waypointList.Name = "WaypointList"
        waypointList.Size = UDim2.new(1, 0, 0, 0)
        waypointList.AutomaticSize = Enum.AutomaticSize.Y
        waypointList.BackgroundTransparency = 1
        add(waypointList)
        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 6)
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = waypointList

        local _, add2 = makeCard(teleportContent, "Server", "Move to a fresh server or reload the current one")
        addButtonRow(add2, "Server Hop", "Joins a different public server with a free slot", "ServerHop", { Text = "Hop", Kind = "ghost" }, 110)
        addButtonRow(add2, "Rejoin Server", "Rejoins this exact server", "RejoinServer", { Text = "Rejoin", Kind = "ghost" }, 110)

        local _, add3 = makeCard(teleportContent, "Profiles", "Settings, keybinds, waypoints and fish TP saved as JSON")
        addToggleRow(add3, "Auto Load Config", "Loads the last saved profile when the script starts", "AutoLoadConfig", DEFAULTS.AutoLoadConfig)
        addDropdownRow(add3, "Active profile", "Pick a saved profile to load or delete", "ProfileDropdown", {
            Items = { "Default" }, Default = "Default", Viewport = teleportScroll,
        })
        addInputRow(add3, "Profile name", "Name used when saving a new profile", "ProfileName", { Placeholder = "e.g. NightFishing" })
        addButtonStrip(add3, {
            { Key = "SaveProfile", Text = "Save", Kind = "primary" },
            { Key = "LoadProfile", Text = "Load", Kind = "ghost" },
            { Key = "DeleteProfile", Text = "Delete", Kind = "danger" },
        })
        addButtonRow(add3, "Reset settings", "Restores every setting to config defaults, keeps waypoints", "ResetDefaults", { Text = "Reset Defaults", Kind = "soft" }, 140)
    end

    ----------------------------------------------------------------------------
    -- Minimized pill
    ----------------------------------------------------------------------------
    local minimized = Instance.new("Frame")
    minimized.Name = "Minimized"
    minimized.Size = UDim2.fromOffset(204, 42)
    minimized.AnchorPoint = Vector2.new(1, 1)
    minimized.Position = UDim2.new(1, -14, 1, -14)
    minimized.BackgroundColor3 = theme.panel
    minimized.BorderSizePixel = 0
    minimized.Visible = false
    minimized.ZIndex = 5
    minimized.Parent = gui
    corner(minimized, UDim.new(1, 0))
    stroke(minimized, theme.divider, 1, 0.5)
    glow(minimized, theme.glow, 3, 0.9)

    local minDot = Instance.new("Frame")
    minDot.Name = "Dot"
    minDot.Size = UDim2.fromOffset(8, 8)
    minDot.Position = UDim2.fromOffset(16, 17)
    minDot.BackgroundColor3 = theme.accent
    minDot.BorderSizePixel = 0
    minDot.ZIndex = 6
    minDot.Parent = minimized
    corner(minDot, UDim.new(1, 0))
    glow(minDot, theme.glow, 2, 0.55)

    newLabel(minimized, {
        Text = win.Title,
        Size = UDim2.fromOffset(130, 42),
        Position = UDim2.fromOffset(32, 0),
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        Color = theme.text,
        ZIndex = 6,
    })

    local expandBtn = makeButton({
        Parent = minimized,
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.fromOffset(166, 7),
        Text = "▲",
        Kind = "soft",
        CornerRadius = UDim.new(1, 0),
        TextSize = 11,
        ZIndex = 6,
    })
    expandBtn.OnClick(function()
        view.SetMinimized(false)
    end)

    local hiddenPill = Instance.new("TextButton")
    hiddenPill.Name = "HiddenPill"
    hiddenPill.Size = UDim2.fromOffset(38, 38)
    hiddenPill.AnchorPoint = Vector2.new(1, 0)
    hiddenPill.Position = UDim2.new(1, -14, 0, 14)
    hiddenPill.BackgroundColor3 = theme.panel
    hiddenPill.Text = ""
    hiddenPill.AutoButtonColor = false
    hiddenPill.BorderSizePixel = 0
    hiddenPill.Visible = false
    hiddenPill.ZIndex = 8
    hiddenPill.Parent = gui
    corner(hiddenPill, UDim.new(1, 0))
    stroke(hiddenPill, theme.divider, 1, 0.45)
    glow(hiddenPill, theme.glow, 3, 0.85)
    local hiddenDot = Instance.new("Frame")
    hiddenDot.Name = "Dot"
    hiddenDot.Size = UDim2.fromOffset(10, 10)
    hiddenDot.AnchorPoint = Vector2.new(0.5, 0.5)
    hiddenDot.Position = UDim2.new(0.5, 0, 0.5, 0)
    hiddenDot.BackgroundColor3 = theme.accent
    hiddenDot.BorderSizePixel = 0
    hiddenDot.ZIndex = 9
    hiddenDot.Parent = hiddenPill
    corner(hiddenDot, UDim.new(1, 0))
    glow(hiddenDot, theme.glow, 2, 0.5)
    hiddenPill.MouseButton1Click:Connect(function()
        view.SetVisible(true)
    end)

    local minimizedFlag = false
    function view.SetMinimized(state)
        minimizedFlag = state and true or false
        canvas.Visible = not minimizedFlag
        minimized.Visible = minimizedFlag
        hiddenPill.Visible = false
    end
    function view.SetVisible(visible)
        if visible then
            minimizedFlag = false
            minimized.Visible = false
            hiddenPill.Visible = false
            canvas.Visible = true
        else
            canvas.Visible = false
            minimized.Visible = false
            hiddenPill.Visible = true
        end
    end
    function view.IsVisible()
        return canvas.Visible or minimized.Visible
    end
    function view.ToggleVisible()
        if minimizedFlag then
            view.SetMinimized(false)
        elseif not canvas.Visible then
            view.SetVisible(true)
        else
            view.SetVisible(false)
        end
    end

    ----------------------------------------------------------------------------
    -- Waypoint list renderer
    ----------------------------------------------------------------------------
    function view.SetWaypoints(names, callbacks)
        names = names or {}
        callbacks = callbacks or {}
        for _, child in ipairs(waypointList:GetChildren()) do
            if not child:IsA("UIListLayout") then
                child:Destroy()
            end
        end
        if #names == 0 then
            newLabel(waypointList, {
                Text = "No waypoints saved yet. Stand somewhere and press Save Spot.",
                Size = UDim2.new(1, 0, 0, 28),
                Font = Enum.Font.Gotham,
                TextSize = 10,
                Color = theme.faint,
                Wrapped = true,
                YAlign = Enum.TextYAlignment.Top,
                LayoutOrder = 1,
            })
            return
        end
        for i, name in ipairs(names) do
            local row = Instance.new("Frame")
            row.Name = "Waypoint"
            row.Size = UDim2.new(1, 0, 0, 30)
            row.BackgroundColor3 = theme.panel
            row.BackgroundTransparency = 0.35
            row.BorderSizePixel = 0
            row.LayoutOrder = i
            row.Parent = waypointList
            corner(row, UDim.new(0, 7))

            newLabel(row, {
                Text = tostring(name),
                Size = UDim2.new(1, -118, 1, 0),
                Position = UDim2.fromOffset(10, 0),
                Font = Enum.Font.GothamMedium,
                TextSize = 11,
                Color = theme.text,
            })

            local tpBtn = makeButton({
                Parent = row,
                Size = UDim2.fromOffset(74, 22),
                Position = UDim2.new(1, -34, 0.5, 0),
                AnchorPoint = Vector2.new(1, 0.5),
                Text = "Teleport",
                Kind = "ghost",
                TextSize = 10,
                CornerRadius = UDim.new(0, 6),
            })
            local delBtn = makeButton({
                Parent = row,
                Size = UDim2.fromOffset(26, 22),
                Position = UDim2.new(1, -4, 0.5, 0),
                AnchorPoint = Vector2.new(1, 0.5),
                Text = "✕",
                Kind = "danger",
                TextSize = 10,
                CornerRadius = UDim.new(0, 6),
            })
            tpBtn.OnClick(function()
                if callbacks.teleport then
                    callbacks.teleport(name)
                end
            end)
            delBtn.OnClick(function()
                if callbacks.delete then
                    callbacks.delete(name)
                end
            end)
        end
    end

    ----------------------------------------------------------------------------
    -- Zone Inspector HUD (top-right overlay, driven by core.lua)
    ----------------------------------------------------------------------------
    local zoneGui = Instance.new("ScreenGui")
    zoneGui.Name = "LockedInFishing_ZoneHud"
    zoneGui.ResetOnSpawn = false
    zoneGui.DisplayOrder = 90
    pcall(function() zoneGui.Parent = game:GetService("CoreGui") end)
    if not zoneGui.Parent then
        zoneGui.Parent = lp:WaitForChild("PlayerGui")
    end

    local zonePanel = Instance.new("Frame")
    zonePanel.Name = "ZonePanel"
    zonePanel.AnchorPoint = Vector2.new(1, 0)
    zonePanel.Position = UDim2.new(1, -14, 0, 14)
    zonePanel.Size = UDim2.new(0, 380, 0, 0)
    zonePanel.AutomaticSize = Enum.AutomaticSize.Y
    zonePanel.BackgroundColor3 = theme.bg
    zonePanel.BackgroundTransparency = 0.1
    zonePanel.BorderSizePixel = 0
    zonePanel.Visible = false
    zonePanel.Parent = zoneGui
    corner(zonePanel, UDim.new(0, 10))
    stroke(zonePanel, theme.accent, 1, 0.55)

    local zonePad = Instance.new("UIPadding")
    zonePad.PaddingLeft = UDim.new(0, 12)
    zonePad.PaddingRight = UDim.new(0, 12)
    zonePad.PaddingTop = UDim.new(0, 10)
    zonePad.PaddingBottom = UDim.new(0, 10)
    zonePad.Parent = zonePanel

    local zoneLayout = Instance.new("UIListLayout")
    zoneLayout.Padding = UDim.new(0, 8)
    zoneLayout.SortOrder = Enum.SortOrder.LayoutOrder
    zoneLayout.Parent = zonePanel

    local zoneHeader = Instance.new("Frame")
    zoneHeader.Name = "Header"
    zoneHeader.Size = UDim2.new(1, 0, 0, 14)
    zoneHeader.BackgroundTransparency = 1
    zoneHeader.LayoutOrder = 1
    zoneHeader.Parent = zonePanel

    local zoneDot = Instance.new("Frame")
    zoneDot.Size = UDim2.fromOffset(6, 6)
    zoneDot.Position = UDim2.fromOffset(0, 4)
    zoneDot.BackgroundColor3 = theme.accent
    zoneDot.BorderSizePixel = 0
    zoneDot.Parent = zoneHeader
    corner(zoneDot, UDim.new(1, 0))

    newLabel(zoneHeader, {
        Text = "ZONE INSPECTOR",
        Size = UDim2.new(1, -14, 1, 0),
        Position = UDim2.fromOffset(14, 0),
        Font = Enum.Font.GothamBold,
        TextSize = 9,
        Color = theme.accent,
    })

    local zoneBody = Instance.new("TextLabel")
    zoneBody.Name = "Body"
    zoneBody.Size = UDim2.new(1, 0, 0, 0)
    zoneBody.AutomaticSize = Enum.AutomaticSize.Y
    zoneBody.BackgroundTransparency = 1
    zoneBody.RichText = true
    zoneBody.Font = Enum.Font.Code
    zoneBody.TextSize = 12
    zoneBody.TextColor3 = theme.text
    zoneBody.TextWrapped = true
    zoneBody.TextXAlignment = Enum.TextXAlignment.Left
    zoneBody.TextYAlignment = Enum.TextYAlignment.Top
    zoneBody.Text = "Detecting zone…"
    zoneBody.LayoutOrder = 2
    zoneBody.Parent = zonePanel

    function view.SetZoneHud(visible, richText)
        zonePanel.Visible = visible and true or false
        if richText ~= nil then
            zoneBody.Text = richText
        end
    end

    ----------------------------------------------------------------------------
    -- Toasts (bottom-right stack)
    ----------------------------------------------------------------------------
    local toastGui = Instance.new("ScreenGui")
    toastGui.Name = "LockedInFishing_Toast"
    toastGui.ResetOnSpawn = false
    toastGui.DisplayOrder = 9997
    pcall(function() toastGui.Parent = game:GetService("CoreGui") end)
    if not toastGui.Parent then
        toastGui.Parent = lp:WaitForChild("PlayerGui")
    end

    local toastStack = Instance.new("Frame")
    toastStack.Name = "ToastStack"
    toastStack.AnchorPoint = Vector2.new(1, 1)
    toastStack.Position = UDim2.new(1, -16, 1, -16)
    toastStack.Size = UDim2.new(0, 300, 0, 0)
    toastStack.AutomaticSize = Enum.AutomaticSize.Y
    toastStack.BackgroundTransparency = 1
    toastStack.Parent = toastGui
    local toastLayout = Instance.new("UIListLayout")
    toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    toastLayout.Padding = UDim.new(0, 8)
    toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
    toastLayout.Parent = toastStack

    local TOAST_VARIANTS = {
        info = { color = theme.accent2, glyph = "i" },
        ok = { color = theme.logOk, glyph = "✓" },
        warn = { color = theme.logWarn, glyph = "!" },
        err = { color = theme.logErr, glyph = "✕" },
    }
    local toastSeq = 0

    function view.Toast(opts)
        if type(opts) == "string" then
            opts = { Text = opts }
        end
        opts = opts or {}
        local variant = TOAST_VARIANTS[opts.Variant or "info"] or TOAST_VARIANTS.info
        local hasText = opts.Text ~= nil and opts.Text ~= ""
        toastSeq = toastSeq + 1
        local cardH = hasText and 58 or 42

        local card = Instance.new("CanvasGroup")
        card.Name = "Toast"
        card.Size = UDim2.new(1, 0, 0, cardH)
        card.BackgroundColor3 = theme.panel2
        card.BorderSizePixel = 0
        card.GroupTransparency = 1
        card.LayoutOrder = -toastSeq
        card.Parent = toastStack
        corner(card, UDim.new(0, 10))
        stroke(card, variant.color, 1, 0.5)

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 3, 1, -16)
        bar.Position = UDim2.fromOffset(0, 8)
        bar.BackgroundColor3 = variant.color
        bar.BorderSizePixel = 0
        bar.Parent = card
        corner(bar, UDim.new(1, 0))

        local hit = Instance.new("TextButton")
        hit.Size = UDim2.new(1, 0, 1, 0)
        hit.BackgroundTransparency = 1
        hit.Text = ""
        hit.AutoButtonColor = false
        hit.BorderSizePixel = 0
        hit.Parent = card

        newLabel(card, {
            Text = variant.glyph,
            Size = UDim2.fromOffset(20, 20),
            Position = UDim2.fromOffset(14, hasText and 9 or 11),
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            Color = variant.color,
            XAlign = Enum.TextXAlignment.Center,
        })
        newLabel(card, {
            Text = opts.Title or "Notice",
            Size = UDim2.new(1, -48, 0, 16),
            Position = UDim2.fromOffset(40, hasText and 8 or 13),
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            Color = theme.text,
        })
        if hasText then
            newLabel(card, {
                Text = opts.Text,
                Size = UDim2.new(1, -48, 0, 28),
                Position = UDim2.fromOffset(40, 24),
                Font = Enum.Font.Gotham,
                TextSize = 10,
                Color = theme.dim,
                Wrapped = true,
                YAlign = Enum.TextYAlignment.Top,
            })
        end

        tween(card, { GroupTransparency = 0 }, 0.2)

        local closed = false
        local function close()
            if closed then
                return
            end
            closed = true
            if not card.Parent then
                return
            end
            tween(card, { GroupTransparency = 1 }, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.28, function()
                pcall(function() card:Destroy() end)
            end)
        end
        hit.MouseButton1Click:Connect(close)
        task.delay(opts.Duration or 4, close)
    end

    ----------------------------------------------------------------------------
    -- Tabs + capture guard + teardown
    ----------------------------------------------------------------------------
    function view.SetActiveTab(name)
        if not pages[name] then
            return
        end
        for tabName, tab in pairs(tabs) do
            local isActive = tabName == name
            tab.Active = isActive
            tween(tab.Button, {
                TextColor3 = isActive and theme.text or theme.dim,
                BackgroundTransparency = isActive and 0.86 or 1,
            }, 0.14)
            tween(tab.Indicator, { BackgroundTransparency = isActive and 0 or 1 }, 0.14)
        end
        for pageName, page in pairs(pages) do
            page.Page.Visible = pageName == name
        end
        if controls.ProfileDropdown then
            controls.ProfileDropdown.Close()
        end
    end

    function view.IsCapturing()
        return capturingCount > 0 or (os.clock() - lastCaptureAt) < 0.15
    end

    function view.IsTyping()
        local ok, box = pcall(function()
            return UserInputService:GetFocusedTextBox()
        end)
        return ok and box ~= nil
    end

    function view.Destroy()
        if dragConn then
            dragConn:Disconnect()
            dragConn = nil
        end
        if dragEndConn then
            dragEndConn:Disconnect()
            dragEndConn = nil
        end
        for _, conn in ipairs(conns) do
            pcall(function() conn:Disconnect() end)
        end
        conns = {}
        for _, obj in ipairs({ gui, toastGui, zoneGui }) do
            pcall(function() obj:Destroy() end)
        end
        view.Destroyed = true
    end

    view.SetActiveTab(tabNames[1])

    return view
end
