# One Block Zombies

A Roblox game: break one block over and over, build out from it, and survive the curses at night.

**This is a private work in progress. Please don't share or publish it.**

## What's here

| Folder / file | What it is |
|---|---|
| `OneBlockZombies.rbxl` | The whole game: map, lobby, models and scripts. Open it in Roblox Studio |
| `src/shared` | Settings and rules used everywhere. Prices, enemies and waves are in `Config.luau` |
| `src/server` | Server scripts: digging, mobs, saving, skins, the lobby |
| `src/client` | What each player sees: screens, guns, effects |
| `assets` | Blocks, islands and curse models (Blender, FBX, textures) |
| `tools` | Scripts that built the art |
| `screenshots` | What the game looks like |

Copied from the live game on 24 December 2026.

## How to open it

1. Download the repo (green **Code** button, then **Download ZIP**), or clone it.
2. Open `OneBlockZombies.rbxl` in Roblox Studio.
3. Press **Play**.

This is your own copy. Changes in it do **not** go into the real game.

## Working on the real game

- To edit the same live game together, ask to be added to **Team Create** in Roblox Studio.
- Changing files here does not change the Roblox game, and changing the Roblox game does not update this repo.
- `src` is set up for [Rojo](https://rojo.space). **Don't connect Rojo to the live game** unless this repo is fully up to date, or it will overwrite newer scripts with older ones.
- Gun skins, the map and the models only exist inside the `.rbxl` file, not in `src`.
- `OneBlockZombies.rbxl` can't be merged by Git, so only one person should update it at a time.
