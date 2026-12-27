# Five-die decks for Solo and Co-op

> Dice were renamed and got new short kits on 2026-12-25: the names and pip rows below are the old ones. Current names and abilities: [DICE_CATALOG.md](DICE_CATALOG.md); the data: `src/shared/Movesets`.

## Solo

**Mender · Shapeling · Swarmer · Ardent · Umbra**

Keep a high-pip attacker on the board. Umbra copies the board's highest pip count minus 2 when summoned or rolled from a merge. Merge Shapelings beside the die you want to repeat. Mender can push a Swarmer from 2 to 3 pips, unlocking its hatch. A pair of Ardents gives you a burst against a crowd, so save the merge until enemies are in range.

## Co-op

**Support — Mender · Shapeling · Verdict · Bounty · Umbra**

Build a pip-3 Bounty for extra MP each wave. Keep Verdict shooting to mark enemies. At 5 pips Verdict also weakens a boss when it spawns. Merge Menders after your partner has placed their attackers and before a difficult wave. Use Shapeling to copy a key support die or raise your own damage with Umbra.

**Damage — Umbra · Ardent · Penance · Soulmold · Black Spark**

Keep Soulmold on durable enemies to cut their current health. At 5 pips it can finish weakened targets, including those weakened by Verdict once the lanes meet. Black Spark adds burst damage. Ardent and Penance cover groups while Umbra takes advantage of the highest pip count that Mender helped build.

## Matching pairs

Each effect fires once when two dice of the same type and pip merge in Solo or Co-op. A different wildcard cannot substitute for either die. Duels keep their previous merge rules.

| Pair | Minimum pip on each die | Result |
| --- | ---: | --- |
| Mender | 1 | A random eligible teammate die gains 1 pip. In Solo, a die other than the result gains it. Locked dice and pip 7 are skipped. The receiving board gains 12% attack speed for 4 seconds even if no pip can be awarded. The strongest speed boon wins. |
| Shapeling | 1 | The result copies the type of the highest-pip unlocked non-Shapeling next to the destination. Ties resolve left, right, up, down. Without a candidate, the normal roll applies. The result gains 20% damage for 5 seconds. |
| Swarmer | 3 | An empty slot receives a 1-pip copy of the result's type. It costs no MP and triggers neither a summon nor another merge. A hatched Umbra stays at 1 pip. |
| Ardent | 1 | Every reachable enemy takes 300% of a plain hit. Survivors burn for 35% per second for 3 seconds. Spawn protection and the Co-op junction still apply. |

## Studio simulation

World 1 Infinite, seeds 1–12 for each lineup, level 1 with no traits, mastery or evolution. Each run advanced the actual match rules at 0.1-second steps. Every third step, each seat took up to two actions, filling empty slots and merging the lowest-pip matching pair on a full board. The controls match the rarity counts on each seat.

| Lineup | Median waves cleared | Range | Wins / ties / losses against control |
| --- | ---: | ---: | ---: |
| Solo | 18 | 10–26 | 10 / 1 / 1 |
| Solo control · C01 C02 R04 E06 E09 | 13 | 5–20 | |
| Support + damage | 28 | 23–31 | 10 / 2 / 0 |
| Co-op control · C01 C02 R04 R12 E09 + same damage deck | 25 | 21–30 | |

The results compare complete decks with a simple automated play style. They do not isolate individual abilities or establish the strongest deck across all levels. The Solo deck hatched a copy in 5 of 12 runs. The automated player spent other pairs as soon as it filled the board, even if Ardent had no target.

## Meta decks, 2026-12-22 (Solo Infinite, simulated)

Every die at its top level, no traits, masteries or evolution, simple automatic player. Mean wave reached (World 2: 16 seeds, World 1: 12 seeds; about 1 to 2 waves of error):

| Deck | World 2 | World 1 |
| --- | ---: | ---: |
| **Monarch and Knight:** Revenant · Sanguine · Growth · Sealcube · Soulmold | 74.7 | 95.8 |
| Same with Abductor for Soulmold | 71.1 | 94.9 |
| **Cursed Shrine:** Ruinshrine · Abductor · Growth · Sealcube · Dream Rail | 70.6 | 94.1 |
| Same with Revenant for Dream Rail | 70.6 | 91.1 |
| Best deck found with Umbra: Umbra · Sealcube · Hellrush · Growth · Revenant | 68.8 | 91.8 |
| The old best: Umbra · Sealcube · Joker · Abductor · Revenant | 59.1 | 80.5 |

One-swap searches over 26 dice from three different starting decks (one of them the best Umbra deck) all ended on one of the first two groups; the search from the Umbra deck moved to Monarch and Knight by itself.

What changed to get here:
- **Umbra** copies the highest pip count minus 2 (was: the highest).
- **Revenant and Sanguine** each get +60% damage and +30% attack speed from pip 3 while the other is on the board.
- **Abductor** tugs the same enemy at most once every 3 s, all Abductors together. Without a limit a board of them held the lane almost for good: matches averaged 2 to 4 hours.

Still open:
- **Growth and Sealcube are in every top deck.** Growth is the next nerf candidate if fifth-slot variety matters.
- Not simulated: evolved dice, traits, Co-op, 1v1, World 3, real players.

## Raid dice decks, 2026-12-24 (Solo World 1 Infinite, simulated)

Every die at its top level, no traits, masteries or evolution, simple automatic player, 5 seeds (3 where marked *). Each raid die has a partner that switches on a bonus while both are on the board.

| Deck | Mean wave |
| --- | ---: |
| **Both raids:** Caldera · Sevensplit · Growth · Sealcube · Soulmold | 112.8 |
| **Raid Secrets:** Soulbound · Nullblade · Caldera · Sevensplit · Growth | 106.8 |
| **The Culling only:** Soulbound · Nullblade · Massfall · Gavel · Growth | 104.4 |
| **Shibuya only:** Caldera · Sevensplit · Marionette · Reefmaw · Growth | 102.4 |
| Monarch and Knight (the best before) | 100.4 |
| Legendary only, The Culling: Massfall · Gavel · Growth · Sealcube · Abductor * | 96.3 |
| Legendary only, Shibuya: Marionette · Reefmaw · Growth · Sealcube · Abductor * | 90.0 |

The bonds: Caldera with Sevensplit (all dice +60% damage, +25% speed), Massfall with Gavel and Marionette with Reefmaw (all dice +40% damage, +15% speed), all from pip 5. Nullblade, Gavel, Marionette and Reefmaw also hit weakened or burning enemies harder. Growth is still in every top deck.
