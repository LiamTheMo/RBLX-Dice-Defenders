# VFX library study

Read-only study of the owner's two VFX files in `C:\Users\asus\Projects\Misc-Assets\VFX\`. Nothing here was loaded into Studio.
Label convention: **[decoded]** = read straight from the file; **[inferred]** = my reading of it; **[unverified]** = could not check.

Method: a pure-Python parser (LZ4 block + INST/PROP/PRNT chunks) written in the scratchpad (`rbx.py`, `common.py`, `desc.py` under
`C:\Users\asus\AppData\Local\Temp\claude\s\166830464416\scratchpad\`; the scratchpad may be cleared, nothing is in the repo).
Decoded types: string, bool, int, float, double, Color3, Vector3, Enum, NumberSequence, ColorSequence, NumberRange, SharedString,
attributes (`AttributesSerialize`). Skipped: see section 6.

## 1. Library layout

### 1.1 `Best Quality Slash VFX.rbxm` (16 KB, 150 instances) [decoded]
One `Model "Trail Pack"` holding **9 Parts** (all Transparency 1, 7 Neon + 2 Plastic), each a self-contained "trail + emitters" rig:
57 Attachment, 48 ParticleEmitter, 26 Trail, 9 identical Scripts. Not slashes in the mesh sense: they are **ribbon trails that follow
a moving part** plus a particle head. The 9 Parts, by colour: blue/pink (the "Right Arm" part, 2 emitters + 2 trails), red ball with
fire/smoke/sparks (13 emitters + 5 trails), red-to-violet, green energy, black/white, magenta, fire-orange, blue/red, violet glow.
Every Script is the same 15-line demo: orbit the part around its start point (radius 15, speed 3 rad/s, `Heartbeat`) so the trail draws
a circle. French comments ("PLUS LOIN", "PLUS RAPIDE") [decoded].

### 1.2 `A Ton Of VFX.rbxl` (3.2 MB, 73,398 instances) [decoded]
Totals: 8,431 ParticleEmitter, 653 Beam, 46 Trail, 4,159 Attachment, 215 PointLight, 141 scripts (88 distinct sources), 2 Sound,
2,923 MeshPart, 3,960 Decal, 14 Highlight, 168 AnimationController. Most Pose/Keyframe/Bone/Motor6D (about 27,000) belong to the
animated creature rigs, not to VFX. The Workspace has 1,988 children and **no tidy categories**: a flat dump of free-model packs,
with joke names ("epilepsy x10", "pls end my suffering"). Counting units that contain at least one emitter/beam/trail:

| Container (path under Workspace) | Effect units | Distinct (by texture signature) | Emitters / Beams / Trails |
|---|---|---|---|
| loose children of Workspace (excl. the three below) | 619 | 352 | 2,738 / 121 / 22 |
| `VFX/Folder` (186 children) | 145 | 98 | 910 / 344 / 12 |
| `VFX/vfx` (15 children, named anime moves) | 11 | 11 | 98 / 16 / 0 |
| `VFX` direct children (27 Models/Parts/Tool, mostly "Aura") | 27 | 27 | 1,038 / 98 / 12 |
| `Animals` (46 creature rigs, flat) | 215 mesh parts | 96 | 2,511 / 46 / 0 |
| `SteaveTech MaterialService Texture Pack V1.6/Particle Pack` | about 25 packs | see 1.3 | about 590 / 25 / 0 |

Total distinct effect designs is roughly 400-500 [inferred]; many units are copies (e.g. 98 `VfxInstance` parts, 149 `Part`, 41 `Fire`).

Named loose items by family (Workspace children, with emitter/beam counts when notable) [decoded]:
- Slash/melee: `Slash Example`(32), `Slash`/`Slash1`/`BackwardsSlash`(17 each), `Slashes`(9 PE + 3 Beam), `Pierce`(8), `Sword`, `Spear`, `Bow`.
- Impact/explosion: `WaterImpact`(31), `NoteImpact`(18), `Orange Explosion`(14), `Pastel Explosion`(14), `Fast Cut Particle`, `Death effect`(8).
- Aura/ground: `StarFloorAura`(11), `PinkBlueAura`(15), `Orbs`(27), `TargetCircle`(39), `Constellation`(15), `Gravity`(28), `Space`(11),
  `Halloween`(24), `Emerald Colouring`(27), recolour sets `Blue1/Green1/Orange/Purple1`(14 each).
- Summon/spawn: `Spawn`(5), `SpawnVFX`(8), `Astral Copy`(31), `Tengen`(82, a rig with 80 emitters).
- Projectiles: `IceBullet`/`FireBullet`(33 + trail), `Lightning Projectile`(22 + trail), `Space projectile`(10 + trail), `Old Fireball`(17),
  `Note1Mini`/`Note2Mini`(38 + trail), `IceGun`(46 + 8 Beam), `FireGun`(47), `Stars`(24 + 9 Beam), `BEAM (DRAG ME AROUND)`(1 PE + 2 Trail).
- Classic one-emitter demos (3 copies each, 1-12 emitters): Fire, Water, Sparkles, Hearts, Blood, Steam, Sparks, Smoke, Leaves, Bubbles,
  Confetti, Stars, Zap, Rain/Snow/Robux clouds, Slimey, Acid, Black hole, SSJ.
- 16 `Tool` weapons with VFX: 12 "Mage Throwing/Mage Light ..." spell tools, `Rainbow Star Periastron` (see 2.9).

`VFX/vfx` (named anime moves, [decoded]): FREE VFX x2, FLAME PILLAR FREE VFX, Suna Spikes, WheelPart, Fire fist, FireVortexVFX,
WindAwakening, Cero_FREE (16 Beams), ZankaNoTachi, BANKAI FULL, itemVFX, AuraVFX, SasukeCurseAura, DarknessBallPart.
`VFX/Folder` has ~145 effects, many named: SSJ/SSJ2/SSJ3/SSJCharge/SSJGCharge/Kaioken(x4,x20)/Mystic/Omni/Pure Majin (transformation auras),
BasicHit, Hit, Hit Effect [Kit], Parry burst, parry, blocked, Block, Block Break Genshin pack, guard break, Punch/HEAVY Punch Genshin Pack,
Slash Genshin Pack, Pheonix Slash/Punch, Light Slash, circleslash, Outer Crescent x5, Hiken (16 Beams), GigChain, GiganticCrush, HealAoe,
FireballJutsu, Jajanken Rock/Paper/Scissors, Tech Sphere x2, Silva orbs2 x2, DarkOrbSkill (36 Beams), Dark Hole, Normal Light Beam,
Light Beam (92 meshes), Meteor/Meteor Spawn, Electrocuted x2, Pull, Diable Jambe, Buso, Dragon, "ice spike" (38 meshes), IceBirdOld.

### 1.3 Reference packs inside `SteaveTech MaterialService Texture Pack V1.6/Particle Pack` [decoded]
This folder is a material pack plus particle packs (the `---- Indoor/Outdoor/Building/Other ----` folders are materials, not VFX).
- **The Golden Particle Pack** (141 PE, 21 Beam): `Big`(5: Explosion-01, Tornado-01, Ball-01, Lighting-01, Big-Crack-01), `Anime`(36 packs, see
  below), `Beams`(Waterfall-01, Wind-01, Lava-01), `Auras`(Fire-Aura-01, Water-Aura-01, RNG-Aura-01/02/03), `Heads`(Glowing-Eyes, Angry,
  Surprised x2, Confused, Flamming-Eyes), plus a `Particle Storage` model (26 children). **Best organised, best match for anime.**
  `Anime` list: Charge-01, Blood-01/02, Blood-Punch-01, Smoke-01 x2, Slashes-01, Slash-01, Slash-Impact-01, Fire-01/02/03, Fire-Slash-01,
  Water-01/02, Wind-01/02, Lighting-01/02/03, ForceField-01, ForceField-Break-01, Shield-01, Shield-Break-01, Shiny-01, Crack-01, Shoot-01,
  Punch-01/02/03, Portal-01, Portal-Enter-01, Stars-01, Splash-01, Realistic-Explosion-01, Flamethrower-01.
- **PARTICLE PACK by ReiAkaris** (127 PE): `BASE` 8 numbered categories (01 FLAMES 6, 02 WATER 7, 03 ELECTRICAL 9, 04 BLOOD 5, 05 SMOKE 6,
  06 CUTS & ARCS 6, 07 STRIKES & EFFECTS 5, 08 MISC 12: poison, treasure, shiny, orb, charge, shock bubble, electric orb, holiness, power) and
  `PACKS` (01/02 Explosion, 03/04 Black hole, 05/06 Lightning strike, 07/08 Portal).
- "Particle Pack (Water Based)" 22 PE; "Particles" folder 71 PE and model 214 PE (Spark, Nebula, Spirals, Electricity, Smoke, Stars,
  StormCloud...); "POF:RE AURA: Blue Heat" (31 PE + 4 Beam, R6 rig).
- A 13-category **texture catalogue** (Sparkles, Smoke/Blurry, Rays, Slashes, Fires/Flames, Electric, Swirls, Sparks/Streaks, Circular,
  Runes, Other, Gunfire, Splatters): 355 Parts, 212 Decals, 130 Textures, 13 labelled SurfaceGuis, **no emitters**. [inferred] a lookup
  sheet where the flipbook/sprite textures are previewed and labelled.

## 2. Effect families

Common to all families: parent is mostly a **Part** (3,169 emitters), an **Attachment** (2,733) or a **MeshPart** (2,474) [decoded].
Emitter parts are usually Anchored, CanCollide-off, mostly Plastic/Neon material (Part.Size could not be decoded, see 6).

### 2.1 Slash / melee cut (anime) - `Slash Example`, `Slash`, `Slash1`, `BackwardsSlash`, `Slashes`, `Pierce`, Golden `Slashes-01`
Classes: one Part, 8 Attachments, 32 emitters, 1 PointLight (Slash Example); Slash/Slash1/BackwardsSlash are 17 emitters + 1 light, 3 near-identical
copies that differ only in lifetime and angle. Key emitters (Slash Example) [decoded]:
- `Slash1Main/Slash2Main/Slash3Main/final`: tex `13674360091`, **4x4 flipbook**, Orientation **VelocityPerpendicular** (lies flat on the
  slash plane), Size 10-12.5 constant, Lifetime 0.15-0.41, `RotSpeed` 100-300, Rate 20 but really driven by `EmitCount` (see 3.1),
  colour `5555ff`/`aaaaff`, Transparency `1 -> 0 at 0.12 -> 0 at 0.5 -> 1`.
- `Slice1-4`: tex `7845168136`, VelocityParallel, Size 5.25 -> 0, Lifetime 0.3-0.5, **LightEmission 1**, **LockedToPart true**, Speed 0-35, Drag 2.
- `specs/specs2`: tex `13676697224` / `13683892970` (2x2 flipbooks), VelocityParallel, Speed 0-100, **Drag 4-14**, RotSpeed 200, Size 0.8 -> 0.
- `star`(`13675402560`, Size 1 -> 4.25 -> 0, ZOffset 4), `bubble`(`13675373197`, 4x4, Size 0 -> 10 in 0.45 s), `slash hit`(`13684001601`, FaceCam).
- Light: PointLight `5555ff`, Brightness 1.82, Range 21.
Timing from EmitDelay (4-hit combo): bubble/star at 0.0, specs 0.1, hits at **0.30 / 0.50 / 0.70 / 0.90 s**, finisher count 20-40 at 0.9-0.97 [decoded].
Orange variant (`Slash`): `Glowing Bezier Line` (tex `16056965573`, 4x4, VelocityParallel, Size 0.53 -> 0, Drag 3, Acceleration y -3.3),
`Blob 2`, `Basic Blurry Spec` (`77024587778878`, Size 6.6 -> 9.2, ZOffset 6), `Dark Blue Slash`(`132395520838872`, 4x4, VelocityPerpendicular,
Lifetime 0.2-0.3, Transparency 0 until 0.87). `Slashes` adds 3 Beams (tex `112629787601025`, Width 6 -> 2, Segments 500, CurveSize -3/9) [decoded].
Golden `Slashes-01`: `Slashes1` tex `10927170198`, RotSpeed 1250, Drag 15, **LightEmission -5** (negative values appear 776 times; meaning
unverified), `SlashesCrack` (black, Size 2, Lifetime 0.1), `Wind1` Size 0 -> 10 [decoded].

### 2.2 Ribbon trails - `Best Quality Slash VFX.rbxm`, `BEAM (DRAG ME AROUND)`, `Space/Lightning Projectile`
Trail class: Lifetime 1.0, MinLength 0.1-0.11, `WidthScale 1 -> 0.56 at 0.79 -> 0` (every trail in the rbxm shares this taper), LightEmission 0 or 1,
TextureMode 0, FaceCamera false, Transparency 0 constant; 8 distinct trail textures (`18919601682`, `18227878318`, `18227822694`,
`18568378162`, `18734775448`, `18734793824`, `18921149454`, `12251459424`). Typical pair: 2-6 Trails per Part, each on its own
Attachment pair (Attachment0/1 references not decoded; **[inferred]** from 2 Attachments per Trail and the names). Head particles ride on the same part:
`flare` tex `13189667061` Size 0 -> 14.6, Rate 3, LockedToPart; `smoke` (`18326864825`, Speed 10.5, Drag 5); `sparks1`, `centrefire` (8x8 flipbook,
LightEmission 1, Rate 100), `stars` (Speed up to 490, Drag 57). Orange fire trail adds `Fire1` with **Acceleration y +15** and
Lifetime 1.6. Purple trail adds a 0.1-0.3 s `Glow`/`Flare1/2` stack (Size 4-8, LightEmission 1, LockedToPart) [decoded].
`BEAM (DRAG ME AROUND)`: 2 Trails (`113083314207224` life 0.9, width 0 -> 0.265 at 0.54 -> 0; `112629787601025` life 0.7, LE 0.5) + one `Basic Blurry Spec` head, colour `5364ff -> 2c25ff` [decoded].

### 2.3 Beam / laser - `VFX/vfx/Cero_FREE`, `DarkOrbSkill`, `Hiken`, `GigChain`, `Light Beam`, Golden `Beams`, `Jajanken`
- Beams: 653 total; Segments 10 (263), 50 (208), 100 (93), 200+ (48); LightEmission 1 on 301; FaceCamera false on 346 / true on 307; `TextureSpeed` 0-3.
- `Cero_FREE`: 16 Beams on 17 Attachments + 10 emitters. Red beams Width0/1 = 10, tex `10526987890`, Segments 10, TextureSpeed 3, TextureLength 0.875,
  CurveSize0/1 = 5/-5 (S-curved), Transparency `1 -> 0.75 at 0.14 -> 0.74 at 0.8 -> 1`; a black core layer (tex `12240252334`, Width 5, LE 0) stacks under it.
- `DarkOrbSkill`: 36 Beams Width 25, **Segments 100**, tex `5406968633`, TextureSpeed 2, CurveSize +-45, Transparency 0.6, LE 0.8, red `fb0007`,
  PointLight Range 60 Brightness 3, 5 MeshParts, 7 emitters [decoded].
- `Light Beam`: **92 MeshParts** (meshes `662586858`, `514529158`, Neon, Transparency 0 / 0.5 / 0.7 layered shells) + a 9-emitter star field.
- Golden `Lava-01` beam: 3 Beams Width 1-1.5, FaceCamera true, Segments 14, TextureSpeed 2, plus 4 emitters (Rate 200, Drag 5-10) at start and end Attachments.
- Layer rule seen everywhere: **2-3 beams of the same path with different widths, a dark core and a bright shell**, not one beam [decoded].

### 2.4 Aura (body aura) - `VFX/Aura` x many, `AuraVFX`, `SasukeCurseAura`, Golden `Auras`, `PinkBlueAura`, `StarFloorAura`, SSJ/Kaioken
- About 20 unnamed/"Aura" models in `VFX` are **R6 dummies** (Head, Torso, Left/Right Arm/Leg, HumanoidRootPart, Humanoid, a **Highlight**) with 1-6
  emitters per limb, 7-12 emitters total (one has 441 emitters across 63 per body part). Torso carries the most Attachments (14-20) [decoded].
- Typical aura emitter: `LockedToPart true`, LightEmission 1, Speed 0.001-0.25 (the sprite sits, it does not fly), `Orientation VelocityPerpendicular`
  for the swirl discs, `RotSpeed +-100..1000`, Lifetime 1-1.4, Transparency `1 -> 0 at 0.4 -> 0 at 0.6 -> 1` (fade in/out), Size ramps 0.2 -> 0.375
  (body-scale values), ZOffset 1-2, LightInfluence 1 on some. Layers: `Swirl/Swirl2/Swirl3` (`7833655167`, `8719522623`, `10717728332`, counter-rotating),
  `Glow2` (`7451746284`), core `1075864321`, then `Basic Blurry Spec` `77024587778878` [decoded].
- Golden `Fire-Aura-01`/`Water-Aura-01`: 6 emitters, 1 per limb, Head has 7 children, Torso 14. `RNG-Aura-01/02/03` use a single HumanoidRootPart with
  3-6 emitters + 2-6 Beams (`Circle` Rate 1.5 Size 0 -> 2.5, `Stars` Rate 15 Speed 4, 2 Beams Width 0.5 -> 5 TextureSpeed 3 FaceCamera, LE 1) [decoded].
- `PinkBlueAura`: 15 emitters, 2 PointLights (`63a1ff` Range 11, `ee9bff` Range 8), `Fireflies 2` (`87790026409442`, **8x8 flipbook**), `Fire55`
  (`17062535921`, 4x4, **FaceCameraWorldUp**, Size 5-6, Lifetime 2), `Mirrored Shockwave`, `Wiggly Ball` (Rate 16, Size 0.25 -> 0) [decoded].
- `StarFloorAura`: ground aura; `Basic Blurry Spec` with **Shape Cylinder, ShapeStyle Surface**, VelocityPerpendicular, Rate 60, Size 2.8-4.3; one-shot
  `Basic Hit`, `Fast spiky wave` (Size 14-18, Lifetime 1-2.4), `InstantStar`/`thick ring`/`Smooth Circle` Size 10, Lifetime 2; PointLight Brightness 5 Range 20 [decoded].
- Transformation auras (`SSJ..SSJ3`, `Kaioken`, `Mystic`, `Omni`): Part + 3-14 emitters + 1 PointLight, `SSJCharge` and `SSJGCharge` have 11 each.

### 2.5 Orbs / energy balls - `Orbs`, `Silva orbs2`, `Tech Sphere`, `DarkOrbSkill`, Golden `Ball-01`, `DarknessBallPart`
`Orbs` (27 PE, 3 PointLights `0066ff` Brightness 3 Range 9) is **3 coloured orbs** (blue `456dff`, green `60ff3c`, ...), each ~9 emitters: `Fire55`
(4x4, FaceCameraWorldUp, Size 4, Lifetime 0.6-1.1, ZOffset -3), `Flare240New` (RotSpeed 90), `Foggy Circle Overlay` (4x4, Size 2.6 -> 3.2),
`Spec19` (`16879789169`, Size 13, Lifetime 2.2), two `Circle` rings, `Chrome Plus` sparkle (Rate 10, Speed 0.5-3). All Rates 1-4 [decoded].
`Silva orbs2`: 11 Parts, 16 emitters; `Bolts` (`5511887359`, Lifetime 0.1, 29/s, RotSpeed +-75, 4.5 Size) and `Core`. `Tech Sphere`: 2 MeshParts
(`Force Field` mesh `90782182`, `Bubble` `5358425517`, material 1584) + 2 Beams (`1315202524`, Width 5, Segments 20, CurveSize +-10) + `Blue Ring`/`Gold Ring`
(`4609193944`, Size 3-6 -> 6-11, RotSpeed +-200, VelocityPerpendicular) [decoded].

### 2.6 Impact / explosion / hit - `Orange Explosion`, `Pastel Explosion`, `WaterImpact`, `Hit Effect [Kit]`, `BasicHit`, `Parry burst`, Golden `Explosion-01`, `Realistic-Explosion-01`
- `Orange Explosion` (14 PE, one Attachment, no light) [decoded]: `Spec1` tex `16878181512` Rate 15, **Speed 35-50, Drag 15, Acceleration y -6**, Size `0 -> 0.31 at 0.13 -> 0`,
  Lifetime 0.4-0.8; `Impact40` Size 5, Lifetime **0.025**; `Swirls15` (Size 0 -> 5, RotSpeed 100-500); `Star12` Size 7 -> 0 ZOffset 3; `Spec19` Size 26, Transparency `1 -> 0.6 at 0.12 -> 1`;
  `fine-smoke1` Speed 10-35; layers separated by **ZOffset -1 .. +3**. EmitCounts: Spec 20 (delay 0.05), Impact 3, Swirls 5, Star 1.
- `WaterImpact`: 31 emitters, PointLight Brightness 9; each sprite emitted **twice** (once LightEmission 1 and once 0, ZOffset +-0.05) = additive glow over a normal-blend body; 8x8 flipbooks `Water27`/`Water50`; droplets `Water10`/`Spec25` Speed 20-30 Acceleration y -6 [decoded].
- Golden `Explosion-01` (Big): `Fire1-3` 4x4 Size 10.7 -> 12.7 Lifetime 0.5, `Specks1` Rate 250 Speed 30 RotSpeed +-700, `SmokeDark1` Size 13.5 -> 27 Lifetime 2-4 colour `000000` LE 0.5.
- `Hit Effect [Kit]` (26 PE, 6 PointLights) and `BasicHit` (19 PE) are the older (2018-2020 era) layered type: `Main Spark`, `Glow`, `Shockwave` (Size 0 -> 10), `Ring`,
  Rate 1-2.5 with Lifetime 0.35-2; its textures are `rbxgameasset://Images/...` (not portable, see section 4) [decoded].

### 2.7 Ground burst / telegraph / shockwave - `TargetCircle`, `StarFloorAura`, `Gravity`, `GiganticCrush`, Golden `Big-Crack-01`, `Crack-01`
`TargetCircle` (39 PE, 1 light) is the best ground marker: `Ground15` tex `91578195629955` **8x8 flipbook**, VelocityPerpendicular, Size 15 and 27, Lifetime 1.3-1.8, ZOffset -0.055;
`Noisy Fading Crescent` (4x4, RotSpeed +-30, Size 10-17); `Impact432` 23 Size Lifetime 0.1; billboard `Impact156/346`, `Rainbow5/6` (Size 20-31, Lifetime 1.5-3, ZOffset 2-5); `Constellation Spec 2`
(Speed 35-65, Drag 5, Acceleration y -5). Colour `5c7fff` throughout (one tint, recolourable) [decoded].
`Big-Crack-01`: `Fire1`/`Ash1` 4x4 **Shape Box, ShapeStyle Surface**, Rate 250, Speed 30-50, Size `0 -> 3.45 at 0.46 -> 0`; `Impact1/2` Size 12/20 VelocityPerpendicular [decoded].
`GiganticCrush`: 14 emitters, `Lines` Rate **2000** Speed 25 Acceleration x -300 (speed lines pulled to a point), VelocityParallel, LightInfluence 10 [decoded].

### 2.7b Charge-up / transformation - `SSJCharge`, `Charge-01`, `WindAwakening`, `Kaioken`, `FLAME PILLAR FREE VFX`, `FireVortexVFX`, `Pull`
`SSJCharge` (11 PE, 1 light) [decoded]: 4 `Lines` emitters (tex `6682535486`, VelocityParallel, Speed 119-142, Drag 12.5, Acceleration +-101 on each axis so lines converge from
4 sides), `Flare` Size 23.7 -> 44.5 grey `9e9e9e`, `Wind1` Size 0 -> 11.9 RotSpeed 700 (VelocityPerpendicular), `Extra'sgood`. Golden `Charge-01`: `Core1` Rate 150 + `Energy1/2` (4x4, Size 3.69 -> 1.13 =
**shrinking inward**), attribute `EmitDuration 0.5`. `FLAME PILLAR`: 7 PE Rate 100-400, Speed 70-125, Acceleration y +90, RotSpeed +-360, a black smoke layer + red `ff1100 -> ff0000` flame layer + 2 ground discs (Rate 0.25 Lifetime 6-7).
`FireVortexVFX`: 5 PE, RotSpeed +-360 and 240, all LE 1.

### 2.8 Summon / spawn / death / portal - `Spawn`, `SpawnVFX`, `Death effect`, `Astral Copy`, Golden `Portal-01`, `Portal-Enter-01`, ReiAkaris `07/08 PORTAL`
- `Spawn` (5 PE, light `596aff` Brightness 3 Range 6): `Rotating Star` (4x4, **Shape Sphere**, Speed 10-20, Drag 10, Acceleration y -3.5), `Slightly Rounded Star`, `Circle4` (Size 2.7 -> 5.4), `Basic Blurry Spec`; all LockedToPart, ZOffset 4-5. EmitCount 1-2 each [decoded].
- `Death effect` (8 PE): sparks `Spec27` Rate 10 Acceleration y +4 (rise), `Spec7` 8x8 flipbook, `Flare24New`, `Ground23`/`Spec19` flash Lifetime **0.05-0.1** [decoded].
- `Astral Copy` (31 PE, 3 Attachments): tex stacks `Impact30/471/40` Size 27.3 -> 0, `Smoke33` x many (4x4, Speed 5-55, Drag 5.5), colour `f8ff74 -> 382aff` yellow to blue [decoded].
- Golden `Portal-Enter-01`: `PortalOutline` (RotSpeed 1000, Size 2.48 -> 0), `PortalLines` (Speed 15, VelocityParallel), `PortalSuck` (Size 5.5 -> 2.1, RotSpeed 500), `Portal` black core; attribute EmitCount 10, EmitDelay 0.1 [decoded].

### 2.9 Shield / block / guard - `Buso`, `Block`, `Blocked`, `Block Break Genshin pack`, Golden `Shield-01`, `Shield-Break-01`, `ForceField-01`, `Tech Sphere`
- Golden `Shield-01`: 2 emitters, Rate 1.5, Lifetime 1, `8b83ff`, LockedToPart, Size 2.18 -> 5.87 and 3 flat; `Shield-Break-01`: `Shockwave` (4x4, Size 0 -> 5.4), 2 spark layers Rate 100-150, Speed 10-15, Drag 1, Lifetime 0.2-0.5 [decoded].
- `Block`: `Lines` Rate **300**, Acceleration y -50, orange `ff4000`, 6 `Parti1-6` flash sprites Lifetime 0.45 each, Rate ~1, LE 1. `Buso`: 1 mesh (id `11442510`, material 1568), 5 Beams FaceCamera, Width 0.5 -> 2.5, purple `6600ff` + a black outline beam, 3 emitters, small light [decoded].

### 2.10 Projectiles (anime magic) - `Lightning Projectile`, `Space projectile`, `IceBullet`, `FireBullet`, `Note*Mini`, `IceGun`, `FireGun`, Mage tools
`Lightning Projectile` (22 PE, 1 Trail, 4 Attachments named **Follow, Top, Bottom, Impact**, 1 light): in-flight emitters on `Follow`, trail between `Top` and `Bottom`, burst on `Impact` (16 emitters) [decoded]. All emitters Rate 0 with
EmitCount (e.g. `Lightning24` 50, `Spec1` 25, `Flares1` 1) [decoded]. 12 Mage tools are classic Roblox spell tools (Handle + RemoteEvent, Server/Client/Projectile scripts, Throw animation), see 2.11.

### 2.11 Scripted items
- 16 `Emit` scripts: `while true do emitter:Clear(); emitter:Emit(N); wait(1) end` (N = 1-25) loop a burst once a second on a few Genshin-pack emitters [decoded].
- 16 `Sphere` spinners: `while true do part.CFrame *= CFrame.fromEulerAnglesXYZ(0,0.05,0); wait() end` and similar `SpinScript` on auras [decoded].
- `Particle5` Emit script writes a `Size = NumberSequence.new{...(0,0),(0.1,5),(0.2,15),(0.4,20),(1,25)}` then `Enabled=false` = scripted expanding shockwave [decoded].
- `Fire_Effect`: pulses `PointLight.Range` +-1 at 1 ms steps (flicker). `Pixelate_Particle`: forever copies BrickColor to emitter Color. `SSJ Particle`: cycles `Texture` through 4 asset ids every 0.025 s (manual flipbook).
- Ripple/splash (`RippleScript`, `SplashParticles`, `GrowScript`): on Touched, spawns an anchored invisible Part with cloned emitters + a SpecialMesh whose `Scale` grows `Vector3.new(i*.2,1,i*.2)+(1,0,1)` over 7-30 frames, Decal transparency fades 0.1 -> 0.75 -> 1, then `:remove()` [decoded].
- `Rainbow Star Periastron` Tool (54 PE, 9 Trails, 43 scripts, 30 KB `Server`): 7 key-bound abilities (Q beam, F supernova, G beams, C comet, V buff, E molten, T forcefield), TweenService colour-cycling lights (`TweenInfo.new(1,Linear,In,0,false,.5)` over a colour list), `Debris:AddItem`
  cleanup (44 scripts use Debris/AddItem), RegionModule (23 KB), damage/vaporize scripts. Gameplay-heavy; reusable pieces: light colour cycle, shard lifetime (`delay(7, Destroy)`).
- `Model` x3 (StarterGui/StarterPack/ReplicatedStorage): **Power Up** (T key -> RemoteEvent `PowerUp`) with the Crazyman32 **CameraShaker** (presets Bump, Explosion, BigExplosion, ReallyBigExplosion, Impact, BigBump, RoughDriving, Vibration, HandheldCamera), 51 emitters + 63 Beams [decoded].
- `On death explode` (Tie Zombiee) sets an Explosion with a huge BlastRadius; irrelevant, destructive [decoded].
- `Animals`: 46 animated creature rigs (KeyframeSequences idle/walk/fly, Bones, Motor6D). Emitters sit on `LW1-4/RW1-4` wing parts (up to 24 each), body `Main` and `LuckyTorso`. Attribute `ParticleType` = Idle (1,040) / Walk (13) [decoded] so an external runtime switches emitter sets by animation state [inferred]. Named emitters inside include `Shockwave twice`, `Breaking Returning AOE`, `Energy Esque`, `Deepfried Energy`, `Pixel Burst`, `Stylized Smoke Circle`, `FlameAura`.

## 3. Construction patterns (rules a VFX agent can follow)

### 3.1 Data-driven emission by attributes (the most important workflow) [decoded + inferred]
2,344 emitters carry Number attributes **`EmitCount`** (0-40; 0 = continuous, 1/2/10/15/20/25/35 most common), 1,671 carry **`EmitDelay`**
(0-0.97 s, hundreds at 0.05/0.1/0.15/0.3/0.5), 133 carry **`EmitDuration`** (seconds an emitter stays enabled). 1,053 carry String `ParticleType` ("Idle"/"Walk").
No script in either file reads them: they are read by an **external module** (the creator's runtime), so the library alone is a data pack [inferred; the contract below is the standard "EmitCount/EmitDelay" convention].
Rule: author emitters with `Rate = 0` (289 of them) or tiny Rate (1,612 emitters have Rate <= 3) so they emit nothing on their own, then play them with
`for each emitter: task.delay(attr.EmitDelay or 0, function() emitter:Emit(attr.EmitCount) end)`; if `EmitDuration > 0` set `Enabled=true` then false after that time [inferred].
Slash Example above shows how one effect is a **timeline** purely from delays.

### 3.2 Layering [decoded]
- An effect = **8-40 small emitters** of one colour family, not one big emitter (median 6 per unit, up to 47). Each emitter has one job (glow, flash ring, specks, smoke, swirl, line) named for that job: top emitter names are `Spec`, `Water`, `aura`, `Smoke`, `Glow`, `Star`, `Galaxy`, `Swirl`, `lightning`, `Fire`, `Pixel Burst`, `Dust`, `Impact`, `Shockwave`, `Shard`, `Bolts`, `Lines`, `Blob`, `Basic Blurry Spec`.
- The same sprite is often emitted **twice**: LightEmission 1 (additive glow) and 0 (solid body), ZOffset differing by 0.05-0.1 (e.g. WaterImpact `Water27`).
- Depth order by **ZOffset** (5,763 of 8,431 set; typical range -3..+6): flash/glow highest, smoke lowest. This is what makes layered billboards read cleanly.
- One colour family per effect: all emitters share one hue (e.g. `5c7fff`) or a 2-stop gradient (`ffb050 -> ff7920`, `5364ff -> 2c25ff`), with white/near-white only for core flashes; additive + dark shell for contrast (`000000` smoke at LE 0-0.5 under bright specks).
- Recolour sets (`Blue1/Green1/Orange/Purple1`, `Pastel Explosion` vs `Orange Explosion`) differ only in the Color sequence; Color is the single knob [decoded/inferred].

### 3.3 Emitter settings fingerprint of the look (8,431 emitters) [decoded]
- Lifetime max: median 1.0 s, 75% <= 1.25 s, 90% <= 2.0 s. Bursts 0.05-0.5 s, auras 1-2.2 s, ground markers 1.3-3 s.
- Rate: median 15, 90% <= 100 (most "burst" parts <= 3). Speed max: median 0.12 (static sprites), 75% <= 7, 90% <= 24; fast spec layers 35-100 with Drag 5-15.
- Size max: median 1.06, 75% <= 2.7, 90% <= 7; background flashes/circles 10-40. Size is almost always a **multi-key sequence** (3,617 have >2 keys); typical 0 -> peak at 0.1-0.2 -> 0.
- LightEmission: 4,913 above 0, 3,169 at 1 or more (additive). Many stylised emitters use **values outside 0..1** (776 negative, 231 at -2, 206 at -3, also -5); semantics unverified.
- Flipbooks: layout 0 (none) 5,223, 4x4 2,574, 8x8 547, 2x2 87. Flipbook mode used = Loop (0) or One-shot (1) in the trail rbxm. Hit/impact/smoke/water/fire sprites are 4x4 or 8x8.
- Orientation: FaceCamera 6,470; VelocityPerpendicular 770 (ground discs, flat slash planes, rings); VelocityParallel 1,043 (streaks/sparks/lines); FaceCameraWorldUp 148 (fire, upright tongues).
- Shape: Box 8,107, Sphere 278 (bursts/summon), Disc 39, Cylinder 7 (ground aura); ShapeStyle Surface only 45. ShapeInOut Outward 8,312, InAndOut 92, Inward 27.
- LockedToPart true 4,712 of 8,431: **locked for anything that must follow (auras, charge, slash heads), free for debris/smoke/sparks that should stay in world**. EmissionDirection mostly Top (7,455) with a few Front/Back/Bottom.
- Drag is the shaping tool for sparks: median 0, 75% 3, 90% 6; burst specs use 5-15 with Speed 35-50 and `Acceleration y -6` so they fall.
- Transparency sequence is the fade-in/out: `1 -> 0 at 0.1-0.2 -> 0 at 0.7-0.8 -> 1` (flat plateau) for glows/auras; `0 -> 1` linear for sparks.
- LightInfluence 0 for 7,129 of 8,431 (unlit). TimeScale/Squash/VelocityInheritance/Brightness are untouched defaults [decoded].

### 3.4 Attachment and part usage [decoded]
- 4,159 Attachments; 4,114 are `Visible=false`. Emitters sit on a named Attachment (`Main`, `MIDDLE`, `Impact`, `Follow`, `Top`/`Bottom`, `Start`/`End`, `EyeL`/`EyeR`, `Circle`) so one Part holds several emission points; the Part itself is Transparency 0.5-1 (662 Transparency 1, 341 Transparency 0, 129 at 0.5), Anchored 696 of 1,256.
- Projectile convention: `Follow` (in flight), `Top`/`Bottom` (trail endpoints), `Impact` (burst on hit) [decoded names, role inferred].
- Beams use `Start`/`End` Attachment pairs; Beam position is driven by moving those Attachments, with Segments 10-100 for smoothness and CurveSize to bow it.
- Body effects attach to the **character's Humanoid parts** (per-limb emitters) rather than one big emitter.

### 3.5 Timing, cleanup, scaling [decoded unless noted]
- **Cleanup**: effects in the file carry no destroy logic except Tool scripts (`Debris:AddItem`, `delay(n, Destroy)`, `task.delay`). Short burst lifetimes (0.05-0.5 s) mean emitters finish on their own; the ripple script `:remove()`s its Part. A dice game should `Debris:AddItem(effectPart, maxLifetime + maxEmitDelay + 0.2)` [inferred].
- **Timing**: hits at 0.1-0.3 s spacing; finishers 0.9 s; impact flash Lifetime 0.025-0.1; spawn/impact 0.4-1.0 s total; ground marker 1.3-3 s; auras loop (lifetimes 1-2.2 s).
- **Scale**: no scale attribute or script. Size sequences are absolute studs; a scaler must multiply Size keypoints, `Speed`, `Acceleration` and PointLight `Range` together (Attachment attribute `Size` (Vector3-like, 325 instances) exists but its use is unknown) [inferred]. Effects here are huge (Size 10-40) because they target a ~5-stud character from a distance; dice (2.5 studs) need roughly x0.3-0.5 [inferred].
- **Lights**: 215 PointLights (Brightness median 2.86, Range median 9, 178 without Shadows); used on the strongest effects only, one per effect. Flicker/colour-cycle by script (`Fire_Effect`, `Rainbow LightFade`). Mobile budget suggests skipping on Low [inferred].
- **Meshes**: used for solid shapes (shockwave ring `92588061`, force-field sphere `90782182`, light beam shell `514529158`, `662586858`), always Neon material (288) or ForceField (1584) with Transparency 0-0.7, layered in shells (0, 0.5, 0.7) [decoded].
- **Highlight** (14 instances) is used on aura dummies for rim glow [decoded].

## 4. External asset ids [decoded]

Forms: `rbxassetid://N` (6,882 emitter textures), `http://www.roblox.com/asset/?id=N` (1,446), built-in `rbxasset://textures/particles/*.dds` (smoke_main 47, sparkles_main 16, fire_sparks_main 6),
and 10 `rbxgameasset://Images/Hiteffect Center Test N` (game-specific, cannot load elsewhere). Counts of **distinct ids** in the big file: ParticleEmitter textures 1,538 (8,430 uses),
Beam 167 (653), Trail 10 (26), MeshPart MeshId 1,749 (2,923), SpecialMesh 5, Decal 1,666, Animation 10. The Slash rbxm uses 36 ids (28 emitter, 8 trail); 8 are also in the big file.

**Particle textures (top 40 by use):** `16878181512`(242, "Spec1" round spec) `16879797476`(149) `15057892718`(136) `5789352409`(67) `243664672`(60) `13795988483`(59) `113678423988783`(57) `11446801985`(55)
`10953167939`(55) `10000680816`(55) `5407030718`(52) `17062452122`(49, Star12) `17391818367`(48, Star102) `4509687978`(47) `16879789169`(46, Spec19 flash) `16865844052`(46) `1084996976`(45) `5511887359`(44, Bolts)
`134660140543497`(44) `7451746284`(43, Glow2) `867619398`(42) `6954174382`(42) `7216854591`(42) `10716751908` `10716752960` `8187308066` `7451831540` `7833655167` `8719522623` `10717728332` `14004161351` (all 42) `14817845631`(41)
`106157690415710`(39) `16865869553`(38) `77024587778878`(37, Basic Blurry Spec) `13271148125`(36, Blob) `16867537263`(36) `714126682`(35) `17510992903`(35).
**Anime-relevant named ones:** slash flipbook `13674360091`; slash specs `13676697224` `13683892970` `13676340630`; slice `7845168136`; Bezier line `16056965573`; slash hit `13684001601`; star `13675402560`; bubble `13675373197`; dark slash `132395520838872`; ground flipbook `91578195629955`; water 8x8 `16866055035` `76951334461630`; fire 4x4 `17062535921` `13818306392` `11395118687`; portal `16953324078` `16953209220` `16951208736`; shield `17086075673` `17086063752`; energy flipbook `15041986460` `15041986621`.
**Trail textures (all 10 in the big file):** `6553078896`(6) `17476697388`(6) `165424187`(4) `113083314207224`(2) `112629787601025`(2) `83108983635987`(2) `4718897358` `4718897173` `14543379496` `5155825850`; Slash rbxm: `18919601682` `18227878318` `18227822694` `18568378162` `18734775448` `18734793824` `18921149454` `12251459424`.
**Beam textures (top):** `1277447946`(56) `3693756254`(54) `6444655780`(26) `5511893461`(24) `10526987890`(22, Cero red) `506441968`(20) `2382169232`(19) `12240252334`(17, black core) `3029306948`(16) `6706234595`(16) `6262372113`(15) `6333489569`(13) `6234354298`(13) `5406968633`(12, DarkOrb) `112629787601025`, `1315202524` (Tech Sphere), `12781780964`/`12781828706`/`12781800668` (Golden beams).
**Meshes (top):** `662586858`(62, light shell) `514529158`(54, dark/light beam shell) `3658052791`(52) `3658054267`(44) `3658051060` `3658054886` `3658053947` `2836527412`(32) `6428829616`(24) `1699715537..1699715652` (ice-spike set, 19 each), `92588061` shockwave ring, `90782182` force-field sphere, `5358425517` bubble, `11442510` (Buso), SpecialMesh `6824059098`(10).
**Animation:** `207107855`(7), `74813494`(4), `54611484`, `54432537`, `63718551`, `2410679501`, `2441858691`, `2443689022`, `101070520`, `2648017520` (classic tool throw/slash animations).
**Sounds:** only `rbxassetid://3120909354` and `rbxassetid://9057675920` (2 Sound instances) plus script-referenced `10548108` (splash), `11113679` (5 uses) and tool sounds. **No audio pack** in the library.
Decal texture `14049239712` is used 1,377 times (a repeated decal on the Animals rigs); other Decal/SurfaceAppearance/MaterialVariant ids are material-pack assets, not VFX.

**Loadability caveat [unverified]:** whether any of these ids load in another game depends on who owns the asset and its permissions. Many were uploaded by third-party creators (artists named in attributes: Zonito x11, Cruffle, Tornadox, Purpl3, Kreyium, Thawux), so they can fail in this game or be removed. Test each id in the game before relying on it; re-upload to group `33284082` (needs the original image file) is the safe path. `rbxgameasset://` ids cannot load at all outside their original place.

## 5. Ranked: the 15 most useful effects for an anime-style dice tower defense

Paths are under `Workspace` in `A Ton Of VFX.rbxl` unless noted. "GPP" = `SteaveTech MaterialService Texture Pack V1.6/Particle Pack/The Golden Particle Pack`.

| # | Effect | Use | Path | Why |
|---|---|---|---|---|
| 1 | Slash Example | slash (4-hit combo) | `Slash Example` | 32 emitters, 4 timed hits by EmitDelay, 4x4 flipbook slash discs, blue/violet, light. The best anime slash and a ready timeline |
| 2 | Orbs | orbiting/charged orbs, aura | `Orbs` | 3 recolourable orbs, ~9 emitters each, 3 lights, low rates |
| 3 | StarFloorAura | ground aura / merge | `StarFloorAura` | Cylinder-surface emitter + one-shot rings, one colour pair |
| 4 | TargetCircle | ground burst, telegraph, range ring | `TargetCircle` | 8x8 flipbook ground disc + crescents + billboard flashes; one tint |
| 5 | Orange Explosion / Pastel Explosion | impact, boss hit | `Orange Explosion`, `Pastel Explosion` | 14 emitters, no light, cheap, falling sparks + swirl + star + ring |
| 6 | Spawn / SpawnVFX | summon / roll result | `Spawn`, `SpawnVFX` | 5-8 emitters, sphere-burst stars + circle + glow |
| 7 | PinkBlueAura | body/die aura | `PinkBlueAura` | 15 emitters, 2 lights, fireflies, shockwave rings, upright fire |
| 8 | Charge-01 + Shield-01 + Shield-Break-01 + Slash-Impact-01 | energy charge / shield / shield-break / hit | `GPP/Anime/...` | tiny (2-5 emitters), one-colour, attribute-driven; cleanest anime kit |
| 9 | Lightning Projectile | projectile + impact + beam-like trail | `Lightning Projectile` | Follow/Top/Bottom/Impact attachments, 22 emitters, Rate 0, EmitCount |
| 10 | WaterImpact | impact (water dice) | `WaterImpact` | 31 emitters, double additive/solid pairs, droplets |
| 11 | Astral Copy | clone/summon | `Astral Copy` | 31 emitters, yellow to blue, big flash stack |
| 12 | Best Quality Slash VFX Trail Pack | trailing slash/projectile ribbon | `Best Quality Slash VFX.rbxm` | 9 Trails+head rigs; tapered ribbon, orbit demo script |
| 13 | Cero_FREE / BEAM (DRAG ME AROUND) | beam / laser | `VFX/vfx/Cero_FREE`, `BEAM (DRAG ME AROUND)` | 16 stacked S-curved beams + core / 2 trails + head |
| 14 | SSJCharge | energy charge | `VFX/Folder/SSJCharge` | converging speed lines, expanding flare, wind disc |
| 15 | Space projectile / Constellation / Death effect | projectile, rare-roll sparkle, kill pop | `Space projectile`, `Constellation`, `Death effect` | 8-15 emitters each, 1 light, short life, galaxy palette |

Honourable mentions: GPP `Auras/RNG-Aura-01..03` (1 emitter set on the root, beams), `Tech Sphere` (shield bubble), `Hit Effect [Kit]`, `Block`, GPP `Portal-Enter-01`.
Poor fit: `Rainbow Star Periastron` and Mage tools (gameplay/damage scripts), `Light Beam` (92 meshes), 441-emitter aura, Animals rigs.

## 6. What could not be decoded or verified

- **Not decoded**: `SpreadAngle` (Vector2) on every emitter, `Part.Size` and `MeshPart.Size` (read as 0 in my decode), CFrame/Position (not used), Beam/Trail `Attachment0/1` and Part0/Part1 references (referent properties), NumberSequence envelopes (kept), `Content` typed props (only `EmissiveMaskContent`), `Rotation`/`Squash` effects, Terrain, Lighting properties, PhysicalProperties, and all Pose/Keyframe animation data. Spread, scale and attachment topology are therefore **unknown**; the rules in 3.x on attachments are inferred from names.
- The meaning of **negative or >1 LightEmission** (776 negative emitters) and of attribute `Size_Curve`/`SMOOTHSEQUENCE_Size` (only 36/2 uses; the Size_Curve value is a float blob) is unverified.
- The runtime that reads `EmitCount`, `EmitDelay`, `EmitDuration`, `ParticleType` is **not in the files**; the 3.1 contract is an inference.
- No ids were tested in-game (ownership/permission unverified); no emitter was played; looks come from parameters only, not renders. No sound design is present.
- Counts of "effects" are heuristic (units with emitters under a top-level container); the library is a dump with duplicates, so the number of independent designs is an estimate (about 400-500).
- Per-asset provenance and licences are unknown (Free Model scripts credit Stickmasterluke, Luckymaxer, AxisAngle, Crazyman32); keep to owner-approved reuse.
