# UI, Dice Art, 3D Modeling and Asset Production Contract
**Status:** mandatory visual-pipeline requirement. This is an asset-production specification, not a claim that images are already created.

Source art, models, audio and references live in `Assets/`, which is gitignored and local to the owner's machine (it is not in the repository). Per-die model data used in game is in `src/client/Controllers/Dice/*ModelData.luau`.

**Planned:** a full revamp (reskin, new maps and enemies, other dice changes) is described in [REVAMP_PLAN.md](REVAMP_PLAN.md). It is not implemented; this document describes the pipeline as the code works today.

## How a die model reaches the game (current code)
- `src/shared/DiceAssets.luau` is generated (its header names `tools/build_dice_assets.py`, which is not in `tools/` today; `Assets/Models/Dice/pipeline/sync_ids.py` says it feeds that script). It holds, per die id, **7 uploaded Model asset ids (one per tier)**, `Edge` and `Colors`. Every die in `Dice.Types` has a row: C01-C11, R01-R07, E01-E03, E11-E14, L01-L11, M01-M05, S01, S02 (43 dice; `Dice.Pending` is empty).
- `DiceModelService` (server) loads every id with `InsertService:LoadAsset` into `ReplicatedStorage.DiceModels` as models named `<typeId>_<tier>` (batches of 12, low tiers first, retries forever with back-off, sets attribute `Ready` when done). It re-paints each MeshPart: the importer drops glb colours, so parts without a `TextureID` get their colour from `DiceAssets.Colors[id][tier]` keyed by the part-name suffix after the last underscore (`Pips`, `Gem`, `Snake`, `Trim`, ...), textured parts are white; Neon on glow suffixes (`Gem`, `Eye`, `EyeL`, `EyeR`, `Drip`, `DripHi`, `Marks`, `Pips`, `Stars`, `Core`, `Glow`) for every rarity except Common and Rare; parts are anchored, non-colliding, no shadow.
- The client (`Dice/Visuals.luau`) clones `DiceModels/<typeId>_<tier>` and preloads all 7 tiers per die; a die with no model is invisible (there is no flat fallback). The die is a **4-stud cube** on the board (`DICE_SIZE = 4`; `Assets/Models/Dice/README.md` records the 2026-11-26 change from 2.5). The `*ModelData.luau` modules (Common, Rare, Epic, Legendary, Mythic, Secret, NewCommon, NewRare, NewEpic) hold per-rarity data (pip `Layouts`, baked texture strings, style tables); per the comment in `Visuals.luau` they only supply the variant model's name, the geometry itself is the uploaded model.
- So a new die needs: an uploaded Model per tier (7), part names `<Die>_<Part>` with a colour-suffix the table knows, a `Colors` row, and `Config/Dice` + Display rows. Weapons are separate: `src/shared/WeaponAssets.luau` holds one Model id plus part colours each for `WoodenBat` and `Icicle`.

## Non-negotiable generation rule
- **All new UI art** must be generated through ChatGPT image generation: full panels, buttons, frames, rarity borders, symbols, icons, bars, backgrounds, prompts, overlays, currency art, shop/chest imagery, HUD elements and gameplay cards.
- Do **not** stitch unrelated stock/old sprites together or construct a "new" design by splicing existing sprites. **Exception:** existing internally owned assets may be cleanly edited or extended if doing so introduces no distortion, clipped detail, seams, copyright uncertainty or inconsistent appearance.
- **Every new dice** needs **ChatGPT-generated UI art AND ChatGPT-generated large single-sheet 3D modeling breakdown** (exploded/blown-up components + orthographic reference views). Never substitute procedural thumbnails, borrowed art or text-only descriptions for these deliverables.
- Generated image ≠ final Roblox model. Artists model in Blender/Meshy/etc. from original references; final exported mesh/texture assets validated independently.

## Art direction (proposed)
Playful readable collectible dice (toy-like bevels, chunky pips, distinctive silhouette). Vibrant magical effects with restrained screen clutter; readable at 48–64px and in a 15-cell phone landscape board. Each rarity adds a recognizable non-color visual language: Common plain etched corners, Rare patterned rim, Epic luminous runes, Legendary floating accent, Mythic celestial rings, Secret masked unknown motif (two Secret dice exist: S01 Wyvern and S02 Doomsday). Glow should not obscure pip count; 7-pip is a large **star**, visually unmistakable.

## Required dice asset package — 43 dice in `Dice.Types`
Per each stable ID C01–C11, R01–R07, E01–E03, E11–E14, L01–L11, M01–M05, S01, S02 (the first 19 were the original release set: C01–C07, R01–R05, E01–E03, L01, L02, M01, S01):
1. **UI beauty art**: front/isometric view with pip/star, clean silhouette, 1:1 large render and a cropped inventory card variant, both generated with ChatGPT image generation; no label embedded unless requested.
2. **One large clean 3D breakdown image** generated with ChatGPT: front, rear, left, right, top, bottom, three-quarter views, **exploded component layout** with parts separated and identified (cube base, bevel/chamfer, pip inserts, motifs, rune strips, floaters, VFX mount points), dimensions/proportions and consistent orientation, material & color callouts and how moving parts animate.
3. **Gameplay VFX conceptual art** generated through ChatGPT: projectile, hit, ability trigger, status ring and merge cue. All visual effect concepts must be distinct.
4. **Model brief:** dimensions in Roblox studs, pivot/origin and forward/up conventions, collision and bounds, low-poly mesh budget, material/texture channels, idle+attack+special animation plan, LOD and accessibility alternative to color.
5. **Export:** separate versioned source art, 3D source file, meshes/materials and thumbnails; maintain a manifest mapping stable IDs to assets and approval state.
6. **QA:** compare modeled object to generated reference; rotate through all orientations; verify star and pip visibility at match scale and team 2-player scale; no clipping/holes/overlap, no unintended seams; ensure fx pooling and phone performance.

## UI generated asset checklist
- Lobby home, world selection, stage card, Play menu (Solo, Co-op, Duel queue, stage rows and an INFINITE row), leaderboards (built: `Leaderboards.luau`, `LeaderboardService`).
- HUD wave/boss/progress, 15-cell board, spawn button and MP meter, dice detail tooltip, in-match upgrade strip, shared lives/team portraits, pause/reconnect.
- Match HUD art (status bar, divider, hearts, blank upgrade tile) was documented as cut from `Assets/UI/new/game hud/game-hud-without-text.png`; that file is not in the local `Assets/UI` today (`Assets/UI/game hud` holds only `mockup.png`), so the source is unverified; the summon pill and gear reuse `SharedSprites.PillPurple` and `Sprites.Hud.Gear`; dice and text are drawn in code.
- Collection rarity filters, dice cards, locked state, detail/compare, level/copies, crafting.
- Gold/Gem wallets, rotating store cards, purchase confirmation, chests, exact pre-open odds, duplicate conversion, pity tracker, Robux offer disclosures and receipt failure state.
- Daily/weekly quest, profile upgrades, achievements, world clear, rewards, loss, guidebook and settings.
- Full unstitched base panel and button images; if 9-slice is used, **use genuine stretch-safe regions** with visually seamless trim. Otherwise scale complete images with preserved aspect ratio. Do not stretch ornamental borders.

## UI responsive implementation
- Desktop and **landscape phone**: safe-area-aware frames and constraints; board and combat path remain visible; minimum 44×44 pixel/equivalent touch targets, ≥8px internal padding, readable text hierarchy.
- Use asset-true aspect ratios and explicit scale modes. Test wide desktop, narrow laptop, small landscape phone. Ensure longer translations/numbers do not clip.
- Avoid panel nesting that causes border seams; use one full asset for each decorative full frame if 9-slicing would create a visible split. Never interpolate differently sized icons into mismatched cells.
- All art approved against a single palette and layout reference before production of new sheets. Keep a style guide with color hex values, edge widths and outline widths **after a reference direction is selected**; don't invent brand colors as a locked requirement.

## Production workflow
Design brief → original ChatGPT image generation → visual approval → detailed ChatGPT modeling breakdown → 3D model → reference QA → in-engine previews at realistic device resolutions → final integration and manifest update. If a dice is modified, update **both** its UI art and modeling breakdown rather than allowing visual mismatch. Record prompt, version, dimensions and source/rights for every approved asset. Never claim an image was generated until an actual artifact exists.

## Asset acceptance gates
- Original dice portrait + breakdown packages for every die in `Dice.Types` (43 today).
- 100% of gameplay-critical HUD frames/icons can be traced to approved original ChatGPT generation (or a cleanly modified owned preexisting asset).
- All frames, text and sprites readable/undistorted at smallest supported landscape phone; star pips and rarity have non-color cues.
- All costs, probabilities and currency labels are readable without obstructing the path.
