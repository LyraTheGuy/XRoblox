-- MakeANewFruit/main.lua
-- Composition root: config -> gui -> core -> feature modules.
-- Loaded by bootstrap.lua with BASE_URL passed as vararg.

local BASE_URL = ...
local LYRAHUB_URL = BASE_URL:gsub("/MakeANewFruit/", "/LyraHub/")

-- ----------------------------------------------------------------------------
-- DUPLICATE-RUN GUARD
-- ----------------------------------------------------------------------------
do
    if _G.MAKEANEWFRUIT_RUNNING then
        if type(_G.__MakeANewFruit_Destroy) == "function" then
            warn("[MakeANewFruit] Script is already running — skipping duplicate execution.")
            return
        end
        warn("[MakeANewFruit] Stale run flag found (previous copy crashed) — continuing.")
        _G.MAKEANEWFRUIT_RUNNING = nil
    end
    _G.MAKEANEWFRUIT_RUNNING = true
end

local function fetch(url, name)
    local ok, result = pcall(function()
        return game:HttpGet(url)
    end)
    if not ok or not result or result == "404: Not Found" or result == "Not Found" then
        error("Failed to fetch " .. tostring(name) .. " from " .. tostring(url))
    end
    return result
end

local function compile(source, name)
    local fn, err = loadstring(source)
    if not fn then
        error("Failed to compile " .. tostring(name) .. ": " .. tostring(err))
    end
    return fn
end

local function loadModule(name)
    local chunk = compile(fetch(BASE_URL .. "modules/" .. name .. ".lua", name), name)
    local factory = chunk()
    if type(factory) ~= "function" then
        error("modules/" .. name .. ".lua did not return a function")
    end
    return factory
end

local config = nil

local function showErrorGui(msg)
    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer
    local theme = (config and config.Theme) or {}
    local errGui = Instance.new("ScreenGui")
    errGui.Name = "MakeANewFruit_Error"
    errGui.ResetOnSpawn = false
    errGui.DisplayOrder = 9999
    pcall(function() errGui.Parent = game:GetService("CoreGui") end)
    if not errGui.Parent then
        errGui.Parent = lp:WaitForChild("PlayerGui")
    end

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(400, 120)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.new(0.5, 0, 0.5, 0)
    frame.BackgroundColor3 = theme.panel or Color3.fromRGB(14, 38, 27)
    frame.BorderSizePixel = 0
    frame.Parent = errGui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = frame
    local stroke = Instance.new("UIStroke")
    stroke.Color = theme.danger or Color3.fromRGB(232, 96, 96)
    stroke.Thickness = 1.5
    stroke.Parent = frame

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 1, -20)
    lbl.Position = UDim2.fromOffset(10, 10)
    lbl.BackgroundTransparency = 1
    lbl.Text = "MakeANewFruit Error:\n" .. tostring(msg)
    lbl.TextColor3 = theme.danger or Color3.fromRGB(247, 142, 142)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Top
    lbl.Parent = frame

    task.delay(15, function()
        pcall(function() errGui:Destroy() end)
    end)
end

-- ----------------------------------------------------------------------------
-- CONFIG
-- ----------------------------------------------------------------------------
do
    local ok, result = pcall(function()
        return compile(fetch(BASE_URL .. "config.lua", "config.lua"), "config.lua")()
    end)
    if not ok or type(result) ~= "table" then
        _G.MAKEANEWFRUIT_RUNNING = nil
        showErrorGui("config.lua failed: " .. tostring(result))
        return
    end
    config = result
end

-- ----------------------------------------------------------------------------
-- GUI
-- ----------------------------------------------------------------------------
local unloadOk, unload = pcall(function()
    return compile(fetch(LYRAHUB_URL .. "views/components/unload.lua", "unload.lua"), "unload.lua")()
end)
if not unloadOk then
    _G.MAKEANEWFRUIT_RUNNING = nil
    showErrorGui("unload.lua failed: " .. tostring(unload))
    return
end

local guiOk, gui = pcall(function()
    local guiFactory = compile(fetch(BASE_URL .. "gui.lua", "gui.lua"), "gui.lua")()
    return guiFactory(config, unload)
end)
if not guiOk then
    _G.MAKEANEWFRUIT_RUNNING = nil
    showErrorGui("gui.lua execution failed:\n" .. tostring(gui))
    return
end

-- ----------------------------------------------------------------------------
-- CORE
-- ----------------------------------------------------------------------------
local coreOk, ctx = pcall(function()
    return compile(fetch(BASE_URL .. "core.lua", "core.lua"), "core.lua")()(gui, config)
end)
if not coreOk then
    _G.MAKEANEWFRUIT_RUNNING = nil
    showErrorGui("core.lua execution failed:\n" .. tostring(ctx))
    return
end

-- ----------------------------------------------------------------------------
-- FEATURE MODULES
-- ----------------------------------------------------------------------------
for _, name in ipairs({ "farm", "shop", "misc" }) do
    local ok, err = pcall(function()
        local instance = loadModule(name)(ctx)
        if type(instance) == "table" then
            ctx[name] = instance
            if type(instance.Init) == "function" then
                instance.Init()
            end
        end
    end)
    if not ok then
        showErrorGui("Module '" .. name .. "' failed:\n" .. tostring(err))
    end
end
