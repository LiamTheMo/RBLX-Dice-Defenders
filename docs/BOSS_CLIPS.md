# Boss cast clips (Blender action -> BossClipData -> in-game)

Status 2026-12-16: implemented and specced headless (`tests/luau/bossclips.spec.luau`, `feel.spec.luau`); **never run in Studio or Blender**. This is the pipeline for the new cast / pose animations of the three World 1 bosses (KingAnt, MageOrc, CrimsonKnight). The older `BossAbilityData` clips (server-timed, `BossAbilityPlayer.Pose`) keep working; a BossClips clip wins over them when both exist.

## How it plays

- `Controllers/BossClips.luau` layers a clip over the walk through the override `EnemyRig.Step` already takes. `EnemyView` asks `BossClips.Pose(rig.model)` every frame and passes `BossClips.Holding(rig.model)` as the `still` flag (a Hold clip freezes the walk at rest while it plays).
- Time is `Feel.Now()` (Effects/Feel): hit stop freezes a clip, slow-mo slows it. Blend in 120 ms, out 250 ms (per play: `opts.BlendIn / BlendOut` in ms).
- Events (`{ t, name, feel?, scale? }`) fire once each, in order, when the clip time passes them: `opts.OnEvent(name, t, event)` is called (inside `task.spawn`, an error never stalls the rig), and an event that carries `feel = "<Preset>"` plays `Feel.Play(preset, <ground under the boss>, scale)`.
- Phase hook: `BossAbilityPlayer.On` calls `BossClips.OnPhase(model, abilityId, phase, castAt)`. If the model has a clip named `<ModelName>_<AbilityId>` it starts at the `windup` record, playback speed fitted (0.5x..2x) so the clip's `impact` event lands `castAt` seconds later (the server cast time); a `cast` record with no clip running starts it at its `impact` event (late join). `<ModelName>` is the rig template name (KingAnt, MageOrc, CrimsonKnight), `<AbilityId>` the `BossAbilityLib` ability id.
- **Do not fire the same preset twice.** If a clip event carries `feel`, the BossFx `Impact` hook must not play that preset again (and vice versa). Use the event for body-synced beats (the slam frame), the hook for server-synced ones.
- Other clips (`<Boss>_Death`, `<Boss>_Roar`, anything) are started by code: `BossClips.Play(model, "KingAnt_Roar", opts)`.

## Format: `Controllers/BossClipData/<Boss>.luau`

One module per boss key (= model name = `BossWalkData` name), auto-registered by file name (no index to edit):

```lua
return {
  Boss = "KingAnt",
  Clips = {
    KingAnt_Slam = {
      Name = "KingAnt_Slam",   -- must equal the key and be <Boss>_<Ability>
      Fps = 30, Frames = 31, Duration = 1,   -- Duration = (Frames - 1) / Fps
      Loop = false,
      Hold = true,             -- the boss stops walking while it plays
      Events = { { t = 0.4, name = "impact", feel = "SlamHeavy", scale = 1 }, { t = 0.9, name = "recover" } },
      Joints = { Hips = { px py pz qx qy qz qw, ... Frames times } },  -- Bone.Transform, same as BossWalkData
    },
  },
}
```

`BossClipData/Example.luau` is a tiny sample. Invalid clips are skipped with one `warn` (`BossClipLogic.Validate`). Bones in a clip that the walk never moves are still driven (`EnemyRig.New` asks `BossClips.Joints`).

## Animator workflow

1. In Blender open the boss's rigged `.blend` (`Assets/Models/Enemies/_v2/W1B1_KingAnt/...`), make an Action named `<Boss>_<Ability>` (e.g. `KingAnt_WingGale`). Keyframe the whole armature; frame 1 = the first pose. Scene fps 30 recommended.
2. Mark events with **pose markers** in the Action Editor (Shift+M at the frame) or, as a fallback, timeline markers inside the action's frame range. Marker name: `event[:Preset[:scale]]`, e.g. `impact:SlamHeavy`, `impact:SlamLight:0.7`, `windup_end`. Give the strike frame the name `impact` so the cast sync works. Presets: SlamLight, SlamHeavy, PhaseChange, ParryFreeze, RushImpact, MeteorImpact, BossDeath, Roar.
3. Optional custom properties on the action: `hold` (0 = overlay, keep walking; default 1), `loop` (1 = loops until `BossClips.Stop`).
4. Bake: `blender -b <Boss>.blend --python tools/enemies/w1/gen_clip_luau.py -- --boss KingAnt` (options in the script header: `--actions`, `--overlay`, `--no-walk-bones`, `--out`). It writes `src/client/Controllers/BossClipData/KingAnt.luau` containing every `KingAnt_*` action (not walk / idle). Re-run replaces the file.
5. Rojo-sync and test. No registry edit. Python helpers self-test without Blender: `python tools/enemies/w1/gen_clip_luau.py --selftest`.

## Public API (client)

```lua
BossClips.Play(model: Model, clipName: string, opts: Opts?): boolean   -- false when the clip does not exist
BossClips.Stop(model: Model, blendOutMs: number?)
BossClips.IsPlaying(model: Model, clipName: string?): boolean
BossClips.Holding(model: Model): boolean
BossClips.Pose(model: Model): { poses: { [string]: CFrame }, weight: number }?   -- EnemyView, per frame
BossClips.OnPhase(model, abilityId: string, phase: string, castAt: number?, opts: Opts?): boolean
BossClips.Get(clipName) / Has(clipName) / ClipsOf(boss) / Joints(boss) / Clear()
type Opts = { Speed: number?, Offset: number?, BlendIn: number?, BlendOut: number?, At: (CFrame | () -> CFrame)?,
              Feel: boolean?, Freeze: boolean?, OnEvent: ((name: string, t: number, event: Event) -> ())?, OnEnd: ((interrupted: boolean) -> ())? }
```

Limits: events are delivered from `Pose` (a rig that is not stepped, e.g. a despawned boss, delivers none; `OnEnd` then never fires, the weak table drops the entry). The bake uses the walk's transform convention verified in `docs/ENEMY_W1_CHECK.md`; not checked against a real action yet.

## Non-ability clips (BossClipDirector)

`Controllers/BossClipDirector.luau`, called from EnemyView, plays: Entrance (spawn, within 3 s of the server spawn), Phase2 / Phase3 (health thresholds 0.34 / 0.67 lost, same as the kits), Stagger (an object `break` record), ParryBreak (ParrySword break), ParryRecoil (ParryStance `reflect`), Death (kill: `Freeze` holds the last frame; EnemyView keeps the boss model and its position for clip length + 0.5 s, then removes it). Hold loops (ChrysalisHold / ChantHold / ParryHold by object kind, BarrierHold from the HexBarrier cast until the GlacialArmor shield state reaches 0) start on the object `spawn`, stop on break / expire / ward_end, give up after a cap, and are resumed every frame when a cast clip that replaced them has ended. Skinned bosses keep Bones in `rig.bones` (driven by EnemyRig.Step); `rig.motors` is Motor6D only. Joint positions: `RigJoint.Position`.

## CrimsonKnight_BladeRush (great-sword cleave, 2026-12-16)

Authored by `tools/enemies/w1/author_clips_crimsonknight.py` (parametric IK keys `BR_KEYS`, one pose per frame 8..44, Hermite between the keys, arms
solved by `Author.ik` from the grip and tip points, seeded with the previous frame so the arms do not flip). 30 fps, 55 frames = 1.83 s, `impact`
marker at frame 31 (1.0 s = BossAbilityLib BladeRush `CastAt`, so the speed fit is 1x). Timeline: 0-0.47 s anticipation (weight back and low, torso
coil 55 degrees to the right, blade drawn back-right and above with both hands, Body 1.0 stud back), 0.47-0.57 s hold (zero tangent), 0.57-1.03 s
accelerating cleave right to left across the front (hips lunge onto the left foot, chest twist -55 to +34 degrees, tip speed rises from 0.2 to
3.5 rig units per frame), impact at the peak, 1.03-1.2 s hard ease-out (overshoot: chest twist +66, blade dragging low, dip on the plant foot
at f40 with the tip 0.9 units above the floor), then a slow 0.5 s recovery to the rest pose. Blade tip (rig units, front = -Y, right = -X): draw
(-6.6, 5.2, 9.0) -> impact (-1.6, -8.5, 5.6) -> follow-through (6.2, -3.6, 0.9); lateral travel 14.9 units = 1.65 boss heights, tip at 0.6 H at
the impact. The tip path of frames 24..38 is also stored for the VFX (`CrimsonKnightFxData.BladeTip`, boss heights). To resample after an edit,
run in Blender with the clip loaded: for each frame f in 24..38 take `t = (Hand_R.pose matrix @ Hand_R.matrix_local.inverted()) @ (2.52, 3.06,
6.5)` and write `{ (f-31)/30, -t.x/H, t.z/H, t.y/H }` with H = 9.0473 (mesh height). Only the BladeRush action was re-authored; re-baking
regenerates all CrimsonKnight clips from the saved .blend (unchanged otherwise). Pose sheet: `Assets/Models/Enemies/_v2/References/W1_RiftDungeon/
playtest_recordings/poses/bladerush_v2/sheet.png`. Note: the authoring `.blend` has no walk action (`author_clips_crimsonknight.py` no longer needs
one).
