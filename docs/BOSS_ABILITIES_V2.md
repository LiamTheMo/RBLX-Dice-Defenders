# Boss abilities V2 (12 bosses, 4 worlds)

Status 2026-12-15: server rules, data, specs and placeholder client visuals are built; **nothing is verified in Studio** (see section 7). Bosses are not tied to abilities: every boss runs a **kit** (`src/shared/BossKits.luau`, phases of ability ids) and every ability is an entry of the **library** (`src/shared/BossAbilityLib.luau`). How to change them: [BOSS_ABILITY_AUTHORING.md](BOSS_ABILITY_AUTHORING.md). Original homages only (no licensed names). Boss looks and names: [ENEMY_ROSTER_V2.md](_archive/ENEMY_ROSTER_V2.md), [WORLD_REPLACEMENT.md](WORLD_REPLACEMENT.md).

## 1. Model in one page

- **Variants vs kits.** `Bosses.ByWorld[w]` still rolls one of three *variant ids* per world (`Bosses.Roll`, unchanged and deterministic; they key the HUD, walk, portrait, model and the three drop cutscenes). The ability set is `BossKits.Assign[world][variant]` = a kit name. World 3 and 4 reuse the six variant ids with their own kits. A look (`Worlds.luau`, field `Ability` = the variant) can be paired with any set by editing one line of `Assign`.
- **Phases.** A kit has 3 phases at 0 / 34 / 67 percent of the boss's life used (full HP, below 66%, below 33%). Phase 1 is always the boss's *signature* ability alone (the six migrated abilities, unchanged, so the first third of every boss fight plays like before). Later phases cycle their ability list in order and cast faster (`Interval`). **Solo / Co-op: HP lost. Duel: the clock** (`DuelSpan` 50 s of boss life), so both lanes, whose bosses have different HP, always cast the same ability at the same time with the same seed (`runId`, boss number).
- **Casts.** Each ability has its own telegraph: `CastAt` (the boss stops walking this long before the effect) and `ClipSeconds` (total hold). Ordinary abilities hold 1.8 to 2.3 s; abilities with a *cancel object* hold 3 to 4.8 s so a player can run to it.
- **Effect primitives (ops).** An ability is an ordered list of ops: `Portal Lock Shuffle Shield Pillar Dive` (the six migrated) and `Summon Heal Haste ShieldAura Silence Swap Stun BossHit Sp Cleanse` (new, `Rules/BossPrims`). `Silence` = a die cannot fire for N seconds (the timed lock the board already draws). `Shuffle Mode = "Down"` is a pure pip knock-down. **Every pip knock-down (Mark strikes, Shuffle Down) goes through `BossPrims.LowerPips`: a die above 1 pip loses the pips (never below 1), a die already at 1 pip is removed from the board** (cell empty; the strike / shuffle record says so: `Removed = true` on a Mark strike, `Pips = 0` in a Shuffle result). No op deals life damage to a player or drains MP; Silence, Slow and Swap never remove a die.
- **Duel rules.** Boss effects hit the board and lane of the boss's own seat only (the lane's owner), identical on both lanes, so there is no cross-lane griefing and no use of the opponent pressure meter (`MovesetDuel.Allow`, 5.3 of MOVESET_FRAMEWORK). Extra Duel caps: silence and object lifetimes x0.7, at most 6 boss-silenced dice per seat at once. In Co-op each seat's boss hits that seat; rewards (`Sp`) go to both players; either player's swing breaks an object.
- **Co-op / Solo** are otherwise identical; a weapon swing (`Rules/WeaponHit`) breaks objects in reach.

## 2. Breakable objects (what the player runs to)

The weapon hit test (the mechanic of the Goblin King portal, Hammer Lock and Whiteout Pillar) now also hits generic **boss objects** (`state.objects`, `BossPrims`). Two modes, three anchors:

| Mode | When it spawns | Break it and | Leave it and |
|---|---|---|---|
| `Cancel` | at the windup | the ability is **cancelled** (A record `Info.Cancelled`) and `OnBreak` rewards run | it is consumed at the cast and the ability lands |
| `Persist` | at the cast | the sealed dice are freed at once, `OnBreak` rewards run | it expires after `Seconds`, the seal lapses and `OnExpire` penalties run |

Anchors: `Route` (on the lane, 4.5 studs ahead of the boss; players reach it from the board edge with the usual boss-target slack), `Cell` (on a sealed die), `Socket` (one of the 3 courtyard pavers per seat, shared with the Whiteout Pillars, so the player must leave the board to reach it). Hit counts use the equipped weapon hit (same as portals): 3 to 5 hits. A dead or breached boss removes its objects silently and frees its dice (no penalty).

| Kind (placeholder shape) | Used by | Hits | Mode / anchor | Reward when broken | Penalty if not |
|---|---|---|---|---|---|
| RuneAnchor | Gate Bulwark (W1) | 4 | Cancel, Socket | 3% boss HP, 15 MP | shield on the boss and the lane |
| IceCrystal | Frost Seal (W1) | 4 | Persist 10 s, Cell | frees 4 dice, 3% boss HP | lane speed x1.3 for 4 s |
| Banner | War Banner (W1) | 3 | Cancel, Socket | boss stunned 2 s, 20 MP | lane speed x1.5 for 6 s |
| Ribbon | Ribbon Bind (W2) | 3 | Persist 9 s, Cell | frees dice, 10 MP | lane heals 4% |
| DrumSkin | Drum Roll (W2) | 4 | Cancel, Socket | boss stunned 1.5 s, 3% boss HP | lane speed x1.5 for 5 s |
| Thread | Web Trap (W2) | 3 | Persist 8 s, Cell | frees dice, 10 MP | 2 Runners spawn |
| CocoonThread | Cocoon Weave (W2) | 5 | Cancel, Route | 4% boss HP | boss shield +20% (cap 30%) |
| HairKnot | Hair Snare (W3) | 3 | Persist 9 s, Cell | frees dice, 4% boss HP | 2 dice lose a pip |
| TollLantern | Ember Toll (W3) | 4 | Persist 7 s, Socket | lifts the brands, 3% boss HP, 10 MP | the 2 branded dice lose a pip |
| SpiralCoin | Tunnel Howl (W3) | 5 | Cancel, Route | boss stunned 2.5 s, 4% boss HP | 4 dice silenced 5 s, 2 Runners |
| PhantomHat | Hat Trick (W3) | 4 | Persist 9 s, Socket | frees dice, 3% boss HP, 10 MP | 2 dice lose a pip |
| HexBrooch | Grand Finale (W3) | 5 | Cancel, Route | boss stunned 2.5 s, 4% boss HP | 4 dice slowed 6 s, lane speed x1.35 for 5 s |
| FateEye | Fate Spiral (W3) | 4 | Persist 6 s, Cell | lifts the marks, 3% boss HP | the 3 marked dice lose a pip |
| VoidCore | Singularity (W3) | 5 | Cancel, Socket | boss stunned 2.5 s, 4% boss HP | 3 pairs of dice swapped, 3 silenced 5 s |
| BarrierTalisman | Domain Barrier (W4) | 5 | Persist 12 s, Socket | frees 5 dice, 5% boss HP | lane speed x1.3 for 6 s |
| Vent | Magma Vent (W4) | 4 | Persist 10 s, Cell | frees dice | 2 dice lose a pip |
| CoolingRune | Eruption (W4) | 5 | Cancel, Socket | 20 MP, 3% boss HP | 4 dice lose 1 to 2 pips |
| Root | Root Bind (W4) | 3 | Persist 9 s, Cell | frees dice, 10 MP | lane heals 5% |
| FlowerBud | Bloom (W4) | 3 | Cancel, Route | 5% boss HP, 15 MP | lane heals 30% |
| EggSac | Brood Sac (W1) | 4 | Persist 9 s, Route | 3% boss HP, 15 MP | 2 Runners hatch |
| Chrysalis | Chrysalis (W1) | 6 | Persist 10 s, Route | stops the boss regeneration, 3% boss HP, 15 MP | the boss heals 2% max HP per second |
| GravityRune | Gravity Hymn (W1) | 3 | Persist 8 s, Cell | frees 4 slowed dice, 3% boss HP | lane speed x1.25 for 3 s |
| RitualTotem | War Chant (W1) | 4 | Persist 8 s, Socket | ends the chant, boss stunned 2 s, 15 MP | lane takes 40% less damage and runs x1.3 |
| MeteorCore | Hellfire Meteor (W1) | 5 | Persist 2.5 s, Route | cancels the strike, 4% boss HP, 20 MP | 4 marked dice lose a pip |
| ParrySword | Parry Stance (W1) | 4 | Persist 6 s, Socket | ends the stance, boss stunned 2 s, 15 MP | boss takes 25% damage and reflects stuns |
| OathSeal | Vow Mark (W1) | 4 | Persist 7 s, Cell | clears the mark, 3% boss HP, 10 MP | the top die loses 2 pips |

Counterplay in every case: the telegraph (ring at the boss's feet for the whole windup, the object's counter "Hits n/m") tells the player what to break and how long they have; rewards are small and never decide a run alone; a missed object costs time, not lives.

### When the boss dies: `KeepAfterBossDeath`

Every object spec carries `KeepAfterBossDeath` (resolved in `BossAbilityLib.A()`; set it explicitly to override). Default: **true** for a Persist object, **false** for a Cancel object (its cast never comes) and for a Persist object whose ability is boss-only (its Ops contain `Regen`, or a `Ward` with `Self`). `BossKits.Validate` requires a boolean and rejects `true` on Cancel.

A boss that is *dead* (hp <= 0) keeps its kept objects: they still expire (OnExpire runs), can still be hit (OnBreak runs, the dice are freed), seals / slows / marks / allies' wards tied to them continue, and the client keeps drawing them (`Info.Keep`). Ops that target the boss are no-ops on a dead boss (`BossHit`, `Stun`: no revive, no second kill credit); rewards (`Sp`, `Cleanse`) pay as normal; `Summon` / `Heal` / `Haste` use `ctx.dist` (the object's own spot on a Route anchor, else where the boss fell) instead of the dead boss's clock. A boss that leaves by *breaching* still takes every object with it. Wave flow: summons are `summoned` (never hold a wave open); a final-wave kill ends the match and clears everything.

| Ability (object) | Mode | Keep | Reason |
|---|---|---|---|
| BroodSac (EggSac) | Persist | yes | eggs still hatch on expiry unless broken; the sac does not need the boss |
| FrostSeal (IceCrystal), GravityHymn (GravityRune), RibbonBind (Ribbon), WebTrap (Thread), HairSnare (HairKnot), EmberToll (TollLantern), HatTrick (PhantomHat), FateSpiral (FateEye), DomainBarrier (BarrierTalisman), MagmaVent (Vent), RootBind (Root) | Persist | yes | a seal / slow on dice: freed by break or timeout; OnExpire effects (Haste, Heal, Summon) act on the lane |
| VowMark (OathSeal), HellfireMeteor (MeteorCore) | Persist | yes | the cast mark still strikes unless its seal is broken |
| WarChant (RitualTotem) | Persist | yes | the ward / rush on allies stays until the totem breaks or times out |
| Chrysalis (Chrysalis) | Persist | no | Regen only heals the boss: nothing to heal when dead |
| ParryStance (ParrySword) | Persist | no | the boss's own guard (quarter damage + reflect) |
| GateBulwark, WarBanner, DrumRoll, CocoonWeave, TunnelHowl, GrandFinale, Singularity, Eruption, Bloom | Cancel | no | the channel is cancelled with the boss: the cast never comes; dice freed |

Known gap (not new): the legacy `Shuffle` op in an `OnExpire` list is ignored by `Prims.Run` (only Match runs legacy ops), so Talisman / Vent expiry does nothing; and the client does not rebuild standing objects on reconnect.

## 3. World 1, Rift Dungeon (Solo Leveling homage; looks W1B1 to W1B3)

**Current (2026-12-16):** World 1 runs the **King Ant** (W1B1, ant king, kit HiveSovereign, section 3.5), the **Mage Orc** (W1B2, high-orc shaman, kit HexWarlord, section 3.6) and the **Crimson Knight** (W1B3, section 3.4). Sections 3.1 to 3.3 describe the retired Rift Warden, Frost Matriarch and Orc Warlord kits: they stay defined in `BossKits` (unassigned) so their abilities (PortalSummon, HammerLock, the Frost and Orc sets) stay in the library for the retired-kit specs and for later reuse.

Look slots are unchanged (variant GoblinKing / CursedKing / CourtJester); names follow ENEMY_ROSTER_V2: **Rift Warden** (kit RiftWarden), **Frost Matriarch** (FrostMatriarch, replaces the Umbral Sovereign slot), **Orc Warlord** (OrcWarlord, replaces Rift Hydra; superseded 2026-12-16 by the **Crimson Knight** kit, section 3.4). `Worlds.luau` and `Bosses.Info` still carry the old display names and model keys; renaming is an art/owner step (section 8).

### 3.1 Rift Warden (double-dungeon gate guardian) - gates, wards, knights
Kit: first cast 3 s, interval 14 s (11 s in phase 3).
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| PortalSummon (Rift Gate, migrated) | 1, 2, 3 | 1.0 / 1.8 s | opens a gate 4.5 studs ahead that spawns 3 Grunts + 1 fast one per cycle, each 10% stronger; 3 hits break it | lane |
| KnightMuster | 2, 3 | 1.0 / 1.8 s | 2 Grunts + 1 Runner at 150% HP walk out of the boss | lane |
| GateBulwark | 2, 3 | 3.0 / 3.8 s | boss shield +10% (cap 25%), lane within 14 studs shielded for 50% of their HP. Object RuneAnchor (cancel) | boss + lane |
| RiftSlam | 3 | 1.0 / 1.8 s | silences 2 random dice for 5 s | board |
VFX beats (Mv-style keys): `B.PortalSummon.windup` dark ring + coins (legacy), `.cast` portal opens (legacy PortalFx); `B.GateBulwark.windup` violet ring closes, `.object` rune anchor rises on a paver, `.break` shatter and shield drops, `.cancel` shell fizzles, `.cast` shell flashes; `B.KnightMuster.cast` three gate flashes at the boss's feet; `B.RiftSlam.cast` cyan crack under the dice.

### 3.2 Frost Matriarch (ice elf queen) - seals and shards
Kit: 3 s, 16 s (13 s in phase 3).
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| HammerLock (Frost Lock, migrated) | 1, 2, 3 | 1.0 / 1.8 s | locks 3 unlocked dice (max 6 per boss); 3 weapon hits break one | board |
| FrostSeal | 2, 3 | 1.2 / 2.0 s | seals the 4 highest-pip dice for 10 s; IceCrystal on the first one (Persist) | board |
| IceShards | 2, 3 | 1.0 / 1.8 s | 3 dice lose 1 pip (a die at 1 pip is removed) | board |
| WinterGuard | 3 | 1.0 / 1.8 s | lane within 16 studs shielded (40% HP) and healed 5% | lane |
VFX beats: `B.HammerLock.cast` padlock chains (legacy LockFx); `B.FrostSeal.windup` ice ring, `.cast` frost spreads over the 4 dice, `.object` crystal grows, `.break` crystal bursts and ice falls off, `.expire` ice cracks; `B.IceShards.cast` shards fall on 3 dice; `B.WinterGuard.cast` pale shell pulses on the lane.

### 3.3 Orc Warlord (orc horde and the Hive's ants) - war cries and swarms
Kit: 3 s, 12 s (10 s in phase 3).
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| DiceShuffle (War Dice, migrated) | 1, 2, 3 | 1.0 / 1.8 s | 5 dice go up or down 1 to 2 pips (a die left with none is removed) | board |
| WarBanner | 2, 3 | 3.0 / 3.8 s | lane speed x1.5 for 6 s. Object Banner (cancel, Socket, 3 hits) | lane |
| AxeCleave | 2, 3 | 1.0 / 1.8 s | silences the 2 highest-pip dice for 6 s | board |
| AntSwarm | 3 | 1.0 / 1.8 s | 4 Runners at 70% HP | lane |
VFX beats: `B.WarBanner.windup` red war cry ring, `.object` banner plants on a paver, `.break` banner tears and the boss staggers, `.cancel` cry dies, `.cast` red wave runs down the lane; `B.AxeCleave.cast` axe arc across the board; `B.AntSwarm.cast` ants pour from under the boss.

### 3.4 Crimson Knight (W1B3, rebuilt 2026-12-16) - a duellist: blade rush, armoured ranks, parry, vow
Variant CourtJester (`BossKits.Assign[1].CourtJester = "CrimsonKnight"`). Kit: 3 s, 12 s (10 s in phase 3). Ops used: Dive, Slash, Summon, Ward (+ Reflect), Mark, Haste, Shield. Fights as a duel: it strikes lines, answers your damage and singles out your best die.

| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| BladeRush | 1 (opener), 2, 3 | 1.0 / 1.8 s | the boss dashes 12% of the route and every die of ONE board row (5 cells) is silenced 4 s | lane, board |
| ShadowRanks | 1, 2 | 1.0 / 1.8 s | one armoured Brute knight at 200% HP walks out of the boss (a leak costs 2 lives like any Brute) | lane |
| ParryStance | 2 (opener), 3 | 1.0 / 1.8 s | for 6 s the boss takes 25% damage; every 3% of its life absorbed silences 1 die 4 s (max 4). Object ParrySword (Persist, Socket, 4 hits): breaking it ends the stance, stuns the boss 2 s, 15 MP | boss, board |
| VowMark | 3 (opener) | 1.2 / 2.0 s | marks the HIGHEST-pip die; in 7 s it loses 2 pips (a die at 1 pip is removed). Object OathSeal (Persist, Cell, 4 hits): break it to clear the mark, bite 3% boss HP, 10 MP | board |
| CrimsonFury | 3 | 1.0 / 1.8 s | enrage: lane x1.4 speed for 6 s and boss shield +8% (cap 30%) | lane, boss |

Phases: 1 = BladeRush, ShadowRanks; 2 = ParryStance, BladeRush, ShadowRanks; 3 = VowMark, ParryStance, BladeRush, CrimsonFury. Counterplay: tap-break the sword (a stance you ignore is a damage wall plus stuns), break the seal on your top die, thin the armoured knight. Per-ability VFX data: docs/BOSS_VFX_BRIEF_W1.md.

### 3.5 King Ant (W1B1, rebuilt 2026-12-16) - an attrition swarm: gales, brood sac, regrowth, updraft, devouring
Variant GoblinKing (`BossKits.Assign[1].GoblinKing = "HiveSovereign"`; World 3 keeps its own kit). Summons follow the halved-count / doubled-HP convention. Kit: 3 s, 12 s (10 s in phase 3). Ops used: Swap, Silence, Summon, Regen, Ward, Consume, Shield, Dive, Haste. The fight is a DPS race against healing, dodging and eaten ants.

| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| WingGale | 1 (opener) | 1.0 / 1.8 s | wing-beat gale: 2 pairs of dice swap cells and 2 random dice are silenced 4 s | board |
| BroodSac | 1, 2, 3 | 1.2 / 2.0 s | one Runner scout (240% HP) now, plus an EggSac (Persist, Route, 4 hits, 9 s): unbroken it hatches 2 Runners at 260% HP; broken = 3% boss HP, 15 MP and no hatch | lane |
| Chrysalis | 2 (opener), 3 | 1.5 / 2.3 s | regeneration: the boss heals 2% max HP per second for up to 10 s. Object Chrysalis (Persist, Route, 6 hits): breaking it stops the healing, bites 3% boss HP, 15 MP | boss |
| Updraft | 2, 3 | 1.0 / 1.8 s | every enemy of the lane except the boss is airborne for 2 s (takes no damage) and sprints x1.5 until 3 s after landing | lane |
| Devour | 3 | 1.0 / 1.8 s | eats up to 6 summoned ants of the lane (no MP / kill credit for you) and heals 4% max HP per ant, +6% shield (cap 30%) | boss, lane |
| HiveFrenzy | 3 (opener) | 1.0 / 1.8 s | the final rush: the boss lunges 15% of the route ahead and the lane moves x1.4 for 6 s | lane |

Phases: 1 = WingGale, BroodSac; 2 = Chrysalis, Updraft, BroodSac; 3 = HiveFrenzy, BroodSac, Devour, Updraft, Chrysalis. Counterplay: kill summons fast (Devour feeds on them), break the sac before it hatches, burst the boss or break the cocoon so regeneration stops, hold your burst during the updraft. Per-ability VFX data: docs/BOSS_VFX_BRIEF_W1.md.

### 3.6 Mage Orc (W1B2, rebuilt 2026-12-16) - a spellcaster that bends the board: gravity hymn, meteors, war chant
Variant CursedKing (`BossKits.Assign[1].CursedKing = "HexWarlord"`). Kit: 3 s, 12 s (10 s in phase 3). Ops used: Slow, Mark, Ward, Summon, Shield, ShieldAura, Haste (OnExpire). Never silences by itself: the pressure is slowed dice, falling pips and an armoured lane.

| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| GravityHymn | 1 (opener), 3 | 1.2 / 2.0 s | 4 random dice attack 50% slower for 8 s. Object GravityRune (Persist, Cell, 3 hits): breaking it frees them and bites 3% boss HP; unbroken = lane x1.25 speed for 3 s | board |
| RaiderCall | 1, 2 | 1.0 / 1.8 s | orc raiders: 1 Grunt + 1 Runner at 260% HP walk out of the boss | lane |
| HellfireMeteor | 2 (opener), 3 | 1.5 / 2.3 s | 4 random cells are marked; after 2.5 s their dice lose 1 pip (a die at 1 pip is removed). Object MeteorCore (Persist, Route, 5 hits, 2.5 s): breaking it cancels the strike, bites 4% boss HP, 20 MP | board |
| WarChant | 2, 3 (opener) | 1.5 / 2.3 s | for 8 s the lane (boss included) takes 40% less damage and its allies run x1.3. Object RitualTotem (Persist, Socket, 4 hits): breaking it ends the chant at once, stuns the boss 2 s, 15 MP | lane |
| HexBarrier | 3 | 1.0 / 1.8 s | barrier: boss shield +14% (cap 30%) and a 40% shield for the lane within 14 studs | boss, lane |

Phases: 1 = GravityHymn, RaiderCall; 2 = HellfireMeteor, WarChant, RaiderCall; 3 = WarChant, HellfireMeteor, HexBarrier, GravityHymn. Counterplay: break the rune / core / totem, kill raiders. Per-ability VFX data: docs/BOSS_VFX_BRIEF_W1.md.

### 3.7 New engine mechanics (2026-12-16, Rules/BossPrims.luau, specs in bossabilitylib.spec.luau)
| Op | Params | Effect |
|---|---|---|
| Regen | Pct (per second), Seconds | `boss.regen`: heals Pct x max HP per second until Seconds or until the cast's Persist object is gone (Duel Seconds x0.7) |
| Ward | Mul, Seconds, Radius, Self, Boss=false, Bind, Rush, Burst{Mul,Seconds}, Reflect{Per,Dice,Seconds,Max} | `enemy.ward`: damage taken x Mul (0 = airborne) read inside Match.damage; Bind = ends with the object; Rush = speed while it lasts; Burst = sprint ending 3 s after; Reflect = absorbed damage silences dice |
| Consume | Pct, Radius, Max | the boss eats summoned lane enemies (`consumed`: they die without MP, kills, or on-kill procs) and heals Pct per ant |
| Slow | Dice, Mul (max 0.75), Seconds, Pick, Seal | `die.bSlow / bSlowUntil`: the die's attack speed is lowered in Match.attack; a sealed slow ends when the object breaks |
| Mark | Dice, Delay, Pips, Pick | `state.marks`: dice marked now lose Pips (min 1; a die at 1 pip is removed) after Delay; Cleanse (breaking the object) clears them; a dead boss clears them |
| Slash | Line = "Row" / "Col", Seconds | silences every die of one board row (5) / column (3) within the per-seat cap of 6 |

Armoured summons need no new op: `Summon` with `Kinds = { "Brute" }` (Enemies.Kinds.Brute is armored).

## 4. World 2, Infinite Rooms (Demon Slayer homage; looks W2B1 to W2B3)
Variants AvalancheKing / BlizzardShaman / IceDragon. Names per roster: **Ribbon Queen** (RibbonQueen), **Drum Demon** (DrumDemon), **Silk Matriarch** (SilkMatriarch). Their legacy first-phase abilities keep their hand-made frost VFX until re-done.

### 4.1 Ribbon Queen - sashes and silk
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| GlacialArmor (Ribbon Veil, migrated) | 1-3 | 1.0 / 1.8 s | boss shield +15% max HP, cap 30% | boss |
| RibbonBind | 2, 3 | 1.2 / 2.0 s | 3 random dice sealed 9 s; Ribbon object (Persist, Cell) | board |
| SashWhirl | 2, 3 | 1.0 / 1.8 s | 2 pairs of dice trade cells | board |
| Encore | 3 | 1.0 / 1.8 s | lane within 16 studs healed 25%, x1.25 speed for 3 s | lane |
Beats: `B.RibbonBind.cast` crimson sashes wrap 3 dice, `.break` sashes fall; `B.SashWhirl.cast` a sash sweeps and swaps two dice (pair flash); `B.Encore.cast` gold petals rise from the boss.

### 4.2 Drum Demon - drum rooms
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| WhiteoutPillars (Drum Totems, migrated) | 1-3 | 1.0 / 1.8 s | a totem on a paver marks 3 dice (they shoot random targets); 10 weapon hits break it | board |
| DrumRoll | 2, 3 | 3.0 / 3.8 s | lane x1.5 speed for 5 s. Object DrumSkin (cancel, Socket, 4 hits) | lane |
| OffBeat | 2, 3 | 1.0 / 1.8 s | 4 dice change by 1 pip (up or down) | board |
| ThunderBeat | 3 | 1.0 / 1.8 s | silences the 3 highest-pip dice for 4 s | board |
Beats: `B.DrumRoll.windup` drum ring pulses, `.object` drum skin on a paver, `.break` skin rips, boss stumbles, `.cast` shock rings down the lane; `B.ThunderBeat.cast` lantern-orange bolts on 3 dice; `B.OffBeat.cast` beat pulse through the board.

### 4.3 Silk Matriarch (spider mother) - threads
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| WhiteoutDive (Thread Lunge, migrated) | 1-3 | 1.0 / 1.8 s | jumps 25% of the route forward | lane |
| WebTrap | 2, 3 | 1.2 / 2.0 s | 3 random dice sealed 8 s; Thread object (Persist, Cell); unbroken = 2 Runners | board, lane |
| Spiderlings | 2, 3 | 1.0 / 1.8 s | 4 Runners at 60% HP | lane |
| CocoonWeave | 3 | 3.0 / 3.8 s | boss shield +20% (cap 30%). Object CocoonThread (cancel, Route, 5 hits) | boss |
Beats: `B.WebTrap.cast` red threads drop onto 3 dice, `.break` threads snap; `B.Spiderlings.cast` spiderlings pour from the legs; `B.CocoonWeave.windup` threads spin a cocoon, `.cancel` it unravels.

## 5. World 3, Spiral Town (Dandadan homage; looks W3B1 to W3B3, variants reused)
Kits HighwayHag / CrimsonAcrobat / VoidSeer, named like their models.

### 5.1 Highway Hag (road yokai) - dash, hair, toll fire, howl
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| HighwayDash | 1-3 | 1.0 / 1.8 s | sprints 16% of the route (the model slides there in 0.35 s) and enemies within 18 studs run x1.3 for 5 s | lane |
| HairSnare | 1-3 | 1.2 / 2.0 s | 3 random dice slowed to half speed for 9 s; HairKnot (Persist, Cell, 3 hits); break = freed + 4% boss damage; unbroken = 2 dice lose a pip | board |
| EmberToll | 2, 3 | 1.2 / 2.0 s | the 2 top dice are branded and lose a pip after 7 s; TollLantern (Persist, Socket, 4 hits); break = brands lifted + 3% boss damage + 10 MP | board |
| TunnelHowl | 3 (sig.) | 3.0 / 3.8 s | SpiralCoin (Cancel, Route, 5 hits); break = howl cancelled, 2.5 s stun + 4% boss damage; landed = 4 dice silenced 5 s + 2 Runners at x2 HP | board |

Highway Hag has her own model, clips and effects module (`Effects/Boss/HighwayHagFx.luau`); storyboards in `Assets/Models/Enemies/_v2/W3B1_HighwayHag/vfx_concepts`.

### 5.2 Crimson Acrobat (circus ghost) - ribbons, hat, curtain
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| CrimsonPirouette | 1-3 | 1.2 / 2.0 s | a ribbon cuts one column (silenced 5 s) and 1 pair of dice swaps | board |
| TrapezeVault | 1-3 | 1.0 / 1.8 s | somersaults 14% of the route ahead; enemies within 16 studs get a 30% shield | lane |
| HatTrick | 2, 3 | 1.2 / 2.0 s | the 2 top dice vanish into her hat (silenced 9 s); PhantomHat (Persist, Socket, 4 hits); break = freed + 3% boss damage + 10 MP; unbroken = 2 dice lose a pip | board |
| GrandFinale | 3 (sig.) | 3.0 / 3.8 s | HexBrooch (Cancel, Route, 5 hits); break = finale cancelled, 2.5 s stun + 4% boss damage; landed = 4 dice at half speed 6 s and the lane runs x1.35 for 5 s | board |

Own model, clips and effects module (`Effects/Boss/CrimsonAcrobatFx.luau`); storyboards in `Assets/Models/Enemies/_v2/W3B2_CrimsonAcrobat/vfx_concepts`.

### 5.3 Void Seer (martial artist of the void) - palm, echoes, fate, black hole
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| VoidPalm | 1-3 | 1.0 / 1.8 s | one palm strike silences a row for 5 s | board |
| EchoStep | 1-3 | 1.0 / 1.8 s | dashes 14% of the route ahead; he and enemies within 16 studs take 40% less damage for 4 s | lane |
| FateSpiral | 2, 3 | 1.2 / 2.0 s | 3 random dice are marked and lose a pip after 6 s; FateEye (Persist, Cell, 4 hits); break = marks lifted + 3% boss damage | board |
| Singularity | 3 (sig.) | 3.0 / 3.8 s | VoidCore (Cancel, Socket, 5 hits); break = cancelled, 2.5 s stun + 4% boss damage; landed = 3 pairs of dice swap and 3 are silenced 5 s | board |

Own model, clips and effects module (`Effects/Boss/VoidSeerFx.luau`); storyboards in `Assets/Models/Enemies/_v2/W3B3_VoidSeer/vfx_concepts`.

All three borrow sounds from older bosses until the ones in [W3_BOSS_SOUNDS_TODO.md](W3_BOSS_SOUNDS_TODO.md) exist.

## 6. World 4, Cursed School (Jujutsu Kaisen homage, event world; looks W4B1 to W4B3)
Kits PatchworkCalamity / EmberColossus / GroveTitan (roster: Patchwork Calamity, Ember Colossus, Grove Titan).

### 6.1 Patchwork Calamity - barrier domain
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| CursedMend | 1-3 (sig.) | 1.0 / 1.8 s | lane within 16 studs healed 15% | lane |
| DomainBarrier | 2, 3 | 1.5 / 2.3 s | **seals 5 top dice for 12 s** (barrier domain); BarrierTalisman (Persist, Socket, 5 hits); unbroken = lane x1.3 for 6 s | board |
| StitchSwap | 2, 3 | 1.0 / 1.8 s | 3 pairs swap, 2 dice lose a pip | board |
Beats: `B.DomainBarrier.windup` blue dome edges rise round the board, `.cast` dome closes (dice dim), `.object` talisman on a paver, `.break` dome shatters, `.expire` dome flickers out; `B.StitchSwap.cast` thread stitches pull two dice together.

### 6.2 Ember Colossus (volcano giant)
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| MagmaVent | 1-3 (sig.) | 1.2 / 2.0 s | 3 random cells burn (dice sealed 10 s); Vent (Persist, Cell, 4 hits); unbroken = 2 dice lose a pip | board |
| MoltenStride | 2, 3 | 1.0 / 1.8 s | leap 22% of the route (generic VFX) | lane |
| Eruption | 2, 3 | 4.0 / 4.8 s | 4 dice lose 1 to 2 pips; CoolingRune (cancel, Socket, 5 hits) | board |
Beats: `B.MagmaVent.cast` cracks glow under 3 cells; `B.Eruption.windup` crater glows, `.cancel` steam vents harmlessly, `.cast` lava fountain.

### 6.3 Grove Titan (forest giant)
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| RootBind | 1-3 (sig.) | 1.2 / 2.0 s | 4 random dice sealed 9 s; Root (Persist, Cell, 3 hits); unbroken = lane +5% heal | board |
| Saplings | 2, 3 | 1.0 / 1.8 s | 5 Grunts at 80% HP | lane |
| BarkArmor | 2, 3 | 1.0 / 1.8 s | boss shield +15%, lane shielded 30% | boss, lane |
| Bloom | 3 | 3.0 / 3.8 s | lane within 20 studs healed 30%; FlowerBud (cancel, Route, 3 hits) | lane |
Beats: `B.RootBind.cast` roots burst through 4 cells, `.break` roots wither; `B.Bloom.windup` buds swell, `.cancel` buds wilt, `.cast` pollen heals.

## 7. Implementation status and what is NOT verified

Built and covered by specs (`tests/luau/bossabilitylib.spec.luau`, plus the existing `bossabilities`, `bosses`, `worlds`, `world2_enemies`): all 63 library abilities (the 6 migrated + 57 new) run on the server; all 12 bosses have a kit; objects spawn, take weapon hits, break, expire and clean up; Duel lanes cast the same sequence.

- **Client:** placeholder only. New abilities use `BossFx.Generic` (two rings) and `BossObjectFx` (a neon shape plus the shared hit counter); no per-ability art, no board overlay for the Silence beyond the existing padlock flag, `Mk` marker keys are sent but nothing hangs effects on them yet. Not run in Studio (no Studio execution was done).
- **Missing primitives** (needed by some briefs, not built): a die **blind / accuracy** status, burning a cell **permanently**, pulling a die **off the board** (abduction is a swap here), a **board-wide dome** visual, a Duel **cross-lane** op (deliberately absent: see the budget), a timed **lane-wide slow** on the enemies, and boss **phase-change** presentation (no cutscene beat when a phase starts; the windup record carries `Info.Phase`).
- **Boss names, models and portraits:** World 1 is done (King Ant, Mage Orc, Crimson Knight: `Bosses.Info`, `Display`, `Worlds.luau`, templates, portraits). `Bosses.Info` is shared with World 3 (variants reused), so the W3 bosses show the same HUD name and portrait as their variant until World 3 gets its own look data; Worlds 2 to 4 still need renamed templates and portraits for the roster V2 names. The ability data does not depend on any of that.
- **Dive abilities** (MoltenStride) move the boss through the server position only; the baked Thread Lunge clip is not played for them.

## 8. Open design questions
1. Rename `Bosses.Info` / `Display` and the Worlds model keys to the roster V2 names now, or when each model lands?
2. Phase 1 plays only the signature ability (compatibility with the old fights and the 133 specs). Should phase 1 also get a second move?
3. Should Cancel objects also stun-protect the boss (today the boss stands still for the whole hold either way)?
4. Is 12 s of 5 sealed dice (Domain Barrier) acceptable in Duel? It runs at x0.7 and caps at 6 silenced dice.
5. Should co-op players get a shared reward bonus for breaking an object together?
