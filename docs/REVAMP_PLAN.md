# Revamp Plan

Status: **mostly built** (checked 2026-12-22): the reskin, 66-dice roster, pip 3/5/7 abilities, evolution and the refund are in the game. Written 2026-12-14 from the owner's requirements and kept as the record of the decisions. For how the game works today read [GDD.md](GDD.md).

How to read it: **Decided** means the owner said so. **Proposed** means it is a suggestion and needs an owner decision. **Open** means a question that must be answered before building.

## 1. Why

The game is doing badly. The Creator Hub benchmarks (strategy genre, 7-day average, taken 2026-12-14) were:

| Metric | Game | Genre median (50th) | Percentile |
|---|---|---|---|
| Average playtime | 11.6 min | 20.9 min | 23rd |
| Day 1 retention | 3.45% | 8.56% | the page showed 95th, which contradicts the median; treat as unreliable |
| Day 7 retention | 0.57% | 1.27% | 7th |
| Payer conversion | 0.00% | 0.42% | 0th |
| Play-through rate | 0.06% | 1.01% | 1st |

Play-through rate (thumbnail, icon, title) is a separate job the owner is handling. This revamp targets playtime and retention. The owner's diagnosis: the game feels rushed, has too little sound and too few visuals, and never shows new players how dice work. The sample size is unknown, so small week-to-week changes may be noise.

## 2. Scope at a glance

| # | Workstream | Status |
|---|---|---|
| A | Anime-style reskin: all maps and enemies reworked | Decided |
| B | New dice models: VFX-defined Legendary, Mythic and Secret dice | Decided |
| C | Pip abilities at pips 3, 5 and 7 | Decided (thresholds) |
| D | Dice evolution, gated by game-mode materials | Decided (source), details open |
| E | In-match dice info panel | Decided, details open |
| F | A better use for duplicate dice | Proposed |
| G | Sound, visual and game-feel pass | Decided (goal), content proposed |
| H | Onboarding: show players how dice work | Decided (goal), details proposed |

## 3. A. Anime-style reskin

**Decided:** the game moves to an anime look. Dice, characters and worlds are **original**, with **homages** to well-known series in how effects look. No licensed names, characters or songs are used (a licensed name risks a takedown).

**Decided:** all maps and all enemies are reworked to match.

What exists today and must be redone:

- The six stages in `src/server/Config/Stages.luau` (clear waves 10, 15, 20, 25, 25, 25) and the world 1 arena built in the place file.
- The enemy roster in `src/server/Config/Enemies.luau` (Grunt, Runner, Brute, Boss) and the three bosses in `src/shared/Bosses.luau`, with their rigs, walk data and ability VFX (`docs/BOSS_VFX.md`).
- Lobby, UI sprites and fonts, if the owner wants them to match.

**Open:** the art direction (reference images, palette, line weight, cel shading or not), how many worlds, whether the enemy roles and their gameplay stay the same under new skins, and whether the three existing bosses are kept, reskinned or replaced.

## 4. B. Dice models

**Decided:** redo all dice models.

| Rarity | Look (owner, 2026-12-15) |
|---|---|
| Common | Base die with **black pips** |
| Rare | **Coloured pips** |
| Epic | **Glowing coloured pips**, no gems (gems start at Legendary, owner 2026-12-15) |
| Legendary, Mythic, Secret | The Epic die **plus the gems**, and **no creatures**: each die is defined by its own visual effect that tells the player the rarity at a glance. They should be flashy. |

Dice keep the **old hand-built Blender workflow** from each rarity's base model (`Assets/Models/Dice/<Rarity>/<Rarity>.blend`, plus `legendary.blend`, `mythic.blend`, `secret.blend`), not Meshy. The reference image is still made by ChatGPT in the browser. Die size is 4 studs (ruling R28, 2026-11-26). The existing Legendary, Mythic and Secret base models carry creatures and the old chain was Epic = trim plus four gems, so those base files need editing to match this table.

Example from the owner: a Hollow Purple-style die with a red orb and a blue orb orbiting it. Ship it as an original die with an original name and the homage in the effect only.

Rules carried over from the current pipeline (`docs/ART_PIPELINE.md`, owner's standing rules): effects are built from `ParticleEmitter`s, trails and beams; a model that needs a solid shape is modelled in Blender; the faceted flat-colour style stays unless the art direction in section 3 changes it.

**Open:** the full list of Legendary, Mythic and Secret dice and their concept (name, colours, effect); whether Common, Rare and Epic keep today's models with only a restyle; performance budget per die on phones (how many emitters at pip 7 with a full board).

## 5. C. Pip abilities

**Decided:** every die gains new abilities at **pip 3, pip 5 and pip 7**. The thresholds are the same for all dice.

Today (`src/server/Config/Dice.luau`, `src/server/Rules/Abilities.luau`) a die has fixed perks and its attack rate scales with pips. The new system adds pip-gated abilities on top.

**Open:**
- Do abilities stack (a pip-7 die has all three) or does each replace the last?
- What happens to the ability when the die merges and its type is re-rolled from the deck?
- Is the ability the same for every die, or unique per die? (The evolution system in section 6 also grants abilities, so the two need one shared design.)
- Existing guardrails in `Abilities.luau` (slow cap 60%, bosses never freeze, a proc never triggers another proc) probably stay. Confirm.
- Does the pip-7 ability replace the current pip cap behaviour?

## 6. D. Evolution

**Decided (2026-12-14):**
- Evolution applies to **Legendary, Mythic and Secret dice only**. Common, Rare and Epic do not evolve.
- Each of those dice has **one** evolution. Some may get a second, at the owner's discretion (a per-die choice, not a rule).
- Evolving needs **materials** earned by playing the game modes.

What the code already has (`src/server/Config/Inventory.luau`, `src/server/Rules/ProfileSchema.luau`):
- Ten materials already exist and say "Used to evolve dice": Dice Kingdom DkMat1 to DkMat5 and Frost Peaks FpMat1 to FpMat5, one per stage 1 to 5 of each world.
- The profile keeps an `Evolved` flag per die, marked "rules not built yet". No code spends the materials yet.

**Open:**
- The owner no longer remembers what "OWN THE DICE" (named earlier as a source of materials) meant. Treat it as dropped unless they recall it. Which modes besides Stages, and Infinite, should drop materials?
- How many materials of which kind does an evolution cost, and are the ten existing materials the right set for the revamp's new worlds?
- What does evolving change: stats, a new ability, the model's visual effect, or all three? (It should fit the pip abilities in section 5 as one shared design.)
- For the dice that get a second evolution, what does the second one cost and unlock?
- Does it sit beside the current die level (top level depends on rarity, Common 15 down to Secret 5), spare copies and Gold, and the Trait reroll (`Traits.luau`, Trait Crystals)?

**Proposed:** show on the die's card exactly which material is missing and where it drops.

## 7. E. In-match dice info panel

**Decided:** show players, during a match, the current stats, damage multipliers, passives and abilities of the dice in their equipped deck.

The data to show already exists in several places: die level, Power Up tier (tier 1 to 5), Trait, and the new pip abilities and evolution stage. The panel must read from the same sources the match uses so it can never disagree with the actual damage.

**Open:** where it lives (tap a die, tap a deck slot, or a permanent strip); whether it shows only the equipped five or the dice on the board; whether opponent dice are visible in Duel; how it fits a phone screen.

## 8. F. Duplicate dice

**Decided (2026-12-14):** copies keep levelling dice as today (`src/server/Rules/Upgrade.luau`, `Progression.DieLevel`). **Copies past a die's max level go towards masteries.**

**Built as proposed defaults (2026-12-15), numbers are tags to tune:** a mastery is a NEW per-die track, separate from the Quest log Mastery tab. A die at its rarity's top level spends spare copies (`RaiseMastery` remote, `Rules/Mastery`) for mastery levels 1 to 3 (Common, Rare), 4 (Epic, Legendary) or 5 (Mythic, Secret); each level adds a small permanent hit-damage % to that die (`Match.SetMastery`, one multiplier in `Match.ClassMul`) and some account crit damage. The table is `src/shared/DieMastery.luau`; `profile.Dice[id].Mas`; schema v21. MP-on-kill was left out (needs a per-kill Match hook). Gated by `Balance.Masteries.Enabled` (default `false`: no perk applies and the remote answers ComingSoon); a Duel uses none. UI: at the top level the Bag Dice detail's UPGRADE button becomes MASTER, with Mastery rows in the stat list. Still open below: whether these numbers feel right, and cosmetics or titles as perks.

**Open:**
- What a mastery is. The profile already has a Mastery system (the Mastery tab in the Quest log, `Config/Progression.luau`); is this the same thing, or a new per-die mastery?
- What a mastery gives (a small permanent bonus, a cosmetic, a title) and how many copies each step costs.
- Whether masteries exist for all rarities or only some, and whether they have a cap.

Options considered and not chosen, for the record: shards for evolution, universal rarity shards, pity progress toward a chosen die.

## 9. G. Sound, visual and game feel

**Decided (goal):** a full pass on sound effects and visuals.

**Proposed content**, in priority order, for the moments players repeat most:

1. Merge: rising pitch per pip level, flash, particles, board shake at high pips.
2. Summon: throw sound, landing thud, small squash on the die.
3. Hits and kills: a hit sound per die type, floating damage numbers, a kill pop and coin sound.
4. MP: a tick as it rises and a ding when the next summon is affordable.
5. Waves and bosses: a stinger per wave, a bigger one for bosses, a slow-down on a boss kill.
6. Menus and rewards: click sounds, roll reveals with suspense, sparkle on collected rewards.

**Decided:** the Common die gets a nuke-style visual with **low damage**, for spectacle only. **Proposed:** scale the visual with pips (small pop at pip 1, full nuke at pip 7) so the effect itself teaches that merging is stronger, and cap particle counts so phones keep their frame rate.

## 10. H. Onboarding

**Decided (goal):** show new players the premise: summon, merge to raise pips, high-pip dice are much stronger. The forced tutorial was removed on 2026-12-10, so any new teaching must be skippable.

**Proposed:**
- Start the first match with two matching pip-1 dice already on the board and a hint to merge them, then make that first merge a big moment.
- One short prompt per mechanic, shown only when it becomes relevant (summon, Power Up, first boss), dismissible.
- Metric to watch: share of new players who make their first merge within the first minute.

## 11. Open questions (collected)

1. Art direction for the anime style (section 3).
2. The Legendary, Mythic and Secret roster and concepts (section 4).
3. Stacking, re-roll interaction and per-die versus shared pip abilities (section 5).
4. Evolution: the cost in materials, what each evolution changes, and which dice get a second one (section 6).
5. Info panel placement (section 7).
6. What a mastery is and gives (section 8).
7. The compensation amounts for old players (section 12).

## 12. Progress reset and compensation

**Decided (2026-12-14):** player progress **resets** when the revamp ships. Players who played before the reset are **rewarded** with extra items, for example Gems and Trait Crystals.

**Open:** the amounts, whether the reward scales with how much the player did (level, waves reached, rolls, purchases), and how to deliver it (a one-time claim on first join after the reset, with a flag so it cannot repeat). Players who bought Robux items need an explicit decision: a reset must not feel like their purchases were taken away.

**Proposed:** keep game passes and their perks through the reset, and use the profile schema version (`ProfileSchema.luau`) to detect old saves and run the migration once.

## 13. Documentation impact

When each workstream ships, update:

| Doc | Change |
|---|---|
| `README.md`, `docs/GDD.md` | Modes, progression and economy; remove the pointer to this file when done |
| `docs/DICE_CATALOG.md` | New dice, evolution stages, pip abilities |
| `docs/DICE_REBALANCE_PROPOSAL.md` | Mark superseded where pip abilities replace it |
| `docs/BALANCING.md`, `docs/WAVE_SCALING.md` | Material drops, new enemies and maps |
| `docs/ART_PIPELINE.md`, `docs/_archive/NEW_DICE_ART_PROMPT.md` | VFX-only dice and the anime art direction |
| `docs/BOSS_VFX.md` | Reworked bosses |
| `docs/ANALYTICS_PLAN.md` | Events for evolution, materials and the info panel |

## 14. Suggested order (proposal)

1. Answer the open questions above.
2. Cheap, high-impact first: sound and visual feel (G) and onboarding (H), because they need no economy decisions.
3. Pip abilities (C) and the info panel (E), which share data.
4. Evolution (D) and the duplicates change (F).
5. The anime reskin (A) and the new dice (B), which are the largest art jobs, can run alongside in separate sessions.

Check the benchmark numbers in section 1 again one week after each step, and compare average playtime and Day 1 retention.
