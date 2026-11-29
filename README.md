# Ski-E-O Heater Snow Melt

A mod for **Ski-E-O! Ski Resort Tycoon** (Steam) that makes propane heaters, fire pits and other warmth sources melt the snow inside their warmth circle, the way a heated path does. Snow melts fully near the source and softens toward the edge of the circle.

**[Download the latest release](../../releases/latest)**

## Features

- Propane heaters melt their whole warmth circle (15 m)
- Fire pits melt half of theirs (their warmth circle is a larger 20 m)
- Works on existing and newly placed sources; moving or removing one updates within about 2 seconds
- Sources the game switches off are skipped
- Live on/off toggle in the in-game Mods menu
- Nothing is written to your save file

## Requirements

The same Lua mod setup other Ski-E-O mods use: **UE4SS 4.x with the Ski-E-O Mods menu**, which Z's Mod Manager installs. If mods such as Decoration Anarchy work for you, this one will too.

Built and tested on game build **CL8239**.

## Install

1. Download `HeaterSnowMelt-2.1.0.zip` from the [Releases](../../releases) page.
2. Extract it into `...\steamapps\common\skieogame\mods\` so you end up with `...\mods\HeaterSnowMelt\mod.ini`.
3. Restart the game.

To uninstall, turn it off in the Mods menu or delete the `HeaterSnowMelt` folder.

## Tuning

Open `HeaterSnowMelt\Scripts\main.lua` in a text editor. The settings are at the top:

| Setting | Default | What it does |
|---|---|---|
| `STRENGTH` | `1.5` | Melt speed at the centre (1.0 already melts quickly) |
| `HEATER_RADIUS_FRACTION` | `1.0` | Heater melt circle as a fraction of its warmth circle |
| `FIREPIT_RADIUS_FRACTION` | `0.5` | Fire pit melt circle as a fraction of its warmth circle |
| `OTHER_RADIUS_FRACTION` | `1.0` | Any other warmth source |
| `ONLY_WHEN_ACTIVE` | `true` | Skip sources the game has switched off |
| `INCLUDE_FIRE_PITS` | `true` | Include fire pits and other warmth sources, not just heaters |
| `RINGS` | 5 rings | Edge softness profile (radius fraction, heat fraction) |

Restart the game after changing a setting.

## How it works

The game's snow simulation melts snow wherever its heat map (`SnowHeatSubsystem.SnowHeatRT`, a 512×512 texture spanning the whole landscape) holds heat. In this game build, heaters and fire pits carry melt settings (`AoEEffectComponent.SnowMeltRadius` / `SnowMeltCmPerSec`), but nothing ever writes them into that heat map, so they don't melt anything. Heated paths melt snow through a separate system.

This mod draws a heat disc for each warmth source directly into the heat map using Unreal's canvas drawing (`KismetRenderingLibrary.BeginDrawCanvasToRenderTarget` + `Canvas.K2_DrawPolygon`). Map coordinates are `u = (X - landscapeMinX) / landscapeSize` and `v = (Y - landscapeMinY) / landscapeSize`, taken from the landscape's bounds. The game never clears the heat map itself, so the mod redraws only when sources change, plus a light periodic refresh.

The heat map is coarse (about 5.5 m per pixel), so melted areas are roundish with soft edges rather than crisp circles.

## Known limitations

- A game update could change the snow system; if melting stops after an update, the mod needs a refresh.
- If a future game version starts writing heat into the same map, this mod's redraw would overwrite it.

## License

[MIT](LICENSE)
