# Dice v2 in-game report (Studio Play, 2026-12-15)

Method: Play in the game instance, real client path (`Controllers/Dice/Visuals.Apply` on temporary 4-stud anchors, models from `ReplicatedStorage.DiceModels` loaded by `DiceModelService` from `Shared/DiceAssets.luau`). Temporary objects only, removed afterwards. Rojo sync confirmed (DiceAssets.Source length 59724 = disk). Dice checked at pip tiers 1, 3, 5, 7. Colours checked by reading part Color/Material and the dominant body-texture colour (EditableImage) against `Assets/Models/Dice/_v2/<ID>/palette.json` (the reference_sheet colours).

Captures: `snapshots/revamp/dice_common.png`, `dice_rare.png`, `dice_epic.png`, `dice_legendary.png`, `dice_mythic.png`, `dice_secret.png`, `dice_board_match.png` (real solo match, wave 7, several dice incl. a merged M01 with 2 pips, C02/C03/C04).
Sheet layout: columns = dice in ID order, rows back to front = tier 1, 3, 5, 7 (tier 7 shows a star on top by design).

## Global results

| Check | Result |
|---|---|
| Models load | PASS. 301/301 models (43 types x 7 tiers) loaded, no 404 / moderation errors for meshes or body textures |
| Size | PASS. C/R/E extents 4.08^3, L/M/S 4.16 x 4.10 x 4.16 (gems protrude) |
| Orientation | PASS. Pips and top motif face up on all 43, motif upright |
| Trim/accent/gem/pip colours | PASS for 42 of 43 (every hex equals palette.json); L10 gem fails |
| Body colour | PASS. Dominant texture colour equals palette body for all 42 textured dice; M01 has no v2 sheet |
| Rare pips not glowing | PASS. R01-R07 pips SmoothPlastic; C pips black SmoothPlastic |
| Epic+ pips and gems glowing | PASS. E/L/M/S Pips and Gem are Neon (E has no gems, by design) |
| Old creature part names in effect code | PASS. Effects/Dice/Profiles are pure data (roles/layers); no code looks up Snake/Eye/Wing/Drip etc. Only mesh refs: Fx_R03_Arrow, Fx_Orb, Fx_C03_Hammer (VFX meshes, not die parts) |
| Performance | PASS. 59.8 fps in match, 4750 workspace instances, DiceModels = 1365 MeshParts / 26 unique mesh ids, GraphicsTexture 551 MB (Studio total 3671 MB) |

## Per-die table

Contrast = engraving vs body luminance ratio (texture analysis, tier 3); below 1.45 is faint at board distance.

| ID | Result | Defect / note |
|---|---|---|
| C01 Pebble | PASS | contrast 1.60 |
| C02 Needle | PASS (weak) | engraving faint, contrast 1.31 |
| C03 Hammer | PASS | 1.84 |
| C04 Twinshot | PASS | 1.60 |
| C05 Longshot | WEAK | engraving nearly invisible, contrast 1.24 (worst) |
| C06 Chill | PASS | 1.43 |
| C07 Spark | PASS | 1.71 |
| C08 Anvil | PASS | 1.42 |
| C09 Wager | PASS | 1.44 |
| C10 Shackle | PASS | 1.48 |
| C11 Blast | PASS (weak) | 1.39, red engraving on red body |
| R01 Frost | PASS | 1.63 |
| R02 Arc | PASS | 2.12 |
| R03 Volley | PASS (weak) | green on green, 1.44 |
| R04 Venom | PASS (weak) | 1.49, black motif on near-black body |
| R05 Beacon | PASS | 1.48 |
| R06 Hex | PASS | 1.57 |
| R07 Tithe | PASS | 1.81 |
| E01 Emberstorm | PASS | 2.46 |
| E02 Mirror | PASS (weak) | engraving 1.38, pips glow so readable |
| E03 Gravity | PASS | 2.36 |
| E11 Reaper | PASS | trim 2e3440 nearly invisible on dark body |
| E12 Tether | PASS | 2.33 |
| E13 Mint | PASS | no accent part (by palette) |
| E14 Surge | PASS | 2.73 |
| L01 Chrono | PASS | |
| L02 Forge | PASS | |
| L03 Meridian | PASS | |
| L04 Pillar | PASS | |
| L05 Mosaic | PASS | 1.60 |
| L06 Redeem/Pantheon | PASS | |
| L07 Sunder | PASS | 1.57 |
| L08 Overgrowth | PASS | |
| L09 Nexus | PASS | |
| L10 Prism | FAIL | Gem part (all 7 tiers) carries a SurfaceAppearance whose EmissiveMap is the invalid id rbxassetid://4/5/6; gem shows grey/white instead of red + blue (palette gem e02030, gem2 2a5adc); Gem colour reads ffffff; console: "Unable to load ... EmissiveMap rbxassetid://5" and "Failed to upload TexturePack ... Referenced Asset 4/5/6 NOT found" |
| L11 Vault | PASS | 1.79 |
| M01 Astral | FAIL (style) | old model: body untextured flat pink d80f55, no top engraving, no v2 folder or palette.json; does not match the v2 family |
| M02 Eclipse | PASS | |
| M03 Gavel | PASS | |
| M04 Harlequin | PASS | |
| M05 Marauder | PASS | |
| S01 Wyvern | PASS | |
| S02 Doomsday | PASS (weak) | 1.57 engraving; pips and gems clear |

## Console findings

- "ContentId ... failed due to: Asset content representation is being generated": body texture ids of 34 dice (C06-C11, E01-E03, E12-E14, L02-L05, L07-L11, M02-M05, R01-R07, S01-S02). They render in Studio, so these are likely recently uploaded assets still being processed. Re-check after a few hours in a published server; if they stay, those dice could show a bare body.
- Texture pack / EmissiveMap errors: only from L10 (above).
- No script errors from the dice, Visuals or effect code. Console also shows normal analytics and badge lines.

## 10 worst problems

1. L10 Prism gem: broken SurfaceAppearance EmissiveMap (ids 4/5/6) on all 7 tiers; gem is grey/white, not red/blue; error spam.
2. M01 Astral is the one die not on the v2 pipeline: flat untextured pink body, no engraving, no palette sheet.
3. C05 Longshot engraving contrast 1.24: motif effectively invisible at board distance.
4. C02 Needle engraving contrast 1.31.
5. 34 dice report "content representation is being generated" for their body textures; verify in a published server.
6. C11 Blast and E02 Mirror engravings weak (1.39 / 1.38).
7. R03 Volley and R04 Venom engravings tonal and faint on board (1.44 / 1.49).
8. E11 Reaper trim (2e3440) is almost invisible on its dark body, so the cube silhouette reads flat.
9. Tier 7 shows a star on the top face instead of seven pips; confirm this is the intended design (pips on side faces still show 7-style counts).
10. Load time: 301 models fetch in batches of 12 after join (about a minute before the last tiers arrive); tiers 1-2 first, so higher tiers can be missing briefly (die stays invisible until its model is ready).

## Not checked

Per-tier pip count on every side face, merge animation VFX for each die (only a handful of dice appeared on the real board: C02, C03, C04, M01), live published-server asset processing.

## Dice names and icons check (Studio Play, 2026-12-15)

Method: Rojo sync confirmed (live Display has "Mana Shard", no "Pebble"; Sprites has `DiceScale = {}`). Play on the game instance; Bag at 844x390, 667x375, desktop; Roll (standard banner, one Roll 1) at the same three; Quests and Guide at 667x375; match HUD and board at desktop. Captures: `snapshots/revamp/names_<menu>_<size>.jpg` (bag x3, roll x3, quests_667x375, guide_667x375, matchhud_desktop, matchboard_desktop).

| Item | Result |
|---|---|
| All 43 `Sprites.Dice` icons load (ContentProvider:PreloadAsync) | PASS, 0 failed ids |
| No old name in any TextLabel/TextButton (921 labels across all Lobby menus, plus Hud/Banner/LootFeed in a match, regex scan vs old names) | PASS. Only hits were "Frost Peaks"/"Frost Bandit" (world and enemy names, not dice) |
| Display names equal DICE_NAMES_V2 (all 43 from `Display.Dice`) | PASS |
| Bag grid and detail view (Twin Void detail, stats, labels) | PASS at all 3 sizes, no "..." anywhere |
| Roll panel (featured Orb Web / Dome Veil / Shrine Gate, odds list, reveal "Hunter Bow") | PASS. Odds list is rarity based, no die names |
| Match HUD deck tiles, Summon, board | PASS (icons square, centred, unclipped). Merge popup not triggered (no merge reachable in a short run): NOT CHECKED |
| Quests / Guide text mentioning dice | PASS, no dice names appear in either list |
| Icon framing (Fit scale, square 31x31 in 52 px card, DiceScale empty) | PASS visually on all captured dice; only the 9 owned dice are visible in this test profile |
| Name truncation with "..." | PASS, none. No dice label under 8 px |

Per-die defects (names measured by setting each of the 43 names on a Bag card title at 844x390; card width 52.6 px, title label 44 px):
- S02 Doom Crown: title 55 px, spills past the card edge by about 2 px (worst).
- C11 Ember Burst 53 px, M05 Hex Cleaver 52 px, C01 Mana Shard 51 px, C09 Fate Charm 50 px, C05 Hunter Bow 50 px: wider than the 44 px label, fit inside the card, no clipping. Low risk, shorten S02 if the card gets narrower.
- Other (not dice) notes: 667x375 Bag detail "Solo Damage" stat label shows only its icon; Quests "Resets" timer text is 6 px tall at 667x375.
