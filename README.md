# Dice Defenders

Dice Defenders is a Roblox dice-merging lane defense written in Luau. Enemies walk a lane toward your exit. You summon dice onto a 5 x 3 board, merge them to raise their pips (attack rate), and survive waves before your three lives run out.

## Game modes

- **Solo:** one player, one lane, in one of the open worlds (Rift Dungeon, Infinite Rooms, Spiral Town; Cursed City is an event world, off by default). Each world has six Stages. Clearing all six opens the next world, that world's Infinite mode and its three Ranger levels.
- **Challenges:** Half-hourly, Daily and Weekly solo runs with a twist. They drop evolution materials.
- **Co-op:** two players share wave progress and lives. Each has their own board, deck and MP. Players team up by random search, a join code or a friend invite.
- **Duel (1v1, ranked):** each player has their own lane and lives, with a boss per lane after each wave. Players are matched by rank, or get a bot after 6 s, and earn Dice Rating (DR).
- **Raids:** long boss fights in stages, alone or in Co-op, that drop Raid Tokens and raid dice.

## How a match works

1. Your deck is five dice from your collection. You start with 100 MP; each summon costs 10 more than the last.
2. A summon puts a pip-1 die of a random deck type in a random empty cell. A die's attack rate is its base rate times its pips.
3. Merge two dice of the same type and pip to make one die with pip + 1. The new type is re-rolled from your deck. Pips cap at 7, and dice unlock stronger abilities at pips 3, 5 and 7.
4. Kills pay MP, which only buys summons.
5. Grunts and Runners that reach the exit cost 1 life, Brutes and Bosses cost 2.
6. Players can also swing a held weapon at enemies, and vote for 2x speed (3x with a game pass).

The full rules are in [docs/GDD.md](docs/GDD.md).

## Project layout

| Path | What it holds |
|---|---|
| `src/server/` | `Config/` balance numbers, `Rules/` pure game logic, `Services/` the Roblox code that connects them, `Infrastructure/` data store, MemoryStore, teleport and the guarded remotes |
| `src/shared/` | Code used by client and server: worlds, bosses, movesets, layout, titles, traits, `Net/Remotes` |
| `src/client/` | `Controllers/` for the HUD, menus, board and enemy views, effects and dice visuals |
| `tests/luau/` | Headless specs for the game logic |
| `tools/` | Asset generators and helpers: `sim` (balance simulations), `enemies` (Blender scripts), `audio`, `studio` |
| `docs/` | Design documents (below); `docs/_archive/` holds finished plans and old reports |
| `Assets/`, `build/` | Art sources and local place files. Gitignored: a fresh clone does not have them |

`default.project.json` is the Rojo project. `aftman.toml` and `selene.toml` pin the tools and the lint rules.

**The server decides everything that matters.** The client sends a choice (summon, merge from cell A to B, buy offer X) and never a result, a price, a target or a reward. New remotes go through `Net.Handle` with an argument spec in `Infrastructure/RemoteGuard` and a rate limit in `Balance.Remotes`.

## Checks

```powershell
python tests/luau/run.py
```

```powershell
selene src
```

The first needs the `luau` CLI on your PATH; it runs every spec, or only the ones whose file name starts with a word you add (`run.py quests settings`). `selene` and `stylua` are pinned in `aftman.toml`.

## Documentation

**Start here**
- [GDD](docs/GDD.md): what the game is and how it works today.
- [BALANCING](docs/BALANCING.md): rewards, levels, roll odds and prices. [WAVE_SCALING](docs/WAVE_SCALING.md): enemy HP and wave schedule.
- [FUTURE_UPDATES](docs/FUTURE_UPDATES.md), [GROWTH_PLAN](docs/GROWTH_PLAN.md): ideas and retention notes. [REVAMP_PLAN](docs/REVAMP_PLAN.md): the decisions behind the 2026-12 revamp.

**Systems**
- [WORLD_REPLACEMENT](docs/WORLD_REPLACEMENT.md) (worlds), [DICE_RATING](docs/DICE_RATING.md) (Duels), [QUESTS_V2](docs/QUESTS_V2.md), [STAGE_STARS](docs/STAGE_STARS.md) (stars, advice after a run, first week), [EVO_MATERIALS](docs/EVO_MATERIALS.md) (evolution, Challenges, Ranger), [TITLES](docs/TITLES.md), [PLAYER_NAMETAGS](docs/PLAYER_NAMETAGS.md), [LOBBY_FOLLOWERS](docs/LOBBY_FOLLOWERS.md), [ICONS_TODO](docs/ICONS_TODO.md) (icons still to draw), [DICE_STATS_POPUP](docs/DICE_STATS_POPUP.md), [FLASH_STEP](docs/FLASH_STEP.md)
- [REVAMP_REFUND](docs/REVAMP_REFUND.md), [REFUND_TRAIT_CRYSTALS](docs/REFUND_TRAIT_CRYSTALS.md), [ANALYTICS_PLAN](docs/ANALYTICS_PLAN.md)

**Dice**
- [DICE_CATALOG](docs/DICE_CATALOG.md): all 76 dice. [MOVESET_AUTHORING](docs/MOVESET_AUTHORING.md): how to write a moveset. [DICE_DECKS](docs/DICE_DECKS.md): deck ideas.
- Design records: [DICE_ROSTER_V3](docs/DICE_ROSTER_V3.md), [MOVESET_FRAMEWORK](docs/MOVESET_FRAMEWORK.md), [DICE_REBALANCE_PROPOSAL](docs/DICE_REBALANCE_PROPOSAL.md), movesets for [World 1](docs/DICE_MOVESETS_W1_NEW.md) ([extra](docs/DICE_MOVESETS_W1_EXTRA.md)), [2](docs/DICE_MOVESETS_W2_NEW.md), [3](docs/DICE_MOVESETS_W3_NEW.md), [4](docs/DICE_MOVESETS_W4_NEW.md)
- Per-area build notes with no link here sit next to these files (`BOSS_VFX_*`, `DICE_VFX_W1_*_TEXTURES`, `ENEMY_REFERENCE_SOURCES_*`).
- Models and visuals: [ART_PIPELINE](docs/ART_PIPELINE.md), [DICE_PIPELINE](docs/DICE_PIPELINE.md), [DICE_VFX_KIT](docs/DICE_VFX_KIT.md) (clip baker), [DICE_PROPS](docs/DICE_PROPS.md) (every die's effects), [DICE_BODY_ANIM](docs/DICE_BODY_ANIM.md), [DICE_IDLE_PERSISTENT](docs/DICE_IDLE_PERSISTENT.md), [DICE_ORNAMENTS](docs/DICE_ORNAMENTS.md), [DICE_CHARMS](docs/DICE_CHARMS.md), [DICE_PIP_VISUALS](docs/DICE_PIP_VISUALS.md), [DICE_OVERHAUL_WIRING](docs/DICE_OVERHAUL_WIRING.md), [MODEL_BUDGET_AUDIT](docs/MODEL_BUDGET_AUDIT.md), [VFX_KIT_ATLAS](docs/VFX_KIT_ATLAS.md)

**Enemies and bosses**
- [BOSS_ABILITIES_V2](docs/BOSS_ABILITIES_V2.md), [BOSS_ABILITY_AUTHORING](docs/BOSS_ABILITY_AUTHORING.md), [WORLD2_BOSS_REWORK](docs/WORLD2_BOSS_REWORK.md), [GAME_FEEL_BOSS_PLAYBOOK](docs/GAME_FEEL_BOSS_PLAYBOOK.md)
- [BOSS_CLIPS](docs/BOSS_CLIPS.md), [BOSS_VFX](docs/BOSS_VFX.md), [BOSS_VFX_BRIEF_W1](docs/BOSS_VFX_BRIEF_W1.md)
- [ENEMY_HAND_MODELLING](docs/ENEMY_HAND_MODELLING.md), [ENEMY_PIPELINE](docs/ENEMY_PIPELINE.md), [ENEMY_W1_CHECK](docs/ENEMY_W1_CHECK.md)

**Audio**
- [GAME_AUDIO_DESIGN](docs/GAME_AUDIO_DESIGN.md), [COMBAT_AUDIO](docs/COMBAT_AUDIO.md), [COMBAT_SOUND_DESIGN](docs/COMBAT_SOUND_DESIGN.md), [BOSS_SFX_TIMING](docs/BOSS_SFX_TIMING.md)
- Still to do: [CUTSCENE_SOUNDS_TODO](docs/CUTSCENE_SOUNDS_TODO.md), [W3_BOSS_SOUNDS_TODO](docs/W3_BOSS_SOUNDS_TODO.md)
