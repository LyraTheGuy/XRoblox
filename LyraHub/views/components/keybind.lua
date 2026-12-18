-- LyraHub/views/components/keybind.lua
-- LockedInFishing-style keybind picker: a clean rounded field that shows the
-- bound key with a REC dot while listening. Backspace / Delete / right-click
-- clears the bind to None. Esc or clicking anywhere cancels capture.

return function(theme, shared)
    if theme.Theme then
        theme = setmetatable({ ComponentDefaults = theme.ComponentDefaults }, { __index = theme.Theme })
    end

    local UserInputService = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")

    local function resolveKey(value)
        if type(value) == "string" then
            local ok, key = pcall(function()
                return Enum.KeyCode[value]
            end)
            return ok and key or Enum.KeyCode.Unknown
        end
        if typeof(value) == "EnumItem" then
            return value
        end
        return Enum.KeyCode.Unknown
    end

    return function(opts)
        opts = opts or {}
        local listeners = {}
        local current = resolveKey(opts.Default or Enum.KeyCode.X)
        local listening = false
        local captureConn
        local scrim
        local pulseTween

        local button = Instance.new("TextButton")
        button.Name = "LyraKeybind"
        button.Size = opts.Size or UDim2.new(0, 180, 0, 30)
        button.Position = opts.Position or UDim2.new(0, 0, 0, 0)
        button.AnchorPoint = opts.AnchorPoint or Vector2.new(0, 0)
        button.BackgroundColor3 = theme.panel2
        button.TextColor3 = theme.text
        button.Font = Enum.Font.GothamBold
        button.TextSize = opts.TextSize or 11
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.AutoButtonColor = false
        button.BorderSizePixel = 0
        button.ZIndex = opts.ZIndex or 2
        button.Parent = opts.Parent
        shared.corner(button, opts.CornerRadius or UDim.new(0, 8))
        local buttonStroke = shared.stroke(button, theme.divider, 1, 0.4)

        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 12)
        pad.PaddingRight = UDim.new(0, 18)
        pad.Parent = button

        -- REC dot — blinks while listening
        local recDot = Instance.new("Frame")
        recDot.Size = UDim2.fromOffset(6, 6)
        recDot.AnchorPoint = Vector2.new(1, 0.5)
        recDot.Position = UDim2.new(1, -8, 0.5, 0)
        recDot.BackgroundColor3 = theme.danger
        recDot.BackgroundTransparency = 0.25
        recDot.BorderSizePixel = 0
        recDot.Visible = false
        recDot.Parent = button
        shared.corner(recDot, UDim.new(1, 0))
        shared.glow(recDot, theme.danger, 2, 0.4)

        local function refreshText()
            if listening then
                button.Text = "Press any key…"
                return
            end
            button.Text = (current and current ~= Enum.KeyCode.Unknown and current.Name) or "None"
            button.TextColor3 = (current and current ~= Enum.KeyCode.Unknown) and theme.text or theme.faint
        end

        local function stopPulse()
            if pulseTween then
                pulseTween:Cancel()
                pulseTween = nil
            end
            recDot.Visible = false
            recDot.BackgroundTransparency = 0.25
        end

        local function startPulse()
            stopPulse()
            recDot.Visible = true
            pulseTween = TweenService:Create(
                recDot,
                TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true),
                { BackgroundTransparency = 0.75 }
            )
            pulseTween:Play()
        end

        local function hideScrim()
            if scrim then
                scrim:Destroy()
                scrim = nil
            end
        end

        local function stopListening()
            if not listening then
                return
            end
            listening = false
            refreshText()
            stopPulse()
            hideScrim()
            shared.tween(button, { BackgroundColor3 = theme.panel2 }, 0.15)
            shared.tween(buttonStroke, { Transparency = 0.4, Color = theme.divider }, 0.15)
            if captureConn then
                captureConn:Disconnect()
                captureConn = nil
            end
        end

        local function showScrim()
            if scrim then
                return
            end
            local gui = button:FindFirstAncestorOfClass("ScreenGui")
            if not gui then
                return
            end
            scrim = Instance.new("TextButton")
            scrim.Name = "KeybindScrim"
            scrim.Size = UDim2.new(1, 0, 1, 0)
            scrim.BackgroundTransparency = 1
            scrim.Text = ""
            scrim.AutoButtonColor = false
            scrim.BorderSizePixel = 0
            scrim.ZIndex = 90
            scrim.Parent = gui
            scrim.MouseButton1Click:Connect(stopListening)
            scrim.MouseButton2Click:Connect(function()
                local previous = current
                current = Enum.KeyCode.Unknown
                stopListening()
                if previous ~= current then
                    for _, fn in ipairs(listeners) do
                        pcall(fn, current)
                    end
                    if opts.OnChanged then
                        pcall(opts.OnChanged, current)
                    end
                end
            end)
        end

        local function commit(key)
            local previous = current
            current = key
            stopListening()
            if previous ~= current then
                for _, fn in ipairs(listeners) do
                    pcall(fn, current)
                end
                if opts.OnChanged then
                    pcall(opts.OnChanged, current)
                end
            end
        end

        local function startListening()
            if listening then
                return
            end
            listening = true
            refreshText()
            startPulse()
            showScrim()
            shared.tween(button, { BackgroundColor3 = theme.panel }, 0.15)
            shared.tween(buttonStroke, { Transparency = 0.1, Color = theme.accent }, 0.15)
            if not captureConn then
                captureConn = UserInputService.InputBegan:Connect(function(input)
                    if not listening then
                        return
                    end
                    if input.UserInputType == Enum.UserInputType.MouseButton2 then
                        commit(Enum.KeyCode.Unknown)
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
                        pcall(stopListening) -- Esc cancels without rebinding
                        return
                    end
                    if key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete then
                        commit(Enum.KeyCode.Unknown)
                        return
                    end
                    commit(key)
                end)
            end
        end

        button.MouseButton1Click:Connect(function()
            if listening then
                stopListening()
            else
                startListening()
            end
        end)
        button.MouseButton2Click:Connect(function()
            commit(Enum.KeyCode.Unknown)
        end)
        button.MouseEnter:Connect(function()
            if not listening then
                shared.tween(button, { BackgroundColor3 = theme.accent }, 0.12)
            end
        end)
        button.MouseLeave:Connect(function()
            if not listening then
                shared.tween(button, { BackgroundColor3 = theme.panel2 }, 0.2)
            end
        end)

        refreshText()

        local view = {}
        view.Instance = button
        function view.Get()
            return current
        end
        function view.Set(key, notifyChange)
            local resolved = resolveKey(key)
            if resolved == current then
                return
            end
            current = resolved
            if not listening then
                refreshText()
            end
            if notifyChange ~= false then
                for _, fn in ipairs(listeners) do
                    pcall(fn, current)
                end
                if opts.OnChanged then
                    pcall(opts.OnChanged, current)
                end
            end
        end
        function view.Cancel()
            stopListening()
        end
        function view.OnChanged(fn)
            table.insert(listeners, fn)
        end
        return view
    end
end
