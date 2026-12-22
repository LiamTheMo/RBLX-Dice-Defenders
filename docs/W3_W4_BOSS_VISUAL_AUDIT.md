# Spiral Town and Cursed City boss visuals

## Completed / Passed

The six active looks shared a seal, glow and spray on most releases. That obscured differences between a support cast, summon and lane attack. The new [recipes](../src/client/Controllers/Effects/Boss/WorldBossPatterns.luau), [routing](../src/client/Controllers/Effects/Boss/WorldBossFx.luau) and [palette keys](../src/client/Controllers/Effects/Boss/WorldBossArt.luau) separate those actions. Each new concept uses the available rig preview, the current look's ornaments and the moves in [BossAbilityLib](../src/shared/BossAbilityLib.luau). The sheets are original design references. They do not represent captured gameplay.

| Boss | Current rig and reference | Readability changes |
|---|---|---|
| W3B1 Highway Hag (replaced Giant Beast Spirit, 2026-12-22) | Dedicated model · [storyboards](../Assets/Models/Enemies/_v2/W3B1_HighwayHag/vfx_concepts) | Own module [HighwayHagFx](../src/client/Controllers/Effects/Boss/HighwayHagFx.luau): dash wake, hair knots on snared cells, toll lantern, spiral tunnel howl. |
| W3B2 Mothership Core | [Cursed King](../Assets/Models/Worlds/old/World1/Enemies/Boss/Cursed%20King/previews/three_quarter.png) fallback · [sheet](../Assets/Models/Enemies/_v2/References/W3_SpiralTown/vfx_concepts/W3B2_MothershipCore.png) | Turquoise radar orbit echoes the three scanner pods. Abduction Beam draws vertical shafts per selected cell. Drone Deploy pulses at 0.3 s intervals. Shield Grid shows a translucent hex shell. Spiral Charge spins a separate pink scan across affected pads. |
| W3B3 Spiral Idol | [Court Jester](../Assets/Models/Worlds/old/World1/Enemies/Boss/Court%20Jester/previews/three_quarter.png) fallback · [sheet](../Assets/Models/Enemies/_v2/References/W3_SpiralTown/vfx_concepts/W3B3_SpiralIdol.png) | A sweeping magenta ring replaces the dotted spiral under the slit eye. Eye Bloom spaces eyes 0.4 s apart. Engulf contracts into a dark core. Gaze Lock tethers the chosen pads. Spiral Wail sends three staggered ripples. |
| W4B1 Flower Curse | [Flower Curse](../Assets/Models/Enemies/_v2/W4B1_FlowerCurse/W4B1_FlowerCurse_Preview.png) dedicated · [sheet](../Assets/Models/Enemies/_v2/References/W4_CursedCity/vfx_concepts/W4B1_FlowerCurse.png) | Violet rose seals and pink petal silhouettes follow the flowered rig. Domain Barrier projects a ward and marks the silenced cells. Cursed Mend raises green crosses. Stitch Swap connects ordered pairs, marking overlapping shuffle targets once. |
| W4B2 Four-Hand Sovereign | [Blizzard Shaman](../Assets/Models/Worlds/old/World2/Enemies/Boss/Blizzard%20Shaman/previews/three_quarter.png) fallback · [sheet](../Assets/Models/Enemies/_v2/References/W4_CursedCity/vfx_concepts/W4B2_FourHandSovereign.png) | Cinder motes and fissures carry the colors of the basalt fists onto the floor. Magma Vent sends compact jets up from afflicted cells. Molten Stride traces the route with cracks. Eruption uses taller jets and falling rock fragments. |
| W4B3 Hollow Cocoon Colossus | [Ice Dragon](../Assets/Models/Worlds/old/World2/Enemies/Boss/Ice%20Dragon/previews/three_quarter.png) fallback · [sheet](../Assets/Models/Enemies/_v2/References/W4_CursedCity/vfx_concepts/W4B3_HollowCocoonColossus.png) | Thorn rings and leaf tips extend the lime vine silhouette to the wings. Root Bind sends strands into rising restraints. Bloom lifts gold crosses and leaves. Saplings shows up to three leaf sprouts at 0.35 s intervals. Bark Armor wraps the boss in translucent scales. |

### Motion and timing

Entry and phase breaks open the look's crest above a counter-rotating floor motif. The idle seal follows the enemy, gaining speed by phase. Death contracts the seal, shrinks the crest and drops characteristic debris. The existing attack clips supply the body motion. Windup particles attach to animated hands, staff or wing tips while the lock ring contracts to the server cast beat. A cancelled cast releases the charge without a release burst. Breakable objects retain the server's hit count and lifetime. Short strands and bursts are cancellable at match end.

The read-only reference study in A Ton Of VFX covered `Workspace.VFX.VFX.Laser Beam` (five beams), `Workspace.VFX.VFX.FireGroundVFX` (eleven emitters), `Workspace.VFX.vfx.FireVortexVFX` (five), `Workspace.VFX.Folder.HealAoe` (five), `Workspace.VFX.Folder.Pull` (thirteen) and `Workspace.Spawn` (five). The project uses its own registered textures, mesh ornaments and pooled beams. Each effect keeps at most six emitter layers. Low drops connecting strands and secondary effects. Reduced motion also suppresses sparks and rotation while retaining a visible stamp.

### Checks

[World boss pattern tests](../tests/luau/worldbosspatterns.spec.luau) passed 28/28. They cover all six looks, all 21 moves, late windups, layer limits, texture IDs, reduced-motion visibility, summon spacing and transient lifetimes. The five related suites `bossstage`, `bossclips`, `bossfx`, `bossabilities` and `bossabilitylib` passed 85/85. No balance, targeting, animation clip or model asset changes were needed here.

## Requires Manual Validation

The headless checks cannot determine apparent scale, occlusion, palette contrast or timing on a populated board. Review those in the active Studio session with the actual rigs and server records. The hex ward and sprouts are particle silhouettes. They will have less depth than the concept illustrations.

The active Studio playtest subsequently exercised all 21 assigned abilities with server-generated records and inspected representative effects on a populated board with the available rigs. The full roster playback and lifecycle checks passed without errors. Aesthetic comparison at all camera angles and on lower-end devices remains manual.

## Incomplete / Needs Work

Only Flower Curse has its dedicated rig in the current session. The other five use the current fallback models with existing local ornaments. Recheck the limb anchors and silhouette when their dedicated skinned rigs arrive.
