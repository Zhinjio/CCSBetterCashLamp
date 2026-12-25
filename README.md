# Better Cash Lamp

A UE4SS Lua mod for Cash Cleaner Simulator. The Cash Lamp is a nice desk-sized lamp, but its light
only reaches 1 m. This mod turns every Cash Lamp into a usable work light: brighter, longer reach,
any color, optional shadows. The lamp's own on/off button keeps working.

## Requirements

- UE4SS (tested with v3.0.1).
- Optional: CashPhoneFramework, to change the settings live from the in-game phone.

## Install

Install `BetterCashLamp-test.zip` with Vortex, or unzip it into the game folder so that
`CashCleanerSimulator/Binaries/Win64/ue4ss/Mods/BetterCashLamp` exists.

## Settings

Edit `Mods/BetterCashLamp/Scripts/config.lua` and restart, or use the phone's Mods app
(CashPhoneFramework), where changes apply at once to every Cash Lamp.

| Setting | Default | Vanilla | What it does |
|---|---|---|---|
| `brightness` | 40 | 1 | Multiple of the vanilla light 3 m away (0.1 to 200). |
| `evenFalloff` | true | false | On: the light spreads evenly, so it reaches far without blinding you up close. Off: natural falloff. |
| `falloffCurve` | 4 | | Shape of the even falloff (1 to 16). Lower keeps the light strong further out. |
| `glow` | 0.5 | 1 | How brightly the floating cash glows (0.05 to 4). Does not change the light it gives. |
| `reach` | 1500 | 100 | How far the light reaches, in cm (50 to 5000). It is a hard cutoff. |
| `useCustomColor` | true | | Off keeps the vanilla pale green. |
| `colorR`, `colorG`, `colorB` | 255, 220, 180 | 188, 255, 194 | Light color, 0-255 like a color picker. |
| `shadows` | false | false | On: walls and objects block the light (costs frames). Off: light passes through walls. |
| `sourceRadius` | 10 | 7.5 | Size of the glowing source in cm; bigger gives softer shadow edges. |
| `sourceLength` | 20 | 10 | Length of the glowing source in cm; longer spreads out the bright glints. |
| `reflections` | 1 | 1 | How strongly shiny surfaces near the lamp glint (0 to 1). Lower can tame glare and lens flare. |
| `verbose` | true | | Extra lines in UE4SS.log. |

## How it works

The Cash Lamp has one point light. Its own setup sets a "Light Intensity" value that its on/off fades
use; the mod changes that value and the cash's glow level, so the fades keep working, and sets falloff,
reach, color, shadows, source size and reflections on the light itself. It applies when a lamp appears in the world, when it is switched
on, and when phone settings change. Settings live only in the running game, so removing the mod
returns lamps to vanilla.

## Compatibility

- Lamp Control: compatible. It does not change the Cash Lamp.
- Any other mod that changes the Cash Lamp's light: the last one to apply wins.

## Build

`python -I Tools/BuildZip.py` writes `Dist/BetterCashLamp-test.zip`. Design notes: `Docs/Design.md`.
