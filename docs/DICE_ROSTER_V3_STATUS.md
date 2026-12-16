# Dice roster V3: implementation status

Source of truth: `docs/DICE_ROSTER_V3.md` (64 dice: C01-C20, R01-R16, E01-E12, L01-L08, M01-M04, S01-S04). This file says what is
real in the game today and what is a placeholder, so the owner can grant every die to himself for testing.

## Owner change 2026-12-16: S04 Sanguine is a boss-only secret drop of the Crimson Knight

Wired: `Balance.BossDice = { CourtJester = "S04" }` (World 1's W1B3 Crimson Knight look; boss kit `CrimsonKnight` in `BossKits`), `BossDieDrop` unchanged (0.1% from wave 51, +0.01%/wave, cap 1%). Not in any roll pool, shop random pool or banner; admin grant still works; Catalog + Play tab show "Crimson Knight: 0.1% ...". Specs: `bossflag.spec`, `play.spec`. Missing: a drop cutscene for S04 (falls back to the loot log only).

## Owner changes 2026-12-15 b (World 1): Sanguine is Secret S04, new Mythic M01 Dreadwing

Sanguine moved M01 -> S04 (Secret, base 30000, same text, colour `#8A1C2B`, icon `W1_M_CrimsonKnight` kept; profile `Profiles/S04` = the old M01 file, DiceAssets
row S04 = the old M01 row). M01 is now Dreadwing (design in the roster doc): placeholder pips, `Profiles/M01` TEMP copy of the old M05/Marauder profile, NO
icon yet (the tinted Roll glyph is the fallback; `die_icons.spec` expects 63 of 64 with art), model row = the old tinted Mythic base. 20C 16R 12E 8L 4M 4S = 64.
Model agent: rebuild `Assets/Models/Dice/_v3/M01_Sanguine` as `S04_Sanguine` (Secret tier, crimson) and add `M01_Dreadwing` (Mythic tier, orange);
`tools/build_dice_assets.py --check` reports drift until the S04 folder exists (the S04 row in DiceAssets.luau is hand-added). A Studio profile saved before this
change would show Sanguine/Dreadwing swapped under M01: re-grant.

## Owner changes 2026-12-15 (World 1)

Sanguine is Mythic M01, Revenant is Secret S03, E02 is the new Epic Effigy (design in the roster doc): 20C 16R 12E 8L 4M 3S = 63 dice.
Config, Display, PipAbilities, PipTiers.SecondEvo (+S03), VFX profiles (Profiles/E02 TEMP copy for Effigy, M01 = Sanguine, S03 = Revenant), the
Eclipse style removed from MythicModelData, specs and sim decks follow. No profile migration change: Sanguine, Revenant and Effigy are new ids no
old die maps to (a Studio profile saved at v22 BEFORE this change would show the swapped dice under M01/E02: re-grant). All 63 dice have owner icons
(Sprites.DieArt, uploads in docs/DICE_ICONS_V3_UPLOAD.md); no TEMP icon is left.

## Done (real)

- Config: `Config/Dice.luau` (63 dice, `Dice.Deck` = C01-C05), `Shared/Display.luau` (63 rows, one-word names), `Config/DiceClasses`,
  `Sprites.DieArt` (all 63 dice, owner icons), `Config/Roll` (Featured Sealcube L07, Twin Void M04,
  Carapax L01), `Balance.BossDice` empty (no boss drops), Milestone P10 still pays `R01` (now Verdict).
- Evolution: Legendary 1 stage, Mythic and Secret 2 (`PipTiers.SecondEvo` = M01-M04, S01, S02).
- Profile v21 -> v22 (`Rules/ProfileSchema` step 21): the 28 carried dice keep Level, Copies, Trait, StoredTrait, Evo (clamped to the
  new stage count), Mas, mastery, deck and team slots under their new id, rebuilt from a snapshot because old and new ids overlap (old
  R06 is the new R01, old R01 the new R05). The 15 retired dice (`Config/LegacyDice.Retired`) are paid back through
  `Refund.AddRetired` (a pending record that grows an unclaimed one or replaces a claimed one) and dropped. `Balance.RevampRefund`
  flags are unchanged (both false). `ProfileSchema.MigrateTo(stored, version)` runs the old steps unsanitised (specs only).
- Admin: `Rules/Admin` takes ids from `Dice.Types`, so Give / Unlock / Revoke cover all 63; `Unlock` read `die.Rarity` (nil) and now
  reads `die.rarity`. Spec: `tests/luau/roster_v3.spec.luau`.
- Assets: `tools/build_dice_assets.py` resolves every roster id (35 reused models and icons, 27 TEMP models found under
  `Assets/Models/Dice/_v3`); no folders were moved. Re-run it (and `--check`) once `_v3_assets_done.txt` exists.
- Sim: `tools/sim` runs on the new ids (`search.py` META decks replaced).

## Placeholder (not real yet)

- 41 dice have NO moveset: they run `PipTiers` (placeholder pip and Evo bonuses) and a PLAIN attack (base and rate of the model-donor
  die, or the rarity default). Their `description` is the roster doc's "Pip 1-2" row: the text is NOT implemented until the per-rarity
  moveset work lands. Listed by `tests/luau/piptext.spec.luau` output (PLACEHOLDER pips).
- VFX: the 41 profiles under `Effects/Dice/Profiles` for those dice are TEMP copies of an old die's profile (header comment names
  the source); the 21 carried dice kept their own profile, renamed.
- Models and icons: 22 dice use TEMP icons and 27 TEMP tinted models (12 of those, R08-R16, E03, E08, E09, were not uploaded when
  `DiceAssets.luau` was last generated).

## Carried abilities (old id -> new id)

C08 -> C14, C09 -> C15, R06 -> R01, R07 -> R02, R03 -> R04, R01 -> R05, R04 -> R06, E02 -> E01, E01 -> E04, E03 -> E07, E11 -> E11,
L03 -> L04, L01 -> L07, M01 -> M04 (C01-C07 unchanged). Old L01 (Sealcube) keeps Evo 2 data that is dormant: Legendary has one stage.

## Retired mechanics left in the tree

Old ids with no carried ability exist only as `Dice.Pending` entries (id `X<old>`, e.g. XC10) in `Config/Dice` so engine code that still
handles their mechanics stays loadable; they are never in `Dice.Types`, decks or rolls. Their movesets, PipAbilities and profiles were
removed. Specs for retired-only mechanics (the Secret, XC10, XC11, XE12-14, XL02-XL11, XM02-XM05 moveset tests, the two Ascended
boss-drop tests, the boss-drop flag test) were deleted or cut down; they live in git history at commit 742d601. The Rules code for
those mechanics is left for the moveset work to delete or rewrite.

## Known risks

- A profile whose `Refund` is still undecided (nil) gets a pending record from retired dice, which also stops `Refund.OnJoin` from
  deciding the full revamp refund later (the record exists). Fine while the flags are off; revisit before enabling them.
- Non-carried dice describe a mechanic they do not have (see Placeholder).
- Nothing was run in Roblox Studio; all checks are headless Luau specs.
