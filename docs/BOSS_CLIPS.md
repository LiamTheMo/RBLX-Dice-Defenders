# Boss cast clips (Blender action -> BossClipData -> in-game)

Status 2026-12-23: all 12 bosses have newly authored clips, every one seen in Studio. 2026-12-28: the bosses of Legends of Uruk too, and four new
figures that so far only act in films and are built as complete bosses for later updates: Jagu (RB16), Yotta (RB17), Jino (RB18) and Rikka (RB19), with
Jino's soldiers ShadeSpear, ShadeGuard and ShadeGiant (RB20 to RB22). They have a walk and `Film…` clips, no fight clips yet.

## How it plays

- `Controllers/BossClips.luau` layers a clip over the walk through the override `EnemyRig.Step` already takes. `EnemyView` asks `BossClips.Pose(rig.model)` every frame and passes `BossClips.Holding(rig.model)` as the `still` flag (a Hold clip freezes the walk at rest while it plays).
- Time is `Feel.Now()` (Effects/Feel): hit stop freezes a clip, slow-mo slows it. Blend in 120 ms, out 250 ms (per play: `opts.BlendIn / BlendOut` in ms).
- Events (`{ t, name, feel?, scale? }`) fire once each, in order, when the clip time passes them: `opts.OnEvent(name, t, event)` is called (inside `task.spawn`, an error never stalls the rig), and an event that carries `feel = "<Preset>"` plays `Feel.Play(preset, <ground under the boss>, scale)`.
- Phase hook: `BossAbilityPlayer.On` calls `BossClips.OnPhase(model, abilityId, phase, castAt)`. If the model has a clip named `<ModelName>_<AbilityId>` it starts at the `windup` record, playback speed fitted (0.5x..2x) so the clip's `impact` event lands `castAt` seconds later (the server cast time); a `cast` record with no clip running starts it at its `impact` event (late join). `<ModelName>` is the rig template name (KingAnt, MageOrc, CrimsonKnight), `<AbilityId>` the `BossAbilityLib` ability id.
- **Do not fire the same preset twice.** If a clip event carries `feel`, the BossFx `Impact` hook must not play that preset again (and vice versa). Use the event for body-synced beats (the slam frame), the hook for server-synced ones.
- `<Boss>_Film…` clips belong to the drop films (`Play/DropFilms`), `Ishtar_Roll…` to Ashtara's roll on the Odyssey island (`Roll/Cutscene/EventRoll`).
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

1. Poses are code: `tools/enemies/anim/<Boss>.py` (IK poses with `w3/poser.py`, helpers in `anim/kit.py`).
2. `sh tools/enemies/anim/make.sh <Boss> <sheet folder>` bakes the clips into `BossClipData` and draws a contact sheet. Look at the sheet.
3. The `impact` event must sit on the ability's `CastAt`, or the clip plays faster or slower to fit.
4. Sync with Rojo and test. There is no registry to edit.
5. A pose that shows an open hand or a weapon: `aimed(pose, fingers, palm)` in `anim/w4.py` turns the hand so that the fingers and the palm point where you say. Check on the sheet that a blade looks forward, not sideways.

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
