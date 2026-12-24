# Boss visual review for Rift Dungeon and Infinite Rooms

## Completed / Passed

Reviewed the six current assignments in `Shared/Worlds`, `BossKits.Assign` and `BossAbilityLib`. Compared the six supplied model previews, 59 Rift Dungeon images and 13 Infinite Rooms move sheets with the walk joints, cast clips and the current effect handlers. All concept files were present. No external assets were needed.

The numbered links are the actual World 1 boards. The shared [calibration](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/CAL-0.png) and status studies [41](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/41_exec-d87327ec-cae9-4299-8aa1-bffcd950cf9e.png) [43](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/43_exec-4fc465b9-050c-449e-b9a1-a1f0897de2f8.png) [45](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/45_exec-c8799df7-2b79-4e36-b557-99280d9b3872.png) [47](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/47_exec-9d19be33-303f-49c1-b0d3-50db2fc1d1bc.png) show the framing, speed and armor cues, silence, shield and target marks. The names in the first column of the ability tables are the actual move IDs. Lead is the nominal time in simulation seconds from the start of the windup to release. The client uses the server's current cast deadline and match speed, including when a record arrives late.

### Reference place

Read-only inspection of the open **A Ton Of VFX** place established how these effects separate the leading edge, body and tail.

| Scene example | Observed construction | Application |
| --- | --- | --- |
| Slash Example, Slashes | Main slash 150 ms, wind 230 ms, a separate contact sprite, three beam profiles and curved lines. | A sharply lit cutting edge plus offset contour on wing, blade and sickle sweeps. A separate target-side shape outlives the sweep. |
| PinkBlueAura, StarFloorAura | Smooth and jagged rings, outline symbols and separate star particles with maximum lives around 1.6–2 s. | Preserve the floor warning. Place blue and pink accents on hands and feet so the charge stays readable above it. |
| Speed, Tengen | Side streaks last 250–400 ms. Different wave layers last 300 and 500 ms. Smoke tails last up to 1.4 s. | Use a short limb release separate from an existing sustained status, portal or pressure wave. |
| FireBullet, Spear | Star and flame wisps surround the head. The spear uses a mesh, a pole beam and front and back lightning. | Separate ember rock, rim and short trail. Maintain a different color for the impact or mark. |
| IceBullet | Snowflakes, small specs and flares have separate lifetimes. | Repaired the first-draw spray in the existing ice renderer. Keep three different sprites with a small count per burst. |

### Encounter lifecycle

| Boss and supplied model | Existing behavior and gap | Result |
| --- | --- | --- |
| W1B1 [King Ant](../../Assets/Models/Enemies/_v2/W1B1_KingAnt/W1B1_KingAnt_Preview.png) | The violet entrance [13](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/13_exec-c5fced22-e430-4cc8-890f-df49e8e8ede2.png), green idle [05](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/05_exec-ea6931ef-66d8-442f-85fc-0b760626dbdf.png), phase rings [03](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/03_exec-6b271bd9-9c5d-414e-895e-86d42f1041a7.png) [09](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/09_exec-af0965c0-c08e-408c-8bab-ddae27051f8a.png) and shattered body [07](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/07_exec-641136ea-a742-4ad0-b299-c7eec90e016d.png) already have dedicated geometry. Wing and claw actions needed a visible connection to the moving pinions. | Retained the entrance, idle, rush, death, pods and persistent status handlers. Added vanes at the actual joints and distinct opening and closing motions. |
| W1B2 [Mage Orc](../../Assets/Models/Enemies/_v2/W1B2_MageOrc/W1B2_MageOrc_Preview.png) | Entrance [26](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/26_exec-975ea881-25ee-45bd-8358-3bd8d83a7600.png), idle [23](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/23_exec-8ed0d567-c514-4f8d-ba4c-c12b1f6c289d.png), violet and orange phases [16](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/16_exec-a4781d8b-1fb2-40fd-9793-29283f27caee.png) [11](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/11_exec-62f53cf6-3f12-4ed3-b873-0c98884fdd1b.png) and disintegration [20](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/20_exec-79b83af2-745f-4159-a8c9-95dd8b98a0e1.png) are already authored. Most spells originate at a floor or chest estimate while the hands move. | Kept the timed wells and wards. Added hand and shoulder-seal motion with separate summon, gravity and fire shapes. |
| W1B3 [Crimson Knight](../../Assets/Models/Enemies/_v2/W1B3_CrimsonKnight/W1B3_CrimsonKnight_Preview.png) | The plume and sword read well in the introduction [40](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/40_exec-21b55888-7fdf-4199-bb97-4b06ac68c890.png), idle [32](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/32_exec-2186141b-613a-438e-beef-7f5d42c37d6f.png), phase bursts [33](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/33_exec-811df7e6-0c1c-4716-990e-8be44c7443b2.png) [29](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/29_exec-56f555d1-ec42-4d64-b019-75c676c6cb4c.png) and death [37](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/37_exec-317650ee-3ddc-4e3e-93cc-32ed1a3180e6.png). Several red spells shared a similar starting outline. | Preserved those sequences and existing sword and counterplay objects. Tells now separate the long cut, upright sentries, gold guard, brand and flame vanes. |
| W2B1 [Scythe Demon](../../Assets/Models/Enemies/_v2/W2B1_ScytheDemon/W2B1_CrescentLord_Redesign_Preview.png) | The shared star entrance, floor aura and crack-web exit did not identify the sickle user above the floor. | A turning set of three red blades and three venom drops opens and scatters. Small edges follow the two fangs in motion. The phase change draws the blades inward. |
| W2B2 [Fist Demon](../../Assets/Models/Enemies/_v2/W2B2_FistDemon/W2B2_DrumbeatFiend_Preview.png) | Similar shared lifecycle. The three punch rays previously started at different offsets around the hand. | Cyan and pink compass needles fan outward on entry and break away on death. Two wrist rings pulse with phase. Sky Hammer rays now share the actual knuckles. |
| W2B3 [Rainbow Demon](../../Assets/Models/Enemies/_v2/W2B3_RainbowDemon/W2B3_MountainSerpent_Preview.png) | The shared lifecycle lacked a flower silhouette. The ice renderer advanced time before a zero-time check, so its snowflake, spark and shard sprays never fired. | Ice petals open, close on phase and separate into shards on death. Two crystals move with the hands. A first-draw latch emits the approved spray once per composition. |

### W1B1 King Ant

| Ability | Lead | Study | Change and retained mechanics |
| --- | --- | --- | --- |
| WingGale | 1.0 | [01](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/01_exec-4e7d31e9-73b9-4195-929c-f564d3442a60.png) [22](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/22_exec-b0f4c4d0-95fc-4182-a895-d0edea755420.png) | Moving pinions open into blue and lime vanes. A curved gust marks the swapped and silenced pads once each. |
| BroodSac | 1.2 | [08](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/08_exec-b3012511-da3a-4fc9-b2ab-8d4a6da29094.png) [15](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/15_exec-18ce15f0-5063-4c4c-a688-930ff2bcf57f.png) [30](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/30_exec-701f6bb8-cb83-460e-919d-e9cd8e0bcc66.png) | Four shell pieces close at the claws and drop. The server's egg, its health feedback and hatch still determine the sustained state. |
| Chrysalis | 1.5 | [12](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/12_exec-e56b02bf-17e5-46d8-93e7-4e1d69d555e1.png) [18](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/18_exec-ed1c73e1-b8fa-4d3e-bc1a-7915162f7377.png) [24](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/24_exec-2cf8e20f-c63b-4503-bde3-5ec71b4254d6.png) | Larger ivory and violet shell plates close around the thorax before the healing shell takes over. |
| Updraft | 1.0 | [06](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/06_exec-227823ea-0f3c-48e8-bd02-d208553704ac.png) [27](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/27_exec-823da77b-e8c3-4e24-856e-79e9ac8579a7.png) | Blue vanes climb from both wing joints, clear of the two-second lane ward. |
| Devour | 1.0 | [14](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/14_exec-5fcff168-5c04-430a-86c0-2f87847cdf49.png) [39](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/39_exec-8aa88411-0553-48da-998c-b3d9129afd25.png) | Crimson and green motes spiral inward between the claws. Existing victim trails, healing and shield remain authoritative. |
| HiveFrenzy | 1.0 | [02](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/02_exec-2fa3d52d-3e12-4051-9d01-97bf89dfd6cb.png) [36](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/36_exec-7c8be0de-0c73-4593-b739-e38a95b5f196.png) | Paired crown cuts spread at the dash release. Existing dive path and six-second haste remain synchronized to the records. |

### W1B2 Mage Orc

| Ability | Lead | Study | Change and retained mechanics |
| --- | --- | --- | --- |
| GravityHymn | 1.2 | [04](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/04_exec-bc0f3c05-2979-4f7d-a66c-2de8bd1d9bf0.png) [34](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/34_exec-26890786-8ef2-4bd7-94d4-e3dcb68de3fe.png) [42](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/42_exec-eef78c86-e32f-4c68-ace2-d5bc3830f74b.png) | Violet hand wells and orbiting cores lead into inward spirals on the affected dice. The rune still controls the slow. |
| RaiderCall | 1.0 | [17](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/17_exec-8d16198a-856d-401b-b45c-87691759c949.png) [46](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/46_exec-ee302fc6-07ea-4f99-8b73-3e890b4cf6fe.png) | Two angled green horn forms rise with the summon. Existing spawn portals still show the real raider count. |
| HellfireMeteor | 1.5 | [19](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/19_exec-866de6fc-2465-4e0b-8507-2029f5859157.png) [44](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/44_exec-75297f61-a65f-4266-a10f-8d95c5cacb3e.png) [48](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/48_exec-688b2273-f77b-48fd-8220-9554f8a74c4e.png) [47](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/47_exec-9d19be33-303f-49c1-b0d3-50db2fc1d1bc.png) | A rimmed ember rock rises from each fist. Open amber circles point to marked pads without hiding the delayed strike signal. |
| WarChant | 1.5 | [10](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/10_exec-6e3302f0-194f-4e8d-9a64-d03e66e43c43.png) [52](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/52_exec-609d89d7-fe6f-4d71-b6f5-4066589d2452.png) [50](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/50_exec-a46d2c91-3d85-4faf-b12b-9645b50b9ddc.png) | Paired teal waves peel off each chest seal. The totem, held animation and bound ward keep their original lifetime. |
| HexBarrier | 1.0 | [21](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/21_exec-3cdbbe4b-a04c-4325-85fc-ebfa00e8085b.png) [49](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/49_exec-da38bd38-6228-4bd7-bd03-854eba0dcd4c.png) | Faceted violet sides fold toward the shield, leaving the dome, current shield and shared shield feedback visible. |

### W1B3 Crimson Knight

| Ability | Lead | Study | Change and retained mechanics |
| --- | --- | --- | --- |
| BladeRush | 1.0 | [25](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/25_exec-bcf08df6-08c5-4cf7-a3b8-4f019d1735c4.png) [53](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/53_exec-0bd79cc9-8c3a-47bc-983b-e6975a92b016.png) | The sword and right hand sweep in parallel and the struck row gains short opposing cuts. |
| ShadowRanks | 1.0 | [28](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/28_exec-6a93e031-f88d-4376-b46f-2b7dd3a4f396.png) [51](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/51_exec-ab67863d-5025-45da-bbee-fbbc424e473f.png) | Two upright garnet sentries precede the actual knight summons. |
| ParryStance | 1.0 | [31](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/31_exec-52822d62-a274-481c-a5c5-39101493459b.png) [54](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/54_exec-8efe50eb-67db-4d0d-9233-dbe83ee74f58.png) [57](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/57_exec-9e87cc93-bfa1-41d9-ab29-a00f8d56ddb7.png) | Gold facets and ring sections bracket the guard. Existing counter and breakable sword stay readable through the stance. |
| VowMark | 1.2 | [35](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/35_exec-2187b8e4-ebb4-414e-92d8-e48bc310f7fe.png) [56](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/56_exec-f593f992-b431-4159-94fe-1a68e78228db.png) [58](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/58_exec-ffee6b02-3cbb-4cad-a0e2-b11e1106cf8d.png) | A narrow sword brand and open angular outline mark the highest-pip target before the seven-second countdown. |
| CrimsonFury | 1.0 | [38](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/38_exec-251ff788-6422-419b-b1a4-52507dc62d17.png) [55](../../Assets/Models/Enemies/_v2/References/W1_RiftDungeon/animation_vfx/55_exec-678c39d7-7c29-494f-beb9-875352ad9e61.png) | The plume and sword shed separate scarlet vanes at release. Existing shield and haste cues remain. |

### W2B1 Scythe Demon

| Ability | Lead | Change and retained mechanics |
| --- | --- | --- |
| [TwinReap](../../Assets/Models/Enemies/_v2/W2B1_ScytheDemon/vfx_concepts/TwinReap.png) | 1.4 | Catches both moving fangs, then the dedicated twin flight arcs land just above the die tops. A second slash arrives at the existing 340 ms contact. |
| [VenomBloom](../../Assets/Models/Enemies/_v2/W2B1_ScytheDemon/vfx_concepts/VenomBloom.png) | 1.6 | Acid droplets lift from the sickles as the cast releases. The physical poison pools are less opaque and their vines still end when the seed breaks. |
| [ReapingGuard](../../Assets/Models/Enemies/_v2/W2B1_ScytheDemon/vfx_concepts/ReapingGuard.png) | 1.3 | Linked red chain forms bracket the guard before the existing orbiting knot sustains the ward and regeneration. |
| [CrimsonGyre](../../Assets/Models/Enemies/_v2/W2B1_ScytheDemon/vfx_concepts/CrimsonGyre.png) | 3.5 | Paired arcs wrap the boss during the interruptible channel. The release spreads across the actual row while leaving the additional poisoned cells readable. |

### W2B2 Fist Demon

| Ability | Lead | Change and retained mechanics |
| --- | --- | --- |
| [MeridianCompass](../../Assets/Concepts/W2B2/MeridianCompass.png) | 1.6 | Faceted points spin at the hands above the floor compass. Each bound pad receives an open reticle. The seal still governs the slow. |
| [SkyHammer](../../Assets/Concepts/W2B2/SkyHammer.png) | 1.35 | Pressure rings tighten around the fists. The three rays share a joint origin and smaller stars and bursts meet their targets above the cube. |
| [PulseStep](../../Assets/Concepts/W2B2/PulseStep.png) | 3.0 | Alternating ankle rings prepare the forward pulse. The real breakable core still cancels the windup and the lane direction still controls the wave. |
| [FaultlineKick](../../Assets/Concepts/W2B2/FaultlineKick.png) | 1.2 | Two low cyan and rose cutting edges follow the feet. Opposed contact accents land on the actual exchanged pads. |

### W2B3 Rainbow Demon

| Ability | Lead | Change and retained mechanics |
| --- | --- | --- |
| [FrostFans](../../docs/concepts/W2B3/FrostFans.png) | 1.1 | Gold-tipped fans open from the hands. The existing ribbon, fan cuts and restored snowflakes clear the affected column. |
| [FrozenLotus](../../docs/concepts/W2B3/FrozenLotus.png) | 1.25 | Two pink petal clusters open before the target blossoms. Ice arcs originate at the spawned bud when available, with the boss as a fallback. |
| [RimeNeedles](../../docs/concepts/W2B3/RimeNeedles.png) | 1.4 | Paired hand spikes lead into red target rings and raised descending crystals. The original marks govern countdown, cancellation and strike. |
| [WinterMirror](../../docs/concepts/W2B3/WinterMirror.png) | 1.0 | Two narrow turquoise plates foreshadow the gold-tipped rotating guard. Recasting retires the previous guard before starting another. |
| [PaleGarden](../../docs/concepts/W2B3/PaleGarden.png) | 3.5 | Blue and rose petals spread from both hands. The five server-selected flowers get individual rising curls and ice sprays. Interrupting the heart cancels the channel. |

### Implementation and checks

* `RiftCourtArt.luau` records the 29 cue bindings, color pairs and target details. `RiftCourtFx.luau` follows the posed joints during windup, captures release positions and gives transient geometry its own limit of 14 concurrent scheduler entries. The existing global effect pool also applies. Windups borrow at most six parts and each pad gets at most one extra part, capped at five pads. Trails return before their parents.
* Low quality and reduced motion skip these secondary parts. The existing ability markers and counterplay remain. The additional idle silhouette uses two parts on Full. The detached death scene runs for 0.93 simulation seconds after the rig is released.
* `tests/luau/rift_court_fx.spec.luau` verifies all 29 assigned ability and rig pairs, the original clips, compound targets, 2x playback and cleanup with the real scheduler and stand-ins for rendered parts. The 14 focused suites passed 175 checks. Source lint was clean.

## Requires Manual Validation

The reference place was inspected in Edit through its live effect properties. Transient bursts were not replayed there. The automated checks use simple frame stand-ins, so they cannot measure the projected aim, overlap, color, mobile frame rate or the actual load state of each mesh. Review the real boss rigs at both speeds, especially the split wings, paired pressure rays, interrupted channels, poison pools and the five simultaneous garden flowers. Check that counters stay readable on a full board. The source changes do not adjust damage, selection, cooldowns, skinned rig data or the server clock.

The active Studio client later exercised all 29 moves, with representative releases inspected on a populated board. The initial playback exposed two missing-mesh errors in Wing Gale; the guard fixes were verified on the final run. All assigned moves, lifecycle records and cancellation cases completed without errors. Additional device and speed-specific aesthetic reviews remain manual.
