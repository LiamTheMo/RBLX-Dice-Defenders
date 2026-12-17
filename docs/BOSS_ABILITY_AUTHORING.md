# Boss ability authoring

Where things live (all pure data, edited without touching rules code unless you need a NEW op):

| File | What |
|---|---|
| `src/shared/BossAbilityLib.luau` | the library: ability id -> telegraph, ops, optional breakable object, Fx key, VFX marker keys |
| `src/shared/BossKits.luau` | `Kits`: named kits (phases of ability ids, interval, overrides); `Assign[world][variant]` = which kit a boss runs |
| `src/shared/Worlds.luau` | boss LOOKS (model, name, colour); `Ability` = the rolled variant id |
| `src/server/Rules/BossAbilities.luau` | scheduler (phase pick, windup / cast / resume timing); no data |
| `src/server/Rules/BossPrims.luau` | the new ops and the object runtime; legacy ops are in `Match.luau` (`LEGACY`) |
| `src/client/Controllers/Effects/BossFx.luau`, `BossObjectFx.luau` | client VFX hooks (placeholder `Generic`) |

## Change a boss's abilities (data only)
1. Open `BossKits.luau`, find the kit (`Kits.Kits.RiftWarden`) or the world's assignment in `Kits.Assign`.
2. Edit `Phases`: `{ From = 0.34, Abilities = { "PortalSummon", "KnightMuster" }, Interval = 11 }`. `From` is the share of the boss's life used (0 full HP, 0.34 below 66% HP, 0.67 below 33%); in a Duel it is the clock over `DuelSpan` seconds instead. Abilities cast in list order, then repeat. Phase 1 must start at `From = 0`.
3. To give a boss another kit: change its line in `Kits.Assign` (`[3] = { GoblinKing = "OrcWarlord" }` makes World 3's first boss use the orc kit). To pair another LOOK with a kit, change the look's `Ability` in `Worlds.luau` (it must be a variant id of `Bosses.ByWorld[world]` and have an `Assign` line).
4. Retune without editing the library: `Overrides = { FrostSeal = { Object = { Hits = 6 }, Ops = { [1] = { Dice = 3 } } } }` (deep merge over the library entry; numbered tables are merged by index).
5. Run `python tests/luau/run.py` (`bossabilitylib.spec` validates every id, op, object, mark, phase and assignment).

## Add an ability
In `BossAbilityLib.luau` call `A(id, theme, displayName, def)`:
```lua
A("SoulDrain", "Curse", "Soul Drain", {
	Hits = "Board", Color = "#8C1F2B", CastAt = 1.2, ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 8, Pick = "Top", Seal = true }, { Op = "Heal", Pct = 0.1, Radius = 12 } },
	Object = { Kind = "Talisman", Mode = "Persist", Anchor = "Cell", Hits = 3, Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "Sp", Amount = 10 } }, OnExpire = { { Op = "Haste", Mul = 1.3, Seconds = 4, Radius = 60 } } },
})
```
Then name it in a kit phase. Rules:
- `CastAt` = windup seconds before the effect (boss stops walking), `ClipSeconds` >= `CastAt` = whole hold. A `Cancel` object needs `CastAt >= 2` (validated) so a player can reach it.
- `Ops` run in order at the cast. The first op's result is what legacy hooks read; the others appear in `Info.Also`.
- `Seal = true` on a `Silence` / `Slow` tags its dice with the object so breaking the object frees them; a `Cell` anchor needs a sealing Silence / Slow or a `Mark`. `Regen`, `Ward Bind` and `Mark` also end when their Persist object is broken. Armoured summons: `Kinds = { "Brute" }`.
- `Persist` objects need `Seconds`; both modes take `OnBreak` (default: free the seal) and `OnExpire` op lists.
- Marks (`B.<id>.windup|cast|cancel|object|break|expire`) are generated; the client gets the current one in `Info.Mk` of the A record. Hang real VFX on them.
- Every library entry must be used by some kit (the spec enforces it) so dead data cannot pile up.

## Ops (parameters)
| Op | Params | Effect |
|---|---|---|
| Portal / Lock / Shuffle / Shield / Pillar / Dive | see the migrated entries | the six original abilities (Shuffle also `Mode = "Down"`: knock-down only: a die above 1 pip stops at 1, a die already at 1 pip is removed; Mark behaves the same, both via `BossPrims.LowerPips`, so a new pip-lowering op must call it) |
| Summon | `Kinds` (Grunt / Runner / Brute), `HpMul`, `Gap` | enemies walk out of the boss (summoned: never hold the wave open), capped by `Balance.MaxAlive` |
| Heal | `Pct`, `Radius` (route studs), `Self` | lane enemies near the boss, the boss included |
| Haste | `Mul` (max 1.5), `Seconds`, `Radius` | lane enemies except the boss move faster (`enemy.rush`) |
| ShieldAura | `Pct`, `Radius` | non-boss lane enemies get a shield of Pct of their max HP |
| Silence | `Dice`, `Seconds`, `Pick` ("Top" / "Random"), `Seal` | dice cannot fire; at most 6 boss-silenced dice per seat; Duel seconds x0.7 |
| Swap | `Pairs` | pairs of dice trade cells (boss-locked dice stay) |
| Regen | `Pct` (per second), `Seconds` | the boss heals while the cast's Persist object stands (break it to stop) |
| Ward | `Mul`, `Seconds`, `Radius`, `Self`, `Boss`, `Bind`, `Rush`, `Burst`, `Reflect` | lane enemies take Mul x damage (0 = airborne); Reflect silences dice per damage absorbed; see BOSS_ABILITIES_V2 3.7 |
| Consume | `Pct`, `Radius`, `Max` | the boss eats summoned ants, heals Pct max HP per ant |
| Slow | `Dice`, `Mul`, `Seconds`, `Pick`, `Seal` | dice attack slower (`die.bSlow`) |
| Mark | `Dice`, `Delay`, `Pips`, `Pick` | dice lose Pips after Delay unless the cast's object is broken (Cleanse) |
| Slash | `Line` ("Row" / "Col"), `Seconds` | silences one whole board row / column |
| Stun / BossHit / Sp / Cleanse | `Seconds` / `Pct` / `Amount` / none | rewards (boss stun, non-lethal HP bite, MP, free sealed dice) |

## Objects and a dead boss
`Object.KeepAfterBossDeath` (optional bool). Default: true for Persist objects unless the ability is boss-only (a `Regen` op or a `Ward` with `Self`); always false for Cancel (validated). Kept objects still expire / break / seal / summon after the boss died; `BossHit` and `Stun` become no-ops on a dead boss. Set it explicitly when the object only makes sense with the boss alive. Per-ability table and reasons: `docs/BOSS_ABILITIES_V2.md` section 2 ("When the boss dies"). Add the new ability to the table in `bossabilitylib.spec.luau` ("KeepAfterBossDeath: every object ability ...").

## Add a new op
1. Add the name to `Lib.OpNames` (`BossAbilityLib.luau`).
2. Implement `Ops.Name(env, state, boss, p, ctx)` in `BossPrims.luau` returning `target, info`. Use only `ctx.rng` for randomness (a pure function of run, boss number, cast number), `ctx.at` for the time, and `env` for Match internals. Boss ops must never deal life damage to a player, remove a die, drain MP, or touch the other seat in a Duel.
3. Add a case to `bossabilitylib.spec.luau`.

## Replication and client
- `A` records (the enemies batch): `windup` (`Info = { Lead, Clip, Mk, Phase, ObjectId? }`), `cast` (`Target`, `Info` with `Mk`, `Cancelled`, `ObjectId`, `Also`), `state` (legacy portal / pillar / shield counters) and `object` (`Info = { Op = spawn|hit|break|expire, ObjectId, Kind, Hits, MaxHits, Anchor, Dist / Cell / Socket, Seat, Arena, ExpireAt, Mk }`).
- The State snapshot has `BossObjects` (same view, `Op = "state"`) while objects stand, and `BossEffects` (marks, regeneration, wards, slowed dice) while any run; per-ability data for VFX: `docs/BOSS_VFX_BRIEF_W1.md`.
- New `Phase = "state"` records (`Info.Op` = `strike` / `clear` mark, `reflect`, `ward_end`) are ignored by EnemyView until a hook reads them.
- The client picks the hook set from the ability's `Fx` (a legacy boss key for the hand-made VFX, which only plays on its own boss, else `Generic`).
