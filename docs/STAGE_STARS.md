# Stage stars and the first week

Built 2026-12-26 after a study of five new players (each a different kind: phone kid, roll fan, tower defense player, friend who was invited, player who comes back the next day). Everything below exists to answer one question for them: what do I do next?

## Stars

Every Story stage has three stars, each earned on its own and in any run:

1. **Clear the stage**: 25 Gems.
2. **Keep all 3 hearts**: 25 Gems.
3. **The stage's own challenge**: 100 Gems.

| | World 1 | World 2 | World 3 | World 4 |
|---|---|---|---|---|
| Stage 1 | 15 summons at most | 10 summons at most | 5 merges at most | 10 summons at most |
| Stage 2 | 10 merges at most | 10 merges at most | 15 summons at most | never hit a boss yourself |
| Stage 3 | make a 5-pip die | no die above Epic | no die above Legendary | 10 merges at most |
| Stage 4 | no die above Rare | make a 5-pip die | never hit a boss yourself | make a 5-pip die |
| Stage 5 | 15 merges at most | never hit a boss yourself | make a 6-pip die | no die above Legendary |
| Stage 6 | 20 summons at most | 15 summons at most | 10 merges at most | 20 summons at most |

- Each star pays once. A world's last star (18 of 18) pays one random Legendary die once. The whole game: 72 stars, 3,600 Gems, 4 Legendary dice. *tune*
- In Co-op the hearts are shared; the challenge counts each player's own summons, merges, hits and deck.
- Double Rewards does not double them. Raids, Ranger and Challenges give none.
- A stage cleared before stars existed starts with star 1.
- Bots (2026-12-30, after the stages got shorter; 12 runs per stage, a deck one world ahead): every challenge is won in 91% to 100% of the runs, but the pips take some luck in 15 or 20 waves: 33% (W1S3), 58% (the 6-pip one, W3S5), 83% (W2S4), 100% (W4S4). W4S5 needs Legendaries near their top level. A plain 20-wave clear takes 41 summons and 32 merges, a 15-wave one 32 and 23. The deck a player arrives with mostly fails the summon limits: they are a reason to come back.

Numbers: `Config/Stages.Stars` and `Stages.Goals`. Rules: `Rules/Stars`. Saved as a bit mask (1 clear + 2 hearts + 4 challenge) in `profile.StageStars["W1S1"]`. Shown on the stage buttons and the STARS card of the Play menu, under the wave track during a run (`HudLogic.starGoal`; not in a player's first stage, not once it is won), and on the results screen.

## After a run (`Controllers/Coach`, `Results/ResultsLogic`)

A lost Solo Story stage gets one piece of advice with its button, the first that fits:

| Situation | Button |
|---|---|
| A die in the bag has a higher rarity than one in the deck (dice with a trait or an evolution never leave) | EQUIP + RETRY |
| Fewer merges than waves | TRY AGAIN |
| A deck die can level up | LEVEL UP |
| Enough Gems for a roll | ROLL DICE |
| None of them | BRING A FRIEND |

A won stage leads to the next one (NEXT STAGE, the big green button; LOBBY is the small grey one), a world's last stage to the next world (NEXT WORLD) when it is open. A Daily that waits can be claimed right there (CLAIM DAILY), unless it draws a die, which needs the lobby for its cutscene.

## In the lobby

A die the player just got replaces a plain Common in the deck on its own (no trait, not evolved, level 5 at most), with a message.

## In the first matches (`OnboardingSteps.Nudge`)

In the first 5 runs a pair that waits 6 seconds gets the moving finger, without a card or words. It also shows after the lesson was skipped.

## Daily quests a new player can do

The Daily quests of the groups Infinite and Modes need a finished world. Until then their slots hold `Wave Rider` and `Flawless` (`Early = true` in `Config/Quests`, picked in `Rules/Quests` `setFor`). A claimed one keeps its slot for that day.

## Ideas that were not built

A dice collection book, a CALL WAVE button for bonus MP, a shared Co-op chest, NEXT STAGE for Co-op pairs, a "next goal" line in the lobby.
