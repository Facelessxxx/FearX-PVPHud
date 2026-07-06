<div align="center">

# FearX HUD V2

**A clean, zero-dependency HUD for FiveM — built for every framework and every gang system.**

![Frameworks](https://img.shields.io/badge/frameworks-ESX%20%7C%20QBCore%20%7C%20Qbox%20%7C%20Standalone-blue?style=flat-square)
![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen?style=flat-square)
![Lua](https://img.shields.io/badge/lua-5.4-2C2D72?style=flat-square&logo=lua)
![Discord](https://img.shields.io/badge/discord-FEARXSCRIPTS-5865F2?style=flat-square&logo=discord&logoColor=white)

</div>

---

## Preview

<img width="1919" height="1079" alt="image" src="https://github.com/user-attachments/assets/c4b33ed7-915d-49a4-955d-4e84f1a92894" />


---

## Features

- **Zero dependencies** — no ox_lib, no oxmysql, no CDN assets. Drop it in and start it.
- **Every framework** — auto-detects ESX Legacy, QBCore, Qbox, or runs standalone. No config needed.
- **Every gang system** — shows the player's gang from any of 9 supported gang resources, with exports to hook anything else.
- **Live updates** — money, bank, job, gang, hunger and thirst react to framework events the moment they change. No relog, no waiting.
- **Status rings** — health, armor, voice and mic activity, hunger, thirst. Hunger and thirst hide automatically when full.
- **Info panel** — cash, bank, job and gang with a configurable accent and logo (top-left / top-center / top-right).
- **Segmented speedometer** — MPH or KM/H, configurable max and segment count, hidden on foot by default.
- **Ammo counter** — clip and reserve, only while armed.
- **Performance-first** — event-driven with change-only NUI pushes; dynamic sleeps on foot vs. in vehicle. Hidden automatically in the pause menu.
- **Bundled font** — Montserrat ships in the resource; nothing is fetched from the internet.

## Supported gang systems

With `Config.Gang.system = 'auto'` the HUD checks these in order and uses the first one that knows the player:

| System | Resource |
|---|---|
| FearX Turfs & Gang Creator | `FearX-Turfs` |
| Wasabi Gangs | `wasabi_gangs` |
| okok Gangs | `okokGangs` |
| rcore Gangs | `rcore_gangs` |
| Zyke Gang System | `zyke_gangsystem` |
| Lation Gangs | `lation_gangs` |
| Gangs | `gangs` |
| FearX Bridge | `fearx_bridge` |
| QBCore / Qbox built-in gangs | `qb-core` / `qbx_core` |

Every lookup is guarded — a gang resource that is missing, stopped, or errors can never break the HUD.

Running something else? Use the exports below to feed the HUD from any system.

## Installation

1. Drop `FearX-HudV2` into your `resources` folder.
2. Add it to your `server.cfg` **after** your framework and gang resources:

```cfg
ensure FearX-HudV2
```

3. Adjust `config.lua` to taste. That's it — no database, no dependencies.

## Configuration

All options live in `config.lua`. The important ones:

| Option | Default | Description |
|---|---|---|
| `Config.Scale` | `0.55` | Global HUD scale |
| `Config.Accent` | `'#9e9e9e'` | Accent color for the info panel |
| `Config.NoGangText` | `'NO GANG'` | Text shown when the player has no gang |
| `Config.Gang.system` | `'auto'` | `'auto'`, `'turfs'`, `'wasabi'`, `'okok'`, `'rcore'`, `'zyke'`, `'lation'`, `'gangs'`, `'bridge'`, `'native'`, or `'none'` |
| `Config.Gang.showGrade` | `true` | Append the grade name to the gang label when available |
| `Config.Gang.refreshInterval` | `10000` | Fallback re-check interval (ms) for gang systems that fire no events |
| `Config.Status.order` | — | Which status rings show, and in what order |
| `Config.Status.hideWhenFull` | hunger, thirst | Rings that disappear at 100% |
| `Config.Logo` | — | Server logo: image path, `top-left` / `top-center` / `top-right`, size |
| `Config.Discord` | — | The Discord line shown at the bottom right |
| `Config.Speed` | mph, 200, 20 | Speed unit, gauge max, segment count, show on foot |
| `Config.Intervals` | 400 / 150 | Client tick rate (ms) on foot / in vehicle |

## Gang integration API

For gang systems the HUD doesn't know about, or for custom logic:

```lua
-- force a re-check of a player's gang (e.g. after your join/leave logic)
exports['FearX-HudV2']:RefreshGang(source)

-- override the displayed gang label entirely; pass nil to clear the override
exports['FearX-HudV2']:SetPlayerGang(source, 'Ballas - Shot Caller')
exports['FearX-HudV2']:SetPlayerGang(source, nil)

-- read the label the HUD is currently showing for a player
local label = exports['FearX-HudV2']:GetGangLabel(source)
```

Clients may also request a refresh (rate-limited server-side):

```lua
TriggerServerEvent('FearX-HudV2:server:refresh')
```

## Framework notes

- **ESX Legacy** — money, bank and job come from ESX events; hunger/thirst from `esx_status`. Gangs come from your gang resource (ESX has no native gangs).
- **QBCore / Qbox** — money, job, gang, hunger and thirst are fully event-driven, including `hud:client:UpdateNeeds`.
- **Standalone** — status rings, speedometer and ammo work out of the box; gang display works with any supported gang resource.

## Support

Questions, bugs, suggestions — **discord.gg/FEARXSCRIPTS**

---

<div align="center">

© FearX Scripts. All rights reserved.

</div>
