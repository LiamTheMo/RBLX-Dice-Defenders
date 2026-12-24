# Growth plan: raids, challenges, retention, likes, spending

Status 2026-12-22. Challenges and Ranger levels are live, evolution is on for everyone and the Raid is built but admins only. The sections below are the original design notes; the current rules are in `Config/Challenges`, `Config/Ranger` and `Config/Raids`. All numbers are *tune*.

## Done this pass (uncommitted)
- Evolve menu uses the Guide window size (1060x580), 7 columns, larger chips; same Shell and banner as the other menus.
- Evolution is permanent: an Evo move or the placeholder Evo bonus is on at any pip once the die is evolved
  (`Moveset.active`, `Moveset.Bonus`, `PipTiers.Bonus`, stats screen `DiceStatsLogic`). The pip 7 row in the data is only where it is listed.
- First-clear rewards are unified (`Stages.Reward`): pay follows the waves only (no HP term), and a first clear ignores the world's
  RewardMul. Stage 6 first clear is about 900 Gems / 1350 Gold in every world (was about 2k in W1 and 12k+ in W2).

## Friction found as a new player (Studio, fresh profile)
1. The first screen is a full-screen Update Log, then the Daily popup, then a Guidebook walkthrough tip on top of both. Three overlays before the first action.
   Fix: show the Update Log only to returning players; queue Daily after the first run.
2. The five deck slots are empty on a new profile (`Deck = {}`), so the first run needs a manual equip. Fix: auto-equip the five starters on join.
3. The walkthrough tip "Open Guide" stays on screen over other menus (it sat on top of Evolve). Fix: dismiss it when any menu opens.
4. Guidebook step 1 is "Claim Daily", which the player has just done in the Daily popup, so the Guide opens with a ready claim: fine, but step 2
   "Roll at the Roll station" needs the player to walk to an NPC with no marker on phone. Fix: add a beacon or a "go there" button.
5. Not verified: phone layouts of the Guidebook (844x390 looks fine: list and rewards panel both fit), Play menu, Evolve on phone.

## Raid mode (design; first slice built)
- Built slice: `Config/Raids` ("Shibuya" on its own map World5, World 1 stage 3 rules at 10x HP, every boss the Hex Emperor, burning board cells, no daily limit, party of two or admin/Studio Solo),
  `Rules/Raids`, `StartRaid` remote, `Meta.Raid`, a RAID tab in Play. State is `profile.Challenges` key `R<week>` (first clear paid).
  First clear of the week pays tier 4+5 mats, 5 Trait Crystals, 250 gems; later clears tier 4, 2 crystals, 75 gems. Not built: 3-4 players, boss phases, tickets,
  a title, an in-run banner, cross-server start (a full server answers ServerBusy).
- A weekly boss raid: 2-4 players, one big boss with phases, 10 minutes, shared board per player as in Co-op.
- Reuse: `MatchService` Co-op room, party code, `Bosses`, boss ability library. New: a `Raid` mode flag in `Match.New`, a raid boss entry in `Worlds`.
- Rewards: Evolution materials (the only source of the stage 2 mats), Trait Crystals, a cosmetic title. Flat pay, no HP scaling.
- Build order: (1) config + one boss on an existing arena, (2) lobby entry + party reuse, (3) rewards.

## Daily / hourly challenges (first slice built)
- Built: `Config/Challenges`, `Rules/Challenges`, `StartChallenge` remote, `profile.Challenges`, a CHALLENGES tab in Play (stage 1 of world 1, 6 modifiers, flat material / crystal / gem pay, chest for all 3 daily). Not built: an in-run modifier banner, a hosted-pass cosmetic.
- Hourly: a rotating modifier run (one world, fixed seed, e.g. "Fast enemies", "No merging above pip 4") that pays one evolution material or crystals.
  Seed = `os.time() // 3600`, so every player sees the same run and the server can verify it.
- Daily: three modifiers a day, each pays a material tier; a chest when all three are done (same shape as the Daily quest chest).
- Reuse: `Quests` Daily set and chest, `Match` stage mode with a `modifier` field, `Rewards` bundles. New: `Config/Challenges.luau`, a Challenges tab in Play.
- Anti-abuse: claim flags in `profile.Challenges[key]`, one pay per key.

## Bounce rate and D1 retention
Roblox's own guidance and common top-game practice:
- First 60 seconds: the player must act within 10 seconds and finish a first win in under 3 minutes. Cut overlays (above), auto-equip, and send them
  to a guaranteed-win first run with the first die drop.
- Show a reason to return before they leave: a Daily day 2 preview on the claim screen ("Come back tomorrow: 250 Gems + a Shard"), the first-clear
  chest of the next stage, a timer on the hourly challenge.
- Log a funnel with `AnalyticsService` (existing audit skill: rbx-instrument-analytics): join, daily claimed, first roll, first run, wave 5, stage 1 clear,
  second session. Without it the 65% / 39% numbers cannot be split by step.
- Mobile first: tap targets 44 px or more, no text under 14 px at 667x375, one-thumb flows.
- Push return: Roblox "Join Notifications" and an in-game follow prompt after the first clear (a followed player gets the experience in their feed).

## Like to dislike ratio
Dislikes in this genre come from: a confusing start, being stuck behind a wall (gold/gems), unfair paywalls, bugs or lag, and no one to play with.
- Ask for the like at a good moment, not at join: after a first-clear or a rare drop, one dismissible prompt with a small reward for opening the
  experience page is allowed, a reward for the like itself is not.
- Fix the first 3 minutes (above) and keep a visible next goal at all times (Guidebook, Quests).
- Keep the beta and bug surface low: ship fixes in the Update Log, answer the group wall and comments, pin known issues.
- Do not gate fun behind payment: keep paid items to speed, cosmetics and convenience (see below).
- Get a real read of the cause: the Roblox Creator Dashboard shows like ratio by day; compare it to each release date.

## Spending
Existing: Starter bundle (99 R$), Premium +10% gems, Double Rewards, VIP, game passes.
Add, smallest first:
1. Show the Starter bundle once, after the first run ends (win or lose), with the contents and a "one time only" timer.
2. Daily Shop slots (rotating gems-for-gold offers) so a returning player sees a changed shop.
3. A second Daily reward track for Premium players (day 1-7 doubled), shown greyed for others.
4. Auto-roll / skip animations as a pass.
5. Limited cosmetic dice skins on the hourly challenge pass.
Rule: never sell raw power that makes the Evolve materials or first-clear rewards trivial.
