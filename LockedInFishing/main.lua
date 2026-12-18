-- LockedInFishing/main.lua
-- Composition root. Loads config -> gui -> core in order and wires them:
--
--     config.lua  ->  gui.lua (builds the view)  ->  core.lua(view, config)
--
-- Everything is fetched from the folder's raw GitHub URLs. If a file fails,
-- a small on-screen error popup shows the failing file and reason.

local BASE_URL = ...
if type(BASE_URL) ~= "string" or BASE_URL == "" then
    BASE_URL = "https://raw.githubusercontent.com/LyraTheGuy/XRoblox/refs/heads/main/LockedInFishing/"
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

local function showErrorGui(message)
    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer
    local gui = Instance.new("ScreenGui")
    gui.Name = "LockedInFishing_Error"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 9999
    pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(420, 130)
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.new(0.5, 0, 0.5, 0)
    frame.BackgroundColor3 = Color3.fromRGB(26, 12, 12)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = frame
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 90, 90)
    stroke.Thickness = 1.5
    stroke.Parent = frame

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -24, 1, -24)
    label.Position = UDim2.fromOffset(12, 12)
    label.BackgroundTransparency = 1
    label.Text = "Locked In Fishing failed to load:\n" .. tostring(message)
    label.TextColor3 = Color3.fromRGB(255, 120, 120)
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 12
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.Parent = frame

    task.delay(20, function()
        pcall(function() gui:Destroy() end)
    end)
end

local function getEnv()
    if type(getgenv) == "function" then
        return getgenv()
    end
    return _G
end

local function run()
    local config = compile(fetch(BASE_URL .. "config.lua", "config.lua"), "config.lua")()
    assert(type(config) == "table", "config.lua must return a table")

    -- Load auto-saved settings before the GUI is built so the saved theme applies on startup.
    local HttpService = game:GetService("HttpService")
    local function readSettingsFile()
        if type(isfile) ~= "function" or type(readfile) ~= "function" then
            return nil
        end
        local path = config.SaveFolder .. "/" .. (config.SettingsFile or "settings.json")
        local okExists, exists = pcall(isfile, path)
        if not okExists or not exists then
            return nil
        end
        local okRead, raw = pcall(readfile, path)
        if not okRead or type(raw) ~= "string" or raw == "" then
            return nil
        end
        local okDecode, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if not okDecode or type(decoded) ~= "table" then
            return nil
        end
        return decoded
    end

    local saved = readSettingsFile()
    if type(saved) == "table" then
        local savedSettings = saved.settings
        if type(savedSettings) == "table" and type(savedSettings.Theme) == "string" and config.Themes[savedSettings.Theme] then
            config.ThemeName = savedSettings.Theme
            config.Theme = config.Themes[savedSettings.Theme]
        end
        config.LoadedSettings = saved
    end

    local guiFactory = compile(fetch(BASE_URL .. "gui.lua", "gui.lua"), "gui.lua")()
    assert(type(guiFactory) == "function", "gui.lua must return a factory function")

    local view = guiFactory(config)
    assert(type(view) == "table", "gui.lua must return a view table")

    local coreFactory = compile(fetch(BASE_URL .. "core.lua", "core.lua"), "core.lua")()
    assert(type(coreFactory) == "function", "core.lua must return a factory function")

    local handle = coreFactory(view, config)
    local env = getEnv()
    if type(handle) == "table" and type(handle.unload) == "function" then
        env.LockedInFishing_Destroy = function()
            pcall(handle.unload)
        end
    end
    env.LockedInFishing_Running = true
end

local ok, err = pcall(run)
if not ok then
    showErrorGui(err)
    error(err)
end
