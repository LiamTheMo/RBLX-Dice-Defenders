# Model budget audit (2026-12-15)

Numbers from `tools/audit_model_budget.py` (reads glTF headers only). Nothing here was changed except the 8 World 1 enemies (see `docs/ENEMY_W1_CHECK.md`).

## Dice (src `Assets/Models/Dice/_v2`, ids in `src/shared/DiceAssets.luau`): 43 dice x 7 tier models = 301 GLBs

| tier model | models | tris min | mean | max | texture | MB mean |
|---|---|---|---|---|---|---|
| 1 | 43 | 940 | 1019 | 1108 | 1024 px | 0.17 |
| 2 | 43 | 1480 | 1559 | 1648 | 1024 | 0.21 |
| 3 | 43 | 2020 | 2099 | 2188 | 1024 | 0.25 |
| 4 | 43 | 2560 | 2639 | 2728 | 1024 | 0.29 |
| 5 | 43 | 3100 | 3179 | 3268 | 1024 | 0.33 |
| 6 | 43 | 3616 | 3695 | 3784 | 1024 | 0.36 |
| 7 | 43 | 796 | 875 | 964 | 1024 | 0.15 |

Total 647,872 tris, 75 MB. Heaviest: tier 6 of L06/L07/L08/L11/S01/S02 (3784), then L01-L05/L09/L10/M01-M05 (3768). Every model carries one 1024 px texture (301 of 301).
Spread between dice of the same tier is only about 170 tris (the dice share the base), so per-die trimming gains little.
Recommendation (PROPOSAL, ask the owner first, dice rules are strict): (1) run `tools/enemies/cull_hidden.py` on a copy of 3 dice (one tier 1, one tier 6, one Legendary)
and report how many faces are never visible (the build-on chain stacks layers, so buried faces are likely; a board die is seen from the top at 6-12 studs); (2) test
512 px textures (4x less texture memory, 301 x ~0.7 MB) on one die against the 1024 one at board distance; (3) only if both look identical, apply per tier. No change made.

## Lobby (`Assets/Models/Lobby`, 193 GLBs, 376,602 tris, 32 MB)

Heaviest v3 pieces: RollingStation 21,180, Merchant 19,908, Map 19,315, Dock 18,160, Crafting 17,503, PlayPortal 16,692, Airship 11,904 (all untextured: flat colours),
v2 MainBuilding 9,886 (256 px), DiceMonument 8,958 (512 px), PortalVortex2 7,883, Lighthouse 7,840, Bridge 7,784, Island_L 7,596. 144 of 193 GLBs have no texture, the others use 16-1024 px.
Recommendation: lobby props are seen close and once per session, but the top 7 pieces are 12-21k tris each (~120k): a visibility cull (`cull_hidden.py`, 1 pose, rays 300) is
the cheap first try (interior faces of buildings, undersides on the ground); expect 20-40%. Not applied.

## Old enemies and bosses, world arenas
- Old role models (Grunt/Runner/Brute/Boss, GoblinKing etc.) live only inside the place (`ReplicatedStorage.EnemyModels`), no source files in the repo: triangle counts cannot be measured here.
  Roblox exposes no triangle count API for a MeshPart; measure in Blender from the original assets or via the Studio Mesh stats overlay. Open item.
- `Assets/Models/Worlds/_v2` holds 937 FBX files and no GLB (not audited by tris; needs Blender). Proposed: run the same header audit on the FBX via a headless Blender script.

## Enemies (World 1, applied)
Original 52,370 tris -> 25,396 (-52%): hidden-face removal 20,302 + decimation 6,672 (per model in `docs/ENEMY_W1_CHECK.md`). Textures stay 1024 px each (8 x ~0.55 MB PNG).
