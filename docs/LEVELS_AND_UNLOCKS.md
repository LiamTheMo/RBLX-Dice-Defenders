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
- `profile.Milestones[id]` = open for good, whatever its condition says. `profile.LevelSeen` = the last level celebrated.
- **A save from before the locks** (no `LevelSeen`) keeps Traits if it ever finished a run, and both raids if it cleared World 1 stage 2, and its old levels are not celebrated (`Unlocks.Keep`).
- An unlock plays no show (removed 2026-12-30, owner): the padlock is gone from its menu, that is all.
- The client marks a level as seen when it celebrates it (`ClaimQuest` with `LEVELUP`). A player who leaves first sees it on the next join.
- `Lobby.celebrate` waits until the lobby has nothing open: one line of text for a level, the big show only for a level that earns a title. NEXT STAGE does not wait for it. The Daily menu and the Guidebook come after.
- The cell at the end of the XP bar shows the next thing a level opens.

## The level-up show

`ShowKit` is the stage (timeline, shake, light, sparks, confetti), `LevelUpFx` the show, `UnlockLooks` has the picture and colour of each unlock (also for the XP bar's cell). A press jumps to the end, a second press closes; it closes by itself after about 5 seconds. Reduced Motion shows the end picture only. It ends on a card with the next unlock (or title) and how far it is.

Pictures: `tools/ui/make_show_sprites.py` (Blender) makes `Assets/UI/shows/`, ids in `ShowSprites.luau`.

Sounds: `UiSounds.ShowBeat`. The sounds are regions of one bank in `AstraFeedback.luau`; the orders are in `Assets/SFX/astra/shows/`. The original level-up chime always stays.

To watch it: admin panel, TEST, "Watch an animation", "Level-ups".

To add an unlock: a row in `UnlockDefs.List`, a look in `UnlockLooks.List`, and `Unlocks.Open` at the server's entry point.
