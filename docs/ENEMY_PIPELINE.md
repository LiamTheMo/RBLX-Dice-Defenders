# Enemy / boss / world pipeline (Meshy), pilot: Rift Crawler (World 1 Grunt)

Status 2026-12-15: **pilot complete.** Output folder `Assets/Models/Enemies/_v2/RiftCrawler/meshy_v2/`. The earlier "download blocked" state is gone: the owner's account downloads GLB freely (no paywall seen, 1,560 credits at start).

## Result
Meshy generation 20 credits (4 min incl. texture), 11,445 tris -> Decimate to **10,000 tris**, 4K colour, 9 bones (Body, Tusk_L/R, Leg_L1-3/R1-3), actions idle 60f / walk 24f / hit 16f / death 36f at 30 fps, FBX 18.7 MB, uploaded to group 33284082 as `Enemy_RiftCrawler_meshy`, asset id **126243568591087** (Approved). Time per model: browser about 6 min, finishing script 2m40 (148 s is the 4K AO bake), upload 30 s.

## Meshy UI click path (new UI, 2026-12; signed in Chrome, tab opened by `navigate https://www.meshy.ai/`)
1. Home "Quick Generate" tab. `find` the file input, `file_upload` the `hero.png` (the 1 view crop of the ChatGPT sheet). The image appears in the prompt box.
2. First dropdown (default "High Detail") -> **Smart Topology** (this auto-switches the model label to "Meshy T3 Preview"; that is expected).
3. Gear icon next to Generate -> "Model Generation Settings":
   - Topology: **Triangle** (default Quad)
   - Poly Count: type **10000** in the number field (default 7500), Tab to commit. (The field later displays 1500 after generation; the result was still ~11.4k faces, so ignore the display.) Verify with JS: `[...document.querySelectorAll('input')].map(i=>i.value)` shows `triangle|10000`.
   - Texture: on; Texture Resolution: **4K** (default); Model: Meshy 7 (default)
   - Pose: None for creatures (A-Pose / T-Pose toggles exist for bipeds/bosses: click `A-Pose` or `T-Pose`)
   - License Private. Escape closes the popup.
4. Generate (20 credits). The workspace opens; mesh appears in ~30 s, texture in ~2.5 min; the first tile in the right-hand list turns coloured. Click that tile.
5. Bottom toolbar green download icon -> "Download Settings" (Resize off, Origin Bottom, Format **glb**) -> Download. File lands in `~/Downloads/Meshy_AI_<name>_texture.glb` (15 MB). Close the tab afterwards.

## Finishing chain (one command, headless, no API key needed)
```
blender -b --python tools/enemies/meshy_finish.py -- <abs glb> <abs out dir> <Name> 10000
```
`tools/enemies/meshy_finish.py` does: import GLB (front is -Y already), save the untouched Meshy base colour as `<Name>_meshy_base.png`, triangulate, Decimate collapse only if over the budget, scale length to 3 studs and put feet on Z=0, shade smooth, **Cycles AO bake (4096, 48 samples, distance 1.2) into a separate image `<Name>_ao_layer.png`**, composite `base * (0.68*AO+0.32)^1.5` into `<Name>_baked_color.png` (the Meshy colour is never overwritten; the cyan eye/crack pixels are masked out of the darkening so they stay bright for Studio glow), build the 9-bone rig with distance-weighted skin (max 4 influences, hand-set bone segments and radii in `WEIGHT_SEGS`), key the 4 actions (world-axis deltas converted to bone space), write `<Name>_anim.json` (per-frame bone quaternion + location, rest head/tail, for a Luau player because the importer flattens rigs), save `<Name>_rigged.blend`, export FBX (-Z forward, Y up, scale 1, textures embedded, all actions), render 8 turntable stills and before/after (Workbench, flat, texture colour).
Other enemies: change only the `BONES`/`WEIGHT_SEGS` block (find feet by clustering vertices with z near min) and the leg/tusk name lists in the action functions.

## Stills
`before_after.png` (Meshy base | baked, 3/4 and front), `turntable.png` (8 angles), `turn_*.png`, `before_*.png`, `after_*.png`.

## Notes and caveats
- Decimating 11,445 -> 10,000 collapses UV-seam edges slightly; no visible change in the stills.
- AO is subtle by design (soft shadow under plates and legs). Raise the 0.68 factor in the script for more.
- Normal/ORM maps from Meshy are not exported to the FBX (only colour); Roblox drops material colours anyway, so the embedded colour texture is the look. In Studio set glow (Neon/particles) by the bright cyan texture regions or a SurfaceAppearance emissive map cut from `_meshy_base.png` (not done).
- Skinned FBX import in Studio and the Luau anim player are NOT tested (no Studio use allowed in this job). Meshy API / `generate_3d` (disabled, needs a key) was not used.
- Reference: `reference_sheet.png` + `hero.png` made earlier in ChatGPT (about 1.5 min); the old 1.83M-face generation remains in Meshy assets and is unused.
- Batching ~30 enemies: loop the browser steps (about 6 min each, 20 credits) then the finishing script; AO bake can be lowered to 2048 (4x faster) if time matters.
