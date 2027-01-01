# Trait and evolution cutscene audio

For the Mythic trait, Secret trait and dice evolution shows. All times are seconds from the start of the show, when the screen goes black.

The [three stereo scores and mono cue bank](../Assets/SFX/shows/) are approved for the game group. The [manifest](../Assets/SFX/shows/manifest.json) lists the timing, peak and loudness measurements. The [upload registry](../Assets/SFX/shows/uploads.json) links each asset ID to its WAV checksum. The separate 12 s Secret dice roll uses `SecretEclipse.wav`.

## Format

- 44.1 kHz WAV, mono for single cues, stereo for a full track. Peak at or below -2.2 dBTP.
- Same family as the rest of the game: lacquered dice clicks, glass harmonics, D major pentatonic.
- The attack starts at 0 ms in every file, with no silence in front, so it lands on the picture.
- No voices and no recognizable anime samples.

Each score runs for exactly the length of its show. It includes the original `TraitBlackout` at 0.00 s and `TraitRiser` at 0.15 s. The mono bank keeps 200 ms of silence between cues. Playback starts at the attack of the selected region.

## 1. Mythic trait, 3.7 s

Bright, elegant, magical. A star falls and opens into a crystal flower.

| # | Name | Starts | Length | Sound |
| --- | --- | ---: | ---: | --- |
| 1 | MythicStarFall | 0.55 | 0.45 | Glassy shimmer falling in pitch, speeding up toward the landing |
| 2 | MythicStarLand | 1.00 | 0.60 | Soft crystal tap with a low, warm thump, then small glass petals unfolding |
| 3 | MythicLightSweep | 1.05 | 0.65 | Airy light passing over the dark icon, rising into the reveal |
| 4 | MythicBloom | 1.70 | 1.20 | Main hit: wide glass and bell D major chord with a soft bass bloom |
| 5 | MythicSparkle | 1.90 | 1.80 | Quiet falling crystal twinkles, fades out by 3.7 |

## 2. Secret trait, 4.8 s

Dangerous and heavy, the opposite of the Mythic. Three cuts break a seal and a burning black sun appears.

| # | Name | Starts | Length | Sound |
| --- | --- | ---: | ---: | --- |
| 6 | SecretHeart1 | 0.60 | 0.35 | Deep, dry heartbeat |
| 7 | SecretHeart2 | 1.00 | 0.40 | The same heartbeat, lower and heavier |
| 8 | SecretStrain | 0.50 | 1.60 | Low drone with creaking metal, rising, stops dead at 2.10 |
| 9 | SecretCut1 | 1.45 | 0.25 | Fast katana cut with a short glass ring |
| 10 | SecretCut2 | 1.60 | 0.25 | The same cut, higher |
| 11 | SecretCut3 | 1.75 | 0.35 | The highest and hardest cut, ring hangs until the break |
| 12 | SecretBreak | 2.10 | 1.50 | Main hit: the seal shatters, sub boom, fire ignites |
| 13 | SecretTitle | 2.40 | 0.60 | Single taiko and low brass slam as the name lands |
| 14 | SecretBurn | 2.10 | 2.50 | Roaring fire bed under everything, fades by 4.6 |
| 15 | SecretCrackle ×3 | 2.3 to 4.5 | 0.20 | Short electric snaps, three takes picked at random |

## 3. Dice evolution, 5.8 s

Triumphant, building up. Materials fly into the die, it charges, then bursts into its new form.

| # | Name | Starts | Length | Sound |
| --- | --- | ---: | ---: | --- |
| 16 | EvolveOrbit | 0.60 | 1.40 | Soft swirling air and glints as the materials circle |
| 17 | EvolveAbsorb ×5 | one every 0.17, last at 2.00 | 0.25 | Glass plink into wood, each a step higher in D pentatonic (1 to 5 play, by material count) |
| 18 | EvolveCharge | 2.00 | 1.10 | Energy riser with the die rattling faster and faster, cuts out at 3.10 |
| 19 | EvolveBurst | 3.10 | 1.50 | Main hit: big crystal and brass burst with a warm bass drop |
| 20 | EvolveStarsPop | 3.50 | 0.25 | Light tick as the row of stars and the die's name appear |
| 21 | EvolveStarStamp | 3.97 | 0.50 | The new star slams into place: metal ting with a wooden knock |
| 22 | EvolveFanfare | 4.05 | 1.75 | Short rising glass and flute phrase that resolves, fades by 5.8 |

## Lobby holograms

| # | Name | Length | Sound |
| --- | --- | ---: | --- |
| 23 | HologramTeleport | 0.50 | Holographic flicker with a soft air whoosh, for clicking a lobby hologram |

The click handler in `LobbyBeacons` plays the cue after a successful teleport. Walking into an area or opening the challenge menu from a screen does not trigger it.

## Playback and maintenance

`ShowStage` starts the score at blackout and stops its own audio on skip, interruption, error or completion. Master and sound effects volume changes apply during playback. The mono bank supplies `MythicSparkle`, the three lightning snaps, five material plinks and the teleport. Low effects quality omits the sparkle and lightning layers. A full Secret show chooses a different snap from the previous one at 2.3, 2.8, 3.2, 3.7, 4.1 and 4.5 seconds. Material plinks follow the visible items, with the last landing at 2.0 seconds.

Run `python -B tools/audio/render_menu_shows.py` with NumPy, SciPy, soundfile and imageio_ffmpeg to regenerate the masters. The renderer uses the local feedback bank and the [CC0 dice recording by Joseph Sardin](https://bigsoundbank.com/2-des-sur-table-en-bois-s0581.html). After replacing audio, keep the upload registry and [runtime asset table](../src/client/Controllers/Effects/GameFeedbackAudioAssets.luau) in sync with the rendered files.
