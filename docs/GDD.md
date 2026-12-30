# Dice Defenders: design document

The code under `src/` is the source of truth. This file describes what is built; anything not built is marked **Proposed** and listed again in [FUTURE_UPDATES.md](FUTURE_UPDATES.md). The design notes behind the 2026-12 revamp (reskin, pip abilities, evolution) are in [REVAMP_PLAN.md](REVAMP_PLAN.md).

All dice, art, names and UI must be original, not copied from Random Dice or other games. The enemy HP model and the Duel rules follow Random Dice data as the owner supplied it.

## 1. Concept

Players equip a deck of five dice, summon them onto a 5 x 3 board (15 cells), merge them to raise their pips and survive waves. Pips run 1 to 7; 7 is drawn as a gold star. A die's attack rate is its base rate times its pip count, so pips raise the rate and not the damage per hit.

There are four worlds (`Shared/Worlds`, see [WORLD_REPLACEMENT.md](WORLD_REPLACEMENT.md)): 1 Rift Dungeon (was Dice Kingdom), 2 Infinite Rooms (was Frost Peaks), 3 Spiral Town and 4 Cursed School (a time-limited event, open while `FeatureLocks.World4.Locked` is false). Worlds 2-4 are the tougher ones (HP: [WAVE_SCALING.md](WAVE_SCALING.md), more pay, no boss dice). Each world opens once all six stages of the world before it are cleared (admins skip the stages); the event world needs only its flag. Every world has 12 enemy looks over the same four roles (3 Grunt, 3 Runner, 3 Brute, 3 Boss): stats are shared per role, the server picks the look per spawn from the run id, and each boss look has its own ability kit (`Shared/BossKits`). World 4 has its own map (`Maps.World4`) on World 3's routes.

## 2. Modes

| Mode | Players | Rules |
|---|---|---|
| Solo | 1 | One board, one lane. A Stage run (stage 1 to 6 of the picked world, ends at its clear wave), Infinite (endless; opens once all six stages of the world are cleared), a Challenge or a Ranger level (below). |
| Co-op | 2 | Each player has a board, deck, MP, summon budget. Two mirrored lanes join before the exit. Wave progress and lives are shared; every kill pays MP to both players. Players form a party from the Play menu's CO-OP button (`PartyAction`): random matchmaking, a short join code that works across servers, or an invite to a friend in the same server (a slide-in card). The party popup lists every other player in the server (friends first) with an invite button, plus a button for Roblox's own invite menu. Both then ready up (`CoopReady`). Two Roblox friends playing together earn +15% run Gems (`Balance.CoopFriendGemBonus`). **Duo Merge** (`Balance.DuoMerge`): when both players merge within 8 s, every enemy loses 12% of its full health (Brute 6%, Boss 3%, raid boss 0.4%), at most every 10 s. See `Services/PartyService`. |
| Duel (1v1, ranked) | 2 | Each player has their own lane, lives and MP. Both lanes get the same mobs, and each wave ends with a boss per lane. Ends at 0 lives or a surrender; there are no draws. Players are matched by rank (`QueueDuel`), or get a bot after 6 s. See [DICE_RATING.md](DICE_RATING.md). |

Playing Co-op with a Roblox friend pays +15% Gems; the CO-OP buttons, the Co-op window and the results screen say so. Solo and Co-op run in the lobby place. Match speed (`Rules/Speed`) is the lowest vote of the seated players; in Co-op a 2x vote also backs a partner's 3x vote. A Duel runs in a reserved server (a same-server bot Duel in Studio or when teleporting is unavailable). 1v1 is open from account level 1 (`Balance.DuelMinLevel`). Solo and Co-op need five equipped dice (`Deck.IsReady`). Co-op opens after the first finished run; a new player can still join a friend before that ([LEVELS_AND_UNLOCKS.md](LEVELS_AND_UNLOCKS.md)). Each player in a room votes for 1x, 2x or 3x speed and the room runs at the lowest vote (`Rules/Speed`); a 3x vote needs the 3x Speed game pass (29 Robux, `Config/Passes.TripleSpeed`).

**Stages** (`Config/Stages`): 6 per world. World 1 clears at wave 10 on stage 1 and at 15 on the others, every later world at wave 20. A stage opens when the one before it is cleared. Enemy HP is multiplied by 1.15 / 2.4 / 3 / 3.6 / 4.2 / 5 per stage (on top: World 1 x0.5, World 2 x2, World 3 x7.5, the event World 4 x27). Infinite uses x5 (x20 / x50 / x120 in Worlds 2 to 4) and pays x2.2 Gold and Gems and x1.7 XP per wave. A stage pays 0.75 x the normal per-wave rewards for its waves (without the Infinite multiplier); later worlds raise that on repeats (`Balance.WorldPay`). The first clear pays 3 x the World 1 amount, plus 3 Trait Crystals once. Stage runs drop no dice or shards and do not rank on the Wave boards. The stage materials (`DkMat1-5`, `FpMat1-5`, `W3Mat1-5`, `W4Mat1-5`) exist as Items but are not paid.

**Challenges** (`Config/Challenges`, `Rules/Challenges`): Solo runs of a random released map (every second one World 1), as long as its stage 6, with one twist (faster enemies, a swarm, tougher bosses, no merges above 4 pips, or 2 lives). One Half-hourly, three Daily and one Weekly run at a time, the same for every player. They drop the essence stones that evolution spends.

**Ranger** (`Config/Ranger`): three harder replays per map. A map's Ranger opens once its six stages are cleared. They drop the die relics that evolution spends.

**Raids** (`Config/Raids`): boss fights for one or two players, any time, no weekly reset. Open to everyone since 2026-12-25 (`FeatureLocks.Raids`). The first raid is **Shibuya** (map World5): one long fight with the Hex Emperor instead of waves (`Rules/RaidFight`, numbers in `Config/Raids` `Fight`), at most 8 minutes, always at 1x speed. He stands over the boards and marks a row, a column, a square or a cross in red; a die still there when the cut lands loses a pip, so in the raid a die can be dragged to any empty cell. After his last cut he is stunned for 6 s and takes 2x damage. Three phases (66% and 33% of his health): more and faster cuts, then his Cinder Arrow and World 4 enemies that walk the lane, then his Bone Shrine. From the second phase the World 4 bosses visit too, one every 100 s, with their own abilities and 0.8% of his health (`Fight.Guests`). Moves that cut a share of health do a tenth of it to him (`PctMul`). Once per phase a domain clash: 3 merges per player in 12 s stun him for 10 s, too few cost a life. From the second phase the board also burns (`Rules/Burn`): every 12 s a cell catches fire, a die left on it for 14 s loses a pip, and merging on that cell puts the fire out. While his Bone Shrine stands, fires come 2.5 times as fast. Each raid has three stages (`Levels`), easier ones first; the last is the fight described here. Every clear can drop raid dice and pays Raid Tokens, the raid currency, which buys their evolution items in the Raid Shop (numbers in [BALANCING.md](BALANCING.md)), which Sokuno's second evolution costs (120).

**The Culling** (raid 2, map World6): High Roller, Grand Magistrate and Storm Sovereign fight one after the other and share 4.55 billion health (28, 32 and 40%; x1.8 in Co-op). There are no red marks here: each boss sets a task of his own (`Rules/RaidPlay`, numbers in `Config/Raids` `Play`), and winning it stuns him for double damage.
- **High Roller, drums:** two or three board cells show a pip count. Put dice with those pips on them within 14 s. In this raid a die dropped on any other die swaps places with it (`Fight.Swap`).
- **Grand Magistrate, laws:** two or three laws in a row (no merging, no summoning, no tapping, merge twice, summon twice, tap twelve times, fill a row; `RaidRules.Laws`). A broken law takes a pip from your best die, breaking all of them costs a life.
- **Storm Sovereign, circuit:** he walks the lane towards your base. Link the two rods with a chain of neighbouring dice to throw him back; tapping his break bar full does the same. Reaching the base costs a life.
On top runs a score (`Rules/RaidScore`): kills, merges, won tasks, broken objects and boss damage give points. A round lasts 42 s and needs 75 points, 12 more each round (x1.8 in Co-op). Missing it costs one of 3 lives; reaching it offers three rule cards for 12 s, out of nine (`Shared/RaidRules`), that last the whole raid.

**Market** (`Config/Market`, lobby): the pink stall sells potions, trait crystals, essences, shards and gems for Gold, the Hex Emperor beside the raid portal (the Raid Shop) sells the evolution items of raid dice (25 / 45 / 90 by rarity) and the raid materials Hex Ember and Colony Seal (five for 10; the dice themselves only drop in the raids) without a limit, ten trait crystals a day (30 tokens) and nine offers that change every day (`Pool`: gems, Gold, potions, essences, shards) for Raid Tokens. Every other offer has a limit per UTC day, and each shop has one Deal of the Day at 25% off (`Market.Deal`).

**Tense moments** (`Controllers/TenseMoments`, rules in `TenseLogic`): when an enemy passes 72% of the road the edges pulse red and one line says what helps now (use an ultimate, merge two dice, summon); surviving it shows CLOSE CALL. A lost Solo run offers BRING A FRIEND, which opens the Co-op window.

**First run:** there is no forced tutorial. `Controllers/FirstRunHints` shows pointing hints (SUMMON, merge, hearts, 2x speed, ability) in the first match; the ability is Tonkuma's slam, a cast the starter deck has from pip 1. The first clear of World 1 Stage 1 pays a random Epic die (`Stages.FirstWin`), shown with the roll cutscene. After a run, CONTINUE leads a Chapter I player to a waiting Guidebook reward (`QuestLogic.guideReward`). A player without a finished run is sent straight to Play on join; the Daily menu and the Guidebook tour wait until after that run. Claiming a step leaves the book open and the player picks. The notification opt-in is asked only after a finished run. The Guidebook (`Controllers/Guide`) is ten `Guide` quests (Start a Game, Merge Two Dice, Daily Reward, Roll, Equip 5 Dice, Use a Shard, Upgrade a Die, Reroll a Trait, Claim a Quest, Redeem RELEASE) plus a completion reward (5,000 Gold, 1,000 Gems, 10 Trait Crystals, a random Legendary). New profiles start with the starter deck.

## 3. A match

- **Start:** 100 MP, 3 lives. The first wave starts 4 s after Start and each later wave 4 s after the previous one is cleared (`Balance`).
- **Summon:** costs 10 + 10 x (summons so far) MP, so 10, 20, 30, 40 ... A pip-1 die of a random deck type lands in a random empty cell.
- **Merge:** two dice of the same type and the same pip (1 to 6) become one die of pip + 1 at the target cell. The new type is re-rolled from the deck. Two 7-pip dice do not merge.
- **Attacks:** automatic. The first shot goes to the living enemy furthest along the path, anywhere on it (no range limit). In a Duel a die only sees its own lane; in Co-op both lanes share the stretch past the junction. Every shot has a 3% crit chance (`Balance.Crit`), a crit hits for x2 plus the crit damage earned from die levels.
- **Kill MP:** by wave band 10 (waves 1-5), 20 (6-10), 30 (11-15), 40 (16-20), 50 (21+). A Brute pays x5 and a Boss x10 (`Balance.KillMp`). There is no wave stipend. Duel kills pay differently (DICE_RATING.md).
- **Die stats popup:** MP only buys Summons (the in-match Power Up was removed). Tapping a deck tile at the bottom opens a small scrolling card with that die's live stats and modifiers (`docs/DICE_STATS_POPUP.md`).
- **Tap to hit:** players tap or click a boss, or a thing a boss left behind (portal, lock, pillar, seal). The character dashes over and punches it (`TapController`, remote `Tap`, `Match.Tap`); holding repeats. A tap on a boss takes 0.02% of its health (0.004% in a raid) and fills a break bar: 30 taps the first time, half as many again each time after, doubled in Co-op. A full bar stuns the boss for 2.5 s and dice deal x1.5 (x2 on the raid boss). Taps never land the killing blow. Numbers: `Balance.Tap`. Weapons were removed; a player who owned an Icicle gets 2,500 Gems once (`ProfileSchema` migration 23).
- **SKIP WAVE?** (`Match.CanSend` / `TrySend`, 2026-12-30): while a wave is on the road a player may start the next one. The mobs still to come take turns with the new ones, twice as close, and each player gets `Balance.SendWaveMp` 20 MP. Every wave still counts and pays once its own mobs are gone. Not in a Duel or a boss fight (raids, Odyssey), never into or during a boss wave, never two waves ahead, never past a stage's last wave; in Co-op both players have to say yes. The HUD asks with one small YES / NO row under the wave track once per wave (`HudLogic.sendAsk`); NO hides it until the next wave. A player's first run never asks. Bots with starter dice: sending two waves of Stage 1 is safe for a quick player, sending every wave loses it (14 of 20); Stage 2 with the free Epic takes 108 s instead of 187 s and is won 16 of 20 times. In Infinite no wave can be sent after 35, where bosses come every other wave.
- **Lives:** Grunt and Runner breaches cost 1, Brute and Boss cost 2. At 0 the run ends.
- **Enemy HP and waves:** see [WAVE_SCALING.md](WAVE_SCALING.md).

## 4. Dice, levels, traits and rarities

Rarities, in order: Common, Rare, Epic, Legendary, Mythic, Exclusive, Secret. The roster is 92 dice: 22 Common, 18 Rare, 14 Epic, 15 Legendary, 11 Mythic, 1 Exclusive (Tiamat, from the Odyssey Pass) and 11 Secret; see [DICE_CATALOG.md](DICE_CATALOG.md). Agrys (S04) comes only from the Crimson Knight boss and True Mohido (S07) only from the Seam Shifter boss, both in Infinite, never from rolls. Merging a die into True Mohido sews it on: True Mohido keeps its type and carries the abilities of up to 2 / 3 / 4 sewn dice (by evolution). Two True Mohidos roll a die like any other merge (a deck die of their rarity or higher) and sew only when the roll is True Mohido again; at pip 7 they always sew. Starter deck: C01 to C05 (Jouha, E-Rank Jino, Tonkuma, Kesako, Tai-Gyo). At pips 3, 5 and 7 a die unlocks a stronger tier of its moveset; the tap ability opens at pip 1, 3, 5 or 7, depending on the die ([MOVESET_AUTHORING.md](MOVESET_AUTHORING.md)).

Die levels cost spare copies and Gold (`Config/Progression.DieLevel`). A die tops out at class 15, so the top level is Common 15, Rare 13, Epic 11, Legendary 9, Mythic 7, Secret 5. Hit damage grows evenly to x6 at a die's top level. Each level step also adds crit damage percent to the whole account (every die's crit uses it, Astral's Singularity too). In Duels the crit bonus is 0 for both seats. Spare copies come from rolls, rewards and shards (one shard of the die's rarity becomes one copy, via the Bag).

**Evolution** (`Rules/Evolution`, [EVO_MATERIALS.md](EVO_MATERIALS.md)): a Legendary die evolves once, a Mythic or Secret die twice, at any die level. Each stage costs Gold, essence stones (Challenges) and that die's relic (Ranger), and adds a permanent move or bonus.

**Shiny** (2026-12-30): a die that is rolled or dropped has a 1% chance to be Shiny (`Config/Roll.ShinyBp`), once per die id. It is a look only (a frame round the die, `Dice/ShinySprites`), saved in `profile.Dice[id].Shiny` and switched on or off in the Dice menu (`BagAction("Shiny")`). All dice share one frame mesh.

**Cards and trading** (2026-12-30, admins only while `FeatureLocks.Trading` is locked): while trading is open for a player, a Shiny roll or drop gives the normal die plus a **Shiny card** in the Items (every rarity), and an Exclusive die comes as its card instead of the die. USE turns a card into the die and its look for good; KEEP it to trade. Only cards of Mythic, Exclusive and Secret dice can change hands (`Shared/TradeRules`), never a player's own dice, levels or traits. Both players are level 10 or more and on the same server: up to 4 cards each, both press READY, 5 seconds count down, any change starts over (`Rules/Trade`, `Services/TradeService`). `Infrastructure/TradeDeal` writes both profiles so that a crash cannot copy or lose a card. Players whose Roblox policy forbids trading paid items cannot trade. To open it: set `Trading.Locked = false`, publish, and let every old server close first (an older server drops card items it does not know).

Mastery: after a run every owned die in the match deck gains Mastery XP equal to the waves completed (curve in `Progression.Mastery`, max level 20; levels 5 / 10 / 15 / 20 pay a reward once per die).

Traits (`Shared/TraitDefs`, `Rules/Traits`): every owned die carries one trait, a permanent buff on that die type in matches. The Trait NPC rerolls it for 1 Trait Crystal (`FeatureLocks.TraitReroll` is open). Rarity odds per reroll: Common 48.2%, Rare 30%, Epic 15%, Legendary 4%, Mythic 2.5%, Secret 0.3%. Traits are effects such as +damage, +attack speed, +kill MP, boss damage, Overload, Echo, Deathmark.

## 5. Economy

| Resource | Source | Use |
|---|---|---|
| Gold | Run reward (Gems x 1.5 per wave), daily login, quests, Duel win streaks, DR road, codes, Shop | Die level-ups, evolution |
| Gems | Run reward (Random Dice card schedule x10, see BALANCING.md), Challenges, quests, achievements, daily login, codes, Duel | Rolls, Shop |
| Trait Crystals | Stage first clears, Challenges, Ranger first clears, waves in Worlds 2 to 4, login calendar, quests, codes, leaderboards, Shop | Trait rerolls |
| Shards (Common to Secret) | Wave drops, quests, login, Shop | One shard = one spare copy of a die of that rarity |
| Essence stones, die relics | Challenges, Ranger levels | Evolution |
| Gold Pouch | Items | Use for 200 Gold |
| XP / account level | 10 per wave | Levels 1 to 50 (`Progression.Account`); levels and other progress open content ([LEVELS_AND_UNLOCKS.md](LEVELS_AND_UNLOCKS.md)) |
| MP | Kills | Match only, never saved |

Claimed through the lobby: the Guidebook (two chapters) and dice quests, six rotating daily and six rotating weekly quests with a chest each, Endless quests that repeat after every claim ([QUESTS_V2.md](QUESTS_V2.md)), the 7-day login week (`Config/Daily`; it starts again after Day 7, the next day opens 20 hours after a claim, a missed day only waits, Days 2 to 4 pay a Legendary die, Day 7 a Mythic die and 50 Trait Crystals), the AFK chamber (`Shared/AwayRewards`, numbers in BALANCING.md), achievements (A1-A5), mastery rewards, the 1v1 DR road (a step every 100 DR) and redeem codes. The old wave milestones are retired. A reward the player saw before claiming it (runs, Daily, quests, shop) only scatters and flies into its counter; a random die plays its roll; the one-by-one reveal (`Controllers/PurchaseFlow` and `RewardReveal`, skippable) is for codes and admin gifts. The Codes menu lists every running public code as a ticket with a CLAIM button (`Public` in `Config/Codes`); a code without `Public` stays secret and has to be typed. Rewards are `Rules/Rewards` bundles; every write is all-or-nothing and runs once per run id. Leaderboards: a Wave board per world and a DR board (`Services/LeaderboardService`); the closed Wave season (`Leaderboard.Season` = 2) pays placement rewards at the Leaderboard NPC. The Rewards NPC pays group members the one-time `COMMUNITY_REWARD`. Admins can send a timed global gift (`Services/GiftService`).

Roll (Standard pool): 100 Gems per roll, 1000 for ten; Mythic pity at 1500 rolls, Secret pity at 15,000; a featured banner of two Legendary and one Mythic die rotates every 30 minutes; the featured dice take half of their rarity's chance, and the ODDS button shows the exact chance of every die. Shop sections: Bundles, Trait Crystals, Lapis (while the event is open), Gems, Gold, Shards and Boosts, all Robux offers with developer product ids, plus two offers sold from the match results (DR Restore, Double Rewards). Passes: VIP (299 Robux, every roll 10% cheaper, +10% run Gems), Auto Roll (99 Robux), Display All (89 Robux, five lobby follower dice instead of three) and 3x Speed (99 Robux). Roblox Premium members earn +10% run Gems. Numbers are in BALANCING.md.

## 6. Enemies and bosses

| Kind | Speed (studs/s) | HP | Breach |
|---|---:|---|---:|
| Grunt | 6 | Base HP | 1 |
| Runner | 9 | Base HP x 0.5 | 1 |
| Brute (mini-boss) | 5.33 | Base HP x (5 + 1.5 per earlier Brute) | 2 |
| Boss | 3 | Base HP x (10 + 1.5 per earlier Boss) | 2 |

Boss variants are rolled per run from the world's pool, never the same one twice in a row. Each boss look runs its own ability kit in phases (`Shared/BossKits`, abilities in `Shared/BossAbilityLib`; design in [BOSS_ABILITIES_V2.md](BOSS_ABILITIES_V2.md)):

| World | Bosses |
|---|---|
| 1 Rift Dungeon | King Ant, Mage Orc, Crimson Knight |
| 2 Infinite Rooms | Scythe Demon, Fist Demon, Rainbow Demon |
| 3 Spiral Town | Highway Hag, Crimson Acrobat, Void Seer |
| 4 Cursed School | Abyssal Tide, Briar Sentinel, Seam Shifter (raid boss: Hex Emperor) |

In code the variants still use their old ids (`GoblinKing`, `CursedKing`, `CourtJester`, `AvalancheKing`, `BlizzardShaman`, `IceDragon`); `Shared/Worlds` maps each id to its look.

The boss stands still while it casts. Taps break the objects some abilities put down (portals, locks, pillars). A killed Crimson Knight (World 1 Infinite) can drop Agrys and a killed Seam Shifter (World 4 Infinite) True Mohido: 0.025% at wave 1, +0.025% a wave, capped at 1% (`Balance.BossDieDrop`).

## 7. Lobby and menus

**Match view:** `CameraFit` zooms each map's view to the screen, so your board and route stay clear of the HUD; board cells are at most 12.2% of the screen height. PC views are as drawn in `Layout`. Dice merge by dragging only. Movement is off while a finger holds a die (`MoveControls`).

Sprite HUD: on the left Shop, Dice, Play, Items, Quests, Areas and Guide, with Daily Rewards and its countdown below them, on the right Pass, Codes, Index and Profile; keys only for Shop, Dice and Items. Areas takes the player to a place in the lobby (Roll, Raids, Odyssey and so on), Index shows every die, enemy and boss with its abilities and where it comes from. Quests (Daily, Weekly, Endless and Dice tabs, and Event during one; the Guidebook is its own menu), Settings (with a Performance Mode for slow phones: lowest effects, no shadows, and maps in flat colours without textures), plus Gold, Gems, Trait Crystals, level and XP, and a five-slot deck bar. Bag has Dice, Materials, Items (including Weapons) and Cosmetics tabs (use, shard, equip, five saved teams, die upgrade). Lobby NPCs: Trait Reroll, Leaderboards, Rewards (group reward and season payout) and an update-log pedestal. Settings are a registry in `src/shared/SettingsDefs.luau`, saved in the profile: Audio, Gameplay, Graphics and Social tabs, every one of them live. Icons still to draw: [ICONS_TODO.md](ICONS_TODO.md). `Controllers/Preload` loads every `*Sprites` asset behind a loading message before the lobby opens. Experience badges (`Config/Badges`, `Services/BadgeService`): First Run, Wave 10/30/50/75/100/150/200, one per rolled rarity from Rare, and Boss Die; only FirstRun and Wave 10/30/50/75 have badge ids yet, the rest award nothing until an id is set. An admin panel (`Controllers/AdminPanel`, `Rules/Admin`, one allowed user id) can grant items, force rolls, spawn bosses, show a player the first-run steps again on their next run, send banners and global gifts.

Titles ([TITLES.md](TITLES.md)) are earned from stats and shown on the overhead name tag ([PLAYER_NAMETAGS.md](PLAYER_NAMETAGS.md)). Clicking another player opens their public profile card (`Rules/PublicProfile`). Rolling a Secret die posts a line in chat on every server (`Services/AnnounceService`). Players from before the revamp get a one-time refund of Gems, Gold and Trait Crystals, and their old dice are reset to the starter set at the same moment ([REVAMP_REFUND.md](REVAMP_REFUND.md)). Die masteries past the top level are built but switched off (`Balance.Masteries`).

## 8. Server structure and remotes

Boot goes through `src/shared/Core/Loader`. Pure rules in `src/server/Rules/` are spec-tested headless; `Services/` hold the Roblox glue (`MatchService`, `QueueService`, `PartyService`, `ProfileService`, `ShopService`, `RedeemService`, `LeaderboardService`, `BadgeService`, `GiftService`, `AnnounceService`, `WeaponService`, `TraitNpcService`, `PlayerPolicy`, `VipService`, `RefundService`, `AdminService`); `Infrastructure/` has the profile store, teleport and MemoryStore gateways with in-memory fakes, analytics, and the rate-limited guarded remotes. Profile schema is version 23 (`Rules/ProfileSchema`, with migrations). Balance numbers live in `src/server/Config/` and never reach the client.

Remotes are listed with their arguments in `src/shared/Net/Remotes.luau`. Client to server calls carry a sequence number and return `(ok, code)`; the server checks argument types, ownership, prices and rate limits for each one (`Infrastructure/RemoteGuard`, `Balance.Remotes`). The client only ever sends a choice, never a result.

Decided on the server only: deck ownership, cell state, merge type and pip, targets and damage, MP and prices, receipts (granted exactly once per PurchaseId), rewards (once per run id), rate limits per remote with a kick threshold, and paid random items are blocked where Roblox policy restricts them (`PlayerPolicy`, fail closed).

## 9. Proposed, not built

- An opened World 4 with its own map, and any world after it.
- Chests, crafting, Universal Dust, profile upgrade tracks (Global Damage, Starting MP and so on) and a rotating shop. The stage materials exist as Items but nothing pays them.
- A rotating Event tab in Roll (it shows "No event right now").
- Trio and quad co-op, extra enemy classes (Swarm, Shield, Regenerator, Elite), kill-responsive scaling.
- Challenge Tier HP, speed and boss cooldown factors (owner has not supplied numbers).

See [FUTURE_UPDATES.md](FUTURE_UPDATES.md).
