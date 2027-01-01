# Crimson Knight (W1B3) VFX

Rebuilt 2026-12-16 to match the owner's mockups (`Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/NN_exec-*.png`), using the kit
as structure and timing reference. Specs it follows: `docs/_archive/BOSS_VFX_REF_CRIMSONKNIGHT.md` (per-image analysis), `docs/VFX_KIT_ATLAS.md` (how kit
effects look), `docs/GAME_FEEL_BOSS_PLAYBOOK.md` section 8 (Feel API). Code: `src/client/Controllers/Effects/Boss/CrimsonKnightFx.luau` (runtime),
`CrimsonKnightFxData.luau` (palette, sizes, particle sets, Feel recipes, beats), `KitDump/CrimsonKnight_*.luau` (kit emitter numbers).
Spec: `tests/luau/crimsonknightfx.spec.luau`. Sprite art: `tools/enemies/w1/gen_ck_vfx_sprites.py` (own PNGs, uploaded to group 33284082).

## Rules the rebuild follows

- The boss body is never tinted. `Data.Style`: Highlight fill is always off, outline never above 60 percent; afterimage clones keep their real
  materials and colours and are at most 35 percent opaque (no Neon, no crimson fill).
- Mockup shapes are hard-edged and faceted, so they are built as shapes: our `FxTex_CK_*` sprites on SurfaceGuis over invisible flat or vertical
  parts (rings with 4 diamond studs, crescents, chevrons, bursts, seal, lock, line, flame tongues, crack web, crystal blade, chain), pooled
  `Fx_Diamond` / `Fx_R01_Dome` / `FxShared_RingThick` meshes, and plain parts. Particles are only for sparks, chips, embers and kit accents.
- Sizes: boss-attached effects are boss-height multiples (`Data.Dim`, `Data.Stud(name, H)`, H = 52, capped at `Data.ArenaCap` = 66 studs);
  board effects are in cells (6 studs). The mockup boss is ~17 studs, so the mockup ring widths (xH) carry over.
- Budgets (`Data.Budget`) cap live parts per effect; the Low tier (phones) cuts every cap to 60 percent, halves ghosts and enemy outlines, reduced
  motion drops ghosts, chips, sparks and the wash. Every scope is released or destroyed on close, cancel, over-cap and `Clear()`.
- Purely visual: nothing here decides damage, silence, marks or rewards (the server does).

## Sprites created and uploaded (group 33284082, Open Cloud, all Approved)

| Key | Asset id | Used for |
|---|---|---|
| FxTex_CK_RuneSeal | 84157856966950 | flat target ring with 4 diamond studs (idle, windups, plants, slam, phase) |
| FxTex_CK_Crescent | 126602635141097 | blade sweep, counter slash, ribbons, ripples |
| FxTex_CK_Chevron | 71621151813101 | BladeRush lane telegraph |
| FxTex_CK_Burst8 | 86693172281416 | 8-point spiky burst (row ends, parry star, hit flash, floor burst) |
| FxTex_CK_Burst12 | 85669446767512 | 12-point burst (seal stamp, VowMark strike, death) |
| FxTex_CK_OathSeal | 112333708418827 | seal: ring, hexagram, diamond, 3 arrows |
| FxTex_CK_DashRing | 90211551715050 | dashed countdown ring, death ring |
| FxTex_CK_Lock | 88188871929508 | padlock + crossed chains + dark disc (baked colours) |
| FxTex_CK_Line | 70448476928044 | tapered red line with white-pink core (baked colours) |
| FxTex_CK_Flame | 129711880426874 | 7 polygonal flame tongues |
| FxTex_CK_CrackWeb | 100598935181009 | branching floor crack network / crack star |
| FxTex_CK_CrackLine | 128994405681408 | one long zig-zag floor crack |
| FxTex_CK_Crystal | 90216088665693 | faceted crystal blade (VowMark strike) |
| FxTex_CK_Chain | 123546988135300 | chain strip (crossed chains at the stamp) |

Earlier: `FxTex_CK_SlashSheet` 94306940713788 (4x4 slash flipbook, no longer drawn by the row cut; still listed).

## Per ability: mockup -> what we built -> kit source -> deviations

**Idle** (32). Flat dark-red RuneSeal ring 1.25 H wide (45 percent) + dark disc, red diamond shards drifting up and two orange sparks (hand layers).
Kit: none (the ChainAura ground discs were removed, they read as blue chains). Deviation: shard lifetime capped at 2 s by EmitterLayers, so the
drift is faster than the 3 studs/s of the mockup.

**Entrance** (40). Target ring + crack star, faceted translucent pillar (3 crossed neon prisms, 35 percent), shards rising; at 0.7 s the landing:
ring burst to 1.1 H, 8-point flash, 5 red spikes, 4 rock chips, Feel `Entrance`. Kit: Spawn + Crack-01 + Shield-Break-01 accents. Deviation:
no spiral ribbon on the pillar, no cape billow (body clip).

**BladeRush** (25, 53). Redone 2026-12-16: the first version played a dive pose (crouch, launch, brake) with the sword trailing behind the knight, so
no swing ever crossed the front (baked tip path: x only -3.2..-2.3 rig units during the cast). Now the clip `CrimsonKnight_BladeRush` is a heavy
two-handed great-sword cleave (see `docs/BOSS_CLIPS.md`) and the VFX follow its weight. Telegraph: 4 flat chevrons pulsing 2 Hz down the lane,
4-strip outline on the target row (when the record carries the cells), 3 crescents + shards at the feet, outline rim (covers the 0.47 s draw and
0.1 s hold). Cast (the impact beat, once per cast): Feel `BR_Dash` = 3 frame hit stop + shake 0.45 along the cut + a -3 degree 170 ms camera push;
`BR.Slash`: a swept red ribbon of 14 horizontal segments (8 on Low) along the baked sword-tip path `Data.BladeTip` (boss-local points in boss
heights, so it scales with the boss; each segment appears as the blade passes and fades in 350 ms; segments older than the impact start already
faded), plus the lunge: a ring, a floor crack web, 6 rock chips and dust at the plant foot `Data.BladePlant` (no chips in reduced motion).
Dash: dust at the old spot, translucent real-material clones every 45 ms, 6 speed lines, kit trail streaks; brake after 0.25 s: ring, 8-point burst,
beige chips, floor crack, Astral Copy dust (glyphs excluded), preset RushImpact at scale 0.5. Row cut: ONE 8-cell line (`FxTex_CK_Line`, white-pink
core) that starts at the impact and SWEEPS across the row in the sword's direction (the knight's right to its left, mapped to the world X axis by
the boss facing) in 0.2 s (`Data.RowSweep`, ease-out), 8-point bursts and red shard slivers where it starts and where it arrives (Feel `BR_Row`,
a light 0.15 shake + vignette, no hit stop), a white flash on each die as the line passes it, then a padlock with chains and a rotating red arc on
all five dice for the silence seconds. Kit: Slash Example star flare, Astral Copy, Slash Slice streaks. Deviations: the 8-cell line is wider than
the 5-cell board (as in mockup 25); no blue disc / rings; dice are not desaturated; the ribbon is flat blocks (no mesh), the boss does not
physically reach the board so the blade crosses the boss's own front and the row cut carries the blow to the board; the old crescent panel that
followed the dash head is gone. Unverified in Studio: the world orientation of the ribbon (assumes the boss faces the lane direction), the
foot position scale (H = measured model height vs the 9.05 Blender mesh height).

**ShadowRanks** (28, 51). Windup: dark disc + RuneSeal ring 0.9 H. Plant: raised ring (lip mesh + sprite), 12 faceted spikes, crack web, rock chips,
a 1.2x translucent clone behind at 40 percent. Rise: a 0.9x translucent clone walks out between two dark crescent ribbons, a smaller red ring.
Kit: Crack-01, Parry, Spawn, Particle Pack shadow as accents. Deviation: the shadow knight is a tinted-free clone of the boss (no dark armour
recolour, mockup 28 shows black-red); ribbons spiral as flat crescents, not 3D ribbons.

**ParryStance** (31, 54, 57). Windup: gold ring + gold sparks + gold outline. Plant: gold shock ring and 8-point star at the sword base. Dome:
`Fx_R01_Dome` 0.95 H x 0.75 H at 35 percent gold (pulsing), gold floor ring + thick ring mesh, star points on the equator. Reflect: white-gold equator
band, 8 spikes on the dome, a gold crescent to each die with gold diamond chips, white-gold flash tile; hit stop through Feel `ParryFreeze`.
Break: dome flashes out, 10 gold faceted shards, 3 gold stars orbit the head, stagger. Kit: Shield-Break-01, Parry burst, Block, parry, Slash
Example hit 1, guard break, Pull, Tech Sphere (all accents). Deviations: dome facet look depends on the `Fx_R01_Dome` mesh (unverified in game);
no gold padlock on the target die; the Block shield icon is not used (not in any mockup).

**ParrySword** (57, 31). Built from plain Metal parts: gold blade (#FFC21A) with a pointed tip in the floor, crossguard with up-turned tips, brown
leather grip with 3 bands, gold diamond pommel, 28 studs tall (0.55 H), gold floor ring 26 studs. Hit: white star + gold star, a crack down the blade,
shake. Break: 8 gold faceted shards. No neon. Deviation: blade and tip are blocks, not a custom mesh (no real taper).

**VowMark** (35, 56, 58). Windup: small red ring at the blade tip, diamonds gather. Cast: 7 thin red threads (middle thicker) with 5 diamonds
travelling, red target ring 1 cell under the die; at 0.25 s the stamp: 2 crossed red chains + 12-point burst, scale pop 0 -> 1.15 -> 1.0 in 180 ms.
Seal (object): OathSeal sprite 1.5 cells (9 studs) turning 20 deg/s on a dark disc, dashed ring turning the other way, 3 chain links at 12/4/8,
2 orbiting crescents, glint over the last 2 s; hit: white burst, link cracks; break: links fall, 14 petal shards. Strike: the seal is held 0.3 s,
then a crystal blade (two crossed 6 stud panels) falls in 100 ms, 12-point white + red burst (12 studs), floor ring, 2 cube chunks. Kit:
ChainAura, Summoning Free, Pull, Shield-Break-01, Death effect as accents. Deviations: the seal's hexagram is part of one sprite (no 3D lip); chains
are flat sprites; no light rays on the blade.

**CrimsonFury** (38, 55). Windup: thick ring 1.2 H, 8 polygonal flame tongues ramping, enemy outlines. Slam: raised ring 1.3 H, 8-point burst at the
blade, 3 nested crescent rings, crack web, 8 spikes, faint dome outline. Aura (6 s): 8 flickering flame tongues 1.0 H, kit curse-aura accents, red
outline + Fx.Trail streaks on up to 8 lane enemies. Kit: SasukeCurseAura, Crack-01, Shield-Break-01. Deviation: streaks per enemy are the shared
trail (1), not 3 separate lines.

**Phase 2 / 3** (33, 29). 2: double ring 1.3 H, one long zig-zag crack (2.5 H, capped at the arena), chips, wash 35 percent. 3: branching crack web
(capped at the arena), four crescent ripples, wash 55 percent (held 9 s). Wash = ColorCorrection tint (green and blue x0.85 strength) + slight
darkening, not a floor recolour. Deviations: no red energy crawling on the blade, no brighter eyes (needs the rig), cracks do not reach under the board
beyond the arena cap.

**Death** (37). 12-point red burst + gold slivers, the only gold dashed ring, crack web, 18 red faceted shards, rocks, the gold sword stays planted
2.5 s, petals. Body fade is EnemyView / EnemyFx as before. Deviation: seams and staged collapse are body clips.

## Unverified

Nothing was seen in game (no Studio Play this round). Open questions to check by eye: SurfaceGui sprites render on fully transparent parts (they are
expected to), the Top-face image orientation of the chevron and crescents (assumed image up = part -Z), camera-facing panels roll, crack and burst sizes,
the Fx_R01_Dome facets, ghost cost at 6 clones on phones. Body clips vs the mockup poses: see the task report.

## Playtest fixes (2026-12-16)

- **Sprites did not load**: the first upload used assetType `Decal` (tools/enemies/w1/out/upload_ck.py); a Decal id is not an Image id, so ImageLabel / SurfaceGui failed with "Asset type does not match requested type". Re-uploaded all 15 as assetType `Image` (group 33284082, all Approved); ids in `tools/enemies/w1/out/ck_vfx/ids.json`, FxTextures.luau and CrimsonKnightFxData.luau use the new ones. The SlashSheet flipbook is an Image too.
- **Scale**: `measure()` and the spawn / death moments rejected any boss height of 20 or less, so the real 12 stud boss fell back to 52 and every effect was 4.3x too big. Now: `Data.BossHeight` 12, `SHEET` 12 / 17, accepted range 4 to 90, hard-coded 52 literals use `Data.BossHeight`. `ArenaCap` 66 -> 30 (the board). Row cut line 8 cells (48) -> 5.5 cells (33). Sword 28 -> 6.6, entrance pillar 70 -> 3 x boss height (36). Phase colour wash 0.35 / 0.55 -> 0.45 / 0.65 (Lighting only, never over the dice icons). Examples at H = 12: ShadowRanks ring 10.8 (was 47), CrimsonFury slam 15.6 (was 68 capped 66), Phase web 30 (was 66).

## Round-3 fixes (2026-12-16)

- **Solid red silhouette: cause was the texture.** The hue-preserving gain map (97362348506657, gain 4.9) clipped the red channel to 255 on 32 percent of the pixels (mean luma 78), which flattened the crimson armour. Nothing in CrimsonKnightFx tints the body (outline-only Highlight, ghosts keep real colours). Replaced by a per-channel gamma 0.622 lift of the original map (red >=250 on 3 percent, same as the original 2.8; mean luma 75), uploaded to group 33284082 as Image 128784662897994 and set in EnemyAssets. King Ant (72741194641709: red/blue clip 0.4 percent, luma 70) and Mage Orc (105803514657745: red clip 4.9 percent, luma 88) were checked and left alone.
- **ShadowRanks clones** are now tinted black-red (`SHADE`, 80 percent lerp to #1A040A on the real texture) so they read as shadow knights; BladeRush ghosts keep real colours. Still at most 35 percent opaque.
- **CrimsonFury** toned down: FuryRing / FurySlam 1.0 H (was 1.2 / 1.3), burst 0.22 H crimson at 60 percent (was 0.3 H, hot red at full), lip / ring / web alphas about 0.5 to 0.6.
- **Phase 2** crack line widened (5 to 7 studs) and held at full strength. Wash code unchanged (0.45 / 0.65).
- Entrance and Death code re-read: no change found necessary. Nothing seen in Studio.
