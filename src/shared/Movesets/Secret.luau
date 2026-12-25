-- Secret dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
return {

	-- S03 Revenant (Rift Dungeon): the fallen join you. A board-wide passive, shadow allies from kills, an army-surge tap.
	-- Core (Config/Dice): shadow bolt; every 15th hit drains 10% current health from all enemies (bosses 2.5%), the pip 1 `drain` move.
	S03 = {
		moves = {
			{
				id = "drain",
				pip = 1,
				on = "Nth",
				every = 15,
				effects = { { fx = "PctCur", shape = "All", pct = 0.1, bossMul = 0.25 } },
			},
			{
				id = "rise",
				pip = 3,
				on = "KillA",
				every = 5,
				txt = "Every {every:ord} kill: a shadow ally fights until wave end, max {fx1.cap:num}.",
				effects = { { fx = "Shadow", cap = 3, capEvo = 6, mul = 0.25, wavesEvo = 3 } },
			},
			{
				id = "reckon",
				pip = 3,
				on = "Leak",
				cooldown = 30,
				txt = "Life lost ({cooldown:secs} cd): drain {fx1.pct:pct} current health from all.",
				effects = { { fx = "PctCur", shape = "All", pct = 0.04, bossMul = 0.25 } },
			},
			-- The monarch and his knight: each fights harder while the other is on the board (the S04 half is `fealty`).
			{ id = "sovereign", pip = 3, on = "Passive", dmg = 0.6, spd = 0.3, when = { With = "S04" } },
			{ id = "dominion", pip = 5, on = "Passive", who = "All", dmg = 0.1, spd = 0.06 },
			{
				id = "cower",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				txt = "Boss spawns: +{fx1.amount:pct} damage taken {fx1.secs:secs}, sealed {fx2.secs:secs}.",
				effects = { { fx = "Weak", amount = 0.2, secs = 8 }, { fx = "Seal", secs = 4 } },
			},
			-- Evo 1: the strongest enemy is seized and slammed. Evo 2: chained bolts, and Muster also freezes the lane.
			{
				id = "seize",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 6,
				txt = "Every {every:secs}: pull back the strongest enemy, slam it {fx2.mul:pct}, all take {fx3.mul:pct}.",
				effects = {
					{ fx = "Pull", to = "strong", frac = 0.4, bossMul = 0 },
					{ fx = "Dmg", shape = "Strong", mul = 10 },
					{ fx = "Dmg", shape = "All", mul = 3.5 },
				},
			},
			{
				id = "chainbolt",
				pip = 7,
				evo = 2,
				on = "Nth",
				every = 3,
				txt = "Every {every:ord} hit: chain {fx1.count:num} enemies for {fx1.mul:pct}.",
				effects = { { fx = "Dmg", shape = "Chain", count = 4, mul = 2.5 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 }, -- signature rows are never scaled, so muster / march carry the final numbers
			moves = {
				{
					id = "muster",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 6, boss = true },
					txt = "Tap: army surge for {fx1.secs:secs}.",
					effects = {
						{ fx = "Arise", secs = 11 },
						{ fx = "Freeze", to = "all", secs = 3, bossSlow = 0.5, evo = 2 },
					},
				},
				{
					id = "march",
					on = "KillA",
					window = "arise",
					txt = "Surge kills: a shadow hits the front for {fx1.share:pct} fallen health.",
					effects = { { fx = "ShadowHit", share = 0.11 } },
				},
			},
		},
	},

	-- S04 Sanguine (Crimson Knight boss drop): a sworn duellist. Kills are oaths (floating blades), blades chain, answer a leak, challenge
	-- the boss and are loosed in one finishing strike. Core (Config/Dice): the slash hits the front enemy; its pip 1 `slash` pierces 2 more.
	S04 = {
		meters = { oath = { max = 8 } },
		moves = {
			{ id = "slash", pip = 1, on = "Hit", effects = { { fx = "Pierce", count = 2, mul = 0.4 } } },
			{
				id = "bladeoath",
				txt = "On kill: +{fx1.add:num} oath",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Charge", key = "oath", add = 1 } },
			},
			{
				id = "flyingblade",
				pip = 7,
				on = "Nth",
				every = 6,
				effects = { { fx = "Dmg", shape = "Chain", count = 4, mul = 1.5 } },
			},
			{
				id = "oathedge",
				txt = "Each hit: +{fx1.perMul:pct} damage per oath",
				pip = 5,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "oath", perMul = 0.04 } },
			},
			{
				id = "challenge",
				txt = "Boss spawns: +{fx1.amount:pct} damage taken, {fx2.amount:pct} slower, {fx1.secs:secs}",
				pip = 5,
				on = "Spawn",
				kinds = { Boss = true },
				effects = {
					{ fx = "Weak", amount = 0.2, secs = 8 },
					{ fx = "Slow", amount = 0.2, secs = 8 },
					{ fx = "Seal", secs = 3, evo = 1 },
				},
			},
			{
				id = "retort",
				txt = "Life lost ({cooldown:secs} cd): all enemies take {fx1.mul:pct} damage",
				pip = 5,
				on = "Leak",
				cooldown = 30,
				effects = { { fx = "Dmg", shape = "All", mul = 3 } },
			},
			{ id = "fealty", pip = 3, on = "Passive", dmg = 0.6, spd = 0.3, when = { With = "S03" } },
			{ id = "vigil", pip = 5, on = "Passive", dmg = 0.1, spd = 0.05 },
			-- Evo 2: a second vow, every hit quickens the duellist (the Tap adds a longer surge).
			{
				id = "second",
				pip = 7,
				evo = 2,
				on = "Hit",
				effects = { { fx = "Emp", who = "Self", add = 0.15, secs = 3 } },
			},
			{
				id = "crimsonvow",
				pip = 3,
				txt = "Tap ({cooldown:secs} cd): oath spent, strongest takes {fx1.mul:pct} +{fx1.perMul:pct} each, weak foes fall",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Strong", mul = 6, perKey = "oath", perMul = 0.4, spend = "oath" },
					{ fx = "Exec", pct = 0.1, bossPct = 0.03 },
					{ fx = "Emp", who = "Self", add = 0.3, secs = 6, evo = 2 },
				},
			},

			-- Evo 1: the oath blades fight on their own.
			{
				id = "swornblades",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 1.2 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, count = 1.5 }, -- perMul is never scaled and signature rows carry final numbers
			moves = {
				{
					id = "bladestorm",
					txt = "Every {every:secs}: {fx1.count:num} blades, {fx1.mul:pct} each, +{fx1.perMul:pct} per oath",
					on = "Cd",
					every = 9,
					effects = { { fx = "Dmg", shape = "Rand", count = 6, mul = 0.75, perKey = "oath", perMul = 0.06 } },
				},
			},
		},
	},

	-- S01 Abductor: abduction. Gather and hold: a tug and lift, a beam zone, a boss seal, an MP trickle, a Tap that lifts the lane.
	-- True lane removal does not exist, the lift is a freeze plus a percent cut. Core: the tug pulls the target back 5% (a boss 1%) and
	-- every 12th hit lifts it (30%, never a boss) for +200% (the pip 1 `tug` and `lift` moves).
	S01 = {
		moves = {
			{ id = "tug", pip = 1, on = "Hit", effects = { { fx = "Pull", frac = 0.05, bossMul = 0.2, gap = 3 } } },
			{
				id = "lift",
				txt = "Every {every:ord} hit: lift, pull back {fx1.frac:pct}, hit {fx2.mul:pct}",
				pip = 1,
				on = "Nth",
				every = 12,
				effects = {
					{ fx = "Pull", frac = 0.3, bossMul = 0 },
					{ fx = "Dmg", shape = "Target", mul = 2 },
				},
			},
			{
				id = "beam",
				txt = "Every {every:secs}: beam zone {fx1.radius:studs}, {fx1.secs:secs}, slow {fx1.slow:pct}, pulls enemies in",
				pip = 3,
				on = "Cd",
				every = 6,
				effects = {
					{ fx = "Zone", at = "Front", radius = 10, secs = 4, dps = 0.3, slow = 0.3 },
					{ fx = "Gather", shape = "Zone", radius = 10, frac = 0.15, maxShift = 8 },
				},
			},
			{
				id = "warden",
				txt = "Boss spawns: seal {fx1.secs:secs}, it takes +{fx2.amount:pct} damage",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 5 }, { fx = "Weak", amount = 0.25, secs = 5 } },
			},
			{
				id = "tithe",
				txt = "On kill ({cooldown:secs} cd): +{fx1.cost:num} summons of MP",
				pip = 5,
				on = "Kill",
				cooldown = 1,
				effects = { { fx = "MP", cost = 0.15 } },
			},
			{
				id = "escort",
				pip = 7,
				on = "Cd",
				every = 6,
				effects = { { fx = "Emp", who = "Mate", add = 0.15, secs = 5 } },
			},
			{ id = "hull", pip = 5, on = "Passive", dmg = 0.20, spd = 0.10 },
			-- Evo 1 Armada, Evo 2 Descent (raise numbers only)
			{
				id = "armada",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.25 } },
			},
			{ id = "descent", pip = 7, evo = 2, on = "Hit", effects = { { fx = "Dmg", shape = "All", mul = 0.12 } } },
			{
				id = "abduct",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): freeze all {fx1.secs:secs}, cut {fx2.pct:pct} max health, hit {fx3.mul:pct}",
				on = "Tap",
				cooldown = 50,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Freeze", to = "all", secs = 2.5, bossSlow = 0.5 },
					{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.5 },
					{ fx = "Dmg", shape = "All", mul = 1.35 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25, frac = 1.5 },
			moves = {},
		},
	},

	-- S02 Ruinshrine: a shrine of cuts. A bleeding slash volley, percent cuts, a flame arrow, a finger per wave cleared, a shrine Tap.
	-- Core: the volley hits the target and 2 behind for 25%, all bleed 8%/s for 3s (the pip 1 `volley` move; base 38000).
	S02 = {
		meters = { fingers = { max = 20 } },
		moves = {
			{
				id = "volley",
				txt = "Every hit: pierce {fx2.count:num} for {fx2.mul:pct}, all bleed {fx1.dps:pct}/s for {fx1.secs:secs}",
				pip = 1,
				on = "Hit",
				effects = {
					{ fx = "Bleed", dps = 0.08, secs = 3 },
					{ fx = "Dmg", shape = "Behind", count = 2, mul = 0.25 },
					{ fx = "Bleed", to = "victims", dps = 0.08, secs = 3 },
				},
			},
			{
				id = "cleave",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "PctCur", shape = "Target", pct = 0.04, bossMul = 0.25 } },
			},
			{
				id = "sweep",
				pip = 3,
				on = "Nth",
				every = 3,
				effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.4 } },
			},
			{ id = "scar", pip = 5, on = "Kill", effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.3 } } },
			{
				id = "arrow",
				txt = "Every {every:secs}: arrow {fx1.mul:pct} and burn, blast {fx3.radius:studs}",
				pip = 7,
				on = "Cd",
				every = 15,
				effects = {
					{ fx = "Dmg", shape = "Strong", mul = 2.25 },
					{ fx = "Burn", to = "strong", dps = 0.6, secs = 6 },
					{ fx = "Zone", at = "Front", radius = 12.5, secs = 1, dps = 1.1 },
				},
			},
			{
				id = "finger",
				txt = "Wave clear: +{fx1.add:num} finger",
				pip = 5,
				on = "Clear",
				effects = { { fx = "Charge", key = "fingers", add = 1 } },
			},
			{
				id = "feast",
				txt = "Each finger: +{fx1.perMul:pct} damage",
				pip = 5,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "fingers", perMul = 0.015 } },
			},
			-- Evo 1 Full Fingers: a wider volley and speed on a kill. Evo 2 King (needs Raid Tokens): cuts on every
			-- hit, a cut that splits the world, a boss opened by a fifth of its health, and a shrine that executes.
			{
				id = "wide",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Behind", count = 4, mul = 0.9 } },
			},
			{
				id = "ten",
				pip = 7,
				evo = 1,
				on = "Kill",
				effects = { { fx = "Haste", who = "Self", add = 0.1, secs = 4, stacks = 3 } },
			},
			{
				id = "king",
				txt = "Hits cut {fx1.pct:pct} health",
				pip = 7,
				evo = 2,
				on = "Hit",
				effects = { { fx = "PctCur", shape = "Target", pct = 0.05, bossMul = 0.35 } },
			},
			{
				id = "twin",
				txt = "All take {fx1.mul:pct} every {every:secs}",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 6,
				effects = { { fx = "Dmg", shape = "All", mul = 4 } },
			},
			{
				id = "rule",
				txt = "Boss spawns: -{fx1.pct:pct} max health",
				pip = 7,
				evo = 2,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "PctMax", shape = "Target", pct = 0.15, bossMul = 1 } },
			},
			{
				id = "shrine",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): zone {fx1.radius:studs} {fx1.secs:secs}, all lose {fx2.pct:pct} max health",
				on = "Tap",
				cooldown = 60,
				auto = { enemies = 8, boss = true },
				effects = {
					{ fx = "Zone", at = "Front", radius = 16, secs = 6.5, dps = 0.5 },
					{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.1 },
					{ fx = "Exec", pct = 0.15, bossPct = 0.05, evo = 2 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
			moves = {},
		},
	},
	-- S05 Soulbound (raid drop, Cursed School): a ringed swordsman and the queen bound to him. The Tap works from pip 1: the queen arrives,
	-- every die is empowered and the strongest enemy is struck. She guards from pip 3, borrowed techniques repeat a neighbour's last move.
	S05 = {
		moves = {
			{
				id = "queen",
				txt = "Tap: the queen arrives",
				pip = 1,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Emp", who = "All", add = 0.8, secs = 10 },
					{ fx = "Dmg", shape = "Strong", mul = 8 },
					{ fx = "Dmg", shape = "All", mul = 6, evo = 1 },
					{ fx = "Reset", who = "All", evo = 2 },
				},
			},
			{ id = "claw", pip = 3, on = "Nth", every = 4, effects = { { fx = "Dmg", shape = "Strong", mul = 2.5 } } },
			{
				id = "borrow",
				txt = "Every {every:secs}: repeat the last move of an adjacent die",
				pip = 3,
				on = "Cd",
				every = 4,
				effects = { { fx = "Mimic" } },
			},
			{ id = "devotion", pip = 3, on = "Passive", who = "All", dmg = 0.4, spd = 0.2 },
			{ id = "bond", pip = 5, on = "Passive", dmg = 0.8, spd = 0.4, when = { With = "M07" } },
			{
				id = "blades",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 3,
				effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.8 } },
			},
			{
				id = "vowfield",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 8,
				effects = {
					{ fx = "Dmg", shape = "All", mul = 3 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 5 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.3, dur = 1.25 },
			moves = {
				{
					id = "purelove",
					txt = "Every {every:secs}: a beam hits all for {fx1.mul:pct} and cuts {fx2.pct:pct} max health",
					on = "Cd",
					every = 10,
					effects = {
						{ fx = "Dmg", shape = "All", mul = 4 },
						{ fx = "PctMax", shape = "All", pct = 0.05, bossMul = 0.5 },
					},
				},
			},
		},
	},
	-- S06 Caldera (raid drop, Shibuya): a living volcano. Everything it touches burns, burning enemies take more, and the Tap drops the sky.
	S06 = {
		moves = {
			{ id = "lava", pip = 1, on = "Hit", effects = { { fx = "Burn", dps = 0.25, secs = 5 } } },
			{
				id = "scorch",
				txt = "Hits on a burning enemy: +{fx1.mul:pct}",
				pip = 3,
				on = "Hit",
				when = { Burning = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 0.5 } },
			},
			{
				id = "vents",
				txt = "Every {every:ord} attack: vents burn the front for {fx1.dps:pct}/s, slow {fx1.slow:pct}",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Zone", at = "Front", radius = 10, secs = 4, dps = 0.4, slow = 0.2 } },
			},
			{
				id = "beetles",
				txt = "Every {every:ord} attack: {fx1.count} magma beetles hit for {fx1.mul:pct} and burn",
				pip = 5,
				on = "Nth",
				every = 5,
				effects = {
					{ fx = "Dmg", shape = "Rand", count = 4, mul = 0.6 },
					{ fx = "Burn", to = "victims", dps = 0.15, secs = 4 },
				},
			},
			{ id = "overheat", pip = 5, on = "Passive", who = "All", dmg = 0.6, spd = 0.25, when = { With = "M09" } },
			{ id = "furnace", pip = 5, on = "Passive", who = "All", dmg = 0.15 },
			{
				id = "eruption",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 7,
				effects = { { fx = "Dmg", shape = "All", mul = 2.5 }, { fx = "Burn", to = "all", dps = 0.4, secs = 5 } },
			},
			{
				id = "crater",
				txt = "Every {every:secs}: cuts {fx1.pct:pct} max health, enemies take +{fx2.amount:pct} damage",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 9,
				effects = {
					{ fx = "PctMax", shape = "All", pct = 0.05, bossMul = 0.2 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 6 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.3, dur = 1.25 },
			moves = {
				{
					id = "skyfall",
					txt = "Tap ({cooldown:secs} cd): the meteor hits all for {fx1.mul:pct}, the toughest for {fx2.mul:pct} more",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Dmg", shape = "All", mul = 4 },
						{ fx = "Dmg", shape = "Strong", mul = 7 },
						{ fx = "Burn", to = "all", dps = 0.6, secs = 6 },
					},
				},
			},
		},
	},
	-- S07 Patchwork (Cursed School Infinite, Seam Shifter): the die that is made of your other dice (Rules/Board.Sew). Its own moves are thread.
	S07 = {
		sews = { 2, 3, 4 }, -- sewn dice it carries, per evolution stage
		moves = {
			{ id = "seams", pip = 3, on = "Passive", per = "Sewn", max = 4, dmg = 0.25 },
			{
				id = "stitch",
				txt = "Every {every:ord} hit: thread ties {fx1.count:num} enemies, {fx1.mul:pct} damage, stun {fx2.secs:secs}",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Rand", count = 3, mul = 1 },
					{ fx = "Stun", to = "victims", secs = 1 },
				},
			},
			{
				id = "unravel",
				txt = "Tap ({cooldown:secs} cd): the floor opens: all take {fx1.mul:pct}, +{fx2.amount:pct} damage taken {fx2.secs:secs}",
				pip = 5,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 4 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 6 },
				},
			},
			{
				id = "fist",
				txt = "Every {every:secs}: a puppet fist hits the toughest for {fx1.mul:pct}",
				pip = 5,
				on = "Cd",
				every = 9,
				effects = { { fx = "Dmg", shape = "Strong", mul = 4 } },
			},
			{
				id = "crown",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 3,
				effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 1.2 } },
			},
			{
				id = "masterpiece",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 7,
				effects = { { fx = "Dmg", shape = "All", mul = 3 }, { fx = "Emp", who = "All", add = 0.15, secs = 6 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.4, dur = 1.25 },
			moves = {
				{
					id = "spools",
					txt = "Every {every:secs}: needles fence {fx1.radius:studs}, {fx1.dps:pct}/s, slow {fx1.slow:pct}, {fx1.secs:secs}",
					on = "Cd",
					every = 12,
					effects = { { fx = "Zone", at = "Front", radius = 14, secs = 5, dps = 1.5, slow = 0.4 } },
				},
			},
		},
	},
}
