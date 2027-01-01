# Dice identity VFX build, group LEG_B: L05 Gigabot, L06 Phantom, L07 Sealcube, L08 Arbiter (2026-12-17)

> 2026-12-22: the effects described here were replaced by modelled props, see [DICE_PROPS.md](../DICE_PROPS.md). Kept as history.

Spec: `docs/DICE_IDENTITY_VFX.md` sections L05-L08 and the grandeur ladder. All four were placeholders (copies of old W2 profiles, old moves); each now has a real
schema-2 profile with moveBeats. Nothing here was seen in Studio (the owner was playtesting): every visual is unverified.

Files: `Effects/Dice/LegBBuild.luau` (shared builders), `Profiles/L05..L08.luau`, `tools/gen_lms_legb_sprites.py`, `tests/luau/dicevfx_lms_legb.spec.luau`.
Append-only edits in shared files: `DiceMoves.MAP` (L05-L08), `UltFeel.RECIPES` (4), `DiceVfxLogic.ROLE_CAP_DICE` (4), `W1PipTier.ACCENT` + `W1PipRecipes.DATA` (4 dice),
`FxTextures` (7 keys), `shared/DiceOverhaul.MoveRouted` (L05-L08: routes their Mv markers without a v3 model asset). `DiceWiring`: removed two dead L07 legacy hooks
(ability[4] scorch on every hit, ability[3] rift_cycle hold on summon) that would now have played the new realm / panic beats.

## Per die

| Die | Idle (steady element + streams, live) | Abilities -> beat (kit structure copied) | Ultimate | Stings | Sprites |
|---|---|---|---|---|---|
| L05 | RadarSweep wedge above the die, 4 s turn (steady CORE) + CurlSmoke steam + blinking Sparkle4 panel lights + Dust thump; 4 layers, ~13 | stomp: W2GroundCrack decal + Dust + Shockwave. tremor: RingDash + KA_Chevron + Smoke2. roar: red RadarSweep + glow + TickRing. aftershock: ThinStreak + CurlSmoke + Star4. muster: HexMark ring + Sparkle4 + GearPair pop. missiles: ArrowStreak drop + Smoke2 trail + FlamePuff | rampage: fist (M03_Hammer rises) 0.5 s, slam (cracks, ring, stars) 0.7 s, boss red mark 0.7 s in parallel; feel L05rampage | summon dust + ring + radar blip; merge GearPair snap | RadarSweep, GearPair |
| L06 | GhostCube beside the die (steady CORE) + ManaMote thread die->ghost + SoulWisp rising off the ghost + pale glow; 4 layers, ~12 | echo: delayed ghost + wisps. slip: ghost darts out/back + SpeedChevron. strike: ghost + CK_SlashSheet. pact: RingThin + rim glow + motes. twin: Bolt + Star8 + Wisp2 | outofbody: hollow 0.4 s (dark glow, wisps pulled in), orbit 0.85 s (spinning big ghost, SoulSpiral, E14 bolt arcs); feel L06outofbody | summon ghost steps out; merge ghost overlaps + flash | GhostCube |
| L07 | CubeWire 1.6x die, 12 s turn (steady CORE) + SealTag drift + CrystalShard glints + inner glow; 4 layers, ~11 | seal: cube closes on enemy + tags. lattice: GridLattice decal + shards. panic: red cube shell + CK_Lock flash (each enemy) | realm: 40-stud wire cube drops (grid floor, falling tags, glow) 0.7 s, contracts (shards pulled in, TickRing clock) 0.7 s; feel L07realm | summon faces slam (size keys); merge fast spin + click | CubeWire, SealTag, GridLattice |
| L08 | SpokeWheel behind the die, slow turn (steady CORE) + three gem colours (HardGlow) + Star4 click sparks + glow; 4 layers, ~11 | learnG/B/K: wheel click + gem glow (green / amber / red) each with own sprite set. turn: spinning wheel + CK_SlashSheet. chip: ThinStreak. prime: gold wheel + Flare. reckon: spinning wheel + RingThick + Sparkle4. halo: flat SpokeWheel + E11_Arc | verdict: wheel rises 0.5 s, slam + VerdictScale stamp + Shockwave 0.7 s; feel L08verdict | summon wheel click + spark; merge full turn | SpokeWheel |

Each die also has fire, flight and a three-level hit (heavy +1 layer, boss +1 more), and pip-tier recipes (t3 / t4 layers) for fire, flight, hit and every ability.

## Ladder metrics (Legendary, checked by the spec)
3-4 idle layers, idle live <= 20 (steady counts 1), no pool, no flare, Low keeps 2 non-flash layers, <= 3 roles per beat (4 on ultimate beats), <= 6 layers, lifetime <= 2 s,
rate <= 100, burst <= 40, live <= 30 Full / 15 Low, ultimates <= 1.2 s with Feel trauma <= 0.26 and punch -2. Idle texture set differs from all other L/M/S profiles in the tree.

## Sprites and uploads: PENDING
The seven PNGs are in `Assets/UI/vfx/dice/L0x/` (`python tools/gen_lms_legb_sprites.py`). The Studio MCP Open Cloud call failed: scope `asset:read` / `asset:write` is not granted
(the known lapse). They are registered in `FxTextures` as `tex(nil, "glow")` (soft-glow fallback; everything validates and plays). To finish: upload each (POST /assets/v1/assets, Image,
group 33284082, poll the operation), put the ids into the seven lines at the end of `FxTextures.luau`, log them in `Assets/UI/vfx/dice/UPLOADS.json`.

## Known gaps / risks
- Idle "ratchet" (L08), "tether thread" (L06), orbiting tags (L07) and the 4 s stomp squash (L05) are approximated by a slowly spinning steady sprite plus streams; true stepped / orbit motion is not expressible with steady layers. Unverified how it reads in Studio.
- L07 lock-icon flick, L05 two vents and L08 per-meter gem fill from live meters are not built (no per-meter data on the client).
- Offsets use the die-centre frame (att_offset limit +-6 studs): the 40-stud realm cube is a sprite at 40 studs, not a mesh.
- `L08` verdict / `L05` rampage use `tgtc`; checked only by the spec's routing test.
- Without v3 models these dice route moves through `DiceOverhaul.MoveRouted`; if the owner later adds v3 models the Active path takes over with the same MAP.
