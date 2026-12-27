# Account levels and unlocks

Progress opens content. Levels and unlocks pay no Gold, Gems, crystals, shards, potions or dice (owner, 2026-12-27): the new content is the reward, plus a title at some moments.

## What opens when

The table is [`src/shared/UnlockDefs.luau`](../src/shared/UnlockDefs.luau).

| Content | Opens when | Title |
|---|---|---|
| Co-op | the first run is finished, won or lost | |
| Traits | the first Trait Crystal | |
| Evolution | the first Legendary or better | Gold Hand |
| Raids | level 5 | Apprentice (level 5) |
| Guidebook II | the Guidebook is finished | Graduate |
| Ranger, Challenges, Infinite | all six stages of Rift Dungeon are cleared (one screen for all three) | |
| (title only) | the first Mythic / the first Secret | Mythbound / Secret Keeper |

Only a part of the game gets the animation. One more world or raid opens without one (owner, 2026-12-27): World 2 and 3 when the world before is cleared, The Culling at level 10 (`Quiet` in the table; its card in the Play menu says so).

All of these are the owner's (2026-12-27), except The Culling at 10, which is Claude's pick. Story, 1v1 and the Cursed School event have no lock: a level lock on 1v1 once lost players.

Before the first run a player cannot start, search or invite for Co-op, but can still join a friend with a code or an invite (`Unlocks.MayParty`).

Ranger of a later world still needs that world's own six stages, and a Challenge needs the stages of the map it is on.

## How it works

- `Rules/Unlocks.Open(profile, id)` is the one question. The server asks it before a Ranger run, a raid (both players), a new Co-op party and a trait reroll; Challenges, worlds and Infinite check the cleared stages themselves; only Legendary dice and better have an evolution.
- `Meta.Locked` tells the menus what is still shut. A locked mode shows a padlock and its condition (`Need`); its page still opens, so players see what they are playing for.
- `profile.Milestones[id]` = the show was seen, and the unlock stays open from then on. `profile.LevelSeen` = the last level celebrated.
- **A save from before the locks** (no `LevelSeen`) keeps Traits if it ever finished a run, and both raids if it cleared World 1 stage 2, and gets no shows for old progress (`Unlocks.Keep`).
- The client marks a show as seen when it starts (`ClaimQuest` with `LEVELUP` or `UNLOCKS`). A player who leaves first sees it on the next join.
- `Lobby.celebrate` shows one thing at a time, in the lobby with nothing open: the level first, then what it unlocked. NEXT STAGE waits for them. The Daily menu and the Guidebook come after.
- The cell at the end of the XP bar shows the next thing a level opens.

## The two shows

`ShowKit` is the stage (timeline, shake, light, sparks, confetti), `LevelUpFx` and `UnlockFx` are the shows, `UnlockLooks` has the picture, colour and GO button of each unlock. A press jumps to the end, a second press closes; they close by themselves after about 5 seconds. Reduced Motion shows the end picture only. The level-up ends on a card with the next unlock (or title) and how far it is. One unlock gets a GO button to its menu (not Ranger: it is far too hard for a new player); several share one screen.

Pictures: `tools/ui/make_show_sprites.py` (Blender) and `tools/ui/cut_lock_shards.py` make `Assets/UI/shows/`, ids in `ShowSprites.luau`.

Sounds: `UiSounds.ShowBeat`. The sounds are regions of one bank in `AstraFeedback.luau`; the orders are in `Assets/SFX/astra/shows/`. The unlock sounds are version 2 (the first set was too bland); a second take that nothing uses is described in `v2/B/regions.txt`. The original level-up chime always stays.

To watch them: admin panel, TEST, "Watch an animation", "Unlocks and level-ups" (one button per unlock, two shared screens, three level-ups).

To add an unlock: a row in `UnlockDefs.List`, a look in `UnlockLooks.List`, and `Unlocks.Open` at the server's entry point.
