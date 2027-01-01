-- Epic dice kits (data only; slots and vocabulary: Movesets/init and docs/MOVESET_AUTHORING.md).
return {
	E01 = {
		hit = { txt = "Copies your highest die's pips, minus 2." },
		skill = {
			id = "echo",
			on = "Hit",
			chance = 0.3,
			txt = "{chance:pct} chance to hit again for {fx1.mul:pct} damage.",
			effects = { { fx = "Repeat", mul = 1 } },
		},
		merge = {
			id = "rise",
			name = "Shadow Soldier",
			txt = "Shadow of your best die: {fx1.mul:pct} damage this wave.",
			effects = { { fx = "Shadow", cap = 3, mul = 1 } },
		},
	},
	E02 = {
		hit = { txt = "Stone bolts: +32% damage, 25% slower." },
		skill = {
			id = "kneel",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: freezes the front enemy {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = {
				{ fx = "Dmg", shape = "Front", mul = 2 },
				{ fx = "Freeze", secs = 1.5, bossSlow = 0.3, to = "victims" },
			},
		},
		merge = {
			id = "reckoning",
			name = "Kneel!",
			txt = "Crushes all enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.6, perPip = "dmg" },
				{ fx = "Stun", secs = 1, to = "victims" },
			},
		},
	},
	E03 = {
		hit = { txt = "Ice arrows slow enemies by 20% for 1.5s." },
		skill = {
			id = "ricochet",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} arrow bounces to {fx1.count} enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Chain", count = 4, mul = 1 } },
		},
		merge = {
			id = "deepwinter",
			name = "Deep Winter",
			txt = "Freezes all enemies for {fx1.secs:secs}: {fx2.mul:pct} damage per pip.",
			effects = {
				{ fx = "Freeze", secs = 2, bossSlow = 0.4, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 1.5, perPip = "dmg" },
			},
		},
	},
	E04 = {
		hit = { txt = "Hits burn enemies: 9% damage/s for 3s." },
		skill = { txt = "Every 6s: burns explode for 100% of what's left.", aoe = true }, -- Config/Dice `detonate`
		merge = {
			id = "nova",
			name = "Flame Tiger",
			txt = "Blasts all enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} burn.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.4, perPip = "dmg" },
				{ fx = "Burn", dps = 0.4, secs = 4, to = "victims", perPip = "dmg" },
			},
		},
	},
	E05 = {
		hit = { txt = "Flail hits 2 enemies: 100%, then 30% damage." },
		skill = {
			id = "quake",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: cracked ground deals {fx1.dps:pct} damage/s for {fx1.secs:secs}.",
			effects = { { fx = "Zone", at = "Front", radius = 8, dps = 0.8, secs = 4 } },
		},
		merge = {
			id = "absolution",
			name = "Stone Crusher",
			txt = "Crushes the {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 3, spread = true, mul = 8, perPip = "dmg" } },
		},
	},
	E06 = {
		hit = { txt = "Slashes 3 enemies for 100% damage each.", aoe = true },
		skill = {
			id = "gash",
			on = "Atk",
			every = 3,
			txt = "Every {every:ord} attack slices the toughest enemy: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 4 } },
		},
		merge = {
			id = "ruin",
			name = "Hurricane",
			txt = "Slashes {fx1.count} random enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 9, mul = 7, perPip = "dmg" } },
		},
	},
	E07 = {
		hit = { txt = "Psychic blasts: +64% damage, 30% slower." },
		skill = { txt = "Every 7s, pulls 5 enemies back 12%.", aoe = true }, -- Config/Dice `pull`
		merge = {
			id = "throw",
			name = "Mind Blast",
			txt = "Throws all enemies back {fx2.frac:pct}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.6, perPip = "dmg" },
				{ fx = "Pull", frac = 0.15, bossMul = 0.15, to = "victims" },
			},
		},
	},
	E08 = {
		hit = { txt = "Notes deal 100% damage." },
		skill = {
			id = "recital",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} note: ghosts hit {fx1.count} random enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 0.7 } },
		},
		merge = {
			id = "finale",
			name = "Symphony",
			txt = "All dice: +{fx2.add:pct} attack speed for {fx2.secs:secs} per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.2, perPip = "dmg" },
				{ fx = "Haste", who = "All", add = 0.4, secs = 3, perPip = "dur" },
			},
		},
	},
	E09 = {
		hit = { txt = "Giant punches: +160% damage, 60% slower." },
		skill = {
			id = "burst",
			on = "Nth",
			every = 3,
			txt = "Every {every:ord} punch: {fx1.mul:pct} area damage, {fx2.secs:secs} stun.",
			effects = { { fx = "Dmg", shape = "Zone", mul = 1, radius = 8 }, { fx = "Stun", secs = 1, to = "victims" } },
		},
		merge = {
			id = "quake",
			name = "One Big Punch",
			txt = "Hits the toughest enemy: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 9, perPip = "dmg" } },
		},
	},
	E10 = {
		hit = { txt = "Each bite: +{x1.fx1.add:pct} attack speed, stacks {x1.fx1.stacks} times." },
		extra = {
			{ id = "bite", on = "Hit", effects = { { fx = "Haste", who = "Self", add = 0.06, secs = 4, stacks = 5 } } },
		},
		skill = {
			id = "nue",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: thunder stuns {fx1.count} enemies {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = {
				{ fx = "Dmg", shape = "Rand", count = 3, mul = 2.5 },
				{ fx = "Stun", secs = 1, to = "victims" },
			},
		},
		merge = {
			id = "pounce",
			name = "Pack Hunt",
			txt = "Bites the {fx1.count} weakest enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Weak", count = 6, spread = true, mul = 5, perPip = "dmg" } },
		},
	},
	E11 = {
		hit = { txt = "Cursed hands deal 100% damage." },
		skill = { txt = "Every 4th hit removes 5% of enemy health." }, -- Config/Dice `pctHit`
		merge = {
			id = "remold",
			name = "Soul Shift",
			txt = "All enemies lose {fx1.pct:pct} health per pip.",
			effects = {
				{ fx = "PctCur", shape = "All", pct = 0.05, bossMul = 0.15, perPip = "pct" },
				{ fx = "Dmg", shape = "All", mul = 1.2, perPip = "dmg" },
			},
		},
	},
	E12 = {
		hit = { txt = "Cursed punches deal 100% damage." },
		skill = {
			id = "flash",
			on = "Hit",
			chance = 0.2,
			txt = "{chance:pct} chance of a Black Flash: +{fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Target", mul = 2 } },
		},
		merge = {
			id = "calm",
			name = "Black Flash",
			txt = "Black Flash hits {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 4, spread = true, mul = 7, perPip = "dmg" } },
		},
	},
	E13 = {
		hit = { txt = "Axe throws deal 100% damage." },
		skill = {
			id = "timber",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit: a cedar falls on {fx1.count} enemies, {fx1.mul:pct}.",
			effects = { { fx = "Dmg", shape = "Front", count = 4, spread = true, mul = 1.3 } },
		},
		merge = {
			id = "clearing",
			name = "The Clearing",
			txt = "Cedars crush all enemies: {fx1.mul:pct} per pip, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 3, perPip = "dmg" },
				{ fx = "Stun", secs = 1, to = "victims" },
			},
		},
	},
	E14 = {
		hit = { txt = "Storm feathers deal 100% damage." },
		skill = {
			id = "squall",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} hit: lightning strikes {fx1.count} random enemies, {fx1.mul:pct}.",
			effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 1.1 } },
		},
		merge = {
			id = "stolen",
			name = "Stolen Storm",
			txt = "{fx1.count} lightning strikes: {fx1.mul:pct} damage each per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 8, mul = 3, perPip = "dmg" } },
		},
	},
}
