# Dice and raid sounds

The 22 dice and raid sounds and [seven Shibuya cues](#shibuya-burning-board) are wired. [DiceAbilities.wav](../Assets/SFX/combat/banks/dice_raid/DiceAbilities.wav) contains nine signatures and twelve shorter moments in one 37-second mono bank (`110454086134628`). [RaidTheme.wav](../Assets/SFX/combat/banks/dice_raid/RaidTheme.wav) is a 96-second stereo instrumental loop (`134639079879382`).

The [effects manifest](../Assets/SFX/combat/banks/dice_raid/DiceAbilities.json) records sample peaks, 4× true peaks, markers, source takes and bank regions. All 21 PCM peaks land on their exact target sample. Reconstructed peaks are within 0.36 ms of target at −3.41 dBTP. The [raid measurements](../Assets/SFX/combat/banks/dice_raid/RaidTheme.json) cover the 1.6-second crossfade between matching downbeats, the stereo seam and the −3.57 dBTP peak.

Sound generated the original recordings for this project. The effects use four new reels plus foley from the existing World 4 recordings. The instrumental uses one original take. Run `python -B tools/audio/render_dice_raid.py` with NumPy, SciPy and soundfile to reproduce both 44.1 kHz PCM16 masters. [Uploads](../Assets/SFX/combat/banks/dice_raid/uploads.json) links the file hashes to the group assets.

## Format

- 44.1 kHz WAV, mono (the music: stereo). Peak at or below -3 dBTP.
- Each sound starts at 0 ms with no silence in front. Leave 200 ms of silence between sounds that share one file.
- Times are seconds from the cast at normal speed. **Main hit** = the loudest moment, it has to land on that time.
- The game adds a quiet material thump of its own on delayed hits, so keep deep sub short.
- Same family as the other dice: lacquered dice clicks, glass, wood, metal. No words and no recognizable anime samples.

## 1. Big abilities

| # | Name | Die, ability | Length | Main hit | Sound |
| --- | --- | --- | ---: | ---: | --- |
| 1 | SigS05Queen | Soulbound, the queen arrives (tap from pip 1) | 2.2 | 1.22 | A ghost queen rises: soft choir-like breath swelling to 0.68, silver ring chimes, then two huge claws tear down at 1.22 and 1.32 |
| 2 | SigS05 | Soulbound, love beam (max pip, every 10 s) | 1.8 | 0.92 | Air pulled inward until 0.65, then one wide bright beam, pure and warm, not evil. Glass tail |
| 3 | SigM07 | Nullblade, heavenfall (tap) | 2.1 | 0.96 | Weapons rattle up off the floor, a whistle falls from 0.60, a giant spear slams into stone at 0.96, chain links scatter |
| 4 | SigM08 | Maelstrom, spiral (tap) | 2.5 | 1.40 | Whirlpool of whispering spirits winds up, a drill of water and voices roars forward at 0.80, bursts at 1.40 |
| 5 | SigL09 | Gavel, sentence (tap) | 2.2 | 1.29 | Heavy wood bench rises, one gavel bang at 0.55, a guillotine creaks up, the blade drops at 1.29 |
| 6 | SigL10 | Massfall, collapse (tap) | 2.6 | 1.94 | Rocks dragged inward, a black star opens at 0.65 with a low bending hum, it folds shut with a boom at 1.94 |
| 7 | SigL11 | Framelock, freeze frame (tap) | 2.4 | 1.80 | Clapperboard snap at 0.44, a frame slams down with ice at 0.86, near silence with a slow projector tick, everything shatters at 1.80 |
| 8 | SigM05 | Joker, finale (max pip, every 15th hit) | 2.2 | 1.00 | Fast card riffle, a storm of cards from 0.45, one card flips at 1.00 with a crooked music box sting |
| 9 | SigM06 | Growth, harvest (max pip, every 12th hit) | 2.7 | 1.30 | Leaves and earth stir, vines whip forward at 0.60, a giant flower bursts open at 1.30 with a soft bright bloom |

## 2. Raid music

| # | Name | Length | Sound |
| --- | --- | ---: | --- |
| 10 | RaidTheme | 96, seamless | Fast taiko, distorted bass, low brass and temple bell with room for attacks |

## 3. Smaller moments

| # | Name | Die | Length | Main hit | Sound |
| --- | --- | --- | ---: | ---: | --- |
| 11 | S05Claw | Soulbound | 0.6 | 0.24 | One ghost claw swipe, airy and sharp |
| 12 | S05Borrow | Soulbound | 0.8 | 0.32 | Glass copy of another die forms, reversed chime |
| 13 | S05VowField | Soulbound | 1.4 | 0.42 | Many swords fall and stick in the ground together |
| 14 | M07Nullify | Nullblade, boss arrives | 1.3 | 0.49 | Four iron stakes slam in, chains pull tight |
| 15 | M07Behead | Nullblade | 0.5 | 0.09 | One very clean cut, short ring |
| 16 | M08Absorb | Maelstrom, on a kill | 0.6 | 0.42 | A small spirit is sucked into an orb, soft gulp. Heard often: quiet |
| 17 | M08Tide | Maelstrom | 1.5 | 0.75 | A dark wave rolls across and drags everything back |
| 18 | M08Possess | Maelstrom, boss arrives | 1.4 | 0.54 | A huge shadow hand grabs, muffled, a seal burns on |
| 19 | L09Verdict | Gavel | 0.7 | 0.28 | Heavy stamp on paper and wood |
| 20 | L09Cage | Gavel, boss arrives | 1.4 | 0.58 | An iron cage drops, the lock snaps |
| 21 | L10Starfall | Massfall | 1.0 | 0.38 | A meteor falls and leaves a crater, crystal debris |
| 22 | L11Still | Framelock | 0.7 | 0.22 | Camera shutter with ice locking up |

## Wiring notes

- `CombatAudioCueData` routes each new recording by die and move. The opening plays once at cast time. Delayed markers keep their quiet material hits. Each move has a repeat interval so adjacent victims share a cue. Absorb has a 550 ms interval and low gain. `CombatAudioAssets` preloads eight players within the current combat voice budget.
- `S05.queen` works from pip one, while `S05.purelove` is the automatic beam. `M07.heavenfall` and `L11.freezeframe` own the tap signatures. Behead plays its short cut and Jump Cut keeps its existing material sound. The cage uses `L09.confiscate`.
- `MatchService` sends `RunKind` throughout the match. `StoryMusic.Select` plays the raid loop only during a playing raid. `UiSounds` preloads the loop and uses the existing music volume, ducking, loading fallback and results behavior.
- Run `python -B tests/luau/run.py combat_audio story_music spiral_audio raids moveset_raid_dice` to check cue routing, bank timing, concurrent voices and raid selection.

## Shibuya burning board

[BurnBoard.wav](../Assets/SFX/combat/banks/shibuya/BurnBoard.wav) (`74335122796911`) contains four regions with 200 ms guards. [BurnLoop](../Assets/SFX/combat/banks/shibuya/BurnLoop.wav) (`74780983692987`), [ShibuyaAmbience](../Assets/SFX/combat/banks/shibuya/ShibuyaAmbience.wav) (`112513745474369`) and [MetroHum](../Assets/SFX/combat/banks/shibuya/MetroHum.wav) (`99576972887756`) are independent loops. The [manifest](../Assets/SFX/combat/banks/shibuya/manifest.json) records the exact timing, loop seams and levels. The [uploads](../Assets/SFX/combat/banks/shibuya/uploads.json) record all four approved group asset IDs and WAV hashes.

| # | Name | Length (s) | When | Sound |
| --- | --- | ---: | --- | --- |
| 1 | BurnIgnite | 0.9 | A board cell catches fire | Asphalt cracks, a short gas whoosh, flames catch |
| 2 | BurnLoop | 4, seamless | While any cell burns | Close, dry crackle. Quiet; one loop for the whole board |
| 3 | BurnWarn | 1.6 | The flames grow, the die is about to lose its pip | Fire sucked upward, rising tone that ends at its peak |
| 4 | BurnPipLost | 0.8 | The die loses a pip | Hot clack of a pip popping off, ember scatter, small downward note |
| 5 | BurnDouse | 0.9 | A merge puts the fire out | Water on hot stone, big steam hiss, clean bright chime on top |
| 6 | ShibuyaAmbience | 30, seamless | Map background | Distant burning city: low fire rumble, far collapse, wind between towers, no voices, no sirens |
| 7 | MetroHum | 6, seamless | At the blue metro entrance | Cold electric hum, faint tunnel draught |

`BurnFx.Sync` resolves both boards together. Its initial snapshot starts any ongoing fire quietly. Later snapshots play one ignition per batch and share a single crackle until the last fire goes out. The server reports a successful merge or an actual lost pip against the retired fire's serial number. Each cell retains at most one result, sent for one simulation second. A spent empty fire makes no loss sound. A fire that replaces one in the same cell gets a fresh serial.

`BurnAudio` follows the earliest hot-cell deadline on `MatchClock`. The rise takes the final 1.6 simulation seconds, peaks at 1.597438 seconds at normal speed, and follows speed changes and pause offsets. Dousing a fire or moving its die cancels the pending rise. Board sound uses the SFX and master controls.

`SchoolAudio.BindShibuya` shares the existing map audio lifecycle. The city bed and metro hum follow ambience and master volume. The metro feeds one `Props.MetroEntrance.Glow_blue` emitter in Solo or two in Coop through a dedicated camera listener. Leaving the arena releases the players, wires, listener, emitters and settings subscriptions. Raid music, boss and Shrine continue on their own routes.

Sound created the original city, metro, fire and foley recordings. Additional water, flame, stone and debris layers are edits from the project's World 4 and dice recordings. Run `python -B tools/audio/render_shibuya.py` with NumPy, SciPy and soundfile to reproduce the four mono PCM16 masters. Run `python -B tests/luau/run.py burn raids combat_audio story_music spiral_audio moveset_raid_dice` for the related tests.

## Shibuya boss fight (to make)

The raid is one long fight now (`Rules/RaidFight`). The slash, the arrow, the shrine and the fire keep their sounds. These moments are silent until the files exist; they are not wired yet.

| # | Name | Length (s) | When | Main hit (s) | Sound |
| --- | --- | ---: | --- | ---: | --- |
| 1 | CutWarn | 1.0 | Board cells light up red | 0 | A blade drawn slowly across lacquer, thin and tense, ends open |
| 2 | DieStep | 0.3 | A die is dropped on an empty cell | 0.02 | Light lacquered dice tap with a small whoosh in front |
| 3 | CutHit | 0.6 | A cut takes a pip | 0 | Clean slice, then a pip clacks off |
| 4 | EmperorOpen | 1.2 | He is stunned and takes double damage | 0 | Heavy stagger, cracked bell, short rising shimmer that says "now" |
| 5 | ClashStart | 1.6 | A domain clash begins | 0.5 | Deep temple gong, air sucked in, a dome closing |
| 6 | ClashPulse | 4, seamless | While the clash runs | each second | Low heartbeat drum, one beat a second, no melody |
| 7 | ClashWin | 1.4 | Enough merges in time | 0.1 | Dome shatters like glass, bright chime on top |
| 8 | ClashLose | 1.4 | Too few merges, a life is lost | 0.2 | Dome slams shut, low thud, falling note |
| 9 | PhaseUp | 1.8 | He enters phase 2 or 3 | 0.4 | Growl-like brass swell and a taiko hit, no voice |
| 10 | LastSeconds | 1.0 | Once a second for the last 10 seconds of the timer | 0 | Dry wooden clapper tick |

## Tap to hit (to make)

Players tap bosses and boss objects now, and weapons are gone. These cues already play through `GameFeedbackAudio` with stand-in sounds (the old bat swing and hit, and a short region of the feedback bank), so a new file only needs its id in `GameFeedbackAudioAssets`.

| # | Name | Length (s) | When | Main hit (s) | Sound |
| --- | --- | ---: | --- | ---: | --- |
| 1 | PunchSwing | 0.25 | The character throws a punch | 0.05 | Quick sleeve whoosh, light, heard many times in a row |
| 2 | PunchHit | 0.3 | The punch lands on a boss or an object | 0 | Tight knuckle thud with a small crack on top, 3 or 4 variants so repeats do not tire |
| 3 | BossBreak | 1.2 | The break bar fills and the boss is stunned | 0 | Heavy crack like a guard shattering, then a short dizzy shimmer |

## The Culling (to make)

The second raid: three champions one after the other, a score bar with a clock, and rule cards. Until the files exist the bosses play the shared material sounds (`CombatAudioCueData`: Chime for High Roller, Stone for Grand Magistrate, Electric for Storm Sovereign), the raid plays the Shibuya theme, and the score and card moments are silent. Same format as above. A cast sound starts at the release of the move, a warning is one steady rise that ends at its peak.

### Bosses

| # | Name | Length (s) | When | Main hit (s) | Sound |
| --- | --- | ---: | --- | ---: | --- |
| 1 | BossSpawnHighRoller | 2.2 | Entrance | 0.2 | Lands light on his heels at 0.20, one step at 0.60, a cheeky brass sting as he points at 1.20 |
| 2 | RiseHighRoller | 1.4 | Warning of Reel Drop, Token Rain, Lucky Doors | end | Drums spinning up, ratchet clicks getting faster |
| 3 | LongRiseHighRoller | 3.0 | Warning of Jackpot Punch | end | Three lever pulls at 0.43, 0.83 and 1.20, then the drums spin until the whole room rattles |
| 4 | CastReelDrop | 1.3 | Dice drums fall on a column | 0 | Heavy drum lands on wood, small dice rattle inside |
| 5 | CastTokenRain | 1.3 | Big tokens land on the dice | 0.1 | Fat gold tokens clack down one after the other |
| 6 | CastLuckyDoors | 1.3 | A door slams down and seals a row | 0 | Sliding doors slam, latch snaps, neon buzz |
| 7 | CastJackpotPunch | 1.6 | The big punch | 0 | Huge fist hit, bells and tokens burst out after it |
| 8 | HighRollerPhase2 | 1.4 | Half his health is gone | 0.67 | Party horn swell, green spark crackle |
| 9 | BossDeathHighRoller | 1.9 | Death | 1.6 | Lever jams at 0.53, the drums wind down, he falls at 1.60 |
| 10 | BossSpawnGrandMagistrate | 2.2 | Entrance | 1.13 | Robe and chain, one crushing step onto stone at 1.13 |
| 11 | RiseGrandMagistrate | 1.4 | Warning of Gavel Fall, Verdict Seal, Iron Dock | end | A court room holding its breath, low organ-like tone rising. Iron Dock has three raps at 0.27, 0.57 and 0.83 |
| 12 | LongRiseGrandMagistrate | 3.0 | Warning of Scales of Law | end | Giant scales creak, chain links tighten one by one |
| 13 | CastGavelFall | 1.3 | Gavel slams a square | 0 | Massive wood on stone, dust |
| 14 | CastVerdictSeal | 1.3 | Wax seals on dice | 0 | Hot wax hiss, three heavy stamps |
| 15 | CastIronDock | 1.3 | The dock cages dice | 0 | Iron bars drop, lock turns |
| 16 | CastScalesOfLaw | 1.6 | The scales tip | 0 | One pan crashes down, deep bell |
| 17 | GrandMagistratePhase2 | 1.4 | Half his health is gone | 0.63 | Double gavel rap, pages tear loose in a wind |
| 18 | BossDeathGrandMagistrate | 1.9 | Death | 1.47 | One knee at 0.90, the gavel drops and he falls at 1.47 |
| 19 | BossSpawnStormSovereign | 2.2 | Entrance | 0.23 | A lightning bolt that turns into a landing at 0.23, sparks crawl away |
| 20 | RiseStormSovereign | 1.4 | Warning of Sky Spear, Charge Marks, Storm Anchor | end | Static climbing, hair-raising hum |
| 21 | LongRiseStormSovereign | 3.0 | Warning of Thunder Beast | end | Thunder rolling closer, a beast's growl made of electricity |
| 22 | CastSkySpear | 1.3 | Lightning spears hit cells | 0 | Dry crack of lightning, metal ring |
| 23 | CastChargeMarks | 1.3 | Charge orbs on dice | 0 | Three plucks of electricity, each one higher |
| 24 | CastStormAnchor | 1.3 | His staff slams into the ground | 0 | Copper staff into stone, a wide electric field opens |
| 25 | CastThunderBeast | 1.6 | The beast runs through a row | 0 | Electric roar passing from left to right, thunder behind it |
| 26 | StormSovereignPhase2 | 1.4 | A third of his health is gone | 0.6 | Roar with a thunder clap under it |
| 27 | StormSovereignPhase3 | 1.8 | Two thirds of his health are gone | 0.77 | The biggest one: the sky splits, then a constant crackle |
| 28 | BossDeathStormSovereign | 1.9 | Death | 1.47 | A laugh-like crackle at 1.10 (no voice), the charge drains away, falls at 1.47 |
| 29-31 | BossContact + boss name | 0.42 | Each hit of his moves | 0 | High Roller: token smack. Grand Magistrate: wood on stone. Storm Sovereign: short zap |
| 32-34 | BossBlock + boss name | 0.38 | A tap on his token, door, seal, scale, orb or staff | 0 | High Roller: gold clink. Grand Magistrate: wax and iron clack. Storm Sovereign: glassy zap |
| 35-37 | BossBreak + boss name | 0.84 | That object breaks | 0 | High Roller: gold shatters, tokens roll. Grand Magistrate: seal cracks, chain falls. Storm Sovereign: orb pops, sparks scatter |
| 38 | VerdictSealDue | 0.7 | A wax seal is left for 6 s and the die loses a pip | 0 | One gavel rap, a pip clacks off |
| 39 | ChargeMarksDue | 0.7 | A charge orb is left for 6 s and the die loses a pip | 0 | The orb discharges, a pip clacks off |

### Rounds and rule cards

| # | Name | Length (s) | When | Main hit (s) | Sound |
| --- | --- | ---: | --- | ---: | --- |
| 40 | ScoreUp | 0.2 | Points go up. Heard very often: quiet | 0 | Tiny glass tick, 3 pitches |
| 41 | RoundWon | 1.2 | The score bar is full | 0.1 | Bright rising three-note chime with a crowd-like shimmer (no voices) |
| 42 | RoundLost | 1.2 | The clock runs out, a life is lost | 0.1 | Buzzer made of low brass, a falling note |
| 43 | RuleOffer | 0.7 | Three rule cards slide in | 0.3 | Three card slides, each a little higher |
| 44 | RulePick | 0.8 | A card is picked | 0.05 | Card slap, then a warm power-up shimmer |
| 45 | ClockLow | 1.0 | Each of the last 10 seconds of a round | 0 | Wooden tick, a touch brighter than the Shibuya one |
| 46 | NextChampion | 2.0 | Between two bosses | 1.2 | A gate chain runs, the gate slams open, a drum hit |

### Map

| # | Name | Length (s) | When | Sound |
| --- | --- | ---: | --- | --- |
| 47 | CullingTheme | 90 to 120, seamless, stereo | The whole raid | Faster and more playful than Shibuya: drum and bass drums, slap bass, dark synth, a shamisen hook. Room for attacks |
| 48 | CullingAmbience | 30, seamless | Map background | Ruined city inside a dome: low barrier hum, wind through towers, a slow ferris wheel creak |
| 49 | BarrierGate | 6, seamless | At the purple gates | Soft electric curtain, small crystal clicks |

## The four Shibuya dice (made)

All 20 are in the game. Open sounds, Patchwork included, are in [SOUNDS_TO_MAKE.md](SOUNDS_TO_MAKE.md).

| # | Name | Die, move | Length (s) | Main hit (s) | Sound |
| --- | --- | --- | ---: | ---: | --- |
| 1 | SigS06 | Caldera, Skyfall (tap) | 2.7 | 0.80 | The mountain rumbles and draws breath, a meteor lands at 0.80, lava rain and crackling stone after |
| 2 | SigM09 | Sevensplit, Closing time (tap) | 2.1 | 0.80 | A clock ticks to a stop, cloth unwinds from a blade, one enormous clean cut at 0.80 that rings |
| 3 | SigL12 | Marionette, Absolute shot (tap) | 2.0 | 0.75 | Gears lock, energy climbs in steps, a wide cannon beam at 0.75, strings snap taut at 0.90 |
| 4 | SigL13 | Reefmaw, Swallow (tap) | 2.2 | 0.60 | Water is pulled back, giant jaws rise and slam shut at 0.60, a deep underwater gulp |
| 5 | S06Vents | Caldera, vents (every 5th attack) | 1.2 | 0.15 | Ground cracks, two gas jets light up |
| 6 | S06Beetles | Caldera, magma beetles (every 5th attack) | 0.7 | 0.40 | Small stone legs skitter, hot pops |
| 7 | S06Eruption | Caldera, eruption (every 7 s) | 1.3 | 0.40 | Pressure, then a short thick lava burst |
| 8 | S06Crater | Caldera, crater (every 9 s) | 1.5 | 0.45 | Rock floor gives way, glowing embers settle |
| 9 | M09Mark | Sevensplit, measure (every 3rd attack). Quiet | 0.4 | 0.10 | Chalk line drawn, tiny tick |
| 10 | M09Ratio | Sevensplit, ratio cut (every 7th attack) | 0.6 | 0.12 | Blunt cloth-wrapped blade, one heavy crack |
| 11 | M09Collapse | Sevensplit, collapse (every 7 s) | 1.2 | 0.40 | Wall cracks along one line, stone slabs fall |
| 12 | M09Grid | Sevensplit, grid (every 9 s) | 1.2 | 0.45 | Many fine lines drawn fast, all cut at once |
| 13 | L12Rocket | Marionette, rocket fist (every 4th attack) | 0.7 | 0.35 | Clamp opens, small thruster, metal knuckles |
| 14 | L12Cannon | Marionette, chest cannon (every 12th attack) | 1.2 | 0.35 | Hatch opens, charge, round warm beam |
| 15 | L12Strings | Marionette, strings (every 9 s) | 0.9 | 0.30 | Wires whip out and pull tight, wood creaks |
| 16 | L12Spare | Marionette, spare puppet (every 5 s) | 0.9 | 0.30 | Wooden joints unfold, small music box note |
| 17 | L13Gnaw | Reefmaw, second bite (every 3rd attack). Quiet | 0.4 | 0.12 | Quick wet snap of teeth |
| 18 | L13Shoal | Reefmaw, shoal (every 4th attack) | 0.8 | 0.30 | Small fish rush past in bubbles, several nibbles |
| 19 | L13Riptide | Reefmaw, riptide (every 8 s) | 1.3 | 0.50 | Wave rolls in and drags back out |
| 20 | L13Lagoon | Reefmaw, lagoon (every 9 s) | 1.4 | 0.30 | Water fills the floor, slow bubbles underneath |
