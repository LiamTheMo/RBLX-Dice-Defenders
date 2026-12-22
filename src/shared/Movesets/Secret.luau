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
				every = 10,
				txt = "Every {every:secs}: pull back the strongest enemy, slam it for {fx2.mul:pct}.",
				effects = {
					{ fx = "Pull", to = "strong", frac = 0.4, bossMul = 0 },
					{ fx = "Dmg", shape = "Strong", mul = 4 },
				},
			},
			{
				id = "chainbolt",
				pip = 7,
				evo = 2,
				on = "Nth",
				every = 3,
				txt = "Every {every:ord} hit: chain {fx1.count:num} enemies for {fx1.mul:pct}.",
				effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 1.5 } },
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
				pip = 3,
				on = "Nth",
				every = 6,
				effects = { { fx = "Dmg", shape = "Chain", count = 3, mul = 1 } },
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
				{
					id = "crimsonvow",
					txt = "Tap ({cooldown:secs} cd): oath spent, strongest takes {fx1.mul:pct} +{fx1.perMul:pct} each, weak foes fall",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 5, boss = true },
					effects = {
						{ fx = "Dmg", shape = "Strong", mul = 9, perKey = "oath", perMul = 0.4, spend = "oath" },
						{ fx = "Exec", pct = 0.1, bossPct = 0.03 },
						{ fx = "Emp", who = "Self", add = 0.3, secs = 6, evo = 2 },
					},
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
				pip = 5,
				on = "Cd",
				every = 6,
				effects = { { fx = "Emp", who = "Mate", add = 0.15, secs = 4 } },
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
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25, frac = 1.5 },
			moves = {
				{
					id = "abduct",
					txt = "Tap ({cooldown:secs} cd): freeze all {fx1.secs:secs}, cut {fx2.pct:pct} max health, hit {fx3.mul:pct}",
					on = "Tap",
					cooldown = 50,
					auto = { enemies = 6, boss = true },
					effects = {
						{ fx = "Freeze", to = "all", secs = 3, bossSlow = 0.5 },
						{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.5 },
						{ fx = "Dmg", shape = "All", mul = 2 },
					},
				},
			},
		},
	},

	-- S02 Ruinshrine: a shrine of cuts. A bleeding slash volley, percent cuts, a flame arrow, a finger per wave cleared, a shrine Tap.
	-- Core: the volley hits the target and 2 behind for 50%, all bleed 15%/s for 3s (the pip 1 `volley` move; base 13000).
	S02 = {
		meters = { fingers = { max = 20 } },
		moves = {
			{
				id = "volley",
				txt = "Every hit: pierce {fx2.count:num} for {fx2.mul:pct}, all bleed {fx1.dps:pct}/s for {fx1.secs:secs}",
				pip = 1,
				on = "Hit",
				effects = {
					{ fx = "Bleed", dps = 0.15, secs = 3 },
					{ fx = "Dmg", shape = "Behind", count = 2, mul = 0.5 },
					{ fx = "Bleed", to = "victims", dps = 0.15, secs = 3 },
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
				effects = { { fx = "Dmg", shape = "Behind", count = 3, mul = 0.8 } },
			},
			{ id = "scar", pip = 5, on = "Kill", effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = 0.6 } } },
			{
				id = "arrow",
				txt = "Every {every:secs}: arrow {fx1.mul:pct} and burn, blast {fx3.radius:studs}",
				pip = 5,
				on = "Cd",
				every = 15,
				effects = {
					{ fx = "Dmg", shape = "Strong", mul = 3 },
					{ fx = "Burn", to = "strong", dps = 0.8, secs = 5 },
					{ fx = "Zone", at = "Front", radius = 10, secs = 1, dps = 1.5 },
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
			-- Evo 1 Full Fingers: a wider volley and speed on a kill. Evo 2 King: faster cuts, a second arrow, the boss is opened.
			{
				id = "wide",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Behind", count = 4, mul = 0.3 } },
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
				txt = "Every {every:ord} hit: cut {fx1.pct:pct} current health",
				pip = 7,
				evo = 2,
				on = "Nth",
				every = 2,
				effects = { { fx = "PctCur", shape = "Target", pct = 0.05, bossMul = 0.25 } },
			},
			{
				id = "twin",
				txt = "Every {every:secs}: second arrow {fx1.mul:pct} and burn",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 10,
				effects = {
					{ fx = "Dmg", shape = "Strong", mul = 3 },
					{ fx = "Burn", to = "strong", dps = 0.8, secs = 5 },
				},
			},
			{
				id = "rule",
				txt = "Boss spawns: cut {fx1.pct:pct} of its max health",
				pip = 7,
				evo = 2,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "PctMax", shape = "Target", pct = 0.05, bossMul = 1 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.25 },
			moves = {
				{
					id = "shrine",
					txt = "Tap ({cooldown:secs} cd): zone {fx1.radius:studs} {fx1.secs:secs}, all lose {fx2.pct:pct} max health",
					on = "Tap",
					cooldown = 60,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Zone", at = "Front", radius = 20, secs = 8, dps = 1.5 },
						{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.1 },
					},
				},
			},
		},
	},
}
