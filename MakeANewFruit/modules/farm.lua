-- MakeANewFruit/modules/farm.lua
-- Auto farm: tween travel to ripe fruit, harvest, then sell.
-- Movement uses ctx.travelTo (TweenService on the HumanoidRootPart at a
-- configurable studs/sec speed). There is no fly and no teleport.

return function(ctx)
    local config = ctx.config
    local THEME = config.Theme
    local gui = ctx.gui
    local controls = gui.Controls.Farm
    local Farm = {}

    local running = false
    local loopThread = nil

    local function setState(text, color)
        if gui.SetState then
            gui.SetState(text, color or THEME.text)
        end
    end

    local function updateSpeedTile()
        gui.Tiles.Speed.Text = tostring(math.floor(ctx.state.TweenSpeed + 0.5))
    end

    local lastReport = 0

    -- Says why there is nothing to farm, so a wrong game path is visible.
    local function farmProblem()
        local info = ctx.farmInfo and ctx.farmInfo()
        if not info then
            return "farm data not available"
        end
        if not info.Gardens then
            return "workspace.Gardens not found"
        end
        if not info.OwnGarden then
            return "own garden not found in workspace.Gardens"
        end
        if info.Plants == 0 then
            return "no plants in workspace.Plants." .. tostring(info.OwnGarden)
        end
        if info.Ripe == 0 then
            local text = tostring(info.Fruits) .. " fruit(s), none ripe"
            if info.FruitSample then
                text = text .. " | first spot " .. info.FruitSample
            end
            return text
        end
        return "no fruit found"
    end

    local function harvestCycle()
        local fruits = ctx.getRipeFruits(ctx.state.RipeOnly)
        if #fruits == 0 then
            if os.clock() - lastReport > 5 then
                lastReport = os.clock()
                ctx.log("Auto farm waiting: " .. farmProblem(), THEME.faint)
            end
            setState("WAITING", THEME.warn)
            task.wait(config.Farm.IdleWait)
            return false
        end

        local handled = 0
        for _, entry in ipairs(fruits) do
            if not running or ctx.destroyed then
                break
            end
            if handled >= config.Farm.MaxFruitsPerCycle then
                break
            end
            if entry.Position then
                local arrived = ctx.travelTo(entry.Position, ctx.state.TweenSpeed)
                if arrived then
                    task.wait(config.Farm.ClickDelay)
                    if ctx.harvest(entry) then
                        ctx.stats.Harvested = ctx.stats.Harvested + 1
                        gui.Tiles.Fruits.Text = tostring(ctx.stats.Harvested)
                    else
                        ctx.log("Could not pick '" .. tostring(entry.Fruit.Name) .. "' (the fruit did not change)", THEME.warn)
                    end
                    task.wait(config.Farm.HarvestDelay)
                end
                handled = handled + 1
            end
        end

        if handled > 0 then
            ctx.log("Harvested " .. tostring(handled) .. " fruit", THEME.success)
            setState("FARMING", THEME.success)
            return true
        end
        return false
    end

    local function loop()
        setState("FARMING", THEME.success)
        while running and not ctx.destroyed do
            local ok, harvested = pcall(harvestCycle)
            if not ok then
                -- A step that failed in the middle of a trip must not leave the
                -- character anchored and stuck.
                pcall(ctx.stopTravel)
                ctx.log("Farm error: " .. tostring(err), THEME.danger)
                task.wait(1)
            end
            -- Sell only after a pass that picked fruit, so the trip to the shop
            -- does not cancel every farm trip.
            if running and not ctx.destroyed and ctx.state.AutoSell and config.Farm.SellAfterCycle and ok and harvested then
                pcall(ctx.sellAll)
            end
            task.wait(0.2)
        end
        if not ctx.destroyed then
            setState(running and "FARMING" or "IDLE", running and THEME.success or THEME.text)
        end
    end

    function Farm.SetAutoFarm(enabled)
        enabled = enabled and true or false
        ctx.state.AutoFarm = enabled
        controls.AutoFarm.Set(enabled, false)
        if enabled then
            if running then
                return
            end
            running = true
            ctx.shouldTravel = function()
                return running and not ctx.destroyed
            end
            gui.Tiles.Speed.Text = tostring(math.floor(ctx.state.TweenSpeed + 0.5))
            ctx.log("Auto Farm: ON (tween " .. tostring(math.floor(ctx.state.TweenSpeed + 0.5)) .. " studs/sec)", THEME.success)
            loopThread = task.spawn(loop)
        else
            running = false
            ctx.shouldTravel = nil
            ctx.stopTravel()
            ctx.log("Auto Farm: OFF", THEME.warn)
            setState("IDLE", THEME.text)
        end
    end

    function Farm.SetAutoSell(enabled)
        ctx.state.AutoSell = enabled and true or false
        controls.AutoSell.Set(ctx.state.AutoSell, false)
        ctx.log("Auto Sell: " .. (ctx.state.AutoSell and "ON" or "OFF"), ctx.state.AutoSell and THEME.success or THEME.warn)
    end

    function Farm.SetRipeOnly(enabled)
        ctx.state.RipeOnly = enabled and true or false
        controls.RipeOnly.Set(ctx.state.RipeOnly, false)
        ctx.log("Ripe Fruit Only: " .. (ctx.state.RipeOnly and "ON" or "OFF"), THEME.dim)
    end

    function Farm.SetTweenSpeed(value)
        ctx.state.TweenSpeed = math.clamp(tonumber(value) or config.Farm.TweenSpeed, config.Farm.MinTweenSpeed, config.Farm.MaxTweenSpeed)
        controls.TweenSpeed.Set(ctx.state.TweenSpeed, false)
        updateSpeedTile()
        if not running then
            gui.Tiles.Speed.Text = tostring(math.floor(ctx.state.TweenSpeed + 0.5))
        end
    end

    function Farm.Stop()
        running = false
        ctx.shouldTravel = nil
        ctx.stopTravel()
        controls.AutoFarm.Set(false, false)
    end

    -- Sells right away, even when the Auto Sell cooldown is active.
    local function sellNow()
        local sold = ctx.sellAll(true)
        if sold then
            setState("SOLD", THEME.success)
        end
    end

    function Farm.Init()
        controls.SellNow.Instance.MouseButton1Click:Connect(sellNow)
        controls.AutoFarm.OnChanged(function(value) Farm.SetAutoFarm(value) end)
        controls.AutoSell.OnChanged(function(value) Farm.SetAutoSell(value) end)
        controls.RipeOnly.OnChanged(function(value) Farm.SetRipeOnly(value) end)
        controls.TweenSpeed.OnChanged(function(value) Farm.SetTweenSpeed(value) end)
        updateSpeedTile()
    end

    ctx.registerCleanup(function() Farm.Stop() end)
    return Farm
end
