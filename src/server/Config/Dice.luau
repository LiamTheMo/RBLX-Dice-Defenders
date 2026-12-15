-- Dice.Deck is the starter deck (docs/DICE_CATALOG.md Common table); a match plays
-- the profile's own Deck. Stats follow docs/DICE_REBALANCE_PROPOSAL.md: per-pip DPS (base x shots x rate) is
-- ~150 Common / ~580 Rare / ~3100 Epic / ~19000 Legendary at level 1 (base x shots x rate); Progression.DamageMul
-- makes every die x6 at its top level. Simulated reach (tools/sim, real Match with abilities, levels and crit):
-- starter Commons lv1 ~15, Rares top ~50-58, Epic+Rare mix top ~77, Legendary/Mythic mix top ~90-95. Data-driven perks:
--   vsKind[kind]        damage multiplier against one enemy kind
--   vsArmored           damage multiplier against armored enemies
--   shots              projectiles per attack, each using the die's base damage
--   spread             with shots > 1: aim every shot at a different enemy when enough are alive
--   targeting          "Strongest": aim at the highest-HP enemy instead of the front one
--   procEvery/procFlat  every Nth hit of a die instance adds flat damage
--   slow/slowDuration/slowChance  hit slows an enemy by `slow` (fraction); chance defaults to 1
--   freezeEvery/freezeFor         every Nth hit freezes a non-boss enemy for freezeFor seconds
--   chainEvery/chainCount/chainMul  every Nth attack also hits chainCount other enemies for chainMul of the hit
--   cascade {front, second, third}  every hit damages the front enemy and the next two behind it for these fractions
--   poison {dps, duration, maxStacks}  stacking damage over time per die; spreads to the nearest enemy on death
--   burn {dps, duration}, detonate {every, radius}  Emberstorm: burn, and a timer that cashes in every burn
--   mirror              on summon/merge the die takes the highest pip count on the board
--   pull {every, count, back, bossSlow, bossSlowFor}  timer: pulls enemies back along the path
--   rift {...}          Chrono timer: slow rift, every Nth also rewinds (docs/DICE_REBALANCE_PROPOSAL.md)
--   forge {every, gap}  merges next to this die keep the dragged die's type; every Nth also spawns a free die
--   pierce              shots also hit the next `pierce` enemies behind the target
--   wyrmfire {every, duration, pct, bossPct}  timer: lane-wide % max-HP burn
--   aura                {base, perPip, perTier}: attack-speed bonus (fraction) to the 4 orthogonal neighbours,
--                       base + perPip x (pip - 1) + perTier x (tier - 1); a die's total is capped by Balance.AuraCap
--   singularity         Astral: with exactly one on the board, x damage and a crit chance
local Dice = {}

Dice.Deck = table.freeze({ "C01", "C02", "C03", "C04", "C05" })

-- Bag display: how a die picks its target unless its entry sets `targeting`. Every die is "Front" for now.
Dice.DefaultTargeting = "Front"

local function frozen(t)
	return table.freeze(t)
end

Dice.Types = table.freeze({
	C01 = frozen({
		name = "Mana Shard",
		rarity = "Common",
		base = 150,
		rate = 1.00,
		vsKind = frozen({ Grunt = 1.05 }),
		description = "Hits Grunts for 5% more damage.",
	}),
	C02 = frozen({
		name = "Rift Dagger",
		rarity = "Common",
		base = 85,
		rate = 1.75,
		procEvery = 6,
		procFlat = 75,
		description = "Strikes 1.75 times a second. Every 6th hit adds 75 flat damage.",
	}),
	C03 = frozen({
		name = "Gate Maul",
		rarity = "Common",
		base = 285,
		rate = 0.55,
		vsArmored = 1.12,
		description = "Slow, heavy hits that deal 12% more damage to armored enemies.",
	}),
	C04 = frozen({
		name = "Twin Fang",
		rarity = "Common",
		base = 65,
		rate = 0.95,
		shots = 2,
		description = "Fires 2 shots: one at the front enemy, one at a random living enemy.",
	}),
	C05 = frozen({
		name = "Hunter Bow",
		rarity = "Common",
		base = 210,
		rate = 0.72,
		targeting = "Strongest",
		description = "Always aims at the enemy with the most health and deals 100% damage to bosses.",
	}),
	C06 = frozen({
		name = "Tide Form",
		rarity = "Common",
		base = 135,
		rate = 1.00,
		slow = 0.15,
		slowDuration = 1.5,
		description = "Hits slow enemies by 15% for 1.5s.",
	}),
	C07 = frozen({
		name = "Bolt Form",
		rarity = "Common",
		base = 115,
		rate = 1.15,
		chainEvery = 4,
		chainCount = 1,
		chainMul = 0.6,
		description = "Every few attacks chain to more enemies for 60% of the hit.",
	}),
	R01 = frozen({
		name = "Mist Veil",
		rarity = "Rare",
		base = 620,
		rate = 1.00,
		slow = 0.25,
		slowDuration = 2.5,
		slowChance = 0.20,
		freezeEvery = 8,
		freezeFor = 0.6,
		description = "Hits can slow enemies, and every few hits freeze a normal enemy for 0.6s.",
	}),
	R02 = frozen({
		name = "Moon Slash",
		rarity = "Rare",
		base = 620,
		rate = 0.90,
		cascade = frozen({ 0.9, 0.4, 0.2 }),
		description = "Every hit strikes the front enemy for 90% of its damage, the enemy behind it for 40% and a third for 20%.",
	}),
	R03 = frozen({
		name = "Gale Cut",
		rarity = "Rare",
		base = 185,
		rate = 1.15,
		shots = 3,
		spread = true,
		description = "Fires 3 bolts per attack, each at a different enemy when possible.",
	}),
	R04 = frozen({
		name = "Wisteria",
		rarity = "Rare",
		base = 560,
		rate = 0.85,
		poison = frozen({ dps = 75, duration = 4, maxStacks = 4 }),
		description = "Hits stack poison (up to 4 stacks, 4s). A poisoned enemy that dies passes it on.",
	}),
	R05 = frozen({
		name = "Lantern",
		rarity = "Rare",
		base = 710,
		rate = 0.85,
		aura = frozen({ base = 0.06, perPip = 0.01, perTier = 0.01 }),
		description = "Boosts the attack speed of the dice next to it by 6%, up and down and side to side.",
	}),
	E01 = frozen({
		name = "Blaze Form",
		rarity = "Epic",
		base = 3950,
		rate = 0.75,
		burn = frozen({ dps = 375, duration = 3 }),
		detonate = frozen({ every = 6, radius = 10 }),
		description = "Hits burn enemies for 3s. Every 6s all burns cash in at once and spread within 10 studs.",
	}),
	E02 = frozen({
		name = "Shade Twin",
		rarity = "Epic",
		base = 3100,
		rate = 1.00,
		mirror = true,
		description = "On summon or merge, copies the highest pip count on the board, up to pip 7.",
	}),
	E03 = frozen({
		name = "Psi Orbit",
		rarity = "Epic",
		base = 4600,
		rate = 0.70,
		pull = frozen({ every = 7, count = 5, back = 0.12, bossSlow = 0.35, bossSlowFor = 1.5 }),
		description = "Every 7s pulls 5 enemies back 12% of the lane. Bosses are slowed 35% instead.",
	}),
	L01 = frozen({
		name = "Time Seal",
		rarity = "Legendary",
		base = 22500,
		rate = 0.85,
		rift = frozen({
			every = 10,
			radius = 18,
			slow = 0.60,
			bossSlow = 0.30,
			duration = 4,
			rewindEvery = 3,
			rewind = 0.15,
			maxRewinds = 3,
		}),
		description = "Every 10s a Time Rift slows nearby enemies 60% for 4s (bosses 30%); every 3rd rift also rewinds them 15%.",
	}),
	L02 = frozen({
		name = "Spiral Gear",
		rarity = "Legendary",
		base = 25500,
		rate = 0.75,
		forge = frozen({ every = 4, gap = 5 }),
		description = "Merges next to Spiral Gear keep the dragged die's type. Every few merges also spawn a free pip-1 die.",
	}),
	M01 = frozen({
		name = "Twin Void",
		rarity = "Mythic",
		base = 20000,
		rate = 0.80,
		singularity = frozen({ damage = 10, speed = 1, critChance = 10, critDamage = 2 }),
		description = "Singularity: With exactly one Twin Void on your board, it deals 10× damage and attacks 2× as fast. 10% of those hits deal 20× damage.",
	}),
	S01 = frozen({
		name = "Dawn Form",
		rarity = "Secret",
		base = 37500,
		rate = 0.80,
		pierce = 5,
		wyrmfire = frozen({ every = 10, duration = 5, pct = 0.02, bossPct = 0.01 }),
		description = "Shots pierce 5 enemies. Every 10s Wyrmfire burns the whole lane for 2% of max health per second for 5s (bosses 1%).",
	}),
})

-- Designed dice (docs/NEW_DICE_ART_PROMPT.md) with no art and no ability code yet. Deliberately NOT in Dice.Types:
-- Roll, Bot, Claims and the profile schema iterate Types, so a die there can be rolled before the client can draw it.
-- Per-pip DPS at level 1 (base x shots x rate) is the comment on each row. To release one: build its art, add the rule in
-- Rules/Abilities (+ a DiceClasses scale), move its entry into Types, and add Display + DiceAssets rows. Rule tables
-- (wager, root, splash, mark, killMp, pctHit, tether, mint, surge, growth, link, relay, vault, eclipse, doom) are
-- the intended data shape, read by nothing yet; mint every/mp are *tune* placeholders.
Dice.Pending = table.freeze({
	C08 = frozen({ -- 150
		name = "Lucky Shoe",
		rarity = "Common",
		base = 273,
		rate = 0.55,
		vsKind = frozen({ Brute = 1.6, Boss = 1.6 }),
		description = "Slow, heavy hits that deal 60% more damage to Brutes and Bosses.",
	}),
	C09 = frozen({ -- 150 average
		name = "Fate Charm",
		rarity = "Common",
		base = 150,
		rate = 1.00,
		wager = frozen({ min = 0.4, max = 2.6, skew = 8 / 3 }), -- mult = min + (max - min) * u^skew, mean 1.0
		description = "Every hit rolls between 40% and 260% of its damage, 100% on average.",
	}),
	C10 = frozen({ -- 130
		name = "Spirit Rope",
		rarity = "Common",
		base = 130,
		rate = 1.00,
		root = frozen({ chance = 0.08, duration = 1.5, oncePerEnemy = true }),
		description = "Hits have a small chance to root a normal enemy for 1.5s, once per enemy.",
	}),
	C11 = frozen({ -- 145
		name = "Ember Burst",
		rarity = "Common",
		base = 145,
		rate = 1.00,
		splash = frozen({ radius = 8, mul = 0.5 }),
		description = "Hits splash enemies within 8 studs for 50% of the damage.",
	}),
	R06 = frozen({ -- 500
		name = "Rank Mark",
		rarity = "Rare",
		base = 500,
		rate = 1.00,
		mark = frozen({ perStack = 0.08, maxStacks = 3, bossMul = 0.5 }),
		description = "Hits mark an enemy: it takes +8% damage from every die per stack, up to 3 stacks (bosses half).",
	}),
	R07 = frozen({ -- 500
		name = "Loot Pouch",
		rarity = "Rare",
		base = 500,
		rate = 1.00,
		killMp = 0.25,
		description = "Enemies it kills pay 25% more MP.",
	}),
	E11 = frozen({ -- 2800
		name = "Soul Scythe",
		rarity = "Epic",
		base = 2800,
		rate = 1.00,
		pctHit = frozen({ every = 4, pct = 0.03, bossMul = 0.25, cap = 8 }), -- cap: chunk <= 8 x the base hit, any enemy (tune)
		description = "Every 4th hit deals 3% of the enemy's current health (a quarter of that on bosses).",
	}),
	E12 = frozen({ -- 2900
		name = "Spirit Knot",
		rarity = "Epic",
		base = 2900,
		rate = 1.00,
		tether = frozen({ count = 3, share = 0.3 }),
		description = "Marks 3 enemies; damage dealt to one is shared with the others at 30%.",
	}),
	E13 = frozen({ -- 2900
		name = "Curse Coin",
		rarity = "Epic",
		base = 2900,
		rate = 1.00,
		mint = frozen({ every = 10, mp = 10, maxPerBoard = 3 }),
		description = "Pays MP on a timer. At most 3 Curse Coins per board.",
	}),
	E14 = frozen({ -- 2700
		name = "Psi Zap",
		rarity = "Epic",
		base = 2700,
		rate = 1.00,
		surge = frozen({ every = 8, duration = 6, speed = 0.5 }),
		description = "Every 8s a random die on the board gets +50% attack speed for 6s.",
	}),
	L07 = frozen({ -- 16000
		name = "Rank Break",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		pctHit = frozen({ every = 5, pct = 0.02, bossPct = 0.005 }), -- capped at 30 x the hit by Legendaries.SUNDER_CAP (tune)
		description = "Every 5th hit deals 2% of the enemy's current health (0.5% on bosses).",
	}),
	L08 = frozen({ -- 13000 at the start of a match
		name = "Bamboo",
		rarity = "Legendary",
		base = 13000,
		rate = 1.00,
		growth = frozen({ perWave = 0.02, max = 2.0 }),
		description = "+2% damage for every wave cleared this match, up to +200%.",
	}),
	L09 = frozen({ -- 17000
		name = "Orb Web",
		rarity = "Legendary",
		base = 17000,
		rate = 1.00,
		link = frozen({ count = 6, bossLinked = false, bruteShare = 0.5, share = 0.15, expires = 5 }), -- share/expires: rulings L09
		description = "Links up to 6 enemies and shares 15% of its damage to each of the others. Bosses are never linked; Brutes share half.",
	}),
	L10 = frozen({ -- 16000
		name = "Dusk Prism",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		relay = frozen({ every = 12, eclipseGap = 10 }),
		description = "Every 12s re-triggers the timer abilities of adjacent dice (Dome Veil at most once per 10s).",
	}),
	L11 = frozen({ -- 16000
		name = "Gate Vault",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		vault = frozen({ interest = 0.05, powerUpDiscount = 0.15 }), -- interest = dividend on MP earned per 2 s (rulings L11)
		description = "Pays 5% extra on the MP you earn, and Power Up costs 15% less.",
	}),
	M02 = frozen({ -- 8500
		name = "Dome Veil",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		eclipse = frozen({ every = 15, duration = 5, bonus = 0.5, bossBonus = 0.25 }),
		description = "Every 15s, all enemies take 1.5× damage (1.25× on bosses) for 5s.",
	}),
	S02 = frozen({ -- 19000
		name = "Doom Crown",
		rarity = "Secret",
		base = 30000,
		rate = 1.00,
		doom = frozen({ every = 15, pct = 0.10, bossPct = 0.025, cap = 50 }),
		description = "Every 15 hits deals 10% of current health to every enemy (2.5% on bosses).",
	}),
	-- Board-fill Legendaries (L03-L06, rules in Rules/NewDice/Ascended): a bonus that switches on when a row, a column or the
	-- whole 5 x 3 board is full. Past wave `from` each bonus also grows `perWave` per wave cleared, uncapped: together the four
	-- are the deck that keeps pace with the enemy HP curve out to wave 500 (tools/sim, decks in docs/NEW_DICE_L03_M05.md).
	-- Numbers are *tune*.
	L03 = frozen({ -- 16000
		name = "Beam Line",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		rowFill = frozen({ bonus = 0.40, from = 70, perWave = 0.018, speed = 0.15 }),
		description = "While its whole row is full, every die in that row deals +40% damage and attacks 15% faster.",
	}),
	L04 = frozen({ -- 16000
		name = "Sky Spire",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		colFill = frozen({ bonus = 1.00, from = 70, perWave = 0.031, speed = 0.15 }),
		description = "While its whole column is full, every die in that column attacks 15% faster and deals +100% damage to Brutes and Bosses.",
	}),
	L05 = frozen({ -- 15000
		name = "Rune Grid",
		rarity = "Legendary",
		base = 15000,
		rate = 1.00,
		boardFill = frozen({ bonus = 0.60, from = 70, perWave = 0.031, speed = 0.25 }),
		description = "While all 15 cells are full, every die you own deals +60% damage and attacks 25% faster.",
	}),
	L06 = frozen({ -- 15000
		name = "Shrine Gate",
		rarity = "Legendary",
		base = 15000,
		rate = 1.00,
		variety = frozen({ perType = 0.10, max = 5, from = 70, perWave = 0.0007, speedPerType = 0.04 }),
		description = "Every die you own deals +10% damage and attacks 4% faster for each different die type on your board (up to 5).",
	}),
	-- Boss Mythics (M03-M05): the effect fires when two of the die are merged together. Duel: a hit on the opponent's board; Co-op / Solo:
	-- a boon for your own. They drop from bosses at any wave, rarely (Balance.BossDieDrop), never from Roll.
	M03 = frozen({ -- 9000
		name = "Oath Chain",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		gavel = frozen({ locks = 2, lockFor = 5, coopBonus = 0.15, coopSpeed = 0.075, cap = 100 }),
		description = "Merge two Oath Chains: Duel locks 2 of the opponent's dice for 5s. Co-op / Solo: every Oath Chain merge gives ALL dice, teammates' too, +15% damage and +7.5% attack speed for the rest of the match (up to 100 merges).",
	}),
	M04 = frozen({ -- 9000
		name = "Trick Mask",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		harlequin = frozen({ dice = 2, coopPips = 2 }), -- coopPips: each lifted die gains 1..coopPips
		description = "Merge two Trick Masks: Duel knocks the opponent's 2 highest-pip dice down to a lower pip. Co-op: 2 random dice on your teammate's board gain 1-2 pips (Solo: on your own board).",
	}),
	M05 = frozen({ -- 9000
		name = "Hex Cleaver",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		marauder = frozen({ grunts = 6, coopMp = 2 }),
		description = "Merge two Hex Cleavers: Duel sends 6 Grunts into the opponent's lane. Co-op: pays 2 Summons' worth of MP.",
	}),
})

-- Released dice: ids moved from Pending to Types (art, Display + DiceAssets rows, rule in Rules/NewDice and a
-- DiceClasses scale exist). Append an id here to release a die; nothing else in this file changes.
local RELEASED = {
	"C08",
	"C09",
	"C10",
	"C11",
	"R06",
	"R07",
	"M02",
	"S02",
	"E11",
	"E12",
	"E13",
	"E14",
	"L07",
	"L08",
	"L09",
	"L10",
	"L11",
	"L03",
	"L04",
	"L05",
	"L06",
	"M03",
	"M04",
	"M05",
}
do
	local types, pending = table.clone(Dice.Types), table.clone(Dice.Pending)
	for _, id in RELEASED do
		types[id], pending[id] = pending[id], nil
	end
	Dice.Types, Dice.Pending = table.freeze(types), table.freeze(pending)
end

return table.freeze(Dice)
