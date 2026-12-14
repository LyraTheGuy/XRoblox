-- modules/fishing.lua
-- Auto Fish System (animation-based, d8nte engine)
return function(ctx)
    local gui = ctx.gui
    local THEME = ctx.THEME
    local lp = ctx.lp
    local bind = ctx.bind
    local log = ctx.log
    local getHRP = ctx.getHRP
    local VIM = ctx.VIM
    local webhookFishCaught = ctx.webhookFishCaught
    local updatePerfMonitor = ctx.updatePerfMonitor

    local autoFishCasts = 0
    local autoFishCaught = 0
    local autoFishTimeouts = 0
    local autoFishStage = "Idle"
    local activeAnimConn = nil
    local fishSessionStart = 0

    -- Timing config — centralized in config.FishTiming so the values are part
    -- of the persisted settings and restorable from a saved profile. The loops
    -- read them live through ft() on every use, so a loaded profile only has to
    -- write into that table and a new timing key needs no other code.
    if ctx.config then
        ctx.config.FishTiming = ctx.config.FishTiming or {}
    end
    local FT = (ctx.config and ctx.config.FishTiming) or {}

    local FISH_TIMING_DEFAULTS = {
        PreCastDelay = 0.3,
        CastHoldMin = 0.4,
        CastHoldMax = 0.6,
        VerifyCastTimeout = 2.5,
        BaitLandedTimeout = 30,
        MinigameTimeout = 30,
        PostEndDelay = 0.3,
        BreakInterval = 3600, -- 60 min
        BreakDuration = 300,  -- 5 min pause
        CycleMinSeconds = 5,
        CycleMaxSeconds = 7,
        CastWaitMinSeconds = 1,
        CastWaitMaxSeconds = 3,
        CycleStatsWindow = 20,
        CastDistance = 1.1,
        -- How long to wait for BaitLanded / the fishing animation after a cast
        -- before falling back to the mouse-hold cast.
        CastSignalWait = 1.5,
    }

    -- Current value of a FishTiming key: the configured number when present,
    -- otherwise the default above. Read at every use, never cached.
    local function ft(key)
        local v = tonumber(FT[key])
        if v == nil then v = FISH_TIMING_DEFAULTS[key] end
        return v
    end

    -- Random float in [min, max], so the pacing never repeats exactly.
    local function randomBetween(min, max)
        if max < min then min, max = max, min end
        return min + math.random() * (max - min)
    end

    -- Profile support: settingsintegration saves/restores every numeric key in
    -- config.FishTiming, so timings added later persist without edits here.
    ctx.getFishTiming = function()
        local out = {}
        for k, v in pairs(FT) do
            local n = tonumber(v)
            if n ~= nil then out[k] = n end
        end
        return out
    end

    ctx.setFishTiming = function(t)
        if type(t) ~= "table" then return end
        for k, v in pairs(t) do
            local n = tonumber(v)
            if n ~= nil then FT[k] = n end
        end
    end

    -- Animation IDs (IndoVoice fishing game)
    local FISHING_ANIM_ID = "rbxassetid://107858786510758"

    local function getRod()
        local char = lp.Character
        if not char then return nil end
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") and (tool:FindFirstChild("Cast") or tool:FindFirstChild("CatchEvent") or string.find(string.lower(tool.Name), "rod")) then
                return tool
            end
        end
        return nil
    end

    local function getRodFromBackpack()
        local backpack = lp:FindFirstChildOfClass("Backpack")
        if not backpack then return nil end
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and (tool:FindFirstChild("Cast") or tool:FindFirstChild("CatchEvent") or string.find(string.lower(tool.Name), "rod")) then
                return tool
            end
        end
        return nil
    end

    local function equipRod()
        local char = lp.Character
        if not char then return false end
        if getRod() then return true end
        local rod = getRodFromBackpack()
        if rod then
            rod.Parent = char
            log("AutoFish: Equipped " .. rod.Name, THEME.dim)
            task.wait(0.3)
            return true
        end
        return false
    end

    local function reequipRod()
        local char = lp.Character
        if not char then return end
        local current = getRod()
        if current then
            local backpack = lp:FindFirstChildOfClass("Backpack")
            if backpack then
                current.Parent = backpack
            end
        end
        task.wait(0.3)
        equipRod()
    end

    -- Cast through the rod's own remote, the way the game's client does it:
    --   Cast (RemoteFunction):InvokeServer(distance, timestamp) -> true
    -- Returns the server's answer (true/false), or nil when the rod has no Cast
    -- remote. A false answer is not proof of failure: the server also answers
    -- false for a cast it still runs, so the loop watches BaitLanded / the
    -- fishing animation before it clicks the mouse.
    local function invokeCast(rod)
        local cast = rod and rod:FindFirstChild("Cast")
        if not cast then return nil end

        local distance = tonumber(FT.CastDistance) or FISH_TIMING_DEFAULTS.CastDistance
        local stamp = (tick and tick()) or os.time()

        if cast:IsA("RemoteFunction") then
            local ok, result = pcall(function()
                return cast:InvokeServer(distance, stamp)
            end)
            if not ok then
                -- Older builds take no arguments.
                local ok2, result2 = pcall(function() return cast:InvokeServer() end)
                if ok2 then return result2 ~= false end
                log("AutoFish: Cast remote error: " .. tostring(result), THEME.warn)
                return false
            end
            return result ~= false
        end

        local fired = pcall(function() cast:FireServer(distance, stamp) end)
        return fired
    end

    local function afSetStage(stage)
        autoFishStage = stage
        gui.AutoFish.Status.Text = "Status: " .. stage
    end

    -- Rolling pacing readout: average / min / max cycle time over the last
    -- ft("CycleStatsWindow") completed fish, shown next to the stage text so
    -- the real pacing is readable without scrolling the log.
    local cycleTimes = {}

    local function refreshCycleStats()
        local n = #cycleTimes
        if n == 0 then
            gui.AutoFish.Pacing.Text = "avg - | - | n0"
            return
        end

        local total, minSeconds, maxSeconds = 0, cycleTimes[1], cycleTimes[1]
        for _, seconds in ipairs(cycleTimes) do
            total = total + seconds
            if seconds < minSeconds then minSeconds = seconds end
            if seconds > maxSeconds then maxSeconds = seconds end
        end

        gui.AutoFish.Pacing.Text = string.format(
            "avg %.1fs | %.1f-%.1fs | n%d",
            total / n, minSeconds, maxSeconds, n
        )
    end

    local function resetCycleStats()
        cycleTimes = {}
        refreshCycleStats()
    end

    local function recordCycle(seconds)
        -- Window is re-read per fish, so a loaded profile applies immediately.
        local window = math.max(1, math.floor(ft("CycleStatsWindow")))
        cycleTimes[#cycleTimes + 1] = seconds
        while #cycleTimes > window do
            table.remove(cycleTimes, 1)
        end
        refreshCycleStats()
    end

    local function afTimeout(reason)
        autoFishTimeouts = autoFishTimeouts + 1
        log("AutoFish: Timeout [" .. reason .. "] #" .. autoFishTimeouts, THEME.warn)

        if activeAnimConn then
            activeAnimConn:Disconnect()
            activeAnimConn = nil
        end

        pcall(function()
            VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)

        afSetStage("Re-equipping...")
        task.spawn(reequipRod)
        task.wait(0.5)
    end

    local function autoFishLoop()
        log("AutoFish: Engine started", THEME.success)
        gui.AutoFish.Status.TextColor3 = THEME.success
        resetCycleStats()
        fishSessionStart = tick()

        while ctx.autoFishEnabled and not ctx.destroyed do
            -- Start of the end-to-end attempt timing (logged after each catch).
            local attemptStartedAt = tick()

            local char = lp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")

            if not char or not hum then
                afSetStage("No character")
                task.wait(1)
                continue
            end

            if hum.MoveDirection.Magnitude > 0.1 then
                afSetStage("Moving... waiting")
                task.wait(0.2)
                continue
            end

            if not getRod() then
                afSetStage("Equipping rod...")
                if not equipRod() then
                    afSetStage("No rod found!")
                    gui.AutoFish.Status.TextColor3 = THEME.danger
                    log("AutoFish: No rod in character or backpack", THEME.danger)
                    task.wait(2)
                    continue
                end
            end

            -- PRE-CAST DELAY
            afSetStage("Pre-cast...")
            task.wait(ft("PreCastDelay"))
            if not ctx.autoFishEnabled or ctx.destroyed then break end
            if hum.MoveDirection.Magnitude > 0.1 then continue end

            -- CASTING — call the rod's Cast remote directly, then let the game's
            -- own signals decide: BaitLanded (server -> client) or the fishing
            -- animation. A false answer from Cast does not mean the cast failed,
            -- so the mouse-hold fallback runs only when neither signal appears;
            -- clicking after a good remote cast cast twice and delayed the bite.
            afSetStage("Casting...")
            local castRod = getRod() or getRodFromBackpack()
            local baitLanded = false
            local castVerified = false

            local baitRemote = castRod and castRod:FindFirstChild("BaitLanded")
            local baitConn = nil
            if baitRemote and baitRemote:IsA("RemoteEvent") then
                baitConn = baitRemote.OnClientEvent:Connect(function()
                    baitLanded = true
                end)
            end

            activeAnimConn = hum.AnimationPlayed:Connect(function(track)
                if track.Animation and track.Animation.AnimationId == FISHING_ANIM_ID then
                    castVerified = true
                end
            end)

            invokeCast(castRod)

            if not baitLanded and not castVerified then
                -- Small pause so a remote cast that answered false can still
                -- show its bait before the fallback click.
                local giveStart = tick()
                while not baitLanded and not castVerified
                    and (tick() - giveStart) < ft("CastSignalWait")
                    and ctx.autoFishEnabled do
                    task.wait(0.05)
                end

                if not baitLanded and not castVerified then
                    pcall(function()
                        VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                    end)

                    local holdDuration = ft("CastHoldMin") + math.random() * (ft("CastHoldMax") - ft("CastHoldMin"))
                    local holdElapsed = 0
                    while holdElapsed < holdDuration and ctx.autoFishEnabled do
                        task.wait(0.05)
                        holdElapsed = holdElapsed + 0.05
                    end

                    pcall(function()
                        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
                    end)
                end
            end

            if not ctx.autoFishEnabled or ctx.destroyed then
                if baitConn then baitConn:Disconnect() end
                if activeAnimConn then activeAnimConn:Disconnect(); activeAnimConn = nil end
                break
            end

            -- VERIFY CAST, sharing the listeners opened before the cast
            afSetStage("Verify Cast...")

            local verifyStart = tick()
            while not baitLanded and not castVerified
                and (tick() - verifyStart) < ft("VerifyCastTimeout")
                and ctx.autoFishEnabled do
                task.wait(0.05)
            end

            castVerified = baitLanded or castVerified
            if baitConn then baitConn:Disconnect() end
            if activeAnimConn then activeAnimConn:Disconnect(); activeAnimConn = nil end

            if not ctx.autoFishEnabled or ctx.destroyed then break end

            if not castVerified then
                afTimeout("Verify Cast")
                continue
            end

            autoFishCasts = autoFishCasts + 1

            -- WAITING FOR STARTMINIGAME (fish bite + fish info)
            afSetStage("Waiting for bite...")
            local minigameStarted = false
            local caughtFishData = nil
            local minigameConn = nil

            local rod2 = getRod()
            local startMinigame = rod2 and rod2:FindFirstChild("StartMinigame")

            if startMinigame and startMinigame:IsA("RemoteEvent") then
                minigameConn = startMinigame.OnClientEvent:Connect(function(baitPart, fishInfo, luckData)
                    minigameStarted = true
                    if fishInfo and type(fishInfo) == "table" then
                        caughtFishData = fishInfo
                    end
                end)
            else
                log("AutoFish: StartMinigame remote not found", THEME.warn)
            end

            -- CAST WAIT (release -> bite): a random 1-3 s. The StartMinigame
            -- listener above is already connected, so a bite that arrives
            -- during the wait is still caught.
            local castWait = randomBetween(ft("CastWaitMinSeconds"), ft("CastWaitMaxSeconds"))
            local castWaitStart = tick()
            while (tick() - castWaitStart) < castWait and ctx.autoFishEnabled and not ctx.destroyed do
                task.wait(0.1)
            end

            if not ctx.autoFishEnabled or ctx.destroyed then break end

            local biteStart = tick()
            while not minigameStarted and (tick() - biteStart) < ft("BaitLandedTimeout") and ctx.autoFishEnabled do
                task.wait(0.1)
            end

            if minigameConn then minigameConn:Disconnect() end

            if not ctx.autoFishEnabled or ctx.destroyed then break end

            if not minigameStarted then
                afTimeout("Waiting Bite")
                continue
            end

            -- The 5-7 s landing window starts at the bite, not at the cast, so
            -- the fish doesn't get caught too early.
            local biteAt = tick()

            -- WAIT FOR MINIGAME GUI
            afSetStage("Fish on! Detecting minigame...")
            local playerGui = lp:FindFirstChild("PlayerGui")
            local minigameGui = nil
            local waitStart = tick()

            while not minigameGui and (tick() - waitStart) < 3 and ctx.autoFishEnabled do
                if playerGui then
                    for _, g in pairs(playerGui:GetChildren()) do
                        if g:IsA("ScreenGui") and g:FindFirstChild("FishingHolder", true) then
                            minigameGui = g
                            break
                        end
                    end
                end
                task.wait(0.1)
            end

            if not ctx.autoFishEnabled or ctx.destroyed then break end

            if not minigameGui then
                -- Not fatal: the catch goes through the rod's Catch remote, so a
                -- renamed or changed minigame UI must not stop the cycle.
                log("AutoFish: No minigame GUI detected, catching by remote", THEME.warn)
            end

            -- SKIP MINIGAME (5-7 s after the bite, then catch). Measuring from
            -- biteAt means a slow minigame GUI doesn't shorten the wait.
            afSetStage("Minigame active, waiting to catch...")
            local skipDelay = math.max(randomBetween(ft("CycleMinSeconds"), ft("CycleMaxSeconds")) - (tick() - biteAt), 0.5)
            task.wait(skipDelay)

            if not ctx.autoFishEnabled or ctx.destroyed then break end

            -- CATCH
            afSetStage("Catching!")
            local attemptSplit, caughtAt
            local rod3 = getRod() or getRodFromBackpack()
            local catchRemote = rod3 and (rod3:FindFirstChild("Catch") or rod3:FindFirstChild("CatchEvent"))

            if catchRemote then
                pcall(function()
                    catchRemote:FireServer(true)
                end)
                autoFishCaught = autoFishCaught + 1
                ctx.perfCatchCount = (ctx.perfCatchCount or 0) + 1

                local fishName = caughtFishData and caughtFishData.FishName or "Unknown"
                local fishRarity = caughtFishData and caughtFishData.Rarity or "?"
                local fishWeight = caughtFishData and caughtFishData.Weight or nil
                local fishPrice = caughtFishData and caughtFishData.Price or nil

                gui.AutoFish.LastCatch.Text = "Last: " .. fishName .. " [" .. fishRarity .. "]"
                log("AutoFish: Caught " .. fishName .. " (" .. fishRarity .. ")", THEME.success)

                ctx.perfRarityCounts[fishRarity] = (ctx.perfRarityCounts[fishRarity] or 0) + 1
                if fishPrice and tonumber(fishPrice) then
                    ctx.perfTotalEarnings = ctx.perfTotalEarnings + tonumber(fishPrice)
                end

                webhookFishCaught(fishName, fishRarity, fishWeight, fishPrice)
                updatePerfMonitor()

                -- Split is captured now; the wall-clock line is logged after
                -- the post-attempt pause, so it matches the real per-fish time.
                attemptSplit = string.format(
                    "cast->bite +%.1fs, bite->catch +%.1fs",
                    biteAt - attemptStartedAt,
                    tick() - biteAt
                )
                caughtAt = tick()
            else
                log("AutoFish: CatchEvent remote not found", THEME.danger)
                afTimeout("Catch")
                continue
            end

            -- END: clean up any leftover fishing UI
            afSetStage("Cleaning up...")
            pcall(function()
                local playerGui2 = lp:FindFirstChild("PlayerGui")
                if playerGui2 then
                    for _, g in pairs(playerGui2:GetChildren()) do
                        if g:IsA("ScreenGui") and g:FindFirstChild("FishingHolder", true) then
                            g:Destroy()
                            break
                        end
                    end
                end
            end)

            -- POST-END DELAY
            afSetStage("Resetting...")
            task.wait(ft("PostEndDelay"))

            -- Break system: every 60 min, pause 5 min (mirrors the mining
            -- engine) to avoid being flagged for continuous long sessions.
            if (tick() - fishSessionStart) >= ft("BreakInterval") then
                afSetStage("Taking break (5 min)...")
                log("AutoFish: 60 min reached, pausing 5 min", THEME.warn)
                task.wait(ft("BreakDuration"))
                fishSessionStart = tick()
                log("AutoFish: Break over, resuming", THEME.success)
            end

            -- Wall-clock cycle time: the attempt plus its post-attempt pause
            -- (and the 60 min break, if one fired) — the real per-fish time,
            -- so the 5-7 s window can be tuned from measured numbers.
            local cycleEnd = tick()
            log(string.format(
                "AutoFish: cycle %.1fs = attempt %.1fs (%s) + pause %.1fs",
                cycleEnd - attemptStartedAt,
                caughtAt - attemptStartedAt,
                attemptSplit,
                cycleEnd - caughtAt
            ), THEME.dim)
            recordCycle(cycleEnd - attemptStartedAt)
        end

        afSetStage("Idle")
        gui.AutoFish.Status.TextColor3 = THEME.dim
        log("AutoFish: Stopped", THEME.dim)

        pcall(function()
            VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)
    end

    -- Set Auto Fish to an explicit state (idempotent). Shared by the button
    -- and by saved-profile restoration (ctx.setAutoFish).
    local function setAutoFish(on)
        on = on and true or false
        if ctx.autoFishEnabled == on then return end
        ctx.autoFishEnabled = on
        if on then
            gui.AutoFish.ToggleBtn.Text = "Auto Fish: ON"
            gui.AutoFish.ToggleBtn.BackgroundColor3 = THEME.success
            task.spawn(autoFishLoop)
        else
            gui.AutoFish.ToggleBtn.Text = "Auto Fish: OFF"
            gui.AutoFish.ToggleBtn.BackgroundColor3 = THEME.accent
            pcall(function()
                VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
            end)
            if activeAnimConn then
                activeAnimConn:Disconnect()
                activeAnimConn = nil
            end
        end
    end
    ctx.setAutoFish = setAutoFish

    bind(gui.AutoFish.ToggleBtn.MouseButton1Click, function()
        setAutoFish(not ctx.autoFishEnabled)
    end)
end
