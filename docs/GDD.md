# Dice Defenders: design document

The code under `src/` is the source of truth. This file describes what is built; anything not built is marked **Proposed** and listed again in [FUTURE_UPDATES.md](FUTURE_UPDATES.md). The planned full revamp is in [REVAMP_PLAN.md](REVAMP_PLAN.md) and is not implemented.

All dice, art, names and UI must be original, not copied from Random Dice or other games. The enemy HP model and the Duel rules follow Random Dice data as the owner supplied it.

## 1. Concept

Players equip a deck of five dice, summon them onto a 5 x 3 board (15 cells), merge them to raise their pips and survive waves. Pips run 1 to 7; 7 is drawn as a gold star. A die's attack rate is its base rate times its pip count, so pips raise the rate and not the damage per hit.

There are four worlds (`Shared/Worlds`, see [WORLD_REPLACEMENT.md](WORLD_REPLACEMENT.md)): 1 Rift Dungeon (was Dice Kingdom), 2 Moonlit Mountain (was Frost Peaks), 3 Spiral Town and 4 Cursed City (a time-limited event, admins only until `FeatureLocks.World4.Locked` is cleared). Worlds 2-4 are the tougher ones (enemies x10 HP, rewards x2, no boss dice, placeholder values). Each world opens once all six stages of the world before it are cleared (admins skip the stages); the event world needs only its flag. Every world has 10 enemy looks over the same four roles (3 Grunt, 2 Runner, 2 Brute, 3 Boss): stats are shared per role, the server picks the look per spawn from the run id, and the boss abilities are still the old ones. Worlds 3 and 4 have no map yet and borrow the routes of world 1 and 2.

## 2. Modes

| Mode | Players | Rules |
|---|---|---|
| Solo | 1 | One board, one lane. Either a Stage run (stage 1 to 6 of the picked world, ends at its clear wave) or Infinite (endless; opens once all six stages of the world are cleared). |
| Co-op | 2 | Each player has a board, deck, MP, summon budget. Two mirrored lanes join before the exit. Wave progress and lives are shared; every kill pays MP to both players. Players form a party from the Play menu's CO-OP button (`PartyAction`): random matchmaking, a short join code that works across servers, or an invite to a friend in the same server (a slide-in card). The party popup lists every other player in the server (friends first) with an invite button, plus a button for Roblox's own invite menu. Both then ready up (`CoopReady`). Two Roblox friends playing together earn +15% run Gems (`Balance.CoopFriendGemBonus`). See `Services/PartyService`. |
| Duel (1v1, ranked) | 2 | Each player has their own lane, lives and MP. Both lanes get the same mobs, and each wave ends with a boss per lane. Ends at 0 lives or a surrender; there are no draws. Players are matched by rank (`QueueDuel`), or get a bot after 6 s. See [DICE_RATING.md](DICE_RATING.md). |

Solo and Co-op run in the lobby place. A Duel runs in a reserved server (a same-server bot Duel in Studio or when teleporting is unavailable). 1v1 is open from account level 1 (`Balance.DuelMinLevel`). Solo and Co-op need five equipped dice (`Deck.IsReady`). Either player in a room can vote for 2x speed; it applies only when every human in the room has voted (`Rules/Speed`).

**Stages** (`Config/Stages`): 6 per world, cleared at wave 10 / 15 / 20 / 25 / 25 / 25. A stage opens when the one before it is cleared. Enemy HP is multiplied by 1 / 1.5 / 2 / 3 / 4 / 5 per stage (worlds 2-4 x10 on top); Infinite is as hard as stage 6 and pays x2.2 Gold and Gems and x1.7 XP per wave. A stage clear pays a flat bundle instead of the wave reward: the repeat reward is 0.75 x sqrt(HP multiplier) x an Infinite-length run, the first clear 3 x that, plus 3 Trait Crystals once. Stage runs drop no dice, shards or weapons and do not rank on the Wave boards. The stage materials (`DkMat1-5` Rift Dungeon, `FpMat1-5` Moonlit Mountain, `W3Mat1-5`, `W4Mat1-5`) exist as Items but are not paid yet.

**First run:** there is no forced tutorial. `Controllers/FirstRunHints` shows pointing hints (SUMMON, merge, hearts) while the profile has never finished a run. The Guidebook (`Controllers/Guide`) is nine `Guide` quests (Daily Reward, Roll, Equip 5 Dice, Start a Game, Use a Shard, Upgrade a Die, Reroll a Trait, Claim a Quest, Redeem RELEASE) plus a completion reward (5,000 Gold, 1,000 Gems, 10 Trait Crystals, a random Legendary). New profiles start with the starter deck.

## 3. A match

- **Start:** 100 MP, 3 lives. The first wave starts 4 s after Start and each later wave 4 s after the previous one is cleared (`Balance`).
- **Summon:** costs 10 + 10 x (summons so far) MP, so 10, 20, 30, 40 ... A pip-1 die of a random deck type lands in a random empty cell.
- **Merge:** two dice of the same type and the same pip (1 to 6) become one die of pip + 1 at the target cell. The new type is re-rolled from the deck. Two 7-pip dice do not merge.
- **Attacks:** automatic. The first shot goes to the living enemy furthest along the path, anywhere on it (no range limit). In a Duel a die only sees its own lane; in Co-op both lanes share the stretch past the junction. Every shot has a 3% crit chance (`Balance.Crit`), a crit hits for x2 plus the crit damage earned from die levels.
- **Kill MP:** by wave band 10 (waves 1-5), 20 (6-10), 30 (11-15), 40 (16-20), 50 (21+). A Brute pays x5 and a Boss x10 (`Balance.KillMp`). There is no wave stipend. Duel kills pay differently (DICE_RATING.md).
- **Die stats popup:** MP only buys Summons (the in-match Power Up was removed). Tapping a deck tile at the bottom opens a small scrolling card with that die's live stats and modifiers (`docs/DICE_STATS_POPUP.md`).
- **Aura:** Beacon gives its four orthogonal neighbours attack speed (`base 6% + 1% per extra pip`), capped at +30% per die.
- **Weapons:** players swing a held weapon at enemies (`WeaponSwing`; `Shared/Weapons`). Wooden Bat (default): Wounded, +10% damage taken for 10 s. Icicle (drops from Frost Peaks at 1% a cleared wave): bleed and a 10% slow for 10 s. Weapon hits also break boss portals, locks and pillars.
- **Lives:** Grunt and Runner breaches cost 1, Brute and Boss cost 2. At 0 the run ends.
- **Enemy HP and waves:** see [WAVE_SCALING.md](WAVE_SCALING.md).

## 4. Dice, levels, traits and rarities

Rarities, in order: Common, Rare, Epic, Legendary, Mythic, Secret. The roster is 43 dice: 11 Common, 7 Rare, 7 Epic, 11 Legendary, 5 Mythic (Twin Void, Dome Veil and the boss dice Oath Chain, Trick Mask, Hex Cleaver) and 2 Secret (Dawn Form, Doom Crown); see [DICE_CATALOG.md](DICE_CATALOG.md). The boss Mythics come only from boss drops, never from rolls. Starter deck: Mana Shard, Rift Dagger, Gate Maul, Twin Fang, Hunter Bow.

Die levels cost spare copies and Gold (`Config/Progression.DieLevel`). A die tops out at class 15, so the top level is Common 15, Rare 13, Epic 11, Legendary 9, Mythic 7, Secret 5. Hit damage grows evenly to x6 at a die's top level. Each level step also adds crit damage percent to the whole account (every die's crit uses it, Astral's Singularity too). In Duels the crit bonus is 0 for both seats. Spare copies come from rolls, rewards and shards (one shard of the die's rarity becomes one copy, via the Bag).

Mastery: after a run every owned die in the match deck gains Mastery XP equal to the waves completed (curve in `Progression.Mastery`, max level 20; levels 5 / 10 / 15 / 20 pay a reward once per die).

Traits (`Shared/TraitDefs`, `Rules/Traits`): every owned die carries one trait, a permanent buff on that die type in matches. The Trait NPC rerolls it for 1 Trait Crystal (`FeatureLocks.TraitReroll` is open). Rarity odds per reroll: Common 48.2%, Rare 30%, Epic 15%, Legendary 4%, Mythic 2.5%, Secret 0.3%. Traits are effects such as +damage, +attack speed, +kill MP, boss damage, Overload, Echo, Deathmark.

## 5. Economy

| Resource | Source | Use |
|---|---|---|
| Gold | Run reward (Gems x 1.5 per wave), daily login, quests, milestones, Duel win streaks, DR road, codes | Die level-ups |
| Gems | Run reward (Random Dice card schedule x10, see BALANCING.md), quests, achievements, milestones, daily login, codes, Duel | Rolls, Shop |
| Trait Crystals | Stage first clears, Frost Peaks waves, login calendar, quests, codes, leaderboards, Shop | Trait rerolls |
| Shards (Common to Secret) | Wave drops, quests, login, milestones, Shop | One shard = one spare copy of a die of that rarity |
| Gold Pouch | Items | Use for 200 Gold |
| XP / account level | 10 per wave | Levels 1 to 50 (`Progression.Account`) |
| MP | Kills | Match only, never saved |

Claimed through the lobby: Guidebook and story quests (G2, S1, G11, G3, G5, G6, G8, G9, G10, GF; S2, S4-S7), daily quests (D1-D5) and weekly quests (W1-W5), the 7-day login calendar, play milestones (Dice Kingdom P10 to P100, Frost Peaks F10 to F100), achievements (A1-A5), mastery rewards, the 1v1 DR road (a step every 100 DR) and redeem codes. Rewards are `Rules/Rewards` bundles; every write is all-or-nothing and runs once per run id. Leaderboards: a Wave board per world and a DR board (`Services/LeaderboardService`); the closed Wave season (`Leaderboard.Season` = 2) pays placement rewards at the Leaderboard NPC. The Rewards NPC pays group members the one-time `COMMUNITY_REWARD`. Admins can send a timed global gift (`Services/GiftService`).

Roll (Standard pool): 100 Gems per roll, 1000 for ten; Mythic pity at 1500 rolls; a featured banner of two Legendary and one Mythic die rotates every 30 minutes (display only). Shop tabs: Featured, Gems, Gold, Shards, Boosts and Crystals, all Robux offers with developer product ids, plus two offers sold from the match results (DR Restore, Double Rewards). Passes: VIP (299 Robux, every roll 10% cheaper, +10% run Gems) and Auto Roll (199 Robux). Roblox Premium members earn +10% run Gems. Numbers are in BALANCING.md.

## 6. Enemies and bosses

| Kind | Speed (studs/s) | HP | Breach |
|---|---:|---|---:|
| Grunt | 6 | Base HP | 1 |
| Runner | 9 | Base HP x 0.5 | 1 |
| Brute (mini-boss) | 5.33 | Base HP x (5 + 1.5 per earlier Brute) | 2 |
| Boss | 3 | Base HP x (10 + 1.5 per earlier Boss) | 2 |

Boss variants are rolled per run from the world's pool, never the same one twice in a row. Each has one ability (`Shared/Bosses`), first cast 3 s after it spawns:

| Boss | Ability | Interval |
|---|---|---|
| Goblin King | Portal Summon: opens a portal that spawns Grunts and every 3rd a Runner until broken (3 weapon hits) | 14 s |
| Cursed King | Hammer Lock: locks 3 dice (up to 6 at once; 3 weapon hits break a lock) | 16 s |
| Court Jester | Dice Shuffle: changes the pips of 5 dice by up to 2 | 12 s |
| Avalanche King (World 2) | Glacial Armor: +15% max HP shield per cast, capped at 30% | 16 s |
| Blizzard Shaman (World 2) | Whiteout Pillars: a pillar marks 3 dice (3 pillar sockets, 10 weapon hits to break) | 16 s |
| Ice Dragon (World 2) | Whiteout Dive: jumps forward 25% of the route | 16 s |

The boss stands still while it casts. A killed boss can drop its Mythic die (Cursed King Oath Chain, Court Jester Trick Mask, Goblin King Hex Cleaver): 0.1% up to wave 51, then +0.01% a wave, capped at 1% (`Balance.BossDieDrop`); World 2 bosses drop none.

## 7. Lobby and menus

Sprite HUD: Shop, Roll, Bag, Play, Codes, Daily, Quests (Daily, Weekly, Dice and Event tabs; the Guidebook is its own menu) and Settings, plus Gold, Gems, Trait Crystals, level and XP, and a five-slot deck bar. Bag has Dice, Materials, Items (including Weapons) and Cosmetics tabs (use, shard, equip, five saved teams, die upgrade). Lobby NPCs: Trait Reroll, Leaderboards, Rewards (group reward and season payout) and an update-log pedestal. Settings are a registry in `src/shared/SettingsDefs.luau`, saved in the profile; settings the game does not use yet are labelled "coming soon". `Controllers/Preload` loads every `*Sprites` asset behind a loading message before the lobby opens. Experience badges (`Config/Badges`, `Services/BadgeService`): First Run, Wave 10/30/50/75/100/150/200, one per rolled rarity from Rare, and Boss Die; only FirstRun and Wave 10/30/50/75 have badge ids yet, the rest award nothing until an id is set. An admin panel (`Controllers/AdminPanel`, `Rules/Admin`, one allowed user id) can grant items, force rolls, spawn bosses, send banners and global gifts.

## 8. Server structure and remotes

Boot goes through `src/shared/Core/Loader`. Pure rules in `src/server/Rules/` are spec-tested headless; `Services/` hold the Roblox glue (`MatchService`, `QueueService`, `PartyService`, `ProfileService`, `ShopService`, `RedeemService`, `LeaderboardService`, `BadgeService`, `GiftService`, `AnnounceService`, `WeaponService`, `TraitNpcService`, `PlayerPolicy`, `VipService`, `AdminService`); `Infrastructure/` has the profile store, teleport and MemoryStore gateways with in-memory fakes, analytics, and the rate-limited guarded remotes. Profile schema is version 18 (`Rules/ProfileSchema`, with migrations). Balance numbers live in `src/server/Config/` and never reach the client.

Remotes (`src/shared/Net/Remotes.luau`), client to server, all with a sequence number and a `(ok, code)` reply: `Start`, `SetWorld`, `Summon`, `Merge`, `EquipDeck`, `TeamAction`, `ClaimQuest`, `RedeemCode`, `ClaimBoardRewards`, `ClaimCommunity`, `SaveSettings`, `BagAction`, `Roll`, `LoadingDone`, `Buy`, `UpgradeDie`, `TraitSwap`, `TraitReroll`, `CoopReady`, `PartyAction`, `QueueDuel`, `SetSpeed`, `WeaponSwing`, `Surrender`, `LeaveDuel`, and the admin-only `AdminAction`, `AdminGift`, `AdminAnnounce`, `AdminRoll`, `AdminBoss`. Server to client events include `State`, `Enemies`, `Meta`, `Catalog`, `RollResult`, `CoopInvite`, `Notice`, `Broadcast`, `Gifted`, `Teleporting`, `Announce` (a Secret die was rolled) and `PurchaseFx`.

Server-authoritative rules: deck ownership, cell state, merge type and pip, MP and prices, receipts (granted exactly once per PurchaseId), rewards (once per run id), rate limits per remote (`Balance.Remotes`) with a kick threshold, and paid random items are blocked where Roblox policy restricts them (`PlayerPolicy`, fail closed).

## 9. Proposed, not built

The planned full revamp (reskin, evolution, ability procs, new duplicates system) is described in [REVAMP_PLAN.md](REVAMP_PLAN.md); none of it exists yet.

- Worlds beyond Frost Peaks and the Wave-100 staged clear.
- Chests, crafting, Universal Dust, profile upgrade tracks (Global Damage, Starting MP and so on) and a rotating shop. The stage materials exist as Items but nothing spends or pays them.
- A rotating Event tab in Roll (it shows "No event right now").
- Trio and quad co-op, extra enemy classes (Swarm, Shield, Regenerator, Elite), kill-responsive scaling.
- Challenge Tier HP, speed and boss cooldown factors (owner has not supplied numbers).

See [FUTURE_UPDATES.md](FUTURE_UPDATES.md).
