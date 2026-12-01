# Roll cutscene audio: moderation check (not uploaded)

Source: `tools/make_roll_cutscene_sounds.py` -> `Assets/SFX/roll/*.ogg` (mono, 44.1 kHz, OGG Vorbis, peak-normalised to 0.70, deterministic: two runs gave identical md5).
Synthesis only: sines, an inharmonic 2.76x overtone, and band-passed white noise. No recordings, no samples, no melody (chimes are single stacked tones; pitch steps are applied at play time with PlaybackSpeed). Voice-free, no speech.

| file | dur | peak | RMS dBFS | content |
|---|---|---|---|---|
| Windup | 1.20 s | 0.70 | -16.6 | rising wind + low sweep |
| Whoosh | 0.55 s | 0.70 | -18.0 | bell-shaped noise sweep down |
| Accent | 0.70 s | 0.70 | -18.7 | plink + octave sparkle |
| Chime | 1.60 s | 0.70 | -19.9 | bell, 3 partials |
| Push | 0.90 s | 0.70 | -19.0 | rising noise + sub |
| Confirm | 0.50 s | 0.70 | -17.2 | two soft plinks |
| QMark | 0.35 s | 0.70 | -17.6 | scooping pop |
| DarkPulse | 1.40 s | 0.70 | -14.2 | 48 Hz sub swell (loudest; base volume 0.6) |
| RiseTone | 1.50 s | 0.70 | -15.5 | rising tone + shimmer |
| Impact | 1.00 s | 0.70 | -18.4 | pitch-drop thump + noise click |
| SecretChime | 2.40 s | 0.70 | -18.9 | long bell, stacked fifth |

Existing `Roll_<Rarity>.ogg` whirrs are unchanged and not part of this batch.
Risk: auto-moderation is not run yet; ids are nil in RollCutsceneSounds until uploaded (group 33284082).
