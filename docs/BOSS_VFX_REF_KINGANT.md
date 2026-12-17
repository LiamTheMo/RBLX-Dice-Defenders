# King Ant (W1B1) VFX: per-image reference analysis and rebuild spec

Study document, no code changed. Source images: `Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/NN_exec-*.png` (each opened individually at full size) plus `CAL-0.png`. Prompts: `Assets/Models/Enemies/_v2/BOSS_ABILITY_VFX_PROMPTS.md` section 3.1.

## 0. Honesty section (what was and was not seen)

- **Mockups: all King Ant images seen individually**, numbers identified by content (the old docs only listed Mage Orc / Crimson Knight numbers). Mockup colours below are eyeballed from the PNGs (hex = nearest read, not sampled).
- **Kit place: NOT visually captured.** Studio Play in `A Ton Of VFX.rbxl` was started 4 times and every time returned to Edit mode within seconds (other agents share this Studio and call stop; it is also the single viewport). One Play session lasted long enough to stage Tornado-01 once, but the stage was lost before a capture. An Edit-mode clone-into-workspace attempt was denied by the permission system (kit must stay untouched) and was not retried. Edit-viewport captures of the kit's in-place showcase (persistent Rate emitters only; `EmitCount` effects do not fire in Edit) hit shared-camera / wall geometry and showed only unrelated effects (a cyan disc, green slashes, chain rings). **No usable kit capture was produced and none was saved** (`kit_captures/KingAnt/` was not created). Kit "how it looks" below therefore comes only from the existing property dumps (`KitDump/KingAnt_*.luau`), i.e. unobserved. The dumps also replaced the kit's real textures by our `FxTex_*` keys, so the real kit art (wind swirl, ring, smoke sprites) was never recorded anywhere.
- Consequence for the reader: the "best kit effect" column states recipes and sizes from the dumps and a judgement of fit. Whoever rebuilds must replay the kit in an uncontended Studio (see section 6) before trusting the fit.

## 1. Global findings (apply to every row)

**G1. The mockups are faceted flat shapes, not particle smoke.** Every reference effect is a hard-edged low-poly stylised mesh/decal: crescent bands with bright edge lines, thorn rings (a ring band with triangular barbs pointing in and out), faceted translucent domes and bubbles, jagged splats, crack networks that glow, diamond/plus/cube motes, shard chunks. Only dust, leaves, motes and drips are particle-like. The current build replays ~10 kit emitters re-skinned with soft sprites (`Wisp1`, `Smoke1`, `Mist`, `Spiral`): that produces soft blobs and cannot read like the mockups. Highest-impact change: build the hero shapes as **meshes / flat decal rings** (section 2 list) and use kit emitters only as the supporting layer (dust, ash, debris, sparks), recoloured.

**G2. Scale.** Mockup scale: 1 board cell = 6 studs = ~148 px at the board, ~24 px per stud at boss depth. The mockup boss is ~415 px tall (antennae included) = ~17 studs = ~2.8 cells (prompt says 17 studs / ~4 cells). The game boss is 52 studs (8.7 cells). So:
  - **Board / lane / object effects** (locks, swap arrows, cell outlines, gust arcs, egg, cocoon, bubbles, lane haste auras): specify in **cells / studs** (as below), do not scale with the boss.
  - **Boss-attached ground and aura effects** (idle ring, roar rings, wing glow, death rings): the mockup number is for a 17-stud boss. Scale by `Hb/17` (3.06 for a 52-stud boss) **but cap the outer radius at the arena width** (about 14 cells wide visible) so a ring stays on screen. Numbers below give both: "mock" (mockup studs) and the cap rule.
  - Pixel-to-stud used: 24 px = 1 stud at boss depth. "H" = boss height.

**G3. Palette (read from mockups).** Boss plates #2B2638 / #4A4460, eyes #FF2A2A, wings #B9B4D6 at ~35% with faint dark veins. Acid green #7BE06A (glow edge pushes to #6CE030), lilac #B78CFF, pale blue body #8FA8C8 -> bright #BFE4FF, cyan-blue #8FD0FF for cold, silk #C8B8A0 / #D8D0BC, sand #C8B070, goo brown #6B5A2E, devour crimson #B0203C, frenzy red #FF3040 / #E01020, floor tint green #2E4A2A (phase 2), floor tint red #4A1A24 (phase 3), shard purple #5A3A8A (death plates), gold coin #FFD020.

**G4. Glow style.** Bright thin edge line (almost white-green or white-blue) on the outer edge of every flat band, a soft 20-30% halo outside it, interior body at 40-60% opacity with visible facet shading (2-3 tone). Not additive smoke.

**G5. Mesh set to add (no existing mesh covers these):** (a) thorn ring: flat annulus with 12-16 triangular barbs outward and inward (phase 2/3 roar ring, idle diamond ring variant); (b) crescent gust: existing `Fx_E11_ScytheArc` is the right idea, needs a faceted bowl-crescent with a thin separate edge band; (c) faceted bubble: low-poly icosphere ~50 faces, translucent, with a brighter rim ring (Updraft, SH-3/4); (d) hex/faceted dome half-sphere (Devour shield, SH-4); (e) goo splat: flat 8-point star with jagged rim + a few droplet hexes; (f) up-arrow chevron prism (Updraft lift pillar: translucent blue block with 2 chevron stripes); (g) shard set: elongated diamonds, cones with a lilac band (egg shell), slab boxes (floor tiles with glowing edge); (h) glow crack network decal (hex-cell cracks, green or red); (i) silk pentagram/web ring decal; (j) chevron strip (double-chevron, red); (k) padlock-in-ring badge (exists as LockFx for dice, reuse the green ring colour). Textured flat quads with an alpha-cut sprite are fine when a mesh is not worth it (a), (h), (i), (j), (k).

## 2. Per moment table

Columns: reference image(s) | required look (what the image shows, exact) | kit effect to replay (recipe from dump; **look unobserved**) | adapt | numbers.

### 2.1 Idle (05)

| | |
|---|---|
| Ref | 05. Camera CAL-0. Boss standing centred at lane far end, arms hanging, claws low, wings folded narrow along the legs (pale grey-lilac, almost opaque-looking, long and narrow). |
| Look | Flat thin glowing ground ring under the feet: ellipse ~400 px wide (mock 16.5 studs = 2.8 cells, ~1 H wide) , 6% line thickness, dark green #3C9A30 line with a soft #2E7A28 inner glow and a darker green fill at ~15%; **4 solid green rhombus markers (#4CE040) at N/E/S/W of the ring** (about 0.9 stud). 8-9 diamond motes floating at different heights around the torso, green #4CE040 and lilac #B78CFF, 10-30 px (0.4-1.2 studs mock), slow drift, no trails. Red eyes only glow. Nothing else. |
| Kit | Tech Sphere Hex / Center / Blue Ring (`Idle` set) in the dumps. Ring emitters in the kit read as a hex bubble, not a thin line (unobserved). |
| Adapt | Replace with ring decal (thin line + 4 rhombi) as a mesh/decal; keep motes as a low-rate emitter with the `Fx_Diamond` / octahedron sprite, no wisps. |
| Numbers | Ring width 16.5 mock studs x `Hb/17` capped 36 studs on a 52-stud boss; line 0.5 stud; rhombi 1.2 stud; motes 8 live, size 0.5-1.2 studs x scale, lifetime 3-4 s, rise 1.5 studs/s, colour 60% green 40% lilac; eyes pulse 0.6 Hz. |

### 2.2 Entrance / spawn (13, 6 panels)

| Panel | Look | Body pose | Numbers |
|---|---|---|---|
| P1 | Floor circle crack: ring of hexagonal cracks, thin purple #9B4DE0 glow in the seams, 5-6 grey rubble boulders #8A7F95 around (0.5-1 cell), ring ~3.5 cells | none (boss hidden) | ring 21 mock studs |
| P2 | Hole bursts: circular pit, crown of pointed stone slabs lining the lip, purple #A855F7 glow rising from the pit, purple thin ring on the lip; two rings of rectangular slabs (0.8 cell) and chunks thrown up and out, slabs rotating | hidden | 10-14 slabs, throw 8-14 studs high, 0.6 s |
| P3 | Boss rises from the hole, standing straight, arms slightly apart, wings folded, purple glow on the legs, crown of spikes at the waist, slabs still flying | rise 4 studs-equivalent out of the pit | glow #A855F7 under feet |
| P4 | Lands: squash crouch (knees bent, arms low), **wings spread wide and snapping open**, rubble ring around feet, flat jagged purple thorn ring (#B77AE8) at the feet, cracks | crouch then wings 90-110 | ring 24 mock studs |
| P5 | Screech: head back, arms out, claws curled, wings folded; **3 concentric purple crescent arcs (#A855F7, tapered ends) around the boss plus 6-8 purple diamond/crescent shards radiating**, floor cracks | roar pose | arcs 14/26/40 mock studs |
| P6 | Idle with 8 green diamond motes, small green flat glow at feet, 2 green shard spikes on the ground | idle | as 2.1 |

Kit: Big-Crack-01 (Impact discs + Ash1/Fire1 fountains) + Crack-01 + Wind-02 (current `Entrance`). Fit is plausible for dust / rubble fountain but not for the hex cracks, the slab crown or the thorn ring. Adapt: build the crown of slabs and the thorn ring as meshes; use the kit Ash/Fire fountains recoloured #8A7F95 / #A855F7 as the dust under the thrown slabs.

### 2.3 WingGale (01 key, 22 strip)

Pose (22): P1 stands wings folded; P2 wings spread ~70 deg, **upper wing edges glow green** (thin #6CE030 rim on the top edge, 2-3% of wing width); P3 held: wings fully spread and bent down at the tips (cape-like arcs), rim brightest and thickest (#7BE06A, glow), antennae forward; P4 wings snapped down, motion blur ghost of the wings, **2 green crescent slashes (#6CE030) behind the head** (above and either side); P5 wings swept back and blurred; P6 wings folding.

| Beat | Ref | Required look | Kit | Adapt / numbers |
|---|---|---|---|---|
| Telegraph | 22 P1 | **3 faint stacked pale-blue crescents** (#7C90B8 at ~35%, faceted, thin) on the lane in front of the boss: widths 0.6 / 1.1 / 1.8 cells (mock 5, 9, 15 studs) spaced 1.5 cells; 2 green leaves; dust specks. | Beams.Wind-01 Wind1 / Smoke1 inhale (`GaleInhale`) | Keep arcs as flat meshes (current `Fx_E11_ScytheArc` x3 ok). Reduce or drop the inhale smoke; add leaf sprites (#6BD04A, 0.8 stud, tumbling). |
| Windup | 22 P2, P3 | Arcs brighten to #8FC8FF; wings spread, **green wing rim**. P3: **swap cells outlined: 4 cells with green #7BE06A box outline + 20% green fill (row 1 cols 1,2,4,5 in the strip), 2 cells cold-blue #8FD0FF outline (row 3 cols 2, 4)**. | none (cell outlines = LockFx / marker) | Cell outlines are required (we only had them implicit): outline 0.25 stud, glow, fade in over the last 0.5 s. Wing rim: neon part along the wing mesh top edge, #7BE06A, transparency 0.3. |
| Strike | 01, 22 P4 | **3-4 stacked big crescents** sweeping from boss to board: body #7FB4F0 -> core #BFE4FF with facet shading, **bright thin edge line #6CE030 on the outer edge**, glow halo. At boss: radii 14 / 24 / 36 / 46 studs across (this is board-relative: the largest ends ~1.4 board widths = 42 studs and overruns the board by ~1.5 cells each side). Rubble ring + shards (#5A6A90, 6-8) at the feet; green leaves (10-12) and blue-grey shards (10) carried along the arcs. | Wind-02 Wind1 x3 @ 0/0.12/0.24 s + Tornado Impact discs (`GaleSweep`, `GaleRing`) | Gust = body mesh + edge mesh, 4 gusts at 100 ms intervals (we have 3 at 120 ms), width 14 -> 42 studs, travel boss -> board over 0.8 s, thickness (front-to-back) 8 studs, fade last 25%. Keep Tornado Impact discs only as the soft ground dust under the feet. Shake: 3 small pulses as now. |
| Impact | 01, 22 P5 | A **giant very faint wide arc** (3 thin concentric blue lines, ~9 cells wide) passes over the board; swapping dice lift 0.4 stud with **two curved green double-arrows (#6CE030, chevron heads, ~1.4 cells long) between each pair** and a grey-white ghost swoosh; moved cells lit bright blue #9FD8FF with an inner crystal facet. Silenced: padlock badge. | Wind-01 (`SwapLand`), Shield-Break Specs (`SilenceShatter`) | Add the green curved double-arrow decals between each swapping pair (missing today). Lit cell = cell-sized translucent blue crystal plate 0.2 stud high, 0.6 s. |
| Aftermath | 01, 22 P6 | Landed cells bright blue plates fading; **silence = circular badge: grey #8A8A98 disc + dark ring + green #7BE06A progress arc + white padlock**, one per silenced die (cells (r1,c4) and (r3,c2) in 01), die body desaturated/hidden. Leaves settling. | LockFx | Use the existing LockFx badge but with the **green** ring; countdown 4 s ring depletes. |

Deviations now: soft smoke gust instead of faceted crescents with an edge line; 3 arcs not 4; no cell outlines in windup; no swap double-arrows; silence ring colour (pale blue) should be green on the badge.

### 2.4 BroodSac (08 key, 15 strip, 30 object)

Pose (08): boss bows low, head forward and down, **jaws open with 3 goo strings (#7BE06A) drooping from the mouth and one falling drop**, arms wide and low (claws near the floor), wings folded behind and pointing down. 15: P1 stands; P2 bowed, gold ball in the mouth; P3 head forward, spit; then stands up again.

| Beat | Ref | Look | Kit | Adapt / numbers |
|---|---|---|---|---|
| Telegraph | 15 P1 | **Gold ring marker** on the lane 1 cell ahead: ring 1.3 cells (mock 8 studs) x 0.5 cell, line #D8B050, 4 rhombus nubs at N/E/S/W. Outline only. | none | Marker already exists; recolour gold #D8B050 (it is cream), 4 nubs. |
| Windup | 15 P2 | Glowing sand-gold ball #E0A830 in the mouth (0.6 stud mock, bigger = jaw swell); marker half filled with flat sand #C8A860. | Pull Big Impact / Ring | Gold ball glow, no inhale spiral. |
| Strike | 15 P3 | **Green faceted glob (#6CD030, 0.5 cell sphere) on an arc with a striped trail (green with black segments)** mouth -> marker, 120 ms; marker fully filled gold. | Tornado / Wind (current) | Mesh `Fx_Orb` low-poly green + segmented ribbon trail (alternating green / #1E1A28 bands, 6 segments). |
| Impact | 15 P4, 08 | Egg pops with squash-stretch on a **jagged 8-point green goo splat (#7BE06A, ~1.6 cells)**; **4 gold-tan dash lines (#C8A040) radiating above the egg** (impact lines); dark floor cracks radiating from the base to the board edge; Runner ant steps out. | Blood-Punch Blood1/Blood2 + Crack-01 (`GooLand`) | Goo splat decal flat star + 6 droplet hexes; gold dashes 4 x (1 stud x 0.2), fade 0.3 s. Keep Crack. |
| Idle | 08, 30 P1 | **EggSac**: faceted ovoid, cream-sand #C8B88A body with lighter #E8DFCB top and brown #7A5A30 vein lines, translucent shell exposing a **bright green core #7BE06A -> #B0F050** in the lower two thirds (a hex-shaped glow window); wet goo splat under it; **4 hit dots above** (green hexes #6CD04A, 0.5 stud, spaced 1.2 studs in a row). Size ~1.3 cells wide, ~1.6-1.9 tall (8 x 10 studs). | Tech Sphere Hex / Center (`SacIdle`) | Current 7.2 x 10 is right; add the green core window and the hit-dot row (ours has a counter, check it is a row of hexes above the egg, not floating text). |
| Wobble | 30 P2 | Egg tilted ~25 deg, grey translucent motion ghosts (2), green crescent swooshes top-left and bottom-right, **a bright green light crack across the upper right**. | Shield-Break | Wobble 8 -> 25 deg, 2 ghost clones at 25% alpha, crescents as small ScytheArc. |
| Break | 15 P6-left, 30 P3 | 6 large faceted tan shell chunks (0.8 cell) fly out, **3-4 faceted goo blobs (#6CD030) puff 1.5 cells tall**, thin green flat ring 3.5 cells wide on the floor, small green shard spikes. | Shield-Break + Blood1 + Crack (`SacBreak`) | Blobs = low-poly spheres scaling 0 -> 1 -> fade 0.5 s; ring decal #7BE06A. |
| Hatch | 15 P6-right, 30 P4 | Shell splits in two standing halves, gold crack seam on top, 2 Runner ants burst out with goo puff, gold radiating dashes, green ring. | `SacHatch` | Two half-shell meshes opening 40 deg each. |

### 2.5 Chrysalis (12 key, 18 strip, 24 object)

Pose (12): arms **spread wide and level**, claws open, wings half open, standing straight, a **green plus-sparkle above the head and a 4-point green star at the chest**; green aura halo behind the boss. 18: P1 telegraph stands; P2 kneel/crouch with wings wrapped forward; P3 rises arms spread; P4 slam/close; P5-6 stands.

| Beat | Ref | Look | Kit | Adapt / numbers |
|---|---|---|---|---|
| Telegraph | 18 P1 | **Large purple ellipse (#9B5DE0) ring ~4 cells (mock 24 studs) with 4 diamond nubs, dark-purple 40% fill; 8 thin curved purple silk wisps (#B89AE8) rising from the floor around the ring, height ~1.2 H (mock) ~ 20 studs**. Note: telegraph is purple, not cream. | Tornado-01 (`SilkSpiral`) | Ring decal purple; wisps = tapered flat ribbons rising. |
| Windup | 18 P2, P3 | Boss ringed by **flat lilac ribbon spirals (#C0A8F0), 2 levels then 3 tight loops**, ribbon width 3% H, wound around the body, a purple ring on the floor. | Tornado Windspin 1-5 (kit shoots down, we emit up) | Ribbon mesh helix (3 turns, pitch 1/3 H) rotating 1.5 turns/s; kit Windspin as a faint support only. |
| Strike | 18 P4 | **Cocoon snaps closed**: cream egg, surrounded by **~10 purple crystal spikes (#A070E0) radiating up to 2 cells**, purple ground glow disc, flash. | `CocoonClose` (Tech Sphere Bubble) | Spike fan mesh (10 cones, 0.25 s), no force-field bubble. |
| Idle (regen) | 12, 18 P5, 24 P1-P2 | **Cocoon**: cream-grey faceted ovoid (#BDB5A5, #C9C1B0), **4 diagonal silk bands (#C8C0D8 flat ribbon, lilac-white)**, green seams leaking light (#7BE06A -> #A0F040 glow) in the gaps, size ~1 cell wide x 1.4-2 tall (6-7 x 9-12 studs). **Silk web ring on the floor: cream #D8D0B8 thin pentagram within a circle, ~2.3 cells (14 studs), over a soft green glow ellipse.** **~7 green leaf-crystal spikes (#4CD037, 2 stud) ringed around the base**; green double ring (thin broken, 2.6 cells) in 24. **Tendril: S-curve ribbon #6CE030 (0.2 cell wide) from cocoon top to boss chest/mouth, glowing**; 6-8 lilac + green diamonds along it; boss green aura (#3FA030 radial 30%) and chest star. | Tech Sphere (`CocoonIdle`, `RegenAura`) | Our cocoon 7.4 x 13 is right. Missing: floor web ring, green spike crown, lilac diamond motes, S-curve tendril as a real ribbon (today beams are not ported). Tendril: 8-segment bezier ribbon animated with sine 1 Hz, width 1.2 studs. |
| Hit | 24 P3 | Green seam splits (bright lightning crack), **white-lilac hit flash star (#F0E8FF with 3 long purple spikes #B070F0 pointing out)**, 2 grey chips. | Shield-Break Specs | Hit: star flash 0.12 s, 2 chips. |
| Break | 18 P6, 24 P4 | **8-12 horn/cone chitin shards (#CFC6B4 with lilac band) in a star pattern**, flat **8-point green goo splat (#6CE030, lighter centre #9CF050)** with 6 small hex dots; green glow on boss gone. | Shield-Break + Hex (`CocoonBreak`) | Cone shards meshes; splat decal. |

### 2.6 Updraft (06 key, 27 strip)

Pose (27): P1 deep crouch, arms hanging low and forward, wings folded back; P2-3 standing, **wings spread very wide and up (each wing ~half the span, swept up and out)**, claws open at hips; P4 wings folded, stands.

| Beat | Ref | Look | Kit | Adapt / numbers |
|---|---|---|---|---|
| Telegraph | 27 P1 | **Under each lane enemy a flat pale-blue double ring (#A0D0F8, ~1 cell = 6 studs) and above each a giant upward double-chevron arrow (#8FB8E8, ~1 cell wide, ~1.3 cells tall)**; under the boss a flat 3.5-cell double ring (#9FC8F0). | Tornado Impact discs | Arrow = translucent chevron mesh (2 stacked V's), per enemy, 6-enemy cap. |
| Lift | 27 P2 | Enemies ~1 body high in **glass bubbles (faceted, #8FB4E8 35% with highlight)**; **translucent vertical blue block pillars (#A8D4F4, chevron pattern, 1 cell wide) from floor to feet**; small blue cubes (#9FC8F0) sparkle; ring on floor. | Tornado Windspin (`LiftArrows`) | Pillar = prism mesh with chevron texture rising 0.4 s; bubble faceted. |
| Hover | 06, 27 P3 | Bubble faceted icosphere ~6 studs dia (1.2 x enemy), enemy centred; **3-4 wavy thin jagged vertical wind streaks (#8CB8E8) trailing below, ~3 enemy heights**; floor: **two concentric rings (#7FC0FF)**; **one 4-point white-blue spark star (#D8F0FF) + 6 shards on the 4th/5th bubble** (the shot bounce); 5-6 green leaves (#6CD040) and blue-grey cubes floating; around the boss two flat blue rings + vertical blue light columns (the wings' updraft), small blue crescent arcs beside the wings. | Tornado-01 (`WindRise`) | Enemy spacing 8.7 studs mock. Streaks = tapered quads. Spark: flip star billboard 0.15 s on shot. |
| Landing | 27 P4 | **3-4 tall sharp light-blue spikes (#A8D0F0, ~2x enemy height) per enemy burst up**, 3 thin concentric ellipse arcs (#9CC8F0) across the whole row (~6 cells) on the floor, ice-like shards #B8D8F8 at feet. | Tornado Impact + Crack-01 (`LandShock`) | Spike fans mesh, 0.3 s, ring arcs expand 0 -> 6 cells 0.5 s. |

Deviations now: bubbles probably soft (no faceted mesh), no chevron pillars, no spike landing, ring colours.

### 2.7 Devour (14 key, 39 strip)

Pose: head thrown back, **jaws wide open** (white fangs, glowing red throat), arms wide with curled claws, antennae spread (39 P2-3), wings folded. 39 P1: head level, red eyes glowing.

| Beat | Ref | Look | Kit | Adapt / numbers |
|---|---|---|---|---|
| Telegraph | 39 P1 | Each eaten ant has a flat thin **crimson ring (#B0203C) under it (0.8 cell)**; **thin dark-red lines (1-2 px) from each ant to the boss mouth**. | Pull Ring | Ring + 1 stud-wide thin quad line per ant. |
| Windup | 39 P2 | Lines thicken to **tapered bands (#C0143C, with a lighter core #FF3050, lilac edge #A060F0)** ~1 stud wide at the ant, 0.1 at the mouth. | Pull Lines | Tapered quad, UV scroll toward the mouth. |
| Strike | 14, 39 P3 | **Ants dragged toward the mouth in long tapered crimson streaks (#B0203C 70%) with jagged shard trailing spikes (#FF3050) at the ant end; ants shrink as they approach**; lilac shards at the sides. | Pull full stack (`DevourBite`) | Per ant: streak quad from ant pos to mouth with trailing 6 jagged shards; scale ant 1 -> 0.1 over 0.25 s. |
| Impact | 14, 39 P4 | **Faceted translucent lilac hex-dome (#A060F0 35%, brighter rim ring on the floor #B070FF, 1.7 H wide = mock 4 cells, 1.3 H tall)** around the boss, **~10 green plus signs (#6CD04A; 2 big at 2.5 studs, rest 1 stud) + 3 four-point sparkles + 4 lilac diamond shards** popping around it; tiny dark-red crumbs on the floor. | Pull Hit / Big Impact (`DevourBite`), Tech Sphere (shield) | Plus sprite is missing in `FxTextures` (nearest: Star8) -> add a plus texture or build from two crossed thin parts; dome = faceted half-sphere mesh (shared with SH-4); 1.2 s then fade to a rim. |

### 2.8 HiveFrenzy (02 key, 36 strip)

Pose (02, 36): P1 standing on the red chevron path; P2 **deep sprinter crouch, claws on the floor, wings snapped wide up (full span)**, red rim glow on edges; P3 launch: body blurred horizontal, old spot kicks up dust; P4 mid-dive: **low horizontal body with arms forward, claws forward, 3-5 purple afterimages (#6B3FA0 at 35-20%, receding up the lane, red eyes bright)**; P5 brake slide crouched, claws forward; P6 standing again.

| Beat | Ref | Look | Kit | Adapt / numbers |
|---|---|---|---|---|
| Telegraph | 36 P1 | **Red double-chevron path strip on the lane** (#E01020, 55% with glow, 4 chevrons, strip 2 cells wide, boss to dive end) ; **red thin ring (#E01020) under each lane enemy** (0.8 cell). | Crack/Big-Crack Impact discs | Chevron strip decal (`Fx_C04_Chevron` exists: use it 4x). |
| Windup | 36 P2 | Red rim glow on the boss edges, ring (#E01020, 2 cells) under the boss, **4-6 red sharp diamond shards (#FF3040) fanning out horizontally**; rumble. | Big-Crack Impact | Rim = Highlight outline red 0.3 alpha. |
| Launch | 36 P3 | Boss motion-blurred along the path, dust burst + 3 stone boulders (grey-purple) at the old spot. | Big-Crack Ash1 / Fire1 | Keep, recolour dust #6E6A80. |
| Mid-dive | 02, 36 P4 | **5 purple ghost clones (#6B3FA0) stacked behind, 35% -> 10%, spaced 3 cells**, **6+ long thin red speed lines (#FF3040, triangle quads, 12-20 studs long)** diverging from the rear, **purple dust trail (#6B3FA0 smoke)**, 8-10 blue-grey boulders (#6A7C9E) being flung (0.3-0.8 of torso). | Pull streaks (`HasteAura`) | Ghosts: clone the rig parts (we have `Ghosts = 3`, ref is 5). Streaks as quads. |
| Impact | 36 P5 | Brake: **red hex ring (#E01020 thick, 4 cells) flat on the floor**, shock ring, **crack web with glowing red seams**, **dust cone of large faceted grey boulders (#8A7F95) behind**, **3-4 deep claw gouges (dark slashes) angled across the floor toward the board, ~3 cells long**. | Big-Crack Impact1/2 + Crack-01 (`FrenzyBrake`, `FrenzyShock`) | Gouges = 4 dark slash decals (`Fx_C02_Scratch`), boulder cone 8 meshes. |
| Aftermath | 02, 36 P6, 41 | **Every lane enemy: red glow pad (ellipse #D01020, ~1 cell) under it + 3 red sharp streak spikes behind it (pointing back, 1.5 cells)** for 6 s; floor gouges remain. | Pull streak | Ellipse decal + 3 triangle quads per enemy (6 enemy cap). |

### 2.9 Phase 2 (03)

Pose: **head thrown back, mouth open (screeching), arms out and slightly down with claws curled, wings semi-spread at ~40 deg and a lilac blur (buzzing)**, feet apart, body leans back.
Look: floor wash **dark green (#2E4A2A) over ~13 cells**; **inner thin glowing green ring (#7BE06A, 2.0 H = mock 34 studs) with a hexagonal green crack pattern inside it; outer ring a thick (6% of its radius) glowing green #6CE030 band with large triangular barbs pointing in and out (thorn crown), ~3.7 H = mock 64 studs wide, motion-streak ends**; 6-8 loose grey slabs (boxes, green glowing edges, floating, 1-2 studs mock) and chips; **8-10 acid-green octahedron motes (#4CD037)** rising; **4 white double-chevron shiver marks at the board corners** ("(( ))").
Kit: Wind-01 + Wind-02 (`WingBuzz`), Tornado Impact + Shield-Break Shockwave (`RoarRing`). Fit: the ring shapes are not kit-like; thorn ring is a **new mesh**; slabs / motes via kit Ash.
Adapt / numbers: thorn ring mesh expanding 0.3 -> 1.0 over 0.5 s, outer ring cap at arena width (about 50-60 studs), 14 barbs; floor wash = flat decal ellipse alpha 0.25 for the phase duration (or fade over 3 s); shiver marks = Feel `PhaseChange` on the board corners; wings blur = fast sine +-6 deg at 25 Hz.

### 2.10 Phase 3 (09)

Pose: **boss on one knee, fists low and forward (claws spread), head up, wings half open translucent purple-red**, body plates crossed by **glowing red fissures (#FF3040)**, eyes blazing (white-red).
Look: whole floor **tinted deep red (#4A1A24)**; **huge translucent red thorn ring (#E8283A, ~3.4 H = mock 58 studs, barbs L/R/bottom ~25% of the radius)** plus **two red crescent halos around the head (#FF3040, 1.2 H wide)**; **6-8 glowing acid-green crack branches (#7BE06A, thick 0.6 stud, forking) running from the knee past the board (the cracks cross the board edge)**; **10-12 elongated red crystal shards (#E02030, 1-3 studs mock) flying out and 7-8 green octahedra**; embers; rubble at the knee.
Kit: Big-Crack + Pull Ring (`RoarRingRage`). Adapt: the green cracks are the single most distinctive element: use the crack network decal with a green glow; the red thorn ring = recolour of the phase 2 mesh; plate fissures = emissive crack texture on the body (SurfaceAppearance / glow parts), 1.5 s ramp.

### 2.11 Death (07, 6 panels)

| Panel | Look | Body pose / clip | Numbers |
|---|---|---|---|
| P1 | **Total white flash**: boss fully #F0EAFF (flat white-lilac, wings white); **8-10 radial acid-green spikes (#6CE030, 0.4-0.6 H long, thin triangles)** bursting around the body; broken green thorn ring (#6CE030) at the feet. Hit stop. | standing, head back | white 80 ms hit stop (`BossDeath` preset), spikes 0.2 s |
| P2 | Stagger: wings **torn (ragged holes)**, **green and red crack lines on chest / torso**, a few green/lilac diamonds, broken green ring arcs. | stagger back, wings flicker | cracks ramp 0.4 s |
| P3 | **Kneeling; plates fly off as 10-12 faceted purple shards (#5A3A8A / #4A3A70, up to 0.15 H)**; red + green cracks remain; ring arcs green. | kneel | shards thrown 4-8 studs |
| P4 | Collapsed **face down, wings spread flat**; **flat jagged lilac thorn ring (#8F6FB8) ~1.8x boss width (mock 30 studs)** (a dust ring), flying shards. | prone | dust ring 0.6 s |
| P5 | Body breaking up: **S-curve ribbon of green + lilac (two crescent swooshes #7BE06A, #B78CFF) rising**, cube motes (green / lilac / dark) rising, green arcs, small dark shards; body mesh fades 1 s. | dissolve | 12 cubes 0.4-0.8 stud |
| P6 | **Empty: faint dark-lilac thorn-ring scorch (20%) + 6 stacked gold coins (#FFD020 octagons, ~0.15 H pile)** + 5 tiny motes rising. | none | scorch persists 3 s |

Kit: Shield-Break shatter x3 + Tech Sphere + Wind-01 (`DeathDissolve`), `CoinGlints`. Fit: plates / shards via Shield-Break Specs recoloured; the flash, spikes, thorn ring, ribbon and coin pile are new meshes.

### 2.12 Shared (41 haste/armour, 43 locked die, 45 boss shield)

- **41 (lane auras)**: haste = red glow rim on each enemy with 3-4 tapered red streaks behind (#FF3040), armour = cyan-blue translucent faceted shell (#40C0E8, 35%), freeze/other = pale-blue floor ring (#A8D0F0) + blue shards at feet. Use the red variant for HiveFrenzy.
- **43 (die lock)**: a round grey stone with chain and padlock, blue (#8FD0FF) ring with a progress arc; break = cracked padlock with blue lightning + 4 cyan arrows. Colour the King Ant silence ring **green** per 22 P6 (a mismatch between 22 and 43 exists; 22 is the King Ant authority).
- **45 (boss shield)**: faceted lilac dome (#9B4DE0 40%), bright rim ring at the base, gold hit ripple (concentric rings #FFD23A with 4 spark spikes), shatter into triangular lilac shards, stun = 3 gold stars orbiting the head + 2 white hit marks. Reuse for Devour shield.

## 3. Priority deviations (highest impact first)

1. **Particle-first look.** Hero shapes are soft sprites replayed from the kit with look-alike textures. The mockups are faceted flat meshes with bright edge lines (G1/G4). Build the 11 mesh/decal shapes (G5) first; replay kit emitters only as dust / debris / motes. (Affects every row.)
2. **Missing signature elements**: thorn rings (phase 2, 3, death, idle diamond ring), green crack network (phase 3), purple floor-hole entrance with slab crown, cell outlines + swap double-arrows + green lock badge (WingGale), segmented goo glob + goo blob puff + gold dash lines (BroodSac), floor web ring + green spike crown + S-curve tendril (Chrysalis), chevron pillars + spike landing (Updraft), tapered crimson streaks + faceted hex dome + plus sparkles (Devour), 5 ghosts + claw gouges + boulder cone + ant red pads (HiveFrenzy), white flash + shards + coin pile (Death).
3. **Phase 2 / Phase 3 / death ring scale**: ours is `s 4.5..11` arena-scale smoke; the mockup outer rings are 3.4-3.7 boss heights with a thick bright band. Use the mesh at the cap radius (section 1, G2).
4. **Palette**: telegraph rings are cream for Chrysalis and BroodSac in code; mockups use purple (Chrysalis) and gold (BroodSac). Silence ring should be green.
5. **Counts**: 4 gust crescents (we have 3), 5 ghost afterimages (we have 3), 8-12 shards (we have 7-8), enemy cap 6 for per-enemy pads is fine.
6. **Body clips** (`tools/enemies/w1/author_clips_kingant.py`, not Blender-verified): check the following against the stills: WingGale open wings must curve downward at the tips and the upper rim gets the green glow; Updraft needs the **wide upward wing beat** and the initial deep crouch with hands low; Devour needs head thrown back with antennae spread; Chrysalis arms level and wide; HiveFrenzy mid-dive near horizontal, claws forward; Phase 3 one-knee; Death staggers -> kneel -> prone -> dissolve (clip file has Death, Phase2, Phase3, Entrance, Stagger, ChrysalisHold). Pose notes in the table rows above are the target. None of the clips was seen playing.
7. **Boss size**: playtest found bosses rendering ~9 studs, fix in progress. After the fix every boss-attached number in this doc must be re-checked in game, because the mockup boss is ~2.8 cells tall, the game boss 8.7 cells.

## 4. Feel cues (from the mockups)

- Shiver marks on the board corners at phase 2 (and board shake lines); floor cracks run through the board edge at phase 3.
- Hit-stop pose (white flash, spikes) at death P1; dust ring on collapse (P4).
- Impact lines (gold dashes) at egg pop; white-lilac star on hit of the cocoon.
- Squash/stretch: egg pop 0.8 -> 1.25 -> 1.0, cocoon close 0 -> 1.1 -> 1.0 (already in data).
- Debris: boulders (HiveFrenzy), slabs (entrance, phase 2), plates (death) are flat-shaded solid chunks that tumble, not particles.

## 5. Kit effect fit summary (from dumps only, unobserved)

| Kit effect | What the recipe is | Good for | Poor for |
|---|---|---|---|
| Tornado-01 | 5 spiral emitters Rate 100, life 1, speed 17.5 shot down/inward, size 0 -> 14, colour kit grey 737373; 2 ground Impact discs size 4 -> 13 | updraft columns, ground dust ring | faceted crescent gusts, thorn rings |
| Wind-01 / Wind-02 | Wind1 spiral sprite size to 10 studs life 0.4-0.8, Wind2 wisp bursts, Smoke | wing buzz, leaf-like wind specks | crescents with edge lines |
| Big-Crack-01 | Impact1/2 discs Rate 15, Ash1/Fire1 Rate 250 fountains | dust and debris under slams, floor flash | glowing crack networks (decal) |
| Crack-01 | floor crack sprites | floor scars | long branching glow cracks |
| Blood-Punch-01 | Blood1 splat + Blood2 smear solid | goo splat accent | the jagged star splat (decal) |
| Shield-Break-01 | Specs + Shockwave + Specs2 | shard spray, shatter dust | chunky faceted shards (mesh) |
| Tech Sphere | hex bubble mesh, centre glow, rings, gold beams (not ported) | idle aura glow | thin line ring |
| Pull | red ring, streak lines, debris, red light | Devour inhale, red hit | tapered quad streaks |

## 6. To finish the kit study (needs an uncontended Studio)

1. In `A Ton Of VFX.rbxl` start Play once, with no other agent touching Studio (others stop Play and move the camera). Staging recipe that worked: server script clones the Part from `Workspace.SteaveTech MaterialService Texture Pack V1.6.Particle Pack.The Golden Particle Pack.{Big|Anime|Beams}.<name>` (and `Workspace.VFX.Folder.{Tech Sphere|Pull}`) to a far origin, anchors it, sets `Player.ReplicationFocus` to a part there (StreamingEnabled is on, clients will not see far content otherwise), replays `EmitCount` / `EmitDelay` / `EmitDuration` attributes, client sets Scriptable camera; use a lit grey floor with a 6-stud grid and a 52-stud pole for scale; call `screen_capture` with no camera args in Play.
2. Capture 3 frames per effect (0.2 s, 0.6 s, 1.2 s) and save under `Assets/Models/Enemies/_v2/References/W1_RiftDungeon/kit_captures/KingAnt/`.
3. Record the real kit textures (asset ids of each emitter Texture) next to the dumps: they are the only way to see what the original sprites looked like.

## Atlas findings (rendered captures, see `docs/VFX_KIT_ATLAS.md`)

Section 6 is now partly verified by real captures (grouped frames under `kit_atlas/D_*`, `E_*`, `F_*`, `C_*`):
- Wind: Tornado-01 is a tall (~25-30 stud) white spiral-ribbon column with a bright base flash and ground ripple rings; Wind-01 is a soft pale floor ring ~6-8 studs; Wind-02 is a flat grey-white smoke curl. Missing our sprite: a spiral wind ribbon.
- Heal (Chrysalis): HealAoe = mint disc ~16 studs with a thin ring, sparkle motes and rising needle lines; maps to `RingThick`/`SoftGlow`/`Star4`/`ThinStreak`.
- Hex shell: Tech Sphere is only ~10 studs (cyan hex wire + 2 thin orbit rings); scale it up, do not expect a big shell.
- Pull: Pull = white starburst + red lines + red light, not a stack of rings.
- Goo / blood: Blood-01/02 are dark and unreadable on grey; not verified. No kit web/silk effect exists; ForceField-01 (wire sphere of arcs) is the nearest skin.
- Death-effect = ice-blue shard burst, Explosion-01 = hot orange flame cloud: recolour or avoid for brown-green egg hatch.
- Still unverified: Wind packs in `Beams`, Poison/Heal single emitters, Particle Pack `Drain`.
