# MakeANewFruit

LyraHub-style automation suite for **Make a New Fruit**, built from the
reconstructed *Mix 2 Fruit V1* behaviour.

## Load

Paste this line into your executor:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/LyraTheGuy/XRoblox/staging/MakeANewFruit/bootstrap.lua"))()
```

It fetches everything from the `staging` branch on GitHub. Press **K** to hide
or show the window.

## Features

| Tab | Feature |
|---|---|
| Farm | Auto Farm, Auto Sell All, Ripe Fruit Only, Tween Speed slider |
| Shop | Auto Buy Seeds, Buy Seeds Now, seed counter |
| Player | Anti AFK, Auto Lounge Click, Walk Speed slider |
| Settings | Hide key, build, Unload button |

## Auto farm movement

Auto farm does **not** fly and does **not** teleport. `core.lua -> ctx.travelTo`
moves the `HumanoidRootPart` with `TweenService`:

- tween time = flat distance / `Tween Speed` (studs per second)
- the character keeps its current Y, so it stays on the ground plane
- the root is anchored only during the tween and is released right after
- toggling Auto Farm off cancels the running tween at once

All tunables live in `config.lua -> Farm`:

```lua
TweenSpeed = 45,        -- studs per second
MinTweenSpeed = 10,
MaxTweenSpeed = 150,
ClickDelay = 0.15,      -- after arriving
HarvestDelay = 0.15,    -- after each harvest
IdleWait = 1,           -- no ripe fruit
MaxFruitsPerCycle = 12,
SellDelay = 2,
```

## Game paths (verified against the reconstructed script)

```lua
workspace.Gardens.<garden>.OwnerBoard.PlayerName  -- your garden
workspace.Plants.<garden name>.<plant>.Fruits     -- fruit parts
fruit:GetAttribute("RipeAt")                       -- compared with workspace:GetServerTimeNow()
PlayerGui.SeedShop.Panel.Body.List                 -- seed rows
PlayerGui.Lounge.Circle                            -- lounge click target
```

Harvest tries, in order: a `ProximityPrompt`, a `ClickDetector`, then a
simulated screen click. Sell tries a GUI button whose name or text contains
"sell", then a sell `ProximityPrompt` in the workspace.

## Files

```
MakeANewFruit/
├─ bootstrap.lua   # loader
├─ main.lua        # run guard, fetch order, module loading
├─ config.lua      # theme, paths, tunables
├─ gui.lua         # LyraHub-style window, tabs, toggles, sliders
├─ core.lua        # ctx: state, tween travel, lookups, harvest/sell, cleanup
└─ modules/
   ├─ farm.lua     # auto farm loop
   ├─ shop.lua     # seed shop automation
   └─ misc.lua     # anti-afk, walk speed, lounge
```

Every loop checks `ctx.destroyed` and its own running flag, and every cleanup
handler runs on Unload or when the window is closed.
