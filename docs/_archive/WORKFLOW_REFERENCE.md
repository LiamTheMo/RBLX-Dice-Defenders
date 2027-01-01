# Workflow reference: how assets are built today

Audit of 2026-12-15. Read-only study of `Assets/` (gitignored, owner's machine only), `tools/`, `research_notes/`, `snapshots/`, `cinematic/`, `build/`, `HANDOFF.md`, `docs/ART_PIPELINE.md`, `docs/BOSS_VFX.md`, `docs/_archive/NEW_DICE_ART_PROMPT.md` and the auto-memory notes. Everything below was seen in a file; section 6 lists what was not. Paths are relative to the repo root unless absolute.

## 1. Folder map

`Assets/` has four top-level folders: `Badges`, `Models`, `SFX`, `UI`.

| Path | Holds |
|---|---|
| `Assets/Badges/*.png` | 14 badge icons (BossDie, FirstRun, Roll<Rarity>, Wave30..Wave200). Badge creation is blocked on an MCP scope (memory `badges-bundles-2026-12-08`). |
| `Assets/Models/README.md` | Units, axes, FBX preset, export rule for all models. Read first. |
| `Assets/Models/Dice/` | 43 dice. Per-rarity folders `Common/ Rare/ Epic/ Legendary/ Mythic/ Secret/` each with `<Rarity>.blend`, `build_<rarity>.py`, `asbuilt.json`, `spec.md`, `exports/`, `previews/`, `rounds/`, `_chain/`, and per-die folders (`Common/C01_Pebble`, ...). Also `UNIFIED_SPEC.md` (agent rules), `README.md`, `REPORT.md`, `ledger.md`, `plan.md`, `MODELLER_BRIEF.md`, `dice_params.py` (shared numbers, colours), `creature.py` (snake/wolf/dragon helpers), `uploads.json` (concept dice ids), `dice_ids_rd.json` (final per-tier ids), `pipeline/`, `reference/`, `_vfx/`, `_work_vfx/`, `_LM/`, `_research/`, `_removed/`. |
| `Assets/Models/Dice/pipeline/` | Current dice factory: `dice_kit.py`, `build_dice.py`, `data/<ID>.py` (one data file per die, C01..S02), `dice_upload.py` (Open Cloud), `sync_ids.py`, `moderation_precheck.py`, `derived/` (square icons `C01_square.png` ...), `meshes/`, `textures/`, `verify/`, `vfx/` (`textures/assets.json`), `upload_results.json`. |
| `Assets/Models/Dice/reference/` | `concepts/` (rarity concept sheets, `all.png`); `v1.00 Release/` (per-variant `<id>-<name>.png` model sheets, `v1 release references.png` master, `new/_RD/upload_manifest.json`, `cutscene/` with audio briefs, `_job/` scripts, `audio_v2/`). |
| `Assets/Models/Dice/_vfx/` | VFX knowledge and rulings: `KNOWLEDGE.md`, `rulings.md`, `BUILDER_BRIEF.md`, `ledger.md`, `shared/` (Shared_FX), `portal/`, `uploads.json`. Also `Dice/VFX_REPORT.md`, `VFX_OWNER_LIST.md`. |
| `Assets/Models/Lobby/` | `v1/`, `v2/`, `v3/` (current: one folder per prop, e.g. `Airship`, `Play Portal`, `Rolling Station`, `Map/` with `assemble_lobby.py`, `layout.json`, `placements.json`), `ORCHESTRATION_PROMPT.md`, `REPORT.md`. Tools in `v1/tools/` and `v2/tools/` (`studio_map.py`, `part_colours.py`, `fbx_bbox.py`, `check_asbuilt.py`). |
| `Assets/Models/World1/` | Harbor island arena. `Map/` (`build_world1.py`, `blends/World1_{solo,1v1,coop}.blend`, `placements_<layout>.json`, `uploads_world1.json`, `camlib.py`, `fit_cameras.py`, `detect_pads.py`), `Kit/` (one folder per piece: Pad, Rock, Seawall, RouteStraight...), `Arena/`, `Harbor/`, `Enemies/` (`Normal/ Fast/ Miniboss/ Boss/`, `uploads.json`, `layout.json`), `reference/{solo,1v1,coop,shared}`, `_study/`, `REPORT.md`, `ledger.md`, `ORCHESTRATION_PROMPT.md`. |
| `Assets/Models/World1/Enemies/Boss/` | The three bosses `Goblin King/ Cursed King/ Court Jester/` (each: `build_<boss>.py`, `<Boss>.blend`, `rig/` with `build_rig_*.py`, `rig.json`, `part_colors.json`, `anim/`, `reference/`, `ref_crops/`, `previews/`, `uploads.json`), `ledger.md`, `STUDIO_CHECK.md`, `tools_portraits.py`, `aura concepts/`. |
| `Assets/Models/World2/`, `JJKWorld/` | Same layout as World1 (`Map`, `Kit`, `Enemies/{Normal,Fast,Elite,Boss}`, `_study`, `ledger.md`, `REPORT.md`, `ORCHESTRATION_PROMPT.md`, `status.csv`, `WIRING_CHECKLIST.md`). World2 also has `Transport/AirshipSnow`. World2 boss upload helpers are in `World2/Enemies/Boss/_tools/` and `_job/upload_group.py`. |
| `Assets/Models/Weapons/` | `WoodenBat/`, `Icicle/` (each `build_*.py`, `spec.md`, `anim/`, `exports/`), `_wiring/`, `_study/`, `studio_captures/`, `WEAPON_SERVER_CONTRACT.md`, `STUDIO_CHECK.md`, `uploads.json`. |
| `Assets/Models/calibration/` | Two FBX export-preset tests plus `raw_check.json` (question settled, see 4). |
| `Assets/SFX/` | `bgm/` (Lobby.ogg, InGame.ogg), `game/gameplay` (Victory, Defeat, dice_hit_1-4...), `game/rolling anim` (Roll_<Rarity>.ogg), `roll/`, `trait/`, `ui/` (UiClick, Reward*...), `weapons/` (+ `uploads.json` with asset ids). |
| `Assets/UI/` | One folder per menu: `bag menu codes menu daily menu game hud lobby hud play menu quests menu result menus roll menu settings menu shop menu`, plus `icons/` (`currency dice hologram menus portraits potion ranks shop status tablets weapons`), `icon thumbnails/`, `old/`. Typical menu folder: `mockup.png` (target), `sheets/`, `export/` (cut PNGs + `manifest.json`), `qa/`. `Assets/UI/new/` is an empty folder today. |
| `research_notes/Blender game asset modeling/` | 11 notes: `pro_workflow_fundamentals.md`, `reference_matching_visual_qa.md`, `roblox_technical_requirements.md`, `roblox_art_style_readability.md`, `stylized_creature_modelling.md`, `bpy_procedural_modelling.md`, `blender_mcp_and_llm_3d.md`, `claude_design_and_vision.md`, plus three `*_round2.md`. |
| `snapshots/flight_fix8/`, `flight_fix12/` | `<DieId>_before.luau` backups of dice VFX profiles before a tuning round (revert source). |
| `cinematic/` | `01_arena_flythrough.mp4`, `01_dice_roll_clean.mp4` (promo captures). |
| `build/` | Throwaway test places (`*.rbxl`, `rbxmk`), audit Lua (`audit-common-vfx-*.lua`, `compare-dice-*.lua`) and test logs. Not an asset source. |
| `tools/` | `make_cutscene_sfx.py` (numpy/scipy synthesiser for the 3 boss cutscene sounds, writes OGG + WAV + `manifest.json` into `.../cutscene/audio_v2/`), `snaploop.ps1` (grabs Studio window screenshots in a loop), `vfx_lab.luau` (Studio-only VFX lab, never shipped), `sim/` (balance simulator: `lib.py search.py stages.py tune.py traits_study.py chain.sh run_base.sh`, specs). |

## 2. Pipeline per asset type

Common to all 3D: reference image (ChatGPT-generated, per `docs/ART_PIPELINE.md` and `docs/_archive/REVAMP_ORCHESTRATION.md`: 360 turnaround + hero view + blown-up detail on one sheet) -> study (crop and measure into `ref_crops/`, `_study/`) -> Blender build script -> export FBX -> Open Cloud upload (group 33284082) -> id recorded in a JSON next to the asset -> id copied into a generated or hand-kept `src` module -> Studio check.

### Dice
1. Reference: `Assets/Models/Dice/reference/concepts/` (body, pips, trim, gems, creature) plus `reference/v1.00 Release/<id>-<name>.png` (colours, top pattern).
2. Data: `pipeline/data/<ID>.py`; shared numbers `Dice/dice_params.py`; rarity base `.blend` (`Common/Common.blend`, `Epic/Epic.blend`, ...) loaded by `pipeline/dice_kit.py`; `pipeline/build_dice.py` builds the 7 tiers. Older per-rarity builders (`Common/build_common.py`, `Epic/build_epic_variants.py`, `tools/build_common_variants.py` named in memory) form the build-on chain.
3. Export: `official` preset FBX/GLB, `use_selection=True`; tier GLBs go to `pipeline/meshes/`, top textures to `pipeline/textures/`.
4. Upload: `python Assets/Models/Dice/pipeline/dice_upload.py [--only C01_top] [--dry]`; key in env `ROBLOX_API_KEY`; creator forced to group 33284082; names `Dice_<ID>_<tier>`; resumable via `assets.json`; a known id gets a new revision (PATCH). Result in `reference/v1.00 Release/new/_RD/upload_manifest.json`.
5. Registry: `python Assets/Models/Dice/pipeline/sync_ids.py` writes `Assets/Models/Dice/dice_ids_rd.json`; then `tools/build_dice_assets.py` (named by the header of `src/shared/DiceAssets.luau`, see 6: not in the repo) regenerates `src/shared/DiceAssets.luau` (7 ids per die + `Colors`).
6. Wiring in src: `src/server/Config/Dice.luau` (stats, `Types`, `RELEASED`), `src/shared/Display.luau`, `src/server/Services/DiceModelService.luau` (loads ids into `ReplicatedStorage.DiceModels/<id>_<tier>`, repaints by part-name suffix, Neon on glow suffixes), `src/client/Controllers/Dice/Visuals.luau` + `<Rarity>ModelData.luau`. The importer drops colours, so every part name needs a suffix the `Colors` table knows (`Pips Gem Snake Trim Eye ...`).
7. Dice UI art: `Assets/Models/Dice/pipeline/derived/<ID>_square.png`; prompts in `docs/_archive/NEW_DICE_ART_PROMPT.md` (style lock Part A, per-die Part B; marked historical in that file).

### Creatures and bosses
1. Reference sheet in the boss folder (`Goblin King/reference/`), cropped to `ref_crops/`.
2. `Assets/Models/World1/Enemies/Boss/<Boss>/build_<boss>.py` makes the `.blend`, `exports/`, `asbuilt.json`, `mesh_stats.json`, `compare.png`.
3. Rig: `rig/build_rig_<boss>.py` -> `<Boss>_Rig.blend`, `rig.json`, `part_colors.json`, `rom_report.json`. Rigid MeshParts plus Luau-built Motor6Ds; walk = `walk.json` + `WalkPlayer.luau` in `anim/` (no animation asset exists).
4. Upload via Open Cloud Model; ids in `Boss/uploads.json` ("current" key); portraits via `tools_portraits.py` as Image assets.
5. Wiring: the importer flattens rigs to RootPart and drops colours, so `EnemyModels.<Boss>` is built in Studio with an InsertService + Motor6D builder, colours from `part_colors.json` (memory `bosses-build-status`). src side: `src/shared/Bosses.luau`, `src/client/Controllers/BossAbilityData/<Boss>.luau`, `BossWalkData/`, `BossAbilityPlayer.luau`, `BossWalk.luau`, `BossPortraitSprites.luau`, `EnemyRig.luau`, `EnemyView.luau`. Regular enemies: `World1/Enemies/{Normal,Fast,Miniboss}` with combined + per-part ids in `World1/Enemies/uploads.json`.
6. Checklists: `Assets/Models/World2/Enemies/WIRING_CHECKLIST.md`, `JJKWorld/Enemies/WIRING_CHECKLIST.md`, `Boss/STUDIO_CHECK.md`.

### Maps and worlds
1. Reference: `World1/reference/{solo,1v1,coop,shared}/` mockups (e.g. `solo/01-arena-modeling.png`).
2. Kit pieces: `World1/Kit/<Piece>/` builders (`_b1_common.py`, `_w1_masonry.py` helpers).
3. Assembly headless: `World1/Map/build_world1.py` -> `blends/World1_<layout>.blend`, `placements_<layout>.json`; camera fit with `fit_cameras.py`, pad detection with `detect_pads.py`; World2 equivalents `build_world2.py`, `fit_cameras_w2.py`, `detect_pads_w2.py`.
4. Upload meshes + baked textures to group; ids in `World1/Map/uploads_world1.json` (World2: `_upload_list.json`, `_ids.txt`).
5. Studio assembly under `workspace.World1` (Solo x=5000, OneVOne 5400, Coop 5800) from the placements JSON; steps in `World2/Map/STUDIO_STEPS.md`. Lobby analogue: `Lobby/v1/tools/studio_map.py` (layout.json -> assemble.luau) and `Lobby/v3/Map/assemble_lobby.py`.
6. Gameplay layout lives separately in `src/shared/Layout.luau` (does not match the mockups; open owner decision, `World1/REPORT.md`).

### UI sprites and menus
1. Mockup per menu: `Assets/UI/<menu>/mockup.png`, plus ChatGPT-generated sheets (`lobby hud/sheets/*.png`).
2. Cut into `export/*.png` with a `manifest.json` of rects (`Assets/UI/lobby hud/export/manifest.json`). The slicer scripts `tools/slice_*.py` named in `Sprites.luau` and memory are NOT in `tools/` today (see 6).
3. Upload each PNG with Open Cloud `POST /assets/v1/assets`, assetType Image, `creationContext.creator.groupId = "33284082"`, poll `/assets/v1/operations/<id>`; NEVER `mcp__Roblox_Studio__upload_image` (user-owned, fails to load).
4. Registry: one `*Sprites.luau` per menu under `src/client/Controllers/` (`Sprites.luau` HUD, `SharedSprites`, `Bag/BagSprites`, `Shop/ShopSprites`, `Roll/RollSprites`, `Play/PlaySprites`, `Codes/CodesSprites`, `Daily/DailySprites`, `QuestLog/QuestSprites`, `Results/ResultsSprites`, `Settings/SettingsSprites`, `RankSprites`, `BossPortraitSprites`). Literal `rbxassetid://` ids are only allowed in `*Sprites` modules (a Preload test enforces it). Gems/coins in any menu reuse `Sprites.Gem` / `Sprites.Coin`.
5. Check in Studio with the EmulateSize hook (section 4).

### Audio
- Files in `Assets/SFX/**.ogg`; upload as `assetType Audio` to the group (`Assets/SFX/weapons/uploads.json` shows the record: group, per-file assetId, operation). Wiring: `src/client/Controllers/UiSounds.luau`, `Roll/Cutscene/RollCutsceneSounds.luau`, `src/shared/WeaponSounds.luau`.
- Boss drop cutscene sound: `python tools/make_cutscene_sfx.py [cutscene_dir]` -> `.../cutscene/audio_v2/` -> `cutscene/_job/upload_audio.py` -> `_job/gen_audio_ids.py` generates `DropCutsceneAudioIds.luau` (do not edit). Briefs: `cutscene/AUDIO_GRAND_PACK.md`, `M0x_*_audio_brief.md`.
- Where the lobby/ingame BGM and the `Assets/SFX/roll|trait|ui` ids are registered: not traced (see 6).

### VFX
1. Rules: `Assets/Models/Dice/_vfx/KNOWLEDGE.md` (budgets, recipes, a "mesh, not sprites" rule that the 2026-11-27 note and memory `dice-base-models-and-emitter-vfx` supersede: ParticleEmitters through FxLib/EmitterLayers, built-in engine textures, no 2D sheets) and `_vfx/rulings.md`.
2. Per-die profile lives in src (EmitterLayers specs); look compare is done in Studio Play with `tools/vfx_lab.luau` pasted via `execute_luau` (`Lab.Cutscene(...)`, `Lab.Aura(...)`, `Lab.Clear()`); snaps by `tools/snaploop.ps1`; revert copies in `snapshots/`.
3. Custom flipbook/streak textures: `Assets/Models/Dice/pipeline/vfx/textures/assets.json` -> `tools/gen_fx_textures.py` (generates `src/client/Controllers/Effects/FxTextures.luau`; script not in `tools/`, see 6). Meshes: `_vfx/uploads.json` -> `tools/gen_fx_meshes.py` -> `Effects/FxMeshes.luau` (also absent).
4. Boss drop cutscene and auras: `docs/BOSS_VFX.md` (timeline single source `src/shared/DropCutscene.luau`, director in `src/client/Controllers/Play/DropCutscene/`).
5. Engine facts: memory `vfx-trail-orientation-rule` (trails: `emit_dir = "Front"`, `att_offset` z = size x (0.85 - 0.75 x squash) capped at 6; Grid2x2/4x4/8x8 flipbooks only; budget per dieKey).

## 3. Owner's standing rules (from memory and repo docs)

- Style: "Chunky, faceted, low-poly toy look... Flat colours with one soft highlight and one soft shadow per face" (`docs/_archive/NEW_DICE_ART_PROMPT.md` Part A); bosses follow the "boss-model house style (faceted, chunky, low-poly but highly detailed, flat colours)" (skill `model-prompt`). Thick dark outline, readable at 48-64 px. Not verified: whether the faceted flat style stays after the revamp (`REVAMP_ORCHESTRATION.md` lists it as an owner decision).
- Dice size: authored as a 2.5-stud cube (owner 2026-11-17); owner 2026-11-26 made the die 4 studs (`Assets/Models/Dice/README.md`, `UNIFIED_SPEC.md` rule 4: blends built at +-1.25 and scaled x1.6 at export); the board renders 5.0 studs per `World1/REPORT.md`; `docs/ART_PIPELINE.md` says 4. Memory still says 2.5. Ask before changing.
- Dice (`Assets/Models/Dice/UNIFIED_SPEC.md`): modify never remodel; build-on chain Common -> Rare (glowing pips) -> Epic (+ Trim + 4 side gems, `Epic/Epic.blend` is the owner-edited source) -> Legendary/Mythic/Secret (+ creature); shared parts vertex-identical (`core_hash` in `asbuilt.json`); pips diameter 0.704, grid +-0.88, 16 segments, flush; 7 tiers (1-6 pips, 7 = star) with the pattern baked as a texture on the top face only; scales/fur/plates/gems are geometry, never textures; every part its own mesh `<Name>_<Part>`, one material, Z up, front -Y, right +X, origin at centre, transforms applied; trim 0.015-0.04 above the surface, tone-on-tone, never changes the outline.
- Every die from its rarity base model; creatures copied from the base and recoloured only; VFX = ParticleEmitter/Beam/Trail, never 2D sprite sheets (memory `dice-base-models-and-emitter-vfx`).
- Process: independent review loops with fresh agents (sheet vs render boards), measure rather than eyeball, open every listed image; no approval stops between dice (pick the recommended option, record a ruling); send photos each time a model finishes (memory `send-photos-on-model-finish`).
- Agents: Sonnet/Haiku only for dice work, never Opus or Fable; one owner per shared builder file; never touch git from asset agents (`UNIFIED_SPEC.md` rule 8).
- Uploads to group 33284082 need no go-ahead; publishing the game does (periodic publishes at stable checkpoints allowed 2026-12-06).
- Menus: all reward cells one identical square size; menus copy an existing menu's code; icons over text; arrows over blacked-out spotlight for instructions (`REVAMP_ORCHESTRATION.md`).
- Originals only: no licensed names, characters or songs.
- Git: no AI names or co-author trailers in git artifacts of this repo (memory `no-ai-attribution`; the session reminder to add a trailer conflicts, memory takes precedence per its own wording).

## 4. Known traps

- Studio `upload_image` is user-owned and fails here; use Open Cloud with groupId 33284082.
- FBX axes: Blender (x,y,z) -> Roblox (-x,z,y); front -Y faces Roblox -Z; sizes exact; the importer drops colours (grey Plastic) so re-apply by part-name suffix; inserted models arrive yawed as a package (drop the PackageLink, `PivotTo` an unrotated CFrame). Rigs are flattened to RootPart on import.
- Blender MCP: never export under `temp_override(scene=...)` for a scene no window shows (hangs, drops the MCP; set `bpy.context.window.scene` first, plain context, `use_selection=True`). `traceback.print_exc()` is invisible; print `traceback.format_exc()`. If the MCP stops answering, restart Blender and continue. Parallel agents use headless `"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b file --python script.py`; the live MCP is single-instance. A library `.blend` such as `Common.blend` cannot be the open file.
- Builders no longer reproduce some saved blends (`build_epic.py` would erase the 4 gems; gem swap lives in the `.blend`); builders were written for a live session, so run headless through a driver.
- Open Cloud grant for the Studio Assistant lapses ("Invalid Grant"); the owner re-grants it in Assistant Settings -> MCP Permissions. `studio_id` changes whenever Studio reopens: call `list_roblox_studios` each session.
- Studio work goes in the "Test Place" tab (placeId 124755072791016) unless the owner says otherwise; the main place (121755549754914) is the owner's. Stop Play and restore emulation when done.
- `execute_luau` in Play has its own module cache: read the real GUI/workspace and call remotes with a high seq (`Remotes.Start:InvokeServer(100000)`) instead. Rojo (port 34872) can miss a file replaced by `mv`; compare Source length to disk before trusting captures.
- Phone captures: set `PlayerGui.Lobby.Root.Size` and `Root:SetAttribute("EmulateSize", Vector2.new(w,h))` (sizes 844x390, 667x375, 1672x941 with a UIScale), mind the 58 px Roblox top bar, restore Root.Size afterwards. `screen_capture` once returned only dark frames. Example script: `Assets/UI/roll menu/qa/measure.luau` (path from memory; `qa/` not seen under `roll menu/`).
- Trails: VelocityParallel draws the head toward velocity (see VFX 5). A trailing `--` comment can swallow a `lifetime =` written after it. A sprite agent once wiped 20 registrations from `FxTextures.luau`: regenerate and diff.
- Creatures (snake, wolf, dragon) plateaued at 4-5/10 after ~27 Sonnet rounds and were put on hold (2026-11-22); the pip-visibility gate is "no more than 20% of a front/right/top pip hidden".
- Bosses: none passed the visual gate at the 3-round limit (`Boss/ledger.md` FINAL STATUS); `STUDIO_CHECK.md` says the Studio check was not run.
- Shared checkout: parallel sessions share one git index; re-check staging and commit only own paths. StyLua via Aftman fails; run `C:\Users\asus\.aftman\tool-storage\JohnnyMorganz\StyLua\2.6.0\StyLua.exe`; no CI.
- Literal `rbxassetid://` outside `*Sprites` modules fails a Preload test; generated modules (`DiceAssets`, `FxTextures`, `FxMeshes`, `DropCutsceneAudioIds`) must not be hand-edited.
- Texture/audio moderation: audio uploaded 2026-12-13 was still "Reviewing" (`SFX/weapons/uploads.json`); World1 enemy uploads "moderation not polled".

## 5. Best existing references to reuse

| Type | Best example (path) | Why |
|---|---|---|
| Dice body + pips | `Assets/Models/Dice/Common/Common.blend`, `Common/build_common.py`, `UNIFIED_SPEC.md` | Source of the shared core |
| Dice trim + 4 gems | `Assets/Models/Dice/Epic/Epic.blend` (owner-edited) | Owner's own source of truth |
| Dice variant sheets | `Dice/reference/v1.00 Release/v1 release references.png`, `<id>-<name>.png` | Colours and top pattern |
| Dice concept | `Dice/reference/concepts/all.png` | Rarity look |
| Dice data-driven build | `Dice/pipeline/data/C01.py`, `pipeline/build_dice.py` | Current factory |
| Creature (hold) | `Dice/creature.py`, `Legendary/` snake, `Mythic/` wolf | Not at reference level yet |
| Boss house style | `World1/Enemies/Boss/Goblin King/GoblinKing.blend`, `build_goblin_king.py`, `rig/`, `compare.png` | Most complete boss pipeline (visual gate not passed) |
| Regular enemy | `World1/Enemies/Normal/Castle Slime` and `World1/Enemies/uploads.json` | Combined + per-part ids |
| Map kit | `World1/Kit/<Piece>`, `World1/Map/build_world1.py`, `World1/reference/solo/01-arena-modeling.png` | Kit-and-placements method |
| Lobby | `Assets/Models/Lobby/v3/` (props), `v3/Map/assemble_lobby.py`, `v1/tools/studio_map.py` | 25 pieces, sizes verified exact |
| Weapon | `Assets/Models/Weapons/WoodenBat/` (`build_woodenbat.py`, `spec.md`, `anim/`) | Model + anim + wiring contract |
| UI menu | `Assets/UI/lobby hud/` (`mockup.png`, `sheets/`, `export/manifest.json`); `src/client/Controllers/Sprites.luau` | Full mockup -> cut -> id registry loop |
| Currency/icons | `Assets/UI/icons/currency/` (Bundle_*), `icons/dice`, `icons/ranks` | HUD currency icons |
| Audio | `Assets/SFX/weapons/uploads.json`; `tools/make_cutscene_sfx.py` | Upload record format; synthesised pack |
| VFX style | L08 Overgrowth and R04 (owner likes; R04 is the style reference, memory `overgrowth-vfx-keep`); `docs/BOSS_VFX.md` | Owner-approved |
| Cutscene | `src/client/Controllers/Play/DropCutscene/`, `Assets/Models/Dice/reference/v1.00 Release/cutscene/` | Full timeline + audio |

## 6. Could not find or verify

- `tools/build_dice_assets.py`, `tools/gen_fx_textures.py`, `tools/gen_fx_meshes.py`, `tools/slice_*.py` (lobby HUD and menu slicers), `tools/build_common_variants.py`, `tools/merge_rarity_modeldata.py`, `tools/build_dice_assets.py`: named by headers/docs/memory, absent from `tools/`. Copies exist only for `gen_fx_*` under `cutscene/_job/` and `World2/Enemies/Boss/_tools/`. The exact regenerate command for `DiceAssets.luau` therefore cannot be run from this checkout. `Temp_id_bak.py` in the repo root was not inspected.
- `Assets/UI/new/` is empty although `HANDOFF.md` and `Sprites.luau` point to `Assets/UI/new/icons/currency/Trait Crystal.png` and `Assets/UI/new/lobby hud/export/`; the live copies appear under `Assets/UI/icons/` and `Assets/UI/lobby hud/export/`. Memory also cites `Assets\Models\Enemies\Boss\`; bosses now live at `Assets/Models/World1/Enemies/Boss/`.
- The Blender skill scripts (`roblox_fbx.py`, `shapes.py`, `mesh_stats.py`) were not located on disk; the `official` preset is known only through the docs.
- No single Open Cloud upload script for UI images or meshes other than `pipeline/dice_upload.py`, `cutscene/_job/upload_audio.py`, `Lobby/v3/Play Portal/vfx_emitter/upload_tex.py` and `_work_vfx/*/upload_*.py`; UI sprite uploads appear to be ad hoc `open_cloud_invoke` calls.
- Registration points for BGM and `SFX/roll|trait|ui` asset ids, and the reference screenshot-to-Roblox-model process for lobby props beyond `studio_map.py`, were not traced.
- Not opened: contents of `reports/`, most `_study`/`_research` folders, `Assets/Models/Dice/ledger.md`, the 11 research notes (titles only), `Assets/UI/*/qa`, Blender files themselves. Nothing was run; the die size conflict (2.5 / 4 / 5 studs) and the current state of `Boss/ledger.md` FINAL STATUS were not resolved.
- Whether the ChatGPT reference sheets are produced by a script or by hand in the browser: docs say browser; no automation found.
