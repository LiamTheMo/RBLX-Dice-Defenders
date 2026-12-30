-- Dice.Deck is the starter deck (docs/DICE_CATALOG.md Common table); a match plays
-- the profile's own Deck. The 76-die roster (docs/DICE_ROSTER_V3.md) is the single list: ids C01-C20, R01-R16, E01-E12, L01-L08,
-- M01-M06, S01-S04, one `world` tag each (1 Rift Dungeon, 2 Infinite Rooms, 3 Spiral Town, 4 Cursed School). A die carried over
-- from the old roster keeps that die's numbers and rule table; every other die is a PLAIN attack (base x rate, no perk fields).
-- Abilities and every line of text live in Shared/Movesets (docs/MOVESET_AUTHORING.md); `description` is filled from there below.
-- Stats follow docs/DICE_REBALANCE_PROPOSAL.md: per-pip DPS (base x shots x rate) is
-- ~150 Common / ~580 Rare / ~3100 Epic / ~17000 Legendary / ~26000 Mythic / ~42000 Secret at level 1; Progression.DamageMul
-- makes every die x6 at its top level. Data-driven perks:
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
--   mirror {under}      on summon/merge the die takes the highest pip count on the board minus `under`
--   pull {every, count, back, bossSlow, bossSlowFor}  timer: pulls enemies back along the path
--   rift {...}          Chrono timer: slow rift, every Nth also rewinds (docs/DICE_REBALANCE_PROPOSAL.md)
--   forge {every, gap}  merges next to this die keep the dragged die's type; every Nth also spawns a free die
--   pierce              shots also hit the next `pierce` enemies behind the target
--   wyrmfire {every, duration, pct, bossPct}  timer: lane-wide % max-HP burn
--   aura                {base, perPip, perTier}: attack-speed bonus (fraction) to the 4 orthogonal neighbours,
--                       base + perPip x (pip - 1) + perTier x (tier - 1); a die's total is capped by Balance.AuraCap
--   singularity         Astral: with exactly one on the board, x damage and a crit chance
local Shared = game:GetService("ReplicatedStorage").Shared
local Movesets = require(Shared.Movesets)
local PipText = require(Shared.PipText)

local Dice = {}

Dice.Deck = table.freeze({ "C01", "C02", "C03", "C04", "C05" })

-- Bag display: how a die picks its target unless its entry sets `targeting`. Every die is "Front" for now.
Dice.DefaultTargeting = "Front"

local function frozen(t)
	return table.freeze(t)
end

Dice.Types = table.freeze({
	C01 = frozen({
		name = "Jouha",
		rarity = "Common",
		world = 1,
		base = 150,
		rate = 1.00,
		vsKind = frozen({ Grunt = 1.05 }),
	}),
	C02 = frozen({
		name = "E-Rank Jino",
		rarity = "Common",
		world = 1,
		base = 85,
		rate = 1.75,
		procEvery = 6,
		procFlat = 75,
	}),
	C03 = frozen({
		name = "Tonkuma",
		rarity = "Common",
		world = 1,
		base = 285,
		rate = 0.55,
		vsArmored = 1.12,
	}),
	C04 = frozen({
		name = "Kesako",
		rarity = "Common",
		world = 1,
		base = 65,
		rate = 0.95,
		shots = 2,
	}),
	C05 = frozen({
		name = "Tai-Gyo",
		rarity = "Common",
		world = 1,
		base = 210,
		rate = 0.72,
		targeting = "Strongest",
	}),
	C06 = frozen({
		name = "Giryo",
		rarity = "Common",
		world = 2,
		base = 135,
		rate = 1.00,
		slow = 0.15,
		slowDuration = 1.5,
	}),
	C07 = frozen({
		name = "Zanitzu",
		rarity = "Common",
		world = 2,
		base = 115,
		rate = 1.15,
		chainEvery = 4,
		chainCount = 2,
		chainMul = 0.7,
	}),
	C08 = frozen({
		name = "Inasuki",
		rarity = "Common",
		world = 2,
		base = 75,
		shots = 2,
		spread = true,
		rate = 1.00,
	}),
	C09 = frozen({
		name = "Kesugo",
		rarity = "Common",
		world = 2,
		base = 150,
		rate = 1.00,
	}),
	C10 = frozen({
		name = "Matsury",
		rarity = "Common",
		world = 2,
		base = 110,
		cascade = frozen({ 1.0, 0.4 }),
		rate = 1.00,
	}),
	C11 = frozen({
		name = "Turbo Gram",
		rarity = "Common",
		world = 3,
		base = 150,
		rate = 1.00,
	}),
	C12 = frozen({
		name = "Mamu",
		rarity = "Common",
		world = 3,
		base = 150,
		rate = 1.00,
	}),
	C13 = frozen({
		name = "Saika",
		rarity = "Common",
		world = 3,
		base = 130,
		rate = 1.00,
	}),
	C14 = frozen({
		name = "Turbo Niko",
		rarity = "Common",
		world = 3,
		base = 273,
		rate = 0.55,
		vsKind = frozen({ Brute = 1.6, Boss = 1.6 }),
	}),
	C15 = frozen({
		name = "Kindo",
		rarity = "Common",
		world = 3,
		base = 150,
		rate = 1.00,
		wager = frozen({ min = 0.4, max = 2.6, skew = 8 / 3 }), -- mult = min + (max - min) * u^skew, mean 1.0
	}),
	C16 = frozen({
		name = "Yajo",
		rarity = "Common",
		world = 4,
		base = 120,
		rate = 1.00,
	}),
	C17 = frozen({
		name = "Inamaky",
		rarity = "Common",
		world = 4,
		base = 115,
		rate = 1.00,
	}),
	C18 = frozen({
		name = "Mekki",
		rarity = "Common",
		world = 4,
		base = 110,
		cascade = frozen({ 1.0, 0.3, 0.15 }),
		rate = 1.00,
	}),
	C19 = frozen({
		name = "Shakko",
		rarity = "Common",
		world = 4,
		base = 120,
		rate = 1.00,
	}),
	C20 = frozen({
		name = "Nabaru",
		rarity = "Common",
		world = 4,
		base = 150,
		rate = 1.00,
	}),
	C21 = frozen({
		name = "Clay Scribe",
		rarity = "Common",
		world = 1,
		base = 150,
		rate = 1.00,
	}),
	C22 = frozen({
		name = "Reed Boatman",
		rarity = "Common",
		world = 1,
		base = 150,
		rate = 1.00,
	}),
	R01 = frozen({
		name = "Go Gunho",
		rarity = "Rare",
		world = 1,
		base = 500,
		rate = 1.00,
		mark = frozen({ perStack = 0.08, maxStacks = 3, bossMul = 0.5 }),
	}),
	R02 = frozen({
		name = "Yoo Janhu",
		rarity = "Rare",
		world = 1,
		base = 500,
		rate = 1.00,
		killMp = 0.25,
	}),
	R03 = frozen({
		name = "Mini Borru",
		rarity = "Rare",
		world = 1,
		base = 500,
		rate = 1.00,
		chainEvery = 3,
		chainCount = 1,
		chainMul = 0.6,
	}),
	R04 = frozen({
		name = "Carberos",
		rarity = "Rare",
		world = 1,
		base = 185,
		rate = 1.15,
		shots = 3,
		spread = true,
	}),
	R05 = frozen({
		name = "Maichiru",
		rarity = "Rare",
		world = 2,
		base = 620,
		rate = 1.00,
		slow = 0.25,
		slowDuration = 2.5,
		slowChance = 0.20,
		freezeEvery = 6,
		freezeFor = 1,
	}),
	R06 = frozen({
		name = "Shanobo",
		rarity = "Rare",
		world = 2,
		base = 560,
		rate = 0.85,
		poison = frozen({ dps = 75, duration = 4, maxStacks = 4 }),
	}),
	R07 = frozen({
		name = "Tengar",
		rarity = "Rare",
		world = 2,
		base = 710,
		rate = 0.85,
	}),
	R08 = frozen({
		name = "Nazuka",
		rarity = "Rare",
		world = 2,
		base = 500,
		slow = 0.10,
		slowDuration = 1.5,
		rate = 1.00,
	}),
	R09 = frozen({
		name = "Eiru",
		rarity = "Rare",
		world = 3,
		base = 500,
		rate = 1.00,
	}),
	R10 = frozen({
		name = "Jejo",
		rarity = "Rare",
		world = 3,
		base = 500,
		rate = 1.00,
	}),
	R11 = frozen({
		name = "Ren Sawa",
		rarity = "Rare",
		world = 3,
		base = 500,
		rate = 1.00,
	}),
	R12 = frozen({
		name = "Zuumo",
		rarity = "Rare",
		world = 3,
		base = 500,
		rate = 1.00,
	}),
	R13 = frozen({
		name = "Chazo",
		rarity = "Rare",
		world = 4,
		base = 280,
		rate = 1.00,
	}),
	R14 = frozen({
		name = "Ijachy",
		rarity = "Rare",
		world = 4,
		base = 250,
		rate = 1.00,
	}),
	R15 = frozen({
		name = "Tadoh",
		rarity = "Rare",
		world = 4,
		base = 340,
		rate = 1.00,
	}),
	R16 = frozen({
		name = "Mei Mou",
		rarity = "Rare",
		world = 4,
		base = 700,
		rate = 0.80,
	}),
	R17 = frozen({
		name = "Temple Lion",
		rarity = "Rare",
		world = 1,
		base = 560,
		rate = 1.00,
	}),
	R18 = frozen({
		name = "Scorpion Man",
		rarity = "Rare",
		world = 1,
		base = 580,
		rate = 1.00,
	}),
	E01 = frozen({
		name = "Balion",
		rarity = "Epic",
		world = 1,
		base = 3100,
		rate = 1.00,
		mirror = frozen({ under = 2 }),
	}),
	E02 = frozen({
		name = "Arkitex",
		rarity = "Epic",
		world = 1,
		base = 3700,
		rate = 0.75,
		vsArmored = 1.25,
	}),
	E03 = frozen({
		name = "Berukka",
		rarity = "Epic",
		world = 1,
		base = 2800,
		rate = 1.00,
		slow = 0.2,
		slowDuration = 1.5,
	}),
	E04 = frozen({
		name = "Rangoko",
		rarity = "Epic",
		world = 2,
		base = 3950,
		rate = 0.75,
		burn = frozen({ dps = 375, duration = 3 }),
		detonate = frozen({ every = 6, radius = 10 }),
	}),
	E05 = frozen({
		name = "Gyamai",
		rarity = "Epic",
		world = 2,
		base = 2800,
		cascade = frozen({ 1.0, 0.3 }),
		rate = 1.00,
	}),
	E06 = frozen({
		name = "Sonemo",
		rarity = "Epic",
		world = 2,
		base = 1000,
		shots = 3,
		spread = true,
		rate = 1.00,
	}),
	E07 = frozen({
		name = "Ayosei",
		rarity = "Epic",
		world = 3,
		base = 4600,
		rate = 0.70,
		pull = frozen({ every = 7, count = 5, back = 0.12, bossSlow = 0.35, bossSlowFor = 1.5 }),
	}),
	E08 = frozen({
		name = "Beetavin",
		rarity = "Epic",
		world = 3,
		base = 2800,
		rate = 1.00,
	}),
	E09 = frozen({
		name = "Mr. Shrumpy",
		rarity = "Epic",
		world = 3,
		base = 7280,
		rate = 0.40,
	}),
	E10 = frozen({
		name = "Magumo",
		rarity = "Epic",
		world = 4,
		base = 2600,
		rate = 1.00,
	}),
	E11 = frozen({
		name = "Mohido",
		rarity = "Epic",
		world = 4,
		base = 2800,
		rate = 1.00,
		pctHit = frozen({ every = 4, pct = 0.05, bossMul = 0.25, cap = 12 }), -- cap: chunk <= 12 x the base hit, any enemy (tune)
	}),
	E12 = frozen({
		name = "Itodory",
		rarity = "Epic",
		world = 4,
		base = 2000,
		rate = 1.00,
	}),
	E13 = frozen({
		name = "Cedar Cutter",
		rarity = "Epic",
		world = 1,
		base = 3000,
		rate = 1.00,
	}),
	E14 = frozen({
		name = "Storm Bird",
		rarity = "Epic",
		world = 1,
		base = 3100,
		rate = 1.00,
	}),
	L01 = frozen({
		name = "Borru",
		rarity = "Legendary",
		world = 1,
		base = 16000,
		rate = 1.00,
		targeting = "Strongest",
	}),
	L02 = frozen({
		name = "Kargolan",
		rarity = "Legendary",
		world = 1,
		base = 15000,
		rate = 1.00,
	}),
	L03 = frozen({
		name = "Kakushido",
		rarity = "Legendary",
		world = 2,
		base = 16000,
		rate = 1.00,
	}),
	L04 = frozen({
		name = "Anmo",
		rarity = "Legendary",
		world = 2,
		base = 16000,
		rate = 1.00,
		rowFill = frozen({ bonus = 0.40, from = 70, perWave = 0.018, speed = 0.15 }),
	}),
	L05 = frozen({
		name = "Vemora",
		rarity = "Legendary",
		world = 3,
		base = 16000,
		rate = 1.00,
	}),
	L06 = frozen({
		name = "Raikashi",
		rarity = "Legendary",
		world = 3,
		base = 17000,
		rate = 1.00,
	}),
	L07 = frozen({
		name = "Kanjako",
		rarity = "Legendary",
		world = 4,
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
	}),
	L08 = frozen({
		name = "Mahuragu",
		rarity = "Legendary",
		world = 4,
		base = 22000,
		rate = 0.75,
	}),
	L09 = frozen({
		name = "Hagurama",
		rarity = "Legendary",
		world = 4,
		base = 21000,
		rate = 0.90,
	}),
	L10 = frozen({
		name = "Tsakuma",
		rarity = "Legendary",
		world = 4,
		base = 22000,
		rate = 0.85,
	}),
	L11 = frozen({
		name = "Neoyo",
		rarity = "Legendary",
		world = 4,
		base = 18000,
		rate = 1.20,
	}),
	L12 = frozen({
		name = "Mechumaro",
		rarity = "Legendary",
		world = 4,
		base = 20000,
		rate = 1.00,
	}),
	L13 = frozen({
		name = "Dogan",
		rarity = "Legendary",
		world = 4,
		base = 19000,
		rate = 1.10,
	}),
	L14 = frozen({
		name = "Humbaba",
		rarity = "Legendary",
		world = 1,
		base = 18000,
		rate = 1.00,
	}),
	L15 = frozen({
		name = "Lamassu",
		rarity = "Legendary",
		world = 1,
		base = 17000,
		rate = 1.00,
	}),
	M01 = frozen({
		name = "Komysh",
		rarity = "Mythic",
		world = 1,
		base = 28000,
		rate = 1.00,
	}),
	M02 = frozen({
		name = "Tenjiru",
		rarity = "Mythic",
		world = 2,
		base = 30000,
		rate = 1.00,
	}),
	M03 = frozen({
		name = "Okoron",
		rarity = "Mythic",
		world = 3,
		base = 26000,
		rate = 1.00,
	}),
	M04 = frozen({
		name = "Gajou",
		rarity = "Mythic",
		world = 4,
		base = 26000,
		rate = 0.80,
		singularity = frozen({ damage = 10, speed = 1, critChance = 10, critDamage = 2 }),
	}),
	M05 = frozen({
		name = "Hasoko",
		rarity = "Mythic",
		world = 3,
		base = 24000,
		rate = 1.00,
		joker = true, -- Rules/Board.CheckCopy: turns into the die it is dragged onto (or that is dragged onto it)
	}),
	M06 = frozen({
		name = "Honamy",
		rarity = "Mythic",
		world = 3,
		base = 24000,
		rate = 1.00,
	}),
	M07 = frozen({
		name = "Tajii",
		rarity = "Mythic",
		world = 4,
		base = 30000,
		rate = 1.00,
		targeting = "Strongest",
	}),
	M08 = frozen({
		name = "Gatoh",
		rarity = "Mythic",
		world = 4,
		base = 27000,
		rate = 1.00,
	}),
	M09 = frozen({
		name = "Nonamin",
		rarity = "Mythic",
		world = 4,
		base = 28000,
		rate = 1.05,
	}),
	M10 = frozen({
		name = "Gugalanna",
		rarity = "Mythic",
		world = 1,
		base = 28000,
		rate = 1.00,
	}),
	M11 = frozen({
		name = "Shamash",
		rarity = "Mythic",
		world = 1,
		base = 27000,
		rate = 1.00,
	}),
	S01 = frozen({
		name = "Sarpon",
		rarity = "Secret",
		world = 3,
		base = 48000,
		rate = 0.80,
	}),
	S02 = frozen({
		name = "Sokuno",
		rarity = "Secret",
		world = 4,
		base = 38000,
		rate = 1.00,
	}),
	S03 = frozen({
		name = "Monarch Jino",
		rarity = "Secret",
		world = 1,
		base = 45000,
		rate = 1.00,
	}),
	S04 = frozen({
		name = "Agrys",
		rarity = "Secret",
		world = 1,
		base = 45000,
		rate = 1.00,
	}),
	S05 = frozen({
		name = "Yotta",
		rarity = "Secret",
		world = 4,
		base = 46000,
		rate = 1.00,
	}),
	S06 = frozen({
		name = "Jagu",
		rarity = "Secret",
		world = 4,
		base = 44000,
		rate = 1.00,
	}),
	S07 = frozen({
		name = "True Mohido",
		rarity = "Secret",
		world = 4,
		base = 42000,
		rate = 1.00,
		sews = true, -- Rules/Board.Sew
	}),
	S08 = frozen({
		name = "King Gilga",
		rarity = "Secret",
		world = 1,
		base = 46000,
		rate = 1.00,
	}),
	S09 = frozen({
		name = "Ashtara",
		rarity = "Secret",
		world = 1,
		base = 45000,
		rate = 1.00,
	}),
	S10 = frozen({
		name = "Enkiru",
		rarity = "Secret",
		world = 1,
		base = 46000,
		rate = 1.00,
	}),
	S11 = frozen({
		name = "Ereshka",
		rarity = "Secret",
		world = 1,
		base = 45000,
		rate = 1.00,
	}),
	S12 = frozen({ -- Exclusive: only the last level of the Odyssey Pass gives it
		name = "Tiamat",
		rarity = "Exclusive",
		world = 1,
		base = 34000,
		rate = 1.00,
	}),
})

-- Retired dice: the old roster's dice whose ability did NOT move to a new die (docs/DICE_ROSTER_V3.md section 3), under the tombstone id
-- "X<oldId>". They are never in Types (not rollable, not grantable, no art); they only keep their rule tables so the engine specs of the
-- mechanics still in Rules/NewDice keep running: a spec with `-- @release XL02 XM03` (tests/luau/run.py) adds those entries to Types for
-- its bundle only. Delete an entry together with the rule code and specs it feeds.
Dice.Pending = table.freeze({
	XC10 = frozen({ -- was C10
		name = "Spirit Rope",
		rarity = "Common",
		base = 130,
		rate = 1.00,
		root = frozen({ chance = 0.08, duration = 1.5, oncePerEnemy = true }),
		description = "Hits have a small chance to root a normal enemy for 1.5s, once per enemy.",
	}),
	XC11 = frozen({ -- was C11
		name = "Ember Burst",
		rarity = "Common",
		base = 145,
		rate = 1.00,
		splash = frozen({ radius = 8, mul = 0.5 }),
		description = "Hits splash enemies within 8 studs for 50% of the damage.",
	}),
	XE12 = frozen({ -- was E12
		name = "Spirit Knot",
		rarity = "Epic",
		base = 2900,
		rate = 1.00,
		tether = frozen({ count = 3, share = 0.3 }),
		description = "Marks 3 enemies; damage dealt to one is shared with the others at 30%.",
	}),
	XE13 = frozen({ -- was E13
		name = "Curse Coin",
		rarity = "Epic",
		base = 2900,
		rate = 1.00,
		mint = frozen({ every = 10, mp = 10, maxPerBoard = 3 }),
		description = "Pays MP on a timer. At most 3 Curse Coins per board.",
	}),
	XE14 = frozen({ -- was E14
		name = "Psi Zap",
		rarity = "Epic",
		base = 2700,
		rate = 1.00,
		surge = frozen({ every = 8, duration = 6, speed = 0.5 }),
		description = "Every 8s a random die on the board gets +50% attack speed for 6s.",
	}),
	XL02 = frozen({ -- was L02
		name = "Spiral Gear",
		rarity = "Legendary",
		base = 25500,
		rate = 0.75,
		forge = frozen({ every = 4, gap = 5 }),
		description = "Merges next to Spiral Gear keep the dragged die's type. Every few merges also spawn a free pip-1 die.",
	}),
	XL04 = frozen({ -- was L04
		name = "Sky Spire",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		colFill = frozen({ bonus = 1.00, from = 70, perWave = 0.031, speed = 0.15 }),
		description = "While its whole column is full, every die in that column attacks 15% faster and deals +100% damage to Brutes and Bosses.",
	}),
	XL05 = frozen({ -- was L05
		name = "Rune Grid",
		rarity = "Legendary",
		base = 15000,
		rate = 1.00,
		boardFill = frozen({ bonus = 0.60, from = 70, perWave = 0.031, speed = 0.25 }),
		description = "While all 15 cells are full, every die you own deals +60% damage and attacks 25% faster.",
	}),
	XL06 = frozen({ -- was L06
		name = "Shrine Gate",
		rarity = "Legendary",
		base = 15000,
		rate = 1.00,
		variety = frozen({ perType = 0.10, max = 5, from = 70, perWave = 0.0007, speedPerType = 0.04 }),
		description = "Every die you own deals +10% damage and attacks 4% faster for each different die type on your board (up to 5).",
	}),
	XL07 = frozen({ -- was L07
		name = "Rank Break",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		pctHit = frozen({ every = 5, pct = 0.02, bossPct = 0.005 }), -- capped at 30 x the hit by Legendaries.SUNDER_CAP (tune)
		description = "Every 5th hit deals 2% of the enemy's current health (0.5% on bosses).",
	}),
	XL08 = frozen({ -- was L08
		name = "Bamboo",
		rarity = "Legendary",
		base = 13000,
		rate = 1.00,
		growth = frozen({ perWave = 0.02, max = 2.0 }),
		description = "+2% damage for every wave cleared this match, up to +200%.",
	}),
	XL09 = frozen({ -- was L09
		name = "Orb Web",
		rarity = "Legendary",
		base = 17000,
		rate = 1.00,
		link = frozen({ count = 6, bossLinked = false, bruteShare = 0.5, share = 0.15, expires = 5 }), -- share/expires: rulings L09
		description = "Links up to 6 enemies and shares 15% of its damage to each of the others. Bosses are never linked; Brutes share half.",
	}),
	XL10 = frozen({ -- was L10
		name = "Dusk Prism",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		relay = frozen({ every = 12, eclipseGap = 10 }),
		description = "Every 12s re-triggers the timer abilities of adjacent dice (Dome Veil at most once per 10s).",
	}),
	XL11 = frozen({ -- was L11
		name = "Gate Vault",
		rarity = "Legendary",
		base = 16000,
		rate = 1.00,
		vault = frozen({ interest = 0.05, powerUpDiscount = 0.15 }), -- interest = dividend on MP earned per 2 s (rulings L11)
		description = "Pays 5% extra on the MP you earn, and Power Up costs 15% less.",
	}),
	XM02 = frozen({ -- was M02
		name = "Dome Veil",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		eclipse = frozen({ every = 15, duration = 5, bonus = 0.5, bossBonus = 0.25 }),
		description = "Every 15s, all enemies take 1.5× damage (1.25× on bosses) for 5s.",
	}),
	XM03 = frozen({ -- was M03
		name = "Oath Chain",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		gavel = frozen({ locks = 2, lockFor = 5, coopBonus = 0.15, coopSpeed = 0.075, cap = 100 }),
		description = "Merge two Oath Chains: Duel locks 2 of the opponent's dice for 5s. Co-op / Solo: every Oath Chain merge gives ALL dice, teammates' too, +15% damage and +7.5% attack speed for the rest of the match (up to 100 merges).",
	}),
	XM04 = frozen({ -- was M04
		name = "Trick Mask",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		harlequin = frozen({ dice = 2, coopPips = 2 }), -- coopPips: each lifted die gains 1..coopPips
		description = "Merge two Trick Masks: Duel knocks the opponent's 2 highest-pip dice down to a lower pip. Co-op: 2 random dice on your teammate's board gain 1-2 pips (Solo: on your own board).",
	}),
	XM05 = frozen({ -- was M05
		name = "Hex Cleaver",
		rarity = "Mythic",
		base = 21000,
		rate = 1.00,
		marauder = frozen({ grunts = 6, coopMp = 2 }),
		description = "Merge two Hex Cleavers: Duel sends 6 Grunts into the opponent's lane. Co-op: pays 2 Summons' worth of MP.",
	}),
	XR02 = frozen({ -- was R02
		name = "Moon Slash",
		rarity = "Rare",
		base = 620,
		rate = 0.90,
		cascade = frozen({ 0.9, 0.4, 0.2 }),
		description = "Every hit strikes the front enemy for 90% of its damage, the enemy behind it for 40% and a third for 20%.",
	}),
	XR05 = frozen({ -- was R05
		name = "Lantern",
		rarity = "Rare",
		base = 710,
		rate = 0.85,
		aura = frozen({ base = 0.06, perPip = 0.01, perTier = 0.01 }),
		description = "Boosts the attack speed of the dice next to it by 6%, up and down and side to side.",
	}),
	XS01 = frozen({ -- was S01
		name = "Dawn Form",
		rarity = "Secret",
		base = 37500,
		rate = 0.80,
		pierce = 5,
		wyrmfire = frozen({ every = 10, duration = 5, pct = 0.02, bossPct = 0.01 }),
		description = "Shots pierce 5 enemies. Every 10s Wyrmfire burns the whole lane for 2% of max health per second for 5s (bosses 1%).",
	}),
	XS02 = frozen({ -- was S02
		name = "Doom Crown",
		rarity = "Secret",
		base = 30000,
		rate = 1.00,
		doom = frozen({ every = 15, pct = 0.10, bossPct = 0.025, cap = 50 }),
		description = "Every 15 hits deals 10% of current health to every enemy (2.5% on bosses).",
	}),
})

local RELEASED = {}
do
	local types, pending = table.clone(Dice.Types), table.clone(Dice.Pending)
	for _, id in RELEASED do
		types[id], pending[id] = pending[id], nil
	end
	for id, def in Movesets.Dice do -- the card text is the die's HIT line
		if types[id] then
			local t = table.clone(types[id])
			t.description = PipText.render(def.hit.txt, def.hit)
			types[id] = table.freeze(t)
		end
	end
	Dice.Types, Dice.Pending = table.freeze(types), table.freeze(pending)
end

return table.freeze(Dice)
