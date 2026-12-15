# UI audit for the revamp

Read-only audit of `src/client/Controllers` (paths below are relative to it unless they start with `src/`). Studio was not opened, so nothing here was seen on screen; everything comes from reading code. Text and icon counts are approximate (grep-based, literals only) and are marked "~". Anything I could not confirm is marked "unverified".

Revamp rules this audit serves: icons over text (kids 12-16); tutorials use arrows over a blacked-out screen with a spotlight; phone and desktop look and behave the same; the ~58 px top bar is fully used; any NEW menu is built by copying existing menu code.

Important: `src/shared/Layout.luau` is NOT a UI module. It holds world geometry only (board cells, enemy routes, fixed cameras, walk bounds). All screen layout lives in `UiKit.luau`, `Bag/Shell.luau`, `LobbyHud.luau` and `Hud.luau`. `src/shared/Display.luau` only maps die/boss ids to Name, Rarity and Color (it supplies the names that menus print under dice).

---

## 1. Every menu and screen

Legend. Built with: Shell = `Bag/Shell.luau` window, Chrome = `Bag/Chrome.luau`, Parts = `Bag/Parts.luau`, SM = `SimpleMenu.luau`, RC = `RewardCell.luau`, RarC = `RarityCell.luau`. Phone/desktop: "PHONE_H" = uses `UiKit.PHONE_H` (500 px screen height) somewhere; "Shell-only" = relies on Shell's scaling and has no phone code of its own; "hard px" = fixed design-pixel sizes under a UIScale.

| Screen | File | Shows | Built with | Text vs icons (approx) | Phone vs desktop |
|---|---|---|---|---|---|
| Lobby shell | `Lobby.luau` (build at 296-440; MENUS list at 97-112) | Creates the "Lobby" ScreenGui (DisplayOrder 6, DeviceSafeInsets, IgnoreGuiInset true), the toast, and all menus below | UiKit.make, LobbyHud, each menu's `.new(ui.Root, {hud, toast})` | Toast is text only (`TOASTS`/`REPLY` sentence tables, 41-90) | Toast moves above coin row or to y=10 (129-145) |
| Lobby HUD | `LobbyHud.luau` (1514 lines) | 9 menu tiles (Shop wide + Dice, Play, Items, Quests, Profile, Guide, Codes, Daily), coin/gem pills, 5-slot deck bar, XP bar, top-right bar, Starter Pack promo, "!" badges, Guide arrow + spotlight | UiKit.make/wire, RarC, Scroller, own `cell`, `artButton`, `capsule` | Each tile = icon + text label (label drawn at ~L296-305). Plus "STARTER PACK" and "10K GEMS +" (L636-648), "Update" (L602), event name/timer, "Open the Guide to get started!" (L773) | PHONE_H at 425/430/1275/1287; one UIScale on design 1672x941 (L29), phone floor 0.5, cap 1.5. Settings UI Scale applies desktop only |
| Match HUD | `Hud.luau` (1290) | Status bar (wave, hearts, MP), wave-skull track, deck/hotbar with upgrade tiles, SUMMON, top-right capsules (speed vote, players, surrender flag), gem-bonus badge, surrender confirm, full-screen message | UiKit.make/label, Chrome.panel/strip/stroke/divider, SharedSprites.Game* | Mostly numbers and art (HeartFull, skulls, portraits). Text: "1x" (L657), "BOT" (L533), surrender prompts (L915-917), confirm buttons, Loading/Failed message | PHONE_H at 888/892; own UIScale (rescale ~L881), `PHONE_FLOOR`, TopbarInset copy (L897-900) |
| Shell (window) | `Bag/Shell.luau` (715) | The one window: golden frame, title ribbon, red-diamond close X, tab row, Content slot | Chrome.window, Parts.text/interact, SharedSprites.CloseX/Banner | Title ribbon text + tab labels | TIER Full/Compact tables (L21-61) but Compact is unused: phones use "Full shrunk" (`shrink = phone`, L283-290) |
| Bag (Dice / Items / Cosmetics) | `Bag/Bag.luau`, `Bag/Parts.luau` (2489), `Bag/Tabs/{Dice,Items,Cosmetics,WeaponEquip}.luau` | Card grid, search, detail panel, stats, EQUIP / UNEQUIP / UPGRADE, TEAMS, UNEQUIP ALL, quantity popup | Shell (tabs hidden, title swaps), Parts.Toolbar/Grid/Detail/button/Pill, RarC, RC, QtyPopup, TeamsPopup | Heavy: ~4 button words (`Bag.luau:93-108`, `Tabs/Dice.luau:298,305`), stat words "Damage / SPA / Target / DPS" (`Tabs/Dice.luau:195-207`), "COMBAT STATS" (`Parts.luau:1910`), die description paragraph (`Parts.luau:2440`), "Use Quantity:" (2025), "Nothing here yet" (801) | Shell scaling + `Compact` attribute and `tsize()` size pairs in Parts (25 phone/narrow hits) |
| Shop | `Shop/Shop.luau`, `Shop/View.luau` (1101), `ShopLogic.luau`, `ShopSprites.luau` | Hero offers, gem/gold/crystal packs, shards, passes, odds popup | Shell (rainbow ribbon), Parts, Chrome, RarC, ShopSprites | Medium: offer names + bullet lines ("1,200 Gems"), "Instantly receive +X!" (L674), "FIRST TIME" (L752), "ODDS DETAILS"/"CLOSE" (L448,604), the odds footnote (L593) | PHONE_H 8 hits; hard px role table (L55-58) calibrated to mockup strings |
| Roll | `Roll/Roll.luau`, `Roll/View.luau` (919), `RollFlow`, `RollRevealView.luau`, `Cutscene/*` | Standard / Event tabs, featured dice, rarity odds rows, pity bar, ROLL 1 / ROLL 10 / ROLL MAX, reveal | Shell, Chrome, Parts, RollSprites | Medium: "FEATURED DICE", "RARITY CHANCES" (L169,289), "ROLL MAX x5" (L476), "ROLLING..." (L25), "No event right now" (L708), "YOU ROLLED" (`RollRevealView:84`) | 6 phone hits; hard px |
| Play | `Play/Play.luau`, `Play/View.luau` (2222), `PlayLogic.luau`, `CoopPopup.luau` (751), `InviteToast.luau` | WORLDS and 1v1 tabs, stage road, drops/reward cells, enemies, milestones, duel rank list, co-op party | Shell, Chrome, Parts, RC, RarC, RankSprites, PlaySprites | Heavy: "ENEMIES & EFFECTS", "BOSS EVERY 5 WAVES", "MILESTONES" (`View:777,798,809`), "FIRST CLEAR / REPEAT / EVERY WAVE" (L740), "FIND MATCH" (L2037), "NEW RANK", "YOU", "CLAIM/CLAIMED" (L1471-1529), "WIN STREAK" (L1901), "NO RANKED PLAYERS YET" (L1640); CoopPopup: "CO-OP", "+15% GEMS WITH A FRIEND", "PARTY", "PLAYERS IN THIS SERVER", "Friends on any server can enter this code" (`CoopPopup:76-556`); tooltip sentences in `PlayLogic:417-594` | Most phone-aware file (114 `narrow`/`phone` hits); still hard px |
| Quests | `QuestLog/QuestLog.luau`, `Detail.luau` (672), `Kit.luau`, `Toolbar.luau`, `QuestLogic.luau`, `QuestSprites.luau` | Quest/achievement/mastery lists, filters, detail, claim | Shell, Chrome, Parts, RC, own `Kit` (card, bar, chip, timer) | Heavy: filter words "All Quests / Daily / Weekly / Story / Claimable" (`QuestLog:32-36`), sort strings with arrows (39-46), "QUEST DETAILS / ACHIEVEMENT / MASTERY DETAILS" (55-82), "Rewards", "PROGRESS" (`Detail:178,201`), "Claim All (n)" (L436), "Nothing selected" (L81); quest sentences come from `src/server/Config/Quests.luau` (25 `Desc` lines, e.g. "Equip five dice in Dice") | PHONE_H via Toolbar only (1 hit); hard px |
| Codes | `Codes/Codes.luau`, `Codes/View.luau` | Code input and REDEEM, result line | Shell (free, `window={W=904,H=604}`), Parts.button, Chrome.field | Light: "Enter code here...", "REDEEM" (`View:202,258`), result sentences from `CodesLogic` | `window` override is honoured; phone caps scale at 0.7 (`Shell:279-281`) |
| Daily | `Daily/Daily.luau`, `Daily/View.luau` (636) | 7 day cards, countdown pills, CLAIM | Shell, Chrome, RarC, DailySprites | Light: "CLAIM" (L293), "Loading..." (L439), reward amounts + names | Uses `Compact` slot attribute; 0 own phone checks |
| Settings | `Settings/Settings.luau`, `Settings/View.luau` (639), `SettingsLogic`, `SettingsSprites` | 20 settings in tabs AUDIO / GAMEPLAY / GRAPHICS / MISC (+HIDDEN), toggles, sliders, selects | Shell (tabs), Chrome, Parts, SettingsSprites (icon per row) | Heavy: every row has a name AND a sentence (`src/shared/SettingsDefs.luau`, e.g. "Show damage values above enemies when they take damage.") | 1 phone hit; font sizes switch 22/16 vs 31/21 (`View:156,167`) |
| Profile | `Profile/Profile.luau` | Avatar, level/XP, top 3 dice, 1v1 rank, lifetime stats | SimpleMenu, Chrome, Parts, RC, RankSprites | Heavy: titles "Top Used Dice / 1v1 Rank / Lifetime Stats" (L84-124) and 7 stat words "Runs Played, Best Wave, 1v1 Wins, 1v1 Losses, Win Rate, Best Win Streak, Play Time" (L22) | Fixed W x H box scaled by SimpleMenu |
| Trait reroll | `Trait/Trait.luau` (778), `TraitCutscene`, `TraitNpc` | Pick a die, reroll, index, filters, confirm | Shell, Chrome, Parts, RC, RarC | Very heavy: ~19 text strings. "REROLL", "BACK", "INDEX", "FILTERS", "RESET", "CLOSE", "CANCEL" (L214-369), "CLICK TO SELECT DICE" (L213), "HOLD TO AUTO-REROLL" (L589), "TRAIT INDEX", "TRAIT FILTERS" (L263,329), 3 hint sentences (L128,250,330) | 0 phone checks; hard px (80 offsets) |
| Guidebook | `Guide/Guide.luau` (592), `WalkthroughLogic`, `Walkthrough.luau` | Step list, progress, rewards still to earn | SimpleMenu, Chrome, Parts, RC | Medium: "Guidebook", "Rewards", "In Progress", "Claimed!" (L135,170,182,489), sentences (L234,241), quest text from config | 0 phone checks |
| Community (Rewards NPC) | `Community/Community.luau` | One-time group/like gift | Shell (free, `window`), Parts, RC | Medium: "Like the game & Join the group for", "FREE REWARDS!", "CLAIM", error sentences (L59-114) | Fixed 700x520 window |
| Update notes | `UpdateLog/UpdateLog.luau`, `UpdateLogData.luau` | Patch notes | SimpleMenu, RC, BossPortraitSprites | Text list by nature (`UpdateLogData` ~19 strings) | 0 phone checks |
| Board rewards (Leaderboard NPC) | `BoardRewards/BoardRewards.luau` | Last season reward | Shell, Parts, RC | "Players on the same wave share a rank.", "CLAIM" (L129,157) | Fixed |
| Results | `Results/Results.luau`, `ResultsView.luau` (1088), `ResultsLogic` | Victory/Defeat, reward tiles, XP bar, DR delta, DOUBLE REWARDS, RESTORE | Chrome, Parts, RC, ResultsSprites, UiSounds | Heavy: "VICTORY/DEFEAT/SUMMARY" (`ResultsLogic:124`), "CONTINUE" (`View:282`), "WINNER!" (L658), "DOUBLE REWARDS" (`ResultsLogic:103`), "RESTORE +N DR" (L76), "Lv. N", "N / M XP" | 11 phone hits |
| Player list | `TabList.luau` | Custom player list with chevron, damage per player | Chrome, RankSprites, UiKit | "In match" (L142), names | Fixed design px |
| Leaderboards | `Leaderboards.luau` | In-world boards | Chrome, RankSprites | names/numbers | Font GothamBlack (L24) |
| Banners | `Banner.luau` | Announcement and gift strip | Chrome | "ANNOUNCEMENT", "GIFT RECEIVED" (L14-15) + server line | Fixed |
| Loading | `LoadingScreen.luau` | Picture + bar | Chrome, Parts, Sprites.Loading | "LOADING" (L148) | Fixed |
| Teleporting | `Teleporting.luau` | Teleport overlay | UiKit.label | 2 text labels | Unverified |
| First-run hints | `FirstRunHints.luau` | 4 in-match hints with spotlight (see section 4) | Chrome.panel, Parts.text, SharedSprites.MenuArrowRight | 4 sentences (L29,31,38,45) | Phone branch (`place`, L127-132) |
| Admin* | `AdminPanel`, `AdminKit`, `AdminBoss`, `AdminGift`, `AdminAnnounce`, `AdminRoll` | Owner tools | Not audited | Out of scope for kids' UI | - |

Counts are literals only. Text built at runtime (dice names, stat values, quest sentences, shop offer names from the server catalog) is not counted; the real on-screen word count is higher. I did not locate where a die's ability sentence is authored (`Tabs/Dice.luau:136,279` reads `Ability`/`Description`; source in server config unverified).

---

## 2. Canonical building blocks to copy

### Best menu to clone

- Menu with no tabs and fixed content box: clone `Codes/Codes.luau` + `Codes/View.luau` (Shell `free = true`, small content, one button), or `Profile/Profile.luau` with `SimpleMenu.luau` (simplest: SimpleMenu already wires open/close/gamepad B/match-start auto-close; you only write `build(root, Z)` and a `render()`).
- Menu with tabs: `Settings/Settings.luau` (Shell + `shell:SetTabs`) or `Roll/Roll.luau`.
- Menu with list + detail: `Bag/Bag.luau` (uses Parts.Toolbar/Grid/Detail).
- Do not clone `Trait.luau` or `Play/View.luau` for layout: both are large, text-heavy and contain one-off hard-coded boxes.

### Modules and functions (exact names)

| Need | Module and function | Notes |
|---|---|---|
| Menu window (frame, title ribbon, close X, tabs, scaling, open/close sound and pop) | `Bag/Shell.luau`: `Shell.new(parent, {fit=function() return hud:GetBagInsets() end, name=, free=true, banner={text=}})` (L78), `:SetTabs{ {Id,Label,Icon?} }` (L549), `:OnTab`, `:OnClose`, `:Open`, `:Close` (L668/684), `.Slots.Content` | Every menu passes the same `fit` (`LobbyHud:GetBagInsets`, `LobbyHud.luau:1284`) and calls `hud:SetBagMode(true, name)` on open |
| Simplest wrapper | `SimpleMenu.new(parent, {hud, name, title, W, H, build, Up?})` (`SimpleMenu.luau:19`) | Returns `:Open :Close :Toggle :IsOpen :Destroy`; ESC/B, match start and Roblox menu close it |
| Register a menu | `Lobby.luau` `MENUS` table (L97-112) and `ui.X = X.new(ui.Root, { hud = ui.LobbyHud, toast = toast })` (L343-373) | Add an entry in both places |
| Panels, strips, fields | `Bag/Chrome.luau`: `Chrome.panel` (L112), `.strip` (130), `.field` (138), `.divider` (147), `.track` (157), `.scrollBar` (188), `.window` (70), `.restroke` (59); palette constants `Chrome.Fill/Dark/Light/Frame/PanelFill/PanelRim/FieldFill/TrackFill` (L14-37) | Use these, not `UiKit.panel` |
| Text with the house outline | `Bag/Parts.luau`: `Parts.text(parent, props, strokeThickness)` (L133); `Parts.fitSize`, `Parts.fit`, `Parts.measure` (L173-190) | Font FredokaOne, white, dark-navy stroke (9,14,24), truncates at end |
| Buttons | `Parts.button(parent, {Name, Style, Label, TextSize, Size, Icon?, Enabled})` (L330) and `Parts.setButton` (L290). Styles: Green, Red, Purple, Yellow, Grey, TabOn, TabOff, Gold(=Grey) (L270 area) | Disabled still fires Activated; controller shows a toast. `Icon` option exists: use it for icon-only buttons |
| Pills / tags | `Parts.Pill(parent, style, str, o)` (L212), `o.Icon` for a left icon | |
| Hover/press feel | `Parts.interact(btn, extra)` (L193) for Shell-style buttons; `UiKit.wire(btn, apply)` (`UiKit.luau:136`) and `UiKit.feel(art, scale, state, on)` (L170) for HUD-style art buttons | |
| Rewards | `RewardCell.Build(parent, chip, x, top, size, z, i?, tile?)` (`RewardCell.luau:94`), `.Art`, `.Look`; chip = `{Kind="Coin"|"Gem"|"Xp"|"Die"|"Item"|"RandomDie"|"TraitCrystal"|"Weapon"|"Enemy", Id?, Text, Label?}` | Owner rule: one square size for all reward cells |
| Rarity look | `RarityCell.apply(face, color, radius, phase?, thickness?)`, `.palette`, `.glow` | |
| Icons | `Sprites.luau` (HUD, dice, coin, gem, wave skulls; `Sprites.DieArt` maps die id to art), `SharedSprites.luau` (close X, tabs, pills, lock, check, arrows, `MenuArrowRight`, `GameFlag/Play/FastForward`), per-menu `*Sprites.luau`, `Bag/BagSprites.luau` | Coin/gem must reuse `Sprites.Coin` / `Sprites.Gem` (memory rule). Images must be group-owned (33284082); empty id renders blank |
| Scaling helpers | `UiKit.PHONE_H` (500), `UiKit.screenSize(container)` (honours `EmulateSize`, L24), `UiKit.round`, `UiKit.make` (L33) | |
| Sounds | `UiSounds.MenuOpened()` / `MenuClosed()` are called by Shell automatically; `UiSounds.Pop()` (L106), `RewardCue` (L145); click sound is automatic through the "something was clicked" path (L11-12 comment) | Do not add per-menu sounds |
| Toast | `deps.toast(text)` from Lobby (`Lobby.luau:129`) | Text only today |
| Number that counts up | `Scroller.new(eps)` (`Scroller.luau`) | It is a number animator, not a scroll widget (name is misleading) |

### Uniformity rules inferred from the code

- Font: `Enum.Font.FredokaOne` everywhere (27 uses). Exceptions: top-bar capsules use GothamBold (`LobbyHud.luau:507`), "1x" speed label GothamBlack (`Hud.luau:658`), `Leaderboards.luau:24` GothamBlack, dice description measured with Nunito (`Parts.luau:2450`, likely a mismatch with what is drawn; unverified).
- Window: dark gradient `Chrome.Fill` (27,27,32 to 20,20,24), golden-yellow animated rim `Chrome.Frame` (255,200,40), inner panels `Chrome.PanelFill` with `Chrome.PanelRim` (78,77,85). Corner radius: panels 14 (strips 10), tab art 14, pills fully round (999), legacy `UiKit.panel` 12 and `UiKit.button` 14.
- Close: the red diamond X (`SharedSprites.CloseX*`), top-right, straddling the corner, hit box at least 44 real px (`MIN_HIT` in Shell.luau). Title: ribbon on the top-left corner, text in Title Case, auto-fit.
- Tabs: gradient rounded rectangles 54 design px tall, selected = orange `TabOn`, others dark `TabOff`, optional icon left of label (hidden below 150 px tab width).
- Buttons: coloured gradient pills with lighter rim, hover scale 1.03, press 0.96 (Parts) or 1.07 / 0.93 (HUD tiles).
- Sounds: automatic open, close and click via Shell/UiKit.
- Text size floor: 14 (UiKit.label), 15 (Shell tabs), 11-13 (Parts pills, phone). Touch targets at least 44 real px.
- Legacy skin to avoid: `UiKit.NAVY / NAVY_LIGHT / ORANGE`, `UiKit.panel`, `UiKit.button`. Only `Hud.luau`, `Lobby.luau` (label) and `Teleporting.luau` still call `UiKit.label`; `UiKit.panel` and `UiKit.button` have no callers outside `UiKit.luau` (grep). Lobby's toast and Hud's message still use the old navy/brown skin (`Lobby.luau:41` comment, `Hud.luau:841-845`), which is the one visible inconsistency with the Shell look.

---

## 3. The top bar

What exists. Roblox's own top bar is 58 px at 1x. Both ScreenGuis use `IgnoreGuiInset = true` with `DeviceSafeInsets` (`Lobby.luau:297-304`, `Hud.luau:380-385`), so our UI can draw under it. Both HUDs read `GuiService.TopbarInset.Height` and scale a right-aligned capsule bar to 44 px buttons, 12 px in, centred at y = 34 px (58 px / 2 + 5): `LobbyHud.luau:524-531`, `Hud.luau:897-900`.

Lobby, today:
- Left (about 0-170 px): Roblox's own menu and chat buttons (not ours). Our left menu column starts below at design y centre of screen, so the strip right of them is empty.
- Centre: empty; the toast appears here at y = 10 (`Lobby.luau:143-144`), so toasts cover the bar zone.
- Right (our `TopBar`, `LobbyHud.luau:509-622`): Event pill (icon + name + timer, hidden until an event, L544-558), Players icon (opens TabList), Update (megaphone icon + the word "Update"), Settings gear. Order is LayoutOrder 1-4.
- The Profile art for a top-left Lv/XP block exists (`Sprites.Profile` Ring/BarLv/BarDR/XpTrack/XpFill, `Sprites.luau:54-60`) but nothing requires it (grep): unused. XP and level are drawn at the bottom instead.

Match, today (`Hud.luau`):
- Centre: StatusBar 660x74 at y = 14 under the same UIScale (wave number, hearts, MP; L407-460) with the wave-skull track below it. It is not aligned to the 58 px band.
- Right (`TopBar`, L580-700): speed vote capsule (`1x/2x` text + play icon), Players icon, surrender flag (in the gear slot). Gem-bonus badge is bottom-left.

Unused or under-used space:
- Lobby: the whole centre and the strip between Roblox's left buttons and our capsules. Level and XP, gems and coins (currently bottom centre, hidden on phones when a menu is open, `LobbyHud.luau:1273-1280`), the quest/daily/guide "!" attention state, and the Starter Pack promo (parked under the right column at `LobbyHud.luau:625-650`) could all move here.
- Match: status bar sits below the band; the band itself is only used on the right.
- Top-right capsule text: "Update" is the only word, easy to drop (icon only).

What could go there (proposal for the revamp, not decided): level + XP ring and currencies in the lobby centre; wave, hearts and MP in the match centre inside the band; the right cluster unchanged but icon-only; toasts moved out of the band or into an icon + number style. This must respect `TopbarInset` (read live, `LobbyHud.luau:525`) and stay out of Roblox's left buttons.

---

## 4. Existing tutorial and hint mechanics

A blackout with an arrow and a spotlight already exists three times (same technique, copy-pasted):

1. `FirstRunHints.luau` (238 lines, in match). `Start()` (L51) builds two ScreenGuis: card+arrow (DisplayOrder 9) and "FirstRunDim" (DisplayOrder 8, ScreenInsets None, L61-68). `dim(target, block)` (L79-95) lays four black bars at 0.3 transparency around a rectangular hole over the target (bars extend 4000 px past the screen); the bars swallow taps outside the hole when `block` is true, but the Hud target stays tappable. Arrow = `SharedSprites.MenuArrowRight` tinted red, rotated 90 / -90 / 0 / 180 and bobbing (L110-120, L148-173). Targets are found by Name in the `Hud` ScreenGui: "Summon", "Hearts", "Speed" (Pick, L22-49). Loaded automatically: the Loader starts every ModuleScript in `Controllers` (`src/shared/Core/Loader.luau`, `src/client/init.client.luau`). Only active while `snap.RunsPlayed == 0` and mode is not Duel. Text is a card with a sentence ("Tap SUMMON to add dice to your board!", L29), not an icon.
2. `Guide/Walkthrough.luau` (529 lines, lobby menus). Same dim approach in `Walkthrough:_dim` (L366-380), plus an outline ring around the target (L479-483), arrow with side-aware rotation (L486-495), and a card with step text, step counter, NEXT button and X. Targets are found by the `GuideTarget` attribute or instance Name only while truly on screen (`shown`, L38-52). Step data is in `Guide/WalkthroughLogic.luau` (STEPS: Tour, G3, G2, S1, G11, G5, G6, G8, G9, G10); each step is `{Open, Hud, Label, Text, Target, Until, Gone, Walk, Fill}`. Includes ground arrows to the Roll station and Trait NPC (`walkSpot`, L25-34). It is created in `Lobby.luau:374-386` and launched from a Guide row click or the first-join Tour (`Lobby.luau:290-292`).
3. `LobbyHud.luau:757-800` "GuideDim" blackout around the Guide tile with the line "Open the Guide to get started!" (L773), plus a bobbing `GuideArrow` (L724-740) driven by `SetGuideArrow` (`LobbyHud.luau:1329`).

Gaps vs the rule "arrows over a blacked-out screen with a spotlight":
- The hole is a plain rectangle (no rounded or circular spotlight); darkness is 0.3 transparency (not black).
- Every step is a sentence in a card. None is icon-only (e.g. a finger/arrow plus the target's own icon).
- The hearts hint does not swallow taps (`block = false` for Hearts, FirstRunHints L149).
- Hints are hard-coded to Hud element names; no shared "SpotlightService".

Where to reuse: extract `dim()` + arrow placement (identical in the three files) into one `Spotlight` module, keep `WalkthroughLogic` step data and the Name/`GuideTarget` target lookup as the source of truth, and make `Pick` in FirstRunHints return a step table instead of strings. The tutorial was intentionally removed on 2026-12-10 (per `docs/GDD.md:25`: no forced tutorial, hints only while no run is finished, Guidebook = optional quests); a revamp that adds a forced overlay reverses that decision (owner call).

---

## 5. Ten most text-heavy or unclear screens (ranked)

1. Settings (`Settings/View.luau`, `src/shared/SettingsDefs.luau`). 20 rows each with a name and a one-sentence description (e.g. "Display an on-screen banner when a new wave begins.", "Show damage values above enemies when they take damage."). Convert to icon + toggle/slider; keep the description as a tap-hold tooltip. The tab names "AUDIO / GAMEPLAY / GRAPHICS / MISC" (`Settings.luau:42-44`) become icon tabs (Shell tabs already support `Icon`). Note that 4 GAMEPLAY settings are `noEffectYet = true`; unverified whether they are hidden in the UI.
2. Trait reroll (`Trait/Trait.luau`). 7 button words plus 3 hint sentences and 2 headings: "REROLL / BACK / INDEX / FILTERS / RESET / CLOSE / CANCEL" (L214-369), "CLICK TO SELECT DICE" (L213), "HOLD TO AUTO-REROLL" (L589), "Rerolling replaces your active die's trait" (L128), "Tap the die whose trait you want to reroll" (L250), "Selected traits ask before rerolling" (L330), "TRAIT INDEX / TRAIT FILTERS" (L263,329). Use dice icon, reroll-arrows icon, filter funnel, tick, X; pull cost via `Sprites.TraitCrystal`. The swap button already takes `Label = ""` (L167), a good pattern.
3. Play menu (`Play/View.luau`, `PlayLogic.luau`). "ENEMIES & EFFECTS", "BOSS EVERY 5 WAVES", "MILESTONES" (`View:777,798,809`), tag pill "FIRST CLEAR / REPEAT / EVERY WAVE" (L740), "NEW RANK", "YOU", "CLAIM/CLAIMED" (L1471-1529), "WIN STREAK" (L1901), "FIND MATCH" (L2037), "NO RANKED PLAYERS YET" (L1640), tooltip Rows in `PlayLogic:417-594`. `Sprites.Wave.Boss` skull is already used beside "BOSS EVERY 5 WAVES": drop the sentence and keep the skull with a "x5". Tabs "WORLDS" and "1v1" (`Play.luau:52-53`) already have icons.
4. Quests (`QuestLog/QuestLog.luau`, `Detail.luau`, `Toolbar.luau`, `src/server/Config/Quests.luau`). Filter text "All Quests / Daily / Weekly / Story / Claimable" (QuestLog:32-36), sort labels with arrows (39-46), "QUEST DETAILS / ACHIEVEMENT / MASTERY DETAILS" (55-82), "Show:", "Search..." (`Toolbar:24`), "Claim All (n)" (`Detail:436`), plus 25 sentence quests (`Desc = "Claim a Daily reward"` etc.). Icon filter chips (calendar, week, book, gift) and an icon + bar for each quest; keep the sentence as a tooltip. `QuestSprites.luau` already has ~60 images.
5. Bag detail panel (`Bag/Parts.luau:2440` description; `Bag/Tabs/Dice.luau:195-207` "Damage/SPA/Target/DPS", `Parts.luau:1910` "COMBAT STATS", `Bag.luau:93-108` "UNEQUIP ALL"/"TEAMS", `Tabs/Dice.luau:298-305` "UPGRADE/EQUIP/UNEQUIP"). Stat rows already carry `Icon = "IconHourglass"` (`Tabs/Dice.luau:199`): extend that to all rows and hide the word; buttons to icons (up-arrow, check, bin, team icon). The die ability paragraph is the largest block of reading in the game.
6. Profile (`Profile/Profile.luau:22,84-124`). Seven stat words plus three headings. Replace with icons (flag/wave, sword/win, broken heart/loss, percent, flame, clock) and numbers; headings become icons (die, rank crest, trophy).
7. Results (`Results/ResultsView.luau`, `ResultsLogic.luau:76,103,124`). "VICTORY/DEFEAT/SUMMARY" (trophy/skull art already exists: `ResultsSprites.TrophyGold/TrophyRed/Skull`), "CONTINUE" (arrow icon), "WINNER!" (L658), "DOUBLE REWARDS" (x2 badge), "RESTORE +N DR" (icon + number), "Lv. N" and "N / M XP" (progress ring).
8. Shop (`Shop/View.luau`). Offer names uppercased as titles (L397), "Instantly receive +X!" (L674), "FIRST TIME" (L752), "ODDS DETAILS" (L448) and the odds footnote (L593), "CLOSE" (L604). Use big icon + number + price, a "1st" or star badge instead of "FIRST TIME", an "i" icon for odds, X for close.
9. Guidebook and walkthrough cards (`Guide/Guide.luau:135-241`, `Guide/WalkthroughLogic.luau` 23 sentences, `FirstRunHints.luau:29-45`, `LobbyHud.luau:773`). Every step is a sentence ("Press CLAIM.", "Select your best die first."). Replace with spotlight + arrow + the target's icon; keep one short word at most.
10. Lobby HUD tiles and Co-op popup. `LobbyHud.luau:296-305` writes a text label under every tile icon (Dice, Play, Items, Quests, Profile, Guide, Codes, Daily, Shop); tile icons already exist (`Sprites.HudIcon`), so the label can go (keep as tooltip on hover/long-press), plus "STARTER PACK" / "10K GEMS +" (L636-648) and the "Update" capsule word (L602). `Play/CoopPopup.luau`: "CO-OP", "+15% GEMS WITH A FRIEND" (L101, use `Sprites.Gem` + "+15%"), "PARTY", "PLAYERS IN THIS SERVER" (L556), "Friends on any server can enter this code" (L406), "No other players in this server" (L280).

Honourable mentions: Roll reveal and odds panel ("FEATURED DICE", "RARITY CHANCES", `Roll/View.luau:169,289`), Community ("Like the game & Join the group for", `Community.luau:59`), Daily ("CLAIM", `Daily/View.luau:293`), the toast sentences (`Lobby.luau:57-83`, about 25 sentences), and all server error replies shown as toasts.

---

## 6. Phone vs desktop parity risks

1. Two layout regimes, split on `UiKit.PHONE_H = 500` (screen height). Desktop menu window is the 1672x941 design rect placed at x = 274 * scale from the left and ends 103 design px above the bottom (`LobbyHud.luau:1284-1308`, `WINDOW_LEFT`, `WINDOW_BOTTOM_GAP`). On phones the window instead fills "the free region" right of the nine tile buttons at 0.86 of its height (`Shell.luau:283-290`) and caps small menus at scale 0.7 (L279-281). The two are not the same composition. A shard, a small desktop window or an emulated 800x480 window under 500 px height flips to the phone path.
2. Phones hide the coin row, deck bar and XP bar whenever a menu is open (`LobbyHud.luau:1273-1280`); desktop keeps them. Parity breaks for any flow that needs those (tutorials that point at the deck).
3. Settings UI Scale applies on desktop only (`LobbyHud.luau:431-433`, `Hud.luau:888-893`, `Shell.luau:271`). A user changing it sees a different result than on phone.
4. Fixed design-pixel sizes inside UIScale are everywhere (`UDim2.fromOffset`/`Vector2.new(n,..)` hits: Parts ~141, LobbyHud ~75, Hud ~84, Play/View ~105, Trait ~80, Detail ~62). Safe only while the single UIScale holds; text pixel sizes then vary with the scale (phone floor 0.5 in `LobbyHud.luau:430`, so 22 design px labels render near 11 real px on phones).
5. Text floors are inconsistent: UiKit.label 14, Shell tabs 15, Parts pills 11, FirstRunHints phone 12 (`FirstRunHints.luau:131`), Walkthrough card 13 with a header of 11 (`Walkthrough.luau:350-358`). The Hud enforces 13 real px for NextWave (`Hud.luau:~905`). A text-light revamp reduces the risk but any retained text needs one floor.
6. Overlay cards have separate phone and desktop sizes: FirstRunHints card 440x56 vs 230x30 (L129), Walkthrough 480x116 base with phone overrides (`Walkthrough.luau:109-110,344-363`). The card anchors at 78-80 percent of screen height; the hearts hint places the card at `math.max(80, ...)` px (FirstRunHints L173), a hard-coded value.
7. Hard-coded anchors: LobbyHud left grid and right column at 20 px margin (`CELL_MARGIN`), vertically centred at 0.5; Starter Promo at `CELL_H + 80` px below centre (L634); Guide arrow 6 px beyond the tile (L731); Hud `Top` frame at y = 14 (`Hud.luau:407-413`); Hud wave track `TRACK_MAX_W` 700 design px (L~905); toast at y = 10 (`Lobby.luau:144`).
8. The top bar scales from the Roblox TopbarInset value, but the left half of the strip belongs to Roblox buttons (unverified how wide on every device). Do not place anything at the top left without checking `GuiService.TopbarInset` and the safe-area insets.
9. `Shell.TIER.Compact` (`Shell.luau:48-61`) is dead on phones (`compact = phone and not shrink`, and `shrink = phone`, L283-292) but still referenced in many Parts `Compact`-attribute branches (e.g. `Bag/Parts.luau` 25 hits, `Daily/View.luau` docs). Dead branches make parity reasoning harder.
10. Test hook risk: `UiKit.screenSize` honours an `EmulateSize` attribute (L24-27) used only for captures; layouts that read `AbsoluteSize` directly (e.g. `Walkthrough.luau`, `FirstRunHints.luau` use `gui.AbsoluteSize`) ignore it, so captures can differ from real devices.
11. Spotlight hole is rectangular and measured from `AbsolutePosition` with an offset between two ScreenGuis (one with safe insets, one with `ScreenInsets.None`; `Walkthrough.luau:368-372`). Any change in inset handling (notched phones) moves the hole relative to the target.

---

## Checks I did not do

- No screenshots; no measurement of real rendered text sizes on 844x390 or 667x375.
- Did not read `Bag/Parts.luau` lines 428-1476 and 2000-2489 in full, nor `Play/View.luau`, `Shop/View.luau` beyond string and phone hits; counts for those are grep-based.
- Did not verify how many "noEffectYet" settings are hidden, where die ability sentences are authored, or Teleporting's layout.
