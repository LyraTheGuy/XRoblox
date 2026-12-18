-- LockedInFishing/core.lua
-- Controller layer. Receives (view, config) from main.lua and binds every
-- feature to the GUI controls. Sections:
--   Services / State / Helpers / Remotes / Fishing / Visuals / Zones
--   / ESP / Fish TP / Waypoints / Profiles / Keybinds / Runtime

return function(view, config)
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local Lighting = game:GetService("Lighting")
    local HttpService = game:GetService("HttpService")
    local TeleportService = game:GetService("TeleportService")
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local LocalPlayer = Players.LocalPlayer

    local Controls = view.Controls
    local DEFAULTS = config.Defaults
    local Combat = config.Combat
    local VisualCfg = config.Visuals
    local ZoneCfg = config.Zones
    local FishTPCfg = config.FishTP
    local AntiAFKCfg = config.AntiAFK

    ----------------------------------------------------------------------------
    -- State + helpers
    ----------------------------------------------------------------------------
    local unloaded = false
    local conns = {}
    local function track(conn)
        table.insert(conns, conn)
        return conn
    end

    local function deepCopy(t)
        local out = {}
        for k, v in pairs(t) do
            if type(v) == "table" then
                out[k] = deepCopy(v)
            else
                out[k] = v
            end
        end
        return out
    end

    local Settings = deepCopy(DEFAULTS)
    local saveSettingsSoon
    local ActiveFishTP = {}
    for _, list in ipairs({ FishTPCfg.Mythic, FishTPCfg.Legendary }) do
        for _, name in ipairs(list) do
            ActiveFishTP[name] = false
        end
    end

    -- Merge saved settings (from settings.json) into Settings with type checks.
    -- Bad keys or bad value types are skipped, so a corrupt file falls back to defaults.
    local function applySettingsTable(source)
        if type(source) ~= "table" then
            return
        end
        for k, v in pairs(source) do
            local default = DEFAULTS[k]
            if type(k) == "string" and default ~= nil and type(v) == type(default) then
                if k == "TPPoints" then
                    local points = {}
                    for name, point in pairs(v) do
                        if type(name) == "string" and type(point) == "table"
                            and type(point[1]) == "number" and type(point[2]) == "number" and type(point[3]) == "number" then
                            points[name] = { point[1], point[2], point[3] }
                        end
                    end
                    Settings[k] = points
                elseif k == "Theme" then
                    if config.Themes[v] then
                        Settings[k] = v
                    end
                elseif k == "AntiAFKInterval" then
                    Settings[k] = math.clamp(tonumber(v) or default, AntiAFKCfg.MinInterval or 15, AntiAFKCfg.MaxInterval or 180)
                elseif string.sub(k, -7) == "Keybind" or k == "ToggleUI" then
                    local valid = v == ""
                    if not valid then
                        pcall(function()
                            valid = Enum.KeyCode[v] ~= Enum.KeyCode.Unknown
                        end)
                    end
                    Settings[k] = valid and v or ""
                else
                    Settings[k] = type(v) == "table" and deepCopy(v) or v
                end
            end
        end
    end

    local function applyFishTPTable(source)
        if type(source) ~= "table" then
            return
        end
        for fishName, enabled in pairs(source) do
            if ActiveFishTP[fishName] ~= nil then
                ActiveFishTP[fishName] = enabled == true
            end
        end
    end

    if type(config.LoadedSettings) == "table" then
        applySettingsTable(config.LoadedSettings.settings)
        applyFishTPTable(config.LoadedSettings.fishTP)
    end

    local CurrentPhase = "Idle"
    local Counters = { Hooks = 0, Casts = 0 }
    local startedAt = os.clock()

    local function log(text, level)
        view.Log(text, level or "info")
    end

    local function toast(title, text, variant)
        view.Toast({ Title = title, Text = text, Variant = variant or "info" })
    end

    local function getCharacter()
        return LocalPlayer.Character
    end

    local function getHRP()
        local char = LocalPlayer.Character
        return char and char:FindFirstChild("HumanoidRootPart")
    end

    local function getHumanoid()
        local char = LocalPlayer.Character
        return char and char:FindFirstChildOfClass("Humanoid")
    end

    local function keyEnum(name, fallback)
        if type(name) == "string" then
            local ok, key = pcall(function()
                return Enum.KeyCode[name]
            end)
            if ok and key then
                return key
            end
        end
        return fallback or Enum.KeyCode.Unknown
    end

    local function formatDuration(sec)
        sec = math.max(math.floor(sec), 0)
        local h = math.floor(sec / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = sec % 60
        if h > 0 then
            return ("%d:%02d:%02d"):format(h, m, s)
        end
        return ("%02d:%02d"):format(m, s)
    end

    local function safeFire(remote, ...)
        if not remote then
            return false
        end
        local args = table.pack(...)
        local ok = pcall(function()
            remote:FireServer(table.unpack(args, 1, args.n))
        end)
        return ok
    end

    ----------------------------------------------------------------------------
    -- Remotes
    ----------------------------------------------------------------------------
    local function waitChild(parent, name, timeout)
        if not parent then
            return nil
        end
        local ok, child = pcall(function()
            return parent:WaitForChild(name, timeout or 5)
        end)
        if ok and child then
            return child
        end
        return parent:FindFirstChild(name)
    end

    local FishingSystem = waitChild(ReplicatedStorage, "FishingSystem", 10)
    local Remotes = waitChild(FishingSystem, "Remotes", 5)
    local Action = waitChild(Remotes, "Action", 5)
    local Event = waitChild(Remotes, "Event", 5)
    local Inventory = waitChild(Remotes, "Inventory", 5)
    local fishingVisuals = waitChild(workspace, "FishingVisuals", 10)

    local function equipRod()
        if Inventory then
            pcall(function()
                Inventory:FireServer("Rod")
            end)
        end
    end

    ----------------------------------------------------------------------------
    -- Fishing phase engine
    ----------------------------------------------------------------------------
    local function lowerPhase(ph)
        return string.lower(tostring(ph or ""))
    end

    local function isIdlePhase(ph)
        local lower = lowerPhase(ph)
        for _, word in ipairs(Combat.IdleWords) do
            if lower == word then
                return true
            end
        end
        return false
    end

    local function isFightPhase(ph)
        local lower = lowerPhase(ph)
        for _, word in ipairs(Combat.FightWords) do
            if string.find(lower, word, 1, true) then
                return true
            end
        end
        return false
    end

    local function describePhase(ph)
        local lower = lowerPhase(ph)
        if isIdlePhase(ph) then
            if Settings.AutoCast then
                return "Idle — auto cast is armed for the next cast.", "idle"
            end
            return "Idle — cast the rod to start fishing.", "idle"
        end
        if isFightPhase(ph) then
            if Settings.AutoReel then
                return "Fighting — auto reel is clicking the minigame.", "fight"
            end
            return "Fighting — reel it in.", "fight"
        end
        if string.find(lower, "bite", 1, true) then
            if Settings.AutoHook then
                return "Bite — auto hook is clicking.", "bite"
            end
            return "Bite! Hook it now.", "bite"
        end
        return "Active phase — watching for bite and fight cues.", "active"
    end

    local function refreshPhaseDisplay()
        local detail, tone = describePhase(CurrentPhase)
        view.SetPhase(CurrentPhase, detail, tone)
    end

    local function setPhase(ph)
        CurrentPhase = tostring(ph or "Idle")
        refreshPhaseDisplay()
    end

    local hooking = false
    local function runAutoHook()
        if not Action or hooking then
            return
        end
        hooking = true
        task.spawn(function()
            for _ = 1, Combat.HookClicks do
                if unloaded then
                    break
                end
                safeFire(Action, "Click")
                task.wait(Combat.HookInterval)
            end
            hooking = false
        end)
    end

    if Event then
        track(Event.OnClientEvent:Connect(function(eventType, data)
            if unloaded then
                return
            end
            if eventType == "Phase" then
                local payload = type(data) == "table" and data or {}
                local previous = CurrentPhase
                setPhase(payload.ph or "Idle")
                if isIdlePhase(CurrentPhase) and not isIdlePhase(previous) then
                    task.delay(Combat.ReequipDelay, function()
                        if not unloaded then
                            equipRod()
                        end
                    end)
                end
            elseif eventType == "Bite" then
                Counters.Hooks = Counters.Hooks + 1
                view.SetStat("Hooks", tostring(Counters.Hooks))
                log("Bite detected — hooking", "ok")
                if Settings.AutoHook then
                    runAutoHook()
                end
            end
        end))
    else
        log("Event remote missing — phase tracking is limited", "warn")
    end

    if not Action then
        toast("Remotes not ready", "The fishing remotes did not load. Automation stays idle until they appear.", "warn")
    end

    setPhase("Idle")
    view.SetStat("Hooks", "0")
    view.SetStat("Casts", "0")
    view.SetStat("Uptime", "00:00")

    -- Auto reel / auto cast loop
    task.spawn(function()
        while not unloaded do
            if Action and not view.IsCapturing() then
                if Settings.AutoReel and isFightPhase(CurrentPhase) then
                    safeFire(Action, "Click")
                    task.wait(math.max(Settings.ReelDelay / 1000, 0.001))
                elseif Settings.AutoCast and isIdlePhase(CurrentPhase) then
                    local cam = workspace.CurrentCamera
                    local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, 1)
                    equipRod()
                    task.wait(Combat.CastWindup)
                    if not unloaded and Settings.AutoCast and isIdlePhase(CurrentPhase) then
                        safeFire(Action, "Cast", look, 1)
                        Counters.Casts = Counters.Casts + 1
                        view.SetStat("Casts", tostring(Counters.Casts))
                        log("Auto cast sent", "info")
                    end
                    task.wait(math.max(Settings.CastDelay / 1000, 0.05))
                else
                    task.wait(0.05)
                end
            else
                task.wait(0.1)
            end
        end
    end)

    -- Auto twitch loop
    task.spawn(function()
        while not unloaded do
            local typing = view.IsTyping and view.IsTyping()
            if Settings.AutoTwitch and Action and not isIdlePhase(CurrentPhase) and not typing and not view.IsCapturing() then
                pcall(function()
                    Action:FireServer("RightClick")
                    Action:FireServer("Twitch")
                end)
            end
            task.wait(math.max(Settings.TwitchDelay / 1000, 0.05))
        end
    end)

    -- Anti AFK loop (double key tap + tiny look rotation, then back)
    task.spawn(function()
        while not unloaded do
            if Settings.AntiAFK then
                local key = keyEnum(AntiAFKCfg.Key, Enum.KeyCode.RightShift)
                for _ = 1, 2 do
                    if unloaded or not Settings.AntiAFK then
                        break
                    end
                    pcall(function()
                        VirtualInputManager:SendKeyEvent(true, key, false, game)
                    end)
                    task.wait(0.05)
                    pcall(function()
                        VirtualInputManager:SendKeyEvent(false, key, false, game)
                    end)
                    task.wait(0.08)
                end
                local hrp = getHRP()
                if hrp and not unloaded and Settings.AntiAFK then
                    local base = hrp.CFrame
                    pcall(function()
                        hrp.CFrame = base * CFrame.Angles(0, math.rad(2), 0)
                    end)
                    task.wait(0.1)
                    if hrp.Parent and not unloaded and Settings.AntiAFK then
                        pcall(function()
                            hrp.CFrame = base
                        end)
                    end
                end
                local interval = tonumber(Settings.AntiAFKInterval) or AntiAFKCfg.Interval
                interval = math.clamp(interval, AntiAFKCfg.MinInterval or 15, AntiAFKCfg.MaxInterval or 180)
                task.wait(math.max(interval, 5))
            else
                task.wait(0.5)
            end
        end
    end)

    -- Uptime counter
    task.spawn(function()
        while not unloaded do
            view.SetStat("Uptime", formatDuration(os.clock() - startedAt))
            task.wait(1)
        end
    end)

    ----------------------------------------------------------------------------
    -- Visual engine
    ----------------------------------------------------------------------------
    local Terrain = workspace:FindFirstChildOfClass("Terrain") or workspace.Terrain
    local OriginalValues = {
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        Brightness = Lighting.Brightness,
        FogEnd = Lighting.FogEnd,
        FogStart = Lighting.FogStart,
        FogColor = Lighting.FogColor,
        GlobalShadows = Lighting.GlobalShadows,
        WaterTransparency = Terrain and Terrain.WaterTransparency,
        WaterWaveSize = Terrain and Terrain.WaterWaveSize,
        WaterWaveSpeed = Terrain and Terrain.WaterWaveSpeed,
        WaterColor = Terrain and Terrain.WaterColor,
        WaterReflectance = Terrain and Terrain.WaterReflectance,
        MaxZoom = LocalPlayer.CameraMaxZoomDistance or 128,
        MinZoom = LocalPlayer.CameraMinZoomDistance or 0.5,
    }

    local EffectOriginals = setmetatable({}, { __mode = "k" })
    local AtmosphereOriginals = setmetatable({}, { __mode = "k" })

    local function forEachEffect(callback)
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("BlurEffect") or child:IsA("DepthOfFieldEffect") or child:IsA("ColorCorrectionEffect") then
                callback(child)
            end
        end
        local cam = workspace.CurrentCamera
        if cam then
            for _, child in ipairs(cam:GetChildren()) do
                if child:IsA("BlurEffect") or child:IsA("DepthOfFieldEffect") or child:IsA("ColorCorrectionEffect") then
                    callback(child)
                end
            end
        end
    end

    local function disableEffects()
        forEachEffect(function(effect)
            if EffectOriginals[effect] == nil then
                EffectOriginals[effect] = effect.Enabled
            end
            effect.Enabled = false
        end)
    end

    local function restoreEffects()
        forEachEffect(function(effect)
            local original = EffectOriginals[effect]
            if original ~= nil then
                effect.Enabled = original
                EffectOriginals[effect] = nil
            end
        end)
    end

    local function zeroAtmosphere()
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("Atmosphere") then
                if AtmosphereOriginals[child] == nil then
                    AtmosphereOriginals[child] = {
                        Density = child.Density,
                        Haze = child.Haze,
                        Glare = child.Glare,
                    }
                end
                child.Density = 0
                child.Haze = 0
                child.Glare = 0
            end
        end
    end

    local function restoreAtmosphere()
        for _, child in ipairs(Lighting:GetChildren()) do
            local orig = AtmosphereOriginals[child]
            if orig then
                child.Density = orig.Density
                child.Haze = orig.Haze
                child.Glare = orig.Glare
                AtmosphereOriginals[child] = nil
            end
        end
    end

    local OceanOriginals = { saved = false }

    local function bypassOcean()
        local Ocean = ReplicatedStorage:FindFirstChild("Ocean")
        if not Ocean then
            return
        end
        if not OceanOriginals.saved then
            OceanOriginals.saved = true
            OceanOriginals.hasFog = Ocean:GetAttribute("Fog") ~= nil
            OceanOriginals.fog = Ocean:GetAttribute("Fog")
            OceanOriginals.hasClarity = Ocean:GetAttribute("WaterClarity") ~= nil
            OceanOriginals.clarity = Ocean:GetAttribute("WaterClarity")
            local configModule = Ocean:FindFirstChild("OceanConfig")
            if configModule and configModule:IsA("ModuleScript") then
                local ok, cfg = pcall(require, configModule)
                if ok and type(cfg) == "table" and type(cfg.UnderwaterFX) == "table" then
                    local blur = cfg.UnderwaterFX.Blur
                    OceanOriginals.configModule = configModule
                    OceanOriginals.fx = {
                        FogBrighten = cfg.UnderwaterFX.FogBrighten,
                        Enabled = cfg.UnderwaterFX.Enabled,
                        hasBlur = type(blur) == "table",
                        BlurEnabled = type(blur) == "table" and blur.Enabled or nil,
                    }
                end
            end
        end
        pcall(function()
            Ocean:SetAttribute("Fog", 0)
            Ocean:SetAttribute("WaterClarity", 1)
        end)
        local OceanConfig = Ocean:FindFirstChild("OceanConfig")
        if OceanConfig and OceanConfig:IsA("ModuleScript") then
            pcall(function()
                local cfg = require(OceanConfig)
                if cfg and cfg.UnderwaterFX then
                    cfg.UnderwaterFX.FogBrighten = 0
                    cfg.UnderwaterFX.Enabled = false
                    if cfg.UnderwaterFX.Blur then
                        cfg.UnderwaterFX.Blur.Enabled = false
                    end
                end
            end)
        end
    end

    local function restoreOcean()
        if not OceanOriginals.saved then
            return
        end
        local Ocean = ReplicatedStorage:FindFirstChild("Ocean")
        if Ocean then
            pcall(function()
                Ocean:SetAttribute("Fog", OceanOriginals.hasFog and OceanOriginals.fog or nil)
                Ocean:SetAttribute("WaterClarity", OceanOriginals.hasClarity and OceanOriginals.clarity or nil)
            end)
        end
        if OceanOriginals.configModule and OceanOriginals.fx then
            local fx = OceanOriginals.fx
            pcall(function()
                local cfg = require(OceanOriginals.configModule)
                if cfg and type(cfg.UnderwaterFX) == "table" then
                    cfg.UnderwaterFX.FogBrighten = fx.FogBrighten
                    cfg.UnderwaterFX.Enabled = fx.Enabled
                    if fx.hasBlur and cfg.UnderwaterFX.Blur then
                        cfg.UnderwaterFX.Blur.Enabled = fx.BlurEnabled
                    end
                end
            end)
        end
        OceanOriginals = { saved = false }
    end

    local function stripWaterObjects()
        local cam = workspace.CurrentCamera
        for _, obj in ipairs(workspace:GetChildren()) do
            if obj.Name == "WaterBackdrop" or obj.Name == "OceanUnderwaterFX" then
                pcall(function() obj:Destroy() end)
            end
        end
        if cam then
            for _, obj in ipairs(cam:GetChildren()) do
                if obj.Name == "WaterBackdrop" or obj.Name == "OceanUnderwaterFX" then
                    pcall(function() obj:Destroy() end)
                end
            end
        end
        for _, name in ipairs({ "WaterUnderTint", "UnderwaterBlur" }) do
            local obj = Lighting:FindFirstChild(name)
            if obj then
                pcall(function() obj:Destroy() end)
            end
        end
    end

    local function enforceMaxZoom()
        if not Settings.MaxZoom then
            return
        end
        if LocalPlayer.CameraMaxZoomDistance ~= VisualCfg.MaxZoomDistance then
            LocalPlayer.CameraMaxZoomDistance = VisualCfg.MaxZoomDistance
        end
        if LocalPlayer.CameraMinZoomDistance ~= VisualCfg.MinZoomDistance then
            LocalPlayer.CameraMinZoomDistance = VisualCfg.MinZoomDistance
        end
    end
    track(LocalPlayer:GetPropertyChangedSignal("CameraMaxZoomDistance"):Connect(enforceMaxZoom))
    track(LocalPlayer:GetPropertyChangedSignal("CameraMinZoomDistance"):Connect(enforceMaxZoom))

    local lastStripAt = -10
    local lastOceanAt = -10

    local function applyVisuals(force)
        if unloaded then
            return
        end
        enforceMaxZoom()
        local now = os.clock()
        if Settings.ClearWater or Settings.NoFog then
            if force or now - lastOceanAt >= VisualCfg.WaterCleanupInterval then
                lastOceanAt = now
                bypassOcean()
            end
        end
        if Settings.Fullbright then
            Lighting.Ambient = Color3.fromRGB(255, 255, 255)
            Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
            Lighting.Brightness = 2
        end
        if Settings.NoFog then
            Lighting.FogEnd = 9e9
            Lighting.FogStart = 9e9
            Lighting.FogColor = Color3.fromRGB(255, 255, 255)
            zeroAtmosphere()
        end
        if Settings.NoShadows then
            Lighting.GlobalShadows = false
        end
        if Settings.AntiBlur then
            disableEffects()
        end
        if Settings.ClearWater then
            if Terrain then
                Terrain.WaterTransparency = 1
                Terrain.WaterWaveSize = 0
                Terrain.WaterWaveSpeed = 0
                Terrain.WaterReflectance = 0
                Terrain.WaterColor = Color3.fromRGB(255, 255, 255)
            end
            if force or now - lastStripAt >= VisualCfg.WaterCleanupInterval then
                lastStripAt = now
                stripWaterObjects()
            end
        end
    end

    local function restoreFullbright()
        Lighting.Ambient = OriginalValues.Ambient
        Lighting.OutdoorAmbient = OriginalValues.OutdoorAmbient
        Lighting.Brightness = OriginalValues.Brightness
    end
    local function restoreNoFog()
        Lighting.FogEnd = OriginalValues.FogEnd
        Lighting.FogStart = OriginalValues.FogStart
        Lighting.FogColor = OriginalValues.FogColor
        restoreAtmosphere()
    end
    local function restoreNoShadows()
        Lighting.GlobalShadows = OriginalValues.GlobalShadows
    end
    local function restoreClearWater()
        if Terrain then
            Terrain.WaterTransparency = OriginalValues.WaterTransparency
            Terrain.WaterWaveSize = OriginalValues.WaterWaveSize
            Terrain.WaterWaveSpeed = OriginalValues.WaterWaveSpeed
            Terrain.WaterColor = OriginalValues.WaterColor
            Terrain.WaterReflectance = OriginalValues.WaterReflectance
        end
    end
    local function restoreMaxZoom()
        LocalPlayer.CameraMaxZoomDistance = OriginalValues.MaxZoom
        LocalPlayer.CameraMinZoomDistance = OriginalValues.MinZoom
    end

    local function resetVisuals(silent)
        Settings.Fullbright = false
        Settings.NoFog = false
        Settings.NoShadows = false
        Settings.ClearWater = false
        Settings.AntiBlur = false
        Settings.MaxZoom = false
        restoreFullbright()
        restoreNoFog()
        restoreNoShadows()
        restoreClearWater()
        restoreOcean()
        restoreEffects()
        restoreMaxZoom()
        for _, key in ipairs({ "Fullbright", "NoFog", "NoShadows", "ClearWater", "AntiBlur", "MaxZoom" }) do
            local control = Controls[key]
            if control then
                control.Set(false, false)
            end
        end
        if not silent then
            log("Visuals restored to defaults", "ok")
            toast("Visuals", "All visual overrides were restored.", "ok")
        end
    end

    -- Metamethod hooks (kept behind one switch so unload disables them cleanly)
    local hooksActive = true
    local oldNamecall, oldNewIndex
    if type(hookmetamethod) == "function" and type(checkcaller) == "function" and type(getnamecallmethod) == "function" then
        pcall(function()
            oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
                local method = getnamecallmethod()
                if hooksActive and not unloaded and method == "ReadVoxels" and Settings.ClearWater and not checkcaller() then
                    local mats, occ = oldNamecall(self, ...)
                    if type(mats) == "table" then
                        for x = 1, #mats do
                            local sliceX = mats[x]
                            if type(sliceX) == "table" then
                                for y = 1, #sliceX do
                                    local sliceY = sliceX[y]
                                    if type(sliceY) == "table" then
                                        for z = 1, #sliceY do
                                            if sliceY[z] == Enum.Material.Water then
                                                sliceY[z] = Enum.Material.Air
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                    return mats, occ
                end
                return oldNamecall(self, ...)
            end)
        end)
        pcall(function()
            oldNewIndex = hookmetamethod(game, "__newindex", function(self, key, value)
                if hooksActive and not unloaded and not checkcaller() then
                    if self == LocalPlayer and Settings.MaxZoom then
                        if key == "CameraMaxZoomDistance" then
                            return oldNewIndex(self, key, VisualCfg.MaxZoomDistance)
                        end
                        if key == "CameraMinZoomDistance" then
                            return oldNewIndex(self, key, VisualCfg.MinZoomDistance)
                        end
                    end
                    if self == Lighting and (Settings.NoFog or Settings.ClearWater) then
                        if key == "FogEnd" or key == "FogStart" then
                            return oldNewIndex(self, key, 9e9)
                        end
                        if key == "FogColor" then
                            return oldNewIndex(self, key, Color3.fromRGB(255, 255, 255))
                        end
                    end
                    if self == Terrain and Settings.ClearWater then
                        if key == "WaterTransparency" then
                            return oldNewIndex(self, key, 1)
                        end
                        if key == "WaterColor" then
                            return oldNewIndex(self, key, Color3.fromRGB(255, 255, 255))
                        end
                    end
                end
                return oldNewIndex(self, key, value)
            end)
        end)
    end

    -- One low-frequency loop instead of two per-frame loops
    task.spawn(function()
        while not unloaded do
            local anyOn = Settings.Fullbright or Settings.NoFog or Settings.NoShadows or Settings.AntiBlur or Settings.ClearWater or Settings.MaxZoom
            if anyOn then
                pcall(applyVisuals, false)
            end
            task.wait(VisualCfg.RefreshInterval)
        end
    end)

    ----------------------------------------------------------------------------
    -- Fight camera unlock
    ----------------------------------------------------------------------------
    local OriginalFightCam = {}

    local function setDisableFightCam(state)
        Settings.DisableFightCam = state and true or false
        if not FishingSystem then
            local hum = getHumanoid()
            if hum then
                hum.CameraOffset = Vector3.zero
            end
            return
        end
        local ConfigModule = FishingSystem:FindFirstChild("Config")
        if ConfigModule then
            local ok, cfg = pcall(require, ConfigModule)
            if ok and type(cfg) == "table" and type(cfg.FightCam) == "table" then
                if Settings.DisableFightCam then
                    if not OriginalFightCam.config then
                        OriginalFightCam.config = {
                            enabled = cfg.FightCam.enabled,
                            turnRate = cfg.FightCam.turnRate,
                            follow = cfg.FightCam.follow,
                        }
                    end
                    cfg.FightCam.enabled = false
                    cfg.FightCam.turnRate = 0
                    cfg.FightCam.follow = 0
                elseif OriginalFightCam.config then
                    cfg.FightCam.enabled = OriginalFightCam.config.enabled
                    cfg.FightCam.turnRate = OriginalFightCam.config.turnRate
                    cfg.FightCam.follow = OriginalFightCam.config.follow
                    OriginalFightCam.config = nil
                end
            end
        end
        local Client = FishingSystem:FindFirstChild("Client")
        local fcModule = Client and Client:FindFirstChild("FightCam")
        if fcModule and fcModule:IsA("ModuleScript") then
            local ok, FightCam = pcall(require, fcModule)
            if ok and type(FightCam) == "table" then
                if Settings.DisableFightCam then
                    if not OriginalFightCam.saved then
                        OriginalFightCam.takeRotation = FightCam.takeRotation
                        OriginalFightCam.update = FightCam.update
                        OriginalFightCam.punch = FightCam.punch
                        OriginalFightCam.saved = true
                    end
                    if FightCam._state then
                        FightCam._state.on = false
                        FightCam._state.w = 0
                        FightCam._state.pending = Vector2.zero
                        FightCam._state.gaveUp = true
                    end
                    FightCam.takeRotation = function()
                        return Vector2.zero
                    end
                    FightCam.update = function()
                        local hum = getHumanoid()
                        if hum and hum.CameraOffset ~= Vector3.zero then
                            hum.CameraOffset = Vector3.zero
                        end
                    end
                    FightCam.punch = function() end
                elseif OriginalFightCam.saved then
                    FightCam.takeRotation = OriginalFightCam.takeRotation
                    FightCam.update = OriginalFightCam.update
                    FightCam.punch = OriginalFightCam.punch
                    OriginalFightCam.takeRotation = nil
                    OriginalFightCam.update = nil
                    OriginalFightCam.punch = nil
                    OriginalFightCam.saved = false
                end
            end
        end
        local hum = getHumanoid()
        if hum then
            hum.CameraOffset = Vector3.zero
        end
    end

    ----------------------------------------------------------------------------
    -- Zone Inspector
    ----------------------------------------------------------------------------
    local theme = config.Theme
    local zoneVersion = 0
    local zoneCards = {}
    local zoneFolder3D = nil
    local zoneListeners = {}
    local zoneCache = {}
    local speciesCache = {}

    local function cleanupZoneInspector()
        zoneVersion = zoneVersion + 1
        for _, conn in ipairs(zoneListeners) do
            pcall(function() conn:Disconnect() end)
        end
        zoneListeners = {}
        for _, card in ipairs(zoneCards) do
            if card.far then pcall(function() card.far:Destroy() end) end
            if card.near then pcall(function() card.near:Destroy() end) end
        end
        zoneCards = {}
        if zoneFolder3D then
            pcall(function() zoneFolder3D:Destroy() end)
            zoneFolder3D = nil
        end
        zoneCache = {}
        view.SetZoneHud(false)
    end

    local function toggleZoneInspector(state)
        Settings.ZoneInspector = state and true or false
        cleanupZoneInspector()
        if not Settings.ZoneInspector then
            log("Zone Inspector off", "info")
            return
        end
        if not FishingSystem then
            toast("Zone Inspector", "FishingSystem is missing — zone data is unavailable.", "warn")
            return
        end

        local version = zoneVersion

        task.spawn(function()
            task.wait(0.3)
            if unloaded or version ~= zoneVersion or not Settings.ZoneInspector then
                return
            end
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F3, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F3, false, game)
            end)
        end)

        local ConfigModule = FishingSystem:FindFirstChild("Config")
        local okCfg, GameConfig = pcall(function()
            return ConfigModule and require(ConfigModule) or {}
        end)
        if not okCfg or type(GameConfig) ~= "table" then
            GameConfig = {}
        end
        local school = GameConfig.School or {}
        local zonesCfg = GameConfig.Zones or {}
        local folderName = zonesCfg.folder or ZoneCfg.Folder
        local rarityColors = ZoneCfg.RarityColors
        local Fishes = FishingSystem:FindFirstChild("Fishes")
        local playerGui = LocalPlayer:WaitForChild("PlayerGui")

        local function getSpecies(fishId)
            if speciesCache[fishId] == nil then
                local data = nil
                local module = Fishes and Fishes:FindFirstChild(fishId)
                if module and module:IsA("ModuleScript") then
                    local ok, result = pcall(require, module)
                    if ok and type(result) == "table" then
                        data = result
                    end
                end
                if not data and Fishes then
                    for _, child in ipairs(Fishes:GetChildren()) do
                        if child:IsA("ModuleScript") then
                            local ok, result = pcall(require, child)
                            if ok and type(result) == "table" and result.displayName == fishId then
                                data = result
                                break
                            end
                        end
                    end
                end
                speciesCache[fishId] = data or false
            end
            return speciesCache[fishId] or nil
        end

        local function contains(part, point)
            local localPoint = part.CFrame:PointToObjectSpace(point)
            local size = part.Size
            local isCylinder = part:IsA("Part") and part.Shape == Enum.PartType.Cylinder
            if not isCylinder then
                return math.abs(localPoint.X) <= size.X / 2
                    and math.abs(localPoint.Y) <= size.Y / 2
                    and math.abs(localPoint.Z) <= size.Z / 2
            end
            local radius = math.min(size.Y, size.Z) / 2
            return math.abs(localPoint.X) <= size.X / 2
                and (localPoint.Y * localPoint.Y + localPoint.Z * localPoint.Z <= radius * radius)
        end

        local function collectZones()
            local list = {}
            local container = ReplicatedStorage:FindFirstChild("MapDebugZones") or workspace:FindFirstChild(folderName)
            if container then
                for _, desc in ipairs(container:GetDescendants()) do
                    if desc:IsA("BasePart") then
                        table.insert(list, desc)
                    end
                end
            end
            zoneCache = list
            return list
        end

        local function zoneAt(x, z)
            local point = Vector3.new(x, -1, z)
            if #zoneCache == 0 then
                collectZones()
            end
            local best, bestPriority, bestArea = nil, nil, nil
            for _, zone in ipairs(zoneCache) do
                if zone.Parent and contains(zone, point) then
                    local priority = zone:GetAttribute("Priority") or 0
                    local isCylinder = zone:IsA("Part") and zone.Shape == Enum.PartType.Cylinder
                    local area
                    if isCylinder then
                        area = math.pi * (math.min(zone.Size.Y, zone.Size.Z) / 2) ^ 2 * zone.Size.X
                    else
                        area = zone.Size.X * zone.Size.Y * zone.Size.Z
                    end
                    if not best or priority > bestPriority or (priority == bestPriority and area > bestArea) then
                        best, bestPriority, bestArea = zone, priority, area
                    end
                end
            end
            return best
        end

        local function poolOf(zone)
            local list = {}
            for entry in string.gmatch(zone:GetAttribute("FishPool") or "", "[^,]+") do
                local clean = string.match(entry, "^%s*(.-)%s*$")
                if clean ~= "" then
                    table.insert(list, clean)
                end
            end
            return list
        end

        local function densityOf(zone)
            local base = school.density or ZoneCfg.DefaultDensity
            local zoneDensity = zone and zone:GetAttribute("FishDensity") or nil
            local source
            if zoneDensity then
                source = "zone FishDensity"
            elseif zone then
                local habitat = zone:GetAttribute("Habitat")
                local habitatMult = (school.habitat or {})[habitat or ""] or ZoneCfg.DefaultHabitatMultiplier
                source = ("%.2g x %s %.2g"):format(base, (habitat == "" or not habitat) and "no habitat" or habitat, habitatMult)
            else
                source = "default"
            end
            local density = zoneDensity or (zone and base * ((school.habitat or {})[zone:GetAttribute("Habitat") or ""] or ZoneCfg.DefaultHabitatMultiplier)) or base
            local nearby = density * math.pi * ZoneCfg.DensityRadius * ZoneCfg.DensityRadius / 1000
            return density, source, nearby
        end

        local function zoneText(zone)
            local density, densitySource, nearby = densityOf(zone)
            local densityText = ("Fish density %.2f /1000 st² (%s)\n~%.1f fish within %d studs (avg; school)"):format(
                density, densitySource, nearby, ZoneCfg.DensityRadius
            )
            local lines = {}
            local poolList
            if zone then
                local habitat = zone:GetAttribute("Habitat") or ""
                local habitatText = habitat ~= "" and (" " .. habitat) or ""
                local displayName = string.upper(zone:GetAttribute("DisplayName") or zone.Name)
                table.insert(lines, ("<b>%s</b>  <font color='#9aa7b4'>(%s)</font>"):format(displayName, zone.Name))
                table.insert(lines, ("Priority : %d\nDifficulty : %d\n%s water%s"):format(
                    zone:GetAttribute("Priority") or 0,
                    zone:GetAttribute("Difficulty") or 1,
                    zone:GetAttribute("WaterType") or "Salt",
                    habitatText
                ))
                table.insert(lines, densityText)
                poolList = poolOf(zone)
                if #poolList == 0 then
                    poolList = zonesCfg.defaultPool or ZoneCfg.DefaultPool
                    table.insert(lines, "<i>no FishPool: uses default pool</i>")
                end
            else
                table.insert(lines, ("<b>%s</b>  <font color='#9aa7b4'>(no zone: server default)</font>"):format(
                    string.upper(zonesCfg.defaultName or ZoneCfg.DefaultName)
                ))
                table.insert(lines, "Difficulty : 1")
                table.insert(lines, densityText)
                poolList = zonesCfg.defaultPool or ZoneCfg.DefaultPool
            end

            local total = 0
            for _, fishId in ipairs(poolList) do
                local species = getSpecies(fishId)
                total = total + (species and tonumber(species.chance) or 0)
            end
            for _, fishId in ipairs(poolList) do
                local species = getSpecies(fishId)
                if species then
                    local chance = (tonumber(species.chance) or 1) / math.max(total, 1e-6) * 100
                    local weight = species.weight
                    local weightText = type(weight) == "table" and weight[1] and weight[2]
                        and ("  %s-%s lb"):format(weight[1], weight[2]) or ""
                    local color = rarityColors[species.rarity or ""] or "#ffffff"
                    table.insert(lines, ("- <font color='%s'>%-16s  %-10s</font>  %3d%%%s"):format(
                        color, species.displayName or fishId, species.rarity or "?", math.floor(chance + 0.5), weightText
                    ))
                else
                    table.insert(lines, ("- <font color='#ff6b6b'>%-16s (no species module)</font>"):format(fishId))
                end
            end
            return table.concat(lines, "\n")
        end

        local ConditionsModule = FishingSystem:FindFirstChild("Conditions")
        local Conditions = nil
        if ConditionsModule and ConditionsModule:IsA("ModuleScript") then
            local ok, result = pcall(require, ConditionsModule)
            if ok then
                Conditions = result
            end
        end

        local function conditionsText(pos)
            if not Conditions or type(Conditions.at) ~= "function" then
                return ""
            end
            local ok, result = pcall(Conditions.at, Vector3.new(pos.X, 0, pos.Z), workspace:GetServerTimeNow())
            if not ok or type(result) ~= "table" then
                return ""
            end
            return ("\nnow : <font color='#ffd27a'>%s (%d/100)</font>\nfish : <font color='#ffd27a'>x%.2f</font>\nbites : <font color='#ffd27a'>x%.2f</font>\nsize : <font color='#ffd27a'>+%.1f</font>"):format(
                tostring(result.grade or "?"),
                math.floor((tonumber(result.score) or 0) + 0.5),
                tonumber(result.density) or 1,
                tonumber(result.activity) or 1,
                tonumber(result.difficulty) or 0
            )
        end

        local function makeZoneLabel(adornee, text, yOffset, size)
            local billboard = Instance.new("BillboardGui")
            billboard.Name = "MapZoneLabel"
            billboard.Adornee = adornee
            billboard.ResetOnSpawn = false
            billboard.AlwaysOnTop = true
            billboard.MaxDistance = ZoneCfg.LabelFarDistance
            billboard.Size = size
            billboard.StudsOffsetWorldSpace = Vector3.new(0, yOffset + 25, 0)
            billboard.Parent = playerGui

            local label = Instance.new("TextLabel")
            label.Size = UDim2.fromScale(1, 0)
            label.AnchorPoint = Vector2.new(0.5, 1)
            label.Position = UDim2.fromScale(0.5, 1)
            label.AutomaticSize = Enum.AutomaticSize.Y
            label.BackgroundColor3 = theme.bg
            label.BackgroundTransparency = 0.12
            label.BorderSizePixel = 0
            label.TextColor3 = theme.text
            label.Font = Enum.Font.Code
            label.TextSize = 13
            label.RichText = true
            label.TextWrapped = true
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.TextYAlignment = Enum.TextYAlignment.Top
            label.Text = text
            label.Parent = billboard

            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(0, 8)
            c.Parent = label
            local s = Instance.new("UIStroke")
            s.Color = theme.divider
            s.Thickness = 1
            s.Transparency = 0.3
            s.Parent = label
            local p = Instance.new("UIPadding")
            p.PaddingLeft = UDim.new(0, 10)
            p.PaddingRight = UDim.new(0, 10)
            p.PaddingTop = UDim.new(0, 8)
            p.PaddingBottom = UDim.new(0, 8)
            p.Parent = label
            return billboard
        end

        local function drawZones()
            if zoneFolder3D then
                pcall(function() zoneFolder3D:Destroy() end)
                zoneFolder3D = nil
            end
            for _, card in ipairs(zoneCards) do
                if card.far then pcall(function() card.far:Destroy() end) end
                if card.near then pcall(function() card.near:Destroy() end) end
            end
            zoneCards = {}

            zoneFolder3D = Instance.new("Folder")
            zoneFolder3D.Name = "LockedInFishing_ZoneOverlay"

            local allZones = collectZones()
            local stackCounts = {}
            for _, zone in ipairs(allZones) do
                local priority = zone:GetAttribute("Priority") or 0
                local anchor = Instance.new("Part")
                anchor.Name = zone.Name
                anchor.Anchored = true
                anchor.CanCollide = false
                anchor.CanQuery = false
                anchor.CanTouch = false
                anchor.CastShadow = false
                anchor.Transparency = 1
                anchor.Size = Vector3.new(1, 1, 1)
                anchor.CFrame = CFrame.new(zone.Position.X, 0.8 + priority * 0.3, zone.Position.Z)
                anchor.Parent = zoneFolder3D

                local cell = ZoneCfg.StackCellSize
                local posKey = math.floor(zone.Position.X / cell + 0.5) .. "_" .. math.floor(zone.Position.Z / cell + 0.5)
                local stackIndex = stackCounts[posKey] or 0
                stackCounts[posKey] = stackIndex + 1
                local yOffset = ZoneCfg.StackBaseOffset + stackIndex * ZoneCfg.StackStep

                local far = makeZoneLabel(
                    anchor,
                    ("<b><font color='#ffffff'>%s</font></b>"):format(string.upper(zone:GetAttribute("DisplayName") or zone.Name)),
                    yOffset,
                    UDim2.fromOffset(260, 30)
                )
                local near = makeZoneLabel(anchor, zoneText(zone), yOffset, UDim2.fromOffset(380, 40))
                near.Enabled = false
                table.insert(zoneCards, { slab = anchor, far = far, near = near })
            end
            local cam = workspace.CurrentCamera
            if cam then
                zoneFolder3D.Parent = cam
            end
        end

        local zoneDirty = false
        local function requestDrawZones()
            if zoneDirty then
                return
            end
            zoneDirty = true
            task.delay(ZoneCfg.RedrawDebounce, function()
                zoneDirty = false
                if not unloaded and Settings.ZoneInspector and version == zoneVersion then
                    pcall(drawZones)
                end
            end)
        end

        local folder = ReplicatedStorage:FindFirstChild("MapDebugZones") or workspace:FindFirstChild(folderName)
        if folder then
            table.insert(zoneListeners, folder.DescendantAdded:Connect(function(child)
                if child:IsA("BasePart") then
                    requestDrawZones()
                end
            end))
            table.insert(zoneListeners, folder.DescendantRemoving:Connect(function(child)
                if child:IsA("BasePart") then
                    requestDrawZones()
                end
            end))
        end

        pcall(drawZones)
        view.SetZoneHud(true, "Detecting zone…")
        log("Zone Inspector on", "ok")

        task.spawn(function()
            local lastHudKey = ""
            while not unloaded and version == zoneVersion and Settings.ZoneInspector do
                task.wait(ZoneCfg.UpdateInterval)
                if not Settings.ZoneInspector or version ~= zoneVersion then
                    break
                end
                local cam = workspace.CurrentCamera
                local hrp = getHRP()
                local pos = hrp and hrp.Position or (cam and cam.CFrame.Position) or Vector3.zero
                local zone = zoneAt(pos.X, pos.Z)
                local hudKey = tostring(zone and zone:GetFullName() or "none")
                    .. "|" .. math.floor(pos.X / 8) .. "_" .. math.floor(pos.Z / 8)
                    .. "|" .. tostring(math.floor(workspace:GetServerTimeNow() / 30))
                if hudKey ~= lastHudKey then
                    lastHudKey = hudKey
                    local text = ("<b>YOU ARE IN</b>  (%d, %d)\n"):format(math.floor(pos.X + 0.5), math.floor(pos.Z + 0.5))
                        .. zoneText(zone)
                        .. conditionsText(pos)
                    view.SetZoneHud(true, text)
                end
                local camPos = cam and cam.CFrame.Position or pos
                for _, card in ipairs(zoneCards) do
                    if card.slab and card.slab.Parent and card.near and card.far then
                        local isNear = (card.slab.Position - camPos).Magnitude < ZoneCfg.NearDistance
                        if card.near.Enabled ~= isNear then
                            card.near.Enabled = isNear
                        end
                        if card.far.Enabled ~= (not isNear) then
                            card.far.Enabled = not isNear
                        end
                    end
                end
            end
        end)
    end

    ----------------------------------------------------------------------------
    -- ESP
    ----------------------------------------------------------------------------
    local function setDevESP(state)
        Settings.DevESP = state and true or false
        LocalPlayer:SetAttribute("FishESP", Settings.DevESP)
        safeFire(Action, "Esp", Settings.DevESP)
    end

    local ActiveSpecialESP = {}
    local specialList = config.SpecialFishESP

    local function removeSpecialESP(instance)
        local entry = ActiveSpecialESP[instance]
        if entry then
            if entry.gui then pcall(function() entry.gui:Destroy() end) end
            if entry.conn then pcall(function() entry.conn:Disconnect() end) end
            ActiveSpecialESP[instance] = nil
        end
    end

    local function clearAllSpecialESP()
        for instance in pairs(ActiveSpecialESP) do
            removeSpecialESP(instance)
        end
    end

    local function checkSpecialESP(instance)
        if not Settings.SpecialFishESP or unloaded or ActiveSpecialESP[instance] then
            return
        end
        if not instance:IsDescendantOf(workspace) then
            return
        end
        local lowerName = string.lower(instance.Name)
        local matched = nil
        for _, fishName in ipairs(specialList) do
            if string.find(lowerName, string.lower(fishName), 1, true) then
                matched = fishName
                break
            end
        end
        if not matched then
            return
        end
        local targetPart
        if instance:IsA("BasePart") then
            targetPart = instance
        elseif instance:IsA("Model") or instance:IsA("Folder") then
            targetPart = instance:FindFirstChildWhichIsA("BasePart", true)
        end
        if not targetPart then
            return
        end

        local gold = config.FishESPColors.default
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "LIF_SpecialESP_" .. instance.Name
        billboard.AlwaysOnTop = true
        billboard.MaxDistance = 5000
        billboard.Size = UDim2.fromOffset(220, 26)
        billboard.StudsOffset = Vector3.new(0, 5.5, 0)
        billboard.Adornee = targetPart

        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
        label.BackgroundTransparency = 0.15
        label.BorderSizePixel = 0
        label.Font = Enum.Font.GothamBold
        label.Text = "◆  " .. string.upper(matched) .. "  ◆"
        label.TextColor3 = gold
        label.TextSize = 11
        label.TextWrapped = false
        label.Parent = billboard
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = label
        local s = Instance.new("UIStroke")
        s.Color = gold
        s.Thickness = 1
        s.Transparency = 0.45
        s.Parent = label

        billboard.Parent = targetPart

        local conn = instance.AncestryChanged:Connect(function(_, parent)
            if not parent then
                removeSpecialESP(instance)
            end
        end)
        ActiveSpecialESP[instance] = { gui = billboard, conn = conn }
    end

    local function scanSpecialESP()
        clearAllSpecialESP()
        if not Settings.SpecialFishESP or unloaded then
            return
        end
        task.spawn(function()
            for _, desc in ipairs(workspace:GetDescendants()) do
                if unloaded or not Settings.SpecialFishESP then
                    return
                end
                if desc:IsA("Model") or desc:IsA("BasePart") then
                    checkSpecialESP(desc)
                end
            end
        end)
    end

    track(workspace.DescendantAdded:Connect(function(desc)
        if unloaded or not Settings.SpecialFishESP then
            return
        end
        if desc:IsA("Model") or desc:IsA("BasePart") then
            task.defer(function()
                if not unloaded and Settings.SpecialFishESP then
                    checkSpecialESP(desc)
                end
            end)
        end
    end))

    ----------------------------------------------------------------------------
    -- Fish Auto TP
    ----------------------------------------------------------------------------
    local isLockingFish = false
    local lockConn = nil

    local function stopFishLock()
        if lockConn then
            pcall(function() lockConn:Disconnect() end)
            lockConn = nil
        end
        isLockingFish = false
    end

    local function lockOnFish(fish)
        if unloaded or not fish or isLockingFish then
            return
        end
        if not fish:IsDescendantOf(workspace) then
            return
        end
        isLockingFish = true
        local startTime = os.clock()
        local holdDuration = Settings.LockDuration
        local heightOffset = Settings.TPHeight

        lockConn = RunService.Heartbeat:Connect(function()
            if unloaded then
                stopFishLock()
                return
            end
            local hrp = getHRP()
            if not hrp or not fish or not fish.Parent or not fish:IsDescendantOf(workspace) or os.clock() - startTime >= holdDuration then
                stopFishLock()
                return
            end
            local fishPos
            if fish:IsA("Model") then
                local ok, pivot = pcall(function()
                    return fish:GetPivot().Position
                end)
                fishPos = ok and pivot or nil
            elseif fish:IsA("BasePart") then
                fishPos = fish.Position
            end
            if fishPos and fishPos.Magnitude > 5 then
                hrp.CFrame = CFrame.new(fishPos + Vector3.new(0, heightOffset, 0))
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end
        end)
    end

    local function requestFishLock(fish)
        if unloaded or not fish or isLockingFish then
            return
        end
        task.spawn(function()
            task.wait(0.05)
            if unloaded or not fish.Parent or not fish:IsDescendantOf(workspace) then
                return
            end
            lockOnFish(fish)
        end)
    end

    if fishingVisuals then
        track(fishingVisuals.ChildAdded:Connect(function(child)
            if unloaded then
                return
            end
            if ActiveFishTP[child.Name] then
                requestFishLock(child)
            end
        end))
    else
        log("FishingVisuals not found — fish auto TP cannot watch new fish", "warn")
    end

    local function scanExistingFish(fishName)
        if not fishingVisuals then
            return
        end
        local existing = fishingVisuals:FindFirstChild(fishName)
        if existing then
            requestFishLock(existing)
        end
    end

    local function setFishTP(fishName, enabled)
        ActiveFishTP[fishName] = enabled and true or false
        if ActiveFishTP[fishName] then
            log("Auto TP armed: " .. fishName, "info")
            scanExistingFish(fishName)
        end
    end

    ----------------------------------------------------------------------------
    -- Waypoints
    ----------------------------------------------------------------------------
    local SaveFolder = config.SaveFolder

    local function ensureFolder()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            pcall(function()
                if not isfolder(SaveFolder) then
                    makefolder(SaveFolder)
                end
            end)
        end
    end

    local function sanitizeName(name)
        name = tostring(name or "")
        name = string.gsub(name, "[^%w_%- ]", "")
        name = string.match(name, "^%s*(.-)%s*$") or ""
        if #name > 32 then
            name = string.sub(name, 1, 32)
        end
        return name
    end

    local refreshWaypoints
    local waypointCallbacks = {
        teleport = function(name)
            local point = Settings.TPPoints[name]
            if type(point) ~= "table" then
                return
            end
            local hrp = getHRP()
            if not hrp then
                toast("Teleport", "Character is not ready.", "warn")
                return
            end
            hrp.CFrame = CFrame.new(point[1], point[2], point[3])
            log("Teleported to " .. name, "ok")
        end,
        delete = function(name)
            if Settings.TPPoints[name] then
                Settings.TPPoints[name] = nil
                if refreshWaypoints then
                    refreshWaypoints()
                end
                saveSettingsSoon()
                log("Waypoint deleted: " .. name, "warn")
            end
        end,
    }

    refreshWaypoints = function()
        local names = {}
        for name in pairs(Settings.TPPoints) do
            table.insert(names, name)
        end
        table.sort(names)
        view.SetWaypoints(names, waypointCallbacks)
    end

    local function saveWaypoint()
        local hrp = getHRP()
        if not hrp then
            toast("Waypoints", "Character is not ready.", "warn")
            return
        end
        local name = sanitizeName(Controls.WaypointName and Controls.WaypointName.GetText() or "")
        if name == "" then
            local count = 0
            for _ in pairs(Settings.TPPoints) do
                count = count + 1
            end
            name = "Point_" .. tostring(count + 1)
        end
        local existed = Settings.TPPoints[name] ~= nil
        local pos = hrp.Position
        Settings.TPPoints[name] = {
            math.floor(pos.X * 10 + 0.5) / 10,
            math.floor(pos.Y * 10 + 0.5) / 10,
            math.floor(pos.Z * 10 + 0.5) / 10,
        }
        refreshWaypoints()
        saveSettingsSoon()
        if Controls.WaypointName then
            Controls.WaypointName.SetText("", false)
        end
        if existed then
            log("Waypoint updated: " .. name, "ok")
            toast("Waypoints", "Updated \"" .. name .. "\" to your position.", "ok")
        else
            log("Waypoint saved: " .. name, "ok")
            toast("Waypoints", "Saved \"" .. name .. "\" at your position.", "ok")
        end
    end

    ----------------------------------------------------------------------------
    -- Profiles (one JSON file per profile + index + autoload marker)
    ----------------------------------------------------------------------------
    local INDEX_PATH = SaveFolder .. "/profiles.json"
    local AUTOLOAD_PATH = SaveFolder .. "/autoload.txt"

    local function profilePath(name)
        return SaveFolder .. "/" .. name .. ".json"
    end

    local function safeWrite(path, content)
        if type(writefile) ~= "function" then
            return false
        end
        local ok = pcall(writefile, path, content)
        return ok
    end

    local function safeRead(path)
        if type(readfile) ~= "function" or type(isfile) ~= "function" then
            return nil
        end
        local exists = false
        pcall(function() exists = isfile(path) end)
        if not exists then
            return nil
        end
        local ok, content = pcall(readfile, path)
        return ok and content or nil
    end

    local SETTINGS_PATH = SaveFolder .. "/" .. (config.SettingsFile or "settings.json")
    local settingsSaveToken = 0

    local function buildSettingsSnapshot()
        local settingsCopy = {}
        for k, v in pairs(Settings) do
            settingsCopy[k] = (type(v) == "table") and deepCopy(v) or v
        end
        local fishState = {}
        for name, enabled in pairs(ActiveFishTP) do
            fishState[name] = enabled
        end
        return {
            version = 1,
            savedAt = os.time(),
            settings = settingsCopy,
            fishTP = fishState,
        }
    end

    local function saveSettingsNow()
        ensureFolder()
        local ok, encoded = pcall(function()
            return HttpService:JSONEncode(buildSettingsSnapshot())
        end)
        if ok and encoded then
            safeWrite(SETTINGS_PATH, encoded)
        end
    end

    saveSettingsSoon = function()
        settingsSaveToken = settingsSaveToken + 1
        local token = settingsSaveToken
        task.delay(0.3, function()
            if token == settingsSaveToken and not unloaded then
                saveSettingsNow()
            end
        end)
    end

    local function readIndex()
        local list = {}
        local raw = safeRead(INDEX_PATH)
        if raw then
            local ok, decoded = pcall(function()
                return HttpService:JSONDecode(raw)
            end)
            if ok and type(decoded) == "table" then
                for _, name in ipairs(decoded) do
                    if type(name) == "string" and name ~= "" then
                        table.insert(list, name)
                    end
                end
            end
        end
        table.sort(list)
        return list
    end

    local function writeIndex(list)
        ensureFolder()
        return safeWrite(INDEX_PATH, HttpService:JSONEncode(list))
    end

    local function refreshProfiles(preferred)
        local list = readIndex()
        if Controls.ProfileDropdown then
            if #list == 0 then
                Controls.ProfileDropdown.SetItems({ "Default" }, preferred or "Default")
            else
                Controls.ProfileDropdown.SetItems(list, preferred)
            end
        end
        return list
    end

    local function buildSaveData()
        local data = buildSettingsSnapshot()
        data.version = 2
        return data
    end

    local function saveProfile(name, silent)
        name = sanitizeName(name)
        if name == "" then
            if not silent then
                toast("Profiles", "Enter a profile name first.", "warn")
            end
            return false
        end
        if type(writefile) ~= "function" then
            if not silent then
                toast("Profiles", "This executor does not support file writes.", "err")
            end
            return false
        end
        ensureFolder()
        local ok, encoded = pcall(function()
            return HttpService:JSONEncode(buildSaveData())
        end)
        if not ok or not safeWrite(profilePath(name), encoded) then
            if not silent then
                toast("Profiles", "Could not write the profile file.", "err")
            end
            return false
        end
        local list = readIndex()
        if not table.find(list, name) then
            table.insert(list, name)
            table.sort(list)
            writeIndex(list)
        end
        refreshProfiles(name)
        if Settings.AutoLoadConfig then
            safeWrite(AUTOLOAD_PATH, name)
        end
        log("Profile saved: " .. name, "ok")
        if not silent then
            toast("Profiles", "Saved profile \"" .. name .. "\".", "ok")
        end
        return true
    end

    local function syncControlsFromSettings()
        for key, control in pairs(Controls) do
            if control and control.Set then
                if type(key) == "string" and string.sub(key, 1, 7) == "FishTP_" then
                    local fishName = string.sub(key, 8)
                    if ActiveFishTP[fishName] ~= nil then
                        control.Set(ActiveFishTP[fishName], false)
                    end
                elseif Settings[key] ~= nil then
                    if type(key) == "string" and (string.sub(key, -7) == "Keybind" or key == "ToggleUI") then
                        control.Set(keyEnum(Settings[key], Enum.KeyCode.Unknown), false)
                    else
                        control.Set(Settings[key], false)
                    end
                end
            end
        end
        if Controls.Theme and Controls.Theme.SetSelected and Settings.Theme then
            Controls.Theme.SetSelected(Settings.Theme, false)
        end
    end

    local function applyLoadedState()
        local anyVisual = Settings.Fullbright or Settings.NoFog or Settings.NoShadows
            or Settings.AntiBlur or Settings.ClearWater or Settings.MaxZoom
        if anyVisual then
            pcall(applyVisuals, true)
        end
        if not Settings.Fullbright then restoreFullbright() end
        if not Settings.NoFog then restoreNoFog() end
        if not Settings.NoShadows then restoreNoShadows() end
        if not Settings.AntiBlur then restoreEffects() end
        if not Settings.ClearWater then restoreClearWater() end
        if not Settings.ClearWater and not Settings.NoFog then restoreOcean() end
        if not Settings.MaxZoom then restoreMaxZoom() end
        setDevESP(Settings.DevESP)
        if Settings.ZoneInspector then
            toggleZoneInspector(true)
        else
            cleanupZoneInspector()
        end
        setDisableFightCam(Settings.DisableFightCam)
        if Settings.SpecialFishESP then
            scanSpecialESP()
        else
            clearAllSpecialESP()
        end
        refreshPhaseDisplay()
        refreshWaypoints()
    end

    local function loadProfile(name, silent)
        name = sanitizeName(name)
        if name == "" then
            if not silent then
                toast("Profiles", "Pick a profile to load.", "warn")
            end
            return false
        end
        local raw = safeRead(profilePath(name))
        if not raw then
            if not silent then
                toast("Profiles", "Profile \"" .. name .. "\" was not found.", "warn")
            end
            return false
        end
        local ok, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if not ok or type(decoded) ~= "table" then
            if not silent then
                toast("Profiles", "Profile file is not valid JSON.", "err")
            end
            return false
        end
        applySettingsTable(decoded.settings)
        applyFishTPTable(decoded.fishTP)
        if Controls.ProfileDropdown then
            Controls.ProfileDropdown.SetSelected(name, false)
        end
        syncControlsFromSettings()
        applyLoadedState()
        saveSettingsNow()
        if Settings.AutoLoadConfig then
            safeWrite(AUTOLOAD_PATH, name)
        end
        log("Profile loaded: " .. name, "ok")
        if not silent then
            toast("Profiles", "Loaded profile \"" .. name .. "\".", "ok")
        end
        return true
    end

    local function deleteSelectedProfile()
        local selected = Controls.ProfileDropdown and Controls.ProfileDropdown.GetSelected()
        if not selected or selected == "Default" then
            toast("Profiles", "Pick a saved profile first.", "warn")
            return
        end
        local exists = false
        local path = profilePath(selected)
        if type(isfile) == "function" then
            pcall(function() exists = isfile(path) end)
        end
        if not exists then
            toast("Profiles", "Profile \"" .. tostring(selected) .. "\" is not saved on disk.", "warn")
            return
        end
        if type(delfile) == "function" then
            pcall(delfile, path)
            if type(isfile) == "function" then
                local autoloaded = safeRead(AUTOLOAD_PATH)
                if autoloaded and sanitizeName(autoloaded) == selected then
                    pcall(function()
                        if isfile(AUTOLOAD_PATH) then
                            delfile(AUTOLOAD_PATH)
                        end
                    end)
                end
            end
        end
        local list = readIndex()
        for i, entry in ipairs(list) do
            if entry == selected then
                table.remove(list, i)
                break
            end
        end
        writeIndex(list)
        refreshProfiles("Default")
        log("Profile deleted: " .. selected, "warn")
        toast("Profiles", "Deleted \"" .. tostring(selected) .. "\".", "ok")
    end

    local function resetToDefaults()
        local keptPoints = deepCopy(Settings.TPPoints)
        for k, v in pairs(deepCopy(DEFAULTS)) do
            Settings[k] = v
        end
        Settings.TPPoints = keptPoints
        for fishName in pairs(ActiveFishTP) do
            ActiveFishTP[fishName] = false
        end
        resetVisuals(true)
        syncControlsFromSettings()
        applyLoadedState()
        saveSettingsNow()
        log("Settings reset to defaults", "ok")
        toast("Settings", "All settings are back to their defaults.", "ok")
    end
    ----------------------------------------------------------------------------
    -- Keybind conflict check
    ----------------------------------------------------------------------------
    local KEYBIND_KEYS = {
        { Key = "ToggleUI", Label = "Hide GUI" },
        { Key = "AutoCastKeybind", Label = "Auto Cast" },
        { Key = "TwitchKeybind", Label = "Auto Twitch" },
    }

    local function checkKeybindConflicts(changedKey, silent)
        local value = Settings[changedKey]
        if type(value) ~= "string" or value == "" then
            return nil
        end
        for _, entry in ipairs(KEYBIND_KEYS) do
            if entry.Key ~= changedKey and Settings[entry.Key] == value then
                local msg = ("Key %s is already used by %s"):format(value, entry.Label)
                log("Keybind conflict: " .. msg, "warn")
                if not silent then
                    toast("Keybind conflict", msg .. ". Pick a different key.", "warn")
                end
                return entry.Key
            end
        end
        return nil
    end

    ----------------------------------------------------------------------------
    -- Server utilities
    ----------------------------------------------------------------------------
    local LOADER_SOURCE = ('loadstring(game:HttpGet("%s"))()'):format(config.LoaderUrl)

    local function findQueueOnTeleport()
        local ok1, q1 = pcall(function() return queue_on_teleport end)
        if ok1 and type(q1) == "function" then
            return q1
        end
        local ok2, q2 = pcall(function() return queueonteleport end)
        if ok2 and type(q2) == "function" then
            return q2
        end
        local env = (type(getgenv) == "function" and getgenv()) or _G
        if type(env) == "table" then
            if type(env.queue_on_teleport) == "function" then
                return env.queue_on_teleport
            end
            if type(env.queueonteleport) == "function" then
                return env.queueonteleport
            end
            if type(env.syn) == "table" and type(env.syn.queue_on_teleport) == "function" then
                return env.syn.queue_on_teleport
            end
            if type(env.fluxus) == "table" and type(env.fluxus.queue_on_teleport) == "function" then
                return env.fluxus.queue_on_teleport
            end
        end
        local ok3, synTable = pcall(function() return syn end)
        if ok3 and type(synTable) == "table" and type(synTable.queue_on_teleport) == "function" then
            return synTable.queue_on_teleport
        end
        return nil
    end

    local function queueAutoReload()
        if config.Reload and config.Reload.Enabled == false then
            return false
        end
        local queueFn = findQueueOnTeleport()
        if not queueFn then
            return false
        end
        local ok = pcall(queueFn, LOADER_SOURCE)
        return ok
    end

    -- Re-queue the loader on every server change: JobId change, player teleport
    -- state, and TeleportService events (when the executor exposes them).
    local lastJobId = game.JobId
    track(game:GetPropertyChangedSignal("JobId"):Connect(function()
        if unloaded then
            return
        end
        if game.JobId ~= lastJobId then
            lastJobId = game.JobId
            saveSettingsNow()
            queueAutoReload()
        end
    end))
    pcall(function()
        track(LocalPlayer.OnTeleport:Connect(function(state)
            if unloaded then
                return
            end
            if state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress then
                saveSettingsNow()
                queueAutoReload()
            end
        end))
    end)
    for _, eventName in ipairs({ "TeleportInitiated", "LocalPlayerTeleporting" }) do
        pcall(function()
            local sig = TeleportService[eventName]
            if typeof(sig) == "RBXScriptSignal" then
                track(sig:Connect(function()
                    if unloaded then
                        return
                    end
                    saveSettingsNow()
                    queueAutoReload()
                end))
            end
        end)
    end

    local function serverHop()
        local placeId = game.PlaceId
        log("Server hop — searching for an open server", "info")
        toast("Server Hop", "Searching for a different server…", "info")
        task.spawn(function()
            local cursor = nil
            local candidates = {}
            for _ = 1, config.ServerHop.Pages do
                if unloaded then
                    return
                end
                local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=%d"):format(placeId, config.ServerHop.PageLimit)
                if cursor then
                    url = url .. "&cursor=" .. tostring(cursor)
                end
                local ok, raw = pcall(function()
                    return game:HttpGet(url)
                end)
                if not ok or not raw then
                    break
                end
                local okDecode, parsed = pcall(function()
                    return HttpService:JSONDecode(raw)
                end)
                if not okDecode or type(parsed) ~= "table" or type(parsed.data) ~= "table" then
                    break
                end
                for _, server in ipairs(parsed.data) do
                    local playing = tonumber(server.playing)
                    local maxPlayers = tonumber(server.maxPlayers)
                    if server.id and server.id ~= game.JobId and playing and maxPlayers and playing < maxPlayers then
                        table.insert(candidates, tostring(server.id))
                    end
                end
                if parsed.nextPageCursor and parsed.nextPageCursor ~= "null" and parsed.nextPageCursor ~= "" then
                    cursor = parsed.nextPageCursor
                else
                    break
                end
                task.wait(config.ServerHop.PageDelay)
            end
            if #candidates == 0 then
                log("Server hop found no open servers", "warn")
                toast("Server Hop", "No open servers were found. Try again in a moment.", "warn")
                return
            end
            if unloaded then
                return
            end
            local target = candidates[math.random(1, #candidates)]
            log("Server hop — joining " .. target, "ok")
            saveSettingsNow()
            queueAutoReload()
            pcall(function()
                TeleportService:TeleportToPlaceInstance(placeId, target, LocalPlayer)
            end)
        end)
    end

    local function rejoinServer()
        log("Rejoining the current server", "info")
        toast("Rejoin", "Rejoining this server…", "info")
        saveSettingsNow()
        queueAutoReload()
        pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end)
    end

    ----------------------------------------------------------------------------
    -- Bind controls
    ----------------------------------------------------------------------------
    local function bindToggle(key, handler)
        local control = Controls[key]
        if not control then
            return
        end
        control.Set(Settings[key], false)
        control.OnChanged(function(value)
            Settings[key] = value
            handler(value)
            saveSettingsSoon()
        end)
    end

    bindToggle("AutoHook", function(value)
        log("Auto Hook " .. (value and "on" or "off"), "info")
        refreshPhaseDisplay()
    end)
    bindToggle("AutoReel", function(value)
        log("Auto Reel " .. (value and "on" or "off"), "info")
        refreshPhaseDisplay()
    end)
    bindToggle("AutoCast", function(value)
        log("Auto Cast " .. (value and "on" or "off"), "info")
        refreshPhaseDisplay()
    end)
    bindToggle("AutoTwitch", function(value)
        log("Auto Twitch " .. (value and "on" or "off"), "info")
    end)
    bindToggle("AntiAFK", function(value)
        log("Anti AFK " .. (value and "on" or "off"), "info")
    end)

    for _, key in ipairs({ "ReelDelay", "CastDelay", "TwitchDelay", "LockDuration", "TPHeight", "AntiAFKInterval" }) do
        local control = Controls[key]
        if control then
            control.Set(Settings[key], false)
            control.OnChanged(function(value)
                Settings[key] = value
                saveSettingsSoon()
            end)
        end
    end

    for _, key in ipairs({ "AutoCastKeybind", "TwitchKeybind", "ToggleUI" }) do
        local control = Controls[key]
        if control then
            control.Set(keyEnum(Settings[key], Enum.KeyCode.Unknown), false)
            control.OnChanged(function(keyCode)
                if keyCode and keyCode ~= Enum.KeyCode.Unknown then
                    Settings[key] = keyCode.Name
                else
                    Settings[key] = ""
                end
                checkKeybindConflicts(key)
                saveSettingsSoon()
            end)
        end
    end

    bindToggle("Fullbright", function(value)
        if value then
            pcall(applyVisuals, true)
        else
            restoreFullbright()
        end
    end)
    bindToggle("NoFog", function(value)
        if value then
            pcall(applyVisuals, true)
        else
            restoreNoFog()
            if not Settings.ClearWater then
                restoreOcean()
            end
        end
    end)
    bindToggle("NoShadows", function(value)
        if value then
            pcall(applyVisuals, true)
        else
            restoreNoShadows()
        end
    end)
    bindToggle("AntiBlur", function(value)
        if value then
            pcall(applyVisuals, true)
        else
            restoreEffects()
        end
    end)
    bindToggle("ClearWater", function(value)
        if value then
            pcall(applyVisuals, true)
        else
            restoreClearWater()
            if not Settings.NoFog then
                restoreOcean()
            end
        end
    end)
    bindToggle("MaxZoom", function(value)
        if value then
            enforceMaxZoom()
            pcall(applyVisuals, true)
        else
            restoreMaxZoom()
        end
    end)

    bindToggle("DisableFightCam", function(value)
        setDisableFightCam(value)
        log("FightCam " .. (value and "disabled" or "restored"), "info")
    end)

    bindToggle("ZoneInspector", function(value)
        toggleZoneInspector(value)
    end)

    bindToggle("DevESP", function(value)
        setDevESP(value)
        log("Dev ESP " .. (value and "on" or "off"), "info")
    end)

    bindToggle("SpecialFishESP", function(value)
        if value then
            scanSpecialESP()
            log("Special fish highlight on", "ok")
        else
            clearAllSpecialESP()
            log("Special fish highlight off", "info")
        end
    end)

    for _, list in ipairs({ FishTPCfg.Mythic, FishTPCfg.Legendary }) do
        for _, fishName in ipairs(list) do
            local control = Controls["FishTP_" .. fishName]
            if control then
                control.Set(ActiveFishTP[fishName], false)
                control.OnChanged(function(value)
                    setFishTP(fishName, value)
                    saveSettingsSoon()
                end)
            end
        end
    end

    bindToggle("AutoLoadConfig", function(value)
        if value then
            local selected = Controls.ProfileDropdown and Controls.ProfileDropdown.GetSelected()
            if selected and selected ~= "Default" then
                ensureFolder()
                safeWrite(AUTOLOAD_PATH, selected)
            end
        elseif type(delfile) == "function" and type(isfile) == "function" then
            pcall(function()
                if isfile(AUTOLOAD_PATH) then
                    delfile(AUTOLOAD_PATH)
                end
            end)
        end
    end)

    local themeControl = Controls.Theme
    if themeControl and themeControl.SetSelected then
        themeControl.SetSelected(Settings.Theme, false)
        themeControl.OnSelected(function(value)
            if type(value) ~= "string" or not config.Themes[value] then
                return
            end
            Settings.Theme = value
            saveSettingsSoon()
            log("Theme saved: " .. value .. " (reload the script to apply it)", "info")
            toast("Theme", "Theme saved. Reload the script to apply \"" .. value .. "\".", "info")
        end)
    end

    local function onClick(key, fn)
        local control = Controls[key]
        if control then
            control.OnClick(fn)
        end
    end

    onClick("EquipRod", function()
        equipRod()
        log("Rod equipped", "info")
    end)

    onClick("CastNow", function()
        if not Action then
            toast("Cast", "Action remote is not ready.", "warn")
            return
        end
        local cam = workspace.CurrentCamera
        local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, 1)
        equipRod()
        task.delay(Combat.CastWindup, function()
            if unloaded then
                return
            end
            safeFire(Action, "Cast", look, 1)
            Counters.Casts = Counters.Casts + 1
            view.SetStat("Casts", tostring(Counters.Casts))
            log("Manual cast sent", "ok")
        end)
    end)

    onClick("StopAutomation", function()
        for _, key in ipairs({ "AutoHook", "AutoReel", "AutoCast", "AutoTwitch" }) do
            local control = Controls[key]
            if control then
                control.Set(false)
            end
        end
        toast("Automation", "All fishing automation is off.", "ok")
    end)

    onClick("ResetVisuals", function()
        resetVisuals(false)
        saveSettingsSoon()
    end)
    onClick("ResetVisualsPage", function()
        resetVisuals(false)
        saveSettingsSoon()
    end)
    onClick("SaveWaypoint", saveWaypoint)
    onClick("ServerHop", serverHop)
    onClick("RejoinServer", rejoinServer)

    onClick("SaveProfile", function()
        local typed = sanitizeName(Controls.ProfileName and Controls.ProfileName.GetText() or "")
        if typed == "" then
            local selected = Controls.ProfileDropdown and Controls.ProfileDropdown.GetSelected()
            if selected and selected ~= "Default" then
                typed = selected
            end
        end
        if typed == "" then
            toast("Profiles", "Enter a profile name (or pick a saved one) first.", "warn")
            return
        end
        saveProfile(typed, false)
    end)

    onClick("LoadProfile", function()
        local selected = Controls.ProfileDropdown and Controls.ProfileDropdown.GetSelected()
        if not selected or selected == "Default" then
            toast("Profiles", "Pick a saved profile to load.", "warn")
            return
        end
        loadProfile(selected, false)
    end)

    onClick("DeleteProfile", deleteSelectedProfile)
    onClick("ResetDefaults", resetToDefaults)

    ----------------------------------------------------------------------------
    -- Global keybinds (one listener for every toggle key)
    ----------------------------------------------------------------------------
    local function toggleControl(key)
        local control = Controls[key]
        if control and control.Toggle then
            control.Toggle()
        end
    end

    track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if unloaded or gameProcessed then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        local key = input.KeyCode
        if key == Enum.KeyCode.Unknown then
            return
        end
        if view.IsCapturing and view.IsCapturing() then
            return
        end
        if view.IsTyping and view.IsTyping() then
            return
        end
        local name = key.Name
        if Settings.ToggleUI ~= "" and name == Settings.ToggleUI then
            view.ToggleVisible()
            return
        end
        if Settings.TwitchKeybind ~= "" and name == Settings.TwitchKeybind then
            toggleControl("AutoTwitch")
        elseif Settings.AutoCastKeybind ~= "" and name == Settings.AutoCastKeybind then
            toggleControl("AutoCast")
        end
    end))

    ----------------------------------------------------------------------------
    -- Startup
    ----------------------------------------------------------------------------
    refreshWaypoints()
    refreshProfiles()
    syncControlsFromSettings()

    for _, entry in ipairs(KEYBIND_KEYS) do
        checkKeybindConflicts(entry.Key, true)
    end

    local reloadQueued = queueAutoReload()
    if not reloadQueued and not (config.Reload and config.Reload.Enabled == false) then
        log("Executor has no queue_on_teleport — auto reload after teleport is off", "warn")
    end

    if Settings.DevESP then
        setDevESP(true)
    end
    if Settings.SpecialFishESP then
        task.defer(function()
            if not unloaded then
                scanSpecialESP()
            end
        end)
    end
    if Settings.ZoneInspector then
        task.defer(function()
            if not unloaded then
                toggleZoneInspector(true)
            end
        end)
    end
    if Settings.DisableFightCam then
        setDisableFightCam(true)
    end

    if Settings.AutoLoadConfig then
        local lastName = safeRead(AUTOLOAD_PATH)
        lastName = lastName and sanitizeName(lastName) or ""
        if lastName ~= "" then
            task.defer(function()
                if not unloaded then
                    loadProfile(lastName, true)
                end
            end)
        end
    end

    equipRod()
    log("Locked In Fishing " .. config.Version .. " ready", "ok")
    if Settings.ToggleUI ~= "" then
        log("Press " .. Settings.ToggleUI .. " to show or hide the window", "info")
        toast("Locked In Fishing", "Loaded " .. config.Version .. " — press " .. Settings.ToggleUI .. " to hide the window.", "ok")
    else
        log("No toggle key bound. Use the close button or Unload Script to close the window.", "info")
        toast("Locked In Fishing", "Loaded " .. config.Version, "ok")
    end

    ----------------------------------------------------------------------------
    -- Unload (full teardown, restores game state, destroys the UI)
    ----------------------------------------------------------------------------
    local function unload()
        if unloaded then
            return
        end
        saveSettingsNow()
        unloaded = true
        local queueFn = findQueueOnTeleport()
        if queueFn then
            pcall(queueFn, "")
        end
        hooksActive = false
        local env = (type(getgenv) == "function" and getgenv()) or _G
        if env then
            env.LockedInFishing_Running = nil
            env.LockedInFishing_Destroy = nil
        end
        if type(hookmetamethod) == "function" then
            if oldNamecall then
                pcall(hookmetamethod, game, "__namecall", oldNamecall)
                oldNamecall = nil
            end
            if oldNewIndex then
                pcall(hookmetamethod, game, "__newindex", oldNewIndex)
                oldNewIndex = nil
            end
        end

        for _, conn in ipairs(conns) do
            pcall(function() conn:Disconnect() end)
        end
        conns = {}
        stopFishLock()

        for _, key in ipairs({ "AutoHook", "AutoReel", "AutoCast", "AutoTwitch", "AntiAFK" }) do
            Settings[key] = false
        end
        resetVisuals(true)
        setDisableFightCam(false)
        LocalPlayer:SetAttribute("FishESP", false)
        safeFire(Action, "Esp", false)

        clearAllSpecialESP()
        cleanupZoneInspector()

        for fishName in pairs(ActiveFishTP) do
            ActiveFishTP[fishName] = false
        end

        pcall(function() view.Destroy() end)
    end

    view.Callbacks.Unload = unload
    return { unload = unload }
end
