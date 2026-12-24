# Dice V3 temporary models

Built 2026-12-15: 30 TEMP dice (210 uploaded models), after the owner's World 1 rarity changes.

- Common (9): C08 Feral, C09 Corvid, C10 Ribbonlash, C11 Hustle, C12 Telekin, C16 EchoFist, C18 Glaive, C19 Mender, C20 Poppet.
- Rare (10): R03 Swarmer, R08 Bamboo, R09 Silkflip, R10 Maleye, R11 Bassline, R12 Brolly, R13 Hemobow, R14 Duskveil, R15 Clapswap, R16 Vowcoin.
- Epic (7): E02 Effigy (stone idol: grey body, black trim, glowing pale-gold pips), E03 Rimelord, E05 Penance, E06 Scargale, E08 Dissonance, E09 Snapfist, E10 Shadowpack.
- Mythic (2): M01 Dreadwing (orange #F26B1D, cream pips, charcoal trim, gold side gems), M02 Solstice.
- Secret (2): S03 Revenant (violet), S04 Sanguine (crimson #8A1C2B, four side gems). S01 Abductor and S02 Ruinshrine reuse existing models, not built here.

Method: plain rarity base (`_base_v2/<Rarity>.blend`) tinted by a `palette.json` per die via `_base_v2/scripts/build_die.py --out _v3/<id>_<Name>/model`; no `top`, so no engraving or icon. Folders: `Assets/Models/Dice/_v3/<id>_<Name>/` (palette.json, 7 tier GLBs, uploads.json). Palette mapping from the world doc's 3 hex by luminance: darkest = trim, middle = body, lightest = pips (Commons keep black pips #0A0A0A and the lightest colour goes on the accent strips). Epic pips glow; Mythic and Secret add four side gems.

Uploads: Open Cloud, group 33284082, `upload_tiers.py <dir> <Name> <id>`, all moderation Approved. Asset ids: `Assets/Models/Dice/_v3_assets_done.txt` and the `v3_temp_models` block in `dice_assets_overrides.json` (extra top-level key, tools/build_dice_assets.py was not edited), plus each die's `uploads.json`.

Boards: `_v3/_boards/board_C08.png`, `board_R03.png`, `board_R16.png` (first 27 dice; its Sanguine column is a superseded build), `board_new3.png`, `board_w1b.png` (Sanguine Secret and Dreadwing).

Superseded builds in `_v3/_superseded/` (their uploads are orphaned in the group): E02 Sanguine, E02 Cinder, M01 Sanguine (Mythic base).

Failures: none permanent; some uploads hit connection resets and the resumable script was rerun until every die had 7 Approved tiers.

Notes: Hustle, Telekin and Ribbonlash are all pink-ish Commons; retint if more separation is wanted. Rare pips are coloured but not glowing (Rare rule).
