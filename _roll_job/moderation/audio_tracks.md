# Roll cutscene scores (owner-authored)

Sanity check (no clipping, no silence, 44.1 kHz stereo): Common 2.2 s peak .90 / Rare 3.1 .88 / Epic 4.2 .89 / Legendary 5.8 .92 / Mythic 7.2 .93 / Secret 12.0 .996. Zero samples at full scale, <2% near-silent frames, loud from the first half second.

Uploaded once each via `tools/upload_roll_tracks.py` into group 33284082 (Open Cloud, Audio). All six read back Approved.

| rarity | asset id |
|---|---|
| Common | 119024546509839 |
| Rare | 106892742061115 |
| Epic | 140538721967551 |
| Legendary | 72969383045100 |
| Mythic | 139212878329334 |
| Secret | 104450277223907 |

Wired in `RollCutsceneSounds.TRACKS`. The synthesised cue ids (`CUES`, make_roll_cutscene_sounds.py) stay nil on purpose: only these scores play.
