-- Rare dice kits (data only; slots and vocabulary: Movesets/init and docs/MOVESET_AUTHORING.md).
return {
	R01 = {
		hit = { txt = "Each hit: enemy takes +8% damage, stacks 3 times." },
		skill = {
			id = "pass",
			on = "Hit",
			txt = "Finishes enemies below {fx1.pct:pct} health.",
			effects = { { fx = "Exec", shape = "Target", pct = 0.1 } },
		},
		merge = {
			id = "judgement",
			name = "Judgement",
			txt = "Hits the toughest enemy: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 17, perPip = "dmg" } },
		},
	},
	R02 = {
		hit = { txt = "Its kills pay +25% MP." },
		skill = {
			id = "stipend",
			on = "Wave",
			txt = "Pays {fx1.cost:pct} of a summon every wave.",
			effects = { { fx = "MP", cost = 0.5 } },
		},
		merge = {
			id = "jackpot",
			name = "Payday",
			txt = "Pays {fx1.cost:pct} of your next summon.",
			effects = { { fx = "MP", cost = 1 } },
		},
	},
	R03 = {
		hit = { txt = "Every 3rd bite jumps to 1 more enemy: 60% damage." },
		skill = {
			id = "colony",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: ants bite {fx1.count} random enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 1.4 } },
		},
		merge = {
			id = "hatch",
			name = "Hatch",
			txt = "Adds {fx1.n} free ant to your board.",
			effects = { { fx = "Spawn", copyResult = true, n = 1 } },
		},
	},
	R04 = {
		hit = { txt = "Bites 3 different enemies for 100% damage.", aoe = true },
		skill = {
			id = "triplebite",
			on = "Atk",
			every = 3,
			txt = "Every {every:ord} attack bleeds {fx1.count} enemies: {fx2.dps:pct} damage/s.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 3, spread = true, mul = 0.6 },
				{ fx = "Bleed", dps = 0.4, secs = 3, to = "victims" },
			},
		},
		merge = {
			id = "hellbite",
			name = "Hell Bite",
			txt = "Bites {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 3, spread = true, mul = 8, perPip = "dmg" } },
		},
	},
	R05 = {
		hit = { txt = "20% chance to slow enemies by 25%." },
		skill = { txt = "Every 6th hit freezes the enemy for 1s." }, -- Config/Dice `freezeEvery`
		merge = {
			id = "fog",
			name = "Mist Prison",
			txt = "Freezes all enemies for {fx1.secs:secs}: {fx2.mul:pct} damage per pip.",
			effects = {
				{ fx = "Freeze", secs = 2, bossSlow = 0.4, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 1, perPip = "dmg" },
			},
		},
	},
	R06 = {
		hit = { txt = "Hits poison: 13% damage/s, stacks 4 times." },
		skill = {
			id = "bloom",
			on = "Kill",
			txt = "Kills explode: {fx1.mul:pct} damage to nearby enemies.",
			effects = { { fx = "Dmg", shape = "Zone", mul = 1.5, radius = 9 } },
		},
		merge = {
			id = "nightbloom",
			name = "Butterfly Venom",
			txt = "Poisons all enemies: {fx2.dps:pct} damage/s per pip for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 0.8, perPip = "dmg" },
				{ fx = "Poison", dps = 0.6, secs = 6, to = "all", perPip = "dmg" },
			},
		},
	},
	R07 = {
		hit = { txt = "Bombs: 100% damage, {x1.fx1.mul:pct} to nearby enemies.", aoe = true },
		extra = { { id = "bomb", on = "Hit", effects = { { fx = "Dmg", shape = "Zone", mul = 0.35, radius = 6 } } } },
		skill = {
			id = "finale",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} bomb: {fx1.mul:pct} area damage, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "Zone", mul = 1, radius = 12, self = true },
				{ fx = "Stun", secs = 0.5, to = "victims" },
			},
		},
		merge = {
			id = "score",
			name = "Flashy Finish",
			txt = "Blasts all enemies {hits} times: {fx1.mul:pct} damage per pip.",
			hits = 3,
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.1, perPip = "dmg" },
				{ fx = "Dmg", shape = "All", mul = 1.1, perPip = "dmg" },
				{ fx = "Dmg", shape = "All", mul = 1.1, perPip = "dmg" },
			},
		},
	},
	R08 = {
		hit = { txt = "Claws slow the enemy by 10% for 1.5s." },
		skill = {
			id = "spark",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit burns nearby enemies: {fx2.dps:pct} damage/s for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "Zone", mul = 0.8, radius = 7, self = true },
				{ fx = "Burn", dps = 0.4, secs = 4, to = "victims" },
			},
		},
		merge = {
			id = "rage",
			name = "Blood Fire",
			txt = "Burns all enemies: {fx2.dps:pct} damage/s per pip for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1, perPip = "dmg" },
				{ fx = "Burn", dps = 0.6, secs = 5, to = "all", perPip = "dmg" },
			},
		},
	},
	R09 = {
		hit = { txt = "Kicks: 100% damage, {x1.fx1.mul:pct} to a second enemy." },
		extra = { { id = "whip", on = "Hit", effects = { { fx = "Dmg", shape = "Chain", count = 1, mul = 0.6 } } } },
		skill = {
			id = "flip",
			on = "Atk",
			every = 4,
			txt = "Every {every:ord} attack kicks {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.9 } },
		},
		merge = {
			id = "ballet",
			name = "Silk Dance",
			txt = "Kicks {fx1.count} random enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 7, mul = 3.6, perPip = "dmg" } },
		},
	},
	R10 = {
		hit = { txt = "Each hit: enemy takes +{x1.fx1.amount:pct} damage, stacks {x1.fx1.stacks} times." },
		extra = { { id = "gaze", on = "Hit", effects = { { fx = "Curse", amount = 0.08, secs = 4, stacks = 3 } } } },
		skill = {
			id = "steam",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} hit blasts nearby enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Zone", mul = 1.5, radius = 8, self = true } },
		},
		merge = {
			id = "omen",
			name = "Evil Eye",
			txt = "Toughest enemy loses {fx1.pct:pct} health per pip.",
			effects = {
				{ fx = "PctCur", shape = "Strong", pct = 0.1, bossMul = 0.2, perPip = "pct" },
				{ fx = "Dmg", shape = "Strong", mul = 6, perPip = "dmg" },
			},
		},
	},
	R11 = {
		hit = { txt = "Notes deal 100% damage." },
		skill = {
			id = "heavy",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} note: {fx1.mul:pct} area damage, {fx2.amount:pct} slow.",
			effects = {
				{ fx = "Dmg", shape = "Zone", mul = 1, radius = 8, self = true },
				{ fx = "Slow", amount = 0.3, secs = 2, to = "victims" },
			},
		},
		merge = {
			id = "finale",
			name = "Encore",
			txt = "Hits all enemies: {fx1.mul:pct} damage per pip, {fx2.amount:pct} slow.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2, perPip = "dmg" },
				{ fx = "Slow", amount = 0.5, secs = 4, to = "all" },
			},
		},
	},
	R12 = {
		hit = { txt = "Umbrella hits 2 enemies: 100%, then {x1.fx1.mul:pct} damage." },
		extra = { { id = "throw", on = "Hit", effects = { { fx = "Dmg", shape = "Behind", count = 1, mul = 0.55 } } } },
		skill = {
			id = "skewer",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} throw skewers {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 1 } },
		},
		merge = {
			id = "ghosts",
			name = "Umbrella Rain",
			txt = "Stabs {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 5, spread = true, mul = 5, perPip = "dmg" } },
		},
	},
	R13 = {
		hit = { txt = "Beam pierces 4 enemies: 100%, then {x1.fx1.mul:pct} damage." },
		extra = { { id = "beam", on = "Hit", effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.4 } } } },
		skill = {
			id = "charge",
			on = "Nth",
			every = 8,
			txt = "Every {every:ord} hit fires a giant beam: +{fx1.mul:pct} damage.",
			effects = {
				{ fx = "Dmg", shape = "Target", mul = 4 },
				{ fx = "Dmg", shape = "Behind", count = 3, mul = 2 },
			},
		},
		merge = {
			id = "comet",
			name = "Blood Comet",
			txt = "All enemies bleed: {fx2.dps:pct} damage/s per pip for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.6, perPip = "dmg" },
				{ fx = "Bleed", dps = 0.7, secs = 5, to = "all", perPip = "dmg" },
			},
		},
	},
	R14 = {
		hit = {
			txt = "Every {x1.every:secs}, a curtain: {x1.fx1.dps:pct} damage/s, {x1.fx1.slow:pct} slow.",
			aoe = true,
		},
		extra = {
			{
				id = "drop",
				on = "Cd",
				every = 3,
				effects = { { fx = "Zone", at = "Front", radius = 8, dps = 0.5, secs = 3, slow = 0.15 } },
			},
		},
		skill = {
			id = "dim",
			on = "Cd",
			every = 10,
			txt = "Every {every:secs}: all enemies take +{fx1.amount:pct} damage for {fx1.secs:secs}.",
			effects = { { fx = "Weak", amount = 0.2, bossMul = 0.5, secs = 5, to = "all" } },
		},
		merge = {
			id = "nightfall",
			name = "Nightfall",
			txt = "Giant curtain: {fx1.dps:pct} damage/s per pip, {fx1.slow:pct} slow.",
			effects = { { fx = "Zone", at = "Front", radius = 20, dps = 1, secs = 6, slow = 0.3, perPip = "dmg" } },
		},
	},
	R15 = {
		hit = { txt = "Claps: 100% damage, {x1.fx1.mul:pct} to a second enemy." },
		extra = { { id = "clap", on = "Hit", effects = { { fx = "Dmg", shape = "Chain", count = 1, mul = 0.7 } } } },
		skill = {
			id = "slam",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} clap hits {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 1.5 } },
		},
		merge = {
			id = "encore",
			name = "Boogie Woogie",
			txt = "Swaps places: nearby dice +{fx2.add:pct} damage, {fx2.secs:secs} per pip.",
			effects = { { fx = "Swap" }, { fx = "Emp", who = "Nei", add = 0.5, secs = 4, perPip = "dur" } },
		},
	},
	R16 = {
		hit = { txt = "Heavy coins: +40% damage, 20% slower." },
		skill = {
			id = "vow",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: {fx1.count} coins hit the toughest enemy, {fx1.mul:pct} each.",
			effects = { { fx = "Dmg", shape = "Strong", count = 2, mul = 2 } },
		},
		merge = {
			id = "forfeit",
			name = "Big Spender",
			txt = "All dice: +{fx1.add:pct} damage for {fx1.secs:secs} per pip.",
			effects = { { fx = "Emp", who = "All", add = 0.35, secs = 3, perPip = "dur" } },
		},
	},
	R17 = {
		hit = { txt = "Bronze claws deal 100% damage." },
		skill = {
			id = "roar",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: roar stuns {fx1.count} front enemies {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 3, spread = true, mul = 1.2 },
				{ fx = "Stun", secs = 1, to = "victims" },
			},
		},
		merge = {
			id = "pride",
			name = "The Pride",
			txt = "Lions maul {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 4, spread = true, mul = 5, perPip = "dmg" } },
		},
	},
	R18 = {
		hit = { txt = "Bronze arrows deal 100% damage." },
		skill = {
			id = "sting",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit poisons: {fx1.dps:pct} damage/s for {fx1.secs:secs}.",
			effects = { { fx = "Poison", dps = 0.4, secs = 4, stacks = 3 } },
		},
		merge = {
			id = "sandstorm",
			name = "Sandstorm",
			txt = "Sand hits all enemies: {fx1.mul:pct} per pip, {fx2.secs:secs} poison.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.4, perPip = "dmg" },
				{ fx = "Poison", dps = 0.4, secs = 4, stacks = 3, to = "all", perPip = "dmg" },
			},
		},
	},
}
