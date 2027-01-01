# Pip-tier visuals of the World 1 dice

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

> 2026-12-22: the effects described here were replaced by modelled props, see [DICE_PROPS.md](DICE_PROPS.md). The tier flow and size table still apply; the accents and the W1PipRecipes section are history.

Status 2026-12-17: headless only (specs green); no rendered check yet (see Verification).

## How the pip tier flows

1. Server (presentation only, never read back by a rule): `Match` stamps `Pp = die.pip` on every shot record, `Moveset.run` stamps `Pp = ctx.die.pip` on every move marker (`Mv = "<Die>.<move>"`). One integer, 1..7. Rows that are not a die's own shot or move (shadow hits, event markers) carry none and play the authored beat.
2. Client: `DiceWiring.Shot` / `land` and `DiceMovePlayer.run` sanitise it (`W1PipTier.pips`, junk is dropped) and put `ctx.pips` (1..7) and `ctx.tier` into every `Dice.Play` ctx (fire, flight, hit, every ability beat of a move).
3. `Dice.playV2` runs the resolved beat through `W1PipTier.apply(id, beat, ctx.tier, profile.palette)` (cached per beat and tier, input never mutated). A ctx without `tier` (lobby followers, idle, summon, merge, other dice) plays the authored beat.

Tiers: 1 = pips 1-2, 2 = pips 3-4 (the beat exactly as authored), 3 = pips 5-6, 4 = pip 7 (capstone). A move unlocked at pip 3 / 5 / 7 can only show tier >= 2 / 3 / 4, so a pip-5 ability always carries an accent and a pip-7 ability / Tap always shows the biggest one.

## What a tier changes (every die, every beat except idle / summon / merge)

| Tier | Size (all size_studs, size_keys, light range) | Bursts / rates | Accent emitters |
|---|---|---|---|
| 1 | x0.8 | x0.7 | none |
| 2 | authored | authored | none |
| 3 | x1.12 | x1.3 | 1: the die's pip sprite burst (5 motifs, tier `full`) |
| 4 | x1.25 | x1.6 | 2: the sprite burst (6) + a SoftGlow halo pop |

Accents are extra emitters in the role of the beat's strongest emitter, so layer count and role count (3, ultimates 4-5) never change and the rarity layer caps hold. They are `tier = "full"`: off on Low, so Low keeps the same 2 non-flash layers. Counts and rates are pulled back under the rarity live cap on Full and Low (`fit`). Loop / hold beats (exam, glare, frenzy, extract, apex loop, muster domain ...) only scale: no accent, hold layers and rates unchanged. Reduced Motion: accents play through the same flash limiter; the camera Feel accents are still dropped by Feel. Hard caps are kept: lifetime <= 2 s, rate <= 100, burst <= 40, size <= 40, <= 6 emitters.

## Per die (accent sprite and the abilities that scale; `move@unlock pip`)

| Die | Accent sprite | Abilities (all also scale: fire, flight, hit normal / heavy / boss, status) |
|---|---|---|
| C01 | `FxTex_PipShard` | splash@3, fill@3, fillBig@5, overflow@7 Tap |
| C02 | `FxTex_PipWindArcs` | echo@3, rush@5, flurry@7 |
| C03 | `FxTex_PipRake` | quake@3, crack@5, slam@7 Tap |
| C04 | `FxTex_PipFangDrops` | rend@3, pair@5, orbit@7 |
| C05 | `FxTex_PipSightTicks` | mark@3, last@5, pierce@7 |
| R01 | `FxTex_PipChevrons` | rankup@3, pass@3, exam@5, judgement@7 Tap |
| R02 | `FxTex_PipCoinStar` | stipend@3, bounty@3, freebie@5, spoils@7, jackpot@7 Tap |
| R03 | `FxTex_PipHoneycomb` | brood@3, gnaw@3, frenzy@5, colony@7 |
| R04 | `FxTex_PipTripleBite` | triplebite@3, lockjaw@3, glare@5, packhowl@5, fangstorm@7, hellbite@7 Tap |
| E01 | `FxTex_PipEclipse` | echo@3, rise@3, surge@5, extract@7 Tap |
| E02 | `FxTex_PipEyeGlyph` | kneel@3, threshold@3, tribute@5, prostrate@5, reckoning@7 |
| E03 | `FxTex_PipSnowflake` | spikes@3, rime@3, coldsnap@5, holdline@5, ricochet@7, deepwinter@7 Tap |
| L01 | `FxTex_PipScutes` | dive@1, gorge@3, gorgebrute@3, molt@3, brood@5, wingslash@5, brood2@7, apex@7 Tap |
| L02 | `FxTex_PipSpears` | crush@3, chant@3, pyre@5, collapse@7 Tap |
| M01 | `FxTex_PipFeathers` | breath@1, contagion@3, terror@5, wyrm@7, sovereign@7, roar@7 |
| S03 | `FxTex_PipWisp` | drain@1, rise@3, reckon@3, cower@5, seize@7, chainbolt@7, muster@7 Tap, march@7 |
| S04 | `FxTex_PipBloodBlade` | slash@1, bladeoath@3, flyingblade@3, oathedge@5, challenge@5, retort@5, bladestorm@7, crimsonvow@7 Tap |

Sprites: `tools/gen_w1_pip_sprites.py` (256 px white on alpha), uploaded to group 33284082 as Image (ids in `FxTextures`, `Assets/UI/vfx/dice/UPLOADS.json`). One motif per die: shard cluster, wind arcs, claw rake, fang + venom drops, sight ticks, rank chevrons, coin star, honeycomb, triple fang arcs, eclipse crescent, eye glyph, snowflake, scute plates, flame spears, feather fan, soul wisp, blood blade.

## Per-ability recipes (W1PipRecipes.luau)

`Effects/Dice/W1PipRecipes.luau` (pure data, keyed `[die][beat key]`) holds an authored escalation for EVERY ability beat, plus `fire`, `flight` and `hit` (normal / heavy / boss), of all 17 dice (about 200 recipes). `W1PipTier` runs the baseline scale first, then the recipe: tier 3 adds the recipe's `t3` layer, tier 4 adds `t3` and `t4` (up to 3 layers). A beat with no recipe falls back to the baseline accents above (only status beats, which carry no pip).

Layer shapes: `burst` (chips out), `fan` (narrow spray, forward), `pop` (camera-facing flash), `ring` (flat ground ring), `column` (rising stream), `rain` (falls from above), `echo` (the beat's strongest emitter again after a delay, another sprite, so the beat gains a second stage; the beat is lengthened, <= 4 s), `tint` (recolours the strongest emitter; the only thing loop beats take). Each uses a sprite of the die's own kit family (or its Pip sprite) and a colour ramp (hot / mid / cool or a hex), different per move: tier 3 shows one thing, tier 4 swaps in a different sprite and shape on top. Fire gets a spray / pip burst, flight a different shed head, hit a flourish ring + burst. Rules kept: new layers are emitters in an existing role of the beat (roles, layer caps, 3 roles / 4-5 for ultimates unchanged), `tier = "full"` (off on Low), live cap pulled back by `fit`. When a beat is already at 6 emitters (about 30 of 404 tier-3/4 cases: M01 roar beats, some Tap beats, boss hits) the weakest non-host emitter is re-skinned with the recipe sprite and colours instead of adding one, so those read as a colour / sprite change plus the scale.

Table (die: ability -> tier 3 / tier 4 addition; `h/m/c` colour ramp):

| Die | fire / flight / hit | Abilities |
|---|---|---|
| C01 | fan ManaMote -> +CrystalShard burst / ManaMote burst -> +Star4 fan / Star4 pop -> +Shockwave ring, shard burst | splash_charge ring W1ManaRing -> +ManaMote column; splash shards -> +ring, pop; fill column -> +PipShard; fill_big HexMark ring -> +column, pop; overflow_cast ring -> +ManaMote rain; overflow shard fan -> +Shockwave echo, chips |
| C02 | ThinStreak fan -> +C02_Dart / chevron burst -> +PipWindArcs fan / StarBurst pop -> +dash ring | echo DaggerGhost -> +Streak echo; rush chevron fan -> +W1WindRing; rush_hold tint; flurry darts -> +crescent fan; flurry_blur rain -> +PipWindArcs; flurry_fin pop -> +ring, ghosts |
| C03 | Dust -> +PipRake / shards -> +snowflake fan / HexMark pop -> +ring, chips | quake CrackNet ring -> +shards; quake_snow flake rain -> +Mist column; crack CrackLine -> +Crack ring; slam_windup Dust column -> +PipRake; slam Crack ring -> +shards, Shockwave echo; slam_stun Star4 -> +FrostBreath ring |
| C04 | Drop fan -> +PipFangDrops / Bubble -> +FangFlash fan / FangFlash pop -> +goo, venom ring | rend drops -> +fang fan; pair venom ring -> +Sparkle4; orbit Spiral -> +Bubble column; orbit_motes tint |
| C05 | ArrowStreak fan -> +LensFlare pop / ThinStreak -> +PipSightTicks / LensFlare pop -> +rune ring, chips | mark Reticle ring -> +ticks; last HardGlow column -> +SightRing; last_fall arrow rain -> +chips; last_land rune ring -> +pop, sparkle; pierce arrow fan -> +ThinStreak echo |
| R01 | StreakClean fan -> +PipChevrons / glint -> +Chevrons2 fan / Star8 pop -> +RankSigil ring | rankup_flare chevron column -> +StarBurst; rankup RankSigil -> +HexMark ring; pass glint fan -> +PipChevrons; exam VerdictScale ring -> +column; exam_hang tint; judgement_sweep fan -> +Star8 echo; judgement ring -> +VerdictScale rain, pop |
| R02 | coin burst -> +PipCoinStar fan / Sparkle4 -> +Coin3 / Starburst pop -> +CoinRing, coins | stipend coin rain -> +RingThick; bounty CoinEmblem -> +pop; bounty_boss CoinRing -> +coin rain; freebie Plus column -> +sparkle; spoils ribbon fan -> +coin rain; jackpot_cast PipCoinStar ring -> +column; jackpot gold coin rain -> +starburst, ring |
| R03 | Ember -> +PipHoneycomb / AntTrail -> +Mandible fan / Mandible pop -> +HaloRing, chips | brood ant burst -> +HaloRing; brood_bite fan -> +PipHoneycomb; gnaw chips -> +smoke column; frenzy tint; colony ant rain -> +PipHoneycomb ring, embers |
| R04 | FangFlash fan -> +PipTripleBite / Wisp1 -> +Crescent fan / StarBurst pop -> +FangRing | triplebite crescents -> +PipTripleBite ring; lockjaw Chain ring -> +ChainLink; glare ThreeEyes pop -> +FangRing; glare_hang tint; packhowl Wisp column -> +Ember; fangstorm fang rain -> +chain burst; hellbite_sweep ember fan -> +crescent echo; hellbite ring -> +pop, ember rain |
| E01 | StreakClean -> +PipEclipse / smoke -> +UmbraCard fan / DiamondSigil pop -> +OrbitDiamonds ring | echo UmbraCard -> +DiamondSigil echo; rise smoke column -> +PipEclipse ring; surge DiamondSigil ring -> +mirror diamonds; extract OrbitDiamonds ring -> +UmbraCard rain; extract_ring tint |
| E02 | Dust -> +PipEyeGlyph / HardGlow -> +KneelChevron / Star8 pop -> +GlyphRing, chips | kneel chevron column -> +spike ring; threshold GlyphRing -> +PipEyeGlyph; tribute PrayHands -> +glow column; tribute_flow chips -> +sparkle; prostrate ring -> +dust rain; reckoning CrackVein -> +Lock ring; reckoning_mark hands pop -> +Star8 |
| E03 | IceSpark fan -> +PipSnowflake / IceGlint -> +IcicleFan / FrostBurst pop -> +FrostRing, shards | spikes shards -> +FrostCrown; rime Mist column -> +flakes; coldsnap GroundFrost ring -> +pop; holdline icicle fan -> +sparks; ricochet glint fan -> +flake echo; ricochet_hit -> +FrostRing; deepwinter flake rain -> +FrostCrown, PipSnowflake; deepwinter_snow Mist -> +comet; deepwinter_shell Shell ring -> +glint pop |
| L01 | WingRibbon fan -> +PipScutes / Ember -> +Bolt fan / Star12 pop -> +ShellScales ring, chips | dive ribbon fan -> +crescent echo; gorge DevourOrb -> +RuneRing; gorgebrute Shockwave -> +orbs; molt ShellScales -> +sparkle column; brood SwarmDisc ring -> +ember rain; brood_drop disc rain -> +PipScutes; wingslash crescent fan -> +ribbons; apex Star12 -> +SpikeRing; apex_burst Bolt -> +ember fan; apex_aura tint; apex_impact Plus ring -> +pop, rain |
| L02 | Ember fan -> +PipSpears / FlamePuff -> +FlameTongue fan / Star8 pop -> +WarChantRing, spikes | crush spikes -> +GravitySpoke ring; chant WarChantRing -> +ember column; pyre tongue column -> +PipSpears; pyre_loop tint; collapse RuneSeal ring -> +ember rain; collapse_blast pop -> +RuneRing, puffs; collapse_orb comet -> +embers; collapse_hellfire HellPillar column -> +ring, tongue rain |
| M01 | FlameTongue fan -> +PipFeathers / Ember -> +FlameStream fan / Star12 pop -> +DreadSpikeRing, puffs | breath FlameStream fan -> +PipFeathers; contagion DreadMark -> +OathSeal ring; contagion_mark pop -> +chain burst; terror RuneRing -> +ember column; terror_loop tint; wyrm puff column -> +FlameCrown fan; roar spike ring -> +ember rain; roar_crown FlameCrown pop -> +feathers; roar_mark DreadMark -> +DashRing; roar_mark_boss OathSeal ring -> +Star12; roar_howl stream column -> +ring, puff rain |
| S03 | Wisp2 fan -> +PipWisp / SoulWisp -> +StreakRev fan / Star12 pop -> +RuneSeal ring, wisps | drain wisps -> +Wisp1 column; rise SoulSpiral column -> +ReaperSkull; reckon RuneRing -> +PipWisp; cower FearEye pop -> +smoke; seize ShackleCuff -> +CrackNet ring; chainbolt bolt fan -> +chain echo; chainbolt_hit pop -> +ArcCircle; muster RuneSeal ring -> +soldier rain; muster_domain tint; march soldier fan -> +smoke column; muster_army soldier burst -> +RuneRing, soul rain; muster_seize cuffs -> +skull pop, SoulSpiral ring |
| S04 | BloodBead fan -> +PipBloodBlade / bead burst -> +OathBlade fan / Burst8 pop -> +DashRing, BladeFan | slash crescent fan -> +BladeRose; bladeoath OathSeal ring -> +OathBlade column; flyingblade SpinBlade fan -> +Chevron echo; oathedge StarFine pop -> +CrossSwords; challenge DuelBrackets ring -> +Lock pop; challenge_hold tint (to pale rose at 7); retort CounterX fan -> +BladeFan; bladestorm SpinBlade rain -> +ThornRing, beads; crimsonvow BladeRose column -> +PipBloodBlade pop, RuneSeal ring; crimsonvow_strike Burst12 -> +CrackWeb ring, CrossSwords fan; crimsonvow_sigil Lock ring -> +Chevron column, bead echo |

Specs for the recipes (`dicevfx_w1_pip.spec.luau`): every ability / fire / flight / hit beat has a recipe and no recipe names a missing beat; loop beats only tint; shapes valid; every sprite resolves in `FxCore.EMITTER_TEXTURES`; recipes of one die are pairwise distinct; tier 4 swaps in a different sprite than tier 3; new layers stay in an existing role, are `tier = "full"` and never appear at tier 1-2 or on loop beats; the whole tiered beat still passes `DiceVfxLogic.validate`; tier N stays strictly bigger than N-1.

## Specs

`tests/luau/dicevfx_w1_pip.spec.luau`: tier mapping and junk Pp; every die x beat x tier passes the full `DiceVfxLogic.validate` gate (schema, rarity layer / live caps on Full and Low, Low keeps 2), roles never increase, tier N scores strictly above tier N-1 (`W1PipTier.score`: size + emitter count + particle budget), tier 2 equals the authored sizes, accents only at tiers 3-4, loop beats keep hold + rate, accent sprites unique per die and never used by an authored beat, `DiceMovePlayer` passes pips / tier, the server marker and shot record carry `Pp`, two identical runs agree (presentation only).

## Verification and limits

Not verified in Studio: how each tier looks (size multipliers, accent placement on att_offset frames), Low / phone and Reduced Motion on a real board, accent facing. Accents inherit `att_offset` / `anchor` from the host emitter; ground-anchored hosts put the burst at the ground. Tier 4 x1.25 on an already grand ultimate may need a per-die damping factor after a visual pass (`W1PipTier.SIZE`).
