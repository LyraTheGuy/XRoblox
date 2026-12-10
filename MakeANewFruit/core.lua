-- MakeANewFruit/core.lua
-- Shared context: services, state, character helpers, tween travel, world/GUI
-- lookups, cleanup. Every feature module receives this `ctx`.

return function(gui, config)
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local VirtualUser = game:GetService("VirtualUser")
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local lp = Players.LocalPlayer
    local THEME = config.Theme
    local paths = config.Paths

    local ctx = {
        gui = gui,
        config = config,
        destroyed = false,
        connections = {},
        cleanupHandlers = {},
        stats = { Harvested = 0, Sold = 0 },
        state = {
            AutoFarm = config.Farm.AutoFarm,
            AutoSell = config.Farm.AutoSell,
            RipeOnly = config.Farm.RipeOnly,
            TweenSpeed = config.Farm.TweenSpeed,
            AutoBuySeeds = config.Shop.AutoBuySeeds,
            BuyAllSeeds = config.Shop.BuyAllSeeds,
            AntiAfk = config.Misc.AntiAfk,
            AutoLounge = config.Misc.AutoLounge,
            WalkSpeed = config.Misc.WalkSpeed,
            WalkSpeedEnabled = config.Misc.WalkSpeedEnabled,
        },
        character = nil,
        humanoid = nil,
        originalWalkSpeed = 16,
    }

    --------------------------------------------------------------------------
    -- LOGGING
    --------------------------------------------------------------------------
    local function log(msg, color)
        local text = tostring(msg)
        print("[MakeANewFruit] " .. text)
        if gui and gui.SetStatus then
            gui.SetStatus(text, color or THEME.dim)
        end
    end
    ctx.log = log

    --------------------------------------------------------------------------
    -- CONNECTIONS / CLEANUP
    --------------------------------------------------------------------------
    local function bind(signal, fn)
        local ok, conn = pcall(function()
            return signal:Connect(fn)
        end)
        if ok and conn then
            table.insert(ctx.connections, conn)
            return conn
        end
        return nil
    end
    ctx.bind = bind

    function ctx.registerCleanup(fn)
        if type(fn) == "function" then
            table.insert(ctx.cleanupHandlers, fn)
        end
    end

    --------------------------------------------------------------------------
    -- CHARACTER
    --------------------------------------------------------------------------
    function ctx.getCharacter()
        return lp.Character
    end

    function ctx.getHumanoid()
        local char = lp.Character
        return char and char:FindFirstChildOfClass("Humanoid") or nil
    end

    function ctx.getRoot()
        local char = lp.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root and not root:IsA("BasePart") then
            return nil
        end
        return root
    end

    --------------------------------------------------------------------------
    -- TWEEN TRAVEL (no fly, no teleport)
    --------------------------------------------------------------------------
    ctx.travelTween = nil
    ctx.anchoredRoot = nil
    ctx.shouldTravel = nil -- modules can return false to cancel a trip early

    function ctx.stopTravel()
        if ctx.travelTween then
            pcall(function() ctx.travelTween:Cancel() end)
            ctx.travelTween = nil
        end
        if ctx.anchoredRoot then
            pcall(function() ctx.anchoredRoot.Anchored = false end)
            ctx.anchoredRoot = nil
        end
    end

    -- Moves the HumanoidRootPart toward `position` with TweenService.
    -- Duration = flat distance / speed (studs per second).
    -- The Y of the character is kept, so the walk stays on the ground plane.
    function ctx.travelTo(position, speed)
        local root = ctx.getRoot()
        if not root or not position or ctx.destroyed then
            return false
        end

        local speedValue = math.clamp(tonumber(speed) or config.Farm.TweenSpeed, 5, 300)
        local startPos = root.Position
        local flatStart = Vector3.new(startPos.X, 0, startPos.Z)
        local flatGoal = Vector3.new(position.X, 0, position.Z)
        local offset = flatGoal - flatStart
        local distance = offset.Magnitude

        if distance <= 1.5 then
            return true
        end

        local direction = offset.Unit
        local goal = CFrame.lookAt(Vector3.new(position.X, startPos.Y, position.Z), Vector3.new(position.X, startPos.Y, position.Z) + direction)

        ctx.stopTravel()

        pcall(function() root.Anchored = true end)
        ctx.anchoredRoot = root

        local duration = distance / speedValue
        local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = goal })
        ctx.travelTween = tween

        local finished = false
        tween.Completed:Once(function()
            finished = true
        end)
        tween:Play()

        local deadline = os.clock() + duration + 2
        while not finished and not ctx.destroyed and os.clock() < deadline do
            if ctx.shouldTravel and ctx.shouldTravel() == false then
                break
            end
            RunService.Heartbeat:Wait()
        end

        if not finished then
            pcall(function() tween:Cancel() end)
        end
        ctx.stopTravel()
        return finished
    end

    --------------------------------------------------------------------------
    -- POSITION HELPER
    --------------------------------------------------------------------------
    function ctx.getPosition(instance)
        if not instance then
            return nil
        end
        if instance:IsA("BasePart") then
            return instance.Position
        end
        local ok, pivot = pcall(function()
            return instance:GetPivot().Position
        end)
        if ok and pivot then
            return pivot
        end
        local part = instance:FindFirstChildWhichIsA("BasePart", true)
        if part then
            return part.Position
        end
        return nil
    end

    --------------------------------------------------------------------------
    -- GARDEN / PLANT / FRUIT LOOKUP
    --------------------------------------------------------------------------
    local function normalize(text)
        return tostring(text or ""):lower():gsub("^@", ""):gsub("^%s+", ""):gsub("%s+$", "")
    end
    ctx.normalize = normalize

    function ctx.getOwnGarden()
        local gardens = workspace:FindFirstChild(paths.Gardens)
        if not gardens then
            return nil
        end
        local names = { normalize(lp.Name), normalize(lp.DisplayName) }
        for _, garden in ipairs(gardens:GetChildren()) do
            local board = garden:FindFirstChild("OwnerBoard")
            local nameLabel = (board and board:FindFirstChild(paths.GardenOwnerLabel, true))
                or garden:FindFirstChild(paths.GardenOwnerLabel, true)
            if nameLabel and nameLabel:IsA("TextLabel") then
                local owner = normalize(nameLabel.Text)
                for _, name in ipairs(names) do
                    if name ~= "" and owner == name then
                        return garden
                    end
                end
            end
        end
        return nil
    end

    function ctx.getPlantList()
        local plantsRoot = workspace:FindFirstChild(paths.Plants)
        if not plantsRoot then
            return {}
        end
        local garden = ctx.getOwnGarden()
        local folder = garden and plantsRoot:FindFirstChild(garden.Name)
        if not folder then
            return {}
        end
        local list = {}
        for _, plant in ipairs(folder:GetChildren()) do
            table.insert(list, plant)
        end
        return list
    end

    function ctx.isRipe(fruit)
        if not fruit then
            return false
        end
        local ripeAt = fruit:GetAttribute(paths.RipeAttribute)
        if typeof(ripeAt) == "number" then
            return workspace:GetServerTimeNow() >= ripeAt
        end
        for _, attribute in ipairs({ "Ripe", "IsRipe", "Ready" }) do
            local value = fruit:GetAttribute(attribute)
            if typeof(value) == "boolean" then
                return value
            end
        end
        local plant = fruit.Parent and fruit.Parent.Parent
        local clockAt = plant and plant:GetAttribute("ClockAt")
        local clockSince = plant and plant:GetAttribute("ClockSince")
        local speed = plant and plant:GetAttribute("Speed")
        if typeof(clockAt) == "number" and typeof(clockSince) == "number" and typeof(speed) == "number" and speed > 0 then
            local growTime = (clockAt - clockSince) / speed
            return workspace:GetServerTimeNow() >= clockAt or growTime <= 0
        end
        return true
    end

    function ctx.getRipeFruits(ripeOnly)
        local results = {}
        for _, plant in ipairs(ctx.getPlantList()) do
            local fruits = plant:FindFirstChild(paths.FruitsFolder)
            if fruits then
                for _, fruit in ipairs(fruits:GetChildren()) do
                    if not ripeOnly or ctx.isRipe(fruit) then
                        table.insert(results, {
                            Fruit = fruit,
                            Plant = plant,
                            Position = ctx.getPosition(fruit) or ctx.getPosition(plant),
                        })
                    end
                end
            end
        end
        return results
    end

    --------------------------------------------------------------------------
    -- GUI CLICK HELPERS
    --------------------------------------------------------------------------
    function ctx.clickGuiButton(button)
        if not button or not button.Parent then
            return false
        end
        if type(firesignal) == "function" then
            pcall(firesignal, button.MouseButton1Click)
            pcall(firesignal, button.MouseButton1Down)
            pcall(firesignal, button.MouseButton1Up)
            pcall(firesignal, button.Activated)
            return true
        end
        local pos = button.AbsolutePosition
        local size = button.AbsoluteSize
        if size.X <= 0 or size.Y <= 0 then
            return false
        end
        local x = pos.X + size.X / 2
        local y = pos.Y + size.Y / 2
        local ok = pcall(function()
            VirtualInputManager:SendMouseMoveEvent(x, y, game)
            VirtualInputManager:SendMouseButtonEvent(x, y, 1, true, game, 1)
            task.wait(0.05)
            VirtualInputManager:SendMouseButtonEvent(x, y, 1, false, game, 1)
        end)
        return ok
    end

    local function screenGuiOf(object)
        local node = object
        while node and not node:IsA("ScreenGui") do
            node = node.Parent
        end
        return node
    end

    -- Sends one left click at a screen point. GUI windows under the point are
    -- hidden for the click, so the click reaches the world and not the hub.
    local function sendClick(x, y)
        local hidden = {}
        local playerGui = lp:FindFirstChild("PlayerGui")
        if playerGui then
            local ok = pcall(function()
                for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
                    local screenGui = screenGuiOf(object)
                    if screenGui and screenGui.Enabled and not table.find(hidden, screenGui) then
                        table.insert(hidden, screenGui)
                    end
                end
            end)
            if not ok and gui.ScreenGui and gui.ScreenGui.Enabled then
                table.insert(hidden, gui.ScreenGui)
            end
        end
        for _, screenGui in ipairs(hidden) do
            pcall(function() screenGui.Enabled = false end)
        end

        local sent = pcall(function()
            VirtualInputManager:SendMouseMoveEvent(x, y, game)
            VirtualInputManager:SendMouseButtonEvent(x, y, 1, true, game, 1)
            task.wait(0.05)
            VirtualInputManager:SendMouseButtonEvent(x, y, 1, false, game, 1)
        end)

        for _, screenGui in ipairs(hidden) do
            pcall(function() screenGui.Enabled = true end)
        end
        return sent
    end
    ctx.sendClick = sendClick

    -- Points the camera at `position`, so the target is on screen and can be
    -- clicked even when the camera looked the other way.
    function ctx.aimAt(position)
        if not position then
            return false
        end
        local camera = workspace.CurrentCamera
        if not camera then
            return false
        end
        local eye = camera.CFrame.Position
        local distance = (eye - position).Magnitude
        if distance < 1 then
            local root = ctx.getRoot()
            local from = root and root.Position or Vector3.new(position.X, position.Y + 4, position.Z + 6)
            eye = from + Vector3.new(0, 2, 0)
        end
        return pcall(function()
            camera.CFrame = CFrame.lookAt(eye, position)
        end)
    end

    function ctx.clickPart(part)
        if not part then
            return false
        end
        local camera = workspace.CurrentCamera
        if not camera then
            return false
        end
        ctx.aimAt(part.Position)
        task.wait(0.08)
        local point, onScreen = camera:WorldToViewportPoint(part.Position)
        if not onScreen then
            return false
        end
        return sendClick(point.X, point.Y)
    end

    --------------------------------------------------------------------------
    -- HARVEST
    -- In this game a fruit is picked with a click on it, or with the E key when
    -- a prompt shows. Each method is tried in turn and the next method only runs
    -- when the fruit is still there, so the farm sends the input the game wants.
    --------------------------------------------------------------------------
    function ctx.fruitGone(instance, timeout)
        if not instance then
            return true
        end
        local deadline = os.clock() + (tonumber(timeout) or 0.5)
        while os.clock() < deadline and not ctx.destroyed do
            if not instance.Parent then
                return true
            end
            task.wait(0.05)
        end
        return instance.Parent == nil
    end

    function ctx.harvest(entry)
        local instance = entry and (entry.Fruit or entry) or nil
        if not instance or not instance.Parent then
            return false
        end
        local timeout = tonumber(config.Farm.HarvestTimeout) or 0.5

        local function try(fn)
            local ok = pcall(fn)
            if not ok then
                return false
            end
            return ctx.fruitGone(instance, timeout)
        end

        local prompt = instance:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not prompt and instance.Parent then
            prompt = instance.Parent:FindFirstChildWhichIsA("ProximityPrompt", true)
        end

        -- 1. The prompt itself (executor helper, then the client input hold).
        if prompt then
            if type(fireproximityprompt) == "function" then
                if try(function() fireproximityprompt(prompt) end) then
                    return true
                end
            end
            if try(function()
                prompt:InputHoldBegin()
                task.wait(math.max(tonumber(prompt.HoldDuration) or 0.1, 0.1))
                prompt:InputHoldEnd()
            end) then
                return true
            end
        end

        -- 2. The click detector on the fruit.
        local detector = instance:FindFirstChildWhichIsA("ClickDetector", true)
        if not detector and instance.Parent then
            detector = instance.Parent:FindFirstChildWhichIsA("ClickDetector", true)
        end
        if detector and type(fireclickdetector) == "function" then
            if try(function() fireclickdetector(detector) end) then
                return true
            end
        end

        -- 3. A real mouse click on the fruit (camera aimed at it).
        local part = instance:IsA("BasePart") and instance or instance:FindFirstChildWhichIsA("BasePart", true)
        if part then
            if try(function() ctx.clickPart(part) end) then
                return true
            end
        end

        -- 4. A real E key press, the same as a player pressing E on the prompt.
        local key = (prompt and prompt.KeyboardKeyCode) or config.Farm.HarvestKey
        if key then
            if try(function()
                VirtualInputManager:SendKeyEvent(true, key, false, game)
                task.wait(0.08)
                VirtualInputManager:SendKeyEvent(false, key, false, game)
            end) then
                return true
            end
        end

        return false
    end

    --------------------------------------------------------------------------
    -- SELL ALL
    --------------------------------------------------------------------------
    function ctx.findSellButton()
        local playerGui = lp:FindFirstChild("PlayerGui")
        if not playerGui then
            return nil
        end
        for _, item in ipairs(playerGui:GetDescendants()) do
            if (item:IsA("TextButton") or item:IsA("ImageButton")) and item.Visible then
                local text = (tostring(item.Name) .. " " .. tostring(item.Text or "")):lower()
                if text:find("sell") then
                    return item
                end
            end
        end
        return nil
    end

    function ctx.findSellPrompt()
        for _, item in ipairs(workspace:GetDescendants()) do
            if item:IsA("ProximityPrompt") then
                local text = (tostring(item.Name) .. " " .. tostring(item.ActionText or "") .. " " .. tostring(item.ObjectText or "")):lower()
                if text:find("sell") then
                    return item
                end
            end
        end
        return nil
    end

    local lastSell = 0

    function ctx.sellAll()
        if ctx.destroyed then
            return false
        end
        if os.clock() - lastSell < config.Farm.SellDelay then
            return false
        end
        lastSell = os.clock()

        local button = ctx.findSellButton()
        if button then
            ctx.clickGuiButton(button)
            ctx.stats.Sold = ctx.stats.Sold + 1
            log("Sell: clicked '" .. tostring(button.Name) .. "'", THEME.success)
            return true
        end

        local prompt = ctx.findSellPrompt()
        if prompt then
            local parent = prompt.Parent
            local position = ctx.getPosition(parent)
            if position then
                ctx.travelTo(position, ctx.state.TweenSpeed)
            end
            if type(fireproximityprompt) == "function" then
                pcall(fireproximityprompt, prompt)
            else
                pcall(function() prompt:InputHoldBegin() end)
                task.wait(math.max(tonumber(prompt.HoldDuration) or 0.1, 0.1))
                pcall(function() prompt:InputHoldEnd() end)
            end
            ctx.stats.Sold = ctx.stats.Sold + 1
            log("Sell: fired prompt '" .. tostring(prompt.Name) .. "'", THEME.success)
            return true
        end

        log("Sell: no sell button or prompt found", THEME.warn)
        return false
    end

    --------------------------------------------------------------------------
    -- SEED SHOP
    -- Seed names come from ReplicatedStorage.Assets.Seeds. Buying calls the
    -- BuySeed RemoteFunction, so the shop window does not need to be open.
    --------------------------------------------------------------------------
    local function resolvePath(root, pathList)
        local node = root
        for _, name in ipairs(pathList or {}) do
            node = node and node:FindFirstChild(name)
            if not node then
                return nil
            end
        end
        return node
    end

    local function getSeedAssets()
        return resolvePath(ReplicatedStorage, paths.SeedAssets)
    end
    ctx.getSeedAssets = getSeedAssets

    local function getBuyRemote()
        return resolvePath(ReplicatedStorage, paths.SeedRemote)
    end
    ctx.getBuyRemote = getBuyRemote

    local function getSeedListGui()
        return resolvePath(lp:FindFirstChild("PlayerGui"), paths.SeedShopGui)
    end
    ctx.getSeedListGui = getSeedListGui

    function ctx.getSeedNames()
        local names = {}
        local assets = getSeedAssets()
        if assets then
            for _, seed in ipairs(assets:GetChildren()) do
                table.insert(names, seed.Name)
            end
        end
        return names
    end

    function ctx.getSeedRows()
        local rows = {}
        local assets = getSeedAssets()
        if assets then
            for _, seed in ipairs(assets:GetChildren()) do
                table.insert(rows, { Name = seed.Name, Seed = seed })
            end
        end
        if #rows > 0 then
            return rows
        end

        -- Fallback: the Seed Shop list inside PlayerGui.
        local list = getSeedListGui()
        if not list then
            return rows
        end
        for _, row in ipairs(list:GetChildren()) do
            if row:IsA("GuiObject") then
                table.insert(rows, { Name = row.Name, Row = row })
            end
        end
        return rows
    end

    function ctx.buySeed(entry)
        if not entry then
            return false
        end

        local name = entry.Name
        local remote = getBuyRemote()
        if name and remote then
            local ok = pcall(function()
                remote:InvokeServer(name)
            end)
            if ok then
                log("Seed: bought '" .. tostring(name) .. "' via BuySeed remote", THEME.success)
                return true
            end
        end

        -- Fallback: click the Seed Shop row.
        local row = entry.Row
        if not row then
            return false
        end
        local target = row:FindFirstChildWhichIsA("TextButton", true) or row:FindFirstChildWhichIsA("ImageButton", true)
        if target and target.Visible then
            return ctx.clickGuiButton(target)
        end
        if row:IsA("TextButton") or row:IsA("ImageButton") then
            return ctx.clickGuiButton(row)
        end
        return false
    end

    --------------------------------------------------------------------------
    -- CHARACTER TRACKING
    --------------------------------------------------------------------------
    function ctx.applyWalkSpeed()
        local humanoid = ctx.getHumanoid()
        if humanoid then
            local speed = ctx.state.WalkSpeedEnabled and ctx.state.WalkSpeed or ctx.originalWalkSpeed
            pcall(function() humanoid.WalkSpeed = speed end)
        end
    end

    local function handleCharacter(char)
        if not char then
            return
        end
        ctx.character = char
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        ctx.humanoid = humanoid
        if humanoid then
            ctx.originalWalkSpeed = humanoid.WalkSpeed
        end
        task.delay(0.5, function()
            if ctx.destroyed then
                return
            end
            ctx.applyWalkSpeed()
        end)
    end

    task.spawn(function()
        local char = lp.Character or lp.CharacterAdded:Wait()
        handleCharacter(char)
    end)
    bind(lp.CharacterAdded, handleCharacter)

    --------------------------------------------------------------------------
    -- WINDOW CHROME: DRAG, MINIMIZE, HIDE KEY
    --------------------------------------------------------------------------
    do
        local dragConn
        bind(gui.DragHit.InputBegan, function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local startPos = gui.Main.Position
            local startMouse = input.Position
            if dragConn then
                pcall(function() dragConn:Disconnect() end)
            end
            dragConn = UserInputService.InputChanged:Connect(function(changed)
                if changed.UserInputType ~= Enum.UserInputType.MouseMovement and changed.UserInputType ~= Enum.UserInputType.Touch then
                    return
                end
                local delta = changed.Position - startMouse
                gui.Main.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end)
        end)
        bind(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if dragConn then
                    pcall(function() dragConn:Disconnect() end)
                    dragConn = nil
                end
            end
        end)
    end

    local minimizedButton
    local function setMinimized(minimized)
        if minimized then
            gui.Canvas.Visible = false
            if not minimizedButton then
                minimizedButton = Instance.new("TextButton")
                minimizedButton.Name = "MakeANewFruit_Min"
                minimizedButton.Size = UDim2.fromOffset(52, 52)
                minimizedButton.Position = UDim2.new(1, -68, 1, -68)
                minimizedButton.BackgroundColor3 = THEME.panel
                minimizedButton.Text = "MF"
                minimizedButton.TextColor3 = THEME.accent
                minimizedButton.Font = Enum.Font.GothamBold
                minimizedButton.TextSize = 14
                minimizedButton.AutoButtonColor = false
                minimizedButton.BorderSizePixel = 0
                minimizedButton.Parent = gui.ScreenGui
                gui.Corner(minimizedButton, UDim.new(1, 0))
                gui.Stroke(minimizedButton, THEME.accent, 1, 0.5)
                gui.Glow(minimizedButton, THEME.glow, 3, 0.85)
                bind(minimizedButton.MouseButton1Click, function()
                    setMinimized(false)
                end)
            end
            minimizedButton.Visible = true
        else
            if minimizedButton then
                minimizedButton.Visible = false
            end
            gui.Canvas.Visible = true
        end
    end
    bind(gui.MinBtn.MouseButton1Click, function() setMinimized(true) end)

    bind(UserInputService.InputBegan, function(input, gameProcessed)
        if gameProcessed then
            return
        end
        if input.KeyCode == config.Keys.HideUI then
            gui.Canvas.Visible = not gui.Canvas.Visible
        end
    end)

    --------------------------------------------------------------------------
    -- DESTROY ALL
    --------------------------------------------------------------------------
    local function destroyAll()
        if ctx.destroyed then
            return
        end
        ctx.destroyed = true
        log("Unloading MakeANewFruit...", THEME.danger)

        ctx.state.AutoFarm = false
        ctx.state.AutoSell = false
        ctx.state.AutoBuySeeds = false
        ctx.state.AntiAfk = false
        ctx.state.AutoLounge = false
        ctx.state.WalkSpeedEnabled = false

        pcall(ctx.stopTravel)

        local humanoid = ctx.getHumanoid()
        if humanoid then
            pcall(function() humanoid.WalkSpeed = ctx.originalWalkSpeed or 16 end)
        end

        for index = #ctx.cleanupHandlers, 1, -1 do
            pcall(ctx.cleanupHandlers[index])
        end

        for _, conn in ipairs(ctx.connections) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(ctx.connections)

        pcall(function() gui.Destroy() end)

        _G.MAKEANEWFRUIT_RUNNING = nil
        _G.__MakeANewFruit_Destroy = nil
        print("[MakeANewFruit] Unloaded.")
    end
    ctx.destroyAll = destroyAll
    _G.__MakeANewFruit_Destroy = destroyAll

    bind(gui.CloseBtn.MouseButton1Click, function() ctx.destroyAll() end)

    log("MakeANewFruit loaded", THEME.accent2)
    return ctx
end
