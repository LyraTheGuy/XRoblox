-- MakeANewFruit/modules/misc.lua
-- Anti-AFK, walk speed and the Lounge circle auto click.

return function(ctx)
    local config = ctx.config
    local THEME = config.Theme
    local gui = ctx.gui
    local controls = gui.Controls.Player
    local Players = game:GetService("Players")
    local VirtualUser = game:GetService("VirtualUser")
    local lp = Players.LocalPlayer
    local Misc = {}

    local antiAfkConn = nil
    local loungeRunning = false

    local function setStatus(text, color)
        if gui.PlayerStatus then
            gui.PlayerStatus.Text = tostring(text)
            gui.PlayerStatus.TextColor3 = color or THEME.dim
        end
    end

    --------------------------------------------------------------------------
    -- ANTI AFK
    --------------------------------------------------------------------------
    function Misc.SetAntiAfk(enabled)
        enabled = enabled and true or false
        ctx.state.AntiAfk = enabled
        controls.AntiAfk.Set(enabled, false)

        if enabled then
            if antiAfkConn then
                return
            end
            if type(getconnections) == "function" then
                pcall(function()
                    for _, connection in ipairs(getconnections(lp.Idled)) do
                        pcall(function() connection:Disable() end)
                    end
                end)
            end
            antiAfkConn = lp.Idled:Connect(function()
                if not ctx.state.AntiAfk or ctx.destroyed then
                    return
                end
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new(0, 0))
                end)
            end)
            table.insert(ctx.connections, antiAfkConn)
            setStatus("Anti AFK: ON", THEME.success)
        else
            if antiAfkConn then
                pcall(function() antiAfkConn:Disconnect() end)
                antiAfkConn = nil
            end
            setStatus("Anti AFK: off", THEME.dim)
        end
    end

    --------------------------------------------------------------------------
    -- WALK SPEED
    --------------------------------------------------------------------------
    function Misc.SetWalkSpeed(value)
        ctx.state.WalkSpeed = math.clamp(tonumber(value) or config.Misc.WalkSpeed, 16, config.Misc.MaxWalkSpeed)
        ctx.state.WalkSpeedEnabled = true
        controls.WalkSpeed.Set(ctx.state.WalkSpeed, false)
        ctx.applyWalkSpeed()
        setStatus("Walk speed: " .. tostring(math.floor(ctx.state.WalkSpeed + 0.5)), THEME.dim)
    end

    --------------------------------------------------------------------------
    -- LOUNGE CIRCLE
    --------------------------------------------------------------------------
    local function getCircle()
        local playerGui = lp:FindFirstChild("PlayerGui")
        local node = playerGui
        for _, name in ipairs(config.Paths.LoungeGui) do
            node = node and node:FindFirstChild(name)
            if not node then
                return nil
            end
        end
        return node
    end

    local function loungeLoop()
        setStatus("Lounge: ON", THEME.success)
        while loungeRunning and not ctx.destroyed do
            local circle = getCircle()
            if circle then
                if type(firesignal) == "function" then
                    pcall(firesignal, circle.MouseButton1Click)
                    pcall(firesignal, circle.Activated)
                else
                    pcall(ctx.clickGuiButton, circle)
                end
            else
                setStatus("Lounge: circle not found", THEME.warn)
            end
            task.wait(math.max(config.Misc.LoungeInterval, 0.1))
        end
        if not ctx.destroyed then
            setStatus("Lounge: off", THEME.dim)
        end
    end

    function Misc.SetAutoLounge(enabled)
        enabled = enabled and true or false
        ctx.state.AutoLounge = enabled
        controls.AutoLounge.Set(enabled, false)
        if enabled then
            if loungeRunning then
                return
            end
            loungeRunning = true
            task.spawn(loungeLoop)
        else
            loungeRunning = false
        end
    end

    function Misc.Stop()
        Misc.SetAntiAfk(false)
        Misc.SetAutoLounge(false)
        ctx.state.WalkSpeedEnabled = false
        pcall(ctx.applyWalkSpeed)
    end

    function Misc.Init()
        controls.AntiAfk.OnChanged(function(value) Misc.SetAntiAfk(value) end)
        controls.AutoLounge.OnChanged(function(value) Misc.SetAutoLounge(value) end)
        controls.WalkSpeed.OnChanged(function(value) Misc.SetWalkSpeed(value) end)
        ctx.state.WalkSpeed = controls.WalkSpeed.Get()
        setStatus("Ready.", THEME.dim)
    end

    ctx.registerCleanup(function() Misc.Stop() end)
    return Misc
end
