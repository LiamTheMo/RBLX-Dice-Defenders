# Boss abilities V2 (12 bosses, 4 worlds)

Status 2026-12-15: server rules, data, specs and placeholder client visuals are built; **nothing is verified in Studio** (see section 7). Bosses are not tied to abilities: every boss runs a **kit** (`src/shared/BossKits.luau`, phases of ability ids) and every ability is an entry of the **library** (`src/shared/BossAbilityLib.luau`). How to change them: [BOSS_ABILITY_AUTHORING.md](BOSS_ABILITY_AUTHORING.md). Original homages only (no licensed names). Boss looks and names: [ENEMY_ROSTER_V2.md](ENEMY_ROSTER_V2.md), [WORLD_REPLACEMENT.md](WORLD_REPLACEMENT.md).

## 1. Model in one page

- **Variants vs kits.** `Bosses.ByWorld[w]` still rolls one of three *variant ids* per world (`Bosses.Roll`, unchanged and deterministic; they key the HUD, walk, portrait, model and the three drop cutscenes). The ability set is `BossKits.Assign[world][variant]` = a kit name. World 3 and 4 reuse the six variant ids with their own kits. A look (`Worlds.luau`, field `Ability` = the variant) can be paired with any set by editing one line of `Assign`.
- **Phases.** A kit has 3 phases at 0 / 34 / 67 percent of the boss's life used (full HP, below 66%, below 33%). Phase 1 is always the boss's *signature* ability alone (the six migrated abilities, unchanged, so the first third of every boss fight plays like before). Later phases cycle their ability list in order and cast faster (`Interval`). **Solo / Co-op: HP lost. Duel: the clock** (`DuelSpan` 50 s of boss life), so both lanes, whose bosses have different HP, always cast the same ability at the same time with the same seed (`runId`, boss number).
- **Casts.** Each ability has its own telegraph: `CastAt` (the boss stops walking this long before the effect) and `ClipSeconds` (total hold). Ordinary abilities hold 1.8 to 2.3 s; abilities with a *cancel object* hold 3 to 4.8 s so a player can run to it.
- **Effect primitives (ops).** An ability is an ordered list of ops: `Portal Lock Shuffle Shield Pillar Dive` (the six migrated) and `Summon Heal Haste ShieldAura Silence Swap Stun BossHit Sp Cleanse` (new, `Rules/BossPrims`). `Silence` = a die cannot fire for N seconds (the timed lock the board already draws). `Shuffle Mode = "Down"` is a pure pip knock-down. No op deals life damage to a player or drains MP; only the migrated DiceShuffle can still remove a die (as before), the new `Down` mode stops at pip 1.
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
| Talisman | Curse Talisman (W3) | 3 | Persist 10 s, Cell | frees dice, 4% boss HP | 2 dice lose a pip |
| BeamPylon | Abduction Beam (W3) | 4 | Persist 8 s, Socket | frees dice, 15 MP | lane speed x1.25 for 3 s |
| ShieldNode | Shield Grid (W3) | 5 | Cancel, Socket | 20 MP | boss and lane shielded |
| Capacitor | Spiral Charge (W3) | 4 | Cancel, Route | boss stunned 2.5 s, 5% boss HP | 4 top dice silenced 5 s |
| Eyeball | Engulf (W3) | 4 | Cancel, Route | 3% boss HP | lane heals 20% and is shielded |
| Eye | Gaze Lock (W3) | 3 | Persist 6 s, Cell | frees dice, 10 MP | (the silence runs out) |
| BarrierTalisman | Domain Barrier (W4) | 5 | Persist 12 s, Socket | frees 5 dice, 5% boss HP | lane speed x1.3 for 6 s |
| Vent | Magma Vent (W4) | 4 | Persist 10 s, Cell | frees dice | 2 dice lose a pip |
| CoolingRune | Eruption (W4) | 5 | Cancel, Socket | 20 MP, 3% boss HP | 4 dice lose 1 to 2 pips |
| Root | Root Bind (W4) | 3 | Persist 9 s, Cell | frees dice, 10 MP | lane heals 5% |
| FlowerBud | Bloom (W4) | 3 | Cancel, Route | 5% boss HP, 15 MP | lane heals 30% |

Counterplay in every case: the telegraph (ring at the boss's feet for the whole windup, the object's counter "Hits n/m") tells the player what to break and how long they have; rewards are small and never decide a run alone; a missed object costs time, not lives.

## 3. World 1, Rift Dungeon (Solo Leveling homage; looks W1B1 to W1B3)

Look slots are unchanged (variant GoblinKing / CursedKing / CourtJester); names follow ENEMY_ROSTER_V2: **Rift Warden** (kit RiftWarden), **Frost Matriarch** (FrostMatriarch, replaces the Umbral Sovereign slot), **Orc Warlord** (OrcWarlord, replaces Rift Hydra). `Worlds.luau` and `Bosses.Info` still carry the old display names and model keys; renaming is an art/owner step (section 8).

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
| IceShards | 2, 3 | 1.0 / 1.8 s | 3 dice lose 1 pip (down to 1, never removed) | board |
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

## 4. World 2, Moonlit Mountain (Demon Slayer homage; looks W2B1 to W2B3)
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
Kits ShrineBeast / CoreMothership / BlackMound (names: Shrine Beast, Core Mothership, Black Mound; the Worlds names are older, section 8).

### 5.1 Shrine Beast (giant yokai) - curse talismans
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| CurseTalisman | 1-3 (sig.) | 1.2 / 2.0 s | 2 top dice sealed 10 s; Talisman (Persist, Cell, 3 hits); unbroken = 2 dice lose a pip | board |
| SpiritCall | 2, 3 | 1.0 / 1.8 s | 3 Grunts | lane |
| Stampede | 2, 3 | 1.0 / 1.8 s | forward leap 20% of the route (generic VFX, the boss snaps; the old Thread Lunge clip belongs to another body) | lane |
Beats: `B.CurseTalisman.cast` paper charm slaps a die, `.break` charm burns away, `.expire` charm glows red; `B.SpiritCall.cast` white wisps; `B.Stampede.windup` hooves scrape.

### 5.2 Core Mothership (alien ship) - abduction and machines
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| AbductionBeam | 1-3 (sig.) | 1.2 / 2.0 s | swaps 2 pairs of dice and seals 2 for 8 s; BeamPylon (Persist, Socket, 4 hits) | board |
| DroneDeploy | 2, 3 | 1.0 / 1.8 s | 4 Runners at 70% HP | lane |
| ShieldGrid | 2, 3 | 3.0 / 3.8 s | boss +15% shield, lane shielded 50%; ShieldNode (cancel, Socket, 5 hits) | boss, lane |
| SpiralCharge | 3 | 4.0 / 4.8 s | silences the 4 top dice 5 s; Capacitor (cancel, Route, 4 hits) | board |
Beats: `B.AbductionBeam.windup` teal beam cone lowers, `.cast` two dice lift and swap, `.object` pylon; `B.SpiralCharge.windup` pink spiral gathers, `.cancel` spiral collapses; `B.ShieldGrid.cast` hex grid flashes.

### 5.3 Black Mound (giant black mass with eyes)
| Ability | Phase | Telegraph | Does | Hits |
|---|---|---|---|---|
| EyeBloom | 1-3 (sig.) | 1.0 / 1.8 s | 3 Grunts at 90% HP bloom out | lane |
| GazeLock | 2, 3 | 1.2 / 2.0 s | 3 random dice sealed 6 s; Eye (Persist, Cell, 3 hits) | board |
| SpiralWail | 2, 3 | 1.0 / 1.8 s | 3 dice lose 1 pip | board |
| Engulf | 3 | 3.0 / 3.8 s | lane healed 20% and shielded 30%; Eyeball (cancel, Route, 4 hits) | lane |
Beats: `B.GazeLock.cast` pink eyes open over 3 dice, `.break` eye pops; `B.Engulf.windup` black tide swells, `.cancel` tide recedes.

## 6. World 4, Cursed City (Jujutsu Kaisen homage, event world; looks W4B1 to W4B3)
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

Built and covered by specs (`tests/luau/bossabilitylib.spec.luau`, plus the existing `bossabilities`, `bosses`, `worlds`, `world2_enemies`): all 45 library abilities (the 6 migrated + 39 new) run on the server; all 12 bosses have a kit; objects spawn, take weapon hits, break, expire and clean up; Duel lanes cast the same sequence.

- **Client:** placeholder only. New abilities use `BossFx.Generic` (two rings) and `BossObjectFx` (a neon shape plus the shared hit counter); no per-ability art, no board overlay for the Silence beyond the existing padlock flag, `Mk` marker keys are sent but nothing hangs effects on them yet. Not run in Studio (no Studio execution was done).
- **Missing primitives** (needed by some briefs, not built): a die **blind / accuracy** status, burning a cell **permanently**, pulling a die **off the board** (abduction is a swap here), a **board-wide dome** visual, a Duel **cross-lane** op (deliberately absent: see the budget), a timed **lane-wide slow** on the enemies, and boss **phase-change** presentation (no cutscene beat when a phase starts; the windup record carries `Info.Phase`).
- **Boss names, models and portraits:** `Bosses.Info` / `Display` still show the old names (Goblin King ...) and `Worlds.luau` names the model templates W1B1 Rift Warden, W1B2 Umbral Sovereign, W1B3 Gate Hydra; the roster V2 bosses (Frost Matriarch, Orc Warlord, W2 to W4 names) need renamed templates and portraits. The ability data does not depend on any of that.
- **Dive abilities** (Stampede, MoltenStride) move the boss through the server position only; the baked Thread Lunge clip is not played for them.

## 8. Open design questions
1. Rename `Bosses.Info` / `Display` and the Worlds model keys to the roster V2 names now, or when each model lands?
2. Phase 1 plays only the signature ability (compatibility with the old fights and the 133 specs). Should phase 1 also get a second move?
3. Should Cancel objects also stun-protect the boss (today the boss stands still for the whole hold either way)?
4. Is 12 s of 5 sealed dice (Domain Barrier) acceptable in Duel? It runs at x0.7 and caps at 6 silenced dice.
5. Should co-op players get a shared reward bonus for breaking an object together?
