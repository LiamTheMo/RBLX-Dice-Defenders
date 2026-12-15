# Dice Defenders

Dice Defenders is a Roblox dice-merging lane defense written in Luau. Enemies walk a lane toward your exit. You summon dice onto a 5 x 3 board, merge them to raise their pips (attack rate), and survive waves before your three lives run out.

## Game modes

- **Solo:** one player, one lane. Pick a world (Rift Dungeon; each next world opens once all 6 stages of the one before are cleared; Cursed City is an event world, off by default; see docs/WORLD_REPLACEMENT.md) and either a Stage (6 per world, cleared at a fixed wave) or Infinite, which opens once every stage of the world is cleared (`Config/Stages`).
- **Co-op:** two players share wave progress and lives. Each has their own board, deck, MP and Power Up tiers. Two mirrored lanes join before the exit. Players team up by random search, a join code or a friend invite.
- **Duel (1v1, ranked):** each player has their own lane and lives. Each wave ends with a boss per lane, and the match ends at 0 lives or a surrender. Players are matched by rank, or get a bot after 6 s, and earn Dice Rating (DR). Open from account level 1.

## How a match works

1. Your deck is five dice from your collection. Starter dice are Mana Shard, Rift Dagger, Gate Maul, Twin Fang and Hunter Bow (C01 to C05).
2. You start with 100 MP, enough for four summons. Each summon costs 10 more than the last: 10, 20, 30, 40 ...
3. A summon puts a pip-1 die of a random deck type in a random empty cell. A die's attack rate is its base rate times its pips, so a 7-pip die fires seven times as often as a 1-pip die.
4. Merge two dice of the same type and pip to make one die with pip + 1. The new type is re-rolled from your deck. Pips cap at 7.
5. Kills pay MP. Spend it on summons, or on Power Up tiers (tier 1 to 5) that raise a die type's damage for the rest of the match.
6. Grunts and Runners that reach the exit cost 1 life, Brutes and Bosses cost 2.
7. Infinite waves are endless. A boss comes every 5th wave up to 35 and then on odd waves, with Brute mini-bosses in between. HP follows the Random Dice model ([WAVE_SCALING.md](docs/WAVE_SCALING.md)). Stage runs end at their clear wave (10, 15, 20, 25, 25, 25).
8. Players can swing a held weapon (Wooden Bat by default) at enemies, and vote for 2x match speed (it runs only when every human in the room votes for it).

## Progression and economy

- **Gold, Gems and Trait Crystals:** earned from waves and stage clears, quests, the login calendar, milestones, codes, leaderboard seasons and the Shop. Gold pays for die levels; Gems pay for rolls; Trait Crystals pay for trait rerolls at the Trait NPC.
- **Dice:** rolled for Gems (Mythic pity at 1500 rolls) and found as rewards or shards. Rarities are Common, Rare, Epic, Legendary, Mythic and Secret. A die levels up with spare copies and Gold; its top level depends on rarity (Common 15 down to Secret 5).
- **Traits:** each owned die carries one trait (a permanent buff), rerolled for Trait Crystals.
- **MP:** match-only currency, never saved.
- **Also:** Bag (dice, materials, items, cosmetics, weapons, five saved teams), Guidebook and story quests, Achievements, Mastery, redeem codes, Wave and DR leaderboards, experience badges and admin gifts.

## Project layout

- `src/server/` (maps to `ServerScriptService.Server`): `Config/` holds the balance numbers, `Rules/` the pure game logic, `Services/` the Roblox services that connect them, `Infrastructure/` the data store, MemoryStore and teleport gateways and the guarded remotes.
- `src/shared/` (`ReplicatedStorage.Shared`): code used by client and server: `Bosses`, `Display`, `Layout`, `SettingsDefs`, `TraitDefs`, `Weapons`, `FeatureLocks`, `Core/` (loader, signal) and `Net/Remotes`.
- `src/client/` (`StarterPlayerScripts.Client`): `Controllers/` for the HUD, lobby menus, board and enemy views, effects and dice visuals, plus the client entry point.
- `tests/luau/`: headless specs for the game logic. Run `python tests/luau/run.py`; it needs the `luau` CLI on your PATH.
- `docs/`: design documents (below).
- `default.project.json`: the Rojo project that maps `src` into Roblox Studio.
- `tools/`: helper scripts (simulation scripts in `tools/sim`, cutscene SFX, VFX lab, snapshot loop). `snapshots/` and `cinematic/` hold dice reference snapshots and videos.
- `Assets/`: art, models, audio and references. It is gitignored and exists only on the owner's machine, so a fresh clone does not have it.
- `build/`: local place files and check logs, also gitignored.
- `reports/` and `research_notes/` are local working folders (git-excluded), not part of the game.
- `HANDOFF.md`: the current work-in-progress handoff note.
- `aftman.toml` and `selene.toml`: tool pins and lint config.

## Documentation

- [GDD.md](docs/GDD.md): what the game is and how it works today, with a short list of proposals.
- [WAVE_SCALING.md](docs/WAVE_SCALING.md): enemy HP, wave schedule and Challenge Tiers.
- [DICE_RATING.md](docs/DICE_RATING.md): the Duel mode, DR, matchmaking and bots.
- [DICE_CATALOG.md](docs/DICE_CATALOG.md): dice roster, stats and perks.
- [BALANCING.md](docs/BALANCING.md): MP, rewards, levels, roll odds and prices.
- [FUTURE_UPDATES.md](docs/FUTURE_UPDATES.md): proposed content only.
- [REVAMP_PLAN.md](docs/REVAMP_PLAN.md): the planned full revamp (not implemented).
- [ART_PIPELINE.md](docs/ART_PIPELINE.md): art and model requirements for new dice and UI.
- [BOSS_VFX.md](docs/BOSS_VFX.md), [DICE_REBALANCE_PROPOSAL.md](docs/DICE_REBALANCE_PROPOSAL.md), [ANALYTICS_PLAN.md](docs/ANALYTICS_PLAN.md), [NEW_DICE_ART_PROMPT.md](docs/NEW_DICE_ART_PROMPT.md), [NEW_DICE_L03_M05.md](docs/NEW_DICE_L03_M05.md): boss effects, the rebalance proposal, analytics events and new-dice notes.
