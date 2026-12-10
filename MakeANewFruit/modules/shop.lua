-- MakeANewFruit/modules/shop.lua
-- Seed shop automation: read the Seed Shop list, buy seeds, refresh the count.

return function(ctx)
    local config = ctx.config
    local THEME = config.Theme
    local gui = ctx.gui
    local controls = gui.Controls.Shop
    local Shop = {}

    local running = false

    local function setStatus(text, color)
        if gui.ShopStatus then
            gui.ShopStatus.Text = tostring(text)
            gui.ShopStatus.TextColor3 = color or THEME.dim
        end
    end

    local function isAllowed(name)
        if config.Shop.BuyAllSeeds then
            return true
        end
        local wanted = config.Shop.SeedWhitelist or {}
        for _, entry in ipairs(wanted) do
            if tostring(entry):lower() == tostring(name):lower() then
                return true
            end
        end
        return false
    end

    function Shop.RefreshCount()
        local rows = ctx.getSeedRows()
        if gui.SeedCountLabel then
            gui.SeedCountLabel.Text = "Seeds found: " .. tostring(#rows)
        end
        return #rows
    end

    function Shop.BuyAll()
        local rows = ctx.getSeedRows()
        if #rows == 0 then
            setStatus("Seed shop not open. Open the shop first.", THEME.warn)
            return 0
        end
        local bought = 0
        for _, entry in ipairs(rows) do
            if ctx.destroyed then
                break
            end
            if running or ctx.state.AutoBuySeeds then
                if isAllowed(entry.Name) then
                    if ctx.buySeed(entry) then
                        bought = bought + 1
                    end
                    task.wait(0.2)
                end
            else
                break
            end
        end
        if gui.SeedCountLabel then
            gui.SeedCountLabel.Text = "Seeds found: " .. tostring(#rows)
        end
        if bought > 0 then
            setStatus("Bought " .. tostring(bought) .. " seed(s)", THEME.success)
        else
            setStatus("No seed could be bought", THEME.warn)
        end
        return bought
    end

    local function loop()
        setStatus("Auto buy: ON", THEME.success)
        while running and not ctx.destroyed do
            pcall(Shop.BuyAll)
            task.wait(math.max(config.Shop.BuyInterval, 1))
        end
        if not ctx.destroyed then
            setStatus("Auto buy: off", THEME.dim)
        end
    end

    function Shop.SetAutoBuy(enabled)
        enabled = enabled and true or false
        ctx.state.AutoBuySeeds = enabled
        controls.AutoBuy.Set(enabled, false)
        if enabled then
            if running then
                return
            end
            running = true
            task.spawn(loop)
        else
            running = false
            setStatus("Auto buy: off", THEME.dim)
        end
    end

    function Shop.BuyNow()
        running = true
        pcall(Shop.BuyAll)
        running = ctx.state.AutoBuySeeds
    end

    function Shop.Stop()
        running = false
        controls.AutoBuy.Set(false, false)
        ctx.state.AutoBuySeeds = false
    end

    function Shop.Init()
        controls.AutoBuy.OnChanged(function(value) Shop.SetAutoBuy(value) end)
        controls.BuyNow.Instance.MouseButton1Click:Connect(function() Shop.BuyNow() end)
        Shop.RefreshCount()
    end

    ctx.registerCleanup(function() Shop.Stop() end)
    return Shop
end
