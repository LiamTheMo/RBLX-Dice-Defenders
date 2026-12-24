# World replacement (code side)

Dice Kingdom and Frost Peaks are replaced by four anime-homage worlds. Names are originals. Code only: the owner models the art by hand later. Config: `src/shared/Worlds.luau`. Specs: `tests/luau/worlds.spec.luau` (plus the updated `stages`, `world2`, `play`, `net_guard` specs).

## Worlds

| Id | Key | Name | Was | Layout (map and routes) | Gate |
|---|---|---|---|---|---|
| 1 | RiftDungeon | Rift Dungeon | Dice Kingdom | own | always open |
| 2 | MoonlitMountain | Infinite Rooms | Frost Peaks | own | all 6 stages of world 1 + `FeatureLocks.World2` |
| 3 | SpiralTown | Spiral Town | new | own map (`Maps.World3`) | all 6 stages of world 2 + `FeatureLocks.World3` |
| 4 | CursedSchool | Cursed School (EVENT) | new | own map (`Maps.World4`) | only `FeatureLocks.World4` (`Locked = true` by default = admins only; set `false` to open the event) |

Each world has a display name, short intro line, palette (primary, secondary, accent), icon key, 6 stages (unchanged: `Config/Stages`, clear waves 10/15/20/25/30/30 in World 1 and 30 in the others, each stage opens after the previous) and 5 materials. Worlds 2-4 use the old World 2 rules (`Balance.World2`: x10 HP, x2 XP and shard chances, Trait Crystals, no boss dice; gold and gems per world in `Balance.WorldPay`) via `Worlds.Hard`; worlds 3-4 numbers are placeholders, nothing was tuned. The Icicle weapon drop and the Frost boss FX still belong to the hard worlds / layout world 2 (Frost-named internals were left alone).

Materials (ids unchanged for worlds 1-2, so held counts survive; only the names changed): world 1 `DkMat1-5` Rift Shard, Gate Fragment, Rank Core, Shadow Essence, Sovereign Crest; world 2 `FpMat1-5` Lantern Ash, Bamboo Talisman, Moon Fang, Wisteria Bloom, Crescent Core; world 3 new `W3Mat1-5` Lucky Charm, Jar Slime, Ghost Orb, Alien Cell, Psychic Core; world 4 new `W4Mat1-5` Curse Shard, Talisman Scrap, Cursed Knot, Barrier Seal, Void Crest. Stages still pay no materials (as before). Evolution still spends only worlds 1-2 (`Evolution.held`).

## Enemy variants

Roles are the existing kinds (Grunt normal, Runner fast, Brute elite, Boss); stats stay shared per role, a variant is only a look: id, role, display name, `Model` (EnemyModels template name), `Scale`, `Color`, optional `Tint`, and for bosses `Ability` (the existing boss variant whose abilities, HUD portrait and walk it keeps). Per world: 3 Grunt, 2 Runner, 2 Brute, 3 Boss (ids `W<world>N1-3`, `F1-2`, `E1-2`, `B1-3`, from `docs/_archive/ENEMY_ROSTER.md`; three names were made less on-the-nose: Drumbeat Fiend, Four-Hand Sovereign, Hollow Cocoon Colossus, First-Rank Brute).

Server (`Match`): every spawn slot takes `Worlds.Look(world, kind, bossVariant, runId, slot)`, a pure hash of the run id and a per-run slot counter (`state.lookSeq`), so the match rng and `Match.Step` determinism are untouched. All lanes of one slot share it (Co-op, and Duel: both lanes get the same sequence, the Duel boss one look). A boss takes the look mapped to the boss variant `Bosses.Roll` chose (random among the world's 3, never the same twice in a row, as before). The look goes out as `Look` in every `S` spawn record (wave spawns, Duel bosses, Goblin King portal summons, admin spawns); `Variant` still carries the boss ability variant. Worlds 3 and 4 reuse the boss abilities of worlds 1 and 2 (`Bosses.ByWorld`), no new ability code.

Client (`EnemyView`, `EnemyRig`): name, bar colour and scale come from the look. The model is `EnemyModels.<Model>` if that template exists and has a `Height` attribute, else the model the kind used before (the old Frost rigs in layout world 2), so nothing breaks while art is missing. A new model borrows the old kind's walk clip and joint names until it gets its own.

## Profile migration needs (owned by the profile agent; not done here)

World ids are kept, so no old data is orphaned and nothing breaks if no migration is written. Needed or advisable:
1. `Rules/ProfileSchema.cleanStages` loops `for world = 1, 2`: change it to `1, Worlds.Count` (or `Stages` count), or the flags `W3S*` and `W4S*` are dropped on every load and worlds 3-4 can never progress. Required before world 3 is open to players.
2. `BestWave2` stays Infinite Rooms's (Frost Peaks'). Worlds 3-4 record no best wave. World 3 has its own Wave board (`Rules/Leaderboard.WaveBoards`); world 4 posts to none.
3. Old world 1 (Dice Kingdom) and old world 2 (Frost Peaks) saved flags `W1S*`, `W2S*`, `BestWave`, `BestWave2`, milestone ids `P*`/`F*` and material counts map 1:1 onto the new worlds 1 and 2, so a version bump is not required for them. If the owner prefers a clean slate, that is the one place to reset them, together with `Balance.RevampRefund` (below).
4. `Net/Remotes.luau` comment for `SetWorld` still says "world 1|2" (server validation is already 1-4 in `RemoteGuard`).

Compensation story: `Balance.RevampRefund` (`docs/REVAMP_REFUND.md`) is untouched; it pays Gems and Gold for the dice a player owned at the revamp and does not depend on worlds. Materials and stage progress are kept, not refunded.

## Art keys that are TODO

- EnemyModels templates for all 40 variants (`Worlds.Info[w].Variants[*].Model`, e.g. `RiftScarab`, `GateWraith`, ... `HollowCocoonColossus`), with a `Height` attribute each. Boss portrait sprites and boss HUD names are still the old boss variants' (Goblin King etc.): `Hud` reads `Bosses.Info[variant]`, not the look.
- World icons / Play banners: `Worlds.Info[w].Icon` and `View.BANNER` reuse `BannerDice`, `BannerFrost`, `BannerMagma`, `BannerShadow` (and the `World*` card sprites in `PlayLogic`) as placeholders.
- Maps: Spiral Town has its own map (`Maps.World3`, built by `Assets/Models/Worlds/_v2/W3_SpiralTown/build`). Cursed School has its own too (`Maps.World4`, built by `Assets/Models/Worlds/_v2/W4_CursedSchool/map`); its paths follow Spiral Town's lines.
- Per-world palette is data only (no lighting or UI use yet).
- Display names `Snow Slime`, `Frost Bandit`, `Glacier Guard` (`Display.Enemies`) remain only as the fallback look.

## Unverified

Nothing was run in Studio. The Luau specs (`python tests/luau/run.py`) cover config shape, determinism, Duel equality and server wiring; the client changes (EnemyView, EnemyRig, Play cards) and the Play world picker for worlds 3-4 are only checked by reading.
