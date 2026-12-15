# Dice pipeline (v2 bases, data-driven)

Paths are relative to `Assets/Models/Dice` unless noted. Blender: `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`.

## Order of operations for a new die
1. Reference sheet (owner art) and, for a baked top face, a square icon PNG.
2. Palette JSON (schema below), e.g. `_v2/<ID>_<Name>/palette.json`.
3. `python _base_v2/scripts/build_die.py <palette.json>` (add `--dry` to build and check without writing, `--out DIR` for a scratch folder). It composes `top.png` (PIL) if the palette has `top`, then runs `blender -b _base_v2/<Rarity>.blend --python build_die.py -- <palette.json>`. Output: `_v2/<ID>_<Name>/model/<Name>_01..07.glb` + `tiers.info.json`. It refuses to overwrite existing GLBs.
4. Upload: `ROBLOX_API_KEY=... python _base_v2/scripts/upload_tiers.py <ID>` (group 33284082, new Model assets, waits for moderation). Writes `_v2/<ID>_<Name>/model/uploads.json` = the registry entry.
5. `python tools/build_dice_assets.py` (repo root) regenerates `src/shared/DiceAssets.luau` (ids from `dice_uploads_new.json` < `dice_ids_rd.json` < the model folder's `uploads.json`; Colors from the tier GLB materials). `--check` exits 1 on drift.
6. Specs and wiring: `src/server/Config/Dice.luau`, `src/shared/Display.luau`, docs (`DICE_CATALOG.md`).

## Palette schema
One line: `{"id": "<C|R|E|L|M|S>NN", "name": "<AlnumName>", "colours": {body, pips, trim, accent, gem, gem_frame: "#RRGGBB"}, "glow": {pips, gem: number}, "top": {"source": "<png relative to Dice/>", "icon_canvas": 3.6, "mode": "engrave", "strength": 0.3}}`; only `id`, `name` required.

- Rarity comes from the id letter and picks the base blend. Parts per rarity: Rare Body+Pips; Common Body+Pips + Trim (Epic's trim, copied) + Accent (12 thin strips on its edge bars, glow 0.6); Epic + Trim; Legendary/Mythic/Secret + GemFrame, Gem. Colour keys for parts the rarity lacks are ignored; omitted keys keep the base blend's colour.
- `glow` (Neon emission strength) defaults: pips 0 for Common/Rare, 1.5 above; gem 1.0.
- `top` bakes the icon onto the top plate (body colour everywhere else), as `pipeline/build_dice.py compose_top`; `icon_canvas` is the icon square in studs (plate is 4). `"mode": "engrave"` bakes a tonal engraving of the icon silhouette (darker shade of the body, lighter on dark bodies) instead of the colour icon; the Common dice use it with `icon_canvas` 3.0. Board: `_base_v2/scripts/board_dice.py <out.png> <model_dir> <Name> ...`.
- Creatures are not built here (v2 bases have none).

M01 (what the pilot used; rebuilt to identical triangle counts, bboxes, file sizes and glb colours):
```json
{"id": "M01", "name": "Astral",
 "colours": {"body": "#D80F55", "trim": "#E0307A", "pips": "#FDE4FC", "gem": "#FC2EE5", "gem_frame": "#F25FB5"},
 "glow": {"pips": 1.5, "gem": 1.0}}
```

## Overrides
`dice_assets_overrides.json`: `Edge`, `EdgeById`, per-die row comments, and `previous.dice` (dice whose pre-v2 ids/colours are kept under `Previous`; ids from the id files, colours from the old `model/` GLBs). When a die gets a `model_v2` folder with 7 GLBs, it wins over `model/`.
