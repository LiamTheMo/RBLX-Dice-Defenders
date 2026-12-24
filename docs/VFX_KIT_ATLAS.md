# VFX kit atlas: how the "A Ton Of VFX" effects actually look

Source: owner's kit place `A Ton Of VFX.rbxl` (Studio id `0d33d789-...`). This replaces the "[inferred] looks" in `docs/_archive/VFX_KIT_CATALOG_W1.md` and the unverified parts of `docs/BOSS_VFX_REF_*.md` for the effects below. Parameters (rates, ids, ramps) stay in the catalogue; this file adds **rendered looks, true sizes in studs, composition, and our-texture mapping**.

Everything here is third-party art used as **reference only**. No kit texture id, mesh or sound is to be reused in the game; replicate each look with our own `FxTextures` sprites / `FxMeshes`.

Evidence label: **[seen]** = observed in a Studio capture in this session; **[read]** = value read from the place; **[unclear]** = in the frame but I could not tell which effect it was; **[not seen]** = emitted but invisible/too faint to judge.

## 0. Method, honesty and where the images are

- Rig: temp arena at y=2000 in the kit place (flat grey floor, 6-stud grid lines, dark-neutral light, no sky/bloom). In-memory only, never saved. Helper module `ReplicatedStorage.AtlasH` (also in-memory, removed at the end).
- Time control: every `ParticleEmitter.TimeScale` exists on this client and **TimeScale = 0 freezes a frame** (verified). So each capture is a deterministic frame: reset, advance the virtual clock N seconds (kit `EmitCount`/`EmitDelay` attributes emulated, scripts stripped; none of the effects below had any script), freeze, capture. Beams and Trails cannot be frozen (they scroll), meshes are static.
- Layout: up to 6 effects per frame, 3 columns x 2 rows (front row = slots 1-3 left to right, back row = slots 4-6). Spacing 12-32 studs. Camera is a 3/4 view ~28 studs up; the capture tool uses a ~98 degree vertical FOV (wider than the 70 it reports), so objects look smaller than in game.
- Lights: kit PointLights tint the floor strongly (Meteor orange, DarkOrb huge red wash, parry orange, Tech Sphere cyan). That wash is part of the kit look but will not exist in our game unless we add lights.
- **Per-effect folders were not produced**; captures are grouped (a frame shows up to 6 effects). Files: `Assets/Models/Enemies/_v2/References/W1_RiftDungeon/kit_atlas/<Group>/NN_<time>.jpg` plus a contact sheet `<Group>_sheet.jpg` next to the folders, and `_texture_sheets/sheet1..5` (see section 3).
- Not video: `screen_capture` gives stills only. Camera facing is fixed, so view-dependent (FaceCamera) sprites look right but flat meshes show only one angle.

| Group folder | Effects in it (slot order) |
|---|---|
| `A_MageOrc_ground` | front: Meteor Spawn, Meteor, Gravity; back: TargetCircle, Circle, Dark Hole (+ a solo Meteor Spawn frame, + a top-down frame) |
| `B_Barrier_TechSphere_DarkOrb` | Tech Sphere (left), DarkOrbSkill (right); small shield bubbles also in frame |
| `C_Shields_Portals` | front: Shield-01, Shield-Break-01, ForceField-01; back: ForceField-Break-01, Portal-01, Portal-Enter-01 |
| `D_KingAnt_Wind_Heal_Blood` | front: Wind-01, Wind-02, Tornado-01; back: HealAoe, Blood-Punch-01, Blood-01 |
| `E_Blood_Pull_Cracks_Summoning` | front: Blood-02, Blood-01, Pull; back: Crack-01, Big-Crack-01, Summoning Free VFX |
| `F_Spawn_...` | front: Spawn, SpawnVFX, Death effect; back: Explosion-01, Ball-01, Charge-01 |
| `G_Slashes` | front: Slash Example, Slashes, Slash; back: Slash1, BackwardsSlash, Slash-Impact-01 |
| `H_Parry_GuardBreak_Block_Astral` | front: Parry burst, parry, guard break; back: Block, Blocked, Astral Copy |
| `I_ChainAura_Curse_GigChain_Dark_Jump_DarkHole` | front: ChainAuraVFX, SasukeCurseAura, GigChain; back: DarknessBallPart, Jump Trail Pack, Dark Hole |
| `J_Crescents_WindAwakening` | Light Slash, Pheonix Slash, circleslash, Outer Crescent, Slash Genshin Pack, WindAwakening (overlapping, 20-30 stud meshes) |
| `K_Auras_Cero` | front: RNG-Aura-01, -02, -03; back: Fire-Aura-01, Water-Aura-01, Cero_FREE |
| `L_OldPacks_...` | MeteorExp, shadow, blood, vampiric, demonic, nature (old R6-dummy packs) |

## 1. Surprises that contradict the earlier docs

1. **Kit Meteor is a ball, not a streak.** `VFX.Folder.Meteor` = a **10-stud sphere** (a Foil-material part `#A56423` + a Neon sphere `#FF4800` at 45% transparency) wrapped in flame-tongue sprites with a pale ring/shock halo at its base and an orange light (`#FF964A`, range 21). It reads as a round fireball with short flame licks, not a comet with a long tail. **[seen]**
2. **Kit Dark Hole is not a hole decal.** It is a huge mesh set: 74x88 ForceField disc `#4D2559`, 70x76 Neon `#111111` disc, a 53x54 Neon disc (transp 0.25) and two **54x25x50 "shockwave" mesh cones**; in the frame it reads as **black triangular shards/spikes flying outward** and a dark ground shadow. Scale is ~55-90 studs: far too big for a 6-stud cell. **[seen]**
3. **DarkOrbSkill is a purple neon dome with 5 huge red PointLights** (`#FC0006`, range 60, brightness 3 each). The red floor wash is lighting, not particles. Domes are 43-75 studs. **[seen, read]**
4. **Tech Sphere is small and cyan**: ~10 studs, translucent hex-wire sphere with two thin orbiting rings and a very bright cyan light (`#00AAFF`, brightness 27.6). Not a big boss shell. **[seen]**
5. **Summoning Free VFX is a spiky blue gear/sawblade disc**, flat, ~14 studs, with a black hub, not a soft rune ring. **[seen]**
6. **Big-Crack-01 is a fire puddle** (flat ~14 stud orange-red lava disc with a bright yellow core and black ash edge), not a crack decal. **[seen]**
7. **Pull** = a white starburst flash with thin red speed lines and a red light (`#FF0000`, range 10, brightness 10), not a red "stack". **[seen]**
8. **Explosion-01** is a cartoon orange flame cloud ~15 studs tall with a flat-shaded two-tone look (not a smoke puff). **[seen]**
9. `circleslash` meshes are **fully transparent (Transparency 1.0)** at rest: they only exist when a script/tween fades them in, so they are not an effect on their own. **[read]**
10. The slash crescents (Light Slash, Pheonix Slash) are **opaque neon meshes 23-33 studs wide** (cream/yellow, cyan/orange), not particle slashes. **[seen, read]**
11. None of the 19 effect models I dumped carries a Script; only attributes (`EmitCount`, `EmitDelay`) drive the Golden Particle Pack. Everything else is rate-driven and loops.
12. Sizes read larger than the emitter `Size` end points in the catalogue: top-down on a 6-stud grid, the Meteor Spawn outer ring spans ~35-37 studs and the TargetCircle rune ~26-28 studs (measured, +-15%). Catalogue numbers are first/last keypoints; the peak keypoint is larger. Port by measuring the rendered extent, not the end values.

## 2. Effects, one by one

Format: path | looks frame by frame | size/duration | parts | driving data | our-texture match | use for. Colours are eyeballed from captures unless a hex is quoted from the place.

### 2.1 Mage Orc ground family (group A)

**Meteor Spawn** `VFX.Folder.Meteor Spawn` **[seen]**
- 0.25 s: only a pink-violet glow on the floor, rings barely started. 0.7 s: two crisp thin concentric lilac rings (inner ~20 studs, outer ~35) with a soft outer halo, magenta fill between them, and a white smoke ring (grey-white clouds with straight triangular cut edges, the `Smoke` sprite looks cropped). 2.0 s: steady, the rings pulse out and re-spawn (rate driven, loops).
- Shape language: thin hard ring edge + big soft glow, flat on the floor, violet `#7E42FF` to pink. Reads clearly as a "landing marker" at game scale.
- Parts: 8 flat ring emitters (Wave0-3, two copies) VelocityPerpendicular, 1 smoke-ring emitter, 4 beams (width 20), PointLight `#E031FF` r18 b3.6, one 16-stud invisible host part.
- Textures: kit 2916153928 (thin ring), 2515337227 (soft ring), 348103573 (smoke ring). Ours: `RingThin` / `Shockwave` (edge), `SoftGlow` (fill), `Smoke1`/`CurlSmoke1` (ring smoke). Missing: nothing essential.
- Use: Mage Orc `HellfireMeteor` telegraph and `GravityHymn` target mark. Keep the two-ring + glow combo; skip the smoke ring on Low.

**Meteor** `VFX.Folder.Meteor` (x2 copies) **[seen]**
- Constant: a 10-stud glowing fireball (orange-yellow core with white hot spots, orange translucent shell), ring of orange flame tongues licking up from the top and sides, a pale white ring/halo flattened under it, faint spark dots. No trail visible when static (trail is velocity driven).
- Parts: Foil+Neon spheres 10 studs, ~9 emitters (InnerFire, Trail, Smoke, Sparkle, Fire), 8 beams, light `#FF964A` r21.
- Textures: kit 400367266 (fire), 6571027709/6706234595 (orange streak/flame), 213222519 (smoke), 502107146. Ours: `Fx_Orb` mesh for the body, `S01_Flame*`/`FlameTongue` for licks, `Ember` for sparks, `SoftGlow` halo. Missing: a flame-tongue *ring* sprite (side flame licks) - closest is `S01_Flame*`.
- Use: `MeteorCore` object and the falling body (scale the body to ~8-10 studs; the old plan "streak" is wrong).

**Gravity** `Workspace.Gravity` (model, 35 descendants) **[seen]**
- 0.25 s: tight burst of violet streaks and white sparkles. 0.8 s: a violet-lilac glow disc ~22 studs with white inward-pointing slashes (thin long streaks pointing at the centre) and dark violet shard/wisp clouds, a few black triangular debris. 2.0 s: steady swirl: lavender fog disc, many thin white-lilac needles flying inward, purple dust. Overall violet `#644FFF`/`#986FFF`.
- Light `#986FFF` r31 b1.5 (large lilac floor wash).
- Textures: kit `Spec34` 16879828729 (needle), 77024587778878 (blurry core), 100545368205823 (flare). Ours: `Streak`/`ThinStreak` (needles), `SoftGlow` (core), `Mist` (fog), `Spiral`. The black triangle debris is separate shard geometry, not needed.
- Use: `GravityHymn` pull cue. Negative drag cannot be copied; use inward shape.

**TargetCircle** `Workspace.TargetCircle` **[seen]**
- 0.25 s: impact flash, a blue-white splat with dark cracks and rays. 0.8-2.0 s: steady ornate blue **rune plate**: concentric rings with 4 diamond spikes at the compass points (~26-28 studs), pale-blue noisy fill, thin glow at the edge, upward blue sparks and a light rain of lines. Reads as a flat magic seal, very legible from above.
- Light `#0051FF` r25 b0 (no visible wash).
- Textures: 15 sprites incl. kit 16878142704, 92606481798283, 136488378522949, 76204681346241 (noisy ripple sheet). Ours: `ArcCircle`, `RingDash`, `TickRing`, `HexMark` for the compass glyph ring; `Ripple`; `Star4`; missing: **an ornate sigil ring with 4 diamond points** (paint one: "W3 RuneSeal").
- Use: Mage Orc `GravityRune` / `RitualTotem` floor seal and `HexBarrier` ground ring.

**Circle** `Workspace.Circle` **[seen]**
- Steady cyan-blue **glass disc/cylinder** ~24 studs wide, 2 studs tall, concentric ripple lines inside, a thin vertical beam rising from the centre, tiny motes around; cooler and flatter than TargetCircle. Light `#598BFF` r20 b3.
- Textures: kit 16877839414 (4x4 circle sheet) + 6 beams. Ours: `Ripple`, `RingThin`, `SoftGlow`.
- Use: barrier ground ring or ritual base for Mage Orc; weaker match for bosses than TargetCircle.

**Dark Hole** `VFX.Folder.Dark Hole` **[seen]**
- See surprise 2: a dark floor shadow (~50-70 studs) and a spray of black triangular shards 15-30 studs long. No particles, no light.
- Use: not usable at game scale as-is. For `FallenRanks`/curse takeover take only the idea "black angular shards over a dark disc": our `Spike`/`E11_HitShards2` in black with a dark `Smoke2` disc.

### 2.2 Barrier family (groups B, C)

**Tech Sphere** `VFX.Folder.Tech Sphere` **[seen]**: cyan hex-wire translucent sphere ~10 studs on an R6 dummy, two thin white rings orbiting, glittering hex motes, bright cyan flood light. Age 0: only the mesh. 0.7 s: rings/motes appear. Parts: ForceField meshes + bubble + 6 emitters + 4 beams, 2 lights. Ours: `HexMark` (cells), `RingThin` (orbiters), `SoftGlow`; shell = `Fx_Orb` with ForceField/neon. Use: Mage Orc `HexBarrier`, King Ant hex shell, Chrysalis shell.

**DarkOrbSkill** `VFX.Folder.DarkOrbSkill` **[seen]**: a black-purple faceted dome/vortex ~45-75 studs with violet rim light, thin grey swirling lines orbiting it, and debris rocks; 5 red PointLights wash the area red. Too big and too heavy (36 beams); useful only as colour mood (violet shell, red underlight) for a Mage Orc finale.

**Shield-01** `GPP.Anime.Shield-01` **[seen]**: a small (~4 stud) pale-lilac glowing **bubble with a white shield emblem** inside, soft double rim. Persistent (Rate 1.5). Ours: `SoftGlow` + a shield glyph (missing: paint "Shield" emblem). Use: Mage Orc shield-up cue or any "protected" marker.
**Shield-Break-01** **[seen]**: ring-less white **pop**: a small grey-violet circle outline with a cluster of white dots and small crescent/triangle shards expanding (0.35 s), then a ring fades by 0.8 s. ~5 studs. Ours: `Shockwave`/`RingThin` + `E11_HitShards2`/`Spike` + `Ember` (use as the break pack).
**ForceField-01** **[seen]**: a ~5-stud wireframe sphere of pale-green looping arcs (many thin curved lines crossing), no fill. Ours: `ArcCircle` x3 at random roll (RotSpeed ~1000 in kit; use <=300). Use: thin hex/barrier skin.
**ForceField-Break-01** **[not seen]** beyond a faint 3-stud ring at 0.35 s that was gone by 0.8 s.
**Portal-01 / Portal-Enter-01** **[seen]**: ~5-stud **green swirl portal**: black core disc with a bright white-green ring and 4-6 curved dashed swirl arms; Enter adds a tiny white core dot and thin green rays. Colour is `#62FF7A` (recolourable). Ours: `M05_Portal2` + `W2SummonRing`. Use: Crimson Knight `FallenRanks` spawn hole (recolour to `#C1121F`/near-black), King Ant spawn hole.

### 2.3 King Ant wind, goo, heal, blood (groups D, E)

**Wind-01** **[seen]** (0.2 s): a soft pale ring ~6-8 studs (a flat ring with double edge) with grey smoke wisps. Fast one-shot (EmitCount 5). Ours: `RingThin` + `Mist`.
**Wind-02** **[seen]**: ~8-stud grey-white **curling smoke swirl**, flat, translucent, lifetime ~1 s. Ours: `CurlSmoke1/2`, `Smoke1` flat.
**Tornado-01** `GPP.Big.Tornado-01` **[seen]**: a **tall white ribbon tornado ~25-30 studs tall, ~20 wide**: 5-7 loose spiral arcs stacked, widening upward, plus a hard white starburst flash and big flat ripple rings on the ground; very bright and white. Loops while enabled. 0.2 s: just the flash and smoke; 0.6 s: ribbons already tall; 1.5 s: wider, fully formed. Ours: `Streak`/`ThinStreak` VelocityParallel rotating, `Shockwave` ground, `StarBurst` flash. Missing: **a spiral-ribbon sprite** (`Spiral`/`SwirlArrow` is the nearest, not a ribbon) - paint "WindRibbon". Use: King Ant `WingGale`, but cut to 2 ribbons and half the height for the board.
**HealAoe** `VFX.Folder.HealAoe` **[seen]**: flat **mint-green disc ~16 studs** (soft double ring, thin radial lines inside) with a layer of green sparkles and thin vertical needle lines rising (~6 studs); 0.2 s: pale ring + faint dots; 1.5 s: fuller, brighter ring, more motes. Colour `#55FF7F`. Ours: `RingThick` + `SoftGlow` + `Star4`/`Ember` motes + `ThinStreak` needles. Use: King Ant `ChrysalisMend`, recolour toward `#7BE06A`/`#B78CFF`.
**Blood-Punch-01** **[seen small]**: a tiny dark red splat (~3 studs) with spiky edges, 0.2 s only. **Blood-01 / Blood-02** **[not seen]**: dark red `#5B0000`/`#390000` solid sprites do not read on the grey floor at this scale; re-capture on a light floor if needed. Ours: `R04_Splat2`/`Smear3`.
**Pull** `VFX.Folder.Pull` **[seen]**: 0.15 s: a **white spiky starburst** (~10 studs) with a pink halo, fine radial lines; later: a flat pink-red ring + a few thin red streaks and white sparks. Red light dominates the floor. Ours: `StarBurst`/`Star12`, `Streak` red, `RingThin`.
**Crack-01** **[seen]**: a ~8-stud **white spiky crack burst**, fine white lines like shattered glass, 0.15 s then gone. Ours: `Crack`/`W2CrackVein` + `StarFine`.
**Big-Crack-01** **[seen]**: ~14-stud flat **lava puddle**: bright yellow core, orange-red marbled flame texture, black ash edge and small black curl particles drifting off; persists (looks like a burning pit). Ours: `S01_Flame*`, `Dust` black, `W2GroundCrack` for the rim; missing a **flat lava-marble disc**. Use: King Ant swarm emerging (use only its dark ash rim + ember, not the fire).
**Summoning Free VFX** `VFX.VFX.Summoning Free VFX` **[seen]**: flat **spiky blue gear disc** ~14 studs, black hub, upward pale blue streak sparks later. Ours: `W2SummonRing`; missing: **a serrated 8-spike ring sprite**. Use: Mage Orc summoning, Crimson `FallenRanks` (recolour to red/black).

### 2.4 Spawn / death / explosion (group F)

**Spawn** **[seen]**: a dark navy 3-stud ball with violet spark stars; 0.15 s only. **SpawnVFX** **[seen]**: a warm-gold glow (~5 studs) full of yellow **music-note-shaped glyph sparkles** (the note sprite is part of the kit). **Death effect** **[seen]**: an ice-blue sphere-ish burst of translucent **crystal shards** (white-blue + dark navy triangles), ~5 studs. **Explosion-01** **[seen]**: see surprise 8, ~15 studs tall, 0.5-1.2 s, black smoke cap, orange sparks. **Ball-01** **[seen]**: black 3-stud ball with a ring of red-orange flame blobs and black curl smoke. **Charge-01** **[not seen]** (white pixel only).
- Ours: Death = `E11_HitShards2` + `Shockwave`; Explosion = `S01_FlamePuff` + `Smoke1`; Spawn burst = `Star4` + `SoftGlow`.
- Use: King Ant egg hatch (Death-effect shard idea tinted brown-green + Explosion flame-cloud is too hot; use `Dust`/`Smoke2`).

### 2.5 Crimson Knight (groups G, H, I, J, K)

**Slash Example** `Workspace.Slash Example` **[seen, partial]**: at 0.35 s a **lavender-white crescent sweep** ~12 studs wide (bright core, trailing tapered tail, thin edge) with blue-violet light flood (`#5555FF`) and a warm orange glow from a neighbouring effect; by 0.65 s the crescent is gone and only light remains; the 4-hit schedule (0.3/0.5/0.7/0.9 s) is rate/attribute-driven. Timeline timing is in the catalogue and confirmed to run as attributes. Ours: `L07_Slash3`, `L03_Blade2`, `E11_ScytheArc2` (as sweeps), `ThinStreak`.
**Slashes** `Workspace.Slashes` **[seen]**: a **long orange ribbon** (3 beams, curved S-shape, ~8 studs tall) like a flame feather, semi-transparent, with a horizontal white flash line; ribbon persists (beam). Ours: a stretched `Streak`; ribbon needs a Beam/Trail host.
**Slash, Slash1, BackwardsSlash, Slash-Impact-01** **[not seen/unclear]** in the frames (only a thin white line with violet dots and a faint blue arc were visible).
**Parry burst** `VFX.Folder.Parry burst` **[seen]**: single pulse at ~0.95 s: a **big white soft bloom ~8 studs with radial spikes** (flash), glowing core; before it, little orange fan sparks at the dummy. Ours: `HardGlow` + `Star12`/`StarBurst` white, then fast fade.
**parry** `VFX.Folder.parry` **[seen]**: orange concentric ring pulsing round a dummy with orange sparkles/needles and a strong orange floor light (`#FF5500`, b13). Ours: `RingThin` + `Streak` `#FF5500` -> `#C1121F`.
**guard break / Block / Blocked** **[seen/unclear]**: Block = small blue-white **shield emblem bubble** (rainbow-edged ring) on the dummy; Blocked = small round shield bubble with white spikes and the "Blocked!" text sprite; guard break = a short grey-white flash. Textures include a blue-outlined shield glyph and a red-outlined one (sheet 4). Ours: no shield glyph (paint one), `RingThin`, `Star4`.
**Astral Copy** `Workspace.Astral Copy` **[seen]**: a big (~25 stud) flat **blue disc** with a bright yellow-white ring at the start (0.1 s) that fades to a deep-blue dark-blue circle with white speckles and thin white rim, with a puff of blue shards around the edge (0.1-0.35 s), disappearing by ~2 s. Yellow to blue. Ours: `W2SummonRing` + `Shockwave` + `Star4`; use as the dash arrival flash recoloured red/black.
**ChainAuraVFX** **[seen]**: blue glowing ground ring ~7 studs around the dummy with 4 thin blue chain beams reaching out to ground stars and dark vapour; steady. Ours: `W2SummonRing`, `ChainLink`, `W2Link`.
**SasukeCurseAura** **[seen]**: violet **swirling crescents (3 stacked rings) around the body**, purple jag/spike fan at the feet, rock chips, thin motes; ~6 studs wide x 8 tall; steady. Reads like a hooded curse whirl. Ours: `E11_ScytheArc2`/`L07_SlashX2` rotating (RotSpeed 400), `Smoke2` dark violet, `Streak` rising. Use: Crimson/Mage dark aura (recolour to `#C1121F`).
**GigChain** **[seen]**: a **cream-gold translucent band cylinder ~10 studs wide** with an inner helical chain beam; links textured. Ours: `ChainLink`/`W2Link` ring ring; do not use beams.
**DarknessBallPart** **[seen]**: black dust/needles rising and spraying upward (~20 studs) plus a black ground smear ring; no colour. Ours: `Dust` black, `ThinStreak` black, `Smoke2` dark.
**Jump Trail Pack** **[seen]**: yellow neon capsule/pill ~6x26 (Beam) with glowing sphere top, ring base; a solid-colour mesh set (no particles). Not useful.
**RNG-Aura-01** **[seen]**: a **pale lilac chain ring** spinning around the dummy at hip height, chain-link sprites on beams, ground rune ring that fills in (0.5 s to 1.5 s); very legible and elegant. **RNG-Aura-02**: cream-gold winged triple star above shoulders with sparkle ring. **RNG-Aura-03**: **green swirling disc with jagged lightning shards and radial burst** around the feet (~12 studs wide). Ours: `ChainLink`+`ArcCircle` for 01; Star sprites for 02; `Crack`/`StarBurst` + `Spiral` for 03. Use: Crimson `BloodOath` chain + seal.
**Cero_FREE** **[seen]**: a **huge horizontal red beam ~40 studs long** with white-hot end orbs and a dark core, twisted strands. Beam-based, not usable at board scale; mood reference for a red energy beam.
**Fire-Aura-01 / Water-Aura-01** **[unclear/not seen]**.

### 2.4b Old-style R6 packs (group L) **[seen]**
- **shadow**: a big **black soft smoke blob** over the dummy (~8 studs); **blood**: a **bright red smoke blob**; **vampiric**: maroon-purple smoke blob; **demonic**: violet outline glow + purple flame crown; **nature**: a **green ring glow with leaf chips**; **MeteorExp**: a faint grey translucent disc ~14 studs (barely visible). All use big soft smoke sprites and read as colour tint, not shape. Ours: `Smoke1/2`, `Mist`, `Leaf`. Use: shadow for `FallenRanks` mist, nature for King Ant goo tint (recolour).

### 2.6 WindAwakening / Crescent meshes (group J) **[seen, overlapping]**
- Cyan+yellow **spiky fans** (Pheonix Slash) ~26x23 studs and cream crescents (Light Slash) 33 studs, an orange S-curve line, a green wind disc with leaf-like shards and black needles (WindAwakening ~12 studs). Mesh-based crescents are opaque neon; they look like paper-cut blades. Not suitable for our soft particle style; take the *silhouette* only: a tapered crescent with a brighter leading edge and a thin tail.

## 3. Texture sprite reference sheets (reference only)

Five frames `kit_atlas/_texture_sheets/sheet1..5_idsNNN-NNN.jpg`; each shows 48 sprites in an 8-column grid (row-major, black backing, neon-lit). The 230 unique ids (kit-owned, reference only) are in the same order as the sheets; they are written to `kit_atlas/_texture_ids.txt`. Notes on what the sheets show:
- Many sprites are **4x4 / 8x8 flipbook sheets** (circle sheets, cracks, impact sheets, blood, smoke): sheet1 positions 8, 10, 11, 14, 16, 17, 19 (and similar), sheet2 sprites 21-23, 28, sheet3 position 12 (star sheet), sheet4 (shield, "Blocked!" text, red and blue shield glyphs).
- Singles: soft glows and ellipses (blurry spec), thin vertical needles, 4-point stars, long streaks (1 px lines), crescents, ring outlines of various thickness, ornate rune ring (compass diamonds), a wire hex pattern (sheet2 top), a chain link and chain column, rock chunk and lightning column, music note, shield emblems, spiky stars and bursts.
- Colours baked in: only a few are not white/grey (rainbow-edged ring, orange flame blobs, blue/cyan shield outline, red shield outline, stone rock). Most are greyscale and tinted by `Color` + additive `LightEmission`.

Our key shortlist (from the sheets): **missing sprites to paint** - ornate rune/sigil ring with 4 diamonds ("RuneSeal"), serrated 8-spike gear ring ("SpikeRing"), shield emblem ("ShieldGlyph"), spiral wind ribbon ("WindRibbon"), flame-tongue ring (meteor licks), flat lava-marble disc, tapered crescent slash flipbook, chain-link ring strip, music-note glyph is not needed.

## 4. Use-for map keyed to the bosses

| Boss move | Best kit look (verified) | Our keys today | Sprite to add |
|---|---|---|---|
| King Ant WingGale (wind) | Tornado-01 ribbons + Wind-02 smoke swirl + Wind-01 ring | `ThinStreak`, `Shockwave`, `CurlSmoke1`, `RingThin` | WindRibbon |
| King Ant goo / egg-sac | Death effect shard burst, Explosion-01 puff (recoloured), shadow/nature packs for tint | `Dust`, `Smoke2`, `E11_HitShards2`, `Leaf` | goo splat flipbook (R04_Splat2 recolour) |
| King Ant silk/web | (no kit web) ChainAura chain beams + ForceField-01 wire sphere as skin | `ArcCircle`, `W2Link`, `Spiral` | WebStrand |
| King Ant hex shell | Tech Sphere (hex wire + 2 rings) | `HexMark`, `RingThin`, `Fx_Orb` | none |
| King Ant pull | Pull burst + Gravity needles | `StarBurst`, `Streak` | none |
| King Ant heal | HealAoe | `RingThick`, `SoftGlow`, `Star4`, `ThinStreak` | none |
| Mage Orc gravity | Gravity + TargetCircle rune plate | `Streak`, `SoftGlow`, `Mist`, `ArcCircle` | RuneSeal |
| Mage Orc meteor | Meteor Spawn rings + Meteor ball | `RingThin`, `Shockwave`, `Fx_Orb`, `FlameTongue` | flame-ring |
| Mage Orc runes/barrier | TargetCircle, Circle, Tech Sphere, Shield-01 | `HexMark`, `TickRing` | RuneSeal, ShieldGlyph |
| Mage Orc summoning | Summoning Free VFX gear disc, Portal-01 swirl | `W2SummonRing`, `M05_Portal2` | SpikeRing |
| Crimson slash | Slash Example crescent sweep, Slashes ribbon | `L07_Slash3`, `L03_Blade2`, `ThinStreak` | crescent flipbook |
| Crimson parry | Parry burst bloom + parry orange ring/lines | `HardGlow`, `Star12`, `RingThin`, `Streak` | none |
| Crimson shadow dash | Astral Copy disc, shadow pack smoke | `W2SummonRing`, `Smoke2`, `Shockwave` | none |
| Crimson chain aura | RNG-Aura-01 chain ring, ChainAura ground ring | `ChainLink`, `W2Link`, `W2SummonRing` | ChainStrip |
| Crimson curse aura | SasukeCurseAura swirl | `E11_ScytheArc2`, `Smoke2` | none |

## 5. Coverage and gaps

- Visually captured and described: **~58 named effects** across 12 grouped frame sets (about 25 with a clear isolated look: Meteor Spawn, Meteor, Gravity, TargetCircle, Circle, Dark Hole, Tech Sphere, DarkOrbSkill, Shield-01, Shield-Break-01, ForceField-01, Portal-01, Portal-Enter-01, Wind-01, Wind-02, Tornado-01, HealAoe, Pull, Crack-01, Big-Crack-01, Summoning, Spawn, SpawnVFX, Death effect, Explosion-01, Ball-01, Parry burst, parry, Astral Copy, ChainAura, SasukeCurseAura, GigChain, DarknessBall, RNG-Aura-01/02/03, Cero, MeteorExp/shadow/blood/vampiric/demonic/nature packs).
- Captured but too faint or ambiguous: Blood-01, Blood-02, Blood-Punch-01 (tiny), ForceField-Break-01, Charge-01, Slash/Slash1/BackwardsSlash/Slash-Impact-01, Block/Blocked/guard break (small), Fire-Aura-01, Water-Aura-01, WindAwakening vs crescent overlap.
- **Not captured at all** (still unverified): Force Field (no model named exactly that; `ForceField-01` stands in), Particle Pack `Drain`, `Heal`/`Poison`/`Skulls`/`CursedSparkles`/`Ghosts`/`Eruption`/`Splatter` single emitters, ReiAkaris `BASE`/`PACKS`, the other ~35 Golden Anime packs (Fire-01..03, Lighting, Punch, Splash, Stars, Water, Flamethrower, Realistic-Explosion, Shoot-01, Smoke-01, Shiny-01, Charge...), the Golden `Beams` (Waterfall, Wind, Lava), Block Break Genshin pack, HEAVY/Punch/Slash Genshin packs, SSJ* auras, Hiken, Jajanken, Electrocuted, Buso, ~30 unnamed `Model`s, the 20 R6 aura dummies, `Tengen`, `Light Beam`.
- No per-effect folders and no per-frame crops: only group frames (reason: up to 6 effects per capture to keep the ~100 capture budget).
- Beam, Trail and mesh motion could not be time-frozen; their animation is not visible in stills.
- Camera pitch/FOV of the capture tool differs from the game camera; apparent size is smaller than the game.
- The kit place was left unsaved; temp objects were removed at the end; Lighting was altered in memory only.
