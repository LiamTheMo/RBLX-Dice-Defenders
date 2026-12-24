# Dice and raid sounds

All 22 requested dice and raid sounds are wired. The Shibuya burning board needs 7 more (section at the end). [DiceAbilities.wav](../Assets/SFX/combat/banks/dice_raid/DiceAbilities.wav) contains nine signatures and twelve shorter moments in one 37-second mono bank (`110454086134628`). [RaidTheme.wav](../Assets/SFX/combat/banks/dice_raid/RaidTheme.wav) is a 96-second stereo instrumental loop (`134639079879382`).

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

## Shibuya raid: burning board (to make)

The moments come from `BurnFx` (`src/client/Controllers/Effects/BurnFx.luau`); nothing plays there yet. The raid music, the boss and his Shrine already have their sounds.

| # | Name | Length (s) | When | Sound |
| --- | --- | ---: | --- | --- |
| 1 | BurnIgnite | 0.9 | A board cell catches fire | Asphalt cracks, a short gas whoosh, flames catch |
| 2 | BurnLoop | 4, seamless | While any cell burns | Close, dry crackle. Quiet; one loop for the whole board |
| 3 | BurnWarn | 1.6 | The flames grow, the die is about to lose its pip | Fire sucked upward, rising tone that ends at its peak |
| 4 | BurnPipLost | 0.8 | The die loses a pip | Hot clack of a pip popping off, ember scatter, small downward note |
| 5 | BurnDouse | 0.9 | A merge puts the fire out | Water on hot stone, big steam hiss, clean bright chime on top |
| 6 | ShibuyaAmbience | 30, seamless | Map background | Distant burning city: low fire rumble, far collapse, wind between towers, no voices, no sirens |
| 7 | MetroHum | 6, seamless | At the blue metro entrance | Cold electric hum, faint tunnel draught |
