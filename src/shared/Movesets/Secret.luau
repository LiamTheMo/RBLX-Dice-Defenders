-- Secret dice kits (data only; slots and vocabulary: Movesets/init and docs/MOVESET_AUTHORING.md).
return {
	S01 = {
		hit = { txt = "Beam deals 100% damage, pulls enemies back {x1.fx1.frac:pct}." },
		extra = { { id = "tug", on = "Hit", effects = { { fx = "Pull", frac = 0.05, bossMul = 0.2, gap = 3 } } } },
		skill = {
			id = "lift",
			on = "Nth",
			every = 8,
			txt = "Every {every:ord} hit throws an enemy back {fx1.frac:pct}, +{fx2.mul:pct} damage.",
			effects = { { fx = "Pull", frac = 0.3, bossMul = 0 }, { fx = "Dmg", shape = "Target", mul = 3 } },
		},
		merge = {
			id = "beam",
			name = "Abduction",
			txt = "Drags all enemies back {fx2.frac:pct}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.4, perPip = "dmg" },
				{ fx = "Pull", frac = 0.15, bossMul = 0.1, to = "victims" },
			},
		},
		ult = {
			id = "abduct",
			txt = "Mothership: all enemies freeze {fx1.secs:secs}, {fx2.mul:pct} damage.",
			effects = {
				{ fx = "Freeze", secs = 2.5, bossSlow = 0.5, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 7 },
			},
		},
		evo1 = {
			id = "armada",
			on = "Hit",
			txt = "Each hit: {fx1.count} small UFOs shoot too, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.5 } },
		},
		evo2 = {
			id = "descent",
			on = "Hit",
			txt = "Each hit also hits all enemies for {fx1.mul:pct}.",
			effects = { { fx = "Dmg", shape = "All", mul = 0.25 } },
		},
	},
	S02 = {
		hit = { txt = "Cuts 3 enemies: 100%, then {x1.fx2.mul:pct}. They bleed." },
		extra = {
			{
				id = "volley",
				on = "Hit",
				effects = {
					{ fx = "Bleed", dps = 0.1, secs = 3 },
					{ fx = "Dmg", shape = "Behind", count = 2, mul = 0.4 },
					{ fx = "Bleed", dps = 0.1, secs = 3, to = "victims" },
				},
			},
		},
		skill = {
			id = "cleave",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit cuts {fx1.pct:pct} of enemy health.",
			effects = {
				{ fx = "PctCur", shape = "Target", pct = 0.08, bossMul = 0.25 },
				{ fx = "Dmg", shape = "Target", mul = 1.5 },
			},
		},
		merge = {
			id = "arrow",
			name = "Fire Arrow",
			txt = "Explodes on the {fx1.count} toughest enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Strong", count = 4, spread = true, mul = 9, perPip = "dmg" } },
		},
		ult = {
			id = "shrine",
			txt = "Shrine slashes all: {fx1.mul:pct} damage, then {fx2.dps:pct}/s for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 5 },
				{ fx = "Zone", at = "Front", radius = 20, dps = 0.8, secs = 6 },
			},
		},
		evo1 = {
			id = "wide",
			on = "Hit",
			txt = "Each hit cuts {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 4, mul = 0.5 } },
		},
		evo2 = {
			id = "twin",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: slashes all enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 6 } },
		},
	},
	S03 = {
		hit = { txt = "Shadow bolts deal 100% damage." },
		skill = {
			id = "drain",
			on = "Nth",
			every = 10,
			txt = "Every {every:ord} hit: all enemies lose {fx1.pct:pct} health.",
			effects = {
				{ fx = "PctCur", shape = "All", pct = 0.1, bossMul = 0.25 },
				{ fx = "Dmg", shape = "All", mul = 0.8 },
			},
		},
		merge = {
			id = "reckon",
			name = "Shadow Army",
			txt = "Shadows strike all enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "All", mul = 3.4, perPip = "dmg" } },
		},
		ult = {
			id = "muster",
			txt = "Arise! {fx2.mul:pct} damage, fallen enemies fight for {fx1.secs:secs}.",
			effects = { { fx = "Arise", secs = 11 }, { fx = "Dmg", shape = "All", mul = 6 } },
		},
		extra = {
			{ id = "march", on = "KillA", window = "arise", effects = { { fx = "ShadowHit", share = 0.3 } } },
		},
		bond = {
			id = "sovereign",
			when = { With = "S04" },
			dmg = 0.6,
			spd = 0.3,
			txt = "With Agrys: +{dmg:pct} damage, +{spd:pct} attack speed.",
		},
		evo1 = {
			id = "seize",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: {fx1.mul:pct} to the toughest, {fx2.mul:pct} to all.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 9 }, { fx = "Dmg", shape = "All", mul = 1.5 } },
		},
		evo2 = {
			id = "chainbolt",
			on = "Nth",
			every = 3,
			txt = "Every {every:ord} bolt bounces to {fx1.count} enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Chain", count = 4, mul = 1.8 } },
		},
	},
	S04 = {
		meters = { oath = { max = 8 } },
		hit = { txt = "Cuts 3 enemies: 100%, then {x1.fx1.mul:pct} damage." },
		extra = {
			{ id = "slash", on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.4 } } },
			{ id = "bladeoath", on = "Kill", effects = { { fx = "Charge", key = "oath", add = 1 } } }, -- the floating blades
		},
		skill = {
			id = "flyingblade",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} hit: sword bounces to {fx1.count} enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Chain", count = 4, mul = 1.4 } },
		},
		merge = {
			id = "bladestorm",
			name = "Sword Storm",
			txt = "Swords hit {fx1.count} random enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 8, mul = 5, perPip = "dmg" } },
		},
		ult = {
			id = "crimsonvow",
			txt = "Slashes the toughest enemy: {fx1.mul:pct} damage, +{fx1.perMul:pct} per kill.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 22, perKey = "oath", perMul = 0.5, spend = "oath" } },
		},
		bond = {
			id = "fealty",
			when = { With = "S03" },
			dmg = 0.6,
			spd = 0.3,
			txt = "With Monarch Jino: +{dmg:pct} damage, +{spd:pct} attack speed.",
		},
		evo1 = {
			id = "swornblades",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit: {fx1.count} swords strike, {fx1.mul:pct} damage each.",
			effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 1.1 } },
		},
		evo2 = {
			id = "second",
			on = "Hit",
			txt = "Each slash hits again for {fx1.mul:pct} damage.",
			effects = { { fx = "Repeat", mul = 0.8 } },
		},
	},
	S05 = {
		hit = { txt = "Sworn blade deals 100% damage." },
		skill = {
			id = "claw",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit: Rikka claws the toughest, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 3 } },
		},
		merge = {
			id = "purelove",
			name = "Pure Love",
			txt = "Love beam hits all enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "All", mul = 3.6, perPip = "dmg" } },
		},
		ult = {
			id = "queen",
			txt = "Rikka arrives: all dice +{fx1.add:pct} damage for {fx1.secs:secs}.",
			effects = { { fx = "Emp", who = "All", add = 0.8, secs = 10 }, { fx = "Dmg", shape = "Strong", mul = 10 } },
		},
		bond = {
			id = "bond",
			when = { With = "M07" },
			dmg = 0.8,
			spd = 0.4,
			txt = "With Tajii: +{dmg:pct} damage, +{spd:pct} attack speed.",
		},
		evo1 = {
			id = "blades",
			on = "Nth",
			every = 3,
			txt = "Every {every:ord} hit: {fx1.count} blades strike, {fx1.mul:pct} damage each.",
			effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.9 } },
		},
		evo2 = {
			id = "vowfield",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: {fx1.mul:pct} to all enemies, +{fx2.amount:pct} damage taken.",
			effects = { { fx = "Dmg", shape = "All", mul = 5 }, { fx = "Weak", amount = 0.25, secs = 5, to = "all" } },
		},
	},
	S06 = {
		hit = { txt = "Lava burns enemies: {x1.fx1.dps:pct} damage/s for {x1.fx1.secs:secs}." },
		extra = { { id = "lava", on = "Hit", effects = { { fx = "Burn", dps = 0.3, secs = 5 } } } },
		skill = {
			id = "vents",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit: lava pool, {fx1.dps:pct} damage/s for {fx1.secs:secs}.",
			effects = { { fx = "Zone", at = "Front", radius = 10, dps = 0.7, secs = 4, slow = 0.2 } },
		},
		merge = {
			id = "beetles",
			name = "Volcano",
			txt = "Erupts under all enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} burn.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.6, perPip = "dmg" },
				{ fx = "Burn", dps = 0.4, secs = 5, to = "victims", perPip = "dmg" },
			},
		},
		ult = {
			id = "skyfall",
			txt = "Giant meteor hits all enemies: {fx1.mul:pct} damage, {fx2.secs:secs} burn.",
			effects = { { fx = "Dmg", shape = "All", mul = 8 }, { fx = "Burn", dps = 0.6, secs = 6, to = "all" } },
		},
		bond = {
			id = "overheat",
			when = { With = "M09" },
			who = "All",
			dmg = 0.6,
			txt = "With Nonamin: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "eruption",
			on = "Cd",
			every = 7,
			txt = "Every {every:secs}: erupts on all enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 2.5 }, { fx = "Burn", dps = 0.4, secs = 5, to = "all" } },
		},
		evo2 = {
			id = "crater",
			on = "Cd",
			every = 9,
			txt = "Every {every:secs}: {fx1.mul:pct} to all enemies, +{fx2.amount:pct} damage taken.",
			effects = { { fx = "Dmg", shape = "All", mul = 6 }, { fx = "Weak", amount = 0.25, secs = 6, to = "all" } },
		},
	},
	S07 = {
		sews = { 2, 3, 4 },
		hit = { txt = "Stitched fists deal 100% damage." },
		extra = { { id = "seams", on = "Passive", per = "Sewn", max = 4, dmg = 0.25 } },
		skill = {
			id = "stitch",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit stuns {fx1.count} random enemies {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = {
				{ fx = "Dmg", shape = "Rand", count = 3, mul = 1.1 },
				{ fx = "Stun", secs = 1, to = "victims" },
			},
		},
		merge = { name = "Sew", txt = "Absorbs any other same-pip die: its powers, +25% damage." }, -- Config/Dice `sews`, Board.Sew
		ult = {
			id = "unravel",
			txt = "Soul blast: {fx1.mul:pct} to all enemies, +{fx2.amount:pct} damage taken.",
			effects = { { fx = "Dmg", shape = "All", mul = 7 }, { fx = "Weak", amount = 0.25, secs = 6, to = "all" } },
		},
		evo1 = {
			id = "crown",
			on = "Nth",
			every = 3,
			txt = "Holds 3 dice. Every {every:ord} hit: {fx1.count} needles, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.9 } },
		},
		evo2 = {
			id = "masterpiece",
			on = "Cd",
			every = 7,
			txt = "Holds 4 dice. Every {every:secs}: {fx1.mul:pct} damage to all.",
			effects = { { fx = "Dmg", shape = "All", mul = 4 } },
		},
	},
}
