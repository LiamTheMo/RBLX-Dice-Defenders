# Sound audit

## Delivery for this audit

All 97 requested sounds are wired. The tables below preserve the original brief and pre-change file locations. The four Secret drops also have separate score and effects tracks, timed from the first frame of each new edit. Their 68 cue rows live alongside the reference movies in `Assets/Models/Dice/_overhaul_v3/drops_v2/audio`.

- Open `Assets/SFX/combat/banks/phase_drops/Listen.html` for the 105 individual WAVs. Each Secret drop mixes its boss, contact, death and reveal sounds into the scene track. The preview and the game use the same two continuous tracks. Keep the separate combat cues enabled for ordinary matches only.
- The same directory holds the approved group asset IDs in `uploads.json`, the 93 guarded one-shot regions in `regions.json`, and loop and cutscene measurements in `loops.json` and `scenes.json`.
- `tools/audio/render_phase_drops.py loops banks scenes package` recreates the masters and previews from the original source recordings. Re-rendering does not upload audio.
- `tests/luau/phase_drops.spec.luau` checks the move routes, playback guards, wave transitions and drop clocks.

## Original audit

- 97 items to make: 12 boss phase stings (silent), 12 music, event, menu and ambience items, 33 tap abilities and 40 evolution moves that only play a shared material sound.
- All 31 sounds in SOUNDS_TO_MAKE.md are in code, have asset ids and have a trigger.
- No key is played without an asset id. No id is 0 or empty. Checked from code only, not by listening in Studio.
- 10 declared keys are never played (6 trait, 3 combat, 1 boss phase).
- 12 uploaded ids are not used (all look replaced or removed). The 7 audio specs pass.

## Original cue brief

Sounds are mono 44.1 kHz WAV, peak at or below -3 dBTP, sound starts at 0 ms. Music is stereo. No voices and no recognisable anime samples.
Times for ability rows come from the move's visual beat, rounded to 0.5-2.6 s. A main hit of 0.02 means the attack is at the start.
File paths are inside `src`.
A new die move sound also needs one row in `moveCues` (client/Controllers/Effects/CombatAudioCueData.luau). A phase sting only needs its key in CombatAudioAssets.luau.

### Boss phase stings (make first)

| Name | Where it plays | Now | Length s | Main hit s | What to design |
| --- | --- | --- | ---: | ---: | --- |
| KingAntPhase2 | King Ant enters phase 2. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.6 | 0.53 | Materials: insect chitin, dry wing buzz. A rising gather, then one roar made of instruments. |
| KingAntPhase3 | King Ant enters phase 3. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 2.0 | 0.67 | Materials: insect chitin, dry wing buzz. A ground stomp first, then a bigger roar made of instruments. The most dangerous version. |
| MageOrcPhase2 | Mage Orc enters phase 2. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.6 | 0.57 | Materials: staff knock, green fire, bone charms. A rising gather, then one roar made of instruments. |
| MageOrcPhase3 | Mage Orc enters phase 3. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 2.0 | 0.67 | Materials: staff knock, green fire, bone charms. A ground stomp first, then a bigger roar made of instruments. The most dangerous version. |
| CrimsonKnightPhase2 | Crimson Knight enters phase 2. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.6 | 0.57 | Materials: armour plates, sword steel, deep horn. A rising gather, then one roar made of instruments. |
| CrimsonKnightPhase3 | Crimson Knight enters phase 3. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 2.0 | 0.67 | Materials: armour plates, sword steel, deep horn. A ground stomp first, then a bigger roar made of instruments. The most dangerous version. |
| CrescentLordPhase2 | Scythe Demon enters phase 2. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.3 | 0.47 | Materials: long scythe steel, night wind. A rising gather, then one roar made of instruments. |
| CrescentLordPhase3 | Scythe Demon enters phase 3. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.6 | 0.67 | Materials: long scythe steel, night wind. A ground stomp first, then a bigger roar made of instruments. The most dangerous version. |
| DrumbeatFiendPhase2 | Fist Demon enters phase 2. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.3 | 0.47 | Materials: war drum skin, fist thuds. A rising gather, then one roar made of instruments. |
| DrumbeatFiendPhase3 | Fist Demon enters phase 3. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.6 | 0.77 | Materials: war drum skin, fist thuds. A ground stomp first, then a bigger roar made of instruments. The most dangerous version. |
| MountainSerpentPhase2 | Rainbow Demon enters phase 2. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.3 | 0.47 | Materials: rock scales grinding, deep horn, glass shimmer. A rising gather, then one roar made of instruments. |
| MountainSerpentPhase3 | Rainbow Demon enters phase 3. client/Controllers/Effects/CombatAudio.luau:378 (key built as model..hook) | silent | 1.6 | 0.77 | Materials: rock scales grinding, deep horn, glass shimmer. A ground stomp first, then a bigger roar made of instruments. The most dangerous version. |

### Music, events, menus, ambience

| Name | Where it plays | Now | Length s | Main hit s | What to design |
| --- | --- | --- | ---: | ---: | --- |
| BossMusic | Any boss wave in worlds 1-4. client/Controllers/Effects/StoryMusic.luau:16 | world music keeps playing | 96 loop | none | Stereo seamless loop. Fast taiko, low brass and string stabs, no melody that fights the attack warnings. Urgent. |
| MiniBossSpawn | A mini-boss (Brute) wave begins. client/Controllers/WaveTrackLogic.luau:13 | silent | 1.2 | 0.15 | Heavy footfall, a low horn and a short metal rattle. Warning, smaller than a boss. |
| BossWaveWarning | The next wave is a boss wave (wave counter rolls to it). client/Controllers/Hud.luau:1451 | silent | 1.6 | 0.60 | Two deep gong-like hits and a rising drone. Dread. Needs a small code hook. |
| WaveStart | A new wave starts. client/Controllers/Hud.luau:1389 | silent | 0.6 | 0.05 | Short wooden drum pair and a light bell. Alert, not tiring. Needs a small code hook. |
| WaveClear | Last enemy of a wave falls. client/Controllers/Hud.luau:1389 | silent | 0.9 | 0.10 | Rising two-note glass chime with a few coin ticks. Relief. Needs a small code hook. |
| MergeDenied | A die is dropped on a die it cannot merge with and drops back. client/Controllers/BoardView.luau:730 | silent | 0.3 | 0.02 | Dull double wooden tock, falling pitch. Friendly no. |
| UiError | A menu action is refused (not enough currency, locked). client/Controllers/UiSounds.luau:76 | normal click | 0.35 | 0.02 | Muted low two-note knock. Soft refusal. |
| UiEquip | A deck or item is equipped. client/Controllers/Lobby.luau:439 | normal click | 0.45 | 0.03 | Die clicks into a lacquer slot with a small metal latch. |
| LevelUp | Player level up effect. client/Controllers/Lobby.luau:447 | XP collect tick | 1.6 | 0.15 | Rising glass arpeggio, one bright bell, sparkle tail. Proud. |
| RiftAmbience | World 1 map background. client/Controllers/BoardView.luau:143 (only World 4 and raids bind ambience) | silent | 30 loop | none | Deep cave air, rare water drips, distant crystal hum. Mono seamless. Needs a bind like World 4. |
| RoomsAmbience | World 2 map background. client/Controllers/BoardView.luau:143 | silent | 30 loop | none | Wooden halls creaking, paper doors sliding far off, soft lantern buzz. Mono seamless. |
| SpiralAmbience | World 3 map background. client/Controllers/BoardView.luau:143 | silent | 30 loop | none | Wind through narrow streets, far temple bell, wire hum. Mono seamless. |

### Tap abilities with no own sound

| Name | Where it plays | Now | Length s | Main hit s | What to design |
| --- | --- | --- | ---: | ---: | --- |
| C01Overflow | Manacite, overflow (tap ability). shared/Movesets/Common.luau:40 | material sound only (Crystal) | 0.9 | 0.30 | A full mana crystal hums, cracks open and throws a burst of glass splinters. Bright, release of stored power. |
| C03Slam | Mauler, slam (tap ability). shared/Movesets/Common.luau:88 | material sound only (Stone) | 2.0 | 0.50 | Heavy frost hammer drops, stone floor cracks, ice spikes snap up. Cold and weighty. |
| C09Flock | Corvid, flock (tap ability). shared/Movesets/Common.luau:456 | material sound only (Wind + Shadow) | 0.6 | 0.02 | Sharp wing flaps, a rush of many feathers, short dry whoosh away. Dark and quick. |
| C12Crush | Telekin, crush (tap ability). shared/Movesets/Common.luau:610 | material sound only (Shadow + Stone) | 1.0 | 0.02 | Air pulls inward with a low warble, then stone and glass squeeze with one thud. Eerie. |
| C13Rain | Paper Tag, rain (tap ability). shared/Movesets/Common.luau:661 | material sound only (Chime + Shadow) | 1.0 | 0.02 | Stacks of paper flutter down, several tags slap and stick, a wax seal thumps. Ritual, crisp. |
| C17Bellow | Hushword, bellow (tap ability). shared/Movesets/Common.luau:757 | material sound only (Shadow + Stone) | 0.6 | 0.02 | A struck metal bowl swells into a deep pressure wave that rattles wood. No voice. Booming. |
| C19Reversal | Mender, reversal (tap ability). shared/Movesets/Common.luau:832 | material sound only (Chime + Machine) | 0.7 | 0.10 | Clock ticks run backwards and speed up, then a warm healing chime. Hopeful. |
| C20Rain | Poppet, rain (tap ability). shared/Movesets/Common.luau:885 | material sound only (Stone + Shadow) | 0.9 | 0.02 | Nails whistle down, several hammer into wood, a taut thread creaks. Uneasy. |
| E01Extract | Umbra, extract (tap ability). shared/Movesets/Epic.luau:77 | material sound only (Shadow + Crystal) | 1.5 | 0.17 | A shadow is dragged out of the floor with a wet hiss, then dark crystals ring. Ominous. |
| E03Deepwinter | Rimelord, deepwinter (tap ability). shared/Movesets/Epic.luau:251 | material sound only (Wind) | 1.4 | 0.20 | Wind drops to silence, then a wide ice sheet freezes with long cracking. Vast and cold. |
| E04Sky | Ardent, sky (tap ability). shared/Movesets/Epic.luau:47 | material sound only (Charge + Flame) | 0.9 | 0.18 | Flames roar upward, a short rising whistle, fire rain lands. Fierce. |
| E05Absolution | Penance, absolution (tap ability). shared/Movesets/Epic.luau:310 | material sound only (Charge + Stone) | 2.6 | 0.23 | Iron chains drag up, a great bell tolls once, links settle. Solemn. |
| E06Ruin | Scargale, ruin (tap ability). shared/Movesets/Epic.luau:348 | material sound only (Charge + Wind) | 1.5 | 0.18 | Two huge crossing air cuts tear stone, gale tail. Violent and clean. |
| E07Throw | Grasp, throw (tap ability). shared/Movesets/Epic.luau:116 | material sound only (Charge + Shadow) | 0.8 | 0.21 | Energy gathers in a grip, rings whine, a hard fling and whoosh. Tense then free. |
| E08Finale | Dissonance, finale (tap ability). shared/Movesets/Epic.luau:413 | material sound only (Charge + Chime) | 1.0 | 0.13 | A ghost organ chord with falling glass notes and one low key slam. Grand and off-key. |
| E09Quake | Snapfist, quake (tap ability). shared/Movesets/Epic.luau:449 | material sound only (Charge + Strike) | 2.6 | 0.17 | Springs wind tight, two padded punches into the ground, floor cracks, debris. Bouncy but heavy. |
| E10Flood | Shadowpack, flood (tap ability). shared/Movesets/Epic.luau:514 | material sound only (Charge + Shadow) | 2.6 | 0.20 | Thick ink surges, many jaws snap in quick series, shadow drains away. Swarming. |
| E11Remold | Soulmold, remold (tap ability). shared/Movesets/Epic.luau:562 | material sound only (Charge + Toxin) | 1.0 | 0.19 | Wet clay slaps and twists, a soul whisper of air, soft pop into a new shape. Strange. |
| E12Calm | Black Spark, calm (tap ability). shared/Movesets/Epic.luau:615 | material sound only (Electric + Wind) | 1.1 | 0.02 | The crackle of black lightning winds down into one clear low tone. Stillness. |
| R01Judgement | Verdict, judgement (tap ability). shared/Movesets/Rare.luau:171 | material sound only (Chime) | 0.9 | 0.35 | One gavel rap, a golden seal stamps, short brass shine. Official and final. |
| R02Jackpot | Bounty, jackpot (tap ability). shared/Movesets/Rare.luau:209 | material sound only (Charge + Crystal) | 2.1 | 0.90 | Chest lid creaks open, coin fountain spills and settles with a bell. Rich. |
| R04Hellbite | Gate Hound, hellbite (tap ability). shared/Movesets/Rare.luau:90 | material sound only (Shadow) | 1.1 | 0.50 | Chain collar rattle, blue flame whoosh, giant jaws snap shut. Predatory. |
| R05Fog | Haze, fog (tap ability). shared/Movesets/Rare.luau:31 | material sound only (Charge + Water) | 1.0 | 0.24 | Cold mist hisses out, small ice crystals tinkle. Quiet and creeping. |
| R07Score | Taiko, score (tap ability). shared/Movesets/Rare.luau:315 | material sound only (Charge + Strike) | 0.8 | 0.02 | Three festival drum hits rising, stick clacks, one ringing brass disc. Driving. |
| R08Rage | Bamboo, rage (tap ability). shared/Movesets/Rare.luau:368 | material sound only (Charge + Flame) | 1.0 | 0.02 | Bamboo poles knock and split, flames flare. Snappy and hot. |
| R09Ballet | Silkflip, ballet (tap ability). shared/Movesets/Rare.luau:413 | material sound only (Blade + Impact) | 0.6 | 0.02 | Silk whips through the air, two fans snap open. Light and elegant. |
| R10Omen | Maleye, omen (tap ability). shared/Movesets/Rare.luau:458 | material sound only (Shadow) | 1.6 | 0.02 | Stone eyelids grind open, a low beam hum, a snap shut. Watchful. |
| R11Finale | Bassline, finale (tap ability). shared/Movesets/Rare.luau:511 | material sound only (Machine + Crystal) | 0.6 | 0.02 | Deep bass pulse, three notes stacked, speaker thump. Loud and tight. |
| R12Ghosts | Brolly, ghosts (tap ability). shared/Movesets/Rare.luau:552 | material sound only (Wind + Impact) | 2.6 | 0.02 | Umbrellas pop open one after another, airy ghost whoosh, golden splash. Playful and spooky. |
| R13Comet | Hemobow, comet (tap ability). shared/Movesets/Rare.luau:609 | material sound only (Blade) | 0.7 | 0.15 | Bowstring creaks and releases, crystal arrow tears past like a comet, glass impact. Swift. |
| R14Nightfall | Duskveil, nightfall (tap ability). shared/Movesets/Rare.luau:670 | material sound only (Shadow) | 2.6 | 0.10 | Heavy curtain sweeps closed, a soft deep hush, faint star chimes. Calm and dark. |
| R15Encore | Clapswap, encore (tap ability). shared/Movesets/Rare.luau:718 | material sound only (Pop) | 0.6 | 0.05 | A single big gloved clap, two quick swap whooshes. Cheerful. |
| S04Crimsonvow | Sanguine, crimsonvow (tap ability). shared/Movesets/Secret.luau:150 | material sound only (Charge + Blade) | 2.6 | 1.60 | Sword drawn and held, a crystal rose grows with fine glass ticks, hard ruby burst. Noble. |

### Evolution moves with no own sound

| Name | Where it plays | Now | Length s | Main hit s | What to design |
| --- | --- | --- | ---: | ---: | --- |
| L03Crimson | Lunaris, crimson (evolution 1 move). shared/Movesets/Legendary.luau:246 | material sound only (Blade) | 0.9 | 0.30 | Low glass eclipse swell, one wide crescent cut. Cold turning red. |
| L04Express | Dream Rail, express (evolution 1 move). shared/Movesets/Legendary.luau:47 | material sound only (Machine) | 1.1 | 0.45 | Rail clack speeding up, ghost train rush, steam blast. Fast. |
| L05Missiles | Gigabot, missiles (evolution 1 move). shared/Movesets/Legendary.luau:307 | material sound only (Machine + Impact) | 0.8 | 0.25 | Hatches clunk open, a volley of small rockets hiss out, metal pops. Mechanical. |
| L06Twin | Phantom, twin (evolution 1 move). shared/Movesets/Legendary.luau:367 | material sound only (Wind + Impact) | 0.6 | 0.05 | A doubled airy slash, the second copy a fifth higher. Ghostly. |
| L07Implode | Sealcube, implode (evolution 1 move). shared/Movesets/Legendary.luau:438 | material sound only (Crystal) | 0.7 | 0.04 | Panels fold inward with wooden clacks, air sucked shut, glass snap. Sealing. |
| L09Court | Gavel, court (evolution 1 move). shared/Movesets/Legendary.luau:574 | material sound only (Stone) | 1.8 | 0.45 | Wood benches rise, two gavel raps, stone hush. Grave. |
| L10Horizon | Massfall, horizon (evolution 1 move). shared/Movesets/Legendary.luau:633 | material sound only (Crystal + Impact) | 2.6 | 0.02 | Low bending hum opens, rocks grind inward, soft collapsing thud. Cosmic. |
| L11Doubletake | Framelock, doubletake (evolution 1 move). shared/Movesets/Legendary.luau:691 | material sound only (Machine + Impact) | 0.6 | 0.02 | Two identical camera shutter snaps with a tape rewind between. Quick. |
| L11Directorscut | Framelock, directorscut (evolution 1 move). shared/Movesets/Legendary.luau:693 | material sound only (Machine + Sparkle) | 0.9 | 0.27 | Clapperboard snap, film ripped, two sharp cuts. Decisive. |
| M01Wyrm | Dreadwing, wyrm (evolution 1 move). shared/Movesets/Mythic.luau:97 | material sound only (Flame + Shadow) | 0.8 | 0.24 | Iron wing beat and a narrow jet of fire. Fierce. |
| M01Sovereign | Dreadwing, sovereign (evolution 2 move). shared/Movesets/Mythic.luau:105 | material sound only (Flame + Shadow) | 0.8 | 0.24 | Heavier double wing beat, crown-like metal ring over a roaring fire jet. Royal. |
| M01Reign | Dreadwing, reign (evolution 1 move). shared/Movesets/Mythic.luau:127 | material sound only (Flame + Impact) | 1.2 | 0.36 | A wheel of flame spins up and bursts, iron clang. Commanding. |
| M01Nightmare | Dreadwing, nightmare (evolution 2 move). shared/Movesets/Mythic.luau:135 | material sound only (Flame + Impact) | 1.2 | 0.36 | Reversed fire inhale, a dull iron toll, black flame burst. Dreadful. |
| M02Eight | Solstice, eight (evolution 1 move). shared/Movesets/Mythic.luau:196 | material sound only (Flame) | 0.7 | 0.13 | Eight fast sun-blade whooshes ending in one bright ring. Radiant. |
| M02Clear | Solstice, clear (evolution 2 move). shared/Movesets/Mythic.luau:203 | material sound only (Flame + Impact) | 0.6 | 0.02 | A wide sweep of flame that leaves a clean bell note. Purifying. |
| M03Rake | Hellrush, rake (evolution 1 move). shared/Movesets/Mythic.luau:261 | material sound only (Wind + Blade) | 0.6 | 0.05 | Three metal claws scrape across stone. Feral. |
| M03Cross | Hellrush, cross (evolution 2 move). shared/Movesets/Mythic.luau:267 | material sound only (Wind + Blade) | 0.6 | 0.05 | Two crossing claw rakes, the second harder, chain jerk. Frenzied. |
| M04Rift | Twin Void, rift (evolution 1 move). shared/Movesets/Mythic.luau:34 | material sound only (Shadow + Impact) | 2.6 | 0.02 | Two tones, one high one low, spiral together and tear the floor open into a long hum. Unstable. |
| M05Cards | Joker, cards (evolution 1 move). shared/Movesets/Mythic.luau:299 | material sound only (Chime + Impact) | 0.5 | 0.04 | A fan of cards flicks out and several stick. Sly. |
| M05Encore | Joker, encore (evolution 2 move). shared/Movesets/Mythic.luau:305 | material sound only (Chime + Impact) | 0.6 | 0.16 | Card riffle, crooked music box sting, one card slap. Mocking. |
| M06Spore | Growth, spore (evolution 1 move). shared/Movesets/Mythic.luau:328 | material sound only (Toxin + Impact) | 1.1 | 0.54 | A seed pod swells and bursts into a soft dust puff. Organic. |
| M06Wildbloom | Growth, wildbloom (evolution 2 move). shared/Movesets/Mythic.luau:336 | material sound only (Toxin) | 1.0 | 0.30 | Vines creak out fast, many buds pop open. Lush. |
| M07Soulcut | Nullblade, soulcut (evolution 1 move). shared/Movesets/Mythic.luau:375 | material sound only (Blade + Strike) | 0.6 | 0.02 | One very thin blade cut with a long cold ring. Precise. |
| M07Threepart | Nullblade, threepart (evolution 2 move). shared/Movesets/Mythic.luau:382 | material sound only (Blade + Impact) | 0.7 | 0.10 | Three-section staff: three wooden-metal knocks in rising speed. Disciplined. |
| M07Reaper | Nullblade, reaper (evolution 2 move). shared/Movesets/Mythic.luau:390 | material sound only (Blade + Wind) | 1.0 | 0.30 | Chain spins, spearhead strikes, short low ring. Grim. |
| M08Legion | Maelstrom, legion (evolution 1 move). shared/Movesets/Mythic.luau:460 | material sound only (Shadow + Impact) | 0.6 | 0.02 | Many small wisps rush forward in a rolling wave of air and water. Swarming. |
| M08Eye | Maelstrom, eye (evolution 2 move). shared/Movesets/Mythic.luau:468 | material sound only (Shadow + Impact) | 2.6 | 0.02 | A deep water funnel turns, a heavy low pulse as the eye opens. Menacing. |
| M09Seventenths | Sevensplit, seventenths (evolution 2 move). shared/Movesets/Mythic.luau:517 | material sound only (Blade + Strike) | 0.9 | 0.18 | A measured tick tick, then one blunt cleaver chop. Exact. |
| S01Armada | Abductor, armada (evolution 1 move). shared/Movesets/Secret.luau:241 | material sound only (Machine + Impact) | 0.6 | 0.02 | Several saucer hums sweep in, quick light beam pulses. Alien. |
| S01Descent | Abductor, descent (evolution 2 move). shared/Movesets/Secret.luau:247 | material sound only (Machine + Impact) | 0.6 | 0.05 | A huge engine drone drops in pitch, landing pressure wave. Overwhelming. |
| S02Wide | Ruinshrine, wide (evolution 1 move). shared/Movesets/Secret.luau:328 | material sound only (Blade + Impact) | 0.6 | 0.02 | One very long blade slice through air and timber. Sharp. |
| S02Ten | Ruinshrine, ten (evolution 1 move). shared/Movesets/Secret.luau:335 | material sound only (Blade + Wind) | 0.6 | 0.02 | Ten tiny cuts in a fast burst ending in a ring. Relentless. |
| S02King | Ruinshrine, king (evolution 2 move). shared/Movesets/Secret.luau:342 | material sound only (Blade + Strike) | 0.6 | 0.02 | A temple bell under a double heavy slash. Regal and cruel. |
| S02Twin | Ruinshrine, twin (evolution 2 move). shared/Movesets/Secret.luau:350 | material sound only (Blade) | 1.0 | 0.40 | Two blade sweeps mirrored, gate wood groan. Fierce. |
| S02Rule | Ruinshrine, rule (evolution 2 move). shared/Movesets/Secret.luau:359 | material sound only (Blade + Impact) | 0.9 | 0.32 | A shrine gate slams into the ground, a ring of cuts follows. Domain taking over. |
| S03Seize | Revenant, seize (evolution 1 move). shared/Movesets/Secret.luau:45 | material sound only (Shadow + Wind) | 0.9 | 0.27 | A gauntlet clenches, chains snap tight, air pulls in. Cold grip. |
| S03Chainbolt | Revenant, chainbolt (evolution 2 move). shared/Movesets/Secret.luau:58 | material sound only (Shadow) | 0.7 | 0.15 | Chain rattle into a dark bolt crack. Harsh. |
| S04Second | Sanguine, second (evolution 2 move). shared/Movesets/Secret.luau:143 | material sound only (Blade + Sparkle) | 0.6 | 0.02 | A quick second sword stroke with a high glass edge. Elegant. |
| S04Swornblades | Sanguine, swornblades (evolution 1 move). shared/Movesets/Secret.luau:165 | material sound only (Blade + Impact) | 0.7 | 0.15 | Several swords fly out and stick in wood one after another. Loyal, martial. |
| S05Blades | Soulbound, blades (evolution 1 move). shared/Movesets/Secret.luau:416 | material sound only (Blade + Impact) | 0.6 | 0.05 | Twin katanas draw and flash, silver ring. Clean. |

## Declared but never played

| Key | Note |
| --- | --- |
| TraitBlackout, TraitRiser, TraitPop, TraitReveal, TraitScatter, TraitSweep | client/Controllers/Effects/GameFeedbackAudioAssets.luau:125-133. No code plays them. A Common to Legendary trait result has no reveal sound (client/Controllers/Trait/Trait.luau:862 only shows Mythic and Secret), so TraitReveal or TraitPop could be wired there without making anything. |
| FireImpact, FireSparkle, Shot | client/Controllers/Effects/CombatAudioAssets.luau:324, 328, 363. No cue resolves to them. |
| HexEmperorPhase2 | CombatAudioAssets.luau:235. In the raid his phase change plays PhaseUp instead (client/Controllers/BossClipDirector.luau:76). |

Also: the three boss-drop cutscenes for dice XM03, XM04 and XM05 have all their cues, but those dice are not released (`RELEASED = {}`, server/Config/Dice.luau:903), so players cannot see or hear them now.

## Delivered files not wired

Uploaded ids that src does not use:

- cinematic/uploads.json: Roll_Secret 86391346513113 (replaced by SecretEclipse).
- combat/banks/uploads.json: BossWindup 92712163076623, BossCast 79220498004271 (replaced by the V2 banks).
- game_rework/uploads.json: UiFeedbackV2, V3, V4 (replaced by V5); WoodenBatSwing, WoodenBatHit, IcicleSwing, IcicleHit (weapons removed).
- weapons/uploads.json: bat_swing, bat_hit (weapons removed).

Files with no upload record (UNSURE, they may be the old single uploads now used as fallbacks): Assets/SFX/bgm/InGame.ogg, bgm/Lobby.ogg, bgm/rework/Lobby_fallback.ogg, game/gameplay/*.ogg, game/rolling anim/*.ogg, roll/*.ogg, trait/*.ogg, ui/*.ogg, combat/*.wav stems. The `source` folders and the single WAVs in combat/banks are raw material already packed into uploaded banks.

## Checked and fine

- Attack, hit, summon and merge: all 77 dice resolve to an asset. Basic attacks and most automatic pip abilities share material sounds by design. S07 has its own merge sound (S07Sew). Arbiter (L08) has its own set.
- Own tap or signature sounds: L01-L07, L09-L13, M01-M09, S01-S07, R16.
- Boss entrance, death, warning, cast, contact, block, break: every boss and ability in worlds 1-4, both raids and the raid guests has its own key. Pip-loss and object-timeout penalties too.
- Boss phase stings present: World 3, World 4, High Roller, Grand Magistrate, Storm Sovereign.
- Music: lobby, worlds 1-4, Shibuya, The Culling, battle fallback. Music stops on the results screen and Victory, Defeat or GameOver plays.
- Raid: slash warnings, clash, countdown, score rounds, rule cards, drum, law and circuit tasks, Storm Sovereign steps and throw-back, next champion, burning board, Shibuya and Culling ambience, barrier gates. There are no separate rescue, coin pad or puppet tasks in the code.
- Secret drop shows S04, S05, S06, S07: each has its own score, plus RevealChargeSecret, RevealSlamSecret and the boss sounds (client/Controllers/Play/RaidDropShow.luau:327-335, 532).
- Roll cutscenes: a score for Common, Rare, Epic, Legendary, Mythic, Secret, plus short cues.
- Mythic and Secret trait shows, evolution show, reward reveal (charge, slam, material, tick, total, stamp), reward flights.
- Menus: open, close, click, hover, pop, market buy, sold out, market stall, shrine loop.
- Tap to hit (swing, hit, break), life lost, board die step.
- World 4 school ambience.
- Away chest and AFK chamber: being added now (client/Controllers/ChestMenu.luau, AfkChamber.luau). Not judged.

## Unsure

- Whether every uploaded id passes moderation and loads for players. Needs a play test.
- Code redeem, daily claim and quest claim have no dedicated sound key. They get the click and, where rewards fly, the reward sounds.
- Docs that are out of date: DICE_SOUNDS_TODO.md still calls raid, tap and Culling sounds "to make"; they are wired. The comment at CombatAudioAssets.luau:380 about borrowed dice recordings is stale.
