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
| Farm | Auto Farm, Auto Sell All, Sell Now, Ripe Fruit Only, Tween Speed slider |
| Shop | Auto Buy Seeds, Buy Now, Buy Every Seed, Max Buys Per Pass, seed picker with a search box |
| Player | Anti AFK, Auto Lounge Click, Walk Speed slider |
| Settings | Hide key, build, Debug Print button, Unload button |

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
HarvestTimeout = 0.25,  -- wait for the pick to show after one input
ClickDelay = 0.08,      -- after arriving
HarvestDelay = 0.08,    -- after each harvest
IdleWait = 1,           -- no ripe fruit
MaxFruitsPerCycle = 12,
SellDelay = 2,
```

## Game paths (verified against the reconstructed script)

```lua
workspace.Gardens.<garden>.OwnerBoard.PlayerName  -- your garden
workspace.Plants.<garden name>.<plant>.Fruits     -- fruit parts
fruit:GetAttribute("RipeAt")                       -- compared with workspace:GetServerTimeNow()
ReplicatedStorage.Assets.Seeds                     -- seed names
ReplicatedStorage.Remotes.BuySeed                  -- InvokeServer(seed name)
ReplicatedStorage.Remotes.OpenShop                 -- OnClientEvent("Seeds") opens the shop
ReplicatedStorage.Remotes.SellFruits               -- InvokeServer("All", false, false)
PlayerGui.Lounge.Circle                            -- lounge click target
```

Buying is limited on purpose. The Shop tab has a seed picker: type in the search
box to find a seed, then click it to turn it on or off. Only the picked seeds
get bought. `Max Buys Per Pass` caps every pass, even when `Buy Every Seed` is
on (default 3, slider 1-25).

A buy pass fires the game's OpenShop signal once, the same way the game's own
button does, then it calls the buy remote:

```lua
firesignal(game:GetService("ReplicatedStorage").Remotes.OpenShop.OnClientEvent, "Seeds")
game:GetService("ReplicatedStorage").Remotes.BuySeed:InvokeServer("Nebula Plum")
```

Before a buy pass and before a sell, the character moves near the shop object
with the same tween travel as the farm. The shop is the first workspace part or
model whose name matches `Travel.ShopKeywords`; the character stops
`Travel.ShopDistance` studs away. There is no teleport.

When the remote returns `false`, the seed row's Buy button is clicked in the
open panel. A seed that still fails gets one retry after `RetryDelay`, and the
pass goes on to the next picked seed.

Harvest sends one input at a time, and the next input only goes out when the
first one shows no change after `HarvestTimeout` (0.25 s by default). The order
is: a real mouse click on the fruit (camera aimed at it), an `E` key press, the
prompt input hold, `fireproximityprompt`, then `fireclickdetector`. The method
that picks a fruit is remembered and tried first on the next fruit, so a normal
pick costs one input and one frame check.

What the game does after a pick is not the same in every build. A pick counts as
done on the first of these signals:

- the fruit is deleted
- the fruit leaves the plant's `Fruits` folder
- the game sets `Picked`, `Harvested`, `Collected` or `IsPicked` on it
- the fruit was ripe and is no longer ripe (its `RipeAt` moved into the future)
- any attribute on the fruit changes or appears

Sell tries a GUI button whose name or text contains "sell", then a sell
`ProximityPrompt` in the workspace.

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
