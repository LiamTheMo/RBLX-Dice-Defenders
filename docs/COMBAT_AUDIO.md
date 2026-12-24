# Combat audio

The [dice ledger](DICE_COMBAT_CUES.csv) lists 1,026 authored beats for 64 dice, including the 337 routed moves. The [boss ledger](BOSS_COMBAT_CUES.csv) lists 50 abilities assigned to 12 bosses and 24 unassigned library entries. Both describe intended playback at normal speed.

## Reading the timings

Dice times start at the move marker. The visual player applies the marker delay once. The sound resolver uses the first visible layer for the primary cue and the first later layer other than a trail for an accent. A staged attack uses its own marker-relative hit time. Several recipients can share a sound, and the mix suppresses repeats.

The `Primary` and `Accent` columns describe the current bank regions, base pitch and gain before player settings. A dedicated capstone region contains its own layered accents. The fallback columns identify the material sounds used when a preferred cue cannot start. Idle, flight and continuous status visuals share the attack or ability sound.

Boss times start at windup. Each assigned ability has a dedicated release region. The windup uses the remaining server lead and match speed, and the release and material impact listen to the actual cast event. A cancelled windup stops without emitting a false strike. The library's clip duration includes visual recovery.

## Sound sources and mixing

The [combat sound design](COMBAT_SOUND_DESIGN.md) explains the research, production and 22-second listening reel. The four original banks contain 136 separately authored regions. The [region manifest](../Assets/SFX/combat/banks/manifest.json) records their sample-accurate starts and ends. `tools/audio/render_combat_banks.py` reproduces the WAVs, measurements and preview.

The combat mixer gives short material-specific launches and ordinary impacts limited voice capacity. Support and ordinary ability cues receive additional space, high-rarity capstones receive higher priority, and boss warnings, casts and impacts can replace lower-priority voices. The four banks share player pools by asset ID. At most ten voices can be active, with up to three copies of an individual cue. Cancelling a match stops every registered voice and invalidates delayed accents. The sixteen original standalone assets remain as fallback for the core material sounds during loading.

The [Roblox sound design case study](https://create.roblox.com/docs/resources/beyond-the-dark/sound-design) and [audio object guide](https://create.roblox.com/docs/audio/objects) explain the underlying mix hierarchy and modular player and wire system. Player master and sound-effects volume are applied to new and already-playing combat cues.

## Verification

- Offline listening covered all thirty short fire and hit sounds, all sixteen high-rarity signatures and representative boss cues. The independent review also listened to a simulated battle with the existing music and repeated attacks.
- Studio loaded all four uploaded banks with durations of 46.425, 47.600, 77.220 and 24.420 seconds. A playback-region probe confirmed the player stops at the range end.
- The active Play client selected `FireBlade`, `SigS04`, `RiseCrescentLord`, `CastTwinReap` and `HitWind` at their registered bank regions. A boss release stopped its windup. The cast and impact ended, and cleanup left zero active test voices. The legacy Goblin King rig with Curse Talisman selected `RiseGiantBeastSpirit`.
- During a live match the combat mixer played new material launches, ability regions and the boss defeat cue, reaching six simultaneous voices. All four group audio banks passed asset moderation. The nine audio unit specs and source lint passed.

The offline reel and listening review establish the intended sound design. The Studio probes establish bank loading, event routing, overlap and region playback. They do not measure end-user speaker response.
## Instant-kill feedback

Pure damage and presentation are separate. The server reports actual HP loss for modified shots and emits impact-only records for damaging zones, shadow strikes and Pyre splashes. Those records use the material-specific impact without creating a fictitious projectile. Flight settlement and presentation use the same clock; the client resolves effects before removing the model and retains a short visible death window for instant damage. Redundant flights are cancelled silently. Staged ability targets retain their captured positions so their authored strike can still finish after an enemy retires.

Regression verification covered same-batch spawn, hit and death records, boosted overkill, 2× room speed, delayed targets and cancelled redundant shots. A live 2× Stage 1 run with high-rarity dice cleared all ten waves. A sample observed 28 kills, 50 active hit-audio frames and a shortest measured model lifetime of 0.40 seconds; the screenshot showed a hit burst beside a newly spawned knight at the portal.

## Board mix revision

Repeated launch and hit gains are now 0.035 and 0.032 before rarity and player settings. Routine abilities use 0.060, summon and merge 0.075, signatures 0.115, and delayed capstone hits 0.065. Rarity gain is 0.72–1.25. A secondary material accent plays at 45% of the primary gain. Boss warning, cast, impact, spawn and death use 0.16, 0.24, 0.12, 0.18 and 0.22 respectively. This preserves the priority hierarchy even at full board occupancy. Intentionally rate-limited material cues are acknowledged by the impact receipt, so they no longer trigger a second generic sound. Generic impact fallbacks keep a 100–150 ms gap and still play synchronously when needed.

A deterministic 20-second simulation using the original clip regions, World 1 music, 30 dice, four concurrent attack slots and the same admitted events measured combat RMS of −24.9 dBFS before and −30.4 dBFS after. The combined music and effects peak moved from −8.7 to −12.5 dBFS. These are sample measurements of the simulated mix at default settings.

In the refreshed Studio client at default settings, a Common hit played at 0.01958, Secret Sanguine opening signature at 0.12219, Crescent Lord windup at 0.136 and release at 0.204. A repeated hit was acknowledged without admitting a second player, and the generic fallback played once at 0.0425 with the next immediate repeat refused.

On 2026-12-22 the owner found the dice too quiet after this pass. `CombatAudio` now plays every dice cue at 1.5 times (+3.5 dB) the gains above and in the cue ledger (`DICE_GAIN`), and the four generic `DiceHit` fallbacks went from 0.05 to 0.075. Boss gains and voice limits did not change. The simulation above was not re-run.

## Boss and Arbiter revision

All 12 boss looks use the revised cast, windup, lifecycle and contact banks. Windups follow the server lead and cancel by enemy identity, including simultaneous casts in different lanes. Each look has characteristic materials and attack transients, with the existing boss mix gains preserved. Asset regions and cue timing are documented in [the boss ledger](BOSS_COMBAT_CUES.csv).

Arbiter has 13 dedicated, softer clips for firing, impacts, learning, turn, Halo, Verdict, slam and other events. The learning and chip cues share a 0.68-second interval. The initial repeated-shot simulation measured an RMS reduction of 16.4 dB and a high-frequency energy reduction of 20.6 dB. Live gameplay subsequently revealed that the shared launch rate gate could suppress Arbiter's attack and the short clips were difficult to hear over the music. The short attacks now use an independent rate group with priority 2 and retain their individual 0.31-second intervals. Base gain is 0.072 for firing, 0.051 for ordinary impact, 0.060 for heavy impact, 0.073 for Halo and 0.044 for learning. These levels compensate for the quieter recordings. See [the dice ledger](DICE_COMBAT_CUES.csv) for the resolved regions.

**Completed / Passed.** All five group-owned banks loaded in the active Studio client after moderation. The 198 region playback checks exercised assigned boss windups, casts, impacts, entrances, defeats and object events. Concurrent warnings remained independent when one was interrupted. Arbiter's actual playback gains and shared rate limit were also verified in Studio. Sound character and loudness were reviewed using four offline world mixes.

Following the rate-gate and gain correction, the live solo Stage 6 playtest recorded 72 Arbiter bank playbacks (23 launches, 22 ordinary impacts, 2 heavy impacts, 23 learning cues and 2 summons) with the new gains and zero client errors. A separate Studio probe verified both Verdict beats, Halo, learning and the three attack regions, including competition from other dice. The 12 combat audio tests and source lint passed.

**Full mix (2026-12-22).** When the voice limit is reached, a UI/reward/hit cue, an ability or a boss cue takes over the oldest voice of its own priority instead of staying silent; only basic dice shots and hits are still skipped. A voice that has not loaded after 15 seconds is replaced on its next use. `Strike` falls back to Stone's file because its own (106448369274074) is held in moderation review.
