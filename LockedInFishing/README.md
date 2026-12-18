# Locked In Fishing — Tidal Automation Suite (v2.0)

A clean, modular rewrite of the PieHub Locked In Fishing script by Ahzencal (LyraTheGuy).

No Rayfield dependency. Custom LyraHub-style UI, one settings profile system,
low-lag update loops, and a real unload button that restores the game state.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/LyraTheGuy/XRoblox/refs/heads/main/LockedInFishing/bootstrap.lua"))()
```

`bootstrap.lua` fetches `main.lua`, which fetches `config.lua`, `gui.lua`, and
`core.lua` from the same folder. Edit `LockedInFishing/config.lua` and reload
to change any setting, theme color, fish list, or timing value.

## Files

```
LockedInFishing/
├─ bootstrap.lua   # entry point, passes BASE_URL to main.lua
├─ main.lua        # loads config -> gui -> core, shows a popup if a file fails
├─ config.lua      # every tunable value: themes, defaults, fish lists, timing
├─ gui.lua         # builds the window, widgets, pages, HUD and toasts
├─ core.lua        # game logic: fishing, visuals, zones, ESP, TP, profiles
└─ README.md
```

## Features

| Tab | What it does |
|---|---|
| **Dashboard** | Live phase, hooks, casts, uptime counters, quick actions, colour-coded log |
| **Fishing** | Auto Hook, Auto Reel (+ delay), Auto Cast (+ delay), Auto Twitch (+ delay), keybinds |
| **Visuals** | Fullbright, No Fog, No Shadows, Anti Blur, Clear Water, Max Zoom, Disable FightCam, reset |
| **Zones** | Zone Inspector HUD (zone fish pool with drop chances, fish density, live conditions) + 3D zone labels |
| **ESP & TP** | Dev Fish ESP remote, Special Fish Highlight, Fish Auto TP with lock duration and height sliders |
| **Movement** | Fly (+ key + speed), Airwalk (+ key, Page Up/Down), Speed Boost (+ key + speed), Noclip, Infinite Jump |
| **Teleport** | Waypoints (save / teleport / delete), Server Hop, Rejoin, JSON profiles with autoload, reset defaults |

## Key defaults

| Action | Key |
|---|---|
| Show / hide window | `K` |
| Fly | `F` |
| Airwalk | `T` |
| Speed boost | `RightShift` |
| Auto Twitch | `E` |
| Auto Cast | `R` |

All keybinds are rebindable from the Fishing and Movement tabs and are saved
inside each profile.

## Profiles

Profiles are stored as JSON in the executor workspace folder `LockedInFishing/`:

- `LockedInFishing/<name>.json` — settings, keybinds, waypoints, fish TP
- `LockedInFishing/profiles.json` — saved profile names
- `LockedInFishing/autoload.txt` — last profile used when Auto Load Config is on

## Themes

Set `config.ThemeName` in `config.lua` to `"Halloween"`, `"Sangaskara"`, or `"Clean"`.
All colours are in `config.Themes`.

## Unload

Press **Unload Script** in the sidebar or the **✕** button in the title bar.
If you run the loader again while the script is still active, it unloads the
old copy first, then starts clean.
Unload stops every loop, disconnects every connection, restores lighting,
water, camera, and FightCam values, removes ESP tags, zone cards, the airwalk
platform, and the fly body movers, turns off Dev ESP, and destroys the UI.
