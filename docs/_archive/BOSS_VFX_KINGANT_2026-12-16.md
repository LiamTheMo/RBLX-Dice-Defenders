# King Ant (W1B1) boss VFX: rebuilt to the mockups

Status: code and specs done (`tests/luau/kingantfx.spec.luau`). **Nothing was seen in Studio** (no Play, no captures this round). Every look below is unobserved until the manual steps at the end. Requirements: `docs/_archive/BOSS_VFX_REF_KINGANT.md` (per-image specs), `docs/VFX_KIT_ATLAS.md` (how the kit really looks).

## How it is built now

The mockups are faceted hard-edged shapes with bright edge lines, not soft smoke. So each hero shape is now **one sprite or one pooled mesh**, and the kit emitters (the `KitDump/KingAnt_*` replays) only carry dust, debris, sparks and motes.

- **Flat sprites (new, our own art):** 9 PNGs from `tools/enemies/w1/gen_ka_sprites.py`, uploaded to group 33284082 and listed in `FxTextures` as `FxTex_KA_*`: ThornRing (14 outward + 14 inward barbs, bright edge), RuneRing (thin ring + 4 compass diamonds), CrackNet (glowing hex-cell cracks), GooSplat (8-point jagged splat + droplets), SpikeFan (12 radial spikes), WebRing (pentagram web in a circle), HexDome (hex-grid disc + bright rim), Plus, Chevron (double up-arrow). Each is emitted as a single particle (`flat` / `flatHold` / `badge` helpers at the top of the layer block in `KingAntFxData.luau`): flat on the floor (`VelocityPerpendicular`, emitted up) or camera-facing. Hold shapes are overlapping 2 s sprites cross-fading into a steady ring.
- **Pooled meshes (existing keys, in `KingAntFx.luau`):** `Fx_E11_ScytheArc` crescents (body + bright edge), `Fx_Ring` lines, `Fx_Diamond` nubs, `FxShared_Spike` crowns, `Fx_C04_Chevron` / `Fx_C04_Dart` / `Fx_C02_Scratch` strips, streaks and gouges, `FxShared_RockChipA/B` slabs and boulders, `FxShared_Coin`, `Fx_Orb` bubbles and dome. Helpers: `marker` (ring + fill + 4 nubs), `cellBox` (cell outline), `spikes` (spike crown), `throw` (ballistic chips).
- **Size rule (12-stud boss, board 5 x 3 cells = 30 x 18 studs):** every flat shape stays inside the board: `Data.ArenaCap` = 28 studs (spec-checked for every `KA_` layer; Entrance / FrenzyCrouch / FrenzyShock are boss-scaled sets, authored with `flat(..., { boss = true })` as studs AFTER the boss scale `KB` = 0.25 = Scale(12)). Boss-attached emitters keep the 52-stud authoring and are multiplied by Scale(height) = 0.25. Phase rings 28 / crack web 18 (rage 28), Entrance 8 to 12, Updraft column about 1.2 cells and dim, Chrysalis marker 10 across, egg ~5 x 5.6 studs, cocoon 5.2 x 8.4 studs (round 3: under 1 cell wide per mockups 30/15/08 and 24/12/18; cocoon husk is dark lilac with dark / lilac silk bands and a purple spike crown, no cream glow). EggSac / Chrysalis are drawn `OBJECT_VISUAL_SHIFT` = 5 studs further along the route than the server anchor (client-only, hits unaffected).
- Feel presets stay single-fire (the VFX modules fire them), reduced motion drops `spark` layers and the chip / ghost / dash meshes, the Low tier halves counts (flat shapes survive: `ceil(1/2) = 1`) and ghosts 5 -> 2, all runs are pooled and cancelled by `Clear` (`workspace.KingAntFx`, `Fx.Live()`).

## Per ability: mockup -> built -> kit source -> deviations

| Moment | Mockup | What we built | Kit source | Deviations |
|---|---|---|---|---|
| Idle | 05 | thin green ring (0.7 H) + 4 rhombi, floor wash 1.2 H capped at 28, 8-9 green / lilac diamond motes on a sphere around the torso (`Idle`) | Tech Sphere hex bubble dropped (read as a bubble, not a line) | ring is a mesh line, not the mockup's soft inner glow |
| Entrance | 13 | hex crack net (purple) + lip ring + dust + thorn ring on the landing + spike-fan screech shards (`Entrance`), crown of 12 pointed slabs and 12 thrown chunks (runtime) | Big-Crack Ash1 dust, Wind-02 downdraft | slabs are rock-chip meshes, not boxes; no pit hole mesh (cracks + ring only) |
| WingGale | 01, 22 | windup: 3 faint pale-blue crescents (0.6 / 1.1 / 1.8 cells) brightening, swap cells boxed green and silence cells cold blue, 2 leaves; cast: 4 crescents (blue body, acid-green edge line) 100 ms apart, leaves + blue chips + dust; impact: faint 3-line arc over the board, 2 green curved double-arrows per swap pair, lit cell plates, green silence badge over a grey disc | Wind-01 / Wind-02 / Tornado Impact1 only as dust | wing rim glow not built (no mesh along the wing edge); gusts capped at the board width; padlock glyph not drawn |
| BroodSac | 08, 15, 30 | gold ring marker (1.3 cells, 4 nubs), gold ball in the jaw, green glob with a 6-segment green / black trail, jagged goo splat + floor cracks + gold impact dashes (`GooLand`); egg break: goo splat, green ring 3.5 cells, 4 goo blobs, shell chunks | Blood-Punch dropped (dark, unreadable); Crack-01, Shield-Break specs | egg wobble ghosts and the hit-dot row not rebuilt (HitCounter owns the counter) |
| Chrysalis | 12, 18, 24 | purple 4-cell marker with nubs, lilac spirals + web ring (windup); strike: 10 purple spikes + ground glow + flat spike fan (`CocoonClose`); idle: silk web ring, 7 green crown spikes, lilac diamonds, green tendril beam; hit: white-lilac star with 3 purple spikes; break: goo splat + shards | Tech Sphere centre / ring, Tornado Windspin for the spirals | no ribbon helix mesh and no S-curve ribbon (beam with sine sway stays) |
| Updraft | 06, 27 | giant double up-chevron over every lane enemy + double rings, 3.5-cell double ring under the boss; lifted: faceted bubble with bright rim, rising chevrons, downward streaks, cold cubes; landing: 4 tall spikes + ring per enemy | Tornado-01 Windspin (2 layers), Crack-01 | no floor-to-feet pillar block, no 4th-bubble shot spark star, no row-wide arcs |
| Devour | 14, 39 | crimson ring + thickening line under each ant, tapered crimson streak with 2 jagged spikes while pulled, ants shrink; hex-dome (lilac, bright rim, 1.2 s, capped 44) + green plus signs (2 big, 8 small), sparkle stars, lilac diamonds | Pull inhale stack, HitLines, Debris | dome is a faceted orb (the HexDome sprite is not used on it); dart tip direction unverified |
| HiveFrenzy | 02, 36 | 6-chevron red strip, red rings, 5 red diamonds fanned; dive: 5 purple ghosts (normal materials, translucent), 6 long red speed lines, boulders; brake: red hex ring, glowing red crack web, grey dust cone, 4 claw gouges, flung boulders; haste: red glow pad + streaks per enemy | Big-Crack Ash1 (grey), Pull LinesA/B | lava Impact discs dropped (orange puddle looked wrong); gouge angle is a guess |
| Phase 2 | 03 | thorn crown 0.3 -> 1.0 over 0.5 s capped at 28, hex-crack ring inside, diamonds rising, floating slabs, settled floor via `Phase2Hold`, dark-green floor wash | Wind-01 ring only | shiver marks at the board corners not built |
| Phase 3 | 09 | red thorn ring, green glow crack network (28), red crystal shards, green diamonds, deep-red wash, `Phase3Hold` | Pull hit embers | red crescent halos around the head not built |
| Death | 07 | green spike fan + broken thorn ring, lilac dust ring on the collapse, faint scorch ring that stays, purple plate shards, 6-coin gold pile, shatter + diamonds | Shield-Break specs, Tech Sphere centre | white full-body flash is the `BossDeath` preset (not a mesh recolour); ribbon S-curve not built |

## Body-clip mismatches (report only, no Blender rebake)

`tools/enemies/w1/author_clips_kingant.py`, none seen playing: Updraft needs the wide upward wing beat and the deep initial crouch with hands low; Devour needs the head thrown back with antennae spread (39 P2-3); Chrysalis arms level and wide with half-open wings; HiveFrenzy mid-dive near horizontal with claws forward (36 P4); phase 3 one knee down, head up; Death stagger -> kneel -> prone with wings flat -> dissolve. Exact changes are the pose lines of each row in `BOSS_VFX_REF_KINGANT.md` section 2.

## Unverified / remaining

- Nothing was viewed in Studio. Unverified: that flat particles lie flat and keep their shape at 28 studs (particle size limits), the dart / crescent / chevron mesh facing, (all 9 sprites are Approved Image assets). Round 3: the client log 'No asset content representation found' for RuneRing / SpikeFan / GooSplat / HexDome was a propagation delay (assets were fetched within minutes of upload); on 2026-12-16 all 9 ids return AssetFetchStatus.Success from ContentProvider:PreloadAsync in Edit and the Open Cloud asset-delivery URLs resolve, PNG format/size identical to the working ones, so no re-upload was done. Round 3 also: HiveFrenzy strip smaller and softer with small dark rubble, phase 3 floor wash lighter (no boss tint exists in KingAntFx), death burst toned down.
- Not built: wing rim glow, ribbon helix and S-curve, pillar blocks, shiver marks, head crescent halos, egg ghosts and hit-dot row.
- `redeem.spec.luau` fails in the shared catalog (not a King Ant file).

## Manual test steps (Studio Test Place, then a live W1 boss run)

1. Run a W1 boss wave (or force `W1B1`). Phone preview 844x390 and desktop. Check every ring stays inside the arena and no flat sprite shows as a blank square.
2. Each ability once: telegraph about 1 s before the cast, cast on the clip frame, impact on the board; entrance, phase 2 / 3 (lower boss HP), death (coin pile stays about 3 s).
3. Hit an EggSac and a cocoon to break; leave one egg to hatch.
4. Updraft: lift, land (spikes), and kill one mid-lift (no leftovers).
5. Settings: reducedMotion on (no shake, sparks, chips, ghosts), phone tier.
6. End the match mid-ability: `workspace.KingAntFx` empty, `Fx.Live()` returns to 0.
7. Confirm nothing visual affects damage or rewards.
