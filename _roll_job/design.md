# Roll cutscene: director spec (design.md)

Data twin: `design.json` (every number below is there; RollCutsceneData mirrors it 1:1).
Self-check: `python orbit_check.py` (ring normals vs deployed client script, clearance, framing, push cover, pip contrast; asserts) and the `design.json` consistency check in Section 9.
Text wins for timing and sequence; images win for look. Rulings at the end.

## 1. Stage colours (one hex per stage)
Measured as the median of the lit band of each die (brightest 50-85%, pips and background dropped) with System.Drawing, then pulled toward the game palette (`Bag/Parts.luau` RarityColor/PILL).

| stage | surface (die) | measured on sheets | game palette | fx tint (VFX, tint, reward accent) | pips (WCAG contrast) |
|---|---|---|---|---|---|
| 1 Common white/silver | **#DDE1F0** | #DBE0FB shared, #DDDAE5 common | #AAAAB9 | #F2F4FF | dark #1E2350 (11.4) |
| 2 Rare blue | **#2E74FA** | #2470FD, #246BF6, #4488FB, #5197FC | #5096FF | #5096FF | light #F4F5FA (3.86 vs 3.54) |
| 3 Epic purple | **#9E4CFA** | #9A4EFD, #A723F7, #AA55FC | #AA64F0 | #AA64F0 | light (3.96 vs 3.45) |
| 4 Legendary gold | **#FAD84E** | #FDE149, #FDE458, #FADC6C, #FDF06E | #F9C735 | #F9C735 | dark (10.6) |
| 5 Mythic pink | **#FB4FE6** | #FD6EEF, #FB2FE7, #FC6BE3 | #F78EEC | #F78EEC | dark (5.2) |
| 6 Secret red | **#D21E26** (accent only) | #C51918 lit face | #FF6F6F / pill #C62531 | #FF3B3B | n/a (real model) |

Pip rule: pick the pip colour (dark or light) with the higher contrast; DiePips.Color tweens with the surface.
Start colour is the captured station die colour (already white). Common gets a silver sweep at 1.10 to #DDE1F0.

## 2. Camera (frame L, station-local)
- **L**: origin = `RingGoldA:GetPivot().Position` (the die rest centre, Roblox Y36; ring pivots never move). Rotation = `Die:GetPivot().Rotation * CFrame.Angles(0, pi, 0)` (the die is only translated by the hover, so its rotation is the mesh frame). Axes: +Y up, +Z toward the stairs. Blender (x,y,z) -> L (x, z-28, -y). Check: the client script's ring normals map to L by (x,y,z) -> (-x,y,-z) and match the Blender tilts (asserted).
- **Lift**: die and ring centres rise to D = (0, 1.5, 0) during shot 1 (QuadOut). Every pose below is relative to the current D.
- **Pose** = aim + d*(sin yaw cos phi, sin phi, cos yaw cos phi), aim = D + (0, aimY, 0), phi = 10, world = `L * CFrame.lookAt(pos, aim)`. Scene FOV 55 (player 70 -> 55 over shot 1, change 15), push 55 -> 45 (change 10).

| pose | d | aimY | L pos (lifted) | what fits (solved in orbit_check.py, FOV 55, aspect 1.78 and 2.16, vertical-limited) |
|---|---|---|---|---|
| W | 51.2 | -4 | (0, 6.39, 50.42) | all ring paths over a full 24 s period + die + spiral rim, 5% margin |
| E | 45.9 | -2 | (0, 7.47, 45.20) | all ring paths + die, 2% margin |
| M | 40.0 | -1 | (0, 7.45, 39.39) | die, GoldB, Purple; GoldA tip off-screen 27% of frames |
| M39 / M38 | 39 / 38 | -1 | (0, 7.27, 38.41) / (0, 7.10, 37.42) | M38: GoldA tip off 40% |
| MS | 40.0 | +1.5 | (0, 9.95, 39.39) | Secret shot 6, room above the die |
| P | 9.0 | 0 | (0, 3.06, 8.86), FOV 45 | push end, see below |

**Push (fills the frame, no clip)**: dist = d0 + (9 - d0)u^2, aim lerp QuadOut, FOV = 55 - 10u^2. Die face lock: w = smoothstep(clamp(u/0.7)); `R = R_spin:Lerp(R_face, w)`, R_face = minimal rotation taking the die axis most aligned with the camera onto the camera direction (computed once at push start), so the die keeps spinning through the start of the move. End: front face (half 5) at depth 4.0 covers screen width a*tan(22.5)*4.0 <= 4.6 for aspect <= 2.78 (every phone and 21:9). Camera at 9.0 > circumradius 7.96 + 0.5, so no orientation can clip. Rings near the camera fade: `LocalTransparencyModifier = clamp01((tube + 2 - dmin)/1.5)`.

**Shot camera keys** (from -> to, SineInOut; first move QuadOut from the saved player CFrame):

| rarity | keys |
|---|---|
| Common | 0-0.3 player->W, 0.3-1.1 W->E, 1.1-1.5 E->M, 1.5-1.9 push M->P |
| Rare | 0-0.4 ->W, 0.4-1.1 W->E, 1.1-2.2 hold E, 2.2-2.7 push |
| Epic | 0-0.5 ->W, 0.5-1.2 W->E, 1.2-1.7 E->M, 1.7-2.8 M->M39, 2.8-3.2 hold, 3.2-3.8 push |
| Legendary | 0-0.5 ->W, 0.5-1.1 W->E, 1.1-1.8 E->M, 1.8-2.6 M->M38, 2.6-3.7 M38->E, 3.7-4.5 E->M, 4.5-5.3 push |
| Mythic | 0-0.5 ->W, 0.5-1.1 hold W, 1.1-1.8 W->E, 1.8-2.6 E->M, 2.6-3.3 M->M38, 3.3-4.4 M38->M, 4.4-5.5 orbit yaw = 18 sin(pi smootherstep(u)) at M, 5.5-6.5 push |
| Secret | 0-0.6 ->W, 0.6-2.6 W->M, 2.6-6.2 hold M, 6.2-6.8 M->MS, 6.8-7.0 hold, 7.00 cut |

Return window (non-Secret): out = 1/3 (overlay 1->0), black = 1/6 (restore + `flow:Done` at its start), in = 1/2 (overlay 0->1, reward UI, Confirm). Common 1.90/2.00/2.05/2.20, Rare 2.70/2.83/2.90/3.10, Epic 3.80/3.93/4.00/4.20, Legendary 5.30/5.47/5.55/5.80, Mythic 6.50/6.73/6.85/7.20.

## 3. Rings and die motion
Ring orbit = orbit_proto.py unchanged except n0 (deployed normals in L):

| ring | R | tube | n0 (L) | spin s | cone | pper | ellipse (x, depth) | cper | dir | clearance (min 0.6) |
|---|---|---|---|---|---|---|---|---|---|---|
| GoldA | 15.2 | 1.15 | (0, .993, .122) | 8 | 65 | 12 | 3.0, 5.0 | 6 | + | 1.49 |
| GoldB | 12.4 | 0.95 | (-.723, .469, -.506) | 8 | 45 | 6 | 1.5, 2.6 | 4 | + | 0.982 |
| Purple | 9.6 | 0.90 | (-.354, .707, .612) | 4 | 40 | 3 | 0, 0 | 3 | - | 0.735 |

- Ring clock `s += dt*mult` (one clock, all phases); mult eases over 0.25 s to the stage speed 1.0 / 1.25 / 1.5 / 1.8 / 2.2; build shots x1.1. Ellipse axes fixed: x = (1,0,0), depth = (0, .174, .985).
- Ring CFrame in L = `CFrame.new(D + C(s)) * AxisAngle(n(s), dir*2pi*s/spin) * MinRot(n0 -> n(s)) * capturedRotation`. Cone and ellipse amplitude scale by smoothstep(tau/shot1End), so t=0 is exactly the captured station pose.
- Die tumble: `R = AxisAngle(axis, omega*dt) * R`, axis = normalize(0.35, 1, 0.2) turned about L+Y by 0.6 s; omega = 1.6 x stage speed = 1.60 / 2.00 / 2.40 / 2.88 / 3.52 rad/s, ramps from 0 over shot 1.

## 4. Surface colour sweep (A2 task B)
Per colour event (0.35 s, QuadOut): `Die.Color` tween to the stage surface; `DiePips.Color` tween when the pip rule flips; `DieSweep` = Die clone x1.015, Neon, stage colour lightened 35%, Transparency 1 -> 0.55 -> 1; `Highlight` on the rig die (FillTransparency 1 -> 0.6 -> 1, OutlineColor stage fx, DepthMode Occluded); **scan hoop**: one pooled Fx_Ring, Neon, transparency 0.3, travels along the camera-right axis from -7 to +7 through D with diameter 2*sqrt(7.2^2 - s^2), timed with the tween so the colour reads as travelling. Cost: 1 tween pair, 1 clone, 1 Highlight, 1 Fx_Ring; no new assets.

## 5. VFX, post tint, sound
**RollFxData** (A3 shape, frozen; FxLib required lazily): stage rows as Section 1 plus speed, brightness .6/.7/.8/.9/1.0, density 1.0/1.4/1.9/2.4/3.0, trailLife .15/.18/.22/.26/.30. Recipes (A3 numbers): platform pulse (Fx_Ring flat 8 -> 26 over 0.7 s + glow burst 6 + vortex rate 8), sparkles (star, disc r 9, rate min(round(10*dens), 30), life 1.3-1.8), ring trails (2 carriers per ring at `RingPoint(ringCF, R, a)` on the real rig ring CFrame, widths .9/.7/.5), radial reveal (FaceCamera Fx_Ring 10 -> 34*(0.8+0.1i) in 0.5 s + flare + star burst 16*dens cap 24), tint. Build = density x1.25, brightness +0.1. Budgets High/Low/Reduced: mesh parts 12/7/2, trails 6/3/0, emitters 6/4/0, particles 100/50/0, limiter 2.

Event kinds: `stage i` = platform pulse + sparkles (window to the next stage, re-issued at <= 3 s) + new trail carriers + tint tween; `build`, `radial`, `pulse` (Secret hold), `trailsOut` (trail transparency -> 1 over 0.8 x push), `cut` (cancel all handles).

| rarity | fx events (tau) |
|---|---|
| Common | 0 stage1, 1.1 radial1, 1.5 trailsOut |
| Rare | 0 stage1, 1.1 stage2, 1.6 radial2, 2.2 trailsOut |
| Epic | 0 s1, 0.5 s2, 1.2 s3, 1.7 build3 (2nd platform pulse), 2.8 radial3, 3.2 trailsOut |
| Legendary | 0 s1, 0.5 s2, 1.1 s3, 1.8 s4 (gold platform pulse), 2.6 build4, 3.7 radial4, 4.5 trailsOut |
| Mythic | 0 s1, 0.5 s2, 1.1 s3, 1.8 s4, 2.6 s5, 3.3 build5, 3.8 radial5, 5.5 trailsOut |
| Secret | 0 s1, 0.6 s2, 1.1 s3, 1.6 s4, 2.1 s5, pulses 3.8/5.0/6.2 (1.2 s apart), 7.0 cut |

Colour events (sweep start): Common 1.1 (silver); Rare 1.1; Epic 0.5, 1.2; Legendary 0.5, 1.1, 1.8; Mythic 0.5, 1.1, 1.8, 2.6; Secret 0.6, 1.1, 1.6, 2.1 (pink done 2.45, before 2.60). Speed steps: Rare speeds up at 0.4 (before blue at 1.1); all others step with colour.

**Post tint** (`RollTint`, lazily created ColorCorrection + Bloom, like DoomsdayTint): TintColor = WHITE:Lerp(fx, 0.10/0.14/0.18/0.22/0.26), Saturation +0.1 x brightness, Bloom 0.2/0.3/0.4/0.5/0.6, Threshold 1.1, Size 20; 0.3 s tween per stage; off (and pre-existing values restored) at the restore point. Reduced/Low: bloom off, mix 0.10.

**Sounds** (`RollCutsceneSounds`; SoundGroup "RollCut", volume x masterVolume x setting as UiSounds.play; blank id = silent; PreloadAsync capped 2 s). Cues: Windup, Whoosh, Accent, Chime, Push, Confirm, QMark, DarkPulse, RiseTone, Impact, SecretChime (11 new files, synthesised in the make_roll_whirr.py style) + existing Roll_<Rarity>.ogg whirrs, started when the rarity is known at TimePosition = tauK. Ring whoosh: when GoldA/GoldB centre depth crosses 0 toward the camera, >= 0.35 s apart, pitch 0.9 + 0.1 x stage, from 0.3 to push start. Lobby music ducks to 0.35 (0.3 s) and returns in cleanup.

| rarity | cue (tau, pitch, volume) |
|---|---|
| Common | 0 Windup; 1.1 Chime 1.0 .6; 1.5 Push .6; 2.05 Confirm |
| Rare | 0 Windup; 1.1 Accent 1.122; 1.6 Chime 1.122 .8; 2.2 Push .7; 2.9 Confirm |
| Epic | 0 Windup; 0.5 Accent 1.122; 1.2 Accent 1.26 .85; 2.8 Chime 1.26 + Chime 1.887 .45; 3.2 Push .8; 4.0 Confirm |
| Legendary | 0 Windup; 0.5/1.1/1.8 Accent 1.122/1.26/1.335; 1.8-2.2 whirr ducked to 0.5 ("thins"); 2.2 Chime 1.335 .9; 3.7 Chime 1.335 + 2.0 .5; 4.5 Push .9; 5.55 Confirm + Chime 2.0 .35 |
| Mythic | 0 Windup; 0.5/1.1/1.8 Accent; 2.6 Accent 0.75 (low); 3.8 Accent 1.498; 4.4 Chime 1.498 + 2.245 .5; 5.5 Push 1.0; 6.85 Confirm + Chime 1.498 .3 (linger) |
| Secret | 0 Windup; 0.6/1.1/1.6/2.1 Accent; 5.0/5.6/6.2 QMark 1.0/1.189/1.414; 7.00 StopAll (8 ms); 7.6 DarkPulse .4; 8.0 RiseTone; 9.3 Impact; 10.1 SecretChime; 11.5 Confirm .6 |

## 6. Secret branch
- 0-7.0 is the Mythic climb (pink by 2.45) and an extended Mythic spin at stage 5. No red before the cut.
- **???**: BillboardGui per mark on an anchor at D, AlwaysOnTop, LightInfluence 0, 5 x 6 studs, StudsOffset (camera space) ?1 (-8.5, 0.5, 0) at 5.0, ?2 (8.5, 0.5, 0) at 5.6, ?3 (0, 9.5, 0) at 6.2; TextLabel "?" white, UIStroke 3 px #FB4FE6; UIScale 0 -> 1 in 0.25 s backOut. Kept until the cut.
- **7.00 blackout**: overlay Transparency 0 in one frame, StopAll, RollFx cut, then restore camera/controls/rig/Lighting under the black (the dark sequence needs no world).
- **Dark sequence on the overlay** (clean darkness, no lighting leaks): ViewportFrame (0.7 x screen height, centred, FOV 30, pose Angles(-20, 35, 0), dist 0.5*ext/(tan 15 x 0.6), 12 deg/s yaw) holding a clone of `ReplicatedStorage.DiceModels["<Id>_1"]` for the top Secret result. 7.6 faint backlight; 8.00-9.10 outline = 12 Neon bars #FF3B3B (edge 1.04 x max extent, thickness 0.04 x edge) growing front face first, then the next face; motes 8.3-9.1; 9.10-9.40 bars fade while 16 2D diamonds break off and drift; silhouette = ImageColor3 black, ImageTransparency 1 -> 0; 9.30 red radial glow 1 -> 0.55 then 0.75 + Impact; 10.10-10.45 ImageColor3 black -> white (reveal) + one UIStroke pulse ring 0.35 -> 1.3 screen height + SecretChime; 11.00-11.33 content fades; 11.33 `flow:Done`; 11.50-12.00 overlay fades up + Confirm.

## 7. Reduced motion and skip
- Reduced (all rarities, 1.35 s): 0-0.12 fade to black, cut to M (FOV set under black), 0.12-0.27 fade in, 0.27-0.57 one colour tween straight to the final surface (no hoop/shell, no stage steps, so nothing changes faster than 3/s), ring mult 0.5 and tumble 0.8 rad/s fixed, no particles/trails/bloom, 0.87 static radial ring (opacity 0.6, 0.3 s fade) + Chime, 1.05-1.20 fade out, 1.20 restore + Done, 1.20-1.35 fade in + Confirm.
- Reduced Secret (1.95 s): pink by 0.57, all three ? static at 0.87, 1.05 cut to black + StopAll + restore, 1.05-1.65 static reveal (viewport white, glow 0.75), 1.65-1.80 fade content, 1.80 Done, 1.80-1.95 fade up.
- Skip: MouseButton1/Touch/ButtonA/Space/Return via `BindActionAtPriority("RollCutSkip", ..., 3000)` returning Sink; active after 0.5 s and only once the rarity is known; overlay 1 -> 0 in 0.15 s, restore, Done, fade up 0.25 s. Secret after 7.0 jumps to tau 11.0.

## 8. RollFlow integration
- **Availability** (decided at press): Phase Lobby, `workspace.Lobby_v3.Pois.RollingStation` has Die and RingGoldA (DiePips, RingGoldB, RingPurple optional; match names with the client script's `find`), camera within 160 studs of the die. Otherwise `Press(now, reduced, false)`: the existing placeholder path, unchanged.
- **Start on press**: `flow:Press(now, reduced, true)`; Roll.apply "rolling" calls `director:Start({reduced})`: saves CameraType/Subject/CFrame/FOV, CoreGui states, disables controls (counter), `shell:SetHidden(true)` (hides its ScreenGui, IsOpen unchanged), `hud:SetCinematic(true)`, builds the rig, binds the render step at Camera+1, plays Windup.
- **Local-clone rig**: clone Die, DiePips, RingGoldA/B, RingPurple into a Folder under `workspace.CurrentCamera` (local only), Anchored, CanCollide/CanQuery/CanTouch false; originals get LocalTransparencyModifier 1 (restored to 0). Captured CFrames converted to L at start.
- **Hold-spin until known**: tau runs to 0.30 then holds; die and rings keep spinning on real time; pre-known camera alpha = tau/0.6. On `{show = "playing", result}` Roll calls `remaining = director:Known(result)` (rarity = `Logic.TopRarity(result.Results)`, Common < Rare < Epic < Legendary < Mythic < Secret) and `apply(flow:Deadline(now + remaining + 2))`; the camera crossfades onto the rarity timeline in 0.25 s; whirr starts at TimePosition tauK.
- **RollFlow changes** (stay pure): `Press(now, reduced, cut)`; `Result` with cut -> state **Playing**, deadline = now + WATCHDOG 14, returns `{show = "playing", result}`; Playing ignores TIMEOUT 10; `Tick` at deadline -> `{show = "reveal", result, abort = true}`; `Done(now)` -> Revealing with reveal 0 -> `{show = "reveal", result}` (REVEAL 0.3 is inside the storyboard totals); `Deadline(t)` narrows; `Next` returns deadline. Close unchanged (`{late}`). No result by t0+10: the TIMEOUT path runs unchanged and Roll calls `director:Abort()`.
- **Endings**: director's black-point callback -> `apply(flow:Done(os.clock()))` -> reveal renders under the overlay, SetPop, toast. Abort (Close, Phase change, MenuOpened, CharacterAdded, failed Reply, watchdog, render-step error under pcall, script Destroying) = one idempotent `cleanup()` (snap restore, unbind, controls, CoreGui, HUD, shell, rig destroyed, originals shown, Lighting restored, sounds stopped, music unducked); if the flow is still Playing, Roll then calls `flow:Done` so a paid result is always shown.

## 9. Modules (src/client/Controllers/Roll/Cutscene/) and spec plan
| module | role |
|---|---|
| RollCutsceneData.luau | frozen data from design.json: stages, poses, rings, tumble, rarities (camera, speed, colour, fx, cues, return), secretOverlay, reduced, skip, availability, HOLD_AT, WATCHDOG_PAD 2 |
| RollCutsceneLogic.luau (pure) | TopRarity, Total(r, reduced), Clock(state, now) hold rule, StageAt, CameraAt(r, tau, ctx) -> pos, aim, fov in L, BlendIn, PushAt(u), OrbitYaw(u), RingFrame(ring, s, D), Advance(s, dt, mult), TumbleStep, FaceLock(R, camDir), RingFade(dist, tube), PipColour(hex), EventsBetween(list, a, b), ReturnSplit, Deadline(tK, tauK, r, reduced), SecretTrackAt(tau) |
| RollCutscene.luau | director: Available, Start, Known, Skip, Abort, OnDone; camera, controls, CoreGui, overlay (DisplayOrder 1000, IgnoreGuiInset, ResetOnSpawn false), rig, sweep, ???, Secret viewport |
| RollFxData.luau / RollFx.luau | A3 data and runner (play/mesh/cleanup/fade helpers lifted from BossFx into a shared module) |
| RollCutsceneSounds.luau | cue -> id/volume map, SoundGroup, Play(cue, pitch, vol), StartWhirr(r, pos), Duck, StopAll(fade) |
Edits: RollFlow.luau, Roll.luau (apply branches above), Shell.luau `SetHidden`, LobbyHud.luau `SetCinematic`.

Specs (tests/luau, house style, no Instances):
- `roll_cutscene.spec.luau`: shots contiguous and totals 2.2/3.1/4.2/5.8/7.2/12.0; every fx/cue/colour time inside its total; colour stages ascending; Secret has no stage-6 surface before 7.0 and cut = 7.0; return splits; reduced totals 1.35/1.95 and no two visual events < 0.34 s apart; TopRarity order; Clock holds at 0.30 then resumes; Deadline = tK + total - tauK + 2; CameraAt continuous at every shot boundary; PushAt(1) dist 9, FOV 45; FaceLock returns a rotation with one axis on camDir; RingFade 0 at dist >= tube+2; PipColour picks the higher contrast; RingFrame at s=0 equals captured pose.
- `roll_flow.spec.luau` add: Playing ignores TIMEOUT at t0+11; watchdog reveal with abort; Done -> reveal -> idle; Deadline narrows; Close in Playing -> late; cut=false path byte-identical to today.
- `rollfx.spec.luau`: per-tier counts within budgets for each rarity's fx list; FxLib not required at load.

## Spot-check (six per rarity, sheet vs design)
| rarity | 1 surface | 2 stage count | 3 rings | 4 pips | 5 last frame | 6 other |
|---|---|---|---|---|---|---|
| Common | #DDDAE5/#DBE0FB vs #DDE1F0 ok | sheet 3 steps ending lavender vs text 1 (silver) -> R2 | 3 ok | dark ok | full-frame face ok | 1 platform pulse growing ok |
| Rare | #4488FB..#0034EF vs #2E74FA ok | 2 ok | 3 ok | sheet dark vs design light -> R3 | full-frame blue face ok | trails longer .18 > .15 ok |
| Epic | #A723F7 vs #9E4CFA ok | 3 ok | 3 ok | white on blue/purple ok | dark purple world shot vs text return -> R4 | blue #246BF6 ok |
| Legendary | #FDE458/#FDF06E vs #FAD84E ok | 4 ok, order ok | 3 ok | dark ok | push close-up with rings ok | blue #3BAAFD lighter -> R5 |
| Mythic | #FB2FE7/#FC6BE3 vs #FB4FE6 ok | sheet 3 (blue, gold, pink) vs text 5 -> R1 | 3 ok | dark ok (5.2) | pulse intensifies row 3 ok | gold #FADC6C ok |
| Secret | red #C51918 vs accent #D21E26 ok | climb white, blue, magenta, gold, pink vs text purple -> R1 | 3 ok | n/a | red die with rings and plaza vs real model on black -> R6 | ??? count 3, sequential ok; centred vs beside/above -> R7 |

## Rulings
- R1 Text wins on sequence: Mythic uses all five stages; Secret climb goes blue, purple, gold, pink.
- R2 Common image tints the die lavender; text says silver-white. Surface #DDE1F0; the lavender is ambient (tint mix 0.10).
- R3 Pip colour comes from the contrast rule (the storyboard demands contrast); sheets disagree among themselves (rare dark on blue, epic white on blue).
- R4 Epic final panel (dark purple world) ignored; every rarity returns to the player via black.
- R5 One hex per stage across rarities; lighter/cyan blues on the Legendary and Mythic sheets are lighting.
- R6 Secret reveal shows the real Secret model on black in a ViewportFrame (no rings, no plaza); vfx-secret panel 6 is context only (storyboard says so).
- R7 ? positions: left, right, above (text), not stacked over the die.
- R8 Image numbers (VFX timings, x1.2/x1.25 per tier) ignored per storyboard; A3 multipliers kept.
- R9 A3 VFX hexes replaced: fx tint = game RarityColor (Common #F2F4FF, Secret #FF3B3B) so the cutscene matches the reward UI; surface = sheet-measured.
- R10 A2's thin Neon slab would show outside the silhouette; replaced by the scan hoop (Fx_Ring sized to the die section).
- R11 orbit_proto n0 used a Rx@Rz order and a facing-camera frame; corrected to Blender XYZ Euler (Rz@Rx) in L, matching the deployed client normals; clearance re-run: 1.49 / 0.982 / 0.735 (>= 0.6).
- R12 "Complete ring paths" shots use E (45.9); "medium" uses M (40). Legendary shot 4 "push slightly closer while retaining full rings" is impossible at FOV 55 with GoldA's 65 deg cone: M -> M38 (GoldA tip may crop), then pull back to E in shot 5.
- R13 timeline.json `stageColor` is a heuristic with wrong values ("red" for white/gold shots); ignored, design.json colour events are authoritative.
- R14 Hold point 0.30: before the result only shared beats run (pulse, sparkles, wind-up, camera toward W); rarity-specific beats start at >= 0.40, except the Common shot 2 camera, covered by the 0.25 s blend.
- R15 Reduced motion shows only the final colour (stepping five colours in 0.6 s would exceed 3 changes/s).
- R16 Secret camera is restored at 7.00 under the black (the dark sequence is UI), not at 11.0.
- R17 Comfort: FOV changes 15 (player -> scene) and 10 (push), no shake, no roll; Mythic orbit is yaw only, 18 deg.

## Not verified
Nothing ran in Studio. Unchecked: W pose line of sight past the stairs and lanterns; L rotation if the Die pivot is not the mesh frame; ViewportFrame look of Neon bars; StudsOffset of the ?; ring fade during the push; sound ids (none uploaded).
