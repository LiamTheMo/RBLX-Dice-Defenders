# Timeline issues

Source: Assets/UI/new/roll menu/rolling animation/storyboard.md

- Epic shot 6 (3.20-4.20) is one header but has an internal split at 3.80 (kept as shot.split, not separate shots)
- Secret shot 7 (6.80-7.20) has hard cut at 7.00 to black (kept as shot.split)

## Cross-checks (not gaps)
- Each rarity windows are contiguous from 0.00 and end at the stated total (Common 2.2, Rare 3.1, Epic 4.2, Legendary 5.8, Mythic 7.2, Secret 12.0). No overlaps.
- Epic shot 6 (3.20-4.20) is one header with an internal split at 3.80 (accelerate / fade-to-black). Recorded as shot.split.
- Secret shot 7 (6.80-7.20) has a hard cut to black at 7.00. Recorded as shot.split.
- tools/make_roll_whirr.py sound lengths equal the fade-to-black times (Common 1.90, Rare 2.70, Epic 3.80, Legendary 5.30, Mythic 6.50, Secret 7.00 cut). The whirr ends before the stated totals, so it is not the full duration.
- Shot stageColor is a heuristic (last surface colour word in shot text). Secret shots 7 and 8 are set by hand (pink, black).
