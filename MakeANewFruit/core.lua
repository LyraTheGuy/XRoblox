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
    -- SHOP POSITION / TRAVEL
    -- Buy and sell can need the character near the shop, so the shop object is
    -- found once in the workspace and reached with the same tween travel as
    -- the farm. There is no teleport.
    --------------------------------------------------------------------------
    local shopTarget = nil
    local lastShopScan = 0

    function ctx.findShop(force)
        if shopTarget then
            return shopTarget
        end
        -- The world can load late, so a miss is retried, but not every pass.
        local now = os.clock()
        if not force and now - lastShopScan < 10 then
            return nil
        end
        lastShopScan = now
        local keywords = (config.Travel and config.Travel.ShopKeywords) or { "shop" }
        local root = ctx.getRoot()
        local from = root and root.Position or Vector3.new()
        local best, bestRank, bestDistance = nil, math.huge, math.huge
        local queue = { { workspace, 0 } }
        local index = 1
        local visited = 0
        while index <= #queue and visited < 5000 do
            local entry = queue[index]
            index = index + 1
            local node, depth = entry[1], entry[2]
            visited = visited + 1
            if node ~= workspace then
                local name = normalize(node.Name)
                for rank, keyword in ipairs(keywords) do
                    if string.find(name, normalize(keyword), 1, true) then
                        local position = nil
                        if node:IsA("BasePart") or node:IsA("Model") then
                            position = ctx.getPosition(node)
                        end
                        if position then
                            local distance = (position - from).Magnitude
                            if rank < bestRank or (rank == bestRank and distance < bestDistance) then
                                best = { Instance = node, Position = position, Name = node:GetFullName() }
                                bestRank = rank
                                bestDistance = distance
                            end
                        end
                        break
                    end
                end
            end
            if depth < 4 then
                for _, child in ipairs(node:GetChildren()) do
                    if child:IsA("Model") or child:IsA("BasePart") or child:IsA("Folder") then
                        table.insert(queue, { child, depth + 1 })
                    end
                end
            end
        end
        shopTarget = best
        return shopTarget
    end

    -- Moves near the shop and returns true when the character is close.
    function ctx.gotoShop()
        if ctx.destroyed or not (config.Travel and config.Travel.ToShop) then
            return false
        end
        local root = ctx.getRoot()
        if not root then
            return false
        end
        local target = ctx.findShop()
        if not target or not target.Position then
            return false
        end
        local stop = tonumber(config.Travel.ShopDistance) or 12
        local here = Vector3.new(root.Position.X, 0, root.Position.Z)
        local there = Vector3.new(target.Position.X, 0, target.Position.Z)
        local offset = there - here
        local distance = offset.Magnitude
        if distance <= stop then
            return true
        end
        local goal = here + offset.Unit * (distance - stop)
        return ctx.travelTo(Vector3.new(goal.X, root.Position.Y, goal.Z), ctx.state.TweenSpeed)
    end

    --------------------------------------------------------------------------
    -- GARDEN / PLANT / FRUIT LOOKUP
    --------------------------------------------------------------------------
    local function normalize(text)
        return tostring(text or ""):lower():gsub("^@", ""):gsub("^%s+", ""):gsub("%s+$", "")
    end
    ctx.normalize = normalize

    local function nameMatches(text, names)
        local value = normalize(text)
        if value == "" then
            return false
        end
        for _, name in ipairs(names) do
            if name ~= "" and (value == name or string.find(value, name, 1, true) ~= nil) then
                return true
            end
        end
        return false
    end

    local function findFolderCaseInsensitive(root, name)
        local wanted = normalize(name)
        if wanted == "" then
            return nil
        end
        local direct = root:FindFirstChild(name)
        if direct then
            return direct
        end
        for _, child in ipairs(root:GetChildren()) do
            if normalize(child.Name) == wanted then
                return child
            end
        end
        return nil
    end
    ctx.findFolderCaseInsensitive = findFolderCaseInsensitive

    -- The own garden is found through several routes, because builds differ:
    -- owner board label, a value object on the board, a garden attribute, the
    -- garden name, and finally the only garden when it has no owner board.
    function ctx.getOwnGarden()
        local gardens = workspace:FindFirstChild(paths.Gardens)
        if not gardens then
            return nil
        end
        local names = { normalize(lp.Name), normalize(lp.DisplayName) }
        local children = gardens:GetChildren()

        for _, garden in ipairs(children) do
            local board = garden:FindFirstChild("OwnerBoard")
            local nameLabel = (board and board:FindFirstChild(paths.GardenOwnerLabel, true))
                or garden:FindFirstChild(paths.GardenOwnerLabel, true)
            if nameLabel and nameLabel:IsA("TextLabel") and nameMatches(nameLabel.Text, names) then
                return garden
            end
            local ownerValue = board and board:FindFirstChildWhichIsA("ValueBase", true)
            if ownerValue then
                local value = ownerValue.Value
                if typeof(value) == "Instance" then
                    if value == lp then
                        return garden
                    end
                elseif typeof(value) == "number" then
                    if value == lp.UserId then
                        return garden
                    end
                elseif typeof(value) == "string" and nameMatches(value, names) then
                    return garden
                end
            end
        end

        for _, garden in ipairs(children) do
            for _, attribute in ipairs({ "Owner", "OwnerName", "OwnerUserId", "UserId" }) do
                local value = garden:GetAttribute(attribute)
                if typeof(value) == "number" and value == lp.UserId then
                    return garden
                elseif typeof(value) == "string" and nameMatches(value, names) then
                    return garden
                end
            end
        end

        for _, garden in ipairs(children) do
            if nameMatches(garden.Name, names) then
                return garden
            end
        end

        -- Only one garden, and it has no board: it must be this player's.
        if #children == 1 and not children[1]:FindFirstChild("OwnerBoard") then
            return children[1]
        end
        return nil
    end

    function ctx.getPlantList()
        local plantsRoot = workspace:FindFirstChild(paths.Plants)
        if not plantsRoot then
            return {}
        end
        local folder = nil
        local garden = ctx.getOwnGarden()
        if garden then
            folder = plantsRoot:FindFirstChild(garden.Name)
                or findFolderCaseInsensitive(plantsRoot, garden.Name)
        end
        if not folder then
            folder = findFolderCaseInsensitive(plantsRoot, lp.Name)
                or findFolderCaseInsensitive(plantsRoot, lp.DisplayName)
        end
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

    local function fruitsFolderOf(plant)
        local folder = plant:FindFirstChild(paths.FruitsFolder)
        if folder then
            return folder
        end
        for _, child in ipairs(plant:GetChildren()) do
            if child:IsA("Folder") and string.find(normalize(child.Name), "fruit", 1, true) then
                return child
            end
        end
        return nil
    end
    ctx.fruitsFolderOf = fruitsFolderOf

    function ctx.getRipeFruits(ripeOnly)
        local results = {}
        for _, plant in ipairs(ctx.getPlantList()) do
            local fruits = fruitsFolderOf(plant)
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

    -- The attributes of one instance as a short text, for the debug output.
    local function attributeSummary(instance, limit)
        if not instance then
            return ""
        end
        local parts = {}
        for name, value in pairs(instance:GetAttributes()) do
            table.insert(parts, tostring(name) .. "=" .. tostring(value))
        end
        table.sort(parts)
        local shown = {}
        for index = 1, math.min(#parts, limit or 6) do
            shown[index] = parts[index]
        end
        if #parts > (limit or 6) then
            table.insert(shown, "... " .. tostring(#parts - (limit or 6)) .. " more")
        end
        if #shown == 0 then
            return "(no attributes)"
        end
        return table.concat(shown, ", ")
    end
    ctx.attributeSummary = attributeSummary

    -- A short report of what the farm can see. The farm prints it while it
    -- waits, so a wrong path shows a reason instead of silence.
    function ctx.farmInfo()
        local gardens = workspace:FindFirstChild(paths.Gardens)
        local garden = ctx.getOwnGarden()
        local plants = ctx.getPlantList()
        local fruits = 0
        local ripe = 0
        local fruitSample = nil
        local plantSample = nil
        for _, plant in ipairs(plants) do
            if not plantSample then
                plantSample = tostring(plant.Name) .. ": " .. attributeSummary(plant, 6)
            end
            local folder = fruitsFolderOf(plant)
            if folder then
                for _, fruit in ipairs(folder:GetChildren()) do
                    fruits = fruits + 1
                    if not fruitSample then
                        fruitSample = tostring(fruit.Name) .. ": " .. attributeSummary(fruit, 8)
                    end
                    if ctx.isRipe(fruit) then
                        ripe = ripe + 1
                    end
                end
            end
        end
        return {
            Gardens = gardens ~= nil,
            OwnGarden = garden and garden.Name or nil,
            Plants = #plants,
            Fruits = fruits,
            Ripe = ripe,
            FruitSample = fruitSample,
            PlantSample = plantSample,
        }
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

    -- One click on a part. The camera is aimed at the part first, so when the
    -- part is off screen the click goes to the middle of the view (where the
    -- aimed camera puts it) instead of failing.
    function ctx.clickPart(part)
        if not part then
            return false
        end
        local camera = workspace.CurrentCamera
        if not camera then
            return false
        end
        ctx.aimAt(part.Position)
        RunService.RenderStepped:Wait()
        local point, onScreen = camera:WorldToViewportPoint(part.Position)
        if onScreen then
            return sendClick(point.X, point.Y)
        end
        local viewport = camera.ViewportSize
        return sendClick(viewport.X / 2, viewport.Y / 2)
    end

    --------------------------------------------------------------------------
    -- HARVEST
    -- The game picks a fruit with a click on it, or with the E key when a
    -- prompt shows. What happens after a pick is not the same in every build:
    -- the fruit can be deleted, the model can stay and the plant grows a new
    -- one, or the game can set a flag on it. So a pick counts as done when any
    -- of these changes is seen, and the check stops at the first change.
    --------------------------------------------------------------------------
    local function fruitFolderOf(instance)
        local node = instance
        while node and node ~= workspace do
            if node.Name == paths.FruitsFolder then
                return node
            end
            node = node.Parent
        end
        return nil
    end

    local function attributeSnapshot(instance)
        local copy = {}
        for name, value in pairs(instance:GetAttributes()) do
            copy[name] = value
        end
        return copy
    end

    -- True when the fruit shows a change that means it was picked.
    -- `wasRipe` = the fruit was ripe before the input was sent.
    function ctx.isPicked(instance, origin, before, wasRipe)
        if not instance then
            return true
        end
        if not instance.Parent then
            return true
        end
        if origin and origin.Parent and not instance:IsDescendantOf(origin) then
            return true
        end
        for _, name in ipairs({ "Picked", "Harvested", "Collected", "IsPicked" }) do
            if instance:GetAttribute(name) == true then
                return true
            end
        end
        if wasRipe and not ctx.isRipe(instance) then
            return true
        end
        if before then
            for name, value in pairs(instance:GetAttributes()) do
                if before[name] == nil then
                    return true
                end
                local old = before[name]
                if typeof(old) ~= typeof(value) or old ~= value then
                    return true
                end
            end
        end
        return false
    end

    -- Waits (one frame at a time, up to `timeout`) for the pick to show.
    function ctx.waitPicked(instance, origin, before, wasRipe, timeout)
        local deadline = os.clock() + (tonumber(timeout) or 0.25)
        while not ctx.destroyed do
            if ctx.isPicked(instance, origin, before, wasRipe) then
                return true
            end
            if os.clock() >= deadline then
                break
            end
            RunService.Heartbeat:Wait()
        end
        return ctx.isPicked(instance, origin, before, wasRipe)
    end

    -- Keep the method that worked last time, so the next fruit tries it first.
    ctx.harvestMethod = nil

    function ctx.harvest(entry)
        local instance = entry and (entry.Fruit or entry) or nil
        if not instance or not instance.Parent then
            return false
        end

        local timeout = tonumber(config.Farm.HarvestTimeout) or 0.25
        local origin = fruitFolderOf(instance)
        local before = attributeSnapshot(instance)
        local wasRipe = ctx.isRipe(instance)

        local prompt = instance:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not prompt then
            local parent = instance.Parent
            prompt = parent and parent:FindFirstChildWhichIsA("ProximityPrompt", true) or nil
        end
        local detector = instance:FindFirstChildWhichIsA("ClickDetector", true)
        if not detector then
            local parent = instance.Parent
            detector = parent and parent:FindFirstChildWhichIsA("ClickDetector", true) or nil
        end

        local methods = {}

        -- 1. A real mouse click on the fruit, with the camera aimed at it.
        methods.click = function()
            local part = instance:IsA("BasePart") and instance
                or instance:FindFirstChildWhichIsA("BasePart", true)
            if not part then
                error("no part")
            end
            ctx.clickPart(part)
        end

        -- 2. A real key press, the same as a player pressing E on the prompt.
        methods.key = function()
            local key = (prompt and prompt.KeyboardKeyCode) or config.Farm.HarvestKey
            if not key then
                error("no key")
            end
            VirtualInputManager:SendKeyEvent(true, key, false, game)
            task.wait(0.05)
            VirtualInputManager:SendKeyEvent(false, key, false, game)
        end

        -- 3. Hold the prompt the way the game expects.
        methods.prompt = function()
            if not prompt then
                error("no prompt")
            end
            prompt:InputHoldBegin()
            task.wait(math.max(tonumber(prompt.HoldDuration) or 0.1, 0.1))
            prompt:InputHoldEnd()
        end

        -- 4. Executor helpers and the click detector.
        methods.fireprompt = function()
            if not prompt or type(fireproximityprompt) ~= "function" then
                error("no helper")
            end
            fireproximityprompt(prompt)
        end

        methods.detector = function()
            if not detector or type(fireclickdetector) ~= "function" then
                error("no helper")
            end
            fireclickdetector(detector)
        end

        local order = { "click", "key", "prompt", "fireprompt", "detector" }

        local function attempt(name)
            local ok = pcall(methods[name])
            if not ok then
                return false
            end
            if ctx.waitPicked(instance, origin, before, wasRipe, timeout) then
                ctx.harvestMethod = name
                return true
            end
            return false
        end

        -- The method that worked on the last fruit goes first.
        if ctx.harvestMethod and attempt(ctx.harvestMethod) then
            return true
        end

        for _, name in ipairs(order) do
            if not ctx.destroyed and name ~= ctx.harvestMethod then
                if attempt(name) then
                    return true
                end
            end
            if ctx.destroyed then
                break
            end
        end

        return false
    end

    -- Follows a list of child names, e.g. { "Remotes", "SellFruits" }.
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

    -- Sell all fruit. The game sells through Remotes.SellFruits with
    -- ("All", false, false) and answers (true, message, count, coins).
    -- A UI button or a sell prompt is only the fallback.
    -- `force` skips the cooldown, for the Sell Now button.
    function ctx.sellAll(force)
        if ctx.destroyed then
            return false
        end
        if not force and os.clock() - lastSell < config.Farm.SellDelay then
            return false
        end
        lastSell = os.clock()

        -- Sell near the shop, like a player would.
        if config.Travel and config.Travel.ToShop then
            ctx.gotoShop()
        end

        local remote = resolvePath(ReplicatedStorage, paths.SellRemote)
        if remote and (remote:IsA("RemoteFunction") or remote:IsA("RemoteEvent")) then
            local args = config.Farm.SellArgs or { "All", false, false }
            local ok, success, message, count, coins = pcall(function()
                return remote:InvokeServer(table.unpack(args))
            end)
            if ok and success ~= false then
                local soldCount = tonumber(count) or 0
                local earned = tonumber(coins) or 0
                if soldCount > 0 then
                    ctx.stats.Sold = ctx.stats.Sold + soldCount
                    log("Sell: " .. tostring(soldCount) .. " fruit for " .. tostring(earned) .. " coins", THEME.success)
                else
                    log("Sell: " .. tostring(message or "nothing to sell"), THEME.dim)
                end
                return soldCount > 0
            end
            log("Sell remote failed, trying the UI", THEME.warn)
        end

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
    -- Seed names come from ReplicatedStorage.Assets.Seeds. Buying opens the
    -- game's shop panel first, then calls the BuySeed RemoteFunction. A shop
    -- row click is the fallback when the remote refuses.
    --------------------------------------------------------------------------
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

    --------------------------------------------------------------------------
    -- SEED SHOP WINDOW
    -- Some builds only accept a seed buy while their own shop panel is open,
    -- so a buy opens the panel first.
    --------------------------------------------------------------------------
    local function seedShopScreens()
        local list = {}
        local playerGui = lp:FindFirstChild("PlayerGui")
        if not playerGui then
            return list
        end
        local wanted = normalize(paths.SeedShopGui and paths.SeedShopGui[1] or "SeedShop")
        for _, item in ipairs(playerGui:GetChildren()) do
            if item:IsA("ScreenGui") then
                local name = normalize(item.Name)
                if name == wanted or string.find(name, "seed", 1, true) then
                    table.insert(list, item)
                end
            end
        end
        return list
    end
    ctx.seedShopScreens = seedShopScreens

    -- The game opens a shop window through Remotes.OpenShop OnClientEvent,
    -- with the shop name as the argument, e.g. "Seeds". firesignal runs the
    -- local listener the same way the game's own button does. This is the only
    -- way the hub opens the shop: no GUI flags and no button clicks, so a
    -- second fire cannot close the panel by mistake.
    function ctx.openShop(shopName)
        local remote = resolvePath(ReplicatedStorage, paths.OpenShopRemote)
        if not remote then
            return false
        end
        local name = shopName or "Seeds"
        if type(firesignal) == "function" then
            local ok = pcall(firesignal, remote.OnClientEvent, name)
            if ok then
                return true
            end
        end
        local ok = pcall(function()
            remote.OnClientEvent:Fire(name)
        end)
        return ok
    end

    function ctx.openSeedShop()
        return ctx.openShop("Seeds")
    end

    -- Finds the Buy button of one seed inside the open shop panel.
    local function panelBuyButton(name)
        local wanted = normalize(name)
        if wanted == "" then
            return nil
        end
        for _, screen in ipairs(seedShopScreens()) do
            if screen.Enabled then
                for _, item in ipairs(screen:GetDescendants()) do
                    if normalize(item.Name) == wanted then
                        local node = item
                        local depth = 0
                        while node and node ~= screen and depth < 4 do
                            for _, child in ipairs(node:GetDescendants()) do
                                if child:IsA("TextButton") or child:IsA("ImageButton") then
                                    local text = (tostring(child.Name) .. " " .. tostring(child.Text or "")):lower()
                                    if string.find(text, "buy", 1, true) or string.find(text, "purchase", 1, true) then
                                        return child
                                    end
                                end
                            end
                            node = node.Parent
                            depth = depth + 1
                        end
                    end
                end
            end
        end
        return nil
    end

    function ctx.buySeed(entry)
        if not entry then
            return false
        end
        local name = entry.Name
        if not name then
            return false
        end

        local remote = getBuyRemote()
        if remote then
            local ok, result = pcall(function()
                return remote:InvokeServer(name)
            end)
            if ok and result ~= false then
                log("Seed: bought '" .. tostring(name) .. "' via BuySeed remote", THEME.success)
                return true
            end
        end

        -- Fallback: click the seed row or its Buy button in the shop panel.
        local row = entry.Row or panelBuyButton(name)
        local target = nil
        if row then
            if row:IsA("TextButton") or row:IsA("ImageButton") then
                target = row
            else
                target = row:FindFirstChildWhichIsA("TextButton", true)
                    or row:FindFirstChildWhichIsA("ImageButton", true)
            end
        end
        if target and target.Visible then
            if ctx.clickGuiButton(target) then
                log("Seed: bought '" .. tostring(name) .. "' with a shop click", THEME.success)
                return true
            end
        end
        log("Seed: buy failed for '" .. tostring(name) .. "'", THEME.warn)
        return false
    end

    --------------------------------------------------------------------------
    -- DEBUG
    -- Prints the real game structure to the output window, so the paths in
    -- config.lua can be checked against the game and not guessed.
    --------------------------------------------------------------------------
    function ctx.debugPrint()
        print("[MakeANewFruit] ===== DEBUG =====")

        local function sortedList(names)
            table.sort(names)
            return table.concat(names, ", ")
        end

        -- 1. Remotes
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local names = {}
            for _, item in ipairs(remotes:GetChildren()) do
                table.insert(names, item.Name .. " (" .. item.ClassName .. ")")
            end
            print("[MakeANewFruit] Remotes (" .. tostring(#names) .. "): " .. sortedList(names))
        else
            print("[MakeANewFruit] ReplicatedStorage.Remotes not found")
        end

        -- 2. PlayerGui ScreenGuis
        local playerGui = lp:FindFirstChild("PlayerGui")
        local screens = {}
        if playerGui then
            for _, item in ipairs(playerGui:GetChildren()) do
                if item:IsA("ScreenGui") then
                    table.insert(screens, item.Name .. (item.Enabled and "" or " (off)"))
                end
            end
        end
        print("[MakeANewFruit] PlayerGui ScreenGui (" .. tostring(#screens) .. "): " .. sortedList(screens))

        -- 3. Gardens and the OwnerBoard text
        local gardens = workspace:FindFirstChild(paths.Gardens)
        if gardens then
            local children = gardens:GetChildren()
            print("[MakeANewFruit] workspace.Gardens (" .. tostring(#children) .. " garden(s))")
            for index, garden in ipairs(children) do
                if index > 12 then
                    print("[MakeANewFruit]   ... " .. tostring(#children - 12) .. " more")
                    break
                end
                local board = garden:FindFirstChild("OwnerBoard")
                local texts = {}
                if board then
                    for _, item in ipairs(board:GetDescendants()) do
                        if item:IsA("TextLabel") and tostring(item.Text) ~= "" then
                            table.insert(texts, tostring(item.Name) .. "=\"" .. tostring(item.Text) .. "\"")
                            if #texts >= 3 then
                                break
                            end
                        end
                    end
                    if #texts == 0 then
                        table.insert(texts, "(OwnerBoard has no text)")
                    end
                else
                    table.insert(texts, "(no OwnerBoard)")
                end
                print("[MakeANewFruit]   " .. tostring(garden.Name) .. " | " .. table.concat(texts, " | "))
            end
        else
            print("[MakeANewFruit] workspace.Gardens not found")
        end

        -- 4. Plant folders and their fruit folders
        local plantsRoot = workspace:FindFirstChild(paths.Plants)
        if plantsRoot then
            local folders = plantsRoot:GetChildren()
            print("[MakeANewFruit] workspace.Plants (" .. tostring(#folders) .. " folder(s))")
            for _, folder in ipairs(folders) do
                local plants = folder:GetChildren()
                print("[MakeANewFruit]   " .. tostring(folder.Name) .. " (" .. tostring(#plants) .. " plant(s))")
                local shown = 0
                for _, plant in ipairs(plants) do
                    if shown >= 6 then
                        print("[MakeANewFruit]     ... " .. tostring(#plants - shown) .. " more")
                        break
                    end
                    shown = shown + 1
                    local detail = "no fruit folder"
                    local fruits = fruitsFolderOf(plant)
                    if fruits then
                        local list = fruits:GetChildren()
                        local fruitNames = {}
                        for index, fruit in ipairs(list) do
                            if index > 4 then
                                break
                            end
                            table.insert(fruitNames, tostring(fruit.Name) .. " [" .. fruit.ClassName .. "]")
                        end
                        detail = tostring(fruits.Name) .. " (" .. tostring(#list) .. "): " .. table.concat(fruitNames, ", ")
                    end
                    print("[MakeANewFruit]     " .. tostring(plant.Name) .. " -> " .. detail)
                end
            end
        else
            print("[MakeANewFruit] workspace.Plants not found")
        end

        -- 5. Shop object and own garden
        local shop = ctx.findShop(true)
        print("[MakeANewFruit] Shop object: " .. (shop and (shop.Name .. " at " .. tostring(shop.Position)) or "not found"))
        local ownGarden = ctx.getOwnGarden()
        print("[MakeANewFruit] Own garden: " .. (ownGarden and ownGarden.Name or "not found")
            .. " | ServerTimeNow=" .. tostring(workspace:GetServerTimeNow()))
        local ownPlants = ctx.getPlantList()
        print("[MakeANewFruit] Own plants (" .. tostring(#ownPlants) .. ")")
        for index, plant in ipairs(ownPlants) do
            if index > 4 then
                print("[MakeANewFruit]   ... " .. tostring(#ownPlants - 4) .. " more")
                break
            end
            print("[MakeANewFruit]   " .. tostring(plant.Name) .. " [" .. plant.ClassName .. "] "
                .. attributeSummary(plant, 8))
            local fruits = fruitsFolderOf(plant)
            local spots = fruits and fruits:GetChildren() or {}
            for spotIndex, spot in ipairs(spots) do
                if spotIndex > 3 then
                    break
                end
                local extra = ""
                if spot:IsA("BasePart") then
                    extra = " size=" .. tostring(spot.Size) .. " transparency=" .. tostring(spot.Transparency)
                end
                local children = {}
                for _, child in ipairs(spot:GetChildren()) do
                    table.insert(children, tostring(child.Name) .. " [" .. child.ClassName .. "]")
                end
                print("[MakeANewFruit]     " .. tostring(spot.Name) .. " [" .. spot.ClassName .. "]" .. extra
                    .. " | " .. attributeSummary(spot, 10)
                    .. " | children: " .. table.concat(children, ", "))
            end
        end

        -- 6. Seed names in ReplicatedStorage.Assets.Seeds
        local assets = getSeedAssets()
        if assets then
            local names = {}
            for _, seed in ipairs(assets:GetChildren()) do
                table.insert(names, seed.Name)
            end
            print("[MakeANewFruit] Assets.Seeds (" .. tostring(#names) .. "): " .. sortedList(names))
        else
            print("[MakeANewFruit] ReplicatedStorage.Assets.Seeds not found")
        end

        -- 7. Seed shop GUI tree
        local seedScreens = seedShopScreens()
        if #seedScreens == 0 then
            print("[MakeANewFruit] Seed shop GUI: no ScreenGui with 'seed' in its name")
        end
        local budget = 120
        for _, screen in ipairs(seedScreens) do
            print("[MakeANewFruit] Seed shop GUI '" .. tostring(screen.Name) .. "' Enabled=" .. tostring(screen.Enabled))
            local function walk(node, depth)
                if budget <= 0 then
                    return
                end
                for _, child in ipairs(node:GetChildren()) do
                    if budget <= 0 then
                        return
                    end
                    budget = budget - 1
                    local extra = ""
                    if child:IsA("GuiObject") then
                        extra = " Visible=" .. tostring(child.Visible)
                    end
                    print("[MakeANewFruit]   " .. string.rep("  ", depth)
                        .. tostring(child.Name) .. " [" .. child.ClassName .. "]" .. extra)
                    if child:IsA("GuiObject") or child:IsA("Folder") then
                        walk(child, depth + 1)
                    end
                end
            end
            walk(screen, 0)
        end
        local listGui = getSeedListGui()
        print("[MakeANewFruit] Configured seed list path: " .. (listGui and listGui:GetFullName() or "not found"))

        print("[MakeANewFruit] ====================")
        log("Debug printed to the output window", THEME.accent2)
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
        -- The window sits inside a CanvasGroup, and a CanvasGroup cuts every
        -- child that goes outside its own size. So the drag moves the Canvas,
        -- and the window stays at 0,0 inside it. The window cannot be cut or
        -- lost at a screen edge, and 40 px always stay on screen.
        local dragConn
        bind(gui.DragHit.InputBegan, function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local startPos = gui.Canvas.Position
            local startMouse = input.Position
            if dragConn then
                pcall(function() dragConn:Disconnect() end)
            end
            dragConn = UserInputService.InputChanged:Connect(function(changed)
                if changed.UserInputType ~= Enum.UserInputType.MouseMovement and changed.UserInputType ~= Enum.UserInputType.Touch then
                    return
                end
                local delta = changed.Position - startMouse
                local camera = workspace.CurrentCamera
                local viewport = (camera and camera.ViewportSize) or Vector2.new(1280, 720)
                local limitX = math.max(viewport.X / 2 - 48, 0)
                local limitY = math.max(viewport.Y / 2 - 28, 0)
                gui.Canvas.Position = UDim2.new(
                    startPos.X.Scale, math.clamp(startPos.X.Offset + delta.X, -limitX, limitX),
                    startPos.Y.Scale, math.clamp(startPos.Y.Offset + delta.Y, -limitY, limitY)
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

        pcall(function() if gui.PlayUnload then gui.PlayUnload() end end)
        pcall(function() gui.Destroy() end)

        _G.MAKEANEWFRUIT_RUNNING = nil
        _G.__MakeANewFruit_Destroy = nil
        print("[MakeANewFruit] Unloaded.")
    end
    ctx.destroyAll = destroyAll
    _G.__MakeANewFruit_Destroy = destroyAll

    bind(gui.CloseBtn.MouseButton1Click, function() ctx.destroyAll() end)

    -- The Settings page builds its Unload button before this context exists,
    -- so its click handler is connected here.
    do
        local settings = gui.Controls and gui.Controls.Settings
        local unload = settings and settings.Unload
        local button = unload and unload.Instance
        if button then
            bind(button.MouseButton1Click, function() ctx.destroyAll() end)
            bind(button.Activated, function() ctx.destroyAll() end)
        else
            warn("[MakeANewFruit] Unload button not found")
        end
        local debugButton = settings and settings.Debug and settings.Debug.Instance
        if debugButton then
            bind(debugButton.MouseButton1Click, function() ctx.debugPrint() end)
        else
            warn("[MakeANewFruit] Debug button not found")
        end
    end

    log("MakeANewFruit loaded", THEME.accent2)
    return ctx
end
