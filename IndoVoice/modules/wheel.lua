-- modules/wheel.lua
-- ============================================================================
-- WHEEL EVENT NOTIFIER
-- ============================================================================
-- IndoVoice spins its wheels through two remotes in
-- ReplicatedStorage.GameRemoteEvents:
--
--   WinterWheelEvent  -> OnClientEvent("SnowX20", 1796736757.492471, "CCU 1,000")
--   SpinWheelEvent    -> OnClientEvent(<pick>, ...)
--
-- This module only LISTENS to them and pops a small toast in the bottom-right
-- corner with the text the remote sent. The hook sits on the client signal
-- itself, so a locally replayed spin (`firesignal(..., OnClientEvent, ...)`)
-- shows the same toast.
--
-- Rendering is the LyraHub kit toast (gui.Toast); this module only gives it a
-- corner-placed stack, so there is no second toast implementation here.
-- Tunables live in config.WheelToast.
-- ============================================================================

return function(ctx)
    local WT = (ctx.config and ctx.config.WheelToast) or {}
    if WT.Enabled == false then
        return
    end

    local Toast = ctx.gui and ctx.gui.Toast
    if not (Toast and Toast.show) then
        return
    end

    local lp = ctx.lp
    local THEME = ctx.THEME
    local log = ctx.log
    local bind = ctx.bind

    local DURATION = tonumber(WT.DurationSeconds) or 6
    local WIDTH = tonumber(WT.Width) or 250

    local WHEELS = {
        { remote = "WinterWheelEvent", label = "Winter Wheel" },
        { remote = "SpinWheelEvent", label = "Spin Wheel" },
    }

    -- ── Payload reading ──────────────────────────────────────────────────
    -- Known shape: ("SnowX20", <timestamp>, "CCU 1,000"). Keep every non-empty
    -- string and drop numbers (the timestamp is noise). If a wheel sends a
    -- table instead, read its first reward-looking key.
    local REWARD_KEYS = { "Name", "Item", "ItemName", "Reward", "Prize", "Label", "Title" }

    local function readText(value)
        if typeof(value) == "string" then
            local s = value:match("^%s*(.-)%s*$")
            return (s ~= "") and s or nil
        end
        if typeof(value) == "table" then
            for _, key in ipairs(REWARD_KEYS) do
                local s = readText(value[key])
                if s then return s end
            end
        end
        return nil
    end

    local function describe(...)
        local parts = {}
        for i = 1, select("#", ...) do
            local s = readText((select(i, ...)))
            if s then table.insert(parts, s) end
        end
        return table.concat(parts, " · ")
    end

    -- ── Bottom-right corner for the kit toast ────────────────────────────
    local toastGui = Instance.new("ScreenGui")
    toastGui.Name = "IndoVoiceWheelToast"
    toastGui.ResetOnSpawn = false
    toastGui.DisplayOrder = 9997
    toastGui.IgnoreGuiInset = true
    pcall(function() toastGui.Parent = game:GetService("CoreGui") end)
    if not toastGui.Parent then
        toastGui.Parent = lp:WaitForChild("PlayerGui")
    end

    local function notify(wheelLabel, text)
        if ctx.destroyed or not toastGui.Parent then return end
        Toast.show({
            ScreenGui = toastGui,
            Text = (text ~= "") and (wheelLabel .. " · " .. text) or wheelLabel,
            Variant = "success",
            Duration = DURATION,
            Size = UDim2.new(1, 0, 0, 44),
            StackAnchor = Vector2.new(1, 1),
            StackPosition = UDim2.new(1, -16, 1, -16),
            StackSize = UDim2.new(0, WIDTH, 0, 0),
        })
    end

    -- ── Hook both wheels ─────────────────────────────────────────────────
    task.spawn(function()
        local gre = ctx.ReplicatedStorage:WaitForChild("GameRemoteEvents", 15)
        if not gre then
            log("WheelToast: GameRemoteEvents not found", THEME.warn)
            return
        end

        for _, wheel in ipairs(WHEELS) do
            local remote = gre:FindFirstChild(wheel.remote)
            if remote and remote:IsA("RemoteEvent") then
                bind(remote.OnClientEvent, function(...)
                    if ctx.destroyed then return end
                    local text = describe(...)
                    log("Wheel: " .. wheel.label .. ((text ~= "") and (" -> " .. text) or ""),
                        THEME.accentGlow or THEME.accent)
                    notify(wheel.label, text)
                end)
                log("WheelToast: hooked " .. wheel.remote, THEME.dim)
            else
                log("WheelToast: " .. wheel.remote .. " not found", THEME.warn)
            end
        end
    end)

    -- Drop the corner ScreenGui on unload (ctx.bind connections are already
    -- cleaned up by ctx.destroyAll).
    local origDestroyAll = ctx.destroyAll
    if type(origDestroyAll) == "function" then
        ctx.destroyAll = function()
            pcall(function() toastGui:Destroy() end)
            origDestroyAll()
        end
    end
end
