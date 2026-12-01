# C2: roll cutscene runtime API

Module: `src/client/Controllers/Roll/Cutscene/RollCutscene.luau` (require from Roll.luau as `require(script.Parent.Cutscene.RollCutscene)`).
One run at a time; every call is safe when nothing is playing. Client presentation only: the reward is the server's RollResult.

## Flow API (for Roll.luau / RollFlow wiring)
| call | does |
|---|---|
| `Available(phase?) -> boolean` | station `workspace.Lobby_v3.Pois.RollingStation` has Die + RingGoldA, camera within 160 studs of the die, and `phase == "Lobby"` when given. Use it to pick `flow:Press(now, reduced, cut)`. |
| `Start(opts?)` | takes the camera (Scriptable, render step "RollCut" at Camera+1), disables controls (counted), hides CoreGui, calls `opts.hideUi(true)`, builds the local clone rig (originals LocalTransparencyModifier 1), binds skip ("RollCutSkip", priority 3000, Sink). Holds tau at 0.30 (reduced 0.27) until Known. If the station is missing it only shows a 0.4 s fade after Known (no error). |
| `Known(result) -> remaining` | `result.Results` top rarity picks the timeline; returns seconds left, so Roll does `apply(flow:Deadline(now + remaining + 2))`. Second call returns the time left. |
| `Skip()` | after tau 0.5 and once known: 0.15 s to black, restore, onDone, 0.25 s up. Secret after the 7.0 cut jumps to 11.0 (reduced: 1.65). |
| `Abort()` / `Stop()` | idempotent snap restore of everything; does NOT call onDone (caller then runs `flow:Done` if still Playing). |
| `IsActive() -> boolean` | a run exists. |

`opts`:
- `reduced: boolean?` default `SettingsLogic.get("reducedMotion")`.
- `onDone(aborted: boolean)` exactly once per run: at the black point (non-Secret: return black; Secret: 11.33; reduced 1.2 / 1.8; fade 0.15), or with `aborted = true` when the director aborts itself (watchdog, CharacterAdded, MenuOpened, CurrentCamera swap, render-step error, a new Start). Must be idempotent on the Roll side (`flow:Done`).
- `onCue(name, pitch, volume, at?)` sound hook (no sound plays in the director): design cue names (Windup, Accent, Chime, Push, Confirm, QMark, StopAll, DarkPulse, RiseTone, Impact, SecretChime, WhirrDuck), `Roll_<Rarity>` whirr with `at` = TimePosition (tauK), `Whoosh` (ring pass), `Duck` (start, volume 0.35) / `Unduck` (restore).
- `hideUi(hidden: boolean)` hide the game's own UI (shell:SetHidden + hud:SetCinematic); called with false at restore.

## Debug API (admin panel / command bar)
`Play(rarity, opts?)` = Start + Known with a fake result; extra opts `id` (DiceModels id for the Secret viewport, e.g. "S01"), `at` (tau), `shot` (camera shot index), `speed`. `SetTime(tau)` (events between skipped; only forward past the restore point), `Pause(on)`, `SetSpeed(x)`, `State() -> { tau, rarity, paused, speed }`. Watchdog is off while paused or speed ~= 1.

## Other modules
- `RollCutsceneData` frozen design.json mirror (+ REDUCED_HOLD_AT 0.27, Fade 0.4 s, Reduced cues).
- `RollCutsceneLogic` pure: TopRarity, FinalStage, Schedule, Total, OverlayAt, Clock, MarkKnown, Deadline, EventsBetween, StageAt, SpeedAt, TumbleAt, ColourAt, SweepAt, LiftAt, Advance, Approach, Pose, PushAt, OrbitYaw, BlendIn, ShotAt, CameraAt, RingState, RingFrame, RingDepth, RingPoint, DieSdf, Clearance, RingFade, TumbleAxis, TumbleStep, FaceLock, FaceLockWeight, Contrast, PipColour, SecretTrackAt (vectors `{x,y,z}`, rotations row-major 9-arrays).
- `RollFxData` pure: Budgets, recipe numbers, Stage, TintMix, Bloom, SparkleRate, StarBurst, Carriers, Count, Cost, PeakCost.
- `RollFx` runner: Begin(ctx), Event(kind, stage), Hoop(stage), Tint(stage), Cancel(), End(); FxLib lazy; tint = Lighting.RollTint + RollBloom, destroyed in End.

## Deviations from design.md (smallest version)
- No RollCutsceneSounds module (not in my file list): all audio goes through `opts.onCue`.
- Helpers not lifted out of BossFx (BossFx is not mine to edit); RollFx has its own copy of the play/mesh/fade skeleton.
- Sparkle emitter is a point source with SpreadAngle 25 (FxLib has no EmitterShape prop); trailsOut disables trails and lets them fade by Lifetime.
- Limiter 2 is per recipe kind (one global limiter of 2 would block the stage-long sparkles/trails).
- Secret: outline bars grow from their centre; break-off diamonds start on a ring around the viewport, not at projected bar midpoints.
- Reduced motion holds at 0.27 (before the single colour tween) instead of 0.30.

## Not verified
Nothing ran in Studio. Unchecked: frame L orientation on the real station, Highlight on Camera-parented clones, BillboardGui StudsOffset placement, ViewportFrame look, CoreGui/controls restore on respawn, ring fade during the push, performance on phones.
