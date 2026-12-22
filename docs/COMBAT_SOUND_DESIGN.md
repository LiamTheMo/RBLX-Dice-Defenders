# Combat sound design

[Listen to the 22-second reel](../Assets/SFX/combat/Audition.wav). The first four attacks each use a 1.4-second warning so the differences in their rhythms are easy to compare. The reel is an offline preview. Actual match speed, voice limits and player settings affect the live mix.

| Reel time | What to listen for |
| --- | --- |
| 0.00 s | Twin Reap opens with a gong. Two steel cuts land 256 ms apart, with the second lower and heavier. |
| 3.00 s | Wing Gale turns a swarm into three overlapping gusts at 0, 82 and 163 ms after release. |
| 6.00 s | Frozen Lotus fractures, then scatters smaller ice fragments. |
| 9.00 s | Spiral Charge builds through ratchet clicks into three detuned beam pulses. |
| 12.00 s | Dream Rail fires a mechanical latch and a descending beam. |
| 13.55 s | Dreadwing layers a low throat sound over a fire burst. |
| 15.10 s | Twin Void reverses a beam into a delayed collapse. |
| 16.65 s | Ruinshrine cuts four times into a growl and a gong. |
| 18.20 s | Sanguine pulls liquid inward, strikes steel and leaves a wet tail. |
| 19.75 s | Boss death starts with a detonation, then the body falls and debris settles. |

## How the mix communicates an attack

The first priority is an audible warning that stays separate from the release. The boss's timbre identifies the threat, and accelerating pulses tell the player that the cast is close. The sound stops short of a hit so cancelling a windup cannot play a false strike. Long warnings have their own performances to avoid slowing a short sound to a crawl. The release contains the move's rhythm. A quieter material impact adds weight on the impact event.

The recurring attacks are short so overlapping dice leave room for critical beats. Each material has a 260 ms launch. Large dice moves have dedicated arrangements with different pitches, rhythms and tails. This approach follows Riot's [combat clarity principles](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) and its [Lee Sin audio retrospective](https://www.leagueoflegends.com/en-gb/news/dev/dev-modernizing-the-monk/), particularly the separate feedback for casts and confirmed impacts. The [World 1 timing sheet](BOSS_SFX_TIMING.md) guided the three wing beats, four gravity pulses and delayed armor locks.

## Source and index

The score in [render_combat_banks.py](../tools/audio/render_combat_banks.py) pairs individually timed gestures with material resonances. Steel has closely spaced and inharmonic modes. Ice and stone use separate grains with independent pitch and damping. Breath and an irregular glottal pulse pass through tuned resonances for creature sounds. A low detuned layer gives prominent casts weight, and early reflections feed a darker, diffuse tail. The renderer also repitches short original textures made by [the project's cutscene renderer](../tools/make_cutscene_sfx.py), including the choir, inhale, shard spray, curtain whip, coin scatter and detonation. No audio was taken from the research examples.

Each [bank](../Assets/SFX/combat/banks) is a mono, 44,100 Hz, 16-bit PCM WAV. The [region index](../Assets/SFX/combat/banks/manifest.json) gives start and finish in seconds from the beginning of the named file. There are 220 ms of digital silence between regions and at both ends of each file. The four files fit the [Roblox audio import requirements](https://create.roblox.com/docs/audio/assets). The original standalone stems remain separate for compatibility.

| Bank | Regions | Duration | Bytes | Region names |
| --- | ---: | ---: | ---: | --- |
| CombatCore | 51 | 46.425 s | 4,094,728 | 16 base names, Shot, 15 Fire and 15 Hit materials, BossSpawn, BossBlock, BossBreak and BossDeath |
| BossWindup | 19 | 47.600 s | 4,198,364 | Rise plus model for 12 bosses, LongRise plus model for the seven with long leads |
| BossCast | 50 | 77.220 s | 6,810,848 | Cast plus the assigned ability ID |
| DiceSignature | 16 | 24.420 s | 2,153,888 | Sig plus L01–L08, M01–M04 or S01–S04 |

Short and long rises have lead times of 1.4 and 3.5 seconds plus a 100 ms fade. Each cast region lasts 1.32 seconds. Legendary, Mythic and Secret arrangements last 1.12, 1.38 and 1.55 seconds respectively. The [boss ledger](BOSS_COMBAT_CUES.csv) also includes 24 unassigned abilities. Those have material pairings only.

## Offline verification

Run `python tools/audio/render_combat_banks.py` with NumPy, SciPy and SoundFile installed to regenerate the banks, index, [measurements](../Assets/SFX/combat/banks/measurements.csv) and reel. The renderer seeds each sound independently, reads each WAV back and checks its samples, size, duration, endpoints and peak headroom. Regenerating local files does not upload them. Changes to cue lengths also require updated playback regions in the client.

The final local render contains 136 distinct, nonempty waveforms. Sample peaks are −2.38 dBFS and the maximum peak estimated at four times the sample rate is −2.04 dBFS. Full-region RMS ranges from −22.50 to −12.66 dBFS. These describe the source clips before the mix and platform transcode.

## Boss and Arbiter sound design revision

The current boss banks supersede the original cast and windup regions above and add individually authored lifecycle and contact sounds. The sounds were auditioned against the four story-world mixes. Distinct layers combine each boss's material, movement, attack timing and a short resolving tail. Arbiter uses softer felted wheel ticks and celestial tones, with a quieter learning cue and reduced Halo gain.

| Bank | Regions | Duration | Roblox asset ID |
| --- | ---: | ---: | ---: |
| BossCastV2 | 50 | 77.220 s | 137967528437461 |
| BossWindupV2 | 19 | 45.700 s | 124358614771089 |
| BossLifeV2 | 24 | 55.780 s | 113138468356767 |
| BossContactV2 | 36 | 27.772 s | 85267525910874 |
| ArbiterV2 | 13 | 8.185 s | 87254371914177 |

The [renderer](../tools/audio/render_boss_audio.py) and [bank files](../Assets/SFX/combat/banks/boss_v2/) contain the original audio, measurements and region definitions for the five approved assets. The [combat audio notes](COMBAT_AUDIO.md) record the active Studio verification and mix settings.

The share of signal energy between 300 Hz and 5 kHz increased from 4.1% to 36.3% for Impact, 5.1% to 36.2% for Strike and 8.7% to 38.1% for Shadow. The aim is to preserve the attack on small speakers when the music occupies the low end. These measurements cannot establish how loud the result feels on a particular device.
