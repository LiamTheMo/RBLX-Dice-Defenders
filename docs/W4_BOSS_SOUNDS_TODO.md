# World 4 sound effects

The approved bank `109038497648861` contains 58 effects for Abyssal Tide, Briar Sentinel, Seam Shifter and raid boss Hex Emperor. The 30-second school ambience (`135015833153916`) and 6-second portal hum (`82634801616157`) are independent loops.

The 44 replacement names and 14 new moments are in `CombatAudioAssets.luau`. Health stings follow the actual phase clips. The clam, root knot, idol and shrine use server-confirmed timer expiry. The leech bud and hex seal use strikes on existing targets. Breaking an object or leaving the lane cancels the penalty. A strike against multiple dice plays once. At accelerated speed, a warning requiring more than 3× playback starts partway into its rise so that its peak still lands on the attack.

`BoardView` binds `SchoolAudio` to the cloned World 4 map. Its green entrance portals each have a `PortalSuck` emitter that identifies the sound location. Solo has one and Coop and Duel have two. The ambience and hum follow master and ambience volume. Leaving the arena removes their players, emitters and camera listener. The music selection is independent.

The source recordings were created for this project with Sound. Run `python -B tools/audio/render_school.py` with NumPy, SciPy and soundfile to edit the seven reels and reproduce all three mono PCM16 WAV files. The [region manifest](../Assets/SFX/combat/banks/world4/manifest.json) lists source takes, cue-relative timing markers, levels, warning measurements and loop seams. Compare each WAV hash with [the approved uploads](../Assets/SFX/combat/banks/world4/uploads.json) before reusing its asset ID.

## Verification

All 58 bank regions played in Studio, including phase changes driven by `BossClipDirector.Hp`. The checks covered six simultaneous voices, accelerated warnings and cancellation. All three map modes passed playback, looping, detaching, restarting and cleanup checks. The highest combined cast and contact peak at full settings was −12.97 dBTP across the 16 abilities.

Run `python -B tests/luau/run.py spiral_audio bossabilitylib bossabilities raids bossclips bossfx bossstage world3bossfx worlds story_music` for the focused regression tests.

Format and mixing rules are the ones in [W3_BOSS_SOUNDS_TODO.md](W3_BOSS_SOUNDS_TODO.md#format): 44.1 kHz mono WAV, peak at or below -3 dBTP, the attack at 0 ms, 200 ms of silence between sounds in one file, warnings are one steady rise that ends at its peak, no words and no recognizable anime samples.

## 1. Abyssal Tide

Sea spirit with a clay-red body: heavy water, foam, coral and pearl. Deep surf, wet slaps, a gurgling throat, hollow shells.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 1 | BossSpawnAbyssalTide | 2.36 | Entrance | A whirlpool opens on the road, he rises and lands wet and heavy at 0.80, gurgling roar from 1.23 |
| 2 | RiseAbyssalTide | 1.40 | Warning of Tidal Surge, Shoal Storm and Pearl Shell | Water drawn back from a shore, pressure building under it |
| 3 | LongRiseAbyssalTide | 3.50 | Warning of Drowned Shore | A whirlpool that turns faster and faster, an island grinding up out of the sea, gulls far away |
| 4 | CastTidalSurge | 1.32 | Tidal Surge | A wall of water thrown down a whole row: crash, then foam hissing out |
| 5 | CastShoalStorm | 1.32 | Shoal Storm | A ring of standing water bursts open, three sharks leap out and slap down 0.35 s apart |
| 6 | CastPearlShell | 1.32 | Pearl Shell | Giant clam snaps shut, three smaller snaps follow, a pearl rings inside |
| 7 | CastDrownedShore | 1.32 | Drowned Shore | The sea runs out over the board: one huge breaker, then bubbles closing overhead |
| 8 | BossContactAbyssalTide | 0.42 | Hit of every ability | Low wet thump |
| 9 | BossBlockAbyssalTide | 0.38 | Player hits the clam or the idol | Dull knock on thick shell |
| 10 | BossBreakAbyssalTide | 0.84 | The object breaks | Shell cracks open, water pours out, the pearl bounces away |
| 11 | BossDeathAbyssalTide | 1.83 | Death | The water he is made of runs out of him, knees at 0.93, falls at 1.33, last bubbles |
| 12 | AbyssalTidePhase2 | 1.20 | Health drops to 66% (**new**) | Two slaps on his belly at 0.30 and 0.43, roar at 0.63 |
| 13 | AbyssalTidePhase3 | 1.50 | Health drops to 33% (**new**) | Belly slam at 0.77 and the sea freezing into a crystal crown, roar at 1.13 |
| 14 | PearlShellExpire | 0.70 | Clam left unbroken for 9 s (**new**) | The clam swallows, a warm wave runs back to him as he heals |

## 2. Briar Sentinel

Forest guardian of pale wood: creaking trunks, roots under stone, a calm wooden flute gone slightly wrong. Never fire.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 15 | BossSpawnBriarSentinel | 2.36 | Entrance | A giant lotus creaks open at 0.80, he stands up out of it, heavy wooden step at 1.47 |
| 16 | RiseBriarSentinel | 1.40 | Warning of Root Lash, Thorn Orbs and Leech Buds | Wood bending until it nearly snaps, roots moving under the floor |
| 17 | LongRiseBriarSentinel | 3.50 | Warning of Lotus Cannon | The lotus drinks sunlight: a warm choir-like tone that swells, petals trembling |
| 18 | CastRootLash | 1.32 | Root Lash | A root arm punched into stone, roots burst up in three leaps 0.13 s apart and coil tight |
| 19 | CastThornOrbs | 1.32 | Thorn Orbs | Three balls of thorns shot down a column: whoosh, then dry spiky impacts |
| 20 | CastLeechBuds | 1.32 | Leech Buds | Seeds spat out in an arc, two soft plants popping up, a first sip |
| 21 | CastLotusCannon | 1.32 | Lotus Cannon | The lotus fires: one bright beam that walks from die to die, golden and very hot |
| 22 | BossContactBriarSentinel | 0.42 | Hit of every ability | Trunk against stone |
| 23 | BossBlockBriarSentinel | 0.38 | Player hits a knot, bud or lotus | Chop into green wood |
| 24 | BossBreakBriarSentinel | 0.84 | The object breaks | Wood splits, sap and petals fly |
| 25 | BossDeathBriarSentinel | 1.83 | Death | Wood drying and cracking, collapses at 0.77, quiet from 1.30, one small green shoot |
| 26 | BriarSentinelPhase2 | 1.20 | Health drops to 66% (**new**) | Roots tear free, wooden roar at 0.57 |
| 27 | BriarSentinelPhase3 | 1.50 | Health drops to 33% (**new**) | Arm slammed in the ground at 0.33, a tree shoots up behind him, roar at 0.80 |
| 28 | RootKnotExpire | 0.70 | Root knot left unbroken for 8 s (**new**) | The knot pulls tight and drinks, he heals |
| 29 | LeechBudDue | 0.70 | Bud left unbroken for 7 s (**new**) | The bud is full: a gulp, then the lost pip drops |

## 3. Seam Shifter

Shape changer who kneads souls like clay: wet clay, thread through cloth, small laughing ghosts. Playful, then cruel.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 30 | BossSpawnSeamShifter | 2.36 | Entrance | Stitches in the air pop open at 0.50, he climbs through and lands lightly at 1.10, a giggle |
| 31 | RiseSeamShifter | 1.40 | Warning of Soul Twist, Soul Surge and Stitched Idol | Clay kneaded faster and faster, whispers |
| 32 | LongRiseSeamShifter | 3.50 | Warning of True Form | A stitched cocoon shuts, a heartbeat speeds up in it, seams crack with light |
| 33 | CastSoulTwist | 1.32 | Soul Twist | Clay hands clap down on the dice, then twist them like doorknobs at 0.26 |
| 34 | CastSoulSurge | 1.32 | Soul Surge | He pours down the road as a wave of wet clay with laughing souls in it, lands at 0.37 |
| 35 | CastStitchedIdol | 1.32 | Stitched Idol | Three souls squashed into one laughing idol, clapped on the ground, thread pulled tight |
| 36 | CastTrueForm | 1.32 | True Form | The cocoon bursts: a tearing blast, a clean high ring, wings of hands unfolding |
| 37 | BossContactSeamShifter | 0.42 | Hit of every ability | Thick clay slap |
| 38 | BossBlockSeamShifter | 0.38 | Player hits the idol or cocoon | Soft thud with a small ghostly yelp |
| 39 | BossBreakSeamShifter | 0.84 | The object breaks | Threads snap one by one, clay falls apart, souls fly free |
| 40 | BossDeathSeamShifter | 1.83 | Death | The souls he wore leave him one after another, collapse at 1.10, falls at 1.50 |
| 41 | SeamShifterPhase2 | 1.20 | Health drops to 66% (**new**) | Bones click into a new shape, laugh at 0.50 |
| 42 | SeamShifterPhase3 | 1.50 | Health drops to 33% (**new**) | Hands tear out of his back, scream at 0.77, lands at 1.43 |
| 43 | SoulIdolExpire | 0.70 | Idol left unbroken for 9 s (**new**) | The idol laughs and swells into a new elite |

## 4. Hex Emperor (raid)

Ancient four-armed king of curses: razor-thin cuts, deep temple drum, dry bone, fire kept on a leash. Slow and certain, never hurried.

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 44 | BossSpawnHexEmperor | 2.36 | Entrance | His throne is already there: low drum, he stands up, one step at 1.47 |
| 45 | RiseHexEmperor | 1.40 | Warning of Severing Line, Weighing Cut and Bone Shrine | Air going thin, blades humming against each other |
| 46 | LongRiseHexEmperor | 3.50 | Warning of Cinder Arrow | A bow of fire drawn for three seconds, the string creaking, the flame roaring louder each second |
| 47 | CastSeveringLine | 1.32 | Severing Line | Two finger flicks: one clean cut along the row, the second down the column at 0.14 |
| 48 | CastWeighingCut | 1.32 | Weighing Cut | A seal opens with a stone boom, pairs of blades unfold and hang above the dice |
| 49 | CastCinderArrow | 1.32 | Cinder Arrow | Release: the arrow screams across, then one deep explosion of fire |
| 50 | CastBoneShrine | 1.32 | Bone Shrine | A shrine of bone rises out of the ground, a bell, then cuts begin to rain |
| 51 | BossContactHexEmperor | 0.42 | Hit of every ability | Very short, sharp and heavy, like a cleaver |
| 52 | BossBlockHexEmperor | 0.38 | Player hits a seal, the arrow core or the shrine | Clack on bone and hot iron |
| 53 | BossBreakHexEmperor | 0.84 | The object breaks | Seal shatters like dark glass, bones scatter |
| 54 | BossDeathHexEmperor | 1.83 | Death | He laughs at 1.03, comes apart upwards like burnt paper, falls at 1.40 |
| 55 | HexEmperorPhase2 | 1.20 | Health drops to 66% (**new**) | Fire wakes around him, a growl at 0.63 |
| 56 | HexEmperorPhase3 | 1.50 | Health drops to 33% (**new**) | Four arms of shadow unfold with a drum hit each, roar at 0.73 |
| 57 | HexSealDue | 0.70 | Seal left unbroken for 6 s (**new**) | The verdict: both blades drop |
| 58 | BoneShrineExpire | 0.90 | Shrine left unbroken for 10 s (**new**) | The bell tolls twice, every enemy speeds up |

## 5. The school

| # | Name | Length | When | Sound |
| --- | --- | ---: | --- | --- |
| 59 | SchoolAmbience | 30, loops | Under the music, which exists already (**new**) | Wind in tall trees, distant cicadas, pond water, a far wind chime |
| 60 | SchoolGatePortal | 6, loops | Green portal in the entrance gate (**new**) | Soft breathing hum with a glassy shimmer |

## Bank order

The 16 casts come first, followed by entrances and deaths, warnings, then contacts, breaks, phases and penalties by boss.
