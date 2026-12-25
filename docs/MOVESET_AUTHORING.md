# Moveset authoring guide

For authors writing the pip rows of a die. [MOVESET_FRAMEWORK.md](MOVESET_FRAMEWORK.md) covers the design and per-die drafts. [DICE_DECKS.md](DICE_DECKS.md) covers matching pairs, deck strategy and Studio simulation results.

## 1. What a die gets at each pip (tower-defense upgrade tiers)

| Pips | Tier | What it is |
|---|---|---|
| 1-2 | Base | The die's own attack (`Config/Dice.luau`: kind, damage, speed). Its description is the base row and must show the numbers. |
| 3-4 | `pip3` | One or more NEW ABILITIES: a distinct new move or proc, not a stat bump. |
| 5-6 | `pip5` | A NEW PASSIVE (a `Passive` row) or a second ability, plus an upgrade of what the die already does. |
| 7 | `pip7` | The CAPSTONE (`capstone` block): every earlier number scaled by a multiplier, plus one signature move (a Tap ultimate, or an automatic one). |
| Evo | `evo1`, `evo2` | Legendary, Mythic and Secret only (`evo = 1 | 2` moves or effects). Evo 2 only for Mythic and Secret (`PipTiers.SecondEvo`). |

The table is the default, not a rule. A `Tap` row may sit at any pip (1, 3, 5 or 7); such a die has `capstone.moves = {}` and its Tap is its signature. Effects used by only a few dice: `per = "Sewn" | "Same" | "Empty" | "Types"` (a passive that counts something, up to `max`), `Eat` (removes one of your dice for a key), `Remold` (turns a lonely die into a match), `Spawn` with `own = true` (a copy of itself), `sprout` (Growth's timer) and `sews` (Patchwork).

Rows stack: a die at pip 7 runs every row up to pip 7. A move's damage never triggers another move (no procs from procs).

## 2. Files (one file per rarity: authors never edit the same file)

| What | Path |
|---|---|
| Your die's moves and numbers | `src/shared/Movesets/<Rarity>.luau` (Common C01-C20, Rare R01-R16, Epic E01-E12, Legendary L01-L08, Mythic M01-M06, Secret S01-S04). One entry per die id. **Edit only your own die's entry.** |
| Tags, Duel budget, shared constants | `src/shared/Movesets/init.luau` (the loader: do not edit for one die) |
| Pip text | **Generated** from your entry by `src/shared/PipText.luau`. Nothing to write. Only the base row lives in `src/shared/PipAbilities/<Rarity>.luau` (it is the die's `Config/Dice.luau` description; a spec keeps them equal). |
| The engine | `src/server/Rules/Moveset.luau`, `MovesetFx.luau` (new effects), `MovesetDuel.luau` |
| Specs | `tests/luau/moveset*.spec.luau` (engine), `tests/luau/piptext.spec.luau` (text) |

Why `Shared`, not `Server/Config`: the client draws the pip rows, so the text generator has to read the same data the server runs. `Server/Config/Movesets.luau` re-exports the module, so server code and specs still `require` that path.

A die with no entry is on the PLACEHOLDER (`Shared/PipTiers`: +6% / +8%, +4% speed / +10%, +6% speed per tier, every die the same). The moment you add an entry the placeholder stops for that die. The spec `piptext.spec.luau` prints the list of dice still on placeholder rows ("progress"). An entry for a Legendary, Mythic or Secret die with no Evo data keeps the placeholder Evo bonus until you add Evo moves or effects.

## 3. Entry schema

Use `on = "Merged"` with `pvePair = true` for a reward that fires once when both consumed dice match in Solo or Co-op. The pip threshold applies to the consumed dice. Ordinary `Merged` rows continue to run independently for each consumed die.

For a matching pair, `copyNeighbour = true` chooses the result type before normal merge bookkeeping. A `Spawn` effect with `copyResult = true` creates a fresh pip-1 die of the result type without running summon hooks. A `PipUp` marker includes the upgraded cells in `Cl` and the recipient seat in `ClSeat`. See `tests/luau/pair_moves.spec.luau` for the board and lane edge cases.

```lua
Rare.luau:  return { R01 = { meters = {...}, moves = { move, move, ... }, capstone = {...} } }
```

| Field | Meaning |
|---|---|
| `meters = { key = { max = n } }` | Charge meters kept on the seat (survive merges). Needed by `Charge` effects and `need` / `spend`. |
| `moves` | List of moves, run in list order. |
| `capstone.scale` | Multipliers applied to every pip < 7 number once the die is at pip 7: `dmg buff dur count radius pct share frac cd` (1.5 = +50%; `cd` 0.75 = 25% shorter). |
| `capstone.moves` | The signature move(s), pip 7 is implied. At most two: one signature effect and its Tap. |
| `text` | Not used here. Hand-written rows (legacy, no numbers) live in `PipAbilities/<Rarity>.luau` with `legacy = true`. Do not add new ones. |

### A move

`{ id, pip, on, ...trigger fields, ...filters, effects }`, or `{ id, pip, on = "Passive", ... }`.

| Field | Values |
|---|---|
| `id` | Unique within the die (`"arc"`). The client marker is `"<DieId>.<id>"` (`"R01.arc"`). |
| `pip` | 3, 5 or 7 (1 is allowed, used for specs). Evo moves are `pip = 7, evo = 1 | 2`. |
| `on` (trigger) | `Hit` every shot - `Crit` - `Kill` this die's killing blow - `Nth` + `every` (per shot) - `Atk` + `every` (per attack) - `Cd` + `every` seconds - `Lane` + `at` (0-1 of the path, once per enemy) - `Tap` (a cast) - `Wave` - `Clear` - `Spawn` (+ `kinds = {Boss=true}` is "boss spawn") - `Leak` - `KillA` any kill on the lane - `Summon` - `MergeA` any merge - `PU` Power Up bought - **`Merged`** this die is merged into / consumed (acts on the result die) - **`Ally`** + `of` (the Co-op teammate did Summon, MergeA, KillA, PU or Cast) - **`Opp`** + `of` (the Duel opponent did it) - **`Passive`** (a permanent stat row, see below). Event triggers with `every` and `phase` count per event. |
| Filters | `kinds = {Grunt=true}` target kind - `shot = n` - `armed = "Wave"` once per wave - `spend = {key, n}` - `cooldown` (seconds or a cd tag) - `after = {id, within, consume}` - `window = "arise"` - **`chance = 0.25`** seeded random gate - **`streak = 3`** the 3rd hit in a row on one enemy - **`when = {Row=true}`** (or `Col`, `Board`, `Types = n`, `Alone`) a standing condition; on a triggered move it may also read the TARGET: `Slowed`, `Burning`, `Poisoned`, `Weakened` (a Weak runs), `Held` (frozen / stunned) `= true`, `Marked = n` (R06 hex stacks). A `Cd` move runs the same gates as any trigger (`when`, `chance`, `cooldown`, `armed`, `after`, `spend`; `kinds` and `streak` need a target and are ignored), and a `Tap` honours board conditions in `when` (refused with `NotReady` when unmet). |
| Tap only | `need = {key, n}`, `auto = {enemies, boss, full}` (Auto Ultimate), **`pick = "Enemy" | "Cell" | "Cells" | "Row"`** the cast needs a target. The client sends no choice today: the server picks one (the front enemy, or a cell from its own board) for both a manual tap and Auto Ultimate (`Moveset.TryCast`). |
| `effects` | A list run in order. `to` = `"target"` (default) - `"victims"` (what the last effect hit) - `"all"` - `"front"` - `"strong"` - `"weak"` - `"pick"`. An effect with `evo = 1 | 2` runs only at that evolution stage or higher. |
| `txt` | Optional text template (section 5). Normally leave it out. |

### Effects (every number may be a tag name or a plain number)

Damage: `Dmg {shape, count, per="pip", mul, radius, perKey, perMul, over, self}` shapes `Front Strong Weak Rand All Zone Crosser Target` and the new **`Chain`** (hops from the target to the nearest others), **`Behind`** (the enemies behind; `over = 0.5` hits them for that share of the overkill), **`Pick`** (the chosen enemy), **`Linked`** (the enemies linked to the target) - `Repeat {mul}` - `Pierce {count, mul}` - `PctCur`, `PctMax {shape, pct, bossMul}` - **`Exec {pct, bossPct}`** non-bosses under `pct` of max hp die, a boss loses `bossPct` of its max hp - `Gather` - `ShadowHit`.
Over time: `Bleed`, **`Burn`**, **`Poison`** `{dps, secs, stacks}` (Burn and Poison show their own status icon) - **`Zone {at = "Target" | "Front" | "Pick", radius, secs, dps, slow}`** a ground strip that stays on the lane, ticks every 0.5 s (damage and slow on every enemy inside), at most 6 per seat.
Enemy control: `Slow`, `Stun` (non-boss), `Weak {amount, secs, bossMul}` (takes more from every die, strongest wins; a boss takes `amount x bossMul`, default 1). An effect's `to` may also be `crosser` (a Lane move's enemy) and it may carry `weakened = true` (keep only enemies under a Weak), **`Freeze {secs, bossSlow}`** (non-boss held; a boss is slowed by `bossSlow`), **`Root {secs}`** (a freeze once per enemy for life, never a boss), **`Seal {secs}`** (a boss that is not mid-cast waits longer for its next ability), **`Link {count, share, secs}`** (the target and its nearest non-boss lane mates share `share` of every hit), **`Curse {amount, secs, stacks, store}`** (takes `amount` more damage per stack; `store` of the damage it takes is dealt again when the curse ends), **`Pull {frac, bossMul}`** (rewind along the lane; a boss only by `bossMul`, default not at all), `CritNext`.
Dice: `Haste {add, secs, stacks, who}`, **`Emp {add, secs, who, n}`** (+damage for a while, strongest wins), **`Recoil {amount, secs}`** (every die of the seat is slower: a self-cost), `Charge`, **`Pip {who, n}`**, **`Spawn {n}`** (free basic dice on empty cells, not summons), **`Swap`** (this die and a random other, or the two picked cells), **`Rotate {n}`** (a row shifts right; the picked row or this die's row), **`Morph {secs, adj}`** (this die takes the type of the picked or a random neighbour; reverts after `secs`, none = for good), **`Wild`** (the die at the trigger's cell becomes a wildcard that merges with any die of its pip), **`Reset {who}`** (timers fire again now), **`Mimic`** (repeat the last move of an adjacent die). `who` = `Self Nei Row Col All Rand High Low Mate Trig Merged` (`Rand` takes `n`).
Economy and life: `MP {cost, mate}` (also the refund: `cost = 0.5` is half a summon back), **`Free {n}`** (the next summons cost nothing), **`Life {n, cap}`** (restore lives up to the starting lives, `cap` per match), `Boon`, `PipUp` (teammate).
Summons: `Shadow`, `Arise`. Duel pressure (through the griefing budget, never life damage): `DLock DPipDown DGrunts DSilence DDrain DHaste DSwap`.

### Passive rows

```lua
{ id = "tough", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1, vs = { Brute = 0.5 }, who = "Row", when = { Row = true }, pu = 0.15 }
```
`dmg` / `spd` are fractions (0.15 = +15%), `vs` damage against a kind (own die only), `who` = `Self` (default) `Nei Row Col All` (which dice receive it), `when` = a standing condition of the source die, `pu` = Power Ups cost that much less (the best row wins, never stacks). A pip 7 die's capstone `buff` scale multiplies passives. Passive rows have no `effects`.

### Capstone

```lua
capstone = { scale = { dmg = 1.5, count = 2, dur = 1.25 }, moves = { { id = "storm", on = "Tap", pick = "Enemy", cooldown = 45, ... } } }
```
At pip 7 every earlier move's `dmg`-tag numbers, durations, counts, radius... are multiplied. Fields given as plain numbers outside a tag group are not scaled (only `radius` and `count` are, explicitly). The pip 7 row of the text starts with "All earlier effects: +50% damage, ..." generated from `scale`.

## 4. Numbers

Write REAL values now; the owner balances later with the simulator. A numeric slot takes a number or a tag from `Movesets.Tags` (`mul = "high"`), but a number is better: the text shows it.

| Slot | Unit |
|---|---|
| `mul`, `dps` | times the reference hit (the shot that triggered the move; 1.2 = 120%). `dps` is per second. |
| `add`, `amount`, `slow`, `bossSlow`, `dmg`, `spd`, `pu` | fraction (0.25 = 25%). Slow cap 60% (boss 50%). |
| `secs`, `every` on `Cd`, `cooldown`, `within` | seconds |
| `radius`, `Gather.maxShift` | studs of lane distance |
| `pct`, `bossPct`, `share`, `frac` | fraction of the enemy's hp / path length / the gap |
| `count`, `n`, `stacks`, `cap` | whole numbers |
| `at` (Lane) | 0 to 1 of the path |

Bosses: never frozen, rooted, stunned, linked or rewound (they get the stated boss alternative). A new effect that touches enemies must respect that.

## 5. Pip text (generated, with numbers)

Each tier's text is the lines of its moves joined: `<trigger>: <effect phrases>`. Example: `Every 4th hit: chain 3 enemies for 120% damage, slow 25% for 1.5s`. The numbers are the data's: change `every` and the text follows. Rules:

- At most 14 words per move line, at most 30 per tier row, and a number in every line (specs enforce it). Use fewer effects per move or a `txt` template to shorten.
- Optional `txt` overrides the generated line: `txt = "Every {every:ord} hit: {fx1.count} chained hits for {fx1.mul:pct}"`. `{field:fmt}` reads the move; `{fx2.field:fmt}` reads its 2nd effect; tags are resolved first; formats `num pct secs studs ord cd mult`. **A template contains no digits of its own** (a spec fails otherwise).
- Helpers for new phrases live in `PipText.luau` (`pct secs studs count ord cd mult`); to add an effect, add `E.<Fx>` there and a sample in `piptext.spec.luau` (the spec fails for an effect without a phrase).
- Legacy rows (C01-C05, M01, S02: hand-written, no numbers, `legacy = true`) are listed by the spec and skipped by the digit check. Replacing one means deleting its text in `PipAbilities/<Rarity>.luau`.

## 6. Worked example

One fictional die (the same entry `tests/luau/piptext.spec.luau` validates and generates text for):

```lua
EX = {
	meters = { charge = { max = 6 } },
	moves = {
		-- pip 3-4: NEW ABILITIES
		{ id = "arc", pip = 3, on = "Nth", every = 4, effects = {
			{ fx = "Dmg", shape = "Chain", count = 3, mul = 1.2 },
			{ fx = "Slow", to = "victims", amount = 0.25, secs = 1.5 },
		} },
		{ id = "gain", pip = 3, on = "Kill", kinds = { Brute = true }, effects = { { fx = "Charge", key = "charge", add = 2 } } },
		{ id = "curse", pip = 3, on = "Hit", streak = 3, effects = { { fx = "Curse", amount = 0.2, secs = 4, stacks = 3 } } },
		-- pip 5-6: a NEW PASSIVE and a team ability
		{ id = "tough", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1, vs = { Brute = 0.5 }, when = { Row = true } },
		{ id = "ally", pip = 5, on = "Ally", of = "MergeA", chance = 0.5, effects = { { fx = "Emp", who = "Row", add = 0.3, secs = 5 } } },
		-- evolution rows
		{ id = "evoHit", pip = 7, evo = 1, on = "Crit", effects = { { fx = "Freeze", secs = 1.5, bossSlow = 0.2 } } },
		{ id = "evoLink", pip = 7, evo = 2, on = "Hit", armed = "Wave", effects = { { fx = "Link", count = 4, share = 0.25, secs = 6 } } },
	},
	capstone = {
		scale = { dmg = 1.5, count = 2, dur = 1.25 },
		moves = { { id = "storm", on = "Tap", pick = "Enemy", cooldown = 45, need = { key = "charge", n = 4 },
			auto = { enemies = 8, boss = true }, effects = { { fx = "Exec", to = "pick", pct = 0.15, bossPct = 0.05 } } } },
	},
},
```

Generated rows:

- pip3: *Every 4th hit: chain 3 enemies for 120% damage, slow 25% for 1.5s. Killing Brutes: gain 2 charge. 3rd hit in a row: curse 4s, +20% damage taken per stack, max 3.*
- pip5: *Passive: +15% damage, +10% attack speed, +50% vs Brutes (full row). When the teammate merges (50% chance): the row +30% damage for 5s.*
- pip7: *All earlier effects: +100% targets, +50% damage, +25% duration. Tap (45s cd, pick target): execute enemies under 15% health (bosses lose 5%).*
- evo1: *On crit: freeze 1.5s, bosses slowed 20%.* evo2: *First hit each wave: link 4 enemies, sharing 25% of damage for 6s.*

A pip 3-4 tier of three moves is the practical maximum for the word cap: prefer two strong moves.

## 7. Markers (what the client/VFX agents read)

Every fired move adds one record to `out.F` (contract in MOVESET_FRAMEWORK.md section 12): `Mv = "<Die>.<move>"`, `Ids`, `Tg`, `Mt`. Phase 3 adds optional fields: `Cl = {cells}` (Emp, Pip, Spawn, Wild, Reset, Rotate), `Sw = {A, B}` (Swap), `Zn = {Id, At, Radius, Until}` (a ground zone starts; the end is a marker `Mv = "<Die>.zoneEnd"` with `Zn.End = true`), `Mo = {Cell, From, To}` (Morph). A `Merged` marker has the consumed die's `Type` (the result's type may have been re-rolled).

## 8. Running the checks

```
python tests/luau/run.py                                  # every spec (needs the `luau` CLI on PATH): all must pass
python tests/luau/run.py --bundle moveset3 > b.luau && luau b.luau   # one spec at a time (prints cases)
selene src                                                # 5 known errors (R06, BossM04, WhiteoutDive, PlayerSetup, DropCutscene), nothing new
C:\Users\asus\.aftman\tool-storage\JohnnyMorganz\StyLua\2.6.0\StyLua.exe <your files>   # format only your lines
```
Specs that matter for your die: `piptext.spec.luau` (every pip row has numbers, numbers equal the data's, word limits, placeholder progress) and `moveset.spec.luau` / `moveset2.spec.luau` / `moveset3.spec.luau` (`Moveset.Validate()` must return no errors). Add a behaviour spec for your die's signature move in a NEW file `tests/luau/moveset_<die>.spec.luau` (copy the helpers of `moveset3.spec.luau`; inject entries with `Data.Dice[PROBE] = ...` only for engine tests, never for real dice).

## 9. Adding a simulator job for a die

`tools/sim/search.spec.luau` runs the real `Match` with a fixed bot; a job is a dict, `tools/sim/lib.py` runs it:

```python
import sys; sys.path.insert(0, "tools/sim")
import lib
jobs = [dict(id=f"R01-{s}", frac=0.5, a=["R01", "C01", "C02", "C03", "C04"], seed=s,
             hpMul=0.1, evo={"R01": 1}) for s in range(1, 9)]
res = lib.run_jobs(jobs)
for k, r in res.items(): print(k, r["wave"], r["moves"])   # moves = {"R01.arc": (times fired, damage dealt)}
```
`hpMul` scales enemy hp (0.1 lets a deck reach pip 3+ so the moves fire), `evo` sets the evolution stage, `frac` is the account upgrade level; give `b=[...]` (a second deck) for a Co-op run. The sim bot plays Solo and Co-op only. The `M` counters per move tell you whether each row fires and how much damage it adds; tune numbers in your entry only. Auto Ultimate casts tap dice for the sim bot; real Duel bot seats (`Rules/Bot`) now turn Auto Ultimate on too.

## 10. Checklist per die

1. Read the die's block in MOVESET_FRAMEWORK.md section 4 (Core, 3+, 5+, 7, Evo) and `Config/Dice.luau`.
2. Write the entry in the rarity file: pip3 = new ability or abilities, pip5 = passive or second ability + upgrade, pip7 = `capstone` (scale + signature, a Tap or an automatic one), Evo rows for L / M / S dice. Real numbers, boss rules respected.
3. Rewrite the die's `Config/Dice.luau` description so the base row shows its numbers.
4. `Moveset.Validate()` clean; each pip row has a number and is within 14 words per move and 30 per tier (`piptext.spec.luau`).
5. A behaviour spec: each new move fires at its pip and not below, the capstone scales, a boss is handled, Duel moves go through the budget.
6. A sim job: no row is dead (`n > 0`) at `hpMul = 0.1`, and the die does not stall a stage.
7. Full spec suite and `selene src` show no new errors.
8. Note the markers the VFX agents need (section 7) and any engine gap you hit; do not patch the engine for one die without asking.

## Engine status after the 43-die content pass (2026-12-15)

Done: `Curse` / `Root` / `Seal` / `Pull` with `to = "victims"` iterate a snapshot (Moveset `recipients`; it looped forever before). `Cd` moves honour the gates, `Tap` honours `when`, `when` reads enemy state (Slowed, Burning, Poisoned, Marked).

Still open (listed in docs/MOVESET_GAPS_*.md, skipped as not small or not generic): "until the boss dies" durations; capstone `scale` of MP `cost` / `Free n`; a Tap and an automatic move on one die; Duel evolution; slowing the opponent's lane; co-op effects on the teammate's lane (Freeze, Dmg All, Zone); a `Hit` text that shows `kinds`; one-per-enemy immunity on `Pull`; passive rows that read a meter.
