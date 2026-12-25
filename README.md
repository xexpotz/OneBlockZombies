# One Block Zombies

A Roblox game: break one block over and over, build out from it, and survive the curses at night.

**This is a work in progress. Please don't share or publish it.**

## What's here

| Folder / file | What it is |
|---|---|
| `OneBlockZombies.rbxl` | The whole game: map, lobby, models and scripts. Open it in Roblox Studio |
| `src/shared` | Settings and rules used everywhere. Prices, enemies and waves are in `Config.luau`, hero move numbers in `HeroKits.luau` |
| `src/server` | Server scripts: digging, mobs, saving, skins, the lobby, hero moves |
| `src/client` | What each player sees: screens, guns, effects |
| `assets` | Blocks, islands, curse models and hero models (Blender, FBX, textures) |
| `tools` | Scripts that built the art |
| `screenshots` | What the game looks like |

Copied from the live game on 25 December 2026 (version 174). Old backups inside the live game are left out of this copy.

## Heroes

Open **Characters** (H), pick one and press **Play**. Gojo has his own set of seven moves (Z X C T G Q B).

| Hero | Z | X | C | T (ultimate) |
|---|---|---|---|---|
| Sukuna | Quake Slam | Ember Ring | Rage | Eruption |
| Yuta | Sunfall | Mend | Aegis | Daybreak |
| Toji | Rush Strike | Iron Hook | Overdrive | Storm Break |
| Megumi | Ice Spikes | Frost Fog | Ice Wall | Deep Freeze |

Damage, range and cooldowns are in `src/shared/HeroKits.luau`. What the moves do is in `src/server/HeroPowers.luau` and `HeroPowersMore.luau`, and how they look is in `src/client/KitFX.luau` and `KitFXMore.luau`.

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
