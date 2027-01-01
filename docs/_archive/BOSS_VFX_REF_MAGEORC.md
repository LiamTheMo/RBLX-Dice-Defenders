# Mage Orc (W1B2) VFX: reference study (mockups vs kit vs current build)

Study only: no src edits. Written 2026-12-16. Mockups: `Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/NN_exec-*.png` (+ `CAL-0.png`). Kit captures: `Assets/Models/Enemies/_v2/References/W1_RiftDungeon/kit_captures/MageOrc/` (7 JPGs, taken in Studio from "A Ton Of VFX.rbxl", Edit mode, scratch only, nothing saved).

## 0. How to read the mockups (scale rules, the root cause of the "looks wrong" findings)

All mockups use the CAL-0 camera: fixed elevated three-quarter view, board = 5x3 cells at the bottom centre, boss stands behind the far edge of the board. Measured on CAL-0 / key frames (1672 px wide): one board cell is about 145 px wide, the Mage Orc is about 390 px tall including its horn, so **the mockup boss is about 2.7 cells tall (about 16 to 17 studs at 6 studs per cell)**. The in-game target is 52 studs (8.7 cells), which is 3x the mockup. So every size below is given two ways:
- **GROUND** = in cells (1 cell = 6 studs), identical in game and mockup, because the board is not scaled.
- **BOSS** = as a multiple of boss height H (mockup H = 2.7 cells; in game H = whatever `Worlds.TargetHeight.Boss` ends up as). Boss-attached effects must scale with H, board-targeted effects must NOT scale with H.
`MageOrcFxData.SHEET = 52/17` handles the boss/board conflict by only scaling boss-attached sizes; the build currently also scales some board effects with `h` (see deviations). A 52-stud boss is wider than the 30-stud-wide board; if the owner keeps 52 the feet ring and cast poses will overlap the board no matter what. **Decision needed from owner: keep 52 studs or go back to about 17 to 20 studs** (mockups were drawn at 17).

Palette, eyeballed from the PNGs (agrees with BOSS_ABILITY_VFX_PROMPTS section 2 table): violet #7E42FF (lines, glow), purple #9B30FF (fills), core #2A0F4A, cyan #3FF0E6 (runes/teeth/arm circuits), chant cyan #27D6FF, hellfire orange #FF6A00, red-orange #FF2A00 / rune ring #FF4A1A, white-hot #FFD23A to #FFF2C0, raider smoke green #4B6B3A (ring edge brighter #5CFF3A), cloak #3A2A45, bone #E8C3A8, wood #4A3426.

Global style of every effect in the mockups (this is the thing the build lacks): **flat-shaded low-poly crystal/shard geometry with hard edges, saturated single hue per ability, a thick bright rim line plus a darker translucent fill, soft outer glow, NO smoke clouds, no soft round blobs.** Floor effects are flat discs/rings with thorn/spike teeth and square-diamond rune glyphs; air effects are faceted shards (diamond shapes), never round particles.

## 1. Mockup index for the Mage Orc (all opened one by one at full size)

| No. | Prompt id | Content |
|---|---|---|
| CAL-0 | calibration | Crimson Knight idle on the empty board; camera/scale reference only |
| 04 | MO-GH-K | Gravity Hymn key frame |
| 34 | MO-GH-S | Gravity Hymn strip (6 panels) |
| 17 | MO-RC-K | Raider Call key frame |
| 46 | MO-RC-S | Raider Call strip (4 panels) |
| 19 | MO-HM-K | Hellfire Meteor key frame |
| 44 | MO-HM-S | Hellfire Meteor strip (6 panels) |
| 48 | MO-HM-O | MeteorCore object sheet (4 panels) |
| 10 | MO-WC-K | War Chant key frame |
| 52 | MO-WC-S | War Chant strip (6 panels) |
| 50 | MO-WC-O | RitualTotem object sheet (boss + board above, 4 object panels below) |
| 21 | MO-HB-K | Hex Barrier key frame |
| 49 | MO-HB-S | Hex Barrier strip (4 panels) |
| 16 | MO-PH2 | Phase 2 transition |
| 11 | MO-PH3 | Phase 3 transition |
| 20 | MO-DEATH | Death strip (6 panels) |
| 23 | MO-IDLE | Idle with aura |
| 26 | MO-SPAWN | Entrance strip (6 panels) |
| 47 | SH-2 | shared "marked cell" sheet (orange+violet ring, crater): used for meteor markers/craters |

**Not found:** MO-GH-O (GravityRune object sheet). Every 2172x724 four-panel sheet in the folder was opened (24, 27, 30, 39, 41, 43, 45, 46, 47, 48(2216), 49, 51, 55, 57, 58); none is the rune. Not opened (judged Crimson Knight / King Ant by filename size and by the ability counts, not verified): 32, 33, 35, 36, 37, 38, 40, 42, 53, 54, 56. The GravityRune look is therefore derived from the large front-left rune in 04 and the cell sigils in 34 (panels 1 to 3, 6).
Opened but not Mage Orc: 01, 02, 03, 05 to 09, 12 to 15, 18, 22, 24, 25, 27 to 31, 39, 41, 43, 45, 51, 55, 57, 58 (King Ant, Crimson Knight, SH-1/3/4 sheets).

## 2. Per-image specs

### 04 Gravity Hymn key frame (after the cast lands)
- Camera CAL-0. Boss at the far end, squared up to camera, **chant pose: head slightly bowed, both arms spread wide at hip/chest height, palms up and open, fingers slightly curled**, bracer circuits glow violet (#9B30FF) instead of cyan.
- Boss floor ring: flat violet elliptical rim ring, about 1.4 x H wide (about 3.8 cells), thin (about 0.05 x H), glowing #7E42FF, with 4 to 6 long thorn/spike points at N/E/S/W and diagonals (the south spike points at camera, about 0.25 x H long), dark fill inside. Second thinner orbit ring higher at shoulder height (tilted, 1.7 x H wide) with 3 long violet diamond shards on it; a 3rd faint arc ring.
- Floating around the boss: 7 to 8 violet faceted pebbles (icosahedron-like, #7E42FF to #4B2A9A, solid not glowing, 0.05 to 0.1 x H each) and 4 tall diamond shards (violet, glowing, 0.1 x H) orbiting slowly; the pebbles hang, they do not fall.
- Four target cells (corners of a 2x2-ish set: back-left, back-right, front-left (big), front-right): each is a **hole**: dark void disc with a thick violet thorned rim (outer thorn ring + inner solid ring), about 0.9 cell wide for the 3 small ones and about 1.9 cells wide with a double rim for the front-left one (the GravityRune). Inside: pure dark #1A0F2A. 5 to 7 tall thin violet spikes/light needles rising 1.3 to 2 cells high out of each hole, translucent, and 3 to 4 stone chips + a few floating pebbles. Hairline cracks radiating from each hole across the tile edge (dark, with faint violet edge). Dice are NOT drawn here; the die sits visually inside/under the hole.
- Game feel: cracks + chips on the cells, spikes rising, no screen tint in the image.
- Beat: just after impact (aftermath hold).

### 34 Gravity Hymn strip
1. Telegraph: boss neutral idle, **four 2x2 cells outlined with violet square sigils** (square brackets + small diamond in centre, about 0.8 cell), one with a short arc swoosh as if drawing clockwise.
2. Windup: boss arms out palms up, floor ring violet (about 1.3 x H, with 4 diamond studs), small violet cubes/pebbles **travelling from the boss in arcs (dotted curves) toward the four cells**; cells' sigils brighter, double squares.
3. Hold: boss at peak, mouth glowing cyan teeth, a ring of **8 tall violet diamond shards standing in a circle around the boss at shoulder level (about 1.3 x H wide)**, 4 sigil squares fully lit (concentric squares).
4. Strike: boss claps fists together at chest, 4 spiky violet shards fan out from hands; on the cells **four glowing violet gravity wells, each with a violet column of light 1 to 1.5 cells tall rising out of a thorn-ring hole**.
5. Aftermath: columns gone, holes with thorn rims and smaller sparks, one cell with a diamond rune square still; boss relaxed.
6. Break: on the rune cell a **large thorn ring bursting outward** with ~12 diamond shards flying up and out, ring thin and bright, pebbles flung.
- Feel cues: pebbles pulled toward the boss/cells, sigil draw-in, none of the strip shows screen shake; the prompt file adds shake 0.35 at the clap.

### 17 Raider Call key frame
- Boss at the far end, **crouched forward, right fist slammed on the floor**, fist/bracer glows cyan-green. Hood forward, eyes red.
- A **green (#4B6B3A faceted smoke bulbs, flat-shaded balls of 0.15 to 0.35 x H, 6 to 8 of them in two clusters) cloud** around the fist and the two raiders; low, hugging the floor, about 1.4 x H wide, 0.4 x H high.
- Flat bright-green ring on the floor (#3CFF3A rim, thin, glowing), elliptical, about 1.6 x H wide, around the whole smoke patch; two sharp green spikes (blade shapes) at the left/right extremes; green hairline cracks radiating from the fist; 6 to 8 grey stone chips lying/flying (tile flakes).
- Two raiders (Grunt with axe, Runner with spear) each about 0.35 x H tall (about 1 cell) stepping out of the smoke toward camera; not engulfed in glow.
- Beat: raiders emerging (end of cast).

### 46 Raider Call strip (4 panels)
1. Two **small bright-green rings** (about 0.5 x H) with a tiny green cube floating in each on the floor in front of the boss; boss pointing with right fist.
2. Rings grow, each gets 2 stacked thin spiral rings (like a spring) with a green cube core; boss right fist raised overhead (cyan band glowing).
3. Fist slammed: huge **thorn-edged green disc** (about 1.8 x H wide, a flat flat-shaded star-polygon rim, solid green #7FD63A, inner darker) bursting under the boss with ~12 large pointed green spikes fanning outward at low angle and cubic debris.
4. Ring faded to a dim dark-green outline; two raiders standing in dim rings at the left and right of the boss; leftover green cubes floating.
- Timing from prompt: tele 0.4 s, windup, stomp at impact, 0.5 s fade.

### 19 Hellfire Meteor key frame
- Top 15% of the frame is a **dark crimson low-poly sky band (#5A0A1E to #8B1230) with mountain-ridge silhouette**; the rest is normal dungeon floor. The floor is NOT tinted red.
- Boss: **both fists raised overhead, mouth open glowing orange, bracer runes orange (#FF8A00)**, small orange diamond embers rising from the fists.
- MeteorCore: faceted (about 20 flat facets) orange fireball, centre white-hot #FFF2C0, rim red-orange, about 0.6 x H diameter (about 1.6 cells) with a **streaking comet tail of 4 to 6 flat flame blades** (orange to red, hard-edged shards) pointing up-left away from the direction of travel (it falls toward lower right). Floats directly over the boss's raised fists, partly overlapping the sky band, with orange cube/diamond sparks.
- 4 small meteors (about 0.7 cell each, same faceted style, flame-blade tails) hanging 1.2 to 2 cells above 4 cells, tails up-right; under each, a **marker ring** on the cell: outer ring #FF4A1A (thick, with 4 diamond studs at N/E/S/W), inner violet ring #7E42FF, centre filling orange glow; ring about 1.1 cell wide. Soft growing shadow disc inside each ring.
- Beat: just before impact.

### 44 Hellfire Meteor strip (6 panels, top band of each panel = crimson sky only in panels 1 to 5)
1. Telegraph: 4 marker rings on cells (orange outer, violet inner, centre diamond), boss stands, fists low.
2. Windup: boss fists up, orange ring on the floor at its feet with violet crescent blades flanking it left/right (about 1.2 x H), orange diamond embers rising.
3. Strike: boss thrusts fists forward; a **faceted orange core with a double violet-crescent frame hangs above its head** (like a sun), about 0.45 x H.
4. Fall: 4 faceted meteors with long flame-blade tails fall, **violet spike accents mixed into the tails**, markers dark/empty (shadow growing).
5. Impact: on each cell a **star-shaped orange/white starburst flash of ~10 spikes (0.9 cell tall), thin orange ring + violet ring shock expanding**, 4 to 6 purple rock cubes flung, tile pieces popping.
6. Aftermath: 4 craters = dark pits with thick glowing orange crack rim ("lava cracks") and pale-violet smoke wisps (2 thin wavy columns, 2 cells tall, translucent) rising; sky back to normal.
- Feel: shake on impact, brief flash.

### 48 MeteorCore object sheet (4 panels, crimson sky strip at top of each, no boss)
1. Small far core (0.3 cell) with long 5-blade comet tail pointing up-right.
2. Close: core about 1.5 to 1.8 cells, **faceted ball (about 30 facets) with orange-to-white-hot centre and no smooth shading**, dark oval shadow on the floor under it, tail blades 2 cells long.
3. Hit: bright white zigzag crack across the ball, 6 orange diamond shards bursting outward, thin orange ring on the floor with 8 spikes.
4. Burst: a thin orange spiked ring on the floor, a ring of ~10 orange crystal shards (0.2 to 0.4 cell) in the air, motes rising, no ball.

### 47 SH-2 marked cell (shared sheet, matches the meteor marker)
Cell with white die; panel 1 thin orange ring (4 diamond studs) + thin violet ring, panel 2 thick rings pulsing larger (ring 1.2 cells), panel 3 **impact: orange/violet spike crown (about 1.2 cells tall) + dark crater with orange crack web**, panel 4 crater faded to translucent violet pit with dim cracks, 3 red diamonds rising. Use for per-cell meteor marker + crater, and for any per-die mark.

### 10 War Chant key frame
- Boss at far end: **arms raised and bent like a conductor/cheer, fists clenched, bracer circuits bright cyan #27D6FF**, cyan teeth.
- A **cyan beam/lightning tether** (zigzag, 0.04 x H thick, #27D6FF with white core, 3 to 4 kinks) from the boss chest glyph to the top of the totem.
- Totem (about 0.5 x H tall = 1.4 cells in image, prompt says 2 cells = 12 studs): dark brown carved wood post, horned bone skull on top with cyan eye glow, cyan diamond rune on the post, cyan floor rune ring around its base (a thin double ring with Greek-key glyph band, about 1.4 cells wide), 4 cyan diamond glyphs orbiting at head height, 6 to 8 brown dirt chunks/pebbles around the base.
- 5 lane enemies in a row at the front of the board, each in a **translucent cyan faceted hex-shell (about 1.3x enemy height, pointed top, edges brighter)**, 3 short cyan speed blades trailing behind each.
- Beat: sustained (totem up).

### 52 War Chant strip (6 panels)
1. Telegraph: boss squatting, hands down; thin cyan circle (about 1.3 x H) with 3 diamond studs on the floor (outline only, darkish fill).
2. Windup: boss rising, arms out; ring brighter + inner ring, **8 to 10 tall cyan crystal spikes standing in a circle at ring edge**.
3. Strike: boss's left fist slams the floor, totem erupting at the ring centre in a burst of **cyan crystal spikes (radiating 360 degrees, 0.5 x H tall)**, brown rock chunks flying.
4. Totem lit: glyphs lit bottom to top, **5 cyan tether lines curving from the totem base to the 5 enemies**, enemies wear cyan shells.
5. Sustained: 3 stacked cyan rings orbiting the totem, 4 diamond glyphs, 6 short blades radiating; tethers gone.
6. Break: totem shattering into cyan shards + brown chunks, enemies shell-less (red idle), boss arms up staggering.

### 50 RitualTotem object sheet (top: boss at far end with board in front, totem not placed; bottom 4 panels)
1. Erupt: totem emerging from a ring of tan dirt spikes with 4 dirt chunks flying; runes dark.
2. Lit: cyan glow on skull eyes and the rune post, **two thin cyan rings orbiting at skull and chest level, 4 cyan diamonds floating, floor ring cyan**.
3. Hit: white starburst flash on the right side of the post, one diamond dark, wood chips.
4. Break: skull + horns + 4 dark-wood blocks bursting; cyan and violet crescent arcs, cyan shards, dirt ring.
- Totem proportion: post about 0.8 x skull width, skull+horns about 40% of total height.

### 21 Hex Barrier key frame
- Boss at far end, **arms thrown outward, palms up/open, relaxed shoulders**, bracers cyan.
- **Translucent violet hemispherical dome** (#9B30FF at about 35 to 45% opacity, brighter #C060FF rim glow; edge lines brighter), width about 1.9 x H (about 5 cells), height about 1.2 x H, surface made of **hexagon/pentagon tiles drawn as raised lines (honeycomb) with a concentric-ring ripple mark in the upper right**; floor rune ring (violet, thick, with diamond-in-square glyphs about 0.1 x H) around the dome's base, ellipse.
- Boss visible clearly through the dome (not saturated; the boss keeps its colours). 3 lane knights (the Crimson Knights in other mockups) each in their own small violet shell about 1.1 x their height.
- Beat: freshly raised.

### 49 Hex Barrier strip (4 panels)
1. Boss crosses arms; **thick violet floor ring** (#9B30FF, about 0.9 x H wide) with 3 big diamond studs.
2. Arms thrown out; a **low faceted violet dome shell growing (about 0.6 x final size) with cone-ish spiky base**, floor ring flows into it.
3. Full dome, faceted (large triangles 0.15 x H, not hexes in this panel), rim ring extra ripple ring outside the base, thin ring arcs.
4. Shatter: dome gone, 10 to 12 large violet triangular shards (0.1 to 0.3 x H) bursting outward and up, thin ring arcs and floor ring remain faded.

### 16 Phase 2 transition
- Boss: **right fist punched into the floor, left side up, head thrown up/back, mouth open roar, eyes blazing, hood sliding**.
- Whole scene tinted **violet wash (#3A1F6A overlay over floor, board included, about 35%)**.
- Impact point under the fist: starburst of spiky violet light + 15 flying faceted stone chunks (0.1 x H, dark violet) and violet crystal spikes (3 to 4, 0.35 x H tall).
- **Huge flat roar rings**: two concentric elliptical violet thorn rings (outer about 3.4 x H wide, inner about 2.4 x H) each with 6 to 8 long curved blade points, **ring of 8 to 10 floor glyph squares (square spiral runes) lit along the inner ring**, a few orange diamond embers. The rings extend past the board and under it but stay thin lines (0.03 x H).
- Boss glyph/bracers violet.

### 11 Phase 3 transition
- Boss: **arms spread wide, hood blown back/hood up, mouth glowing, rising to full height**, bracers and all runes blazing **violet + orange (#FF6A00)**.
- Scene tint: deep purple-red (floor purple #3A1450 with a crack network).
- **Two roar rings: inner violet ring (about 1.9 x H wide, with 2 big arrow blades) and outer orange ring (about 3.3 x H wide) with 4 long curved orange blades** at left/right extremes. Floor between them: 6 to 8 glyph squares (violet/orange Greek-key glyphs, 0.08 x H) and a big central diamond-in-diamond rune at the front of the boss.
- **Orange lava crack network** across the floor (thin jagged lines 0.01 x H, glowing, branching), reaching to the image edges (about 3 cells beyond the board), including across the board tiles (faint).
- 15 to 20 violet and orange diamond shards drifting up; none bigger than 0.12 x H.
- No starburst filling the screen: the energy is in the rings and cracks, the centre is calm.

### 20 Death strip (6 panels)
1. Final hit: boss in a hit-stop pose, whole body outlined **bright violet glow with 5 sharp violet crystal shards (0.3 x H) bursting out**, violet floor ring.
2. Runes on bracers/sash flicker, cyan light leaking, small cyan diamonds, body normal colours.
3. Boss drops to its knees, skull pauldron cracking (cracks, pieces flaking), hood sagging, cyan sparks.
4. Collapsed face-down, a violet **shock ring (thin thorn ring about 2.3 x H)** and 4 flat violet rocks, bone debris.
5. Body breaking apart into violet diamonds, cyan cubes (teal cubes 0.03 x H), bone shards, one violet **swoosh ribbon curling up (about 0.8 x H tall)**; cloak collapsed in a pile.
6. Empty lane: a faint scorched rune ring (diamond in ring), 3 to 4 violet diamond motes rising.

### 23 Idle
Boss heavy, relaxed, hem swaying. **A single thin violet ring at the feet (about 1.0 x H wide, 0.02 x H line, three diamond studs at the front/sides, faint dark violet fill) and 7 tiny floating diamonds (violet #7E42FF x4, cyan #3FF0E6 x3, 0.02 to 0.05 x H) around the shoulders/head.** Nothing else.

### 26 Entrance strip (6 panels)
1. Rune circle on the floor, dark, **lines drawing in**: outer ring + 2 inner rings + a diamond-in-square centre, 4 diamond studs; thin violet glow only (about 1.0 x H).
2. **Violet column of light rising out of the circle (translucent, hard-edged vertical panels, 1.2 x H tall, about 0.6 x H wide) with a spiral ribbon**, 6 violet rock cubes ejected, floor cracks glowing violet.
3. Boss rises through the column, arms out, cloak billowing, column still around it.
4. Lands in a squat: violet pebbles/boulders (0.1 to 0.15 x H) erupting out and violet dust, ring about 1.3 x H with ~16 short spikes.
5. Fists clapped together on chest, cyan diamond shards (3 each side) fly from fists, two **violet roar-blade arcs (each 0.5 x H)** sweeping outward at the floor, ring below.
6. Idle with 5 violet motes and a faint ring.

## 3. Kit effects: what they actually look like (captured playing, Edit mode, textures load)

Textures DO render in Studio for this account (the earlier "nothing renders" caveat in `docs/BOSS_VFX_MAGEORC.md` is for our own game; in the kit place the third-party textures show). All 7 captures in `kit_captures/MageOrc/`. Captures are in a dark void with the grid; flat floor effects read well, loops were running in Edit mode (EmitCount bursts need `:Emit()`; my attempt to burst Spawn/SpawnVFX/Death/DarkHole/TechSphere/MeteorExp/ForceField effects produced frames where they were hidden or empty, so those are described from the dumps only, see "Not seen").

| Kit effect (dump) | File | How it really looks | Real size | Reads as |
|---|---|---|---|---|
| `Workspace.TargetCircle` (`MageOrc_TargetCircle`) | `TargetCircle_runering.jpg` | Flat glowing rune ring: thin double rim with compass-star points at N/E/S/W (a diamond spike pointing at camera), dished inner disc with four cross-shaped cut-outs and a swirling nebula fill, additive blue glow, a few rising sparks. | about 14 studs (ring) | Great for a **floor sigil / rune on a die cell and the boss feet ring**. Closest kit thing to the mockup's diamond-studded rune rings. |
| `Workspace.Circle` (`MageOrc_Circle`) | `Circle_ripple_disc_star.jpg` | Translucent cylindrical disc with concentric ripple rings inside, a vertical light needle, a hovering star-in-disc with an upward fountain of blue streaks. | disc about 24 studs, star about 8 studs high | Better as **boss entrance/summon circle**, not a cell marker. |
| `Workspace.Gravity` (`MageOrc_Gravity`) | `Gravity_violet_burst.jpg` | In the kit it is already violet: a **radial starburst of thin white-violet streaks erupting up from a thin floor ring**, spark flecks, thin needles shooting up (the "columns") and a grey-violet smoke cloud above. Reads as an eruption/explosion, not as a well or a downward pull. | ring about 14 studs, plume about 14 studs high | Use ONLY the thin needle columns + floor ring for the 4 well spikes (cap at 0.9 cell wide); do **not** replay the smoke plume or the starburst (that is what spilled over the board). |
| `VFX.Folder.Meteor Spawn` | `MeteorSpawn_rings_and_Meteor_far.jpg` | **Three flat translucent violet rings stacked at different heights and radii (largest about 16 studs), with soft white smoke on the floor and a darker nebula fill**. Very soft, no thorns. | 16 studs | The stacked ring look is OK for marker rings, but needs: orange outer ring, 4 diamond studs, flat floor-hugging (all rings at the same Y), 1.1 cell wide each. |
| `VFX.Folder.Meteor` | `Meteor_sphere_close.jpg` | 10-stud **round sphere with a mottled lava/fire texture and orange glow rim, plus a huge billowing flame column (about 25 studs tall) and four-point white star glints** and a thin white vertical beam. | sphere 10 studs, flames 25 studs | This is the "smooth 15-stud orange ball bigger than the boss" you saw. Must be replaced by a **faceted icosphere mesh** with a flat-shaded orange/yellow vertex colour ramp and **flame-blade tail meshes**, size 1.5 cells (9 studs) at core, 0.7 cell (4 studs) for the cell meteors. Keep only the glow rim and the 4-point star glints of the kit. |
| `VFX.VFX.Summoning Free VFX` | `SummoningFree_thorn_disc.jpg` | **Flat thorn-bladed disc (about 36 radial flat blades) with an inner dished ring and a dark eye**, pale blue, a few floating specs. This is the best match in the kit for the mockup's thorned rings (17/46 green ring, 04 violet rim, 16/11 roar rings). | 13 studs | **Reuse as the universal "thorn ring" mesh/texture** (recolour per ability: green for raiders, violet for hymn/phase, orange for phase 3). |
| `VFX.vfx.SasukeCurseAura` | `SasukeCurseAura_swirl.jpg` | On the R6 dummy: 3 thin violet spiral rings around the body, a spiky radial burst at the feet, vertical needles, rock chips. | about 5 studs for a 5 stud dummy (about 1 x body height) | Fine for idle/aura as a **ring + chips at the feet, small**. Do not scale it above 1 x H. |
| `Shield-01` / `Shield-Break-01` / `ForceField-01` (golden pack) | (frame in dump captures, not saved: it showed a pale bubble with shield icon and a very bright violet/pink magma-like ball with white core) | Round glossy bubble with a shield glyph (Shield-01); Shield-Break is a bright magenta flipbook ball with a white centre and flecks; neither has hexagon facets. | about 13 | Cannot produce the mockup's faceted hex dome; keep for the **hit ripple only (small)**; the dome needs a mesh. |

### Not seen (no usable frame): TechSphere, MeteorExp, Death effect, Spawn, SpawnVFX, Dark Hole, ForceField01 (alone)
Frames came out empty or occluded (another session/agent was also toggling Play and moving the camera in this same Studio instance, which also made several captures fall in the void; Play was stopped each time and the scratch clones I made in Edit were destroyed, the place was never saved). For these use the property dumps in `src/client/Controllers/Effects/Boss/KitDump/MageOrc_*.luau` and verify in Studio with the manual steps below. **Anything involving these is UNVERIFIED visually.**

## 4. Per-ability replay plan (reference to kit to adaptations to numbers)

Convention: GROUND sizes in cells (c, 1c = 6 studs); BOSS sizes as multiples of H (boss height, use real model height). Colours hex. Durations are from `BossAbilityLib` where known (HymnCast 1.2 / clip 2.0, Raider 1.0/1.8, Meteor 1.5/2.3, Chant 1.5/2.3, Barrier 1.0/1.8).

### 4.1 GravityHymn (images 04, 34)
- Body clip (`tools/enemies/w1/author_clips_mageorc.py` `GravityHymn`): needs arms wide + palms up (windup 0 to 0.8 s), peak with head bowed/mouth glow 0.8 to 1.1 s, **fist clap at impact 1.2 s**, then arms relax. Check the existing clip actually has the clap; mockup panel 4.
- Telegraph (0 to 0.5 s): on each of the 4 target cells draw a **violet square sigil**: kit TargetCircle ring mesh/sprite at 0.85c wide, #7E42FF, thin rim; tick marks and centre diamond. A short swoosh (0.3 s) goes around each clockwise.
- Windup (0.4 to 1.2 s): boss floor ring = kit **Summoning Free thorn disc** recoloured #7E42FF at **1.4 x H wide, flat**, plus a thin tilted orbit ring at shoulder level (1.7 x H) holding **8 violet diamond shards**; 8 violet icosahedron pebbles (0.06 x H) lift off the floor and **arc toward the cells (dotted-curve paths)**. Cap emitters; no smoke.
- Cast (1.2 s): fist clap flash at chest (white-violet starburst 0.3 x H, 0.15 s), shake 0.35, 4 well wells slam: per cell a flat dark disc (#1A0F2A, 0.9c, mesh, 0.15 s scale-in with back-out), thorn rim from the kit thorn disc at 1.0c in #7E42FF, **5 to 7 thin violet needles 0.1c wide, 1.3 to 2c tall, rising for 0.4 s then holding at 60% opacity** (kit Gravity needle emitter only), 3 stone chips, hairline cracks decals (flat dark lines with violet edge, 0.9c).
- Hold on the slowed dice: keep per-die a dark hole disc + thin thorn rim at 0.8c, die sunk 0.1 stud; **no particles** beyond 2 slow pebbles drifting inward. The first slowed die's cell gets the **GravityRune** (below).
- GravityRune object (1.9c wide, double thorn ring, 8 tick dashes + hexagram/diamond sigil, rotating 1 rev per 6 s; inner ring counter-rotates): kit TargetCircle + thorn disc mesh, #7E42FF / #9B30FF fill, dark core #2A0F4A. Hit: white flash (0.08 s), crack decal across, 4 shards. Break (3 hits or expiry): **thin ring bursting out to 3c over 0.35 s, ~12 diamond shards (0.3c) up/out, dice-hole discs shatter into shards upward**, camera trauma 0.4 and hit-stop 4 frames.
- Current vs required: see deviations D1, D2.

### 4.2 RaiderCall (17, 46)
- Clip: crouch, **fist overhead 0.6 s then slam at 1.0 s impact** (panels 1 to 3 of 46); boss's cast hand bracer cyan.
- Telegraph (0 to 0.4 s): **two small thin green rings (0.8c) on the lane in front of the boss**, each with a small green cube floating in them (kit Summoning Free thorn disc scaled to 0.8c is too big/thorny at this stage: use a plain thin ring until the slam).
- Cast (1.0 s): thorn disc **1.8 x H... capped to max 6c wide** (the mockup disc is 1.6 to 1.8 x H, 4.5 cells; with H=52 that is 14 cells, too big: use cells, **5c wide**), solid green fill #7FD63A rim #3CFF3A, 12 to 14 spikes (kit thorn disc, recoloured), 6 to 8 flat-shaded **green smoke bulbs (icosahedron meshes, #4B6B3A, 0.8 to 1.4c, 0.5 s grow, fade 0.8 s) low around the two spawn points**, 6 stone chips, dust ring (Feel), shake 0.25, hit-stop 3 frames.
- Aftermath (1.0 to 1.8 s): ring fades to dim green outline (#2E4A24) over 0.5 s; raiders step out toward camera; bulbs drift 0.3c and fade.
- Colour: green only (the old build mixed in cyan motes via RaiderMotes; mockup has none).

### 4.3 HellfireMeteor (19, 44, 48, 47)
- Clip: fists low (telegraph) to **both fists overhead 0.6 to 1.0 s, thrust forward at 1.5 s impact** (panel 3), mouth glow orange (emission toggle on the mask/teeth).
- Sky: **crimson band at the top 15% of the screen** (a ScreenGui gradient #5A0A1E to #8B1230 with low-poly ridge silhouette at 40% opacity, fade in 0.5 s, fade out 0.8 s after the last impact). Use `Feel` vignette only as a complement; **do not tint the floor** (current report says the sky/vignette is okay but the screen was washed).
- Markers (2.5 s countdown, per cell): ring #FF4A1A outer 1.1c wide (thick 0.08c, 4 diamond studs) + inner violet ring #7E42FF 0.8c, centre fill orange glow growing (alpha 0.15 to 0.6) with the countdown, **flat on the cell** (kit Meteor Spawn rings stacked but all at floor Y, soft smoke removed; pulse rate 1 Hz to 3 Hz).
- Falling meteors: 4 small cell meteors + 1 MeteorCore. Mesh = faceted icosphere (~20 facets, flat shading; vertex colours white-hot #FFF2C0 centre to #FF6A00 to #FF2A00 rim), **cell meteors 0.7c (4 studs), core 1.5c (9 studs)** (the kit meteor is a 10 stud sphere; the core must be a faceted ball NOT bigger than 1.5c), tail = 4 to 6 flat flame-blade meshes (orange/red, 3 to 4 x ball diameter long, tapered) pointing back along the fall vector, drop duration 0.7 s for cell meteors (stagger 0.25 s), core falls over 2.5 s from 8c up; shadow disc growing on the floor.
- Impact: white-orange **star flash (10 spikes, 1c tall, 0.12 s)**, thin orange ring + violet ring expanding to 1.8c over 0.3 s, 4 to 6 purple rock cubes flung (0.2c), pips pop; leave a crater decal (dark disc 1c with orange crack web, glow fades 2 to 3 s) and 2 thin violet-grey smoke wisps (translucent flat ribbons 2c tall, 3 s). Shake 0.5 total, flash 0.35 alpha 70 ms. Total camera trauma cap 0.9.
- MeteorCore break (5 hits): crack zigzag flash, 8 to 10 orange diamond shards in ring, thin orange spiked ring; markers puff out.

### 4.4 WarChant + RitualTotem (10, 52, 50)
- Clip: squat (telegraph) to arms out, **fist slam at 1.5 s impact** (panel 3: left fist), then **arms raised like conducting while the totem stands (ChantHold loop)**, break: stagger back, hands up.
- Telegraph: cyan circle 1.3 x H... in cells: **4c wide** thin ring with 3 diamond studs, dark fill, 0.4 s; windup: second ring + 8 cyan crystal spikes standing (0.4c to 1.2c tall) in a circle.
- Cast: totem erupts from centre: tan dirt spikes ring (flat-shaded cones), 6 brown chunks, cyan crystal burst (kit Summoning Free thorn disc in #27D6FF, 3c). Totem = custom mesh (not primitives): square-section carved post 2c tall, horned skull, cyan glyph strips lit bottom to top over 0.5 s (existing `GlyphLit`).
- Sustained: tether = cyan zigzag beam (0.15 stud wide, 3 kinks, flicker 8 Hz) boss chest to skull; **two thin rings orbiting the totem, 4 diamond glyphs**; lane enemies get a **translucent faceted cyan hex shell (1.3x enemy, alpha 0.5, edge lines brighter) + 3 short speed blades trailing** (current kit force-field bubble is a round glossy bubble: mismatch).
- Break: skull + horns + 4 wood blocks burst, cyan and violet crescent arcs, shards; shells vanish; hit-stop 6 frames.

### 4.5 HexBarrier (21, 49)
- Clip: arms crossed (telegraph, 0.3 s) to **arms thrown out at 1.0 s**; hold arms out (BarrierHold).
- Telegraph: thick violet floor ring (#9B30FF, about 0.9 x H wide) with 3 diamond studs.
- Dome: faceted mesh hemisphere (icosphere top half, **flat shaded, 5 to 8 subdivision hex-pentagon tiles visible across the surface**, not a smooth sphere), **diameter 1.9 x H (clamped so it does not exceed the lane width ~ 6c), height 1.2 x H**, material ForceField/Glass-ish: colour #9B30FF at **alpha 0.65 to 0.7 (i.e. 30 to 35% opacity)**, edge lines + base ring #C060FF at alpha 0.3, plus a ring of 6 diamond-in-square glyphs on the floor outside the base. Grow 0.2 to 1.0 over 0.3 s with back-out. **The current dome saturated magenta; the mockup keeps the boss clearly visible, so transparency 0.65+ and no additive inner glow.**
- Hit ripple: concentric-ring decal on the hit facet, 0.4 s. Shatter: 10 to 12 triangular violet shards (0.1 to 0.3 x H) burst out and up with gravity, floor ring fades 0.6 s.
- Enemy shells: small faceted violet shells 1.1x enemy height at alpha 0.6.

### 4.6 Boss moments
- **Entrance (26)**: floor rune circle draws in (1.0 x H, 0.8 s), then violet light column (hard-edged vertical panels, 1.2 x H tall, 0.6 x H wide, with a spiral ribbon) with 6 rock cubes, boss rises, lands with ring (1.3 x H) and chips, fists clap with 2 violet blade arcs; settle. Feel: Roar preset on the clap.
- **Idle (23)**: ONE thin violet ring (1.0 x H wide) at the feet + 7 tiny diamonds (violet x4, cyan x3). Remove anything heavier (the kit Sasuke aura at 5+ emitters is too much).
- **Phase 2 (16)**: violet screen wash (35% for 1.2 s) + two thorn roar rings (inner 2.4 x H, outer 3.4 x H, but clamp to 8c outer) racing out over 0.6 s, 8 to 10 floor glyph squares lighting outward, impact starburst under the fist (0.4 x H), 15 stone chunks, 3 to 4 crystal spikes. Boss clip: right fist punches floor, head back.
- **Phase 3 (11)**: **no centre starburst**. Two roar rings, violet inner (1.9 x H, clamp 5c) and orange outer (3.3 x H, clamp 9c) with blade arcs, glyph squares, **orange lava-crack network (thin jagged decals) across floor for 3 s**, 15 to 20 violet/orange diamond shards drifting up; scene tint deep purple-red 30%; boss arms wide, hood back.
- **Death (20)**: panel 1 violet outline + 5 crystal shards, cyan leak 0.4 s, knees 0.4 s, collapse + violet ring (2.3 x H, clamp 7c) 0.3 s, break into violet diamonds + cyan cubes + bone shards + one swoosh ribbon over 1 s, scorched ring decal 3 s, motes. Replace kit Dark Hole (not in the mockup).

## 5. Where the current implementation deviates (highest impact first)

Based on reading `MageOrcFx.luau`, `MageOrcFxData.luau`, `docs/BOSS_VFX_MAGEORC.md` and the clips; the build was never seen in Studio and replays kit particle emitters with `k = size / ref` scaling.

1. **Sizing basis is wrong (hits every ability).** Effects use `size = h * f` with `h` clamped 20..120 from the model; the mockup ratios (boss 2.7 cells) mean ground effects should be in cells. At H=52, `HymnCharge/HymnClap` = 0.74 x 52 = 38 studs (6.4c, wider than the 5c board) and `EntranceRing` 0.9 x H = 47 studs; `BarrierCircle/DomeBody` radius-based; RaiderGather h*0.16 = 8 studs OK. Required: ground = cells, boss ring = 1.0 to 1.4 x H clamped to 6c.
2. **Gravity wells replay the kit Gravity (starburst + smoke plume) at 1.4 cells and `HymnWellBurst` at 1.2c, on 4 cells at once**: the plume is 14 studs tall in the kit at ref 28, k = 8.4/28 gives about 4 studs, but the smoke emitter(s) in the dump keep 2 s lifetimes and big sizes, and the starburst reads as an explosion that fills neighbouring cells. Mockup = dark hole + thorn ring + thin needles. The kit captures confirm that Gravity is an eruption: only the needles + floor ring are reusable (see 4.1).
3. **MeteorCore/falling meteor use the kit sphere body (10 stud round lava ball, `Fx_Orb` ball part sized `node.Size * k`)** with k = D/10 where D = 1.5c = 9 studs, but the kit's fire column emitter (25 studs tall, MeteorFire anchored) and the part sizes scale up: result "smooth 15 stud orange ball bigger than the boss". Mockup = faceted ball with comet blades. Needs a faceted mesh (no mesh exists; `Data.Meshes` is only `Fx_Orb`, `Fx_Ring`).
4. **HexBarrier dome saturated magenta**: `DomeBody` = TechSphere bubble + `Force Field` parts recoloured `partColor = P.Purple`, `lights = true`, plus `DomeLoop`/`DomeShield` additive emitters. Mockup dome is a faceted, low-opacity hex-patterned mesh, boss visible. Needs a hex-faceted hemisphere mesh at alpha 0.65 and no extra additive emitters/lights.
5. **Phase 3 starburst fills the screen**: `PhaseFlare` (kit SpawnVFX at k = h*0.6/15 = 2 x kit size) + `PhaseRing` (TargetCircle at 0.74 x H). Mockup = two thin roar rings + lava cracks + shards, centre calm.
6. **No thorn-ring/shard visual language**: all replays are soft additive sprite emitters (rings mapped from "FxTex_ring" look-alikes, smoke, sparks). The mockups never use smoke clouds/soft blobs; they use flat-shaded meshes (thorn discs, diamond shards, icospheres, crystal spikes). The kit's Summoning Free thorn disc and TargetCircle are the correct source sprites; the build did not use Summoning Free for the hymn/phase rings.
7. **War Chant ward shells use kit Force Field + Tech Sphere round bubbles**, mockup is a faceted cyan shell with speed blades.
8. **RaiderCall adds cyan `RaiderMotes`**; mockup has none, green only; ring is a thorn disc (4c to 5c), not 2 small gathers only.
9. **Idle aura (SasukeCurseAura, 5 emitters, Full tier)** vs mockup's single thin ring + 7 diamonds.
10. **Totem is cylinder + ball + blocks primitives** (a pole, skull ball, two block horns); mockup is a carved post with a horned skull; needs a modelled mesh (Blender) and a faceted glyph set.
11. **Entrance/Death use kit Spawn/SpawnVFX/Death effect/Dark Hole** (unseen), mockup entrance is rune circle + violet column + rock cubes, death has no black hole.
12. **Body clips vs mockup poses**: confirm in `author_clips_mageorc.py` that GravityHymn has the palms-up wide arms then fist clap, RaiderCall right-fist slam, HellfireMeteor fists overhead then forward thrust, WarChant left-fist slam then conducting hold, HexBarrier crossed then thrown out, Phase2 right-fist floor punch, Phase3 arms wide rise. (I read only the clip names and markers; I did not diff pose keys against the images.)
13. **Screen-space**: crimson sky band for HellfireMeteor is not an effect in the build (only vignette/flash); add it. Phase tints should be 30 to 35% and brief.

## 6. Build order I recommend (highest impact first)
1. Fix the sizing convention (cells for ground, H for boss, hard clamps) before touching art.
2. Build the shared mesh/sprite kit: thorn ring (from kit Summoning Free), diamond shard, faceted icosphere (+ flame-blade tails), crystal spike, hex dome hemisphere, hole disc, glyph square, crack decal. Recolour per ability.
3. Re-do HellfireMeteor (faceted meteors + marker rings + crater), GravityHymn wells (holes + needles), HexBarrier dome, then Phase 3, Raider ring, Chant totem/shells, idle, entrance, death.
4. Verify in Studio with captures (manual steps in `docs/BOSS_VFX_MAGEORC.md` section "Manual test steps"), compare against the PNG numbers above; hand to `visual-reviewer`.

## 7. Honest limits of this study
- Mockup measurements are by eye from screenshots (pixel to cell ratios); no pixel sampling was done, hex colours are visual estimates matching the prompt palette.
- 11 mockups were not opened (listed in section 1); MO-GH-O (rune object sheet) does not exist among the opened files.
- Kit captures exist for 7 effects only; TechSphere, MeteorExp, Death effect, Spawn, SpawnVFX, Dark Hole, Force Field alone were not obtained as clean frames (another agent was using the same Studio instance, toggling Play and moving the camera). Play was stopped and the place left unsaved with no kit changes.
- Not checked: body clip pose keys against the images; runtime behaviour; mobile performance. Everything here is classified NEEDS VISUAL VERIFICATION.

## Atlas findings (rendered captures, see `docs/VFX_KIT_ATLAS.md`)

- Meteor (kit) is a **10-stud round fireball** with flame tongues and an orange light, not a streak; use it as the body, size ~8-10 studs.
- Meteor Spawn = two thin concentric lilac rings (~20 and ~35 studs) + magenta fill + a white smoke ring; good telegraph.
- Gravity = violet disc ~22 studs with inward white needles; needs `Streak`/`SoftGlow`/`Mist`, no negative drag.
- TargetCircle = ornate blue rune plate ~26-28 studs with 4 diamond compass points; our missing sprite is a "RuneSeal" ring. Circle = flat glass disc.
- Dark Hole is a 55-90 stud shard + shadow mesh set; too big, take only the "black angular shards over dark disc" idea.
- Barrier: Tech Sphere (~10 studs hex wire), Shield-01 (lavender bubble + shield glyph), ForceField-01 (wire sphere); DarkOrbSkill is a 45-75 stud dome with 5 red lights, mood only.
- Summoning Free VFX = serrated blue gear disc ~14 studs (missing "SpikeRing" sprite); Portal-01 = green swirl ring with black core.
- Not captured: ForceField-Break-01 (too faint), Charge-01 (invisible), Big Lighting-01.
