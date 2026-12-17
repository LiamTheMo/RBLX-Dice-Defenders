# Moveset Framework (all 43 dice)

Status: **DESIGN DRAFT for owner review, 2026-12-15. Built: the pilots C01-C05, M01, S02 and the complete engine vocabulary (section 13); the other 36 dice are still on the PLACEHOLDER pip rows (`Shared/PipTiers`), pip text is generated from the move data (authoring guide: [MOVESET_AUTHORING.md](MOVESET_AUTHORING.md)).** Written from the owner's "rewrite everything" decision: every die gets a new, much more varied moveset tied to its world's anime homage. The owner redrafts this first; then the simulator (`tools/sim`) tunes numbers together with the owner. Numbers are RELATIVE TAGS only (section 2.4), never final values.

Fixed inputs: pip thresholds 3 / 5 / 7 ([REVAMP_PLAN.md](REVAMP_PLAN.md) section 5, rows shown as **Pip 1-2 / 3+ / 5+ / 7**), evolution for Legendary, Mythic and Secret only (section 6 there), names from [DICE_NAMES_V2.md](DICE_NAMES_V2.md), worlds from [WORLDS_AND_DICE_DRAFT.md](WORLDS_AND_DICE_DRAFT.md), roster mapping from [DICE_ROSTER_DRAFT.md](DICE_ROSTER_DRAFT.md). Dice ids, rarities and the starter deck C01-C05 stay.

**Homage rule (owner addition).** Every move is a homage to a recognisable anime scene type, written in OUR OWN words and move names. Each move carries a **Reference moment** (the `Ref` line). The Ref text names the inspiring scene plainly **so the owner can judge the homage. It is design-notes-only and must never reach a player-facing string, an asset name or a store listing.** Move names, descriptions and icons are original (the existing names in DICE_NAMES_V2 are the pattern).

---

## 1. Study result: what the engine has and what is missing

Read: `Rules/Match.luau` (state, `TryMerge`, `attack`, `Step`), `Rules/Abilities.luau`, `Rules/NewDice/*` (hook loader, Ascended = M03-M05), `Rules/Board.luau`, `Config/Dice.luau`, `Config/Enemies.luau`, `Rules/StatusStamps.luau`, `Rules/Bot.luau`, `tools/sim/*`, `src/shared/PipAbilities.luau`, `Layout`, the client `Effects/Dice/Profiles`.

How the engine works, in short:
- `Match.Step(state, now)` is a pure, headless simulation (no Roblox services). Order: wave start and spawn, move and breach, `attack()` for each seat, `Abilities.Tick` (DoTs), weapon bleed, deaths and kill MP, wave clear. Enemies are tables with `hp, dist, seat, kind, dots, slowUntil, frozen, rooted, wk (Wounded), shield, ...`; `dist` is a pure function of time, so pulls and rewinds edit `spawnAt`.
- A die is `{id, type, pip, cd, hits, nextAt, ...}` on `seat.board[1..15]` (5 x 3 grid). `Board.Merge` **resets the die's counters and per-type state and re-rolls its type** from the deck. So a die's `hits` or timers never survive a merge; anything that must survive has to live on the seat.
- Damage goes through `Formulas.HitDamage` (base x perks x Power Up x class x trait), then `Abilities.Amount` (board multipliers), `damage()`, then hooks `OnHit` and `OnAttack`. `NewDice/init.luau` defines the hook set: `Copy, Amount, OnHit, OnAttack, Timers, Tick, Speed, Discount, Merge, Kill`. Rule groups are added by listing a module in `GROUPS`.
- Guardrails: slow cap 60% (boss 50%), bosses never freeze or rewind, a proc never triggers a proc, one rewind cap per enemy, aura cap.
- Modes: Solo (1 lane), Co-op (two seats, two boards, two lanes joined past `Layout.CoopJunction`, shared lives, kills pay both), Duel (two seats, own lane, own lives, level-1 dice, no traits, no crit bonus). `seatsOf(state)` and `Match.Seat(state, i)` already let a rule touch the other seat.
- Player input today: `Summon`, `Merge`, `Cast`, `WeaponSwing` (plus menu remotes). The client board only selects and drags dice (`BoardView`). **There is no per-die input.**
- The simulator runs the real `Match` with a fixed bot (`TrySummon`, `TryMerge` only; Power Up was removed, `search.spec.luau`; Duel bots in `Rules/Bot.luau`). Anything inside `Match` and `Rules/` is simulable for free; input that the bot does not issue (taps) needs a bot policy.

### 1.1 Existing versus needed (capability table)

Tier: **1** cheap (new data or logic inside an existing hook), **2** medium (new hook point or small new system), **3** expensive (new remote, UI, client sync or tracked entity).

| Capability | Status today | Evidence | Needs | Tier |
|---|---|---|---|---|
| Trigger: every hit, every Nth hit, every Nth attack | Exists | `die.hits`, `OnHit`, `chainEvery`, `procEvery` | none | 1 |
| Trigger: cooldown timer | Exists | `Abilities.Timers`, `due()`, `TimerRegistry` | none | 1 |
| Trigger: on crit | Partial | crit is rolled in `attack()` (`critRng`) but no hook | expose `critical` to `OnHit` | 1 |
| Trigger: on kill (this die / any kill) | Partial | `enemy.lastHit`, `Abilities.Kill` (only returns MP) | let Kill return effects, not only MP | 2 |
| Trigger: on merge (result / merged type) | Exists | `Abilities.Merge(state, index, cell, now, mergedType)` | pass pip of result; fire for the consumed die type | 1 |
| Trigger: "merged into" (die being consumed) | Partial | die state is wiped by `Board.Merge` | snapshot the consumed die before the wipe | 2 |
| Trigger: any merge or summon on my board | Partial | Forge reads neighbours in `TryMerge`; summon has only `Copy` | `Summon`/`MergeAny` hooks fanned to all dice | 2 |
| Trigger: wave start / wave clear | Partial | `startWave` and the clear block exist, no hook | `Wave` / `Clear` hooks; L08 already reads `wavesCompleted` | 2 |
| Trigger: boss spawn / enemy spawn | Partial | `spawn()`, `BossAbilities` events are boss-internal | `Spawn` hook | 2 |
| Trigger: enemy reaches a lane position | Partial | `e.dist` is read by Pull and Rift, no threshold event | per-step crossing check with per-enemy "fired" flags | 2 |
| Trigger: life lost (leak) | Partial | breach is handled in `Step`, no hook | `Leak` hook (also lets a die stop one leak) | 2 |
| Trigger: Power Up bought / MP spent | Missing | `TryPowerUp`, `Economy` | `PowerUp` hook | 2 |
| Trigger: tap-to-cast | **Missing** | no per-die remote; `BoardView` only drags | `Cast` remote (guarded, rate-limited), deck-slot ultimate buttons, server cooldown and charge state, client state mirror, bot/sim policy | 3 |
| Trigger: opponent or teammate did X | Missing | seats are isolated except in merge effects | event fan-out to the other seat | 2 |
| Target: front, strongest, random, all, zone by path distance, chain, pierce, cascade | Exists | `attack()`, `OnAttack` | none | 1 |
| Target: weakest, marked-only, boss-only, behind-the-target | Missing but trivial | list filters in `attack()` | filters | 1 |
| Ground zones that stay on the lane (a moving or lingering AOE) | Missing | no zone entity | tracked zone list in state, ticked in `Step`, client visual | 3 |
| Status: slow, freeze, root (once per enemy), burn, poison, link, tether, pull / rewind | Exists | `Abilities.Slow/Freeze/Rewind`, `dots`, `rooted` | none | 1 |
| Status: mark / vulnerable (Wounded) | Partial | `enemy.wk {mul, at}` exists (weapon), `hexUntil`, R06 marks | generalise `wk` to per-source stacking rule | 1 |
| Status: bleed (% current HP) | Partial | weapon bleed in `Step` | die-applied variant | 1 |
| Status: stun, curse (delayed damage), seal (boss ability pause), fear | Missing | `refreshSpeed`, `BossAbilities.Tick` | new fields, icons in `StatusStamps` and `Shared/EnemyStatus` | 2 |
| Dice statuses: lock | Exists | `lockedUntil`, `lockedBy` | none | 1 |
| Dice statuses: haste, empower, silence | Partial | `tSpd/dSpd` buffs exist; silence missing | `silencedUntil` check in `Timers`/`Amount` | 2 |
| Board: summon a free die, copy pip, set pip, lower pip, lock | Exists | Forge, Mirror, Harlequin, Jester shuffle, Gavel | none | 1 |
| Board: swap two dice, rotate a row, transform type, destroy a die, wildcard die | Missing | none | board mutators + client animation; keep `die.id` stable | 2 |
| Temporary dice or shadow allies (a die that expires) | Missing | none | `die.expiresAt`, client spawn/despawn, never counted as a merge piece | 3 |
| Per-die charge meter (R-CH) saved across merges | Missing | die state wipes on merge | store on `seat.charge[typeId]` | 2 |
| Co-op: buff or pip teammate's dice, pay teammate MP | Partial | Gavel (all dice), Harlequin (teammate pips), Marauder (MP) | generalise to a `Mate(state, index)` helper | 1 |
| Co-op: continuous links between two boards | Missing | boards are separate | per-step link effect + caps | 3 |
| Duel: lock dice, knock pips down, send Grunts into opponent lane | Exists | `Ascended.Merge` | none | 1 |
| Duel: silence, MP drain, enemy-speed pressure on the opponent lane, swap opponent dice | Missing | none | new effects + the griefing budget (section 5.3) | 2 |
| Duel: damage the opponent's lives directly | Missing | lives only drop on breach | **not recommended**, see section 5.3 | n/a |
| Distinct base-attack look (beam, slash, lob, orbit, dash) | Client only | `Profiles/*`, `ProjectileFlight` | per-die client profile, flight time per style | art |
| Sim support | Partial | `search.spec.luau` real Match | tap policy in the bot, Duel with abilities already supported | 1 |

---

## 2. Shared vocabulary

Every moveset below is written ONLY from these parts. The engine and the simulator implement each id once. Ids are short, upper case, with a one-letter family prefix.

### 2.1 Triggers (`T-`)

| Id | Fires when | State today |
|---|---|---|
| T-HIT | this die's shot lands | exists |
| T-NTH | every Nth hit of this die (N is a tag) | exists |
| T-ATK | every Nth attack (all shots of one attack count once) | exists |
| T-CRIT | one of this die's shots crits | hook needed |
| T-KILL | this die lands the killing blow | partial |
| T-KILLA | any enemy dies on my lane | partial |
| T-CD | a cooldown (quick 3-5 s, mid 8-12 s, long 15-25 s, ult 40-60 s) | exists |
| T-TAP | the player taps this die type's ultimate slot (charged or on cooldown) | new, tier 3 |
| T-WAVE | a wave starts | hook needed |
| T-CLEAR | a wave is cleared | hook needed |
| T-BOSS | a boss or mini-boss spawns | hook needed |
| T-MERGE | this die was just created by a merge (pip went up) | exists |
| T-MERGED | this die is being merged into or consumed (fires with the die as it was) | partial |
| T-MERGEA | any merge happens on my board | hook needed |
| T-SUMMON | any summon happens on my board | hook needed |
| T-SPAWN | an enemy spawns (optionally of a kind) | hook needed |
| T-LANE | an enemy crosses a lane position (50 / 75 / 90 percent) | hook needed |
| T-LEAK | a life is lost | hook needed |
| T-PU | a Power Up is bought | hook needed |
| T-COND | a standing condition holds (row full, board full, N types, alone, X burning) | exists |
| T-STREAK | consecutive hits on one enemy | exists (trait Focus pattern) |
| T-ALLY | the teammate did a merge, summon, kill or cast (Co-op) | new |
| T-OPP | the opponent did a merge, summon or cast (Duel) | new |

### 2.2 Targeting shapes

Enemy side (`S-`): `S-FRONT` furthest along, `S-STRONG` highest HP, `S-WEAK` lowest HP, `S-RAND` random, `S-MARKED` carries my mark, `S-BOSS`, `S-ALL` whole reachable lane, `S-ZONE` path radius around a point (small / wide), `S-CHAIN(n)` hops, `S-PIERCE(n)` the n enemies behind, `S-BEHIND` the enemies behind the target, `S-TRAIL` a ground strip that stays on the lane for a time (tier 3).
Board side (`B-`): `B-SELF`, `B-NEI` the 4 neighbours, `B-ROW`, `B-COL`, `B-ALL`, `B-RAND(n)`, `B-TYPE` same type, `B-HIGH` highest pip, `B-LOW`, `B-EMPTY`.
Co-op (`C-`): `C-ALL` every teammate die, `C-RAND(n)`, `C-HIGH`, `C-EMPTY`, `C-LANE` both lanes, `C-MP` teammate MP.
Duel (`D-`): `D-RAND(n)`, `D-HIGH`, `D-LANE` the opponent's lane, `D-MP`.

### 2.3 Effects (`E-`), statuses (`ST-`), resource (`R-`), base attack styles (`A-`)

| Group | Ids |
|---|---|
| Damage | `E-DMG` multiple of a hit, `E-FLAT`, `E-PCTCUR` % current HP, `E-PCTMAX` % max HP, `E-EXEC` extra under X% HP, `E-SPLASH`, `E-ECHO` repeat the attack, `E-VOLLEY(n)` n instant hits, `E-PIERCE` |
| Dice buffs | `E-HASTE` attack speed, `E-EMP` damage, `E-CRITUP` crit chance, `E-REFUND` give MP back, `E-DISC` cheaper Power Up, `E-FREE` next summon free |
| Economy and life | `E-MP` pay MP, `E-LIFE+` restore or save a life (capped, once per match unless stated) |
| Enemy movement | `E-PULL` push back along the lane (existing Rewind), `E-GATHER` pull enemies together |
| Board | `E-PIP+`, `E-PIP-`, `E-SPAWN` free pip-1 die, `E-SWAP`, `E-ROTATE`, `E-MORPH` change type, `E-WILD` wildcard die, `E-COPY` temporary copy of another die's type, `E-SHADOW` temporary ally die (tier 3) |
| Enemy statuses | `ST-BURN`, `ST-POISON`, `ST-BLEED`, `ST-SLOW`, `ST-FREEZE` (non-boss), `ST-ROOT`, `ST-STUN` (non-boss full, boss short), `ST-MARK`, `ST-WEAK` takes more damage from all dice, `ST-CURSE` stores damage and releases it later, `ST-SEAL` pauses a boss ability (and keeps enemies from being healed or shielded), `ST-LINK` shares damage, `ST-FEAR` walks backwards briefly |
| Dice statuses | `ST-LOCK` (existing), `ST-SILENCE` the die's special moves stop (base attack still works), `ST-RECOIL` a self-cost after a burst |
| Duel | `D-LOCK`, `D-PIPDOWN`, `D-GRUNTS(n)` (all existing), `D-SILENCE`, `D-DRAIN` MP, `D-HASTE` enemy speed pressure on their lane, `D-SWAP` |
| Resource | `R-CH` a charge meter that fills from a trigger and is spent by a tap or a threshold; stored per seat per die type so merges do not wipe it |
| Base attack | `A-SHOT` projectile, `A-BEAM`, `A-SLASH` arc through a band, `A-LOB` lobbed arc, `A-STAB` instant blink, `A-ORBIT` orbs circle then strike, `A-SUMMON` a spirit or shadow does the hit, `A-RAIN` falling strikes, `A-PULSE` ring from the die, `A-THREAD` thread or rope to the target |

### 2.4 Numbers as relative tags

| Tag | Meaning (the simulator turns it into a number) |
|---|---|
| Damage: low / med / high / burst | about 0.3-0.6 / 1-2 / 3-8 / 10+ times the die's own hit (percent effects: low 1-2%, med 3-5%, high 8-12% of the HP they act on, boss at one quarter or less) |
| Buff size: small / med / big | +10% / +25% / +50% or more |
| Duration: short / mid / long | 1-2 s / 3-5 s / 8-10 s |
| Chance: rare / some / often | 5-10% / 20-30% / 40-50% |
| Count N: few / several | 3-4 / 5-7 |
| Cost tags | MP: tiny / small / big = 0.5 / 2 / 5 summons' worth |

### 2.5 Reading a die block

```
**ID Name** (rarity, world, risk tier)
Base: base-attack style (A- id) and targeting
1-2 core: the mechanic every copy has from pip 1
3+ / 5+ / 7: the three unlocks (cumulative, section 5.1); 7 is the signature, TAP when marked
Evo: Legendary and up only (Evo 2 only where the owner may want a second)
Fantasy: the anime moment in one line
Nums: relative tags   VFX: the beat each move needs
Ref: reference moment per move (design notes only, own-words homage)
Uses: ids used (the quotas in section 5 are counted from this line)
```

Each move has a player-facing name written by the owner later; the lines below give working descriptions only.

---

## 3. Template notes that apply to every die

- **Core (pip 1-2)** is the die's identity and is what the card and the first match teach. Keep it a single sentence. Where the current mechanic is already liked (owner: R04 Wisteria, L08 Bamboo, M01 Twin Void) it is kept and the new moves grow around it.
- **Pip 3+ / 5+ / 7** are cumulative. A pip-7 die has all rows.
- **Tap-to-cast (T-TAP)** is cast from a **deck-slot button** (the five deck slots under the board, one per die type), not from a die on the board. It uses the highest-pip copy of that type on the board, shares one cooldown across copies, and shows a charge ring. At most 5 tap buttons can ever exist. "Tap + pick" (marked 2-step) lets the player then tap a cell or enemy.
- **Evolution** (Legendary and above) is a fourth row on top of pip 7, gated by materials, per REVAMP_PLAN section 6. Evo 1 never replaces earlier rows.

---

## 4. The movesets

Legend for risk: **R1** cheap, **R2** medium, **R3** expensive (its costliest part). Rarity prefix C/R/E/L/M/S matches the id.

### 4.1 World 1: Rift Dungeon (Solo Leveling homage), 13 dice

**C01 Mana Shard** (Common, R3). The teaching die of "kills fuel a big move".
- Base: A-SHOT slow violet orb, front enemy.
- 1-2 core: small bonus damage against Grunts.
- 3+: T-KILL on a Grunt fills R-CH (mana); 5 full = next shot splashes S-ZONE (med).
- 5+: T-KILL of a Brute or Boss fills R-CH x3.
- 7: T-TAP "Overflow" spends all R-CH: S-ALL E-DMG, scales with the charge (med to high).
- Evo: none.
- Fantasy: a hunter's mana stone overloads and blows the room.
- Nums: charge 5 / 3x for elites; overflow med-high; ready about every 2 waves.
- VFX: orb grows brighter per charge, ring pulse on release.
- Ref: 3+ levelling by kills (system-style stat gain); 7 solo-hunter all-in power release.
- Uses: A-SHOT T-KILL T-TAP R-CH S-ZONE S-ALL E-SPLASH E-DMG

**C02 Rift Dagger** (Common, R2). Fast assassin.
- Base: A-STAB instant blink on the target, no projectile.
- 1-2 core: every 6th hit adds flat damage (class scaling kept).
- 3+: T-CRIT repeats the stab once (E-ECHO).
- 5+: T-KILL gives this die E-HASTE (small, short, stacks 3).
- 7: T-ATK every 10 attacks: E-VOLLEY (one stab per pip) on S-RAND.
- Evo: none.
- Fantasy: a shadow blur of daggers.
- Nums: echo = 1 hit; haste small x3; volley low each.
- VFX: afterimage dash, fan of blade flashes.
- Ref: 3+ backstab flurry; 7 dual-dagger rapid barrage.
- Uses: A-STAB T-NTH T-CRIT T-KILL T-ATK E-ECHO E-HASTE E-VOLLEY S-RAND

**C03 Gate Maul** (Common, R3). Slow, heavy.
- Base: A-SLAM overhead hammer, ground ring.
- 1-2 core: bonus damage against armored.
- 3+: T-NTH every 4th hit: S-ZONE shockwave (low) with ST-SLOW (short).
- 5+: T-HIT on Brute or Boss: ST-WEAK (small, mid).
- 7: T-TAP "Gate Slam": S-FRONT burst damage; non-boss ST-STUN (short), boss ST-WEAK (med).
- Evo: none.
- Fantasy: a gate guardian's door crashes shut on the enemy.
- Nums: shockwave low, slow short; slam burst; cooldown ult.
- VFX: camera shake, cracked-floor decal.
- Ref: 3+ ground-pound shockwave; 7 giant-weapon finishing blow.
- Uses: A-SLAM T-NTH T-HIT T-TAP S-ZONE S-FRONT ST-SLOW ST-WEAK ST-STUN E-DMG

**C04 Twin Fang** (Common, R1). Two blades, two targets.
- Base: A-SHOT two daggers, front and another enemy.
- 1-2 core: two shots, the second often at another enemy.
- 3+: T-HIT the second fang applies ST-BLEED (low).
- 5+: T-KILL by one fang: the other fang's next shot is a guaranteed crit.
- 7: T-CD mid: the fangs orbit (A-ORBIT) then strike S-WEAK several times.
- Evo: none.
- Fantasy: paired blades dance.
- Nums: bleed low; orbit strike several x low.
- VFX: two trails, orbit ring.
- Ref: 3+ dual-wield bleeding cuts; 7 spinning twin-blade combo.
- Uses: A-SHOT T-HIT T-KILL T-CD ST-BLEED S-WEAK E-VOLLEY A-ORBIT

**C05 Hunter Bow** (Common, R2). Sniper.
- Base: A-SHOT long arc arrow, S-STRONG.
- 1-2 core: always aims at the strongest enemy.
- 3+: T-WAVE: the first arrow of a wave ST-MARKs the strongest (small ST-WEAK, mid).
- 5+: T-LANE 75%: a "last arrow" E-DMG (high) at the enemy that crossed (quick cooldown).
- 7: T-NTH every 3rd hit: E-PIERCE 3.
- Evo: none.
- Fantasy: the hunter never misses the biggest threat.
- Nums: mark small; last arrow high; pierce full damage.
- VFX: red marker over target, glowing arrow.
- Ref: 3+ marking the apex target; 5+ desperate last-second shot at the door.
- Uses: A-SHOT T-WAVE T-LANE T-NTH S-STRONG ST-MARK E-PIERCE E-DMG

**R06 Rank Mark** (Rare, R1).
- Base: A-SHOT glyph stamp.
- 1-2 core: hits mark; marked enemies take more from every die, 3 stacks (boss half).
- 3+: T-COND at 3 stacks, "rank up": S-ZONE E-DMG (low) once per enemy.
- 5+: T-KILL on a marked enemy: marks jump to S-BEHIND.
- 7: T-CD long: every marked enemy takes E-EXEC; non-bosses under 10% HP die, bosses take E-PCTMAX (low).
- Evo: none.
- Fantasy: enemies are graded and the lowest rank is deleted.
- Nums: rank-up low; exec threshold 10%.
- VFX: rank letters (E to S) over enemies.
- Ref: rank letters as threat grade; 7 judgement of the weak.
- Uses: A-SHOT T-COND T-KILL T-CD ST-MARK S-ZONE S-BEHIND E-EXEC E-PCTMAX

**R07 Loot Pouch** (Rare, R2). Economy.
- Base: A-LOB coin toss.
- 1-2 core: its kills pay bonus MP (capped).
- 3+: T-WAVE: pays tiny MP at wave start.
- 5+: T-KILLA every 10th kill on my lane: E-FREE (next summon free).
- 7: T-CD long: E-MP (small) to me and C-MP half to the teammate.
- Evo: none.
- Fantasy: the dungeon pays out loot.
- Nums: tiny / free summon / small MP.
- VFX: coin shower, chest pop.
- Ref: dungeon loot drops; 7 shared spoils for the party.
- Uses: A-LOB T-WAVE T-KILLA T-CD E-MP E-FREE C-MP

**E02 Shade Twin** (Epic, R3). Shadow copy die.
- Base: A-SUMMON a shadow repeats the hit 0.5 s later at half damage (E-ECHO).
- 1-2 core: on summon or merge copies the highest pip on the board.
- 3+: T-HIT some chance the shadow strikes again.
- 5+: T-MERGEA any merge on my board: this die gets E-EMP (med, mid).
- 7: T-TAP 2-step "Extract": pick a neighbour; E-COPY, this die becomes that type for a long time (ult cooldown).
- Evo: none (Epic).
- Fantasy: a fallen shadow rises and fights as you.
- Nums: echo 50%; emp med; copy long.
- VFX: violet shadow body, rising-from-floor animation.
- Ref: 3+ shadow clone follow-up; 7 shadow-army extraction (a defeated ally rises).
- Uses: A-SUMMON T-HIT T-MERGEA T-TAP E-ECHO E-EMP E-COPY B-NEI

**E11 Soul Scythe** (Epic, R3).
- Base: A-SLASH wide scythe arc, front band.
- 1-2 core: every 4th hit E-PCTCUR (boss quarter).
- 3+: T-KILL stores a soul in R-CH (max 5).
- 5+: T-HIT each soul adds E-EMP (small) to this die until spent.
- 7: T-TAP "Harvest": spends souls: S-ALL E-PCTCUR per soul (boss quarter).
- Evo: none.
- Fantasy: reaping the souls of the fallen.
- Nums: soul max 5; harvest med per soul.
- VFX: soul wisps stream into the blade, big reap arc.
- Ref: 3+ collecting defeated enemies' essence; 7 mass soul release.
- Uses: A-SLASH T-NTH T-KILL T-HIT T-TAP R-CH S-ALL E-PCTCUR E-EMP

**L05 Rune Grid** (Legendary, R2). Whole-board die.
- Base: A-BEAM thin rune beam.
- 1-2 core: while all 15 cells are full: +damage and speed to every die.
- 3+: T-SUMMON each summon pulses E-HASTE (small, short) to B-ALL, cap 3 stacks.
- 5+: T-MERGEA a merge refunds E-REFUND (tiny).
- 7: T-CD long and T-COND board full: "Overload" B-ALL E-EMP (big, mid).
- Evo: rows light up in turn; the full-board bonus also covers the teammate at half (C-ALL); in Duel, while full, your dice cannot be D-LOCKed.
- Fantasy: the dungeon floor lights up when every rune is lit.
- Nums: haste small stacks 3; refund tiny; overload big.
- VFX: rune tiles light in sequence per summon, board-wide flash.
- Ref: 3+ system-window-style stat-up pops; 7 full-power awakening.
- Uses: A-BEAM T-SUMMON T-MERGEA T-CD T-COND B-ALL E-HASTE E-REFUND E-EMP C-ALL D-LOCK

**L07 Rank Break** (Legendary, R3).
- Base: A-SLASH cracking strike.
- 1-2 core: every 5th hit E-PCTCUR (boss tiny).
- 3+: T-STREAK 3 hits on one enemy: ST-WEAK (small, mid).
- 5+: T-KILL: cracks shockwave S-ZONE E-PCTCUR (low).
- 7: T-TAP "Rank Collapse": S-STRONG non-boss E-PCTMAX (high); boss: ST-WEAK (med) and E-PCTMAX (low).
- Evo: "Break the Gate": ST-WEAK lasts until death and stacks 3 times.
- Fantasy: the strongest foe's armour shatters.
- Nums: weak small; collapse high.
- VFX: purple crack web grows on the enemy, shatter burst.
- Ref: 3+ breaking armour with repeated hits; 7 one-strike execution of an elite.
- Uses: A-SLASH T-NTH T-STREAK T-KILL T-TAP S-ZONE S-STRONG ST-WEAK E-PCTCUR E-PCTMAX

**L11 Gate Vault** (Legendary, R3). Economy.
- Base: A-SHOT golden key.
- 1-2 core: small extra MP and cheaper Power Up.
- 3+: T-CLEAR: bonus MP scaled by wave.
- 5+: T-PU each Power Up bought stores a part of its cost in R-CH ("bank").
- 7: T-TAP "Open the Vault": converts the bank into S-ALL E-DMG.
- Evo: the discount also applies to the teammate (C-ALL).
- Fantasy: spend loot as firepower.
- Nums: bonus small; bank 25% of cost; burst high.
- VFX: vault door, gold beam.
- Ref: 3+ dungeon rewards; 7 cashing a hoard into one blast.
- Uses: A-SHOT T-CLEAR T-PU T-TAP R-CH E-MP E-DISC S-ALL E-DMG C-ALL

**S02 Doom Crown** (Secret, R3). The Rift's signature army die.
- Base: A-BEAM dark beam, front enemy.
- 1-2 core: every 15th attack drains % of current HP from every reachable enemy.
- 3+: T-LEAK a life is lost: the crown strikes S-ALL E-PCTCUR (med), once per 30 s.
- 5+: T-KILLA every 5th kill raises a shadow (E-SHADOW, a pip-1 copy of your strongest type) that lasts to the wave's end.
- 7: T-TAP "Arise": for a long time every enemy that dies spawns a shadow that hits S-FRONT once for a share of the dead enemy's max HP.
- Evo 1: shadows persist for 3 waves and the cap rises.
- Evo 2: Duel: while "Arise" runs, every enemy your lane kills sends a weaker copy into D-LANE (budgeted, section 5.3).
- Fantasy: the Monarch's army rises from the floor.
- Nums: drain med; shadow = quarter of a die; arise long, ult cooldown.
- VFX: black-purple corona, hands rise from the ground, shadows kneel.
- Ref: 3+ a ruler punishing failure; 5+ and 7 shadow soldiers rising from the dead; Evo 2 sending the fallen against an opponent.
- Uses: A-BEAM T-NTH T-LEAK T-KILLA T-TAP S-ALL E-PCTCUR E-SHADOW D-GRUNTS

### 4.2 World 2: Moonlit Mountain (Demon Slayer homage), 11 dice

**C06 Tide Form** (Common, R2).
- Base: A-SLASH water ribbon arc.
- 1-2 core: hits slow (small, short).
- 3+: T-NTH 4: ribbon pierces S-PIERCE (low) and slows each.
- 5+: T-HIT on a slowed enemy: E-DMG bonus (small).
- 7: T-CD mid: "Whirlpool" S-ZONE ST-SLOW (big, mid) and E-GATHER (small).
- Evo: none.
- Fantasy: flowing water bends the whole line.
- Nums: pierce low; bonus small; gather small.
- VFX: water-ribbon trail, spiral pool on the lane.
- Ref: flowing water-style slash arcs; 7 whirlpool technique.
- Uses: A-SLASH T-NTH T-HIT T-CD S-PIERCE S-ZONE ST-SLOW E-GATHER E-DMG

**C07 Bolt Form** (Common, R2).
- Base: A-STAB lightning dash flash on the target.
- 1-2 core: every 4th attack chains to more enemies.
- 3+: T-KILL: the bolt jumps to a S-RAND enemy (E-DMG low, once per step).
- 5+: T-ATK 6: three instant flashes on S-FRONT (E-VOLLEY).
- 7: T-SPAWN of a Brute or Boss: a bolt strikes it (E-DMG high).
- Evo: none.
- Fantasy: one lightning draw, faster than the eye.
- Nums: jump low; volley low x3; strike high.
- VFX: yellow zigzag, white flash frame.
- Ref: single-flash thunder draw; 5+ repeated godspeed cuts.
- Uses: A-STAB T-ATK T-KILL T-SPAWN S-CHAIN S-RAND E-VOLLEY E-DMG

**C11 Ember Burst** (Common, R3).
- Base: A-LOB flame bomb.
- 1-2 core: hits splash nearby enemies.
- 3+: T-HIT: leaves S-TRAIL fire (ST-BURN low, short).
- 5+: T-NTH 5: splash radius doubles.
- 7: T-LANE 60%: a fire wall erupts there (S-ZONE E-DMG med + ST-BURN), quick cooldown.
- Evo: none.
- Fantasy: embers lay a burning wall in the enemy's path.
- Nums: burn low; wall med.
- VFX: flame-wheel burst, ground-fire decal.
- Ref: flame-style burst arcs; 7 a wall of fire blocking the road.
- Uses: A-LOB T-HIT T-NTH T-LANE S-TRAIL S-ZONE ST-BURN E-SPLASH

**R01 Mist Veil** (Rare, R3).
- Base: A-PULSE drifting mist ring.
- 1-2 core: slow chance; every 8th hit freezes a non-boss.
- 3+: T-HIT on a frozen enemy by any die: shatter E-DMG (small).
- 5+: T-CD mid: a mist patch S-TRAIL (ST-SLOW big) on the lane for mid time.
- 7: T-TAP "Moonlit Fog": S-ALL ST-FREEZE (short, non-boss) + ST-WEAK (small).
- Evo: none.
- Fantasy: moon mist stops the whole lane for a heartbeat.
- Nums: shatter small; patch slow big; fog short.
- VFX: pale blue mist, ice crystals.
- Ref: mist-style concealing technique; 7 a frozen moment under the moon.
- Uses: A-PULSE T-HIT T-CD T-TAP S-TRAIL S-ALL ST-FREEZE ST-SLOW ST-WEAK

**R02 Moon Slash** (Rare, R2).
- Base: A-SLASH crescent through a line.
- 1-2 core: each hit cascades to the next two behind.
- 3+: T-CRIT: the crescent splits (S-CHAIN 2).
- 5+: T-NTH 4: "Full Moon" slash crosses S-ALL (low).
- 7: T-CD long: seven crescents (one per pip) rain on S-RAND (E-VOLLEY, med each).
- Evo: none.
- Fantasy: moonlight cuts the whole lane.
- Nums: split low; full moon low; rain med each.
- VFX: silver crescent arcs.
- Ref: crescent slash arc in the moonlight, stacked multi-slash.
- Uses: A-SLASH T-CRIT T-NTH T-CD S-CHAIN S-ALL S-RAND E-VOLLEY

**R03 Gale Cut** (Rare, R2).
- Base: A-SHOT three wind blades fan out.
- 1-2 core: three bolts, each at a different enemy.
- 3+: T-HIT: blades shove the target back (E-PULL tiny, immunity 3 s).
- 5+: T-CD mid: a tornado S-TRAIL moves along the lane damaging (low per second).
- 7: T-MERGEA any merge on my board: B-NEI E-HASTE (med, mid) (tailwind).
- Evo: none.
- Fantasy: the wind picks up with every merge.
- Nums: shove tiny; tornado low; haste med.
- VFX: green blades, swirl.
- Ref: wind-style multi-slash; 5+ whirlwind sweep.
- Uses: A-SHOT T-HIT T-CD T-MERGEA S-RAND S-TRAIL B-NEI E-PULL E-HASTE

**R04 Wisteria** (Rare, R1). Style reference for the poison look; core kept.
- Base: A-SHOT petal.
- 1-2 core: stacking poison; spreads to the nearest enemy on death.
- 3+: T-KILL a poisoned enemy: petal burst S-ZONE (low).
- 5+: T-COND at max stacks: ST-STUN (short, once per enemy).
- 7: T-CD long: S-ALL one poison stack.
- Evo: none.
- Fantasy: the flower that poisons what hunts by night.
- Nums: burst low; stun short; stack 1.
- VFX: lime petals and bubbles (current profile).
- Ref: poison-flower blade technique, venom paralysing a demon.
- Uses: A-SHOT T-KILL T-COND T-CD ST-POISON ST-STUN S-ZONE S-ALL

**R05 Lantern** (Rare, R1). Support.
- Base: A-PULSE soft light.
- 1-2 core: aura, +attack speed to the 4 neighbours.
- 3+: T-WAVE: neighbours get E-EMP (small) for the first 10 s.
- 5+: aura reaches B-ROW.
- 7: T-SUMMON a die summoned beside a Lantern starts with E-HASTE (med, mid).
- Evo: none.
- Fantasy: the lantern guides allies through the night.
- Nums: emp small; haste med.
- VFX: warm paper-lantern glow, floating sparks.
- Ref: guiding-light support moment.
- Uses: A-PULSE T-WAVE T-SUMMON B-NEI B-ROW E-EMP E-HASTE

**E01 Blaze Form** (Epic, R3).
- Base: A-SLASH flame arc.
- 1-2 core: burn; every 6 s all burns cash in and spread.
- 3+: T-KILL a burning enemy: flames spread S-ZONE.
- 5+: T-CD mid: a flame beast of fire runs S-TRAIL along the lane igniting what it crosses.
- 7: T-TAP "Blazing Sky": all burns detonate instantly, whole lane ignites (S-ALL).
- Evo: none (Epic).
- Fantasy: a flame tide crosses the road.
- Nums: spread low; run med; tap big total.
- VFX: spiral flame, orange arcs.
- Ref: flame-style arcs; 7 an enormous fire finishing technique.
- Uses: A-SLASH T-KILL T-CD T-TAP S-ZONE S-TRAIL S-ALL ST-BURN

**L08 Bamboo** (Legendary, R2). Core kept (owner likes it).
- Base: A-SHOT bamboo shard.
- 1-2 core: +damage per wave cleared this match.
- 3+: T-WAVE: plants a bamboo patch (S-TRAIL, ST-SLOW small) lasting the wave.
- 5+: T-CLEAR: E-MP scaled by waves cleared.
- 7: T-WAVE every 10th wave: "Bamboo Forest" S-ALL ST-ROOT (short, non-boss).
- Evo: "Ancient Grove": the wave bonus also applies to the teammate's dice at half (C-ALL).
- Fantasy: the mountain forest grows stronger every night.
- Nums: slow small; MP small; root short.
- VFX: leaves, growth sprites.
- Ref: forest ambush terrain; regeneration-by-growth.
- Uses: A-SHOT T-WAVE T-CLEAR S-TRAIL S-ALL ST-SLOW ST-ROOT E-MP E-EMP C-ALL

**S01 Dawn Form** (Secret, R3). The sunrise die.
- Base: A-BEAM sun beam, pierces 5 enemies.
- 1-2 core: pierce; a periodic lane burn at a share of max HP.
- 3+: T-HIT on a burning enemy: E-DMG (med).
- 5+: T-CD mid: a sunbeam from above S-TRAIL (E-PCTMAX, boss tiny).
- 7: T-TAP "Sunrise": S-ALL ST-STUN (non-boss mid, boss short) and burns deal triple for the window.
- Evo 1: Sunrise also restores one life once per match in Co-op (E-LIFE+).
- Evo 2: dawn timing: during the first 5 s of every wave all your dice get E-EMP (small).
- Fantasy: daybreak ends the night.
- Nums: pierce full; beam med; sunrise ult.
- VFX: gold corona with rotating ring.
- Ref: sunrise as the demon-killer; a sun-style slash finisher; burning/regeneration.
- Uses: A-BEAM T-HIT T-CD T-TAP T-WAVE S-TRAIL S-ALL ST-BURN ST-STUN E-PCTMAX E-LIFE+ E-EMP

### 4.3 World 3: Spiral Town (Dandadan homage), 10 dice

**C08 Lucky Shoe** (Common, R2). Lucky punt.
- Base: A-LOB a kicked shoe boomerangs.
- 1-2 core: bonus damage against Brutes and Bosses.
- 3+: T-SUMMON "lucky": some chance of E-REFUND (the summon cost).
- 5+: T-KILL of a Brute or Boss: E-MP (small).
- 7: T-BOSS: this die gets E-EMP (big) until the boss dies.
- Evo: none.
- Fantasy: dumb luck beats the giant.
- Nums: refund some; emp big.
- VFX: sparkle clover, shoe spin.
- Ref: absurd-luck streak; underdog vs a giant.
- Uses: A-LOB T-SUMMON T-KILL T-BOSS E-REFUND E-MP E-EMP

**C09 Fate Charm** (Common, R1).
- Base: A-LOB tossed dice.
- 1-2 core: every hit rolls 40-260%.
- 3+: T-HIT a roll above 200%: rolls again at once (once).
- 5+: T-ATK after a roll under 70%: the next roll is at least 100%.
- 7: T-NTH 7: "Triple Seven": E-VOLLEY of 7 rolls on S-STRONG.
- Evo: none.
- Fantasy: gambler's luck.
- Nums: rolls as tagged.
- VFX: dice shower, jackpot numbers.
- Ref: chaotic luck and sudden jackpots.
- Uses: A-LOB T-HIT T-ATK T-NTH S-STRONG E-VOLLEY

**C10 Spirit Rope** (Common, R2).
- Base: A-THREAD rope lasso.
- 1-2 core: small chance to root a Grunt or Runner, once per enemy.
- 3+: T-HIT: roped enemy ST-LINK (two enemies share slows).
- 5+: T-BOSS cast: ST-SEAL on the boss ability (quick cooldown, short).
- 7: T-CD long: "Binding Circle" S-ALL ST-ROOT (short, non-boss), boss slowed.
- Evo: none.
- Fantasy: a sacred rope pins the spirits and silences a boss.
- Nums: seal short; circle short.
- VFX: red-white rope, paper tag stamps.
- Ref: sealing rope and paper talismans against spirits.
- Uses: A-THREAD T-HIT T-BOSS T-CD ST-LINK ST-SEAL ST-ROOT S-ALL

**E03 Psi Orbit** (Epic, R3).
- Base: A-ORBIT psychic orb.
- 1-2 core: timer pulls enemies back along the lane.
- 3+: T-LANE 85%: an emergency pull of the lead enemy (E-PULL med, quick cooldown).
- 5+: T-CD mid: a gravity well S-ZONE ST-ROOT (short) with low damage.
- 7: T-TAP 2-step "Psychic Throw": pick an enemy: non-boss thrown to the start (E-PULL full), boss pulled back a little.
- Evo: none (Epic).
- Fantasy: a mind grip pulls a monster back by the neck.
- Nums: emergency pull med; well short; throw ult.
- VFX: cyan-pink orb, grabbing hand of light.
- Ref: psychic spirit-grab pulling enemies.
- Uses: A-ORBIT T-LANE T-CD T-TAP S-ZONE E-PULL ST-ROOT

**E12 Spirit Knot** (Epic, R3).
- Base: A-THREAD red thread.
- 1-2 core: marks 3 enemies, damage to one is shared.
- 3+: T-KILL a knotted enemy: the knot jumps to a new enemy.
- 5+: T-CD mid: knots a S-STRONG with a S-WEAK (the strong shares into the weak: it dies).
- 7: Co-op and Solo: T-CD long: "Soul Link" binds this die with the teammate's strongest die (C-HIGH), or your own: each gets half the other's E-EMP for 8 s.
- Evo: none (Epic).
- Fantasy: fate threads tie two fighters together.
- Nums: share 30%; link emp med.
- VFX: red thread network, glowing knot.
- Ref: thread-bound fates; shared-power partnership.
- Uses: A-THREAD T-KILL T-CD S-STRONG S-WEAK ST-LINK C-HIGH E-EMP

**E14 Psi Zap** (Epic, R2).
- Base: A-SHOT pink spark.
- 1-2 core: timer: a random die gets big speed for a while.
- 3+: T-MERGE: the merged die gets E-HASTE (med, short).
- 5+: the timer hits two dice (quick).
- 7: T-CD ult: "Overclock": B-ALL E-HASTE (big, mid) then ST-RECOIL (all dice -20% speed short).
- Evo: none (Epic).
- Fantasy: psychic power overclocks the board and burns out.
- Nums: haste med/big; recoil small.
- VFX: sparks, electric board outline.
- Ref: psychic power surge with a cost.
- Uses: A-SHOT T-MERGE T-CD B-ALL B-RAND E-HASTE ST-RECOIL

**L02 Spiral Gear** (Legendary, R3).
- Base: A-ORBIT spinning gear saw.
- 1-2 core: merges next to it keep the dragged type; every Nth also spawns a free die.
- 3+: T-MERGEA: E-REFUND (tiny).
- 5+: T-MERGE next to the gear: small chance the result gains +1 pip (E-PIP+).
- 7: T-TAP 2-step "Spiral Turn": pick a row; E-ROTATE it by one cell (ult cooldown).
- Evo: "Infinite Spiral": free dice appear at pip 2, capped per wave.
- Fantasy: reality twists the board into a new shape.
- Nums: refund tiny; pip chance some; rotate ult.
- VFX: neon-green gears, board ripple.
- Ref: space-twisting gear transformation.
- Uses: A-ORBIT T-MERGEA T-MERGE T-TAP E-REFUND E-PIP+ E-ROTATE E-SPAWN

**L03 Beam Line** (Legendary, R2).
- Base: A-BEAM horizontal beam along its row.
- 1-2 core: full row: +damage and speed to the row.
- 3+: T-CD quick: the beam pierces S-ALL (low).
- 5+: T-NTH 5: "Row Sync": every die in the row fires at the same target for E-EMP (med, one attack).
- 7: T-COND row full: the beam doubles its width (hits S-ALL twice per pulse).
- Evo: the beam crosses into the teammate's lane (C-LANE) in Co-op.
- Fantasy: five dice fire as one.
- Nums: pulse low; sync med; double low x2.
- VFX: cyan-pink beam lines.
- Ref: alien beam attack from the sky; synchronised partners.
- Uses: A-BEAM T-CD T-NTH T-COND B-ROW S-ALL E-EMP C-LANE

**L04 Sky Spire** (Legendary, R2).
- Base: A-RAIN a light pillar falls on the target.
- 1-2 core: full column: +speed and +damage to Brutes and Bosses.
- 3+: T-LANE 50%: a pillar strikes the first enemy past the halfway point (quick cooldown).
- 5+: T-KILL: the pillar lingers (S-TRAIL, ST-BURN low).
- 7: T-CD long: "Spire Strike" S-STRONG E-PCTMAX (med) + ST-STUN (short).
- Evo: T-LEAK once per match: the spire strikes the leaking enemy dead and saves the life (E-LIFE+).
- Fantasy: a beacon tower smites what passes.
- Nums: pillar med; linger low; strike med.
- VFX: pink crystal pillar, ground ring.
- Ref: beam from above hitting a threat.
- Uses: A-RAIN T-LANE T-KILL T-CD T-LEAK S-STRONG S-TRAIL ST-BURN ST-STUN E-PCTMAX E-LIFE+

**L09 Orb Web** (Legendary, R2).
- Base: A-THREAD orb strings.
- 1-2 core: links up to 6 enemies and shares damage.
- 3+: T-SPAWN: new enemies auto-link (up to the cap).
- 5+: T-KILLA a linked enemy dies: the web pulses S-ALL linked (E-DMG med).
- 7: T-NTH 8: E-GATHER the linked enemies to one lane point (stacked for AOE dice).
- Evo: the web shares damage between both lanes in Co-op (C-LANE).
- Fantasy: all the spirits are tangled together.
- Nums: pulse med; gather mid.
- VFX: orb network, pulling strands.
- Ref: mass entanglement; pulling foes together.
- Uses: A-THREAD T-SPAWN T-KILLA T-NTH ST-LINK S-ALL E-GATHER E-DMG C-LANE

### 4.4 Event world: Cursed City (Jujutsu Kaisen homage), 9 dice

**E13 Curse Coin** (Epic, R3).
- Base: A-LOB cursed coin flip.
- 1-2 core: pays MP on a timer (max 3 on the board).
- 3+: T-CD: flip: heads pays double; tails puts ST-CURSE on S-STRONG (delayed damage, med).
- 5+: T-PU: a Power Up refunds E-REFUND (tiny).
- 7: T-TAP "Binding Vow": pay a big share of current MP now; B-ALL E-EMP (big, long) and the teammate gets half (C-ALL).
- Evo: none (Epic).
- Fantasy: a vow with a price, power now at a cost.
- Nums: pay small/big; emp big.
- VFX: red-rimmed coin, vow-script ring.
- Ref: gambling-style coin and binding vow; power in exchange for a cost.
- Uses: A-LOB T-CD T-PU T-TAP S-STRONG ST-CURSE B-ALL E-MP E-REFUND E-EMP C-ALL

**L01 Time Seal** (Legendary, R3).
- Base: A-PULSE clock ring.
- 1-2 core: periodic time rift: slow, every 3rd rewinds non-bosses.
- 3+: T-BOSS: a rift opens on the boss at once (boss ST-SLOW med).
- 5+: T-LEAK: a life is lost: ST-FREEZE S-ALL (short, non-boss), once per 30 s.
- 7: T-TAP "Time Stop": S-ALL non-boss ST-FREEZE (mid) and boss ST-SLOW (big); B-ALL E-HASTE (big) during it; Co-op freezes both lanes.
- Evo 1: Time Stop ends with an E-PULL (med) rewind.
- Evo 2: Duel: Time Stop slows the opponent's lane too (D-LANE ST-SLOW med, budgeted).
- Fantasy: time itself is sealed shut.
- Nums: rift low; freeze mid; ult cooldown.
- VFX: blue rotating clock, grey desaturation wash.
- Ref: a world-stopping technique with a time limit.
- Uses: A-PULSE T-BOSS T-LEAK T-TAP S-ALL ST-FREEZE ST-SLOW B-ALL E-HASTE E-PULL C-LANE D-LANE

**L06 Shrine Gate** (Legendary, R3).
- Base: A-SLASH sigil cuts.
- 1-2 core: bonus per different die type on the board.
- 3+: T-SUMMON a type new to the board: E-MP (tiny).
- 5+: T-MERGEA: B-RAND(2) E-EMP (med, mid).
- 7: T-COND 5 different types and T-CD ult: "Open Shrine": for a mid time a S-TRAIL zone over the whole lane deals constant slashing (low per second, S-ALL).
- Evo: Duel: also D-SILENCE the opponent's highest-pip die while open (short, budgeted); Co-op: the zone covers both lanes (C-LANE).
- Fantasy: a domain opens and everything inside is cut.
- Nums: offering tiny; zone low/s.
- VFX: red-white torii gate, shrine barrier, slash rain.
- Ref: expanding-domain technique that traps a lane and cuts everything.
- Uses: A-SLASH T-SUMMON T-MERGEA T-COND T-CD S-TRAIL S-ALL E-MP E-EMP B-RAND ST-SILENCE C-LANE D-SILENCE

**L10 Dusk Prism** (Legendary, R3).
- Base: A-SHOT prism ray that splits red and blue.
- 1-2 core: re-triggers neighbours' timer abilities.
- 3+: T-ATK: each shot splits into two half-damage rays (S-RAND).
- 5+: T-CD mid: copies the last special any neighbour triggered (E-ECHO of the move).
- 7: T-TAP "Reset": re-triggers every timer special on the board now.
- Evo: also fires the teammate's timers once (C-ALL).
- Fantasy: reverse the clock on every technique.
- Nums: split half x2; echo copy.
- VFX: red-blue split beam, flash ring.
- Ref: technique reversal/reset; red and blue split light.
- Uses: A-SHOT T-ATK T-CD T-TAP S-RAND E-ECHO B-NEI B-ALL C-ALL

**M01 Twin Void** (Mythic, R3). Core kept (owner likes).
- Base: A-ORBIT red and blue orbs orbit, alternate shots.
- 1-2 core: Singularity, the lone one deals big damage and attacks twice as fast.
- 3+: T-HIT alternates: blue shot E-GATHER (S-ZONE small), red shot E-DMG burst.
- 5+: T-ATK blue then red within 2 s: purple detonation S-ZONE (high).
- 7: T-TAP "Void Collapse": the orbs merge: a beam S-ALL E-PCTMAX (med, boss tiny).
- Evo 1: Collapse also E-GATHERs first, so the beam hits stacked enemies.
- Evo 2: Duel: the beam continues into D-LANE as D-HASTE pressure (enemy speed) for a short time (budgeted).
- Fantasy: red pushes, blue pulls, together they erase.
- Nums: gather small; purple high; collapse med max-HP.
- VFX: orbiting red/blue orbs, purple merge flash.
- Ref: pull orb, push orb and their merged purple blast.
- Uses: A-ORBIT T-HIT T-ATK T-TAP S-ZONE S-ALL E-GATHER E-DMG E-PCTMAX D-LANE D-HASTE

**M02 Dome Veil** (Mythic, R3).
- Base: A-PULSE dome shimmer.
- 1-2 core: every 15 s a 5 s window: enemies take more from every die.
- 3+: T-CD: enemies inside also ST-SLOW (small).
- 5+: T-BOSS: the window opens at once.
- 7: T-TAP "Veil Closed": open the window now, long; bosses ST-SEAL during it (ult cooldown).
- Evo 1: the window covers the teammate's lane (C-LANE).
- Evo 2: Duel: while closed, the opponent cannot cast (D-SILENCE short, budgeted).
- Fantasy: inside the dome, every hit lands.
- Nums: slow small; window as base; ult cooldown.
- VFX: translucent purple dome, floor sigil ring.
- Ref: expanding domain with guaranteed hits.
- Uses: A-PULSE T-CD T-BOSS T-TAP S-ALL ST-SLOW ST-SEAL E-EMP C-LANE D-SILENCE

**M03 Oath Chain** (Mythic, R2).
- Base: A-THREAD chains from the die to the enemy.
- 1-2 core: Gavel merge: Duel locks 2 dice; Solo/Co-op gives all dice a stacking bonus.
- 3+: T-HIT: the chained enemy ST-LINK to one other.
- 5+: T-MERGED this die is merged into: the new die keeps E-HASTE (small) for a short time.
- 7: T-MERGE every Gavel merge gives E-REFUND (tiny) and B-ALL E-HASTE (small, short); Duel D-LOCK one more die.
- Evo: Gavel merges also share one pip to the teammate's lowest die (C-EMPTY/C-RAND).
- Fantasy: oaths bind and reward whoever keeps them.
- Nums: locks 2 / 3; haste small.
- VFX: black chains of light, hammer ring.
- Ref: binding vows with a stated limit and a reward.
- Uses: A-THREAD T-HIT T-MERGED T-MERGE ST-LINK B-ALL E-HASTE E-REFUND D-LOCK C-RAND E-PIP+

**M04 Trick Mask** (Mythic, R3).
- Base: A-SHOT masked spirit shot.
- 1-2 core: Harlequin merge: Duel knocks pips down; Co-op raises teammate pips.
- 3+: T-MERGED when merged into: swaps places with a random die (E-SWAP).
- 5+: T-SUMMON some chance the summon is a wildcard (E-WILD) that merges with anything, until used.
- 7: T-TAP 2-step "Mask Swap": swap any two dice (ult cooldown). Duel: D-SWAP two opponent dice.
- Evo: wildcards can appear on the teammate's board (C-EMPTY).
- Fantasy: the trickster rearranges the table.
- Nums: wildcard some; swap ult.
- VFX: purple mask flash, dice trading places.
- Ref: trickster body-swap and transformation.
- Uses: A-SHOT T-MERGED T-SUMMON T-TAP E-SWAP E-WILD D-SWAP D-PIPDOWN C-EMPTY

**M05 Hex Cleaver** (Mythic, R2).
- Base: A-SLASH dark red cleave.
- 1-2 core: Marauder merge: Duel sends Grunts; Solo/Co-op pays MP.
- 3+: T-CRIT: ST-BLEED (low); two crits within 2 s: the next hit E-DMG high ("perfect strike").
- 5+: T-KILL: overkill cleave S-BEHIND (E-DMG share of the overkill).
- 7: T-TAP "Dismantle": seven fast slashes S-ALL (E-VOLLEY, med each).
- Evo: Duel: every Grunt killed with "Dismantle" active returns as a smaller D-GRUNTS (budgeted).
- Fantasy: a perfectly timed strike that detonates the opponent.
- Nums: bleed low; perfect strike high; dismantle med x7.
- VFX: black-red sparks, shock-ring on crit.
- Ref: the perfect-timing critical strike that sparks black energy.
- Uses: A-SLASH T-CRIT T-KILL T-TAP S-BEHIND S-ALL ST-BLEED E-DMG E-VOLLEY D-GRUNTS

---

## 5. Design rules

### 5.1 Pips, merges, re-roll, Power Up, Traits, stacking

- **Cumulative.** Pip 3, 5 and 7 unlocks stack; the die keeps all earlier rows. (Recommended default; open question 1.)
- **Pip is read live.** The die's current pip decides which rows are on. A merge that makes a pip-3 die turns the row on at once; a Harlequin or Jester knock-down turns it off.
- **Re-roll on merge.** The merged die is a new die of a new type: counters, timers and `hits` reset (existing `Board.Merge`). Anything that should survive (R-CH, wave bonuses, Gavel steps) lives on the seat keyed by die type. A die consumed in a merge fires `T-MERGED` once, then is gone.
- **Multiple copies.** Each copy runs its own timers and counters. A **damage** event stacks across copies; a **status or buff** of the same name from several copies does not stack in size, it refreshes the strongest (the existing "one source never stacks with itself" rule). A tap casts once per type, from the highest-pip copy; R-CH is shared per type.
- **Power Up** raises damage numbers (tier x +10%) but never cooldowns, durations or counters. `E-DISC` and Vault keep the "best discount wins" rule.
- **Traits** apply as today: Dmg and Spd scale hits; Torment multiplies every DoT; Twin fires merge moves twice; Echo repeats the base attack only (never a cast or a trigger); Overload multiplies a hit. None of the new triggers counts as a hit for Overload.
- **Duel** plays at level 1 with no traits: every move must work at level 1 and be fair there.
- **Guardrails stay.** Slow cap 60/50, bosses never freeze or rewind, a proc never triggers a proc. Generalised: a move's secondary effects have `depth 1`; only designated T-KILL moves may chain, at most 3 hops per step.

### 5.2 Variety quotas (counted from the Uses lines)

Measured on this draft (script count of the Uses lines, 43 dice):

| Trigger | Dice | | Trigger | Dice |
|---|---:|---|---|---:|
| T-CD | 21 | | T-MERGEA | 5 |
| T-TAP | 19 | | T-SUMMON | 5 |
| T-KILL | 13 | | T-LANE | 4 |
| T-HIT | 13 | | T-BOSS | 4 |
| T-NTH | 12 | | T-CRIT, T-KILLA, T-LEAK, T-MERGE | 3 each |
| T-ATK, T-WAVE, T-COND | 5 each | | T-CLEAR, T-PU, T-SPAWN, T-MERGED | 2 each |
| T-STREAK | 1 | | T-ALLY, T-OPP | 0 (deferred) |

Base styles: A-SHOT 11, A-SLASH 7, A-LOB 5, A-ORBIT / A-BEAM / A-PULSE / A-THREAD 4 each, A-STAB 2, A-SLAM / A-SUMMON / A-RAIN 1 each. Dice that touch the teammate: 14. Dice that touch the opponent: 9.

Rules:
- Every trigger in 2.1 is used by at least **2** dice (3 for T-CRIT, T-KILLA, T-LEAK, T-LANE, T-BOSS); no trigger above 21. T-ALLY and T-OPP are defined but unused here: cut them or give them to the owner's redraft.
- No more than **4** dice share one core idea (for example "stack a meter then spend it": C01, E11, L11 only; "timed AOE zone" and so on).
- At most **4** dice use the same base style (A- id), and every world uses at least 5 different A- ids.
- T-TAP at pip 7 for about 40% of the roster (target 15-20 dice); never every die in a rarity. Tap + pick (2-step) at most 4 dice.
- Every rarity from Common up uses at least 3 different triggers across its dice. The starter deck (C01-C05) must teach hit counters, kills, a timed move, a lane trigger and one tap.
- Each die gets at most **one** effect that touches the teammate and at most one that touches the opponent (section 5.3).

World signature mechanics (the checklist the four per-world designers tick; a world is done when every line has a die):

| World | Signature mechanic | Covered by |
|---|---|---|
| Solo Leveling (Rift) | shadow summons that rise from the ground | S02, E02 |
| | rank and level-ups (stat grows with kills or grade) | R06, C01, E11 |
| | gate or dungeon rules (full-room bonuses, loot) | L05, L11, R07 |
| | solo-hunter power spikes (a lone big finisher) | C01, L07, C03 |
| Demon Slayer (Moonlit) | breathing-style slash arcs and forms | R02, C06, R03, E01, C07 |
| | blade stances (one die, two states by timing) | S01, R01 |
| | burning and regeneration | C11, E01, L08 |
| | sunrise and moon timing | S01 (dawn), R02 (moon rain) |
| Dandadan (Spiral) | spirits and aliens (spirit seals, UFO beams) | C10, L03, L04 |
| | psychic powers | E03, E14 |
| | curses and transformations | E12, L02 |
| | weird luck and gravity | C08, C09, E03, L09 |
| Jujutsu Kaisen (Cursed) | techniques with limits (cooldown, cost, recoil) | E13, E14, L01 |
| | binding vows | E13, M03 |
| | domain expansion (traps a lane) | L06, M02 |
| | red, blue and purple cursed energy | M01, L10 |
| | black-flash style crit | M05 |

### 5.3 Co-op and Duel guidelines

- **Co-op: help only.** Effects that reach the teammate are positive (buffs, pips, MP, a shared window); never a debuff. This draft has 14 such dice (see 5.2); at most **14**, and most of them only at pip 7 or Evolution. A teammate effect is capped per teammate die (one buff of a name at a time) and does nothing if the teammate is absent, falling back to your own board (Solo).
- **Duel: pressure, not deletion.** The opponent can be hit by: lock, pip knock-down, Grunts, silence, MP drain, enemy-speed pressure, swap. **No direct life damage.** No effect may remove a die, reduce MP below the cost of one summon, or stack on one die.
- **Griefing budget.** Each seat has a `pressure` meter that fills when it is hit by an opponent move; while above a threshold further hits are halved, and the victim gets 3 s of immunity to the same effect. Total opponent-effect uptime on one seat is capped (recommended: at most 30% of any 10 s).
- **Anti-loop.** No move may trigger a trigger of the same die. Per step event budget (recommended 200) and per-die per-second cap; T-ALLY and T-OPP never chain across players more than 1 hop. `E-SHADOW` and `E-COPY` dice cannot merge, cannot be copied, cannot cast.
- **Taps** on both boards are independent; ultimates have a global minimum gap per seat (recommended 2 s) so two taps cannot overlap into one animation soup.

### 5.4 Readability for kids

- Every move description is **one sentence, at most 14 words, starting with a verb**, and uses at most one number.
- Every effect maps to an icon from the vocabulary (flame, snowflake, chain, clock, eye, lock, star...); `StatusIcons` and `EnemyStatus` get one icon per new status.
- Cards show four rows (Pip 1-2 / 3+ / 5+ / 7) with the locked rows dimmed (the existing `PipAbilities.rows` pattern), and the in-match info panel reads from the same data so it cannot disagree with the sim.
- Names are one or two words, max 12 characters, original, and never a licensed term. Ref lines stay in this doc only.
- Time-limited moves show a ring; tap moves show a charge ring on the deck slot.

### 5.5 Engine risk tiers (cut list for the owner)

| Tier | Build cost | What is in it | Dice that need it |
|---|---|---|---|
| R1 cheap | days: data on existing hooks | per-hit, Nth, timers, existing statuses | C04, R04, R05, R06, C09 |
| R2 medium | a week: new hooks (crit, wave, spawn, leak, summon, merge-any, lane), new statuses, board mutators, co-op/duel effects | most triggers | C02, C05, C06, C07, C08, C10, R02, R03, R07, E14, E01 base, L03, L04, L05, L08, L09, M03, M05 |
| R3 expensive | weeks: tap remote + deck-slot UI + sim bot policy, temporary dice, lane zones (S-TRAIL), tap+pick, cross-board links | T-TAP, E-SHADOW, E-COPY, S-TRAIL, E-SWAP/E-ROTATE | C01, C03, C11, R01, E01, E02, E03, E11, E12, E13, L01, L02, L06, L07, L10, L11, M01, M02, M04, S01, S02 |

Recommended build order: (1) hooks for crit, wave, spawn, leak, summon, merge-any; (2) new statuses and `S-TRAIL`; (3) tap-to-cast with the deck-slot UI; (4) temporary dice. Cutting tier 3 entirely leaves every die with core + pip 3 + pip 5 and a non-tap pip 7 alternative (each tap row has a "T-CD" auto version: same effect, fires on a long cooldown, no input).

### 5.6 Simulator work

Everything in `Match` and `Rules/` is simulable. Needed: a bot **tap policy** (cast when charged, or when 8+ enemies alive, or a boss spawns), deterministic seeds for new random choices (separate rng stream as `critRng` does), and per-move counters logged (casts, damage share) so the owner and the sim tune tags into numbers die by die. Sim order: Commons first (they gate onboarding), then Rares and Epics, then Legendary+ with evolution.

---

## 6. Open questions for the owner (recommended default each)

1. **Do pip rows stack?** Default: yes, cumulative; a pip-7 die has every row.
2. **Where does the tap live?** Default: deck-slot buttons (max 5), highest-pip copy casts, shared cooldown.
3. **Auto-cast for AFK or low-skill players?** Default: a setting, off in Duel, on by default in Solo and Co-op ("Auto Ultimate"), same cooldown.
4. **Do tap moves need pip 7 or a lower pip too?** Default: pip 7 only; below that the die has the auto version.
5. **How many dice may affect the teammate?** Default: at most 14 (this draft), positive only; 9 dice may pressure the Duel opponent.
6. **Duel pressure moves: allowed list?** Default: lock, pip knock-down, Grunts, silence, MP drain, speed pressure, swap; no life damage, griefing budget on.
7. **Do existing boss-dice drops (M03-M05) stay boss-only?** Default: yes until the bosses are reworked; moves are written to be independent of source.
8. **Which dice get a second evolution?** Default: L01, M01, M02, S01, S02 (as written).
9. **Temporary shadow dice (E-SHADOW, E-COPY): worth tier-3 cost?** Default: build for S02 and E02 only, otherwise cut them to simple damage hits.
10. **Do Common dice need pip 7 signature moves at all?** Default: yes, simple ones (they are the daily dice; the starter deck shows the system).
11. **Should the whole roster get Reference text on the card?** Default: no; Ref stays design-notes-only, cards show our own original description.
12. **Where to start for a pilot?** Default: pilot C01 to C05 (onboarding), plus M01 (flashiest) and S02 (hardest tier 3) to test both ends before writing all numbers.

---

## 7. Implementation status (PHASE 1, pilot C01-C05; Phase 2 is section 11, the marker contract section 12)

**Built (server, headless, all in specs).** Engine `Rules/Moveset.luau`, data `Config/Movesets.luau` (tags, rows, every number), hooks in `Rules/Match.luau` (`Moveset.Tick` before the dice attack, `OnShot` after each shot, `OnAttack`, `Speed`, `TakeCrit`), `Match.TryCast`, `Match.SetAutoUlt`, remote `Cast` (`Remotes`, `RemoteGuard`, `Balance.Remotes.Cast`, `MatchService.handleCast`), setting `autoUltimate` (HIDDEN tab, "Default | On | Off"; Default = on in Solo / Co-op, off in Duel), texts in `Shared/PipAbilities.luau`, `tests/luau/moveset.spec.luau` (23 cases). Old behaviour of the other 38 dice is untouched: a die with no entry in `Movesets.Dice` never reaches the engine.

**How it works.** A move is `{id, pip, on, filters, effects}`; rows stack (a die runs every move whose `pip` is at most its pip; the Pip 1-2 core stays the die's `Config/Dice` entry). Numbers are tags (`low`, `short`, `quick`...) resolved in `Movesets.Tags`, or plain numbers. Moves run in list order. Meters and flags live on the seat (`seat.meters[typeId]`), cooldowns on the seat (`castAt`, `castGap`), counters on the die (wiped by `Board.Merge`, as before). A move's damage never triggers another move. Own rng stream `state.moveRng` (never the match rng). Counters for the simulator: `seat.mvStats["C01.fill"] = {n, dmg}`; `tools/sim` prints them as `M` lines and `lib.run_jobs` returns them as `moves`; a job may set `hpMul` (enemy HP) so a starter deck reaches pip 3+.

**Triggers built:** Hit, Crit, Kill, Nth (per shot), Atk (per attack), Cd (timer), Lane (position, once per enemy), Tap (cast + Auto Ultimate), once-per-wave arming (`armed = "Wave"`). **Effects:** Dmg (Front, Strong, Weak, Rand, All, Zone, Crosser, Target), Repeat, Pierce, Charge (+ flags), Haste, Weak, Slow, Stun, Bleed, CritNext. **Statuses added to enemies:** `weak {mul, at}` (read in `Match.damage`), `stunned/stunUntil` (read in `refreshSpeed`); bleed is a normal DoT keyed `m<seat>.<die><move>`.

**Adding a die = adding data.** Write `Movesets.Dice.<ID> = {meters?, moves}`, the three texts in `PipAbilities`, and (for a tap die) nothing else: `Cast`, Auto Ultimate, the View rows and the simulator counters are generic.

**What the other 36 still need (new engine pieces, in framework order).**

| Piece | Used by |
|---|---|
| Hooks Wave / Clear / Spawn / Boss / Leak / Summon / MergeA / Merged / PU / KillA (call `Moveset.Fire`-style from `startWave`, the clear block, `spawn`, breach, `TrySummon`, `TryMerge`, `TryPowerUp`, the deaths loop) | S02, E02, L05, L08, L09, R05, R07, M02-M04 and most others |
| Effects: Gather, Exec / PctCur / PctMax, Freeze, Root, Seal, Link, Curse, Silence, Refund / MP / Free, Pip+ / Pip-, Spawn, Swap, Rotate, Morph, Wild, Life+, Echo of a special | per die, see the Uses lines |
| Zones that stay on the lane (`S-TRAIL`): a ticked list in state plus a client visual | C11, R01, R03, E01, L04, L06, S01 |
| Temporary dice (`E-SHADOW`, `E-COPY`): `die.expiresAt`, never a merge piece, client spawn / despawn | S02, E02 |
| Tap + pick (2 steps): `Cast` takes a second validated argument (cell or enemy id) | E02, E03, L02, M04 |
| Co-op `C-` and Duel `D-` targets with the griefing budget (`pressure` meter, 3 s immunity, 30% uptime cap, no life damage) | 14 and 9 dice; Co-op effects positive only |
| Per-seat meter for a lone die (Singularity) and "within 2 s" windows (a second per-die stamp) | M01 |
| A bot tap policy for Duel seats (`Rules/Bot`); Solo and Co-op already auto-cast through Auto Ultimate | Duel sim |

**PHASE 2 UPDATE (2026-12-15): the tap UI, the snapshot rows, the Auto Ultimate settings row, placeholder pip rows for all 43 dice and dice evolution are built, see sections 8 to 10 (the tap UI text below is the original plan).** **PHASE 2 (M01, S02, tap UI, VFX).** M01 needs the alternate-shot and 2 s window stamps, E-GATHER and the percent-of-max beam; S02 needs the Leak and KillA triggers, E-SHADOW and the Duel pressure effect. The tap UI needs: five deck-slot buttons (max 5) reading `Moveset.View(state, seat, now)` (rows `{Id, Pip, CdLeft, Charge, Max, Need}`) put into the State snapshot, a charge ring, a `Cast` call in `NetClient` (add `Cast` to its rate table; the server bucket is 2/s burst 4, the real gap is `Movesets.CastGap`), the `autoUltimate` row in the Settings menu (drawn from the HIDDEN tab today), and icons for Weak and Stun in `StatusStamps` / `EnemyStatus` (the server already enforces both; only the strip icon is missing).

**Replication contract for the VFX agents.** Every fired move adds one marker record to `out.F`: `{Id = 0, Type = "C01", Cell, Seat, Mv = "C01.fill", Ids = {victim ids, at most 12}, Tg = trigger enemy id, Mt = copy of the die type's meters}`. VFX beats per pilot move (the move name is the `Mv` id):

| Mv | Beat |
|---|---|
| C01.fill | mana wisp from the dead Grunt into the die, orb brightens with `Mt.mana` |
| C01.splash | the next shot bursts in a ring on the target |
| C01.fillBig | bigger wisp (3 charges) |
| C01.overflow | the orb overloads, a ring pulse sweeps the whole lane, every enemy flashes |
| C02.echo | afterimage stab repeats on the target |
| C02.rush | speed streaks on the die, stack pips (up to 3) |
| C02.flurry | fan of blade flashes, one per pip, on random enemies |
| C03.quake | ground ring and crack decal under the target, slowed enemies get a frost tint |
| C03.crack | armour-crack mark on the Brute or Boss |
| C03.slam | camera shake, cracked-floor decal, stun stars on a Grunt, a weak mark on a boss |
| C04.rend | red bleed drips on the target |
| C04.pair | the other fang glows (the next shot is a crit) |
| C04.orbit | both fangs orbit the die, then strike the listed victims in order |
| C05.mark | red marker over the target while `weak` lasts (about 4 s) |
| C05.last | glowing arrow at the enemy named in `Tg` as it passes 75% of the lane |
| C05.pierce | the arrow passes through the listed victims behind the target |

**Risks.** The starter Commons now gain power from pip 3 (numbers are first guesses: `Movesets.Tags`); the headless sim gives the same result as before at a normal enemy HP (the decks die before pip 3), so tune with `hpMul` jobs. Auto Ultimate changes what a pip-7 C01 / C03 does without input; specs that place a pip-7 C03 set `state.autoUlt = "Off"`.

---

## 8. Evolution implementation (2026-12-15)

Built headless and in specs (`tests/luau/evolution.spec.luau`, `moveset.spec.luau`, `pipabilities.spec.luau`); **nothing is verified in Studio**. Evolution is **off**: `Balance.Evolution.Enabled = false` (the `EvolveDie` remote answers `ComingSoon` and spends nothing).

**Rulings** (the docs left these open; owner may change any number in `Config/Balance.luau`):

| Question | Ruling |
|---|---|
| Who evolves | Legendary, Mythic, Secret only. One stage for all; a second stage for `L01, M01, M02, S01, S02` (`Shared/PipTiers.SecondEvo`, open question 8 default). Stage 2 needs stage 1. |
| Trigger | A lobby action (`EvolveDie` remote, `Rules/Evolution.Evolve`), never in a match. The die must be at its rarity's **top level** (`Progression.MaxLevel`), so evolving is the capstone after levelling. |
| Cost | World materials only (no Gold). `Balance.Evolution.Cost[rarity][stage] = {Tier, Amount}`: Legendary 10 of tier 3 then 20 of tier 4; Mythic 15 of tier 4 then 25 of tier 5; Secret 20 then 40 of tier 5. A tier's material may come from **either world** (Dice Kingdom `DkMat<t>` is spent first, then Frost Peaks `FpMat<t>`), so World 2 is not a hard gate. |
| What it changes | An **Evo row** on top of pip 7: it applies only while the die is at pip 7 *and* evolved. Move data marks it `evo = 1|2` with `pip = 7`; a die with no moveset yet gets the placeholder `PipTiers.Evo` bonus (+15% damage, +8% attack speed per stage). Rows never replace earlier rows. |
| Profile | `Dice[id].Evo` = 0/nil, 1 or 2 (schema **v20**; the old never-set `Evolved` flag migrates to `Evo = 1`; stages above the die's maximum are dropped on load). |
| Match | `Match.SetEvo(state, seat, stages)` from `Evolution.Stages(profile)` at match start (Solo and Co-op). **A Duel ignores evolution** (level 1, no traits, fairness, same as traits). The stage lives on the seat (`seat.evo[typeId]`), so a merge keeps it. |
| Snapshot | `State.Moves` rows (see section 9) carry `Evo` per deck die; `Meta.Dice[i].Evo` carries the profile stage. |
| Bag | `PipAbilities.rows(id)` appends one `EVO` row (two, `EVO 1` / `EVO 2`, for second-evolution dice) after the pip 7 row, drawn with the existing gold star. No Bag code changed (the renderer is generic). No Evolve button yet. |

## 9. Pip rows for all 43 dice (placeholder), snapshot and UI

- **Placeholder tiers.** `Shared/PipTiers` holds one table of generic rows: pip 3 = +6% damage; pip 5 = +8% damage, +4% attack speed; pip 7 = +10% damage, +6% attack speed (cumulative: +24% / +10% at pip 7). Every row has `placeholder = true`. `Moveset.Bonus(seat, die)` returns them for any die **with no `Config/Movesets` entry**; `Match.attack` multiplies the class damage and adds the speed. A die with an entry (C01-C05, M01, S02, later all 43) gets nothing extra and runs only its own moves; an entry with no Evo data keeps only the placeholder Evo bonus. The placeholder applies to none once all 43 dice have entries (`tests/luau/piptext.spec.luau` lists the dice still on it). The texts in `Shared/PipAbilities` for non-pilot dice are generated from the same table (`PipTiers.Text`), and a spec checks every die's rows against it. To replace a die: add its `Movesets.Dice` entry and hand-write its four texts like C01.
- **Snapshot.** `State.Moves` (Playing only) = `Moveset.View` rows for every deck die: `{Id, Pip, Tier (rows on 0..3), Evo, Tap, TapPip, CdLeft, ReadyAt (sim time), CdTotal, Charge, Max, Need, Meters = {{Key, Value, Max}}}`. A snapshot is pushed when a tap move fires or a meter changes.
- **Hud.** Each power-up slot got three tier dots (Pip 3+ / 5+ / 7, left edge, lit for the highest copy), a gold star once evolved, and a round **tap button** (top right, 56 design px) with a radial ring: cooling (ring fills), charging (cyan ring = Charge / Need), ready (full ring, bright), locked (dim star below the tap pip). Logic is `HudLogic.castInfo` / `tierDots` (specs), the view is `Controllers/CastButton.luau`; a tap calls `NetClient.Request("Cast", id)`. Same layout on phone and desktop (slot design px under the Hud's root scale). Toasts for `NotReady`, `Cooldown`, `NoTarget`, `NotCastable`.
- **Settings.** `autoUltimate` ("Auto Ultimate": Default / On / Off) moved from the HIDDEN tab to **GAMEPLAY**, so the existing select row draws it.
- **Simulator.** `tools/sim/search.spec.luau` accepts a job field `evo = {L01 = 2}`; the placeholder tiers need no change. Evolution only matters once a die reaches pip 7 (the sim bots rarely do with a mixed deck).

## 10. Not done

- The Bag has no **Evolve button** or material counts, and the Hud panel shows icons only (no stat sheet). Materials still drop only from Story stages (`Stages.Material`); no other mode drops them.
- No per-die Evo moves exist (only the placeholder stat row); per-die content, Evo 2 effects and VFX are the next content phase.
- Class-specific placeholder flavours (proc chance, range) were skipped: every die gets the same damage / speed rows.
- The engine pieces of the section 7 table are built (sections 11 and 13); `Moveset.View` live meter ticks between snapshots are not interpolated.
- Analytics events for evolution reuse `DieUpgrade`; no `Evolution` reason yet.

## 11. Phase 2 implementation status (2026-12-15)

Built headless and in specs (`tests/luau/moveset2.spec.luau`, 31 cases; `moveset.spec.luau` unchanged); **nothing is verified in Studio**. Engine `Rules/Moveset.luau` (events, effects, shadows), `Rules/MovesetDuel.luau` (pressure budget and Duel moves), data `Config/Movesets.luau` (new tags `pct`, `share`, `frac`, `mp`, and the `Pressure` budget constants), texts in `Shared/PipAbilities.luau`, statuses in `Rules/StatusStamps` / `Shared/EnemyStatus` / `Shared/StatusIcons`.

| Piece | Status |
|---|---|
| Hooks | `Moveset.Fire(env, state, event, seat, {enemy, cell})`, called by `Match` at: `Wave` (startWave), `Clear` (the clear block), `Spawn` (each spawned enemy; `kinds = {Boss=true}` is the boss-spawn trigger), `Leak` (breach loop, after the leaver is removed), `KillA` (deaths loop, once per dead enemy, seat = the lane), `Summon`, `MergeA`, `PU` (the `Try*` actions). `Match.Fire` fires one by hand (specs, admin). Crit, Lane, Kill, Nth, Atk, Cd, Tap were already built (section 7). **Later (section 13):** `Merged`, `Ally`, `Opp`; `T-BOSS` is `Spawn` + `kinds`. |
| Counters and gates | Every event counts with `every` and `phase` (fires when count % every == phase % every; M01 blue / red are the two parities of `Nth every 2`). `cooldown` may be seconds (S02 Leak = 30). Window stamps: `after = {id, within, consume}` (a per-die stamp of when a move last fired; M01 purple needs the blue shot within 2 s), `window = "arise"` (a seat meter that holds an end time). |
| Effects | `PctCur`, `PctMax` (bosses x `bossMul`), `Gather` (spawnAt edit like a rewind, bosses never move, at most `maxShift` studs), `Shadow`, `Arise` + `ShadowHit`, `MP` (to you or `mate`), `Boon` (teammate attack speed), `PipUp` (teammate pips), Duel `DLock`, `DPipDown`, `DGrunts`, `DSilence`, `DDrain`, `DHaste`, `DSwap`. Any effect may carry `evo = 1|2`. |
| Shadows | **Board-free** (a deviation from the framework's `die.expiresAt`): `seat.shadows` = `{id, owner, type, mul, untilWave, nextAt}` ticked by `Moveset.Tick`. A shadow is a pip-1 copy of the seat's strongest type that hits the front enemy at `mul` of that die's hit; it never takes a cell, can never merge, be copied (E02), cast, or disturb Singularity / aura / row rules, so no board scanner needed a change. Cap and lifetime from the `Shadow` effect (S02: 3 for one wave; Evo 1: 6 for 3 waves). `Clear` expires them. |
| Silence | `seat.silencedUntil`: the seat's Moveset moves and taps stop (Cast answers `Cooldown`), `Abilities.Timers` is skipped; base attacks and on-hit perks continue. |
| Co-op help | `Boon`, `PipUp`, `MP{mate}` reach the teammate only, are positive only, one boon of a name at a time (the strongest wins, never stacks), and fall back to your own seat in Solo. They do nothing in a Duel. |
| Duel pressure | See 5.3. Budget in `MovesetDuel.Allow`: per seat meter (+1 per move taken, -0.15 / s, halving at 3), 3 s immunity per kind after the move ends, timed uptime at most 30% of any 10 s (`Movesets.Pressure`). No move deals life damage (a spec lists the effect names), removes a die, stacks on a locked die, or drains MP below one summon. Enemy speed pressure is `enemy.rush` read by `refreshSpeed`, capped at +50%. |
| Statuses | `enemy.weak` and `enemy.stunUntil` now stamp `Wk` / `Sn` on the H record; the strip has ids `weak` and `stun` (stun is second in priority), icons in `StatusIcons` with `Image = ""` (a coloured chip with glyph WK / ST until art is uploaded). |
| M01 Twin Void | Built: 3+ `gather` (blue, odd shots: Gather zone, small) and `red` (even shots: Dmg on the target, high); 5+ `purple` (a red shot within 2 s of blue: zone, high); 7 `collapse` (Tap, ult cooldown, auto at 8 enemies or a boss: PctMax med to all, boss x0.1); Evo 1: the collapse first gathers the whole lane; Evo 2: Duel speed pressure on their lane. |
| S02 Doom Crown | Built: 3+ `doom` (Leak, once per 30 s: PctCur med to all, boss quarter); 5+ `raise` (KillA every 5th: a shadow); 7 `arise` (Tap, ult: window `long`) and `army` (KillA while the window is open: a shadow hits the front for a `med` share of the dead enemy's MAX hp; its own kill never chains); Evo 1: shadows last 3 waves, cap 6; Evo 2: Duel, each kill during Arise sends a Grunt at half HP into their lane (through the budget). |

**Risks and open decisions.** (1) Every number is a first-guess tag. M01's red shot and purple blast scale from the shot that triggered them, which already includes Singularity (x10) while it is the lone M01, so `high` is large; tune with `hpMul` sim jobs (`M` lines carry per-move counts and damage). (2) **A Duel ignores evolution** (section 8), so the two Evo 2 Duel effects never run in a real match until the owner lets Evo count in a Duel; the engine and specs support them. (3) Gather pulls toward the group center, so enemies ahead of the center are pushed back (a small rewind) and enemies behind move forward; `maxShift` bounds it. (4) The client has no shadow, Gather, `Pr` or silence visuals yet, and the board snapshot does not list shadows (the contract below is all it gets). (5) A killing blow by an Arise shadow still pays MP and counts as a kill for the lane, but fires no second `KillA`. (6) The sim bot never taps: Auto Ultimate casts for it (Solo / Co-op).

## 12. Mv marker contract

Every move that fires adds one record to `out.F` (the same array the shot records use). A move record always has `Id = 0` (it is not a shot: no projectile, no damage number), so a client reads `rec.Mv ~= nil`.

| Field | Meaning |
|---|---|
| `Mv` | `"<DieId>.<moveId>"`, e.g. `"M01.gather"`, `"S02.army"` |
| `Type`, `Cell`, `Seat` | the die type, its board cell (nil for shadow records), the seat index that owns it |
| `Ids` | up to 12 enemy ids the move hurt or moved (in order); `Tg` = the trigger's enemy id (the shot's target, the enemy that died, spawned, leaked or crossed) |
| `Mt` | copy of the die type's seat meters (e.g. `{mana = 7}`; S02: `{arise = <end clock time>}`) |
| `Damage` | 0 on a normal move marker; the hit damage on a shadow hit |
| `Gt = {At, Count}` | `Gather`: the lane distance the group was pulled toward and how many moved (they also carry the Pull status and an updated `SpawnAt` in the H record) |
| `Sh = {Id, Type, Wave, Count}` | `Shadow` created: its id, the die type it copies, the last wave it fights in, the seat's shadow count. On `shadowHit` and `fade` markers `Sh = {Id, Type}` |
| `Pr = {Kind, Seat, Secs, Scale, Cells, Count, Mp}` | a Duel pressure move: `Kind` Lock / PipDown / Grunts / Silence / Drain / Haste / Swap, the victim seat, the allowed seconds, the budget scale (1 or 0.5), the affected cells (Lock, PipDown, Swap), `Count` (Grunts sent), `Mp` (drained) |

Marker names and beats for the Phase 2 dice (other pilot names are in section 7):

| Mv | Beat |
|---|---|
| M01.gather | blue orb pulls the enemies in `Ids` toward lane distance `Gt.At` (a short suck-in line) |
| M01.red | red orb detonates on `Tg` |
| M01.purple | the two orbs touch: a purple ring burst on `Tg`, hurting `Ids` |
| M01.collapse | the orbs merge into one beam along the whole lane; with `Gt` (Evo 1) every enemy is dragged together first; with `Pr.Kind == "Haste"` (Evo 2, Duel) the beam continues into the opponent lane |
| S02.doom | black-purple corona, a pulse hits every enemy in `Ids` (a life was lost, `Tg` = the leaver) |
| S02.raise | a hand rises from the floor and a shadow kneels beside the crown (`Sh`: type, last wave) |
| S02.arise | the crown flares for the whole window (`Mt.arise` = its end) |
| S02.army | a shadow of the dead enemy `Tg` slashes the front enemy in `Ids` (and, in a Duel with `Pr.Kind == "Grunts"`, a copy walks into the opponent lane) |
| S02.shadowHit | `Type "S02"`, `Sh.Id` shadow strikes `Tg` for `Damage` (a pip-1 attack look of `Sh.Type`) |
| S02.fade | the shadow `Sh.Id` dissolves (its wave ended) |

Status icons: `Wk` (weak until) and `Sn` (stun until) are on the enemy's H record (`Shared/EnemyStatus`); nothing else is needed to draw them.

## 13. Phase 3: complete vocabulary (2026-12-15)

Built headless and in specs (`tests/luau/moveset3.spec.luau`, `piptext.spec.luau`); **nothing is verified in Studio**. Field reference, units and examples: [MOVESET_AUTHORING.md](MOVESET_AUTHORING.md). Engine `Rules/Moveset.luau` + `Rules/MovesetFx.luau`, data `Shared/Movesets/<Rarity>.luau` (moved from `Server/Config`, which re-exports it), pip text `Shared/PipText.luau` + `Shared/PipAbilities/`.

**Gap list (framework per-die Uses lines against the engine) and what closed it.**

| Framework id | Phase 3 |
|---|---|
| T-MERGED | trigger `Merged` (consumed die snapshot, acts on the result) |
| T-ALLY, T-OPP | triggers `Ally`, `Opp` with `of = Summon / MergeA / KillA / PU / Cast` |
| T-COND, T-STREAK | filters `when = {Row, Col, Board, Types, Alone}`, `streak = n`; T-BOSS = `Spawn` + `kinds` |
| chance gates | filter `chance` (seeded) |
| S-TRAIL | effect `Zone` (ticked ground zones: damage, slow, cap per seat) |
| T-TAP 2-step | `pick = Enemy / Cell / Cells / Row`, server-validated; the `Cast` remote takes an optional second argument |
| ST-FREEZE, ST-ROOT, ST-SEAL, ST-LINK, ST-CURSE, E-EXEC | effects `Freeze Root Seal Link Curse Exec` (Curse is the damage-taken amp, with an optional stored echo) |
| ST-BURN, ST-POISON | `Burn`, `Poison` (Bleed with their status icon) |
| E-PULL | `Pull`; E-GATHER already built |
| E-EMP, E-HASTE (B-NEI / ROW / ALL / RAND), ST-RECOIL | `Emp`, `Haste.who`, `Recoil` |
| E-REFUND, E-FREE, E-DISC, E-LIFE+ | `MP` (refund), `Free`, Passive `pu`, `Life` |
| E-PIP+, E-SPAWN, E-SWAP, E-ROTATE, E-MORPH / E-COPY, E-WILD | `Pip`, `Spawn`, `Swap`, `Rotate`, `Morph`, `Wild` |
| E-ECHO of a special, Reset of timers | `Mimic`, `Reset` |
| E-VOLLEY, E-SPLASH, S-CHAIN, S-BEHIND, E-PIERCE | `Dmg` count, `Zone` shape, new shapes `Chain`, `Behind` (+ `over`), `Pick`, `Linked` |
| permanent stat rows (L03-L06 style) | `on = "Passive"` rows with `who`, `when`, `vs`, `pu` |
| pip 7 capstone | `capstone = {scale, moves}`: scales every earlier row at pip 7 |
| Duel tap bot | `Rules/Bot` turns Auto Ultimate on for its seat |

**Not built (needs more than data or the server).** Client visuals and UI: a pick UI for the tap button (the server validates a pick; the button still sends none), zone / link / curse visuals and status icons for Root, Seal, Link, Curse; `Mimic` copies only moves of adjacent dice; `Morph` reverts by time only; MP-income passives (L11 "pays 5% extra" style) stay in `Config/NewDice`; `E-LIFE+` is not reachable by Duel pressure. Both Match.Step and `Moveset.Tick` remain deterministic (own rng stream `state.moveRng`); the Duel griefing budget is unchanged and no Phase 3 effect reaches the opponent.

**Markers added** (section 12): `Cl` cells, `Sw`, `Zn` (+ `zoneEnd`), `Mo`.

## 14. World 1 movesets R03 / E02 / E03 / L01 / L02 / M01 / S03 (2026-12-16): engine additions

Data in `Shared/Movesets/{Rare,Epic,Legendary,Mythic,Secret}.luau`, design and balance in [DICE_MOVESETS_W1_NEW.md](DICE_MOVESETS_W1_NEW.md), spec `tests/luau/moveset_w1_new.spec.luau` (headless only, nothing run in Studio). Five small additions, none changes an existing die (every default is the old behaviour):

| Addition | Where | Use |
|---|---|---|
| `Weak.bossMul` (default 1) | `FX.Weak` | the Weak amount on a Boss is multiplied by it (Dread: +15%, boss +7.5%) |
| `when = { Weakened = true }` | `More.Cond` | the trigger's target has a running Weak (Dread contagion) |
| `when = { Held = true }` | `More.Cond` | the trigger's target is frozen / stunned / held (Effigy tribute) |
| `to = "crosser"` | `recipients` | an effect on the enemy that crossed a `Lane` move's `at` (a Lane move has no `target`; the default recipient is nil there, which is why `E07.rescue`'s default-target Pull does nothing, see the design note) |
| `weakened = true` on an effect | `recipients` | keeps only the enemies that currently carry a Weak (`to = "all"` + `weakened`: Dread terror, Dread raise at Evo) |

Engine facts verified while writing them: `Pierce` and every `Dmg` shape fill `victims`, but a move only sees the victims of its OWN effects (a separate row's `to = "victims"` is empty); `Dmg shape = "Behind"` is `Pierce` that the capstone scale reaches (`Pierce.mul` is not a tagged number, `count` is); the capstone scale applies only to rows below pip 7 (signature rows carry their final numbers); `scale.cd` is read by Tap casts of rows below pip 7 only, so it never shortens a `Cd` period; `Emp who = "Mate"` is the OWN board in Solo (no-op in a Duel); a `Hit` row runs after the die's own slow is applied.

## 15. World 1 leftovers R04 / S04 and World 2 dice (2026-12-16): engine facts

Data in `Shared/Movesets/{Common,Rare,Epic,Legendary,Mythic,Secret}.luau`, design and deviations in [DICE_MOVESETS_W1_EXTRA.md](DICE_MOVESETS_W1_EXTRA.md) and [DICE_MOVESETS_W2_NEW.md](DICE_MOVESETS_W2_NEW.md), specs `tests/luau/moveset_w1_extra.spec.luau` and `tests/luau/moveset_w2_new.spec.luau` (headless only, nothing run in Studio). **No new primitive.** One engine fix:

| Fix | Where | Effect |
|---|---|---|
| default recipient is `ctx.target or ctx.enemy` | `recipients` in `Rules/Moveset` | a `Lane` move has no `target` but has `enemy` (the crosser), so an effect with no `to` now acts on the crosser. Only `E07.rescue` (Pull) used that path; it never landed before. Event moves (`Spawn`, `Leak`, `KillA`, ...) set both fields to the same enemy, so nothing else moves. |

Engine facts verified while writing them (add to those of section 14): `KillA` + `when = { Burning = true }` reads the DEAD target and works (the burn dot is not cleared on death); `Pierce` fills `victims` but never contains the shot's own target (a move that burns "everything it hits" needs one `Burn` on the target and one `to = "victims"`); a hit's `ctx.amount` already carries the die's passive damage (so a move's `mul` of it is of the boosted hit at pip 5+, while Tap `ref` rows use the plain base); `cascade` with only two entries is valid (a third entry of 0 would still chip 1 hp); capstone `scale.count` on a `count = 1` row doubles it (1.5 rounds to 2), so a design that wants three heads must not scale `count`; `scale.cd` is inert for `Cd` and `Atk` periods; `Atk` / `Nth` `every` counts attacks / shots (a multi-shot die counts every shot for `Nth`); `Lane` moves keep a crosser pending while their `cooldown` runs (it fires when the cooldown ends); Auto Ultimate casts before the dice shoot in a `Match.Step` (a spec that needs a die's own killing blow turns it off); an auto cast of a `need` Tap is tried every tick and ignored while `NotReady`; `Curse` pays its stored share at the end through `Match.Step`; `Emp` is strongest-wins per die (a Tap `Emp` replaces a weaker running one and does not restore it).

## 16. World 3 and World 4 dice, E11 / L07 rewrites (2026-12-16): engine changes

Data and specs: [DICE_MOVESETS_W3_NEW.md](DICE_MOVESETS_W3_NEW.md) section 8, [DICE_MOVESETS_W4_NEW.md](DICE_MOVESETS_W4_NEW.md) sections 1a and 9, `tests/luau/moveset_w3_new.spec.luau`, `tests/luau/moveset_w4_new.spec.luau`. Headless only.

| Change | Where | Effect |
|---|---|---|
| `Haste who = "Self"` optional `slot = "<name>"` | `FX.Haste`, `Moveset.Speed` | a named slot keeps its own stacks and timer; `Speed` sums the default slot and every named slot. Without `slot` nothing changes (one shared slot per die, last write wins). Used by C11, E12, L06, M03 |
| MP payment that can fail (W4-N1) | `FX.MP`, `run`, `Moveset.Cast` | a negative `MP cost` that cannot be paid sets `ctx.aborted`: the rest of the move and its marker are skipped and `Cast` returns `false, "NotReady"` with no cooldown spent. A gain never aborts. R16 |
| `FX.MP` rounds to whole MP | `FX.MP` | `Economy.TryChange` rejects non-integers, so a 0.15-summon gain was silently dropped (S01 `tithe`) |
| `Curse` keeps the larger `store` | `FX.Curse` | a second curse on a cursed enemy raises `store` (was ignored). R10 `grudge` / `omen`, C20 |
| `Emp who = "Trig"` for a Tap pick | `More.Dice` | with no trigger cell it uses the picked cells (R15 `encore`) |
| `Swap` updates `ctx.cell` | `FX.Swap` | later effects of the move (neighbours, row) read the die's NEW cell |

Engine facts verified: a `Cd` move has no shot target (`Dmg Zone` / `Behind` / `Chain` do nothing; use `Zone`, `All`, `Strong`, `Rand`, `Front`, `to = ...`); a `Wave` effect cannot reach enemies (none have spawned); a Tap with `pick = "Enemy"` has no `ctx.target`, so a blast is a `Zone at = "Pick"`; `Dmg` with `count > 1` on `Front` / `Strong` hits the same enemy each time; signature (capstone) rows are never scaled; `Reset` re-arms `Cd` moves only; `Pierce` never contains the target.
