# Dice VFX reference audit: World 1 dice vs the real "A Ton Of VFX" place (2026-12-17)

Scope: the 17 World 1 dice profiles (`src/client/Controllers/Effects/Dice/Profiles/` C01-C05, R01-R04, E01-E03, L01, L02, M01, S03, S04)
and the builders (`W1CommonsBuild`, `W1RaresBuild`, `W1EpicsBuild`). Earlier builders only had the structural dumps in
`Boss/KitDump/` and `docs/VFX_KIT_ATLAS.md`; this pass compared them with the live instances in `A Ton Of VFX.rbxl` (read only, never
modified or saved) and with the profile layers as the main place actually loads them.

## 1. Method and what was verified

1. **KitDump vs the real instances.** Every emitter of 22 kit effects was read from the place (all `ParticleEmitter` properties
   incl. Size/Transparency/Color keypoints, Squash, Drag, Acceleration, SpreadAngle, Shape, LightEmission, Flipbook, Orientation,
   ZOffset, EmitCount/EmitDelay attributes, attachment offsets) and diffed per emitter name against the matching `Boss/KitDump/*.luau`.
   Result: **22 of 22 dumps faithful** (every emitter matched by name; rate, lifetime, speed, drag, size/transparency keys, light
   emission, orientation, rotation, count and delay agree within 4 percent). The only differences are dump-format artefacts (omitted
   defaults such as `spread {0,0}`, `rotSpeed` stored under another key, a duplicated last key) and one name: `Shield-Break-01`
   second `Specs` emitter is called `Specs2` in the dump. Effects checked: ParryBurst, Pull, SlashExample, AstralCopy, ChainAura,
   SasukeCurseAura, Crack-01, Big-Crack-01, Blood-Punch-01, Tornado-01, Wind-01, Wind-02, Shield-Break-01, Wind-01 beams,
   Gravity, TargetCircle, Circle, ForceField-01, Shield-01, Meteor, Meteor Spawn, Spawn.
   Not in `KitDump` (read live for this audit): HealAoe, Slashes, RNG-Aura-01, the coin emitters (see 4).
   `Particle Pack shadow` and `MeteorExp` pack nodes could not be reached by the lookup (the pack folders carry duplicated names);
   the profile beats that cite them (E01 `rise_smoke`, M01 / L02 flame puff) were judged against the `Meteor` emitters instead.
   `Dark Hole` is a mesh set with no emitters (nothing to diff; scale 55-90 studs).
2. **Profile layers as loaded.** Each profile module was required in the main place (Edit mode, read only) and every layer dumped, so
   the comparison uses the real runtime values, not the source text.
3. **Verdict scale.** faithful = same structure, orientation, light emission, timing and motion class, only scale differs;
   acceptable = same look class, one parameter class simplified; off = a visible difference (wrong motion class, wrong blend,
   missing emitter the kit effect is defined by). Our dice are about 4 studs and the kit effects 10-30 studs, so a uniform
   scale of 0.25-0.4 on size and speed is expected and never counted as a difference.

### Systematic findings (apply to many dice)

| # | Kit trait (real values) | Dice before | Verdict before | Fix |
|---|---|---|---|---|
| S1 | Burst sparks "pop and stop": Pull `Hit` speed 25-40 drag 12, Slash Example `specs` speed 51-61 drag 13, Shield-Break `Specs` drag 1 speed 10-15, Astral Copy `Wiggly Ball` speed 20-70 drag 6.5. Drag appears on almost every burst emitter. | Only C04 (and S03 after this pass) used `drag`; all chips / shards / spark bursts flew at constant speed (8 studs/s, no drag) like linear spokes. | off (15 layers in 14 dice) | speed x2 plus `drag = 5` (same reach, fast start, settles): hit chips of E01-E03, L01, L02, M01, S03, S04 through `W1EpicsBuild.hit`; the burst layers of C01, C03, R01-R04, E01, E03, L01, S03 per profile. |
| S2 | Spark / ember layers are glowing: Sparkle LightEmission 1, Shield-Break Specs 1, Pull Hit 0.9. | Hit chips of the fire dice (M01, L02 Ember) and the E03 shard burst were `neon = false`. | off (3 layers) | `chipNeon` option in `W1EpicsBuild.hit` (M01, L02 on), E03 `rime_shards` neon. |
| S3 | Flames and sparks climb: Meteor `Sparkle` accel +20 y, `Fire` drag 1. | M01 embers flew out as straight spokes. | off | `accel` upward + drag on M01 `br_embers`, `ct_sparks`, `wy_embers`. |
| S4 | Slash Example slash is a 4x4 flipbook sheet (OneShot, life 0.15) with a drag-13 spec burst. | S04 `slash` used a single static crescent. | off | `CK_SlashSheet` flipbook (the sheet C02 already uses) plus `sl_specs`. |
| S5 | HealAoe heals with a stream of plus sprites (C / D: rate 100, speed 10, spread 30, drag 1) and two fading-in rings. | L01 `molt` had one still plus and one ring. | off | `mo_rise` plus stream, ring fades in and holds (`alpha_keys`), 5 stud. |
| S6 | Curse Aura is fast violet wisps streaming up (Aura rate 47, speed 23-25 drag 5, life 0.5-0.7, LE 0.2). | S03 idle was only dark Smoke2 sinking down, no violet, not glowing. | off | `idle_aura` Wisp2 rising layer (smoke moved to `full`, Low keeps aura + ring). |
| S7 | Gold coin emitters (Golden pack): speed 2-12 drag 8 accel -7 life 0.27-1.15, omni burst, flipbook 4x4. | R02 `bounty` coins were a ballistic fountain (accel -26). | acceptable to off | damped pop: speed 9-14 drag 4, accel -9, spread 40 (kit feel: pop, hang, flutter down). |

Items that stay as is on purpose (verdict acceptable, not changed): kit transparency curves fade IN from 1 to 0 (Crack-01, Blood-Punch,
Slash 1->0->0->1); our `alpha_keys` already use hold-then-fade on the Commons (C01-C05) and fade-from-opaque on the Epics. The Epic/Legend/Secret
single sprites use `decay` curves, an acceptable simplification at 0.2-0.4 s.

## 2. Per die audit (highest rarity first)

Beat names are the profile's beat / ability ids. "Before / after" is the overall faithfulness of the kit-copying beats.

### S04 (Secret) (Slash Example, Slashes, Parry burst, Astral Copy, RNG-Aura-01, Circle)
| Beat | Kit effect | Differences found | Verdict |
|---|---|---|---|
| slash | Slash Example (Slash1Main flipbook, specs) | single static crescent (kit: 4x4 flipbook, life 0.15, LE 0); no drag spec burst (kit 30 specs, speed 51-61, drag 13) | off -> faithful (flipbook + `sl_specs`) |
| flyingblade / retort | Slashes (S-curve ribbon, orange bezier line, speed 1-10 drag 3, 5 count) | blade is a streaming OathBlade at speed 30-40 (kit ribbon is a short 0.2-0.9 s curve) | acceptable |
| challenge / crimsonvow_strike | Parry burst (rings, 0.45 s, LE 1, size 0 -> 5) + Circle | ring 0.45-0.6 s, flash 0.2 s (kit 0.45 s); scale 0.3 | acceptable |
| bladeoath / crimsonvow | Astral Copy disc + RNG-Aura-01 Floor (3 ring layers fade in 1->0, size 0 -> 3.2 rate 1.5) | RingThin decal static; kit rings grow while fading in | acceptable |
Before: ~50 percent faithful, after: ~80 percent.

### S03 (Secret) (Dark Hole, Curse Aura / Sasuke Curse, Astral Copy, Circle)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| idle | SasukeCurseAura (S, Aura, G1, G2, Rocks, Trace) | slow sinking dark smoke, no violet energy; kit is fast rising neon wisps (speed 15-25, drag 5, LE 0.2-0.3, #8d58ff) | off -> faithful (`idle_aura`) |
| idle domain / rise / cower | Circle (rune circles rate 5, size 1.2 -> 30 over 2 s, LE 0) | static decals; no expanding blue rune pulse | acceptable |
| cower smoke / rise | Dark Hole (meshes only: 74x88 discs and two 54x25x50 cones, nothing emitted) | structural only (shards over a shadow): downscaled stand-in | acceptable (cannot be copied 1:1: see section 5) |
| muster | Astral Copy (circle flipbooks 8 -> 12 studs, 0.5 and 0.7 s, plus Wiggly Ball specs) | one 14 stud ring and glow; no spec burst | acceptable |
| hit / drain / chips | Astral / Pull specs | no drag | off -> acceptable (S1) |
Before ~45 percent, after ~75 percent.

### M01 (Mythic) (Meteor, Meteor Exp, Wind-02, Curse Aura)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| hit / breath | Meteor `Fire` (size 1.75 -> 0.38 life 0.4 speed 13 drag 1, LE 0.9) + `Sparkle` (accel +20 y) | embers radial straight spokes; hit chips not glowing | off -> acceptable (S1/S2/S3) |
| flight / contagion | Wind-02 + Meteor `Trail` (size 10 -> 2.6 -> 0, LE 0.9, 0.25-0.5 s) | FlameStream tail rate 24 life 0.3 (kit tail is a fat sprite trail of life 0.25-0.5) | acceptable |
| terror_loop / wyrm | Curse Aura (arc, curl smoke, wisp) | DreadMark + embers, chain decal; kit rising wisps | acceptable |
Before ~55, after ~75.

### L02 (Legendary) (Gravity, Meteor, Meteor Exp, Dark Hole)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| crush / collapse | Gravity (inward Spec streaks fall from y 9.5 onto a floor ring; SpreadAngle 360, shape inward) | already `shape_in_out = "Inward"` Sphere surface, decal GravitySpoke floor | faithful |
| pyre / collapse_blast | Meteor Fire + Trail + Wave rings (size 0 -> 9.8 -> 7.3 -> 0, LE 1, life 1) | flame tongue column rate 30; ring 10-16 studs life 0.6 (kit rings life 0.9-1.0) | acceptable |
| hit | Meteor Exp puff + chips | chips dull and constant speed | off -> acceptable (S1/S2) |
Before ~65, after ~80.

### L01 (Legendary) (Tornado-01 / Wind-01 beams, Blood-Punch-01, HealAoe)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| wingslash / flight | Wind-01 beams (Wind1 rate 20 speed 0 life 0.3 drag 5 size 2, Smoke1 flipbook) | ribbon streak life 0.3, WingRibbon sprite | acceptable |
| hit / dive | Blood-Punch-01 (Blood1/2 4x4 flipbook OneShot, flat, tr 1->0->0->1, size 2.2 -> 3.6, life 0.5-0.75) | static Crack decal, constant-speed chips; no flat splat flipbook (needs a new sheet) | acceptable (chips off -> fixed S1) |
| molt | HealAoe | single plus and a short ring | off -> faithful (S5) |
| gorge / apex_burst | n/a (orbs) | chips with no drag | off -> acceptable |
Before ~55, after ~75.

### E03 (Epic) (ForceField-01 / Shield-01, Shield-Break-01)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| rime_shell / deepwinter_shell | ForceField-01 (ForceField1 hex sprite size 3 rate 50 spin 1000 deg/s, LE 0.5, tr 1->0->1; ForceField3 size 3.1 life 1.5) | single shell sprite, alpha holds 0.4: no shimmer spin | acceptable |
| rime_break / rime_shards | Shield-Break-01 Specs (rate 150, life 0.25-0.5, speed 10-15, LE 1) + Shockwave flipbook (size 0 -> 5.4) | shards non-glowing, constant speed | off -> faithful (S1, S2) |
| hit | Shield-Break specs | chips no drag | off -> acceptable |
Before ~60, after ~80.

### E02 (Epic) (Crack-01 + CrackNet, TargetCircle, Gravity)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| kneel / prostrate | Crack-01 (Floor1/2 flat OneShot life 0.3-0.4, size 0.9 -> 5 and 4.9 -> 7.5, LE 1, tr 1->0->1) | `KA_CrackNet` decal static with size curve; matches | faithful |
| kneel_ring / prostrate_ring | TargetCircle (rune plate + closing ring) | CK_RuneSeal ring 4 stud life 0.6 | acceptable |
| tribute_flow | Gravity (inward) | Sphere motes outward then in? `trf_motes` speed 3-4 outward | acceptable (not inward, short 0.45 s) |
Before ~75, after ~75 (no change).

### E01 (Epic) (Astral Copy, Shadow pack)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| echo / surge | Astral Copy (circle flipbooks, flicker alpha, Wiggly Ball specs drag 6.5 accel +2/+6) | ghost flicker keys present (0.8 / 0.3 / 0.7 / 0.3); specs absent; chips now drag | acceptable |
| rise_smoke / extract | Shadow pack (smoke pouring on the ground) | CurlSmoke1 rate 30-36 speed 5-12 | acceptable |
Before ~65, after ~70.

### R04 (Rare) (Pull, ChainAura)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| hellbite_sweep | Pull: Lines2 (spike, rate 100, life 0.1-0.3 omni), Small/Big Impact (flash life 0.1-0.4, LE 100), Ring x3 (0 -> 6.25, life 1, VelocityPerpendicular), Debris drag 20, HitLines (speed 20-50 drag 16 omni) | forward-streaming speed lines + StarBurst flash only; no rings, no omni drag burst (a rare caps at 3 roles per beat, so rings could not be added without dropping the light) | acceptable (limit noted in 5) |
| lockjaw | ChainAura (floor chain decals + 4 corner stars, LE 0.3-0.55, TraceB / Db rising wisps speed 5-20 drag 5) | CK_Chain decal + ring pulse + ChainLink sparks | faithful |
| hit | Pull `Hit` (specs drag 12) | chips no drag | off -> acceptable |
Before ~60, after ~70.

### R03 (Rare) (Wind-01, Tornado-01, Pull)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| colony | Wind-01 (Wind1 VelocityPerpendicular life 0.4-0.8, Wind2 camera spec life 0.3 drag 3-5, count 5) + Tornado-01 (Windspin rate 100 speed 17.5 spin 250 deg/s, life 1, LE 0.75) | CurlSmoke dust stream with rotation +-90: kit uses spiral sprites spinning 250 deg/s | acceptable |
| frenzy | Pull speed lines | chevrons streaming, ring; fine | acceptable |
| brood_bite | chips | no drag | off -> acceptable |
Before ~55, after ~65.

### R02 (Rare) (HealAoe, Golden Particle Pack coin burst)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| bounty / bounty_boss / jackpot | coin emitter (rate 35, count 100, speed 2-12/2.7-16, drag 8, accel -7, life 0.27-1.15, spread 360 / +-45, Grid4x4 flipbook, LE -5) | ballistic fountain accel -26 (before) | off -> acceptable (damped pop; jackpot rain keeps its fall) |
| stipend / freebie | HealAoe plus stream | one plus count 3 | acceptable |
Before ~50, after ~70.

### R01 (Rare) (Parry burst, Slash Example, Circle)
| Beat | Kit effect | Differences | Verdict |
|---|---|---|---|
| rankup / pass | Parry burst (bloom + ring, life 0.45, size 0 -> 5, LE 1, tr 0 -> 1) | ring 0.4 s Shockwave + SoftGlow pop 0.16 s | acceptable |
| judgement_sweep | Slash Example line + core | sweep lines | acceptable |
| rankup_shards / chips | Pull `Hit` | no drag | off -> acceptable |
Before ~60, after ~70.

### C01 (Common) (Gravity, TargetCircle, Crack-01)
Commons use the kit curves directly (`alpha_keys`, `size_keys`), so most beats were already faithful: `chg_needles` (inward Gravity needles),
`blast_plate` (TargetCircle plate), `blast_crack` (Crack-01). Difference: chips constant speed (fixed S1). Before ~80, after ~85.

### C02 (Common) (Slash Example, Astral Copy)
`echo_slash` already uses `CK_SlashSheet` as a 4x4 OneShot flipbook (the reference for the S04 fix); ghost daggers flicker as the Astral Copy disc.
Faithful. No change.

### C03 (Common) (Crack-01, Shield-Break-01)
`quake_web` / `slam_crack` decals match Crack-01; `hit_shards` fan matches Shield-Break shards except non-glowing and constant speed (S1 fixed, glow left off because
the shards are rock chips: acceptable). Before ~75, after ~80.

### C04 (Common) (Blood-Punch-01, Wind-02)
`hit_splat` already follows Blood-Punch (flat VelocityPerpendicular sprite, alpha 1 -> 0.05 hold -> 1, size 1.1 -> 1.9 -> 2.4). Mist follows Wind-02 (drag used). Faithful. No change.

### C05 (Common) (TargetCircle, Meteor Spawn)
`mark_reticle` / `last_land_ring(2)` follow the TargetCircle plate and Meteor Spawn rings (VelocityPerpendicular, size keys 1.5 -> 4.75 -> 8, alpha hold). Faithful.
Chips already carry gravity accel (-30), left unchanged on purpose. No change.

## 3. Summary table

| Die | Before | After | Main correction |
|---|---|---|---|
| S04 | ~50% | ~80% | flipbook slash + spec burst |
| S03 | ~45% | ~75% | rising violet aura, chips drag |
| M01 | ~55% | ~75% | rising glowing embers, glowing chips |
| L02 | ~65% | ~80% | glowing chips with drag |
| L01 | ~55% | ~75% | HealAoe plus stream + ring, chips drag |
| E03 | ~60% | ~80% | glowing shards with drag |
| E02 | ~75% | ~75% | none (chips drag only) |
| E01 | ~65% | ~70% | chip drag |
| R04 | ~60% | ~70% | chip drag |
| R03 | ~55% | ~65% | burst drag |
| R02 | ~50% | ~70% | damped coin pop |
| R01 | ~60% | ~70% | burst drag |
| C01 | ~80% | ~85% | burst drag |
| C02 | ~85% | ~85% | none |
| C03 | ~75% | ~80% | shard drag |
| C04 | ~85% | ~85% | none |
| C05 | ~85% | ~85% | none |

Percentages are the share of kit-copying beats judged faithful or acceptable-by-class after the diff; they are a review judgement, not a measurement.
Nothing was captured in a rendered frame: Studio visual verification of the changed layers is still open (manual steps below).

## 4. Textures

No kit texture id was copied. Where a kit effect uses a sheet we already own a look-alike for, the dice reuse it (`CK_SlashSheet` for the slash flipbook). The kit
flipbooks we have no look-alike sheet for: Blood-Punch splat (4x4), Shield-Break shockwave (4x4), Astral Copy circle (4x4), coin spin (4x4).

## 5. What the emitter system cannot express (and workarounds)

1. **Mesh-only kit effects** (Dark Hole: discs and cones of 55-90 studs; Tech Sphere; Meteor body sphere): no emitter data exists. Workaround: `kind = "mesh"` layer with an `Fx_Orb` / `Fx_Ring` mesh (already allowed for FLASH, CORE, GLOW, RING roles), scaled to the 14 stud cell.
2. **LightEmission below 0** (coin emitters, LE -5, blends darker): schema has no negative light emission; `neon = false` (LE 0) is the nearest.
3. **Per-emitter EmitDelay inside a beat longer than the layer** (Slash Example chains 5 slashes with 0.1-0.2 s offsets): layers have `start_ms`, so one layer per slash is needed (6 layer cap: only the Commons have room).
4. **More than 3 roles per beat** (Rare / Epic / Legend / Secret role cap): Pull has rings + omni lines + flash + debris, which needs 4 roles; trade one away (R04 keeps TRAIL + FLASH).
5. **Spin of 250-1000 deg/s** (Tornado Windspin, ForceField hex): `rot_speed` is limited by the schema validator; use 360 as the practical max.
6. **Colour-per-keypoint beyond three stops**: `color_keys` exists but the ramps are 3 stops.
7. **Beams / Trails from the kit** (Wind-01 beams, Tornado trails): layer `kind` supports `trail`/`beam`, but the dice use emitters to stay on mobile budget.

## 6. Kit effects in the place that would suit dice not yet covered

FLAME PILLAR FREE VFX (L02 `pyre` column), Black Hole and Vortex (L02 `collapse`), Fire Wheel / FireVortexVFX (M01 `roar_crown`), ManaChargeVFXBlue (C01 `splash_charge`), Summoning Free VFX gear disc (S03 `rise`, E01 `rise`), Tornado-01 Windspin (R03 `colony` spiral), RNG-Aura-01 floor glyph stack (S04 `crimsonvow`), Silva orbs (L01 `apex_burst`), Block / Blocked (E03 `holdline`), HealAoe rings (R02 `freebie`), WindAwakening (L01 `wingslash`), Cero (S04 `crimsonvow_strike`).

## 7. Manual test steps (no rendered verification was possible)

1. Rojo sync, open the main place, Test Place tab, run `DiceFxKit` preview for each changed die: S03 idle (aura rising, 10 live or fewer), S04 `slash` (flipbook plays through 16 frames in 0.3 s), L01 `molt` (plus stream rises, ring fades in), M01 `breath` / `contagion` (embers rise), E03 `rime` break (shards glow), R02 `bounty` (coins pop and flutter), any hit beat (chips pop and settle).
2. Quality Low: S03 idle keeps aura + ring only; L01 `molt` drops `mo_rise` (tier full).
3. Check the live particle count in the MicroProfiler / `workspace` descendants with two copies of each die firing: no beat above its cap.

## 8. Second pass (2026-12-17): the uncovered kit effects implemented

Real emitter values were read from the place for Flame Pillar, Black Hole, Vortex, Fire Wheel, ManaChargeVFXBlue, Summoning Free VFX, Silva orbs, Block, WindAwakening and Cero (RNG-Aura-01 and the coin emitters were read in the first pass), then copied into the beats below. Extra kit emitters reuse an existing role wherever possible (emitters of one role count as one layer), and every extra layer that would break the Low rule (2 non-flash layers) is tier `full`.

| Die / beat | Kit effect (real values) | Before | After (layers added / changed) | Verdict before -> after |
|---|---|---|---|---|
| L02 `pyre` | Flame Pillar: `gr` flat ground disc (VelocityPerpendicular, LE 1, 18 studs, fades in/out), `Main` fat flames (spread 20, drag 5), `MainT` streaks (accel +90 y, drag 5, 400/s) | tongue column + ring only | `py_disc` flat flame disc (full), `py_streak` climbing streaks (accel +28, drag 5), tongue column spread 20 / drag 5 / rate 14 (live kept under 30) | acceptable -> faithful |
| L02 `collapse` (Tap) | Black Hole: `S1` ring spinning 800 deg/s (7.25 -> 4.8), `Main`/`BG` dark core, `D` sparks drag 5 | gravity decal + inward spokes/embers | `co_swirl` spinning flat spiral (360 deg/s), `co_core` dark core glow; this beat uses 4 roles (ruling O-029) | off -> faithful |
| M01 `roar_crown` | Fire Wheel: `Main` wheel 900 deg/s size 5, `Outline` LE 1, `Main2` growing 0 -> 6, 360 deg/s | flame tongues + glow | `rc_wheel` (RingDash, 720 deg/s), `rc_wheel2` (CK_DashRing growing, -360 deg/s, full) | off -> faithful |
| C01 `splash_charge` | ManaChargeVFXBlue `Ground1`: flat ring shrinking 7.5 -> 0.9, tr 1 -> 0 -> 0 -> 1 | motes + needles + flare | `chg_ground` shrinking ring (full), 3 roles | acceptable -> faithful |
| S03 `rise` | Summoning Free `Rotating` disc, spin 0-60 deg/s, fades in/out, LE 0.3 | static rune decal | `ri_circle` is now a rotating ground emitter (spin 60, fade in/out) | acceptable -> faithful |
| E01 `rise` | Summoning Free `Rotating` disc | static sigil decal | `rise_sigil` rotating ground emitter | acceptable -> faithful |
| R03 `colony` | Tornado-01 `Windspin1/5`: flat spiral sprites, spin 250 deg/s, LE 0.75, growing 0 -> 14 | CurlSmoke dust only | `co_spin` Spiral stream (same role as the dust, full) | acceptable -> faithful |
| S04 `crimsonvow` | RNG-Aura-01 `Floor1/2/3`: three flat floor glyphs (grow 0 -> 3.2 fading in; hold 4.2 / 3.5), LE 1 | blades + motes only | `cv_floor` (KA_RuneRing growing) and `cv_floor2` (CK_OathSeal hold), role RING | off -> faithful |
| S04 `crimsonvow_strike` (Tap) | Cero: sparks sucked in (speed -75..-40, drag 10) then thrown out (speed 59, drag 10), red glow, white core | bloom + flash + ring | `cs_inhale` (inward sphere) and `cs_burst` (drag 10), 4 roles (O-029) | acceptable -> faithful |
| L01 `apex_burst` | Silva orbs `Bolts`: camera flicker flares, life 0.1-0.3, LE 1, tr 0.88 -> 0.23 -> 1 | orbs + glow | `ab_bolts` flicker flares with the Bolt sprite | acceptable -> faithful |
| L01 `wingslash` | WindAwakening `wind` / `S`: flat spiral rings growing 0 -> 8-10, spin 360 | star flash | `ws_flash` is now two spinning Spiral wind rings (role RING; roles TRAIL, RING, SPARKS) | off -> acceptable |
| E03 `holdline` | Block / Blocked: `Parti1-5` camera pops 0 -> 2.5-7 (LE 1, life 0.45), `Parti8` disc spinning 600-1000 deg/s, `Lines` spray on gravity (accel -50) | two decals + ring | `hl_pop` + `hl_spray` (role FLASH, replaces the crack decal), ring spins 600 deg/s | off -> acceptable (spray shares the FLASH role to stay at 3) |

Not done: R04 `hellbite_sweep` (Pull). R04 is Rare, and ruling O-029 only lifts the cap for Legendary / Mythic / Secret ultimates, so Pull's rings stay missing there. Nothing here was verified in a rendered frame (see section 7).

## Full-roster follow-up (2026-12-22)

### Completed / Passed

The 64 current dice were compared to the actual model palettes, moves and concept sheets, with reference techniques inspected in the open A Ton Of VFX place. Per-die findings and corrections are in [common and early Rare](COMMON_RARE_VISUAL_AUDIT.md), [later Rare and Epic](RARE_EPIC_VISUAL_AUDIT.md), and [Legendary through Secret](GRAND_DICE_VISUAL_AUDIT.md). Current concept sheets were created for Ripple, Haze, Papilio and Taiko.

The high-rarity profiles add 242 controlled one-shot geometry clips with 372 tracks, alongside the existing particles. The effect pool reserves capacity for prominent abilities, and optional geometry is omitted on Low and Reduced Motion. The periodic Mythic and Secret idle flare is guarded by the original visibility, particle, concurrency and cancellation rules.

In Studio the current models for every die were rendered in representative idle and capstone captures. A second pass addressed excessive pale glow, overlapping rings, Sanguine's sword silhouette, the Abductor saucer and the beaded spiral textures on Shadowpack, Soulmold and Phantom. The final visual sample shows upright individual swords and tapered, colored flow arcs. All 2,038 Full/Low playback calls completed with no synchronous or asynchronous errors and no unhandled beats.

The normal Rift Dungeon Stage 1 play path ran at the displayed 2× speed, showed dice attacks and portal impacts, and reported Stage cleared with 125 enemies defeated. During the match the combat monitor observed up to six simultaneous combat players and eleven distinct regions, with the new Flash Step departure and arrival also playing. The fixture cleanup restored the normal camera. The 27 focused headless spec files passed 680 checks, including the six Flash Step cases.

### Requires Manual Validation

Every die has a concept and profile review, representative Studio screenshots and playback coverage. Exact animation-frame fidelity to the illustrations and subjective effect feel at every camera angle, device and graphics quality still require ongoing visual playtesting.
