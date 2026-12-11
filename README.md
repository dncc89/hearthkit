# Hearthkit

A personal quality-of-life addon for WoW Forever: camera glides, film grain, fading UI, available-quest and service markers on the minimap and world map, a leveling guide panel, and settings that sync between machines through account macros.

It uses the [QuestieDB](https://github.com/Questie/QuestieDB) data addon for quest markers; the installer sets that up too.

## Install or update

Close the game (or restart it afterwards), then paste one line into a terminal. Run the same line again to update.

macOS, Linux, Steam Deck (Desktop Mode, Konsole):

```sh
curl -fsSL https://raw.githubusercontent.com/dncc89/hearthkit/main/install.sh | sh
```

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/dncc89/hearthkit/main/install.ps1 | iex
```

The installer looks for the `_forever_` folder in the usual places (Battle.net's install path on Windows; Proton prefixes on a Steam Deck, including an SD card). If it can't find it, point it at your `World of Warcraft` folder:

```sh
curl -fsSL https://raw.githubusercontent.com/dncc89/hearthkit/main/install.sh | WOW_DIR="/path/to/World of Warcraft" sh
```

```powershell
$env:WOW_DIR = 'D:\Games\World of Warcraft'; irm https://raw.githubusercontent.com/dncc89/hearthkit/main/install.ps1 | iex
```

## Settings across machines

Settings > AddOns > Hearthkit (or `/hk`) > Sync: Save writes your changes to account macros, which Blizzard syncs; Load on the other machine applies them. When Spoken is installed, its profile goes along.

## Uninstall

Delete `Hearthkit` (and `QuestieDB`, if nothing else uses it) from `_forever_/Interface/AddOns`.

The hidden-quest list in `Hearthkit/Data/HiddenQuests.lua` is generated from [Questie](https://github.com/Questie/Questie).
