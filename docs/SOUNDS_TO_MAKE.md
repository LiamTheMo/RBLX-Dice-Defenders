# Sounds to make (31)

All 31 sounds are wired in the Studio project. The “Now” column records the previous stand-ins. The 82 raid sounds under “Already made” are the earlier set.

The individual WAVs and the delivery archive are in `Assets/SFX/combat/banks/secret_drops`. See `uploads.json` for the seven Roblox assets and `regions.json` for the 26 one-shots in the two banks. The four scores use the music slider and the stall uses ambience. Drum, circuit and token pitches cycle in play.

The four Secret scenes were checked through their reveals in Studio. The first tap seeks to the burst. Patchwork’s Unravel has a first peak at 0.34 s and its loudest peak at 0.89 s. All 31 WAVs passed the duration, channel, peak and bank spacing checks.

## Rules for every sound

- 44.1 kHz WAV, mono (the music: stereo). Peak at or below -3 dBTP.
- The sound starts at 0 ms, no silence in front. Leave 200 ms of silence between sounds that share one file.
- Main hit = the loudest moment, in seconds from the start. It has to land on that time.
- Warnings are one steady rise that ends at its peak.
- Keep deep sub short: the game adds a quiet thump of its own on delayed hits.
- No words, no voices, no recognizable anime samples.
- Name each file exactly like the Name column.

## A. Cutscenes of the Secret drops (4, make these first)

**To make again (2026-12-25):** the four scenes were rebuilt and are faster, so the first tracks no longer fit; until the new ones are in, the game plays the old music faster up to the burst. Each scene now has a video, a brief with every sound to the millisecond, a cue sheet and a timeline chart in `Assets/Models/Dice/_overhaul_v3/drops_v2/audio/` (written by `tools/audio/drop_briefs.py` from the scene's code). Deliver two files a scene: the music (`DropScore...`) and all effects in place (`DropScene...`).

One stereo track each, exactly as long as the scene. The bosses' own recorded entrances, attacks and deaths already play on top, as do RevealChargeSecret (at "die forms") and RevealSlamSecret (at "die bursts out"). So the track is music, room and set pieces, with space at every boss attack.
Where: right after a drop of that die, `Play/RaidDropShow`. Now: no music, only the boss sounds.

| # | Name | Length (s) | Scene | Beats (s) |
| --- | --- | ---: | --- | --- |
| 1 | DropScoreSanguine | 14.91 | Crimson Knight in a cathedral. Church organ, low strings, blade metal | 0.81 he appears; 1.89 a fan of swords; 4.08 slash at the camera; 4.77 the hall breaks, organ at full; 7.15 last slash; 8.85 ruby heart; silence from 10.17; **10.31 the die bursts out**; tail to 14.91. Brief: [S04](../Assets/Models/Dice/_overhaul_v3/drops_v2/audio/S04_sound_brief.md) |
| 2 | DropScoreCaldera | 15.72 | Hex Emperor on a volcano. Taiko, temple bell, lava roar | 0.81 he appears; 3.15 one clean cut; 6.15 the arrow flies; 7.42 the volcano erupts; 9.38 molten core; silence from 10.78; **10.92 the die bursts out**; tail to 15.72. Brief: [S06](../Assets/Models/Dice/_overhaul_v3/drops_v2/audio/S06_sound_brief.md) |
| 3 | DropScoreSoulbound | 19.51 | The three Culling champions in the arena. Drum and bass, each boss with his own colour | 0.75 High Roller; 3.79 Grand Magistrate; 6.82 Storm Sovereign; 11.71 all three strike; 13.29 three streams; silence from 14.57; **14.71 the die bursts out**; tail to 19.51. Brief: [S05](../Assets/Models/Dice/_overhaul_v3/drops_v2/audio/S05_sound_brief.md) |
| 4 | DropScorePatchwork | 16.03 | Seam Shifter in his sewing room. Broken music box, plucked strings, creaking thread | 0.81 he appears; 3.12 hundreds of threads; 4.63 puppet hands; 7.85 he tears apart; 9.69 needles sew; silence from 11.09; **11.23 the die bursts out**; tail to 16.03. Brief: [S07](../Assets/Models/Dice/_overhaul_v3/drops_v2/audio/S07_sound_brief.md) |

## B. Patchwork, the new Secret die (7)

Voice of the die: bone needles, thread pulled through thick cloth, a small broken music box. Where: in a match.

| # | Name | Length (s) | When | Main hit (s) | Sound | Now |
| --- | --- | ---: | --- | ---: | --- | --- |
| 5 | SigS07 | 2.4 | Unravel, its tap ability | 0.34 and 0.89 | Cloth floor rips open at 0.34, patched hands climb out and slap down at 0.89, the seam is pulled shut | Hollowcrown's ghosts |
| 6 | S07Sew | 0.9 | Another die is merged into it and sewn on | 0.10 | Needle punches through, three fast stitches, thread pulled tight, one music box note | the normal merge |
| 7 | S07Stitch | 0.6 | Every 4th hit, thread ties three enemies. Heard often: quiet | 0.27 | Thread whips out and snaps tight | blade layer |
| 8 | S07Fist | 1.0 | Every 9 s | 0.22 | A giant stuffed fist slams up through the floor, heavy but soft, seams creak | blade layer |
| 9 | S07Crown | 0.8 | Evolution 1, every 3rd hit. Quiet | 0.50 | A crown of needles opens and fires | blade layer |
| 10 | S07Masterpiece | 1.7 | Evolution 2, every 7 s | 0.88 | Patches fly out like birds, then one huge cross stitch is drawn tight | blade layer |
| 11 | S07Spools | 1.4 | Pip 7, every 12 s | 0.20 | Tall needles hammer into the ground one after another, spools start to spin | blade layer |

## C. New moves of older dice (6)

Where: in a match. Now: each plays the general material sound of its die.

| # | Name | Length (s) | Die and move | Main hit (s) | Sound |
| --- | --- | ---: | --- | ---: | --- |
| 12 | L04Whistle | 1.9 | Dream Rail, Whistle (tap): the express throws everyone back | 0.65 | Two-tone steam whistle at 0, the train rushes through at 0.20, big hit at 0.65, it fades away |
| 13 | M01Wail | 1.8 | Dreadwing, Wail (tap): all enemies freeze in fear | 0.20 | Wide wing beat and a metallic shriek that is clearly not a voice, then cold silence |
| 14 | L01Devour | 1.2 | Carapax, Apex (tap): it eats one of your dice | 0.15 | Quick bite, hard crunch of a lacquered die, deep gulp, then a heavier hit |
| 15 | R16Forfeit | 1.2 | Vowcoin, Forfeit (tap): a weak die is given up, all dice hit harder | 0.10 | A die cracks and falls to dust, a warm chime rises out of it |
| 16 | E11Reshape | 0.9 | Soulmold, every 30 s: a lonely die becomes a match for another | 0.40 | Wet clay kneaded and turned, a soft pop into the new shape |
| 17 | E10Litter | 0.8 | Shadowpack, wave start: a free Shadowpack joins | 0.25 | Small paws land, shadow whoosh, a short playful growl |

## D. The Culling raid, tasks (9)

| # | Name | Length (s) | When | Main hit (s) | Sound | Where | Now |
| --- | --- | ---: | --- | ---: | --- | --- | --- |
| 18 | TaskReels | 1.2 | High Roller's drums light up on the board | 0.3 | Three wooden drums start spinning, bright brass sting | raid, High Roller | ClashStart |
| 19 | DrumLit | 0.4 | A matching die lands on a drum | 0.02 | Drum locks with a solid clack, one short bell. 3 pitches, rising | raid, High Roller | RulePick |
| 20 | TaskLaws | 1.2 | Grand Magistrate reads a law | 0.4 | Paper unrolls, one gavel rap | raid, Grand Magistrate | ClashStart |
| 21 | LawKept | 0.6 | A law is kept | 0.05 | Stamp on paper, warm low chime | raid, Grand Magistrate | RulePick |
| 22 | LawBroken | 0.8 | A law is broken, a die loses a pip | 0.05 | Gavel cracks, chain pulls tight, a pip clacks off | raid, Grand Magistrate | CutHit |
| 23 | TaskCircuit | 1.2 | The two rods rise on the board | 0.3 | Metal rods slam up, electricity starts to hum | raid, Storm Sovereign | ClashStart |
| 24 | CircuitLink | 0.35 | The chain of dice grows by one | 0 | Short electric snap. 3 pitches, rising | raid, Storm Sovereign | nothing |
| 25 | SovereignStep | 0.5 | Storm Sovereign walks towards the base, each step | 0.05 | Heavy bare step on stone with a small spark | raid, Storm Sovereign | nothing |
| 26 | ThrownBack | 1.4 | He is thrown back along the lane | 0.1 | Big electric burst, body dragged over stone, low rumble | raid, Storm Sovereign | ClashWin |

## E. Market and Raid Tokens (5)

| # | Name | Length (s) | When | Main hit (s) | Sound | Where | Now |
| --- | --- | ---: | --- | ---: | --- | --- | --- |
| 27 | RevealToken | 0.45 | A Raid Token reward lands on screen | 0 | Thick stamped metal token on wood, low bell ring. Darker than the gold coins | reward show, quiet layer on the slam | the plain slam |
| 28 | RewardCollectToken | 0.18, 3 pitches | Each token that flies into the counter | 0 | Small dull metal tick | lobby currency row | nothing |
| 29 | MarketBuy | 0.7 | A purchase goes through | 0.05 | Coins swept off a wooden counter, a till bell | both market menus, BUY | the reward show only |
| 30 | MarketSoldOut | 0.35 | The SOLD OUT stamp lands on an offer | 0.03 | Fat rubber stamp on paper | both market menus | nothing |
| 31 | MarketStall | 20, seamless | You stand near a stall | none | Quiet: cloth awning in the wind, wood creaks, small wind chimes, paper lanterns | lobby, at both stalls | nothing |

# Already made (82)

## 1. The Culling raid (49)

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
| 29 | BossContactHighRoller | 0.42 | Each hit of his moves | 0 | Token smack |
| 30 | BossContactGrandMagistrate | 0.42 | Each hit of his moves | 0 | Wood on stone |
| 31 | BossContactStormSovereign | 0.42 | Each hit of his moves | 0 | Short zap |
| 32 | BossBlockHighRoller | 0.38 | A tap on the object he placed | 0 | Gold clink |
| 33 | BossBlockGrandMagistrate | 0.38 | A tap on the object he placed | 0 | Wax and iron clack |
| 34 | BossBlockStormSovereign | 0.38 | A tap on the object he placed | 0 | Glassy zap |
| 35 | BossBreakHighRoller | 0.84 | That object breaks | 0 | Gold shatters, tokens roll |
| 36 | BossBreakGrandMagistrate | 0.84 | That object breaks | 0 | Seal cracks, chain falls |
| 37 | BossBreakStormSovereign | 0.84 | That object breaks | 0 | Orb pops, sparks scatter |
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

## 2. The four Shibuya dice (20)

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

## 3. Shibuya boss fight (10)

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

## 4. Tap to hit (3)

| # | Name | Length (s) | When | Main hit (s) | Sound |
| --- | --- | ---: | --- | ---: | --- |
| 1 | PunchSwing | 0.25 | The character throws a punch | 0.05 | Quick sleeve whoosh, light, heard many times in a row |
| 2 | PunchHit | 0.3 | The punch lands on a boss or an object | 0 | Tight knuckle thud with a small crack on top, 3 or 4 variants so repeats do not tire |
| 3 | BossBreak | 1.2 | The break bar fills and the boss is stunned | 0 | Heavy crack like a guard shattering, then a short dizzy shimmer |
