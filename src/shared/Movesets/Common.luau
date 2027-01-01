-- Common dice kits (data only; slots and vocabulary: Movesets/init and docs/MOVESET_AUTHORING.md). One entry per die id:
-- hit = the base attack's line (its numbers live in Config/Dice), skill = one ability from pip 1, merge = what merging two of them does.
return {
	C01 = {
		hit = { txt = "Mana bolts deal 100% damage." },
		skill = {
			id = "splash",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit explodes: {fx1.mul:pct} area damage.",
			effects = { { fx = "Dmg", shape = "Zone", mul = 1.5, radius = 10, self = true } },
		},
		merge = {
			id = "overflow",
			name = "Mana Burst",
			txt = "Hits all enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "All", mul = 3, perPip = "dmg" } },
		},
	},
	C02 = {
		hit = { txt = "Attacks 75% faster than normal dice." },
		skill = {
			id = "echo",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} stab deals +{fx1.mul:pct} damage.",
			effects = { { fx = "Repeat", mul = 1 } },
		},
		merge = {
			id = "flurry",
			name = "Dagger Rush",
			txt = "Slashes {fx1.count} random enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 4.5, perPip = "dmg" } },
		},
	},
	C03 = {
		hit = { txt = "Heavy punches: +90% damage, 45% slower." },
		skill = {
			id = "slam",
			on = "Tap",
			cooldown = 30,
			auto = { enemies = 5, boss = true },
			txt = "Smashes {fx1.count} front enemies: {fx1.mul:pct} damage, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 3, spread = true, mul = 4 },
				{ fx = "Stun", secs = 1.5, to = "victims" },
			},
		},
		merge = {
			id = "quake",
			name = "Earthquake",
			txt = "Shakes all enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.2, perPip = "dmg" },
				{ fx = "Stun", secs = 1.2, to = "victims" },
			},
		},
	},
	C04 = {
		hit = { txt = "Hits 2 enemies for 100% damage each." },
		skill = {
			id = "rend",
			on = "Hit",
			shot = 2,
			txt = "Second hit bleeds: {fx1.dps:pct} damage/s for {fx1.secs:secs}.",
			effects = { { fx = "Bleed", dps = 0.3, secs = 4 } },
		},
		merge = {
			id = "orbit",
			name = "Venom Cloud",
			txt = "Poisons all enemies: {fx2.dps:pct} damage/s per pip for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1, perPip = "dmg" },
				{ fx = "Poison", dps = 0.7, secs = 5, to = "victims", perPip = "dmg" },
			},
		},
	},
	C05 = {
		hit = { txt = "Shoots the toughest enemy for 100% damage." },
		skill = {
			id = "pierce",
			on = "Nth",
			every = 3,
			txt = "Every {every:ord} arrow also pierces {fx1.count} enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Pierce", count = 3, mul = 0.8 } },
		},
		merge = {
			id = "last",
			name = "Giant Arrow",
			txt = "Hits the toughest enemy: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 16, perPip = "dmg" } },
		},
	},
	C06 = {
		hit = { txt = "Water hits slow enemies by 15% for 1.5s." },
		skill = {
			id = "ribbon",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit splashes {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.8 } },
		},
		merge = {
			id = "undertow",
			name = "Tidal Wave",
			txt = "Pushes all enemies back {fx2.frac:pct}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.5, perPip = "dmg" },
				{ fx = "Pull", frac = 0.1, bossMul = 0.2, to = "victims" },
			},
		},
	},
	C07 = {
		hit = { txt = "Lightning strikes 15% faster than normal dice." },
		skill = { txt = "Every 4th hit chains to 2 more enemies: 70% damage.", aoe = true }, -- Config/Dice `chainEvery`
		merge = {
			id = "thunder",
			name = "Thunderclap",
			txt = "Chains through {fx1.count} enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "Chain", count = 5, mul = 3.5, perPip = "dmg" },
				{ fx = "Stun", secs = 1, to = "victims" },
			},
		},
	},
	C08 = {
		hit = { txt = "Slashes 2 different enemies for 100% damage." },
		skill = {
			id = "scissor",
			on = "Atk",
			every = 6,
			txt = "Every {every:ord} attack slashes the front enemy: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Front", mul = 3 } },
		},
		merge = {
			id = "charge",
			name = "Boar Rush",
			txt = "Rams {fx1.count} front enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} bleed.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 4, spread = true, mul = 6, perPip = "dmg" },
				{ fx = "Bleed", dps = 0.5, secs = 4, to = "victims", perPip = "dmg" },
			},
		},
	},
	C09 = {
		hit = { txt = "Pecks the front enemy for 100% damage." },
		skill = {
			id = "mark",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: toughest enemy takes +{fx1.amount:pct} damage for {fx1.secs:secs}.",
			effects = { { fx = "Weak", amount = 0.2, secs = 6, to = "strong" } },
		},
		merge = {
			id = "flock",
			name = "Crow Flock",
			txt = "Crows peck {fx1.count} random enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 5, mul = 4.5, perPip = "dmg" } },
		},
	},
	C10 = {
		hit = { txt = "Whips 2 enemies: 100%, then 40% damage." },
		skill = {
			id = "sweep",
			on = "Nth",
			every = 3,
			txt = "Every {every:ord} whip hits {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.5 } },
		},
		merge = {
			id = "heartstring",
			name = "Love Power",
			txt = "All dice: +{fx1.add:pct} damage for {fx1.secs:secs} per pip.",
			effects = { { fx = "Emp", who = "All", add = 0.25, secs = 3, perPip = "dur" } },
		},
	},
	C11 = {
		hit = { txt = "Each hit: +{x1.fx1.add:pct} attack speed, stacks {x1.fx1.stacks} times." },
		extra = {
			{
				id = "surge",
				on = "Hit",
				effects = { { fx = "Haste", who = "Self", add = 0.06, secs = 2, stacks = 5 } },
			},
		},
		skill = {
			id = "dash",
			on = "Nth",
			every = 7,
			txt = "Every {every:ord} hit dashes through {fx1.count} enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.8 } },
		},
		merge = {
			id = "lap",
			name = "Turbo Mode",
			txt = "All dice: +{fx1.add:pct} attack speed for {fx1.secs:secs} per pip.",
			effects = { { fx = "Haste", who = "All", add = 0.3, secs = 3, perPip = "dur" } },
		},
	},
	C12 = {
		hit = { txt = "Psychic slaps deal 100% damage." },
		skill = {
			id = "shove",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit pushes the enemy back {fx1.frac:pct}.",
			effects = { { fx = "Pull", frac = 0.05, bossMul = 0.25 } },
		},
		merge = {
			id = "crush",
			name = "Psychic Throw",
			txt = "Throws {fx1.count} front enemies back {fx2.frac:pct}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 3, spread = true, mul = 4, perPip = "dmg" },
				{ fx = "Pull", frac = 0.2, bossMul = 0.15, to = "victims" },
			},
		},
	},
	C13 = {
		hit = { txt = "Paper charms deal 100% damage." },
		skill = {
			id = "tag",
			on = "Hit",
			txt = "Hit enemies take +{fx1.amount:pct} damage for {fx1.secs:secs}.",
			effects = { { fx = "Weak", amount = 0.1, secs = 3 } },
		},
		merge = {
			id = "rain",
			name = "Charm Storm",
			txt = "All enemies take +{fx2.amount:pct} damage for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1, perPip = "dmg" },
				{ fx = "Weak", amount = 0.3, secs = 5, to = "all" },
			},
		},
	},
	C14 = {
		hit = { txt = "Hits 45% slower, +60% damage to bosses." },
		skill = {
			id = "lucky",
			on = "Summon",
			chance = 0.3,
			txt = "{chance:pct} chance to refund {fx1.cost:pct} of a summon.",
			effects = { { fx = "MP", cost = 0.5 } },
		},
		merge = {
			id = "jackpot",
			name = "Lucky Paw",
			txt = "Gives {fx1.n} free summon.",
			effects = { { fx = "Free", n = 1 } },
		},
	},
	C15 = {
		hit = { txt = "Lucky hits: 40% to 260% damage." },
		skill = {
			id = "sevens",
			on = "Nth",
			every = 7,
			txt = "Every {every:ord} hit strikes {fx1.count} times: {fx1.mul:pct} damage each.",
			effects = { { fx = "Dmg", shape = "Strong", count = 7, mul = 0.5 } },
		},
		merge = {
			id = "imprint",
			name = "Copycat",
			copyNeighbour = true,
			txt = "Copies its strongest neighbour, +{fx1.add:pct} damage for {fx1.secs:secs}.",
			effects = { { fx = "Emp", who = "Merged", add = 0.3, secs = 8 } },
		},
	},
	C16 = {
		hit = { txt = "Every punch hits again for {x1.fx1.mul:pct} damage." },
		extra = { { id = "echo", on = "Hit", effects = { { fx = "Repeat", mul = 0.35 } } } },
		skill = {
			id = "chorus",
			on = "Nth",
			every = 8,
			txt = "Every {every:ord} hit lands {fx1.count} extra punches: {fx1.mul:pct} each.",
			effects = { { fx = "Dmg", shape = "Front", count = 5, mul = 0.6 } },
		},
		merge = {
			id = "drum",
			name = "Divergent Fist",
			txt = "Crushes the {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 2, spread = true, mul = 9, perPip = "dmg" } },
		},
	},
	C17 = {
		hit = { txt = "Shouts: 100% damage, {x1.fx1.mul:pct} to nearby enemies.", aoe = true },
		extra = { { id = "ring", on = "Hit", effects = { { fx = "Dmg", shape = "Zone", mul = 0.25, radius = 6 } } } },
		skill = {
			id = "shout",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: stuns the front enemy {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Front", mul = 1.5 }, { fx = "Stun", secs = 1.5, to = "victims" } },
		},
		merge = {
			id = "bellow",
			name = "Don't Move!",
			txt = "Stuns all enemies for {fx2.secs:secs}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1, perPip = "dmg" },
				{ fx = "Stun", secs = 1.6, to = "victims" },
			},
		},
	},
	C18 = {
		hit = { txt = "Spears 3 enemies in a row: 100% down to 15%." },
		skill = {
			id = "spin",
			on = "Nth",
			every = 8,
			txt = "Every {every:ord} hit spins: {fx1.mul:pct} damage to nearby enemies.",
			effects = { { fx = "Dmg", shape = "Zone", mul = 1.4, radius = 10, self = true } },
		},
		merge = {
			id = "throw",
			name = "Spear Throw",
			txt = "Spear flies through {fx1.count} enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 6, spread = true, mul = 4.5, perPip = "dmg" } },
		},
	},
	C19 = {
		hit = { txt = "Hits 20% weaker, but helps other dice." },
		skill = {
			id = "patch",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: nearby dice +{fx1.add:pct} attack speed for {fx1.secs:secs}.",
			effects = { { fx = "Haste", who = "Nei", add = 0.25, secs = 6 } },
		},
		merge = {
			id = "stitch",
			name = "Healing Touch",
			txt = "A random die gains +{fx1.n} pip. Co-op: your friend's!",
			effects = { { fx = "PipUp", n = 1 } },
		},
	},
	C20 = {
		hit = { txt = "Nails deal 100% damage." },
		skill = {
			id = "hammer",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit hammers for +{fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Target", mul = 2 } },
		},
		merge = {
			id = "rain",
			name = "Nail Storm",
			hits = 2,
			txt = "Nails all enemies {hits} times: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.5, perPip = "dmg" },
				{ fx = "Dmg", shape = "All", mul = 1.5, perPip = "dmg" },
			},
		},
	},
	C21 = {
		hit = { txt = "Clay seals deal 100% damage." },
		skill = {
			id = "mark",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit marks an enemy: +{fx1.amount:pct} damage taken, {fx1.secs:secs}.",
			effects = { { fx = "Weak", amount = 0.2, secs = 3 } },
		},
		merge = {
			id = "bricks",
			name = "Fresh Clay",
			txt = "Bricks fall on all enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "All", mul = 2.6, perPip = "dmg" } },
		},
	},
	C22 = {
		hit = { txt = "Reed spears deal 100% damage." },
		skill = {
			id = "wake",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit: a wave hits {fx1.count} enemies, {fx2.amount:pct} slower.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 3, spread = true, mul = 0.6 },
				{ fx = "Slow", amount = 0.2, secs = 2, to = "victims" },
			},
		},
		merge = {
			id = "tide",
			name = "High Tide",
			txt = "River hits all enemies: {fx1.mul:pct} per pip, {fx2.amount:pct} slower.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.2, perPip = "dmg" },
				{ fx = "Slow", amount = 0.3, secs = 3, to = "all" },
			},
		},
	},
}
