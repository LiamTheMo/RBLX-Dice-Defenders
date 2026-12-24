# Dice clip baker

`tools/gen_dice_vfx_clips.py` bakes die animation clips. `FxAnimLogic` / `FxAnimPlayer` play them through a profile beat's `clip = "<Id>_<stem>"`.

## Clip authoring (die animations)

Ruling D-T3 (toolchain): the Blender route is kept for rig-style authoring (schema 1, exactly what produced C01), but the default for per-die die animations (idle bob / glow, fire recoil, cast pulse, merge pulse) is a pure data tween-track JSON baked by Python (schema 2). No Blender is needed, the file is diff-able, the output is the same dense `ClipData` the existing player reads. Part tracks target the die model by part name via the profile's `clip_track` layers; `Pos` is anchor-relative (the die TOP, scaled by dieSize / 4 by `FxAnimPlayer`).

Location: `Assets/Models/Dice/<Rarity>/<Id>_<Name>/vfx/anim/<beat>.json`. Run `python tools/gen_dice_vfx_clips.py --die C03` (writes `ClipData/C03.luau`, key `C03_<stem>`), `--check` to verify without writing (exit 1 on a diff), `--all` for every die that has anim json (default: only dice that already have a ClipData file), `--src` / `--out` to redirect.

Schema 2 (tween):

```json
{"schema":2,"die":"C03","beat":"idle","fps":30,"duration_s":1.2,"loop":true,
 "markers":{"peak":0.6},
 "tracks":{"body":{
   "pos":  [{"t":0,"v":[0,0,0],"ease":"sineInOut"},{"t":0.6,"v":[0,0.3,0],"ease":"sineInOut"},{"t":1.2,"v":[0,0,0]}],
   "rot":  [{"t":0,"v":[0,0,0]},{"t":1.2,"v":[0,0,0]}],
   "scale":[{"t":0,"v":[1,1,1]},{"t":0.6,"v":[1.05,1.05,1.05],"ease":"quadOut"},{"t":1.2,"v":[1,1,1]}],
   "alpha":[{"t":0,"v":1},{"t":1.2,"v":1}]}}}
```

- Channels `pos` (studs), `rot` (Euler degrees, converted to the quaternion with `CFrame.Angles` order Rx*Ry*Rz), `scale`, `alpha` (0..1 opacity, `Transparency = 1 - alpha`); an omitted channel is held at its default. `ease` on a key shapes the segment to the next key: `linear`, `hold` (step), and `sine | quad | cubic | quart | back | elastic | bounce` + `In | Out | InOut`. Keys must cover the clip; before the first / after the last key the value is held.
- `markers` (seconds) become `Events` (frame = round(t * fps)); the profile reads `impact`, `launch` etc. as before.
- Frames: a one-shot clip has `round(duration * fps) + 1` frames (includes the end), a looping clip `round(duration * fps)` (the end equals frame 0, so make the last key equal the first). 30 fps for idles, 60 only for elastic / bounce.
- Schema 1 (dense, `pos/rot/scale/alpha` already per frame, Blender export) is accepted unchanged.
- Output formatting is fixed (5 decimals, trailing zeros stripped, arrays inline when the line fits 120 columns with a 4-column tab, else one number per line), so a regenerated file diffs cleanly.

### Regression results
1. C01: `python tools/gen_dice_vfx_clips.py --die C01 --check` reproduces `ClipData/C01.luau` byte-for-byte (7 clips from `C01_Pebble/vfx/anim/*.json`).
2. R99 fixture (`tests/luau/support/vfx_clip_src` -> `vfx_clip_data/R99.luau`): byte-identical as well (second schema-1 regression, with `--src`/`--out`).
3. M04: `ClipData/M04.luau` is hand-authored Luau (two circular orbits computed at require, no JSON source exists anywhere in the repo), so it cannot be regenerated; it is not touched by the baker (the `--die` filter ignores dice without anim json). It is checked structurally in the spec (`FxAnimLogic.validate`, looping, 90 frames at 30 fps, two tracks). If the orbit should become data, author it as a schema-2 clip (a circle needs many keys; the Luau form stays simpler).
4. R98 fixture: schema-2 tween bake, checked by the spec (validity, loop frame count, marker frame, keys reached).

Other dice have old anim json (`C02`.. `R05` ... in `Assets/.../vfx/anim`) that was never baked; `--all` would create their ClipData files, which nothing loads. Run `--die` for a die once its profile references a clip.

## Limits
- No Studio verification of anything here: no real emitter play, no look check, no pooling under load. Classification: headless-verified only (builders, validators, baker); visual and in-game checks are manual (Test Place, lab harness `tools/vfx_lab.luau` pattern, capture each builder at Full and at Low 844 x 390, Reduced setting on).
- `orbitingMotes` follows the anchor but does not circle it (particles cannot orbit); use a clip track for a true orbit.
- Texture choices (FxTex_RingThin, Shockwave, SoftGlow, Sparkle4, Streak, ThinStreak, CometTail, Crack, Dust, Ember, Flare, HardGlow, CurlSmoke1) resolve to the engine fallback until their uploads are Approved.
- Streak orientation (VelocityParallel needle rule in memory `vfx-trail-orientation-rule`) is applied by construction only; check the beam and projectile trail in Studio.
- The baker does not interpolate rotation through quaternions (Euler channels are lerped), so keep rotation keys under ~170 degrees apart.
