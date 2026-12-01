# D_rework: owner feedback pass on the roll cutscene

Totals, return windows, camera shots and the Secret 7.00 cut are unchanged.

## Changed
- Spin: `Data.Ramp` (m0 1.0, peak per rarity, rampEnd = push start; Secret 2.6 then x1.3 to 7.0). `Logic.SpeedAt` is one exponential climb, no per-stage steps, no x1.1 build boost; `TumbleAt` = 1.6 x SpeedAt x shot-1 fade-in. Pre-known: m0.
- One direction: Purple dir -1 -> +1 (RollCutsceneData, orbit_proto.py, idle script restamped + `--check` ok); tumble axis fixed (turn 0); face lock removed from the director so the die keeps its fastest spin through the push (the old lock slowed it and flipped sign).
- Colour: sweep 0.35 -> 0.6 s, SineInOut; holds >= 0.7 s; final colour sweep ends 0.2 before the push, radial climax 0.25 before the push. Fx `build` pulses sit mid-hold. Secret pink is now at 4.2 (done 4.8, before the first ? at 5.0).
- RollFx: pulse grows per stage + echo ring (High, stage>=2); sparkle source orbits the platform rim (one sense) aiming at the die, denser (rate 13/dens, cap 40); trail Lifetime and width stretch with the ring multiplier (cap 0.9 s); bloom ramps continuously (`RollFx.Ramp`), one soft flash at the climax (High only); climax = 2 rings + Fx_Star8 flare + flare/star emitters; tint tween 0.6 s; camera drifts 0.9 studs one way, eased out in the push. Reduced path untouched.
- Spec: tests/luau/rollcutscene.spec.luau (ramp monotone/no step, one direction, hold >= 0.6, climax timing, new Secret bound).

## Stage times (tau s): colour sweep starts (stage), climax radial, push start
| rarity | colour sweeps | radial | push | peak ring x |
|---|---|---|---|---|
| Common | 0.7 (silver) | 1.25 | 1.5 | 1.7 |
| Rare | 1.4 blue | 1.95 | 2.2 | 2.2 |
| Epic | 0.9 blue, 2.4 purple | 2.95 | 3.2 | 2.8 |
| Legendary | 0.9 blue, 2.3 purple, 3.7 gold | 4.25 | 4.5 | 3.4 |
| Mythic | 0.8 blue, 2.1 purple, 3.4 gold, 4.7 pink | 5.25 | 5.5 | 4.2 |
| Secret | 0.6 blue, 1.8 purple, 3.0 gold, 4.2 pink | 4.6 (pulses 5.6, 6.2) | cut 7.0 | 4.2 at 2.6, 5.46 at 7.0 |

## Verified
- run.py all specs pass, StyLua check ok, selene src 0 errors; FxData.PeakCost within High/Low/Reduced budgets for every rarity.
- Studio play (main place): die angular velocity (RenderStepped samples, Studio ~10 fps) Common 0.66 -> 2.63 rad/s, Mythic 0.44 -> 6.72, Legendary rises to 5.3 at the push; zero sign flips for Common/Mythic. Frames viewed: Legendary 1.5/4.0/4.36, Mythic 5.33, Common 1.33. Cleanup after Rare: no rig, RollFx children, tint/bloom, emitters; camera restored.
## Not verified
- Legendary sign-flip count after the face-lock removal (re-measured Common/Mythic only); phone/Low tier look; orbit_check.py (no numpy here, Luau Clearance spec used instead); the lobby idle script inside the open place was not re-pushed (source stamped only).
