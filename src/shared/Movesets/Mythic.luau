-- Mythic dice kits (data only; slots and vocabulary: Movesets/init and docs/MOVESET_AUTHORING.md).
return {
	M01 = {
		hit = { txt = "Fire hits 3 enemies: 100%, then {x1.fx1.mul:pct} damage." },
		extra = { { id = "breath", on = "Hit", effects = { { fx = "Dmg", shape = "Behind", count = 2, mul = 0.5 } } } },
		skill = {
			id = "roar",
			on = "Nth",
			every = 6,
			txt = "Every {every:ord} hit: all enemies take +{fx2.amount:pct} damage for {fx2.secs:secs}.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 0.8 },
				{ fx = "Weak", amount = 0.3, bossMul = 0.5, secs = 5, to = "all" },
			},
		},
		merge = {
			id = "contagion",
			name = "Dragon Breath",
			txt = "Blasts all enemies: {fx1.mul:pct} damage per pip, {fx2.secs:secs} burn.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.4, perPip = "dmg" },
				{ fx = "Burn", dps = 0.4, secs = 4, to = "victims", perPip = "dmg" },
			},
		},
		ult = {
			id = "wail",
			txt = "Roar freezes all enemies {fx1.secs:secs}: {fx2.mul:pct} damage.",
			effects = {
				{ fx = "Freeze", secs = 1.5, bossSlow = 0.4, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 7 },
			},
		},
		evo1 = {
			id = "reign",
			on = "Cd",
			every = 7,
			txt = "Every {every:secs}: scorches all enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 2.5 } },
		},
		evo2 = {
			id = "nightmare",
			on = "Cd",
			every = 5,
			txt = "Every {every:secs}: bigger blast on all enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 3.5 } },
		},
	},
	M02 = {
		hit = { txt = "Sun slash hits 3 enemies: 100%, then {x1.fx1.mul:pct}." },
		extra = {
			{
				id = "slash",
				on = "Hit",
				effects = {
					{ fx = "Pierce", count = 2, mul = 0.3 },
					{ fx = "Burn", dps = 0.1, secs = 5 },
					{ fx = "Burn", dps = 0.1, secs = 5, to = "victims" },
				},
			},
		},
		skill = {
			id = "twelve",
			on = "Atk",
			every = 8,
			txt = "Every {every:ord} attack slashes all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 1.2 } },
		},
		merge = {
			id = "step",
			name = "Sun Dance",
			txt = "Slashes {fx1.count} front enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Front", count = 6, spread = true, mul = 5.5, perPip = "dmg" } },
		},
		ult = {
			id = "dawn",
			txt = "Sunrise: {fx2.mul:pct} damage and {fx1.secs:secs} stun to all enemies.",
			effects = {
				{ fx = "Stun", secs = 1.5, to = "all" },
				{ fx = "Dmg", shape = "All", mul = 6 },
				{ fx = "Burn", dps = 0.6, secs = 4, to = "all" },
			},
		},
		evo1 = {
			id = "eight",
			on = "Atk",
			every = 4,
			txt = "Every {every:ord} attack also hits all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 0.9 } },
		},
		evo2 = {
			id = "clear",
			on = "Hit",
			chance = 0.6,
			txt = "{chance:pct} chance to hit again for {fx1.mul:pct} damage.",
			effects = { { fx = "Repeat", mul = 1 } },
		},
	},
	M03 = {
		hit = { txt = "Each hit: +{x1.fx1.add:pct} attack speed, stacks {x1.fx1.stacks} times." },
		extra = {
			{
				id = "rush",
				on = "Hit",
				effects = { { fx = "Haste", who = "Self", add = 0.05, secs = 3, stacks = 12 } },
			},
		},
		skill = {
			id = "lane",
			on = "Nth",
			every = 12,
			txt = "Every {every:ord} hit charges through all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 1.5 } },
		},
		merge = {
			id = "feed",
			name = "Full Throttle",
			txt = "Rams {fx1.count} random enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Rand", count = 7, mul = 4.8, perPip = "dmg" } },
		},
		ult = {
			id = "overdrive",
			txt = "Turbo: +{fx1.add:pct} attack speed for {fx1.secs:secs}.",
			effects = {
				{ fx = "Haste", who = "Self", add = 0.8, secs = 8, slot = "overdrive", stacks = 1 },
				{ fx = "Dmg", shape = "Rand", count = 7, mul = 2 },
			},
		},
		evo1 = {
			id = "rake",
			on = "Hit",
			txt = "Each hit also claws {fx1.count} more enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Behind", count = 2, mul = 0.4 } },
		},
		evo2 = {
			id = "cross",
			on = "Hit",
			txt = "Each hit strikes again for {fx1.mul:pct} damage.",
			effects = { { fx = "Repeat", mul = 0.5 } },
		},
	},
	M04 = {
		hit = { txt = "Only one on your board? 10x damage!" }, -- Config/Dice `singularity`
		skill = {
			id = "purple",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit: Hollow Purple, {fx2.mul:pct} area damage.",
			effects = {
				{ fx = "Gather", shape = "Zone", radius = 8, frac = 0.35 },
				{ fx = "Dmg", shape = "Zone", mul = 2.5, radius = 10, self = true },
			},
		},
		merge = {
			id = "gather",
			name = "Infinity",
			txt = "Stops all enemies for {fx2.secs:secs}: {fx1.mul:pct} damage per pip.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 12, perPip = "dmg" },
				{ fx = "Stun", secs = 2, to = "victims" },
			},
		},
		ult = {
			id = "collapse",
			txt = "Infinite Void: {fx1.mul:pct} damage to all, {fx2.secs:secs} stun.",
			effects = { { fx = "Dmg", shape = "All", mul = 50 }, { fx = "Stun", secs = 2, to = "all" } },
		},
		evo1 = {
			id = "rift",
			on = "Nth",
			every = 8,
			txt = "Every {every:ord} hit opens a void: {fx1.dps:pct} damage/s for {fx1.secs:secs}.",
			effects = { { fx = "Zone", at = "Front", radius = 12, dps = 1.5, secs = 5 } },
		},
		evo2 = {
			id = "red",
			on = "Nth",
			every = 2,
			txt = "Every {every:ord} hit: Red deals +{fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Target", mul = 2 } },
		},
	},
	M05 = {
		hit = { txt = "Razor cards deal 100% damage." },
		skill = {
			id = "trick",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} card deals +{fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Target", mul = 2.5 } },
		},
		merge = { name = "Joker", txt = "Drag onto a same-pip die to copy it." }, -- Config/Dice `joker`, Board.Merge
		ult = {
			id = "finale",
			txt = "Card storm hits all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 7 } },
		},
		evo1 = {
			id = "cards",
			on = "Hit",
			txt = "Each hit throws {fx1.count} more cards: {fx1.mul:pct} damage each.",
			effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 0.35 } },
		},
		evo2 = {
			id = "encore",
			on = "Hit",
			chance = 0.5,
			txt = "{chance:pct} chance to hit again for {fx1.mul:pct} damage.",
			effects = { { fx = "Repeat", mul = 1 } },
		},
	},
	M06 = {
		sprout = { 30, 23, 17 },
		hit = { txt = "Roots deal 100% damage." },
		skill = { txt = "Every 30s: +1 pip, becomes a random die." }, -- `sprout`, Match
		merge = {
			id = "thorn",
			name = "Flower Field",
			txt = "Roots stab all enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "All", mul = 3, perPip = "dmg" } },
		},
		ult = {
			id = "harvest",
			txt = "Giant flower blasts all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 7 } },
		},
		evo1 = {
			id = "spore",
			on = "Nth",
			every = 4,
			txt = "Grows every 23s. Every {every:ord} hit: {fx1.mul:pct} area damage.",
			effects = { { fx = "Dmg", shape = "Zone", mul = 2, radius = 10, self = true } },
		},
		evo2 = {
			id = "wildbloom",
			on = "Cd",
			every = 8,
			txt = "Grows every 17s. Every {every:secs}: {fx1.mul:pct} damage to all.",
			effects = { { fx = "Dmg", shape = "All", mul = 3.5 } },
		},
	},
	M07 = {
		hit = { txt = "Hits the toughest enemy, +40% damage to bosses." },
		extra = { { id = "edge", on = "Passive", vs = { Boss = 0.4 } } },
		skill = {
			id = "chain",
			on = "Nth",
			every = 4,
			txt = "Every {every:ord} hit deals +{fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 3 } },
		},
		merge = {
			id = "opening",
			name = "Heaven Spear",
			txt = "Pierces the {fx1.count} toughest enemies: {fx1.mul:pct} damage per pip.",
			effects = { { fx = "Dmg", shape = "Strong", count = 3, spread = true, mul = 10, perPip = "dmg" } },
		},
		ult = {
			id = "heavenfall",
			txt = "Gigantic hit: {fx1.mul:pct} damage to the toughest enemy.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 26 } },
		},
		bond = {
			id = "pact",
			when = { With = "S05" },
			dmg = 0.8,
			spd = 0.4,
			txt = "With Yotta: +{dmg:pct} damage, +{spd:pct} attack speed.",
		},
		evo1 = {
			id = "soulcut",
			on = "Hit",
			txt = "Hits remove {fx1.pct:pct} of enemy health.",
			effects = { { fx = "PctCur", shape = "Target", pct = 0.04, bossMul = 0.35 } },
		},
		evo2 = {
			id = "threepart",
			on = "Nth",
			every = 3,
			txt = "Every {every:ord} hit cuts {fx1.count} enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Strong", count = 3, spread = true, mul = 2 } },
		},
	},
	M08 = {
		meters = { spirits = { max = 20 } },
		hit = { txt = "Each kill: +{x2.fx1.perMul:pct} damage, stacks 20 times." },
		extra = {
			{ id = "absorb", on = "KillA", effects = { { fx = "Charge", key = "spirits", add = 1 } } },
			{
				id = "flow",
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "spirits", perMul = 0.03 } },
			},
		},
		skill = {
			id = "swarm",
			on = "Nth",
			every = 5,
			txt = "Every {every:ord} hit: spirits bite {fx1.count} enemies, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.9 } },
		},
		merge = {
			id = "tide",
			name = "Spirit Flood",
			txt = "Hits all enemies: {fx1.mul:pct} damage per pip, {fx2.amount:pct} slow.",
			effects = {
				{ fx = "Dmg", shape = "All", mul = 2.6, perPip = "dmg" },
				{ fx = "Slow", amount = 0.4, secs = 4, to = "all" },
			},
		},
		ult = {
			id = "spiral",
			txt = "Uzumaki blasts all enemies: {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 8 } },
		},
		evo1 = {
			id = "legion",
			on = "Nth",
			every = 2,
			txt = "Every {every:ord} hit: {fx1.count} more spirits bite, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 0.8 } },
		},
		evo2 = {
			id = "eye",
			on = "Cd",
			every = 6,
			txt = "Every {every:secs}: spirit storm, {fx1.dps:pct} damage/s, {fx1.slow:pct} slow.",
			effects = { { fx = "Zone", at = "Front", radius = 12, dps = 2, secs = 5, slow = 0.4 } },
		},
	},
	M09 = {
		hit = { txt = "Blunt blade deals 100% damage." },
		skill = {
			id = "ratio",
			on = "Nth",
			every = 7,
			txt = "Every {every:ord} hit: {fx1.mul:pct} damage to the toughest enemy.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 7 } },
		},
		merge = {
			id = "grid",
			name = "Overtime",
			txt = "All dice: +{fx1.add:pct} damage for {fx1.secs:secs} per pip.",
			effects = { { fx = "Emp", who = "All", add = 0.5, secs = 3, perPip = "dur" } },
		},
		ult = {
			id = "closing",
			txt = "Gigantic cut: {fx1.mul:pct} damage to the toughest enemy.",
			effects = { { fx = "Dmg", shape = "Strong", mul = 26 } },
		},
		bond = {
			id = "contract",
			when = { With = "S06" },
			who = "All",
			dmg = 0.6,
			txt = "With Jagu: all dice deal +{dmg:pct} damage.",
		},
		evo1 = {
			id = "collapse",
			on = "Cd",
			every = 7,
			txt = "Every {every:secs}: stuns all enemies {fx2.secs:secs}, {fx1.mul:pct} damage.",
			effects = { { fx = "Dmg", shape = "All", mul = 2.2 }, { fx = "Stun", secs = 1, to = "victims" } },
		},
		evo2 = {
			id = "seventenths",
			on = "Nth",
			every = 7,
			txt = "Every {every:ord} hit: {fx2.mul:pct} damage, removes {fx1.pct:pct} health.",
			effects = {
				{ fx = "PctCur", shape = "Strong", pct = 0.2, bossMul = 0.15 },
				{ fx = "Dmg", shape = "Strong", mul = 5 },
			},
		},
	},
}
