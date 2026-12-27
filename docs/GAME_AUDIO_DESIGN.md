# Game audio design

Dice Defenders uses lacquered dice clicks, glass harmonics and a D major pentatonic motif to connect menu interactions with fantasy combat. Short clicks leave room for dialogue-free cues that need to stand out, such as a leak warning or the result of a match.

## Which sounds play now (2026-12-26)

- **Music** is generated audio with real instruments. The ids are in `Effects/StoryMusic.luau`.
- **Rolls, buttons, menus, the shop, reward pop-ups and level-up** play the original sounds for good (owner's choice after hearing the new ones). `GameFeedbackAudioAssets.luau` ignores replacements for them, and two tests check it.
- **Waves, raids and cutscenes** play the older sounds for now. A sound in `Effects/AstraFeedback.luau` only replaces an older one when its region has `generated = true`, because the first set was built from code-made tones and sounded wrong. The rule is in `GameFeedbackAudioAssets.luau`.
- **Dice, bosses and cues without an older sound** still use that first set (`AstraCombat.luau`, `AstraFeedback.luau`) until the generated ones are ready.
- **Every die's hit** also plays the first game's popcorn-like pop (`DiceHit1` to `4`, played by `EnemyView`), at most one every 25 to 50 ms, on its own voices so it never cuts off another sound. All dice sounds are raised by 1.9 dB (`MIX_GAIN` in `CombatAudio.luau`).
- **Music:** boss waves keep the world's music, there are no separate boss tracks. World 1 plays the throne room track.
- **Orders for new sounds:** `Assets/SFX/astra/orders/*.txt` hold the exact description of every sound. `python tools/audio/astra_orders.py` turns them into `Assets/SFX/astra/ORDERS.csv` for Astra.
- The brief for the generated set is `Assets/SFX/astra/BRIEF_GENERATED.md` (local, not in git). Every new effect must start from generated or recorded audio.

## Design references

- Audiokinetic describes how menu sounds can extend a game's visual identity through consistent 2D feedback. The menu, reward and trait cues share a local output and related musical intervals. [Unlocking the User Interface](https://www.audiokinetic.com/download/documents/WwiseProjectAdventure_en.pdf#page=143)
- Weapon movement and hit detection can have separate triggers. Each weapon has its own positional swing and contact sounds, so a missed attack still moves air. [Preparing for Combat](https://www.audiokinetic.com/download/documents/WwiseProjectAdventure_en.pdf#page=80)
- Independent controls help players hear important events over background music. Check master, interface, effects and music levels separately. [Xbox Accessibility Guideline 105](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/105)

## Timing and sound choices

| Event | Sound and trigger |
| --- | --- |
| Menu | A 75 ms airy hover, a 106 ms electronic click, a 285 ms rising opening and a 218 ms descending closing. Hover responds to mouse movement on enabled visible buttons, with a 45 ms minimum interval and its own overlapping voices. A menu transition takes precedence over its button click. Deliberate actions share one voice. |
| Rewards | Currency icons launch with a 280 ms soft air-and-glint fan. Dice and items launch with a 220 ms brush and a single glint, then land with a plop. Each payout animates one launch sound, with a shared 300 ms launch gate across payouts. Coin rings, Gem doubles the octave, Crystal adds glass fragments and XP bends upward. Three variants per currency vary by up to 4% in pitch. Arrivals less than 100 ms apart use 65% gain. |
| Flash Step | A sharp departure follows successful movement checks. The body fades in 60 ms. A softer low strike and glitter accompany the return at 180 ms, as the body reappears over 220 ms. |
| Traits | Three 95 ms clicks fit ten rerolls per second. Blackout starts at 0 s, rise at 0.15, silhouette at 0.55, sweep at 0.80 and reveal at 1.80. Reduced motion omits the simultaneous scatter. |
| Results | Victory climbs to a brass flourish over 3.28 s. Defeat descends to a second low drum over 2.95 s. The neutral 2.64 s GameOver cue uses lighter plucks. Tile pops alternate among three takes. |
| Weapons | At normal speed the bat swing begins 367 ms after animation start and the icicle swing at 137 ms. Contact follows the server hit counter. The bat cracks against wood while the icicle scatters bright shards. |
| Combat feedback | Four 235 ms dice impacts cover the fallback path. A descending double strike warns of a leak. Priority limits of 4, 6 and 8 active voices reserve space for prominent cues during reward bursts. |

## Files and checks

Run `python -B tools/audio/render_game_feedback.py` with NumPy, SciPy and soundfile. In [game_rework](../Assets/SFX/game_rework/), `GameFeedback.wav` holds 40 mono regions at 44.1 kHz with 220 ms silent guards. Four weapon WAVs remain separate for positional playback. The two manifests list region or weapon metadata, gains and priority. The current menu and reward launch overrides live in `UiFeedbackV5.json` and `RewardScatterV2.json`, rendered by `tools/audio/render_ui_feedback.py` and `tools/audio/render_reward_scatter.py`. Update runtime mappings if durations or order change.

The [measurement table](../Assets/SFX/game_rework/measurements.csv) records duration, RMS and 4× oversampled peak estimates. All 44 cues peak below −2.2 dBTP. Repeated renders produced identical WAVs. The [24-second audition](../Assets/SFX/game_rework/Audition.wav) plays menus, rewards, Flash Step, weapons, a leak, traits, results and fallback impacts in sequence.

## Music

The [music folder](../Assets/SFX/bgm/rework/) retains the source tracks alongside 44.1 kHz stereo Vorbis loops. Measurements use the decoded OGG files before runtime volume controls.

**Lobby** runs 80 s, or 32 bars at 96 BPM. The D major melody uses flute, plucked strings and glassy bells that echo reward sounds. The arrangement from `tools/audio/render_lobby.py` folds the last bar's release and reflections onto the first downbeat. The listening master applies −3.6 dB to the final stereo mix before encoding. Integrated loudness is −16.2 LUFS, true peak −5.8 dBTP and loudness range 2.2 LU. The final bell figure leads into the opening pluck without an audible gap in the decoded loop.

**Battle** runs 178.333 s, or 107 bars at 144 BPM. Trimming 346 ms of leading silence and folding 1.2 s of closing brass decay over the opening drum pickup keeps the beat moving. A 35 Hz high-pass, 1.7 dB bass reduction below 132 Hz and a gentle 0.64 dB cut from 1.7–4.4 kHz leave room for impacts. Integrated loudness is −14.8 LUFS, true peak −3.2 dBTP and loudness range 3.7 LU. In an offline listening test, the loop returned cleanly to the opening snare and four featured attack cues were distinct over 3.1 shots per second.
## Cinematic audio

The [cinematic pack](../Assets/SFX/cinematic/) contains six full-length rarity scores aligned to the existing roll animation clocks and 102 indexed regions. The 11 short roll sounds are available for reduced motion and fallback playback. The 91 drop cues retain the existing SFX/score bus, start times and durations. Fifteen original vocal performances retain their dialogue. The new sound design around them uses material resonances, gestures and musical intensity appropriate to each reveal.

The Secret roll includes its false payoff, question marks, blackout rest, actual reveal strike, brass and glass bloom, and long shimmer at the authored markers. The runtime chooses one complete roll score per animation and suppresses separate fallback cues after the score starts. Late drop cues seek within their bank region or expire on the director clock. No audio should linger after the scene ends.

## Integration and validation

- The eight feedback, weapon and cinematic audio files contain 40 feedback regions, four positional weapon cues and 102 cinematic regions, with six separate roll scores. The four combat banks contain 136 regions.
- The Studio client played menu closure, the reward burst and Coin, Gem and XP pickups during a real result screen. The Flash Step departure and arrival cues both played on Q.
- Studio loaded and exercised all 40 feedback-bank regions, all four weapon clips and all nine cinematic files. The Secret roll joined at 9.3 s, paused, sought to 10.1 s and resumed. The first boss drop cue played its 0.22–3.72 s bank region. Cleanup left zero playing test voices.
- The instant-kill feedback fix keeps the target in presentation long enough for a valid hit to appear. A 2× Stage 1 run completed ten waves with near-portal impacts and active combat audio.
- All eighteen focused Luau spec files passed, and the audio modules passed Selene lint.

Both background music uploads passed moderation. In Studio, the lobby and battle source lengths matched 80.0 and 178.333 seconds. Starting each loop 80 ms before its end left it playing at approximately 0.22 s after wrapping. The active source selects the new two tracks. The separate in-progress hosted lobby generation was not needed for the installed original arrangement.

## Story map scores

The four original scores use the anime-inspired map atmosphere to guide instrumentation and rhythm. Each is a separate 44.1 kHz stereo Ogg loop. No recognizable source theme or soundtrack sample is used.

| World | Direction | Loop duration | Integrated loudness / true peak |
| --- | --- | ---: | --- |
| Rift Dungeon | Dark heroic orchestral and electronic pulse, martial percussion, rapid strings and rising horn melody | 96.0 s | −16.3 LUFS / −3.5 dBTP |
| Infinite Rooms | B minor Japanese-inspired 6/8, plucked strings, flute, taiko and bowed counterlines | 85.33 s | −16.0 LUFS / −4.4 dBTP |
| Spiral Town | Syncopated E Dorian bass, offbeat guitar, power chords and alien synth motion | 87.27 s | −16.0 LUFS / −5.5 dBTP |
| Cursed School | C♯ Phrygian half-time action, low choir, ritual bell, angular strings and overdriven guitar | 88.42 s | −16.0 LUFS / −5.6 dBTP |

The tracks are in [worlds_rework](../Assets/SFX/bgm/worlds_rework/), rendered by `tools/audio/render_dungeon_rooms.py` and `tools/audio/render_urban_worlds.py`. Their playback level is 0.22 before player master and music settings. The logical story world sent by the server selects the score, while lobby, result muting, loading fallback and cutscene ducking follow the current music state.

The new menu bank has seven short regions, including hover. The updated scatter bank has two short regions and a shared gate. Studio verified all seven menu regions, hover throttling and the two scatter regions with at most one departure voice sounding at a time.

All four map loops passed asset moderation. Studio selected four unique world tracks, loaded their full durations and verified that each loop wrapped continuously. Five focused Luau specs passed, including distinct map selection, result muting and cutscene ducking. The target-bank hover cue also passed playback and repeat-suppression checks in Studio.

## Volume pass

The current combat mix leaves more space for music and boss cues. Dice fallback impacts are 0.05, rapid currency pickups 0.10, and item plops 0.15. Flash Step departure and arrival are 0.22 and 0.19. Positional weapon swings and impacts are 0.23 and 0.27. The full roll score and its fallback cues use 45% of the selected interface bus. Drop cinematics use 75% of their authored SFX or music bus levels. The original per-cue dynamics and player sliders continue to apply.

At default settings, the V2 UI hover, click, open and close regions measured −41.4, −36.0, −32.3 and −32.4 dBFS RMS respectively. Coin burst and item scatter measure −38.7 and −40.5 dBFS. The four world scores and lobby track use the same mix levels and loudness matching.

An independent listening pass used the actual World 3 and lobby music, combat regions, UI, scatter, Flash Step, Icicle and Epic roll. The quiet ordinary volleys leave space for signature and boss cues. The roll score initially stood out too strongly, so its gain was reduced from 0.60 to 0.45 before final verification.

Refreshed Studio playback confirmed the lobby loop at 0.168, hover at 0.05025, scatter at 0.08925 and Epic roll score at 0.3375 at default player settings.

## Flash Step revision

The group-owned [FlashStepV2 bank](../Assets/SFX/game_rework/FlashStepV2.wav) replaces the original percussive departure and landing. The controller triggers the 220 ms air-cut when the character starts fading and the 260 ms airy shimmer when its 180 ms travel ends. Both were authored by `tools/audio/render_flash_step.py` for the 60 ms vanish and 220 ms reappearance. The new cues have less than 0.11% of their energy below 300 Hz, versus roughly one-third previously. Departure and arrival RMS are −16.74 and −22.39 dBFS before player gain. [Regions](../Assets/SFX/game_rework/FlashStepV2.json) and [upload record](../Assets/SFX/game_rework/uploads.json). Roblox moderation approved group asset 86356284008267.

Studio loaded all four preloaded audio players for the 1.14 s Flash Step bank. The normal Q input during a Rift Dungeon run triggered both regions at volumes 0.187 and 0.1615 and moved the player about 20.36 studs. The same eight-second sample observed eleven combat regions and no more than six simultaneous combat voices. The run reported Stage cleared and no client errors.

## Interface sound revision

The approved group asset 74843950273099 was the seven-region [UiFeedbackV4 bank](../Assets/SFX/game_rework/UiFeedbackV4.wav). The [renderer](../tools/audio/render_ui_feedback.py) combines a brief electronic pulse, damped resonance, soft air, and rising or falling tonal motion. At base gains, V4 hover, click, open and close RMS levels were −41.49, −34.91, −31.62 and −32.35 dBFS respectively.

In V4, navigation used a single shared voice and hover was suppressed during open, close or click. Pops share a 75 ms interval. Player interface and master volume settings remain applied. The previous cue starts, lengths and gains are recorded in [UiFeedbackV4.json](../Assets/SFX/game_rework/UiFeedbackV4.json).

**Completed / Passed.** The active Studio client loaded the 2.801-second group asset and exercised all seven regions at their registered volumes. It rejected hover during an opening, admitted a reward cue alongside navigation, and left no lingering test audio. The normal Quest Log interactions produced eight hover, two click, one opening and one closing playback, with at most one active navigation voice and no client errors. Mouse movement is checked directly because the platform's last-input value can still reflect the preceding click when a movement event is delivered.

### Overlapping hover and stronger electronic clicks

The current [UiFeedbackV5 bank](../Assets/SFX/game_rework/UiFeedbackV5.wav) uses group asset 133408410336348. The redesigned pulse has about 9 dB more energy above 3 kHz during the first 35 ms of an ordinary click than V4, and about 11–13 dB more on the close and open. The underlying airy tonal movement remains. Hover and button actions now overlap, and a rapid movement across buttons can admit another hover after 45 ms. Deliberate actions continue to replace the preceding action cue. The shared feedback voice budget limits simultaneous players.

**Completed / Passed.** The active Studio session loaded and played all seven regions. An opening played alongside two hover voices, and both hover voices survived the transition to closing. Normal Quest Log navigation produced 12 hovers, three clicks, an opening and a closing, with 12 sampled overlapping playback frames and no client errors. [Current cue index](../Assets/SFX/game_rework/UiFeedbackV5.json).

## Shrine roll audio

The roll director now selects one original, full-length shrine score per rarity. The six score files use koto, bells, glass, flute, soft taiko, wind and sampled dice clicks. The original animation timings are preserved. Every score shares its first 300 ms with the LotusIntro cue, allowing the director to hold while the server result arrives and then join the correct score at the current visual clock. Once the score starts, its timed effects own the remaining roll audio. The previous full scores are loading fallbacks.

| Rarity | Duration (s) | Colour landing (s) | Pull / burst / reveal (s) | Uploaded asset |
| --- | ---: | --- | --- | ---: |
| Common | 2.2 | 0.7 | 0.9 / 1.25 / 2.05 | 73919184956697 |
| Rare | 3.1 | 1.4 | 1.6 / 1.95 / 2.9 | 91955075211193 |
| Epic | 4.2 | 0.9, 2.4 | 2.6 / 2.95 / 4.0 | 77880916398426 |
| Legendary | 5.8 | 0.9, 2.3, 3.7 | 3.9 / 4.25 / 5.55 | 104215499813117 |
| Mythic | 7.2 | 0.8, 2.1, 3.4, 4.7 | 4.9 / 5.25 / 6.85 | 124205372251541 |
| Secret | 12.0 | 0.6, 1.8, 3.0, 4.2 | 4.25 / 4.6 / 11.5 | 93847320471264 |

The original Secret shrine score had a 600 ms digital silence at 7.0–7.6 s. The eclipse version updates this interval and the second half of the score to the current animation.

The 10 s seamless positional station loop (83952335962800) and three 400 ms randomized twinkles use the ambience and master volume settings. Their dedicated interaction group connects to the local camera listener. They fade with distance and stop during active rolls, including the Secret overlay. The approved short bank (80793567232454) contains the 400 ms burst, 200 ms wooden question-mark pop, 300 ms reveal, shared lotus intro, ribbon pass and three twinkles. Reduced-motion previews, ordinary rolls and purchase rolls all use the director's audio routing.

Render sources, recordings, precise timing, levels and checksums are in [the shrine manifest](../Assets/SFX/shrine/manifest.json) and [upload record](../Assets/SFX/shrine/uploads.json). The original dice foley is [Joseph Sardin's CC0 recording](https://bigsoundbank.com/2-des-sur-table-en-bois-s0581.html). All eight assets passed Roblox moderation and the stereo render was deterministic. Maximum measured true peak was −2.67 dBTP.

**Completed / Passed.** The active Studio client verified all six decoded score lengths and played each full animation with its correct score. The largest observed difference between the animation clock and audio position on the final run was 29.9 ms. Each roll used one full-score player, zero overlapping roll cue samples, and zero station-audio samples. The Secret rest had 17 sampled frames with its score alive and the music bed at zero. A delayed Rare result held at 0.30 s, played the shared LotusIntro, then joined the new score with no overlapping cues and an observed maximum drift of 18.5 ms. Common and Secret reduced-motion previews used only the new short regions. The 10-second loop played near the station at the default ambience volume of 0.208, with a connected private listener and two random twinkles, and both players stopped outside range. Seven focused spec files (69 tests) passed and the client returned to the lobby with no errors and its original music level restored.

### Secret eclipse score

The new [12-second stereo master](../Assets/SFX/shrine/SecretEclipse.wav) preserves the bright Mythic fake-out, then follows the updated scene with descending heartbeats at 5.0, 5.6 and 6.2, a reverse suction at 6.3, digital silence at 7.0–7.55, a blade slice at 7.55, a low tearing boom and water drone at 8.0, a shatter at 9.3, colour bloom at 9.4, choir and taiko awakening at 10.1 and a quiet confirmation at 11.5. Its [timing and measurements](../Assets/SFX/shrine/SecretEclipse.json) record 24,255 silent stereo frames and a −2.63 dBTP peak. The renderer is `tools/audio/render_secret_eclipse.py`. The previous shrine Secret master (77383820893393) remains the loading fallback.

**Completed / Passed.** In the active Studio session, S01 and S04 each completed the full eclipse animation with asset 93847320471264, one score player, no overlapping roll or station sounds, and maximum clock drift of 31.8 ms. Both runs had zero lobby music volume during the 550 ms rest and resumed the ducked volume at the blade slice. A Reduced Motion S02 preview used the three short sounds, restored the original lobby music level and returned to the lobby camera. All three previews reported zero client errors.
