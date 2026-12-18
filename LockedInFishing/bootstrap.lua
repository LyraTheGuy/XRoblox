-- LockedInFishing/bootstrap.lua
-- Entry point. Paste this file into your executor (or loadstring its raw URL):
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/LyraTheGuy/XRoblox/refs/heads/main/LockedInFishing/bootstrap.lua"))()
--
-- If an older copy is still running, it is unloaded first, then the script starts again.

local USER = "LyraTheGuy"
local REPO = "XRoblox"
local FOLDER = "LockedInFishing"
local BRANCH = "main"

local BASE_URL = ("https://raw.githubusercontent.com/%s/%s/%s/%s/"):format(USER, REPO, BRANCH, FOLDER)

local function getEnv()
    if type(getgenv) == "function" then
        return getgenv()
    end
    return _G
end

local GUI_NAMES = {
    LockedInFishing_UI = true,
    LockedInFishing_ZoneHud = true,
    LockedInFishing_Toast = true,
    LockedInFishing_Error = true,
}

local OBJ_NAMES = {
    LockedInFishing_ZoneOverlay = true,
    LIF_AirwalkPlatform = true,
    LIF_FlyVelocity = true,
    LIF_FlyGyro = true,
}

-- Unload the old copy (if alive), then remove any leftover UI or world objects.
local function destroyOld()
    local env = getEnv()
    if env.LockedInFishing_Running then
        if type(env.LockedInFishing_Destroy) == "function" then
            pcall(env.LockedInFishing_Destroy)
        end
        env.LockedInFishing_Destroy = nil
        env.LockedInFishing_Running = nil
    end

    local Players = game:GetService("Players")
    local lp = Players.LocalPlayer

    local containers = {}
    pcall(function()
        table.insert(containers, game:GetService("CoreGui"))
    end)
    if lp then
        pcall(function()
            table.insert(containers, lp:FindFirstChild("PlayerGui"))
        end)
    end
    for _, container in ipairs(containers) do
        if container then
            for _, obj in ipairs(container:GetChildren()) do
                if GUI_NAMES[obj.Name] then
                    pcall(function()
                        obj:Destroy()
                    end)
                end
            end
        end
    end

    local world = {}
    pcall(function()
        table.insert(world, game:GetService("Workspace"))
    end)
    if lp and lp.Character then
        table.insert(world, lp.Character)
    end
    for _, parent in ipairs(world) do
        for _, obj in ipairs(parent:GetChildren()) do
            if OBJ_NAMES[obj.Name] then
                pcall(function()
                    obj:Destroy()
                end)
            end
        end
    end
end

local function fetch(url, name)
    local sep = string.find(url, "?") and "&" or "?"
    local freshUrl = url .. sep .. "v=" .. tostring(os.time())
    local ok, result = pcall(function()
        return game:HttpGet(freshUrl)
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

destroyOld()

-- Pass BASE_URL as a vararg so main.lua receives it through `...`
local mainChunk = compile(fetch(BASE_URL .. "main.lua", "main.lua"), "main.lua")
mainChunk(BASE_URL)
