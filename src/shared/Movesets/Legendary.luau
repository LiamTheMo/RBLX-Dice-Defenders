-- Legendary dice kits (data only; slots and vocabulary: Movesets/init and docs/MOVESET_AUTHORING.md).
return {
	L01 = {
		hit = { txt = "Bites the toughest enemy for 100% damage." },
		skill = {
			id = "dive",
			on = "Atk",
			every = 5,
			txt = "Every {every:ord} attack dives: +{fx1.mul:pct} damage, {fx2.secs:secs} stun.",
			effects = { { fx = "Dmg", shape = "Target", mul = 2 }, { fx = "Stun", secs = 1 } },
		},
		merge = {
			id = "feast",
			name = "Feeding Frenzy",
			txt = "Bites {fx1.count} random enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 8, mul = 4, perPip = "dmg" } },
		},
		ult = {
			id = "apex",
			txt = "Devours the toughest enemy: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 22 } },
		},
		evo1 = {
			id = "wingslash",
			on = "Nth",
			every = 2,
			txt = "Every {every:ord} hit slashes {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.9 } },
		},
	},
	L02 = {
		hit = { txt = "Fireballs: 100% damage, {x1.fx1.mul:pct} to nearby enemies.", aoe = true },
		extra = { { id = "blast", on = "Hit", effects = { { fx = "Dmg", shape = "Zone", mul = 0.35, radius = 8 } } } },
		skill = {
			id = "crush",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} hit pulls enemies in and explodes: {fx2.mul:pct} damage.",
			effects = {
				{ fx = "Gather", shape = "Zone", radius = 10, frac = 0.4, maxShift = 12 },
				{ fx = "Dmg", shape = "Zone", mul = 1.5, radius = 8, self = true },
			},
		},
		merge = {
			id = "chant",
			name = "War Song",
			txt = "All dice: +{fx1.add:pct} damage for {fx1.secs:secs} per pip.",
			effects = { { fx = "Emp", who = "All", add = 0.4, secs = 3, perPip = "dur" } },
		},
		ult = {
			id = "collapse",
			txt = "Meteors hit all enemies: {fx1.mul:pct} damage, {fx2.amount:pct} slow.",
			effects = { { fx = "Dmg", shape = "All", mul = 6 }, { fx = "Slow", amount = 0.4, secs = 4, to = "all" } },
		},
		evo1 = {
			id = "pyre",
			on = "Cd",
			every = 8,
			txt = "Every {every:secs}: burns all enemies, {fx2.dps:pct} damage/s for {fx2.secs:secs}.",
			effects = {
				{ fx = "Zone", at = "Front", radius = 9, dps = 0.7, secs = 5 },
				{ fx = "Burn", dps = 0.6, secs = 5, to = "all" },
			},
		},
	},
	L03 = {
		hit = { txt = "Moon slashes hit 3 enemies: 100%, then {x1.fx1.mul:pct}." },
		extra = { { id = "split", on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.25 } } } },
		skill = {
			id = "fan",
			on = "Atk",
			every = 4,
			txt = "Every {every:ord} attack slashes {fx1.count} random enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.6 } },
		},
		merge = {
			id = "reach",
			name = "Moonfall",
			txt = "Slashes {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 6, spread = true, mul = 5, perPip = "dmg" } },
		},
		ult = {
			id = "eclipse",
			txt = "Blood moon slashes all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 6 } },
		},
		evo1 = {
			id = "crimson",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: all enemies bleed, {fx1.dps:pct} damage/s for {fx1.secs:secs}.",
			effects = { { fx = "Bleed", dps = 1.6, secs = 5, to = "all" } },
		},
	},
	L04 = {
		hit = { txt = "Dream hits deal 100% damage." },
		skill = { txt = "Full row? Its dice deal +40% damage." }, -- Config/Dice `rowFill`
		merge = {
			id = "doze",
			name = "Sweet Dreams",
			txt = "All enemies sleep for {fx2.secs:secs}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2, perPip = "dmg" },
				{ fx = "Stun", secs = 2, to = "victims" },
			},
		},
		ult = {
			id = "whistle",
			txt = "Train hits all enemies: {fx1.mul:pct} damage, pushes back {fx2.frac:pct}.",
			effects = { { fx = "Dmg", shape = "All", mul = 6 }, { fx = "Pull", frac = 0.1, bossMul = 0.2, to = "all" } },
		},
		evo1 = {
			id = "express",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: the train hits all enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 2 } },
		},
	},
	L05 = {
		hit = { txt = "Stomps: 100% damage, {x1.fx1.mul:pct} to nearby enemies.", aoe = true },
		extra = { { id = "stomp", on = "Hit", effects = { { fx = "Dmg", shape = "Zone", mul = 0.3, radius = 10 } } } },
		skill = {
			id = "tremor",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} stomp shakes all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 0.6 } },
		},
		merge = {
			id = "muster",
			name = "Mega Stomp",
			txt = "Flattens {fx1.count} front enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 5, spread = true, mul = 5, perPip = "dmg" },
				{ fx = "Stun", secs = 1.5, to = "victims" },
			},
		},
		ult = {
			id = "rampage",
			txt = "Smashes all enemies: {fx1.mul:pct} damage, {fx2.secs:secs} stun.",
			effects = { { fx = "Dmg", shape = "All", mul = 5 }, { fx = "Stun", secs = 1.5, to = "all" } },
		},
		evo1 = {
			id = "missiles",
			on = "Hit",
			txt = "Each hit fires {fx1.count} missiles: {fx1.mul:pct} damage each.",
			effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 0.6 } },
		},
	},
	L06 = {
		hit = { txt = "Every shot hits again for {x1.fx1.mul:pct} damage." },
		extra = { { id = "echo", on = "Hit", effects = { { fx = "Repeat", mul = 0.4 } } } },
		skill = {
			id = "strike",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} shot: her ghost hits for {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", mul = 2.5 } },
		},
		merge = {
			id = "haunt",
			name = "Haunting",
			txt = "Ghosts hit the {fx1.count} toughest enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Strong", count = 5, spread = true, mul = 6, perPip = "dmg" } },
		},
		ult = {
			id = "outofbody",
			txt = "Goes wild: +{fx1.add:pct} damage, +{fx2.add:pct} speed for {fx1.secs:secs}.",
			effects = {
				{ fx = "Emp", who = "Self", add = 1, secs = 8 },
				{ fx = "Haste", who = "Self", add = 0.5, secs = 8, slot = "oob", stacks = 1 },
			},
		},
		evo1 = {
			id = "twin",
			on = "Hit",
			txt = "Each hit: ghost hits the toughest enemy, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 0.9 } },
		},
	},
	L07 = {
		hit = { txt = "Cursed blasts deal 100% damage." },
		skill = { txt = "Every 10s: a barrier slows nearby enemies 60% for 4s.", aoe = true }, -- Config/Dice `rift`
		merge = {
			id = "panic",
			name = "Prison Realm",
			txt = "Freezes all enemies for {fx1.secs:secs}: {fx2.mul:pct} damage per pip.",
			effects = {
				{ fx = "Freeze", secs = 2.5, bossSlow = 0.4, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 1.5, perPip = "dmg" },
			},
		},
		ult = {
			id = "realm",
			txt = "Freezes all enemies {fx1.secs:secs}. All dice: +{fx2.add:pct} attack speed.",
			effects = {
				{ fx = "Freeze", secs = 2.5, bossSlow = 0.4, to = "all" },
				{ fx = "Haste", who = "All", add = 0.5, secs = 6 },
			},
		},
		evo1 = {
			id = "implode",
			on = "Cd",
			every = 7,
			txt = "Every {every:secs}: freezes all enemies {fx1.secs:secs}, {fx2.mul:pct} damage.",
			effects = {
				{ fx = "Freeze", secs = 1, bossSlow = 0.3, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 2.2 },
			},
		},
	},
	L08 = {
		meters = { adapt = { max = 50 } },
		hit = { txt = "Each hit: +{x1.fx1.perMul:pct} damage, stacks 50 times." },
		extra = {
			{
				id = "learnG",
				on = "Hit",
				effects = {
					{ fx = "Dmg", shape = "Target", mul = 0, perKey = "adapt", perMul = 0.012 },
					{ fx = "Charge", key = "adapt", add = 1 },
				},
			},
		},
		skill = {
			id = "turn",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} hit: the wheel turns, +{fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Target", mul = 4 } },
		},
		merge = {
			id = "chip",
			name = "Adaptation",
			txt = "Slashes all enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "All", mul = 2.8, perPip = "dmg" } },
		},
		ult = {
			id = "verdict",
			txt = "World-cutting slash: {fx1.mul:pct} damage to the toughest enemy.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 20 } },
		},
		evo1 = {
			id = "halo",
			on = "Nth",
			every = 3,
			txt = "Every {every:ord} hit blasts nearby enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Zone", mul = 1.6, radius = 10, self = true } },
		},
	},
	L09 = {
		hit = { txt = "Gavel hits deal 100% damage." },
		skill = {
			id = "verdict",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit: Guilty! {fx2.secs:secs} stun, +{fx3.amount:pct} damage taken.",
			effects = {
				{ fx = "Dmg", shape = "Target", mul = 1 },
				{ fx = "Stun", secs = 1 },
				{ fx = "Weak", amount = 0.2, secs = 4 },
			},
		},
		merge = {
			id = "guilty",
			name = "Death Sentence",
			txt = "{fx1.mul:pct} damage per pip, finishes enemies below {fx2.pct:pct} health.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2, perPip = "dmg" },
				{ fx = "Exec", pct = 0.2, bossPct = 0.01 },
			},
		},
		ult = {
			id = "sentence",
			txt = "Death penalty: {fx1.mul:pct} damage to the toughest enemy.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 20 } },
		},
		bond = {
			id = "gravity",
			when = { With = "L10" },
			who = "All",
			dmg = 0.4,
			txt = "With Tsakuma: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "court",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: stuns all enemies {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 2.2 }, { fx = "Stun", secs = 1, to = "victims" } },
		},
	},
	L10 = {
		hit = { txt = "Stars: 100% damage, {x1.fx1.mul:pct} to nearby enemies.", aoe = true },
		extra = { { id = "impact", on = "Hit", effects = { { fx = "Dmg", shape = "Zone", mul = 0.35, radius = 8 } } } },
		skill = {
			id = "starfall",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} star smashes the toughest enemy: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 2.5 } },
		},
		merge = {
			id = "orbit",
			name = "Star Rage",
			txt = "Star bounces through {fx1.count} enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Chain", count = 6, mul = 4, perPip = "dmg" } },
		},
		ult = {
			id = "collapse",
			txt = "Black hole crushes all enemies: {fx2.mul:pct} damage.",
			effects = {
				{ fx = "Gather", shape = "All", frac = 0.5, maxShift = 12 },
				{ fx = "Dmg", shape = "All", mul = 6 },
			},
		},
		bond = {
			id = "trial",
			when = { With = "L09" },
			who = "All",
			dmg = 0.4,
			txt = "With Hagurama: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "horizon",
			on = "Cd",
			every = 7,
			txt = "Every {every:secs}: black hole, {fx1.dps:pct} damage/s and {fx1.slow:pct} slow.",
			effects = { { fx = "Zone", at = "Front", radius = 12, dps = 1.4, secs = 5, slow = 0.35 } },
		},
	},
	L11 = {
		hit = { txt = "Strikes 20% faster than normal dice." },
		skill = {
			id = "still",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} hit freezes the enemy {fx2.secs:secs}, +{fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Target", mul = 1.5 }, { fx = "Freeze", secs = 0.8, bossSlow = 0.2 } },
		},
		merge = {
			id = "sync",
			name = "Fast Forward",
			txt = "All dice: +{fx1.add:pct} attack speed for {fx1.secs:secs} per pip.",
			effects = { { fx = "Haste", who = "All", add = 0.45, secs = 3, perPip = "dur" } },
		},
		ult = {
			id = "freezeframe",
			txt = "Time stops: all enemies freeze {fx1.secs:secs}, {fx2.mul:pct} damage.",
			effects = {
				{ fx = "Freeze", secs = 2, bossSlow = 0.4, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 5 },
			},
		},
		evo1 = {
			id = "doubletake",
			on = "Hit",
			txt = "Each strike hits again for {fx1.mul:pct} damage.",
			effects = { { fx = "Repeat", mul = 0.7 } },
		},
	},
	L12 = {
		hit = { txt = "Palm cannon deals 100% damage." },
		skill = {
			id = "cannon",
			on = "Nth",
			every = 8,
			txt = "Every {every:ord} shot: a laser hits all enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 1.2 } },
		},
		merge = {
			id = "strings",
			name = "Puppet Strings",
			txt = "All enemies: {fx2.amount:pct} slower, +{fx3.amount:pct} damage taken for {fx3.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 1.5, perPip = "dmg" },
				{ fx = "Slow", amount = 0.4, secs = 5, to = "all" },
				{ fx = "Weak", amount = 0.3, secs = 5, to = "all" },
			},
		},
		ult = {
			id = "absolute",
			txt = "Giant robot blasts all enemies: {fx1.mul:pct} damage, {fx2.secs:secs} stun.",
			effects = { { fx = "Dmg", shape = "All", mul = 6 }, { fx = "Stun", secs = 1, to = "victims" } },
		},
		bond = {
			id = "bait",
			when = { With = "L13" },
			who = "All",
			dmg = 0.4,
			txt = "With Dogan: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "spare",
			on = "Cd",
			every = 3,
			txt = "Every {every:secs}: a spare robot hits all enemies, {fx1.mul:pct}.",
			effects = { { fx = "Dmg", shape = "All", mul = 0.9 } },
		},
	},
	L13 = {
		hit = { txt = "Fish bite 10% faster than normal dice." },
		skill = {
			id = "shoal",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit: fish bite {fx1.count} random enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.8 } },
		},
		merge = {
			id = "riptide",
			name = "Big Wave",
			txt = "Pushes all enemies back {fx2.frac:pct}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.2, perPip = "dmg" },
				{ fx = "Pull", frac = 0.1, bossMul = 0.15, to = "victims" },
			},
		},
		ult = {
			id = "swallow",
			txt = "{fx1.mul:pct} damage to all, eats enemies below {fx2.pct:pct} health.",
			effects = { { fx = "Dmg", shape = "All", mul = 5 }, { fx = "Exec", pct = 0.2, bossPct = 0.02 } },
		},
		bond = {
			id = "decoy",
			when = { With = "L12" },
			who = "All",
			dmg = 0.4,
			txt = "With Mechumaro: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "lagoon",
			on = "Cd",
			every = 7,
			txt = "Every {every:secs}: floods the lane, {fx1.dps:pct} damage/s, {fx1.slow:pct} slow.",
			effects = { { fx = "Zone", at = "Front", radius = 12, dps = 1.6, secs = 5, slow = 0.3 } },
		},
	},
	L14 = {
		hit = { txt = "Root lashes deal 100% damage." },
		skill = {
			id = "terror",
			on = "Nth",
			every = 7,
			txt = "Every {every:ord} hit: {fx1.count} enemies stunned {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = {
				{ fx = "Dmg", shape = "Front", count = 4, spread = true, mul = 1.4 },
				{ fx = "Stun", secs = 1, to = "victims" },
			},
		},
		merge = {
			id = "seven",
			name = "Seven Terrors",
			txt = "{fx1.count} terrors strike: {fx1.mul:pct} damage each per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 7, mul = 3, perPip = "dmg" } },
		},
		ult = {
			id = "forest",
			txt = "Forest swallows all enemies: {fx1.mul:pct} damage, {fx2.amount:pct} slower.",
			effects = { { fx = "Dmg", shape = "All", mul = 6 }, { fx = "Slow", amount = 0.4, secs = 5, to = "all" } },
		},
		bond = {
			id = "threshold",
			when = { With = "L15" },
			who = "All",
			dmg = 0.4,
			txt = "With Lamassu: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "roots",
			on = "Cd",
			every = 5,
			txt = "Every {every:secs}: roots hit all enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 1.5 } },
		},
	},
	L15 = {
		hit = { txt = "Stone hooves deal 100% damage." },
		skill = {
			id = "ward",
			on = "Cd",
			every = 10,
			txt = "Every {every:secs}: all dice +{fx1.add:pct} damage for {fx1.secs:secs}.",
			effects = { { fx = "Emp", who = "All", add = 0.25, secs = 5 } },
		},
		merge = {
			id = "wings",
			name = "Winged Gate",
			txt = "All enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} stun.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.4, perPip = "dmg" },
				{ fx = "Stun", secs = 1.5, to = "victims" },
			},
		},
		ult = {
			id = "guardian",
			txt = "Guardian lands: {fx1.mul:pct} to all, dice +{fx2.add:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 5 }, { fx = "Emp", who = "All", add = 0.5, secs = 8 } },
		},
		bond = {
			id = "gatekeepers",
			when = { With = "L14" },
			who = "All",
			spd = 0.2,
			txt = "With Humbaba: all dice attack {spd:pct} faster.",
		},
		evo1 = {
			id = "fifthleg",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit: a stomp hits {fx1.count} front enemies, {fx1.mul:pct}.",
			effects = { { fx = "Dmg", shape = "Front", count = 5, spread = true, mul = 1.6 } },
		},
	},
}
