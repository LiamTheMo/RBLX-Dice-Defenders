# Playtest report 2026-12-15

Scope: in-game check of pilot die M01 (Astral) and a UI baseline, in Studio Play on the GAME place. Nothing was saved, published or committed; Play is stopped; EmulateSize attributes are reset.

## Deviations from the brief (read first)

- Captures are JPG, not PNG (the capture tool returns JPG). Files are in `snapshots/revamp/`.
- "Desktop" is the native client viewport 1233x751 (files `ui_<menu>_desktop_1233x751.jpg`), not 1672x941. Emulating 1672x941 exceeds the viewport and crops the match HUD (deck cut off), so it was not used. Phone files are `ui_<menu>_844x390.jpg` and `ui_<menu>_667x375.jpg`.
- Phone sizes were produced with the `EmulateSize` attribute plus `Root.Size` (lobby) or the attribute on the `Hud` ScreenGui (match). `UiKit.screenSize` honours it, but code reading `AbsoluteSize` directly ignores it (UI_AUDIT section 6 item 10), so these are close to, not identical to, real phones.
- No separate plain-Lobby capture: every lobby menu shot already shows the lobby tiles, top bar and currency row. Roll and Trait are not HUD tiles; they open by walking up to the station and the Trait NPC (`Lobby.luau` `watchZones`), so I teleported the character there. They opened as expected.
- Tile naming: path `LeftGrid.Bag` is the tile labelled "Dice"; `LeftGrid.Roll` is labelled "Items" (it opens Bag > Items). There is no Roll tile.
- Bag was captured as two views: `ui_bag-dice_*` and `ui_bag-items_*`.
- Match HUD files: `ui_hud_*`. Results: `ui_results_*`. 14 views x 3 sizes = 42 UI files, plus 6 `m01_*` files.

## Task A: M01 (Astral) in game

Verdict: the die works, but two bugs mean its orb trails/halos and its crit lane sweep never appear.

Method: Rojo sync checked first; `AdminAction Give M01`, `EquipDeck` with M01 + C02..C05, `SetWorld 1,1`, `Start`, `Summon` until Astral landed on the board (Die6). Captures: `m01_top_closeup.jpg`, `m01_hero_angle.jpg`, `m01_hero_high.jpg`, `m01_playcam_wave3.jpg`, `m01_orb_front.jpg`, `m01_topdown_singularity.jpg`.

| Check | Result | Evidence |
|---|---|---|
| Rojo sync | OK | Studio has `Controllers.Spotlight`, `ClipData.M01`; `DiceAssets` length matches disk and holds the new M01 mesh id 110645979443451; synced `FxAnimPlayer` has `decorate`, `DiceVfxLogic` has `clip_track`/`halo`, `Profiles.M01` has `orbTrail`. |
| Orientation, pips | OK | Top face shows one glowing pip with a "10x" singularity label and a crown star; side pips glow white (hero shots). |
| Gems | OK | Four side gems on the top-edge corners. |
| Colour, wolf | OK | Crimson-magenta body (about #D80F55 family); no wolf. |
| Orbs | Partly | Red and blue orbs orbit (radius about 3.5 studs, opaque flat low-poly Neon MeshParts, about 1.7 studs). The blue orb renders cyan (about #00D5FF) rather than the profile's #2F7DFF. No visible glow. |
| Orb trails | FAIL | No trails, no halos. See BUG 1. |
| Console | 2 issues | BUG 2 below; plus 3x "ContentId rbxassetid://203785492 failed: Asset type does not match requested type" (not M01). |
| Performance | OK | Client mid-match: 10 emitters (7 enabled), 2 Trails (both lobby UpdatePedestal), 2082 BaseParts, 4652 workspace descendants, heartbeat about 1.85 ms. I did not tabulate the full SceneAnalysis composition. |

BUG 1 (orb trails and halos never built). `src/client/Controllers/Effects/Dice/init.luau`, `playClip` (about lines 226-235) builds orb specs with only `{mesh, size, color, neon}` and drops the `trail` and `halo` fields that `DiceVfxLogic.clipTracks` now returns. `FxAnimPlayer.decorate` therefore never gets them. Evidence: the `Fx_Orb` parts in `workspace.ClientWorld.Tracers` have no children, and the whole workspace holds only 2 Trails (lobby pedestal). Fix idea: pass `trail = t.trail, halo = t.halo` into the spec.

BUG 2 (crit lane sweep errors). Console: "Position is not a valid member of Vector3". Stack: `EnemyView.luau` line 585 (`lookAt` expects BaseParts, reads `.Position`) called from `Effects/DiceWiring.luau` line 427 (`flags`: `world.lookAt(g.from, g.to)` with Vector3 endpoints), inside `land` at line 613. Fires on every M01 crit, so ability[2] never plays. The DiceWiring crit branch is not in the uncommitted diff, so this predates the revamp work and is exposed by M01.

## Task B: UI baseline, per menu

Defects are ranked most severe first. "Top bar" means the 58 px Roblox band where the Players icon, "Update" pill and gear live. Common to ALL menus on phone sizes: the window top sits at y = 0 and its close X overlaps the "Update" pill and gear (and at 844 hides the Players icon). Desktop (1233x751) keeps the window below the band.

### Lobby shell (visible in every lobby shot)
| Rank | Defect | Evidence |
|---|---|---|
| 1 | Every tile carries a text label (Shop, Dice, Play, Items, Quests, Profile, Guide, Codes, Daily); labels read about 8 px on phones | any lobby shot; `LobbyHud.luau:296-305` |
| 2 | Top bar uses the word "Update" next to an icon | `LobbyHud.luau:602` |
| 3 | Tile "Items" is the path `LeftGrid.Roll`; naming inconsistent with menu names (Dice/Bag, Items/Roll) | code path vs label |
| 4 | Deck bar, XP bar and currencies sit bottom-centre and are hidden when a menu opens on phone | `LobbyHud.luau:1273-1280` |
| 5 | The top bar centre is empty while level and XP sit at the bottom | audit section 3 |

### Shop
| Rank | Defect |
|---|---|
| 1 | At 844 and 667 the price buttons (99, 499) overlap the "Trait Crystals" tile and the ODDS DETAILS button; "Trait Cryst..." truncates at 667 |
| 2 | Text-heavy: Gold, Gems, Trait Crystals, Potion, Tablet, Random Die, "ODDS DETAILS", "+2812% VALUE" |
| 3 | Close X overlaps the Update pill and top bar on phone |

### Roll (station)
| Rank | Defect |
|---|---|
| 1 | At 667 the ROLL MAX button runs past the window's right edge and its title "RARITY CHANCES" truncates to "RARITY..." |
| 2 | Text-heavy: "FEATURED DICE", "RARITY CHANCES", "Changes in 3:36", "Mythic Pity", rarity names beside percent |
| 3 | Close X overlaps the top bar on phone; on 667 the text is about 7 px |
| 4 | The Roll menu has no HUD tile, only a walk-up station (discoverability) |

### Bag (Dice tab)
| Rank | Defect |
|---|---|
| 1 | At 667 text is about 6-8 px; the "Solo Damage" stat row is clipped to "10x..." |
| 2 | Ability description paragraph and stat words are the largest reading block |
| 3 | Crit Damage and Crit Chance lines are tiny text on phone |
| 4 | Close X overlaps Update on phone |

### Bag (Items tab)
| Rank | Defect |
|---|---|
| 1 | Tab font is much smaller than the other tabs; "SE..." truncates at 667 |
| 2 | Description paragraph per item; text-heavy |
| 3 | Close X overlaps Update at 844 |

### Play
| Rank | Defect |
|---|---|
| 1 | At 667 text is about 6 px and the SOLO and CO-OP buttons are tiny |
| 2 | Text-heavy: "ENEMIES & EFFECTS", "BOSS EVERY 5 WAVES", "DROPS", "FIRST CLEAR" |
| 3 | Close X overlaps Update at 844 |

### Quests
| Rank | Defect |
|---|---|
| 1 | At 667 text is small; "Story Quest" subtitles, "Claim All (1)", "Incomplete" |
| 2 | Tabs and filters are words only (no icons) |
| 3 | Close X overlaps the top bar on phone |

### Codes
| Rank | Defect |
|---|---|
| 1 | At 667 the close X overlaps the top bar |
| 2 | "POSSIBLE REWARDS" icons are tied to text labels |

### Daily
| Rank | Defect |
|---|---|
| 1 | At 667 item names truncate ("Tab...", "Pot...") and the 30 min potions collide in Day 7 |
| 2 | At 844 the close X overlaps the Update pill; the window top is at y = 0 |
| 3 | Each reward cell repeats a word (Gold, Gems, Trait, Tablet, Potion, Dice) under an icon the player already knows. Desktop is clean and readable |

### Settings
| Rank | Defect |
|---|---|
| 1 | Every row has a title plus a sentence; at 844 the sentences are cut ("Adjust the overall volume of all game"); at 667 the list scrolls and the fifth row (Ambience) is cut off |
| 2 | Tab names AUDIO / GAMEPLAY / GRAPHICS / MISC are words only (`Settings.luau:42-44`) |
| 3 | Close X overlaps the top bar on phone; text about 6 px at 667 |

### Profile
| Rank | Defect |
|---|---|
| 1 | "Best Wave 0" shown after a cleared wave 10 in a solo match (possibly counts only infinite mode; not verified) |
| 2 | Seven stat words plus headings; text-heavy (`Profile/Profile.luau:22,84-124`) |
| 3 | Close X overlaps the top bar on phone |

### Trait reroll
| Rank | Defect |
|---|---|
| 1 | At all sizes the "STORED: EMPTY" box and the "PICK A DICE" box overlap and stack oddly beside the swap button (desktop shot shows it too) |
| 2 | Seven button words and three hint sentences ("Rerolling replaces your active die's trait", "CLICK TO SELECT DICE", "HOLD TO AUTO-REROLL"); FILTERS and INDEX are tiny at 667 |
| 3 | The window's close X overlaps the top bar on phone |

### Results
| Rank | Defect |
|---|---|
| 1 | On phone the DOUBLE REWARDS pill overlaps the lobby deck and XP bar behind it |
| 2 | The lobby deck bar bleeds through under the Results dim |
| 3 | Text-heavy: VICTORY/DEFEAT, SUMMARY, CONTINUE, DOUBLE REWARDS, "Lv. N", XP numbers |
| 4 | Reaching CONTINUE needs a click on the button; a coordinate click failed, the instance-path click worked (tooling, not a game bug) |

### Guide
| Rank | Defect |
|---|---|
| 1 | The step list order is odd (Step 8, Step 9, then Step 1) |
| 2 | At 667 text is tiny |
| 3 | Every step is a sentence |

### Match HUD (`ui_hud_*`)
| Rank | Defect |
|---|---|
| 1 | On phones the deck tiles and SUMMON bar sit over the board mid-screen and cover dice |
| 2 | The wave track overlaps the arch |
| 3 | Status bar and skull track sit at the top; right capsules (speed, players, flag) fill the top-bar band while the centre of the band is unused (`Hud.luau:407-413`, audit section 3) |
| 4 | Desktop (native 1233x751) shows the same layout with more room, so overlap is a phone problem |

## Ten worst problems

1. Close X collides with the top bar on every phone menu; the window is not placed below the 58 px band (`Shell.luau:279-290`, phone path; `LobbyHud.luau:1284-1308` window placement).
2. Match HUD deck + SUMMON cover dice on phones (`Hud.luau`, deck layout; audit section 6 item 7).
3. M01 orb trails and halos never built: `Effects/Dice/init.luau` `playClip` drops `trail` and `halo`.
4. M01 crit lane sweep errors: `DiceWiring.luau:427` passes Vector3 into `EnemyView.luau:585` `lookAt`.
5. Settings: 20 rows with sentences, cut at both phone sizes (`Settings/View.luau`, `SettingsDefs.luau`, `Settings.luau:42-44`).
6. Shop price buttons overlap tiles and ODDS DETAILS on phone (`Shop/View.luau:397,448,674,752`).
7. Trait window: overlapping STORED/PICK A DICE boxes and seven button words (`Trait/Trait.luau:128,167,213-369,589`).
8. Text under every lobby tile and the "Update" word (`LobbyHud.luau:296-305,602`).
9. Results over the lobby: DOUBLE REWARDS overlaps the deck and the deck bleeds through (`Results/ResultsView.luau`; `LobbyHud.luau:1273-1280` hide rule does not apply under Results).
10. Phone text floors: 6-8 px text in Bag, Play, Roll, Settings at 667 (`LobbyHud.luau:430` scale floor 0.5; inconsistent floors, audit section 6 item 5); Daily item names truncate (`Daily/View.luau`).

## Not checked

- Real devices; only emulation. Scene analysis not fully tabulated. Roll reveal cutscene and a paid Roll were not run (spends gems). Co-op popup, Update log, TabList, Community, Leaderboard NPC menus were not captured. Hover and press states were not examined.
- Profile "Best Wave 0" and the Guide order were observed only, not traced in code.

## Re-check after fixes

Method: Rojo sync confirmed in Edit (Bag.PhoneBox exists, Shell references it, Hud has bottomBox, Shop.View has the hero change). Same Play-in-Studio emulation as the baseline (`EmulateSize`), same JPG format. Files: `snapshots/revamp/fix_ui_<menu>_<size>.jpg` for shop, bag-dice, bag-items, play, quests, profile, guide, codes, daily, settings, roll, trait (each at 844x390, 667x375, desktop 1233x751) and hud (all three sizes); 39 files. Results was not re-captured (not in the task list). Nothing saved, published or committed; Play stopped; emulation attributes cleared.

| Check | Result | Evidence |
|---|---|---|
| Close X clear of the top bar and Update pill | PASS | At 844 and 667 every window now sits below the band; X is on the window's top-right corner, no overlap with Players/Update/Gear in any `fix_ui_*` phone shot. |
| Close X tappable >= 44 px | PASS (marginal) | Visible X is 41-43 px (Codes 45); the `Close.Hit` child measures 44.04 px, so the touch target is >= 44. The visible glyph is slightly under. |
| Settings rows all visible | PASS | Audio tab shows all five rows plus RESET DEFAULTS at 844 and 667 (baseline cut Ambience at 667). Descriptions are one-line and no longer truncated at 844. Gameplay/Graphics/Misc tabs not re-opened. |
| Shop price button not overlapping cells | PASS | The 99 and 499 buttons sit clear of the reward cells and ODDS DETAILS at 844 and 667; "Trait Crystals" no longer truncates. |
| Match HUD leaves the board middle clear, SUMMON usable | PASS (layout) | Deck is one row at the left, SUMMON at the right (about 139x49 px at 667, above 44), status and wave track top-left, right capsules no longer collide. The centre of the bottom band is empty. In captures SUMMON appears over the board only because the emulated screen is the top-left of a larger viewport (same artefact as the baseline); not a layout bug. SUMMON click works (two dice summoned). |
| Desktop unchanged | PASS | All 13 desktop shots keep the window below the top bar with the same layout as the baseline. |
| Text legible on phone | PARTIAL | 844 is readable. At 667 body text is still about 5-7 px (Settings descriptions, Daily, Bag stats, Play, Guide, Quests). |

### New or remaining defects

1. Roll at 667/844: "RARITY CHANCES" still truncates to "RARITY..." (ROLL MAX x20 now fits inside the window).
2. Daily at 667: item names still truncate ("Tab...", "Pot...") and Day 7's 30 min labels collide with "Potion".
3. Bag > Dice at all sizes including desktop: "Solo Damage" / "Solo Speed" stat row is clipped by the stats scroll area above UPGRADE. Scrollable, but the value is hidden until scrolled.
4. Trait: the STORED: EMPTY and PICK A DICE boxes still overlap beside the swap button at every size (desktop too). Unchanged from baseline.
5. Profile "Best Wave 0" after cleared waves, and the Guide step order, unchanged (not traced).
6. Tooling note for testers: never call `Remotes.Start:InvokeServer(100000)`; it pushes the server's seq so later clicks fail with `BadSeq` until Play is restarted. Solo Start has no unique path (the Solo and Co-op buttons are both named `Start`); I renamed Co-op to `StartCoop` in the client copy to click Solo.

## Re-check round 2

Rojo had synced TextFloor, Shell and Parts (play-client copies match disk). Captures: `snapshots/revamp/fix2_ui_<menu>_<size>.jpg` for roll, daily, bag-dice, trait, shop, settings, quests at 844x390, 667x375 and desktop (Roll/Trait reached by walking to the station / Trait NPC). Effective text px = TextSize x UIScales, measured at 667.

| Check | Result | Evidence |
|---|---|---|
| Phone text >= 10 px | PARTIAL | Daily min 12, Roll 10.6, Trait 10.2 pass. Settings min 7.6 (row descriptions), Bag Dice 5.8 (price pill; card "Lvl" 6.9, description 7.6, stat captions 8-9), Shop 5.4 (value pills 6.5, "Trait Crystals" 6.2), Quests 6.2 (list card tags, rewards 6.9-7.3). Titles and main labels grew; dense labels kept their design size because they do not fit. |
| Phone text not overflowing | PASS | No truncation or overflow seen in any 844/667 shot. |
| Roll heading | PASS | Reads "ODDS" at 844, 667 and desktop. Minor at 667: scrollbar shows and the ROLL MAX x1800 pill touches the window bottom. |
| Daily | PASS | 844 and desktop full names. 667 names hidden where no room, counts readable, no truncation. Only the two Day 7 "30 min" labels sit touching. |
| Solo Damage row inside window | FAIL | Bag > Dice at 844, 667 and desktop: "Solo Damage / Solo Speed" row is still cut by the stats scroll area above the cost/UPGRADE row; value hidden until scrolled. Looks unchanged from `fix_ui_bag-dice_*`. |
| Trait boxes not overlapping, nothing off-screen | PASS (marginal) | STORED and PICK A DICE are now stacked and clear of each other with the swap button beside; nothing off-screen. The PICK A DICE box touches the top edge of the "+" dice square at all sizes. |
| Shop, Settings, Quests | PASS (layout) | No overlap or clipping at any size; Settings all 5 rows + RESET DEFAULTS visible. Text size is the only issue (see first row). |

### New or remaining defects
1. Bag Dice stats block still clips the Solo row (item above); lift did not take effect.
2. Phone text floor leaves Bag, Shop and Quests small labels at 5-7 px; floor only helps labels with spare room.
3. Trait: PICK A DICE box abuts the "+" box (cosmetic).
4. Roll at 667: bottom button row touches window edge and a scrollbar appears.

## Re-check round 3

Rojo had synced (Bag/Parts has FitScale, Bag/TextFloor present in Edit). Captures: `snapshots/revamp/fix3_ui_<menu>_<size>.jpg` for bag-dice, settings, shop, quests, roll, trait at 844x390, 667x375 and desktop (18 files). Text px = TextSize x cumulative UIScale, measured live on labels inside the window (excluding clipped/scrolled-out ones); 844 and 667 values below. Nothing saved or committed; Play stopped, emulation cleared.

| Check | Result | Evidence |
|---|---|---|
| Solo Damage / Solo Speed row inside window | PASS | Bag > Dice at 844, 667 and desktop: the row is fully visible above the cost / UPGRADE row; only "Solo Crit" below it is partly cut by the scroll area (scrollable). |
| Text >= 10 px, Settings | FAIL (improved) | Min 9.4 at 844 (row descriptions), 7.6 at 667. Titles/rows larger. |
| Text >= 10 px, Bag | FAIL | Min 6.4 at 844 (COMBAT STATS), stat captions 6.7; 5.2 / 5.5 at 667. Card "Lvl" 8.5 / 7.1 at 844. |
| Text >= 10 px, Shop | FAIL | Min 6.7 at 844 (box text), 6.2 at 667 ("Trait Crystals"; value pills 7.6). |
| Text >= 10 px, Quests | FAIL | Min 8.0 at 844 (list card descriptions), 6.5 at 667. |
| Roll bottom buttons / scrollbar at 667 | PASS | Buttons sit inside the window with a small gap (~3 logical px); no scrollbar visible. Roll text min 11.2 at 844. |
| Trait boxes not touching | PASS | STORED and PICK A DICE stacked, small clear gap above the "+" square at 844, 667 and desktop. |
| Overflow / overlap from the spill rule | PARTIAL | No label overflows its box in numbers (bounds <= box) in Settings, Roll, Quests, Bag, Shop apart from marginal. Visible truncations remain at 667: Bag "Longs...", "Twins...", "Lv. 1..."; Shop "ODDS..." (was "ODDS DETAILS"). No overlaps seen. |

Remaining: Bag and Shop dense labels stay 5-7 px at 667; Bag card names truncate at 667; Shop odds button truncates at 667.

## Re-check round 4

Rojo had synced (Bag/TextFloor in Edit is the 4997-byte round-4 file with `hides`). Captures: `snapshots/revamp/fix4_ui_<menu>_<size>.jpg` for bag-dice, settings, shop, quests, roll, daily, trait, play at 844x390, 667x375 and desktop (24 files). Real px = TextSize x cumulative UIScale, measured live on visible labels inside the window. Nothing saved, published or committed; Play stopped.

Findings:
- **Bug (Bag): `TextFloor.apply` aborts mid-walk.** Console: `Enum.Font.Unknown can't be passed to TextService:GetTextSize()` (TextFloor line 59, `fitsBox`; labels that use FontFace report Font.Unknown; fix: pass `label.FontFace`). Only 37 of 101 Bag labels were ever visited, so the new hide rule never runs on the stats block: COMBAT STATS and stat captions stay visible at 6.5-6.8 px (844) and 5.3-5.5 px (667), and "Lvl N" is 7.0 px at 667.
- Only Bag uses TextFloor. Settings, Quests, Play, Roll, Daily, Trait, Shop have their own layout rules; Settings descriptions and Quests tags/descriptions are not hidden and sit at 6.6-7.7 px at 667.
- No visible label ends in "..." anywhere (the only "..." is the "Search quests..." placeholder). Bag tile names (Longshot, Needle, Twinshot) and "Lv. 1/7" are shown whole at both phone sizes.
- Shop 667 and Play 667 hide words but leave empty pills (Shop "+2812% VALUE" badge, Play "1 OF 6 STAGES" and "FIRST CLEAR" capsules, Roll "FEATURED DICE" header); Roll hides the "8 / 1500" pity number at 844 and 667; Play 844/667 loses "BOSS EVERY 5 WAVES" (icon only).
- Desktop: every label shown, layouts as in fix3.

| Menu | 844x390 | 667x375 | Desktop | Verdict |
|---|---|---|---|---|
| Bag (Dice) | no "...", 6.5 px captions | no "...", 5.3 px captions, Lvl 7.0 | pass | FAIL (TextFloor crash; labels under 8 px) |
| Settings | min >= 8 | descriptions 7.7 px | pass | FAIL at 667 (under 8, minor) |
| Shop | min >= 8 | min >= 8, empty badge pills | pass | PASS (cosmetic: blank pills) |
| Quests | min >= 8 | 6.6-7.3 px descriptions | pass | FAIL at 667 |
| Roll | min >= 8, pity number hidden | min >= 8, blank header pill | pass | PASS (minor meaning loss) |
| Daily | min >= 8 | min >= 8; Day 7 "30 min" labels touch | pass | PASS |
| Trait | readable | min >= 8, readable | pass | PASS |
| Play | 7.2 px subtitle | SOLO 7.3, CO-OP 7.7, subtitle 5.9, blank capsules | pass | FAIL at 667 |

Overall: nothing ends in "..." and desktop is unchanged, but the phone floor is not met in Bag (crash), Settings, Quests and Play at 667. Roll/Shop/Daily/Trait read clearly.

## Re-check round 5

Rojo had synced (Bag/TextFloor in Edit is the 6522-byte round-5 file with the pcall wrapper). Captures: `snapshots/revamp/fix5_ui_<menu>_<size>.jpg` for bag-dice, settings, shop, quests, roll, daily, trait, play at 844x390, 667x375 and desktop (24 files). Real px = TextSize x cumulative UIScale, measured live on visible labels inside the window. Nothing saved, published or committed; Play stopped, emulation cleared.

Findings:
- **TextFloor crash fixed.** Console shows no TextFloor error; Bag visited 92 of 92 labels at 844 and 667 (round 4: 37 of 101). Quests, Shop, Settings, Roll, Play, Trait, Daily also 100% visited at phone sizes.
- No label under 8 px anywhere except Play: the locked-world line "CLEAR DICE KINGDOM STAGE" on the Frost Peaks card (7.2 px at 844, 5.9 px at 667; it sits on a button so its text is kept).
- No visible "..." and no truncated label at any size.
- No blank pills/chips: Shop "+2812% VALUE" badges, Play "1 OF 6 STAGES" / "FIRST CLEAR" capsules now vanish with their words. Remaining blank: Roll's "FEATURED DICE" header keeps its empty diamond-ornament bar at 844 and 667 (title hidden, bar stays).
- Roll pity "8 / 1500" visible at 844 and 667 (rich-text fix works). Bag Solo Damage / Solo Speed captions are hidden at 844 and 667 (value + icon stay); Bag description is hidden at 667.
- Bag 667 stat grid is cramped (caption/value rows nearly touching, "Solo Crit" partly cut by the scroll area).
- Desktop: every label visible, nothing hidden, layouts unchanged (Roll "FEATURED DICE" returns after leaving 667).

| Menu | 844x390 | 667x375 | Desktop | Verdict |
|---|---|---|---|---|
| Bag (Dice) | min 9.4, 92/92 visited, no "..." | min 9.5, 92/92, description hidden, cramped stats | pass | PASS (cosmetic cramping at 667) |
| Settings | min 9.4 | min 10.2, descriptions hidden | pass | PASS |
| Shop | min 8.5 | min 10.2, badges and extra captions hidden, no blank pills | pass | PASS |
| Quests | min 10.3 | min 8.4 | pass | PASS |
| Roll | min 11.2, pity visible | min 10.6, pity visible, empty header ornament bar | pass | PASS (cosmetic) |
| Daily | min 12.1 | min 12.1, some item names hidden, Day 7 "30 min" touch | pass | PASS |
| Trait | min 10.4 | min 10.2 | pass | PASS |
| Play | 7.2 px lock line | 5.9 px lock line, no blank capsules, BOSS EVERY 5 WAVES gone | pass | FAIL (one label under 8 px) |

Overall: crash fixed, floor met everywhere except the Play locked-world line.
