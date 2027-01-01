# 1v1 Duel and Dice Rating (DR)

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

How the ranked 1v1 mode works as built. Numbers are in `src/server/Config/Balance.luau` (`Duel`, `DuelReward`), `Config/Rating.luau`, `Config/Matchmaking.luau` and `Config/Bots.luau`; all are tuned values unless marked as the owner's Random Dice spec. This file replaces the old DUEL_SCALING.md, which is only in git history.

Source for the Random Dice shape: NamuWiki "Random Dice: PvP Defense". It publishes the boss rule, the round timer, the death and berserk phases and the win-streak shape. It does not publish base trophies, class thresholds, the class-gap formula, season reset or matchmaking; those values here are our own.

## 1. Match rules (`Rules/Match.luau`, mode "Duel")

- Two seats, each with its own lane, lives (3), MP, board and deck. Both lanes get the same waves. A die only targets its own lane. The opponent's board stays visible.
- Mobs: a wave list of 20 mobs (`CoopWaves.NormalFastCountMul` x 10) from the Co-op HP model ([WAVE_SCALING.md](WAVE_SCALING.md), `CoopWaves.Next(..., plain = true)`), no boss or mini-boss in the list, spawned at half the base interval. The list repeats until the round timer ends, each pass continuing the HP ramp (`Match.spawn`, `state.pass`). Runners (half HP, speed 9) grow with the wave, `min(5, wave // 3)` over the 10 slots.
- Boss: only when the round timer runs out (`Match.Step`) each lane's remaining mobs are absorbed into one boss per lane (`Match.spawnDuelBosses`); there is no early boss when a lane is clear, and a wave counts as cleared only after its boss spawned and everything is dead. Boss HP = `BossPerRound` (20000; `Balance` comments say 40000 since the rebalance, which is stale) x wave x 1.12^(wave - 4) x early multiplier x `power^0.75` + 0.5 x the lane's absorbed mob HP. Both lanes face the same boss variant, rolled with `Bosses.Roll`, with its `BossAbilities`. It counts as a Boss (2 lives).
- Deck power scaling: both lanes' HP (mobs and boss) is multiplied by a shared factor from the two decks' mean power (base x shots x rate per pip, `Formulas.DuelPower`, x1 at the starter Commons and below, capped at 200). Boss HP gets `power^0.75`; regular mobs get `2.5 x power^1.0` (`Balance.Duel` PowerRef 150, PowerExp, MobExp, MobHpMul, PowerCap). The boss's early-wave multiplier (`BossEarlyMul`) covers waves 1 to 8; the 1.12 growth starts after wave 4. Older bot-mirror measurements (wave counts per rarity) were taken against previous dice stats and are not repeated here. The stronger deck still wins an uneven match because the factor is the average of both.
- Round timer: 90 s, 10 s shorter each wave, floor 40 s.
- Death wave (from wave 7): mob HP x1.08 per wave from then on (exponential) and +3% speed per wave. This is the game's own tuning, not the spec's.
- Berserk (from wave 11): the boss moves x1.25; the kill SP cap of 110 is reached at wave 11.
- SP (MP) per kill: `min(110, 10 x wave)`; a boss pays 2 x that (up to 220). Summon cost is the same as Solo (10, 20, 30 ...).
- Normalised combat: `Match.NewDuel` gives both seats no die levels, no traits and no crit bonus, so every die plays at level 1 of its rarity. Deck, dice and pips are real.
- Ending: a seat at 0 lives loses. If both hit 0 in the same step the seat with more kills wins, then a seeded coin flip decides. There is no wave cap and no draw. `Surrender` or leaving the server is a forfeit.
- Result: `state.result = "Duel"` with `state.duel = { Winner, Why = "Lives" | "Tiebreak" | "Forfeit" | "Surrender", Lives, Kills }`.
- Staying put: a Duel in a public server ends in that server, and the guest stays there too. A reserved server (fallback only) becomes an ordinary lobby for the same players (no teleport back); the result window shows from the ended match. A Duel that never began (opponent missing) still sends everyone to the lobby.

Not built from the Random Dice PvP spec (**Proposed**): Random Missions on even waves from 4, sending mobs to the opponent (a pressure meter; the Marauder M05 merge does send Grunts, see DICE_CATALOG), boss skill cooldown reduction in the death wave, the berserk boss-ability set, and the researched mob HP table (the spec's mob HP is not published). The random boss variant with its abilities is built (see the Boss bullet).

Duration figures from earlier simulations are outdated by the dice rebalance and are not restated here.

## 2. Dice Rating (`Rules/Rating.luau`)

| Rank | DR range | Tiers (1000 DR each) |
|---|---|---|
| Bronze | 0-2999 | I 0, II 1000, III 2000 |
| Silver | 3000-5999 | I 3000, II 4000, III 5000 |
| Gold | 6000+ | I 6000, II 7000, III 8000+ (DR keeps counting; no rank 4) |

DR starts at 0 and never goes below 0. There is no rank-down protection.

Per finished Duel, with `gap = opponent rank index - my rank index`:
- Win: a random whole number from 25 to 30 (`WinMin`, `WinMax`, seeded by the run id, so the same run always rolls the same), whatever the opponent, plus a streak bonus. The gap does not change a win.
- Loss: -20 + 3 x gap, clamped to -35..-5.
- Streak: after a win the streak is `n`; the bonus is `1 x (n - 1)` DR (`StreakStep`, `TopRankStreakStep` are both 1), at most 10 (`StreakBonusCap`). Any loss, including a forfeit or disconnect, resets it to 0.
- Gold on a win: 100 x min(n, 10) (`WinGold`, `StreakCap`), plus the rolled Duel reward Gold below.
- DR Restore: `Rating.Restore` gives back the DR the last Duel loss cost (`record.LostDR`), once, while that loss is still the latest settled match; a newer match, a win or an early-forfeit win voids it. It is sold as the 25 Robux `DrRestore` product (`Config/Shop`); if nothing is left to restore at receipt time the buyer gets 200 Gems instead.
- Early forfeit: if a player forfeits before 3 cleared waves (`MinWavesForRewards`) they take a normal loss; the opponent gets no DR, streak, wins or Gold (result is a Win with delta 0, Why "EarlyForfeit"; `Rules/DuelSettle`).
- An aborted or errored match changes nothing. Rewards and DR apply once per match (`Rating.LastDuelRunId`).
- Duel reward (`Balance.DuelReward`, `Formulas.DuelReward`): each player rolls once, seeded by the run, in a range: winner XP 25-45, Gems 100-250, Gold 300-600; loser XP 8-18, Gems 20-50, Gold 50-150. A bot match halves XP and Gems (`BotFactor`). The rolled Gold is added to the streak Gold and the sum is multiplied by 0.5 in bot matches (`Matchmaking.BotGoldFactor`), then floored. An early forfeit pays none of the three.

Trophy road (`Config/RankRewards.luau`): 150 steps, one every 100 DR from 100 to 15000 (step `n`), claimed with `ClaimQuest("DR100")` and so on; flags live in `profile.Milestones`. Every step pays Gems 700 + 50n, Gold 900 + 100n and account XP 20 + 4n, plus shards of the band's rarity (Rare up to 200 DR, Epic up to 2000 DR, Legendary after; 3 / 2 / 1 of them, tripled every 500 DR) and a random die of that rarity (two on step 1, one more every 500 DR). Every 1000 DR the random die is instead a Legendary, and every 2000 DR a Mythic (never a boss die). Every 3000 DR Gems and Gold are tripled and one more Legendary is added; every 5000 DR adds a Mythic shard. It all feeds Co-op (rolls, upgrades, deck dice). The 1v1 page shows it as a vertical timeline in the middle panel, future at the top, opening on the player's own step. A claimed step is re-armed when a Duel loss drops DR below it (`Rating.Apply` clears its flag), so it pays again on the climb back. Amounts are tuned values, not from Random Dice (its per-class rewards are not published in a source found).

Profile data: `profile.Rating = { DR, Streak, BestStreak, Wins, Losses, Draws (legacy, never incremented), LastDuelRunId, LostDR, LostDRRunId, Recent }`.

## 3. Matchmaking (`Rules/Matchmaker`, `DuelQueue`, `DuelRoom`, `Services/QueueService`)

- "Find match" calls `QueueDuel(seq, on)`. A player may face an opponent at most 1 rank away. The same two humans are not paired again within 600 s (`Recent`, last 10); admins ignore this.
- Cross-server: waiting tickets sit in a MemoryStore sorted map (60 s lifetime); since 2026-12-31 a pair meets in a **public server**: the one who waited longer stays, the other joins that server (`Entry.Home`, `Ticket.JobId`, `DuelQueue:_meetAtHome`), and the Duel starts there (`QueueService.Paired`). A guest who has not arrived after 40 s (`GuestSeconds`) is replaced by a bot, and a bot Duel never moves anyone. Only when neither player is in a public server with room does the server that finds the pair reserve a private one and teleport both. That Duel server waits up to 45 s for the second player, then aborts with no DR change. With both in, the Duel starts only once both are past their loading screen (`LoadingService.IsReady`; a client that never reports counts as in after 45 s).
- Bots: with no human after 6 s the player gets a bot in the same server; a player's very first Duel gets a bot at once and is never paired with a human (the level-3 first-1v1 guide leads into it). Bot decks (`Config/Bots`, drawn without repeats from the dice of each rarity in `Dice.Types`): Bronze bots use 3 Epics, 1-2 Rares and a Common if a slot is left; Silver 3-4 Legendaries and the rest Epics; Gold 2-3 Mythics and the rest Legendaries (the Mythic pool includes the boss dice M03-M05). A bot's DR is random inside its rank (Bronze 0-2999, Silver 3000-5999, Gold 6000-7000); the first-Duel bot is the rank's lowest DR with five random Commons. Bot skill (reaction delay, merge eagerness, Power Up use, mistakes) scales by rank (`Config/Bots`). The UI shows a BOT tag; DR applies normally.
- Teleport and MemoryStore sit behind gateways with in-memory fakes, so the matchmaker is tested headless. Studio cannot test teleports.
- Remotes: `QueueDuel(seq, on)`, `Surrender(seq)`, `LeaveDuel(seq)`. Snapshot fields: `CanQueue`, `QueueState` (nil, "Searching", "Matched"), `QueueSince`, `QueueBotAfter`, `CanSurrender`, `InDuelServer`, `DuelWaiting`, `Opponent = { Name, DR, Rank, IsBot }`, and `DuelResult` at the end.

## 4. Arena

The Duel map has two boards, seat 1 north and seat 2 south, each with a U-shaped route. Route length is mapped to the 124-stud balance length like Solo and Co-op (`Layout.PathLength`). Each seat's camera puts its own board at the bottom of the screen. Geometry authority is the model in Studio.
