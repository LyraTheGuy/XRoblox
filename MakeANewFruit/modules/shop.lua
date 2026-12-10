-- MakeANewFruit/modules/shop.lua
-- Seed shop automation: read the seed list from ReplicatedStorage.Assets.Seeds
-- and buy through ReplicatedStorage.Remotes.BuySeed:InvokeServer(seedName).
-- Safeguards: a picked-seed whitelist and a hard limit of buys per pass.

return function(ctx)
    local config = ctx.config
    local THEME = config.Theme
    local gui = ctx.gui
    local controls = gui.Controls.Shop
    local picker = gui.SeedPicker
    local Shop = {}

    local running = false
    local chosen = {}      -- lowercased seed name -> true
    local seedNames = {}   -- names found in Assets.Seeds, in order
    local limit = math.max(config.Shop.MinBuysPerPass, config.Shop.MaxBuysPerPass)
    local shopWarned = false

    for _, name in ipairs(config.Shop.SeedWhitelist or {}) do
        chosen[string.lower(tostring(name))] = true
    end

    local function setStatus(text, color)
        if gui.ShopStatus then
            gui.ShopStatus.Text = tostring(text)
            gui.ShopStatus.TextColor3 = color or THEME.dim
        end
    end

    local function buyEverySeed()
        return ctx.state.BuyAllSeeds and true or false
    end

    local function chosenCount()
        local count = 0
        for _ in pairs(chosen) do
            count = count + 1
        end
        return count
    end

    -- Keep config.Shop.SeedWhitelist in sync with the picker.
    local function syncWhitelist()
        local list = {}
        for _, name in ipairs(seedNames) do
            if chosen[string.lower(name)] then
                table.insert(list, name)
            end
        end
        config.Shop.SeedWhitelist = list
        return list
    end

    local function updateChosenLabel()
        local list = syncWhitelist()
        if not gui.SeedChosenLabel then
            return
        end
        if buyEverySeed() then
            picker.SetChosen(nil)
            gui.SeedChosenLabel.Text = "Buy Every Seed is ON. Limit per pass: " .. tostring(limit) .. "."
            return
        end
        picker.SetChosen(chosen)
        if #list == 0 then
            gui.SeedChosenLabel.Text = "Picked: none. Click a seed above."
        else
            gui.SeedChosenLabel.Text = "Picked (" .. tostring(#list) .. "): " .. table.concat(list, ", ")
        end
    end

    local function isAllowed(name)
        if buyEverySeed() then
            return true
        end
        return chosen[string.lower(tostring(name))] == true
    end

    function Shop.RefreshSeeds()
        local rows = ctx.getSeedRows()
        seedNames = {}
        for _, entry in ipairs(rows) do
            table.insert(seedNames, tostring(entry.Name))
        end
        picker.SetNames(seedNames)
        updateChosenLabel()
        if #seedNames == 0 then
            setStatus("No seeds found in ReplicatedStorage.Assets.Seeds", THEME.warn)
        else
            setStatus("Found " .. tostring(#seedNames) .. " seed(s)", THEME.dim)
        end
        return #seedNames
    end

    function Shop.BuyPass()
        if #seedNames == 0 then
            Shop.RefreshSeeds()
        end
        if #seedNames == 0 then
            setStatus("No seeds found in ReplicatedStorage.Assets.Seeds", THEME.warn)
            return 0
        end
        if not buyEverySeed() and chosenCount() == 0 then
            setStatus("Pick at least one seed in the picker first.", THEME.warn)
            return 0
        end

        -- The game can need its own shop panel open before it accepts a buy.
        if config.Shop.OpenShop and not ctx.openSeedShop() and not shopWarned then
            shopWarned = true
            setStatus("Shop did not open. The buy remote is still used.", THEME.warn)
        end

        local rows = ctx.getSeedRows()
        local bought = 0
        local failed = 0
        for _, entry in ipairs(rows) do
            if ctx.destroyed or bought >= limit then
                break
            end
            if not (running or ctx.state.AutoBuySeeds) then
                break
            end
            if isAllowed(entry.Name) then
                -- The game can close the panel after one buy, so it is
                -- checked again before every seed.
                if config.Shop.OpenShop then
                    ctx.openSeedShop()
                end
                local ok = ctx.buySeed(entry)
                if not ok then
                    task.wait(math.max(config.Shop.RetryDelay, 0.1))
                    if config.Shop.OpenShop then
                        ctx.openSeedShop()
                    end
                    ok = ctx.buySeed(entry)
                end
                if ok then
                    bought = bought + 1
                else
                    failed = failed + 1
                end
                task.wait(math.max(config.Shop.BuyDelay, 0.05))
            end
        end

        if bought > 0 then
            setStatus("Bought " .. tostring(bought) .. " seed(s) of the picked list. Limit " .. tostring(limit) .. " per pass.", THEME.success)
        elseif failed > 0 then
            setStatus("No seed bought. Open the seed shop or check your cash.", THEME.warn)
        else
            setStatus("No seed matched the picks. Limit " .. tostring(limit) .. " per pass.", THEME.warn)
        end
        return bought
    end

    local function loop()
        setStatus("Auto buy: ON", THEME.success)
        while running and not ctx.destroyed do
            pcall(Shop.BuyPass)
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
            if not buyEverySeed() and chosenCount() == 0 then
                setStatus("Pick at least one seed in the picker first.", THEME.warn)
                controls.AutoBuy.Set(false, false)
                ctx.state.AutoBuySeeds = false
                return
            end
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
        pcall(Shop.BuyPass)
        running = ctx.state.AutoBuySeeds
    end

    function Shop.Stop()
        running = false
        controls.AutoBuy.Set(false, false)
        ctx.state.AutoBuySeeds = false
    end

    function Shop.SetBuyAllSeeds(enabled)
        enabled = enabled and true or false
        ctx.state.BuyAllSeeds = enabled
        controls.BuyAllSeeds.Set(enabled, false)
        updateChosenLabel()
        setStatus(enabled and "Buy Every Seed: ON" or "Buy Every Seed: off", THEME.dim)
    end

    function Shop.SetLimit(value)
        limit = math.clamp(math.floor((tonumber(value) or limit) + 0.5),
            config.Shop.MinBuysPerPass, config.Shop.MaxBuysPerPassLimit)
        updateChosenLabel()
    end

    function Shop.Init()
        picker.OnToggle(function(name, selected)
            local key = string.lower(tostring(name))
            if selected then
                chosen[key] = true
            else
                chosen[key] = nil
            end
            updateChosenLabel()
        end)

        controls.MaxBuys.OnChanged(function(value) Shop.SetLimit(value) end)
        controls.BuyAllSeeds.OnChanged(function(value) Shop.SetBuyAllSeeds(value) end)
        controls.Refresh.Instance.MouseButton1Click:Connect(function() Shop.RefreshSeeds() end)
        controls.AutoBuy.OnChanged(function(value) Shop.SetAutoBuy(value) end)
        controls.BuyNow.Instance.MouseButton1Click:Connect(function() Shop.BuyNow() end)

        Shop.SetLimit(config.Shop.MaxBuysPerPass)
        Shop.RefreshSeeds()
    end

    ctx.registerCleanup(function() Shop.Stop() end)
    return Shop
end
