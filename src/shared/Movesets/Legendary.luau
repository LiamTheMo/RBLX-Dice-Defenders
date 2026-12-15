-- Legendary dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Pip 1-2 is each die's own core (Config/Dice + the board-fill / link / growth rules); pip 3 = new abilities, pip 5 = a passive or a
-- second ability, pip 7 = the capstone (scale + one signature), Evo rows on top. Numbers are real values (tuned by tools/sim later).
-- Engine notes: a Cd move runs with no gate (its `when` / `cooldown` are ignored), so conditional capstones use Nth; a die has ONE Tap.
return {
	-- L01 Time Seal (Cursed City): the clock die. Boss rift, panic freeze, then Time Stop.
	L01 = {
		moves = {
			{
				id = "seal",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Freeze", secs = 3, bossSlow = 0.4 }, { fx = "Seal", secs = 6 } },
			},
			{
				id = "stutter",
				pip = 3,
				on = "Nth",
				every = 8,
				effects = { { fx = "Pull", frac = 0.06 } },
			},
			{
				id = "panic",
				pip = 5,
				on = "Leak",
				cooldown = 30,
				effects = { { fx = "Freeze", to = "all", secs = 2, bossSlow = 0.3 } },
				txt = "On life lost ({cooldown:cd}): freeze all enemies {fx1.secs:secs}, bosses slowed {fx1.bossSlow:pct}",
			},
			{ id = "flow", pip = 5, on = "Passive", spd = 0.15 },
			-- Evo 1: Time Stop ends with a rewind. Evo 2: it also resets every timer (Duel: silences the opponent).
		},
		capstone = {
			scale = { dur = 1.25, buff = 1.25, frac = 1.5 },
			moves = {
				{
					id = "stop",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Freeze", to = "all", secs = 3, bossSlow = 0.5 },
						{ fx = "Haste", who = "All", add = 0.4, secs = 4 },
						{ fx = "Pull", to = "all", frac = 0.1, evo = 1 },
						{ fx = "Reset", who = "All", evo = 2 },
						{ fx = "DSilence", secs = 2, evo = 2 },
					},
					txt = "Tap ({cooldown:cd}): freeze all {fx1.secs:secs}, bosses {fx1.bossSlow:pct} slower, dice +{fx2.add:pct} speed",
				},
			},
		},
	},

	-- L02 Spiral Gear (Spiral Town): the board-twist die. Refunds, wildcards, pip lifts, then a spiral turn of a row.
	L02 = {
		moves = {
			{
				id = "rebate",
				pip = 3,
				on = "MergeA",
				effects = { { fx = "MP", cost = 0.5 } },
				txt = "On every merge: refund {fx1.cost:num} of a summon",
			},
			{ id = "wild", pip = 3, on = "Summon", every = 6, effects = { { fx = "Wild" } } },
			{ id = "lift", pip = 5, on = "MergeA", chance = 0.2, effects = { { fx = "Pip", who = "Trig", n = 1 } } },
			{ id = "spin", pip = 5, on = "Passive", spd = 0.15, who = "Nei" },
			{ id = "infinite", pip = 7, evo = 1, on = "Wave", effects = { { fx = "Spawn", n = 1 } } },
		},
		capstone = {
			scale = { buff = 1.5 },
			moves = {
				{
					id = "turn",
					on = "Tap",
					cooldown = 40,
					auto = { enemies = 6, boss = true },
					effects = { { fx = "Rotate", n = 1 }, { fx = "Emp", who = "Row", add = 0.5, secs = 8 } },
					txt = "Tap ({cooldown:cd}): rotate this row {fx1.n:num} cell, row +{fx2.add:pct} damage {fx2.secs:secs}",
				},
			},
		},
	},

	-- L03 Beam Line (Spiral Town): row-fire die. Periodic pierce beam, crit bore, row sync, full-row double beam.
	L03 = {
		moves = {
			{ id = "beam", pip = 3, on = "Cd", every = 6, effects = { { fx = "Dmg", shape = "All", mul = 0.6 } } },
			{ id = "bore", pip = 3, on = "Crit", effects = { { fx = "Pierce", count = 3, mul = 1 } } },
			{
				id = "sync",
				pip = 5,
				on = "Nth",
				every = 5,
				effects = {
					{ fx = "Emp", who = "Row", add = 0.4, secs = 4 },
					{ fx = "Boon", add = 0.2, secs = 4, evo = 1 },
				},
			},
			{ id = "line", pip = 5, on = "Passive", dmg = 0.15, who = "Row", when = { Row = true } },
		},
		capstone = {
			scale = { dmg = 1.5, count = 2, dur = 1.25 },
			moves = {
				{
					id = "fullbeam",
					on = "Nth",
					every = 8,
					when = { Row = true },
					effects = {
						{ fx = "Weak", to = "all", amount = 0.2, secs = 4 },
						{ fx = "Dmg", shape = "All", mul = 1.5 },
					},
					txt = "Full row, every {every:ord} hit: hit all for {fx2.mul:pct}, all take +{fx1.amount:pct}",
				},
			},
		},
	},

	-- L04 Sky Spire (Spiral Town): smite die. Halfway pillar, last-chance pillar, lingering light, Spire Strike.
	L04 = {
		moves = {
			{
				id = "pillar",
				pip = 3,
				on = "Lane",
				at = 0.5,
				cooldown = 4,
				effects = { { fx = "Dmg", shape = "Crosser", mul = 2.5 }, { fx = "Stun", to = "victims", secs = 1 } },
				txt = "Enemy at {at:pct} of the lane: {fx1.mul:pct} damage, stun {fx2.secs:secs}",
			},
			{
				id = "last",
				pip = 3,
				on = "Lane",
				at = 0.9,
				cooldown = 8,
				effects = { { fx = "Dmg", shape = "Crosser", mul = 4 } },
			},
			{
				id = "linger",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Zone", at = "Target", radius = 8, secs = 4, dps = 0.5, slow = 0.25 } },
			},
			{ id = "smite", pip = 5, on = "Passive", vs = { Brute = 0.3, Boss = 0.3 } },
			-- Evo 1: a leak is answered once or twice a match: flare, and the life comes back.
			{
				id = "save",
				pip = 7,
				evo = 1,
				on = "Leak",
				effects = { { fx = "Dmg", shape = "All", mul = 3 }, { fx = "Life", n = 1, cap = 2 } },
				txt = "On life lost: {fx1.mul:pct} to all, restore {fx2.n:num} life, max {fx2.cap:num} per match",
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, radius = 1.5 },
			moves = {
				{
					id = "strike",
					on = "Cd",
					every = 20,
					effects = { { fx = "Dmg", shape = "Strong", mul = 8 }, { fx = "Stun", to = "victims", secs = 2 } },
				},
			},
		},
	},

	-- L05 Rune Grid (Rift Dungeon): whole-board die. Summon pulses, wave power-ups, refunds, full-board Overload.
	L05 = {
		moves = {
			{ id = "light", pip = 3, on = "Summon", effects = { { fx = "Haste", who = "All", add = 0.15, secs = 3 } } },
			{ id = "level", pip = 3, on = "Wave", effects = { { fx = "Emp", who = "All", add = 0.2, secs = 8 } } },
			{
				id = "refund",
				pip = 5,
				on = "MergeA",
				effects = { { fx = "MP", cost = 0.5 } },
				txt = "On every merge: refund {fx1.cost:num} of a summon",
			},
			{ id = "glow", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1, who = "All", when = { Board = true } },
			-- Evo 1: the teammate's summons light your runes too.
			{
				id = "link",
				pip = 7,
				evo = 1,
				on = "Ally",
				of = "Summon",
				effects = { { fx = "Haste", who = "Mate", add = 0.15, secs = 3 } },
			},
		},
		capstone = {
			scale = { buff = 1.5, dur = 1.5 },
			moves = {
				{
					id = "overload",
					on = "Nth",
					every = 10,
					when = { Board = true },
					cooldown = 15,
					effects = {
						{ fx = "Emp", who = "All", add = 0.5, secs = 6 },
						{ fx = "Dmg", shape = "All", mul = 2 },
					},
					txt = "Every {every:ord} hit, full board: all dice +{fx1.add:pct} damage {fx1.secs:secs}, hit all for {fx2.mul:pct}",
				},
			},
		},
	},

	-- L06 Shrine Gate (Cursed City): variety die. Offerings, sigil cuts, merge blessings, the Open Shrine domain.
	L06 = {
		moves = {
			{ id = "offer", pip = 3, on = "Summon", when = { Types = 3 }, effects = { { fx = "MP", cost = 0.5 } } },
			{
				id = "cut",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Zone", mul = 1.2, radius = 8 },
					{ fx = "Bleed", to = "victims", dps = 0.3, secs = 4 },
				},
			},
			{
				id = "bless",
				pip = 5,
				on = "MergeA",
				effects = { { fx = "Emp", who = "Rand", n = 2, add = 0.25, secs = 4 } },
				txt = "On every merge: {fx1.n:num} random dice +{fx1.add:pct} damage for {fx1.secs:secs}",
			},
			{ id = "vow", pip = 5, on = "Passive", dmg = 0.1, when = { Types = 4 } },
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25, buff = 1.25 },
			moves = {
				{
					id = "shrine",
					on = "Nth",
					every = 12,
					cooldown = 25,
					-- Evo 1: the domain also silences a Duel opponent and rushes your teammate's dice
					effects = {
						{ fx = "Zone", at = "Front", radius = 70, secs = 6, dps = 0.8, slow = 0.2 },
						{ fx = "DSilence", secs = 2, evo = 1 },
						{ fx = "Boon", add = 0.2, secs = 6, evo = 1 },
					},
					txt = "Every {every:ord} hit: a {fx1.radius:studs} zone for {fx1.secs:secs}, {fx1.dps:pct} damage/s, slow {fx1.slow:pct}",
				},
			},
		},
	},

	-- L07 Rank Break (Rift Dungeon): armour-breaker. Streak weakness, crit curse, kill shockwave, Rank Collapse.
	L07 = {
		moves = {
			{
				id = "crack",
				pip = 3,
				on = "Hit",
				streak = 3,
				effects = {
					{ fx = "Weak", amount = 0.15, secs = 4 },
					{ fx = "Curse", amount = 0.1, secs = 30, stacks = 3, evo = 1 },
				},
			},
			{
				id = "scar",
				pip = 3,
				on = "Crit",
				effects = { { fx = "Curse", amount = 0.1, secs = 5, stacks = 3, store = 0.5 } },
			},
			{
				id = "shock",
				pip = 5,
				on = "Kill",
				effects = { { fx = "Dmg", shape = "Zone", mul = 1.5, radius = 8 } },
			},
			{ id = "rank", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1 },
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.5, buff = 1.25 },
			moves = {
				{
					id = "collapse",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Weak", to = "strong", amount = 0.3, secs = 6 },
						{ fx = "Dmg", shape = "Strong", mul = 8 },
					},
					txt = "Tap ({cooldown:cd}): toughest enemy +{fx1.amount:pct} damage taken for {fx1.secs:secs}, then hit for {fx2.mul:pct}",
				},
			},
		},
	},

	-- L08 Bamboo (Moonlit Mountain): growth die. Slow patches, splinters, wave payouts, the Bamboo Forest root.
	L08 = {
		moves = {
			{
				id = "grove",
				pip = 3,
				on = "Lane",
				at = 0.5,
				cooldown = 5,
				effects = { { fx = "Zone", at = "Target", radius = 10, secs = 5, dps = 0.3, slow = 0.3 } },
				txt = "Enemy at {at:pct}: a bamboo patch, {fx1.radius:studs}, {fx1.secs:secs}, slow {fx1.slow:pct}, {fx1.dps:pct} damage/s",
			},
			{ id = "shard", pip = 3, on = "Nth", every = 6, effects = { { fx = "Pierce", count = 2, mul = 0.8 } } },
			{
				id = "harvest",
				pip = 5,
				on = "Clear",
				effects = { { fx = "MP", cost = 1 } },
				txt = "Each wave clear: refund {fx1.cost:num} summon of MP",
			},
			{ id = "sap", pip = 5, on = "Passive", spd = 0.1 },
			-- Evo 1: Ancient Grove, the grove feeds the teammate too.
			{
				id = "ancient",
				pip = 7,
				evo = 1,
				on = "Clear",
				effects = { { fx = "Emp", who = "Mate", add = 0.15, secs = 30 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.5, radius = 1.5 },
			moves = {
				{
					id = "forest",
					on = "Cd",
					every = 15,
					effects = { { fx = "Root", to = "all", secs = 2 }, { fx = "Dmg", shape = "All", mul = 1.5 } },
				},
			},
		},
	},

	-- L09 Orb Web (Spiral Town): link die. Web pulse, new-enemy snares, death burst, the Reel.
	L09 = {
		moves = {
			{
				id = "pulse",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Linked", mul = 0.8 },
					{ fx = "Slow", to = "victims", amount = 0.2, secs = 2 },
				},
			},
			{
				id = "snare",
				pip = 3,
				on = "Spawn",
				every = 4,
				effects = { { fx = "Link", count = 3, share = 0.2, secs = 6 } },
			},
			{ id = "burst", pip = 5, on = "KillA", effects = { { fx = "Dmg", shape = "Linked", mul = 2 } } },
			{ id = "weave", pip = 5, on = "Passive", spd = 0.1, who = "Row" },
		},
		capstone = {
			scale = { dmg = 1.5, count = 1.5, frac = 1.25, dur = 1.25 },
			moves = {
				{
					id = "reel",
					on = "Cd",
					every = 12,
					effects = {
						{ fx = "Gather", shape = "All", frac = 0.6 },
						{ fx = "Link", count = 6, share = 0.3, secs = 8 },
						{ fx = "Dmg", shape = "All", mul = 1.5 },
						-- Evo 1: the web detonates
						{ fx = "Dmg", shape = "All", mul = 2, evo = 1 },
					},
					txt = "Every {every:secs}: pull enemies together {fx1.frac:pct}, link {fx2.count:num}, hit all for {fx3.mul:pct}",
				},
			},
		},
	},

	-- L10 Dusk Prism (Cursed City): reset die. Split rays, crit speed, echo, Reset.
	L10 = {
		moves = {
			{
				id = "split",
				pip = 3,
				on = "Atk",
				every = 3,
				effects = { { fx = "Dmg", shape = "Rand", count = 2, mul = 0.8 } },
			},
			{ id = "flash", pip = 3, on = "Crit", effects = { { fx = "Haste", who = "Nei", add = 0.15, secs = 3 } } },
			{ id = "echo", pip = 5, on = "Cd", every = 10, effects = { { fx = "Mimic" } } },
			{ id = "dusk", pip = 5, on = "Passive", spd = 0.12, who = "Nei" },
		},
		capstone = {
			scale = { buff = 1.5, dmg = 1.5, count = 2 },
			moves = {
				{
					id = "reset",
					on = "Tap",
					cooldown = 40,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Reset", who = "All" },
						{ fx = "Emp", who = "All", add = 0.4, secs = 5 },
						-- Evo 1: the teammate's timers fire too
						{ fx = "Reset", who = "Mate", evo = 1 },
					},
					txt = "Tap ({cooldown:cd}): reset all timers, dice +{fx2.add:pct} damage for {fx2.secs:secs}",
				},
			},
		},
	},

	-- L11 Gate Vault (Rift Dungeon): economy die. Wave and boss payouts, a Power Up bank, then Open the Vault.
	L11 = {
		meters = { bank = { max = 20 } },
		moves = {
			{
				id = "loot",
				pip = 3,
				on = "Clear",
				effects = { { fx = "MP", cost = 1 } },
				txt = "Each wave clear: refund {fx1.cost:num} summon of MP",
			},
			{
				id = "bounty",
				pip = 3,
				on = "Kill",
				kinds = { Boss = true },
				effects = { { fx = "MP", cost = 2 } },
				txt = "Killing Bosses: refund {fx1.cost:num} summons of MP",
			},
			{ id = "bank", pip = 5, on = "PU", effects = { { fx = "Charge", key = "bank", add = 2 } } },
			{ id = "coupon", pip = 5, on = "Passive", pu = 0.25 },
			-- Evo 1: the teammate's Power Ups pay into your bank
			{
				id = "shared",
				pip = 7,
				evo = 1,
				on = "Ally",
				of = "PU",
				effects = { { fx = "Charge", key = "bank", add = 1 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{
					id = "vault",
					on = "Tap",
					cooldown = 30,
					need = { key = "bank", n = 6 },
					auto = { enemies = 8, boss = true, full = "bank" },
					effects = { { fx = "Dmg", shape = "All", mul = 2, perKey = "bank", perMul = 0.5, spend = "bank" } },
				},
			},
		},
	},
}
