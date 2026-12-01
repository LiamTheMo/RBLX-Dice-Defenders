# Rolling station recon (read-only)

Source folder: Assets/Models/Lobby/v3/Rolling Station/
- spec.md (as built, final round), build_rolling_station.py (545 lines, Blender generator), make_compare.py, asbuilt_RollingStation.json and stats_RollingStation.json (exports), RollingStation_colours.json, RollingStation.blend/.fbx/.glb.
- Map side: Assets/Models/Lobby/v3/tools/studio_map_v3.py, Assets/Models/Lobby/v3/tools/effects/RollingStation.client.luau (87 lines).

## Coordinates
- Blender model space: z=0 courtyard (Roblox Y8), tier top z=6 (Y14), ring and die centre z=28 (Y36). So Roblox Y = Blender z + 8. Centre x=y=0, front is -Y.
- Mesh axis mapping for Roblox (from client.luau header): Blender (x,y,z) to Roblox (-x, z, y). Tilts are baked into the mesh, so the spin axis in Roblox is the ring normal.
- Total: bbox [54.3, 55.65, 39.93], 20992 tris (budget 21k), 26 meshes, no open shells.

## Animated parts (separate meshes, pivot = object origin)
| part | pivot (Blender) | glow | tris | notes |
|---|---|---|---|---|
| RingGoldA | 0,0,28 | no | 804 | R 15.2, section 2.3 x 1.7, corner cut 0.5, 48 segments, 4 cardinal studs (4.6 x 3.2 x 4.6), tilt Rx 7 deg |
| RingGoldB | 0,0,28 | no | 664 | R 12.4, section 1.9 x 1.4, 40 segments, 2 opposite studs, tilt Rz 55 then Rx -62 deg |
| RingPurple | 0,0,28 | yes | 576 | R 9.6, section 1.8 x 1.8, 36 segments, tilt Rz -30 then Rx 45 deg |
| Die | 0,0,28 | no | 790 | cube size 10, bevel 0.95 (2 segments), tumbled by DIE_XF = Rz 38 * Rx 22 * Ry -12 deg |
| DiePips | 0,0,28 | no | 548 | pips 2.5 spacing, hole radius 1.0, 0.5 deep, dish radius 0.78 |
| HologramDisc | 0,0,11.7 | yes | 216 | 36 sides, 23.8 across |
| HologramRings | 0,0,11.7 | yes | 1120 | 22.2 across, 5 emissive rings |
| LightColumn | 0,0,11.8 | yes | 48 | tapered cone, radius 2.6 to 0.4, 7.5 tall; spec says Transparency about 0.7 in Studio |

Die size (asbuilt raw bbox after tumble): Die 13.62 x 15.53 x 13.67; DiePips 11.28 x 12.33 x 11.12. The uncut cube is 10 units per side.
Die faces: 3/5/3 pips visible, hidden 4/2/6 (spec).
Ring extents (asbuilt): RingGoldA 35.0 x 33.6 x 6.6; RingGoldB 18.9 x 23.3 x 23.9; RingPurple 19.9 x 17.0 x 15.3.

## Static parts (origin 0,0,0)
Apron (APRON_R 27.0, APRON_T 0.6), ApronJoint, Gold, TierBrick, TierMortar, TierTop (TIER_R 18.9, TIER_TOP 6.0), DrumWall, DrumPanel, StairBody, StairTread (7 steps, S_FRONT 27.9), Stone, Wood, Bush, Flower, Grass, DrumStar (glow), Crystal (glow), LanternGlass (glow).
Flights (stairs flanks): yaw 0 and +-52 deg. Full palette is in the build script PALETTE and in spec.md.

## Discrepancies to resolve before tuning
- Gold A: code comment says tilt 12 deg, code and spec and client.luau say 7 deg. Use 7.
- Purple: code comment says about 70 deg; code is Rx 45 and Rz -30. Spec and client.luau agree with the code.
- Gold B: code comment says about 45 deg; code is Rx -62 after Rz 55. Spec agrees with the code.
- spec.md says Purple is smaller than R3's 32 by request. Not verified in Studio.
- spec.md Not verified: Studio import, Neon/transparency values, glow strength, ring spin in Studio.

## Existing motion (tools/effects/RollingStation.client.luau)
- RunContext Client script. Finds workspace.Lobby_v3.Pois, RANGE 150 (distance cull, studs).
- Gold rings and purple ring turn 8.0 s per turn about their own tilted axes (purple opposite). RINGS table holds the normals in Roblox space.
- HOVER = {"Die", "DiePips"}: die hovers +1/0/-1/0 studs with sin(2*pi*t/8).
- Die rotation is not animated by this script (the tumble is baked into the mesh).

## How studio_map_v3.py embeds effects
- EFFECTS = TOOLS / "effects" (line 16).
- main() (L450-452) reads every tools/effects/*.client.luau (sorted) into one Lua table: name (file name minus .client.luau) = [==[ source ]==].
- Writes chunk 50_effects.luau from EFFECTS_LUA (L315-326). For each entry it destroys any old child of Lobby_v3.Effects with the same name, creates a Script with RunContext = Client, sets Source, and parents it to Lobby.Effects. Prints "effects installed".
- The Effects folder is in the container list (L106 and L340).
- Trap: a source containing ]==] breaks the long string.
- Other chunks: 40_colliders, 55_lantern_lights (tools/lantern_lights.luau), 60_verify, 99_rollback.
- PointLights are added at build time (L33 comment) with scripts scaling Brightness via "Base".

## Relevance to the roll cutscene
- The station is the lobby ambient prop (the floating die and rings above the spiral platform). The storyboard's die and rings are described as the same family, so the cutscene can reuse these meshes (Die, DiePips, RingGoldA/B, RingPurple) as a visual reference or as the rolled-die source.
- The storyboard's "actual rolled model" comes from Assets/Models/Dice, not from this station die.
- Ring tilts in the storyboard should match the station (7, 45, -62 deg), so the cutscene does not drift from the lobby set piece.
