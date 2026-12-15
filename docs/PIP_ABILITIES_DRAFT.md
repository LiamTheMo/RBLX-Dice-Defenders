# Pip abilities: PROPOSED drafts (for the owner to edit)

Status: PROPOSALS ONLY. Nothing here is wired into the game and no numbers are decided. The owner writes the real abilities; copy any line you like into `src/shared/PipAbilities.luau` (fields `pip3`, `pip5`, `pip7`). An empty field shows as a locked row in the Bag.

Tiers (docs/REVAMP_PLAN.md section 5, "pips 3, 5 and 7, same for all dice"): **Pips 1-2** = today's ability (base), **Pips 3-4** = pip 3 unlock, **Pips 5-6** = pip 5 unlock, **Pip 7** = pip 7 unlock (gold star). The Bag therefore shows four rows, not the three in the owner's example, because pip 7 is its own threshold in the doc. If the owner wants three rows (1-2, 3-4, 5-7), drop `pip7` or merge it into `pip5`.

Ideas are relative ("faster", "wider", "also"), each fitting the die's current mechanic and its anime theme (docs/DICE_NAMES_V2.md).

## Rift Dungeon
| Die | Pip 3 | Pip 5 | Pip 7 |
|---|---|---|---|
| C01 Mana Shard | Grunt bonus grows a little | Also hits Scouts harder | Killing a Grunt drops a mana shard that boosts the next hit |
| C02 Rift Dagger | Flat bonus comes sooner | Bonus hit also slows | Every bonus hit strikes twice |
| C03 Gate Maul | Armor bonus grows | Heavy hit cracks armor for other dice | Every few hits shatter all armor in a small area |
| C04 Twin Fang | Second fang hits a little harder | A third fang joins | Fangs return and hit once more |
| C05 Hunter Bow | Aims at the strongest and pierces one enemy | Marks its target for the dice beside it | Shots seek out the boss first |
| E02 Shade Twin | Shadow copy also copies Level perks | Shadow attacks alongside the die | Shadow copies the top pip and keeps it after merges |
| E11 Soul Scythe | Current-health cut grows | Harvest heals your lives bar a little | Reaped souls add to the next cut |
| L05 Rune Grid | Needs fewer cells filled | Runes also raise range | A lit grid fires a free volley |
| L07 Rank Break | Break stacks a second time | Broken enemies take more from everything | Bosses lose a chunk when broken |
| L11 Gate Vault | Bonus MP grows | Power Up discount grows | Vault pays a gem-free bonus each wave |
| R06 Rank Mark | One more mark stack | Marks spread to a neighbour | Marked enemies take bonus on death burst |
| R07 Loot Pouch | Kills pay more MP | Elites pay extra | Pouch also refunds part of a summon |
| S02 Doom Crown | Drain comes sooner | Drain also slows | Crown drains the whole lane at once |

## Moonlit Mountain
| Die | Pip 3 | Pip 5 | Pip 7 |
|---|---|---|---|
| C06 Tide Form | Slow lasts longer | Slow spreads to enemies nearby | Drenched enemies take extra from lightning dice |
| C07 Bolt Form | Chain reaches one more enemy | Chain comes sooner | Chain never fades with distance |
| C11 Ember Burst | Splash radius grows | Splash also burns | Splash leaves embers on the lane |
| E01 Blaze Form | Burn lasts longer | Detonation comes sooner | Detonation re-ignites survivors |
| L08 Bamboo | Grows faster | Growth also slows enemies | Fully grown bamboo seeds a second shoot |
| R01 Mist Veil | Slow chance grows | Freeze comes sooner | Frozen enemies shatter into a mist burst |
| R02 Moon Slash | Third enemy takes more | Slash reaches a fourth | Moon slash hits the whole lane once per wave |
| R03 Gale Cut | One more blade | Blades pierce | Blades return as a gust |
| R04 Wisteria | Poison stacks higher | Poison spreads further on death | Poisoned bosses wilt faster |
| R05 Lantern | Boosts diagonal neighbours too | Light also raises damage | Lantern lights the whole row |
| S01 Dawn Form | Pierce one more | Lane burn comes sooner | Sunrise: a full-board flare each few waves |

## Spiral Town
| Die | Pip 3 | Pip 5 | Pip 7 |
|---|---|---|---|
| C08 Lucky Shoe | Big-foe bonus grows | Also hits Bosses | Lucky streak: every few hits crit |
| C09 Fate Charm | Raise the low end of the roll | Raise the high end | Every few hits roll twice and keep the better |
| C10 Spirit Rope | Root chance grows | Root lasts longer | Roped enemies are marked |
| E03 Psi Orbit | Pull comes sooner | Pull reaches further | Pull also stuns normal enemies briefly |
| E12 Spirit Knot | Share with one more enemy | Share grows | Knotted enemies take extra together |
| E14 Psi Zap | Boost lasts longer | Two dice boosted at once | Boosted dice also gain range |
| L02 Spiral Gear | Free die comes sooner | Free die can be pip 2 | Merges also refund MP |
| L03 Beam Line | Needs fewer cells | Beam also slows | Beam fires a second pulse |
| L04 Sky Spire | Needs fewer cells | Spire also hits Armored harder | Spire beam pierces |
| L09 Orb Web | Link one more enemy | Share grows | Web lingers after the die is gone briefly |

## Cursed City
| Die | Pip 3 | Pip 5 | Pip 7 |
|---|---|---|---|
| E13 Curse Coin | Pays sooner | Cap rises by one | Coins also pay a small damage curse |
| L01 Time Seal | Rift lasts longer | Rewind comes sooner | Rewind also seals the enemy for a moment |
| L06 Shrine Gate | Variety counts one more type | Bonus also raises range | Full variety lights the shrine for all dice |
| L10 Dusk Prism | Re-trigger comes sooner | Prism splits one ability into two | Re-trigger also re-triggers itself once |
| M01 Twin Void | Chance of the big hit grows | Void attacks faster | Both orbs strike: second hit follows the first |
| M02 Dome Veil | Window lasts longer | Window comes sooner | Dome also shields your side briefly |
| M03 Oath Chain | Merge buff slightly larger | Chain locks more dice in Duel | Chain also binds one boss for a moment (Solo) |
| M04 Trick Mask | Pip change reaches one more die | Mask shields one of your dice | Mask swaps two pips to your favour |
| M05 Hex Cleaver | More Grunts or MP on merge | Merge also cleaves the front enemy | Merge triggers a second cleave |

## Stacking questions (REVAMP_PLAN section 5, still open)
- Do tiers stack (a pip-7 die has all three) or does each replace the last? The Bag shows all four rows, which reads as stacking. Please confirm.
- A merge re-rolls the die type from the deck. Does a pip-3+ die keep its ability only while it stays that type (default), or is something carried over?
- Same ability for every die, or unique per die? These drafts are unique per die. The evolution system (section 6) also grants abilities, so both need one shared design.
- Guardrails likely stay: slow cap 60%, bosses never freeze, a proc never triggers another proc. Ideas above that add a slow, freeze, or chained proc must respect them.
- Does the pip-7 ability replace the current pip cap behaviour (pips run 1 to 7, two 7-pip dice do not merge)?
- Mid-match display: pip 3/5/7 is reached only through merges, so the in-match info panel can reuse `PipAbilities.rows(id)` and highlight the player's current tier.
