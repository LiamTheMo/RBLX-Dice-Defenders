-- Mythic dice movesets (data only; schema and vocabulary: docs/MOVESET_AUTHORING.md). One entry per die id.
-- Edit ONLY your own die entries: every rarity has its own file so parallel authors never collide.
-- Mythic = the four anime-homage domains: M04 red/blue/purple orbs, XM02 a domain trap, XM03 binding vows, XM04 a trickster, XM05 a perfect strike.
return {
	M04 = {
		moves = {
			-- blue shot (odd shots) gathers, red shot (even) bursts; a red shot within 2 s of a blue one detonates purple (5+)
			{
				id = "gather",
				pip = 3,
				on = "Nth",
				every = 2,
				phase = 1,
				effects = { { fx = "Gather", shape = "Zone", radius = 8, frac = 0.35 } },
			},
			{
				id = "red",
				pip = 3,
				on = "Nth",
				every = 2,
				effects = { { fx = "Dmg", shape = "Target", mul = 5 } },
			},
			{
				id = "purple",
				pip = 5,
				on = "Nth",
				every = 2,
				after = { id = "gather", within = 2, consume = true },
				effects = { { fx = "Dmg", shape = "Zone", mul = 5, radius = 10, self = true } },
			},
			{ id = "focus", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1 },
			-- Evo 1: every 12th shot the void tears open on the strongest enemy and slows what stands near it
			{
				id = "rift",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 8,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 5, dps = 2.5 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, radius = 1.25 },
			moves = {
				{
					id = "collapse",
					on = "Tap",
					cooldown = 45,
					auto = { enemies = 8, boss = true },
					effects = {
						{ fx = "Gather", shape = "All", frac = 1, evo = 1 }, -- Evo 1: the beam hits stacked enemies
						{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.1 },
						{ fx = "Zone", at = "Front", radius = 12, secs = 6, dps = 2.5, evo = 2 }, -- Evo 2: a purple scar stays
						{ fx = "DHaste", amount = 0.1, secs = 1.5, evo = 2 }, -- Evo 2, Duel: speed pressure on their lane
					},
				},
			},
		},
	},

	-- M01 Dreadwing (Rift Dungeon): fear as a mark. Dread = Weak (damage taken only, never a stun); bosses take half of it (Weak bossMul).
	-- Core (Config/Dice): the pip 1 `breath` hits the front enemy and 2 behind for 50% and marks all three with Dread.
	M01 = {
		moves = {
			{
				id = "breath",
				pip = 1,
				on = "Hit",
				txt = "Every hit: {fx1.count:num} behind for {fx1.mul:pct}, Dread +{fx2.amount:pct} for {fx2.secs:secs}.",
				effects = {
					{ fx = "Dmg", shape = "Behind", count = 2, mul = 0.5 },
					{ fx = "Weak", amount = 0.15, secs = 4, bossMul = 0.5 },
					{ fx = "Weak", to = "victims", amount = 0.15, secs = 4, bossMul = 0.5 },
				},
			},
			{
				id = "contagion",
				pip = 3,
				on = "KillA",
				when = { Weakened = true },
				txt = "A Dread enemy dies: {fx1.count:num} nearest take {fx1.mul:pct}, Dread jumps on.",
				effects = {
					{ fx = "Dmg", shape = "Chain", count = 2, mul = 0.6 },
					{ fx = "Weak", to = "victims", amount = 0.15, secs = 4, bossMul = 0.5 },
				},
			},
			{
				id = "terror",
				pip = 5,
				on = "Hit",
				txt = "Dread enemies move {fx1.amount:pct} slower for {fx1.secs:secs}.",
				effects = { { fx = "Slow", to = "all", weakened = true, amount = 0.15, secs = 4 } },
			},
			{ id = "dominion", pip = 5, on = "Passive", dmg = 0.15 },
			-- Evo 1 Wyrmlord / Evo 2 Dread Sovereign raise the Dread already on the lane (the strongest Weak wins).
			{
				id = "wyrm",
				pip = 7,
				evo = 1,
				on = "Hit",
				txt = "Dread rises to +{fx1.amount:pct} damage taken for {fx1.secs:secs}.",
				effects = { { fx = "Weak", to = "all", weakened = true, amount = 0.25, secs = 5, bossMul = 0.5 } },
			},
			{
				id = "sovereign",
				pip = 7,
				evo = 2,
				on = "Hit",
				txt = "Dread rises to +{fx1.amount:pct} damage taken for {fx1.secs:secs}.",
				effects = { { fx = "Weak", to = "all", weakened = true, amount = 0.35, secs = 6, bossMul = 0.5 } },
			},

			{
				id = "wail",
				pip = 3,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				txt = "Tap ({cooldown:secs} cd): freeze all {fx1.secs:secs}, Dread on all +{fx2.amount:pct}, hit {fx3.mul:pct}",
				effects = {
					{ fx = "Freeze", to = "all", secs = 1.5, bossSlow = 0.4 },
					{ fx = "Weak", to = "all", amount = 0.25, secs = 5, bossMul = 0.5 },
					{ fx = "Dmg", shape = "All", mul = 2 },
				},
			},
			{
				id = "reign",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 7,
				effects = { { fx = "Dmg", shape = "All", mul = 4 } },
			},
			{
				id = "nightmare",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 5,
				effects = { { fx = "Dmg", shape = "All", mul = 5 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "roar",
					on = "Nth",
					every = 8,
					txt = "Every {every:ord} hit: all enemies +{fx1.amount:pct} damage taken {fx1.secs:secs}, take {fx2.mul:pct}.",
					effects = {
						{ fx = "Weak", to = "all", amount = 0.3, secs = 5, bossMul = 0.5 },
						{ fx = "Dmg", shape = "All", mul = 1 },
					},
				},
			},
		},
	},

	-- M02 Solstice (Infinite Rooms): a twelve-step dance. Burn under everything, a four-fold strike every 3rd attack, the full dance every 12th, the Tap is the dawn.
	M02 = {
		moves = {
			{
				id = "slash",
				txt = "Every hit: pierce {fx1.count:num} for {fx1.mul:pct}, burn {fx2.dps:pct}/s for {fx2.secs:secs}",
				pip = 1,
				on = "Hit",
				effects = {
					{ fx = "Pierce", count = 2, mul = 0.15 },
					{ fx = "Burn", dps = 0.06, secs = 5 },
					{ fx = "Burn", to = "victims", dps = 0.06, secs = 5 },
				},
			},
			{
				id = "step",
				txt = "Every {every:ord} attack: {fx1.count:num} front slashes {fx1.mul:pct}, burn {fx2.dps:pct}/s",
				pip = 3,
				on = "Atk",
				every = 3,
				effects = {
					{ fx = "Dmg", shape = "Front", count = 4, mul = 0.2 },
					{ fx = "Burn", to = "victims", dps = 0.3, secs = 4 },
				},
			},
			{
				id = "kindle",
				txt = "On kill: +{fx1.add:pct} attack speed for {fx1.secs:secs}",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Haste", who = "Self", add = 0.08, secs = 3, stacks = 1 } },
			},
			{ id = "twelve", pip = 7, on = "Atk", every = 12, effects = { { fx = "Dmg", shape = "All", mul = 1.8 } } },
			{ id = "radiance", pip = 5, on = "Passive", dmg = 0.15, spd = 0.05 },
			-- Evo 1 Marked Dance: a second, shorter cycle. Evo 2 Clear Dance: the weak point is seen, hits repeat, the Tap executes.
			{
				id = "eight",
				pip = 7,
				evo = 1,
				on = "Atk",
				every = 8,
				effects = { { fx = "Dmg", shape = "All", mul = 1.2 }, { fx = "Burn", to = "all", dps = 0.4, secs = 4 } },
			},
			{ id = "clear", pip = 7, evo = 2, on = "Hit", chance = 0.6, effects = { { fx = "Repeat", mul = 1 } } },
			{
				id = "dawn",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): stun {fx1.secs:secs}, -{fx2.pct:pct} max health, burn {fx3.secs:secs}",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Stun", to = "all", secs = 1.5 },
					{ fx = "PctMax", shape = "All", pct = 0.08, bossMul = 0.125 },
					{ fx = "Burn", to = "all", dps = 0.55, secs = 4 },
					{ fx = "Life", n = 1, cap = 1, evo = 1 },
					{ fx = "Exec", to = "all", pct = 0.2, bossPct = 0.05, evo = 2 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- M03 Hellrush: speed as power. Own speed stacks to a guaranteed crit and a lane dash; a leash steadies the team; Evo 1 claws, Evo 2 a cross.
	-- Core: every hit +5% attack speed (12 stacks, 3s), every 12th hit the next shot crits (the pip 1 `rush` and `peak` moves).
	M03 = {
		moves = {
			{
				id = "rush",
				pip = 1,
				on = "Hit",
				effects = { { fx = "Haste", who = "Self", add = 0.05, secs = 3, stacks = 12 } },
			},
			{ id = "peak", pip = 1, on = "Nth", every = 12, effects = { { fx = "CritNext" } } },
			{ id = "lane", pip = 7, on = "Nth", every = 12, effects = { { fx = "Dmg", shape = "All", mul = 1.5 } } },
			-- a kill is one more stack (same +5% as a hit): a bigger add would re-price every stack at once
			{
				id = "feed",
				txt = "On kill: +{fx1.add:pct} attack speed for {fx1.secs:secs}, up to {fx1.stacks:num} stacks",
				pip = 3,
				on = "Kill",
				effects = { { fx = "Haste", who = "Self", add = 0.05, secs = 3, stacks = 12 } },
			},
			{
				id = "leash",
				txt = "Every {every:secs}: teammate +{fx1.add:pct} speed {fx1.secs:secs}, you +{fx2.add:pct} damage {fx2.secs:secs}",
				pip = 5,
				on = "Cd",
				every = 12,
				effects = {
					{ fx = "Boon", add = 0.2, secs = 8 },
					{ fx = "Emp", who = "Self", add = 0.2, secs = 5 },
					{ fx = "Emp", who = "Self", add = 0.3, secs = 5, evo = 2 },
				},
			},
			{ id = "fury", pip = 5, on = "Passive", dmg = 0.12, spd = 0.05 },
			-- Evo 1 Cursed Full Form, Evo 2 Spirit Overdrive: raise numbers, never double-hit the same enemy
			{
				id = "rake",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Behind", count = 2, mul = 0.2 } },
			},
			{ id = "cross", pip = 7, evo = 2, on = "Hit", effects = { { fx = "Repeat", mul = 0.3 } } },
			{
				id = "overdrive",
				pip = 1,
				txt = "Tap ({cooldown:secs} cd): +{fx1.add:pct} speed for {fx1.secs:secs}, {fx2.count:num} random hits of {fx2.mul:pct}",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Haste", who = "Self", add = 0.33, secs = 6.5, stacks = 1, slot = "overdrive" },
					{ fx = "Dmg", shape = "Rand", count = 7, mul = 0.65 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, buff = 1.5, dur = 1.25 },
			moves = {},
		},
	},

	-- M05 Joker: its real ability is the board one (Dice.Types.M05.joker). In a fight: a card trick every few hits, then the whole deck.
	M05 = {
		moves = {
			{
				id = "trick",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Dmg", shape = "Target", mul = 2.5 } },
			},
			{ id = "poker", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1 },
			{
				id = "cards",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 0.5 } },
			},
			{ id = "encore", pip = 7, evo = 2, on = "Hit", chance = 0.5, effects = { { fx = "Repeat", mul = 1 } } },
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{ id = "finale", on = "Nth", every = 15, effects = { { fx = "Dmg", shape = "All", mul = 2 } } },
			},
		},
	},

	-- M06 Growth: its real ability is the timer (`sprout`). At pip 7 it stops growing and stays, so its pip 7 is a fighter's.
	M06 = {
		sprout = { 30, 23, 17 }, -- match seconds until it grows: plain, Evo 1, Evo 2 (Rules/Match.grow)
		moves = {
			{
				id = "thorn",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Zone", mul = 1, radius = 8 } },
			},
			{ id = "roots", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1 },
			{
				id = "spore",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 4,
				effects = { { fx = "Dmg", shape = "Zone", mul = 3.5, radius = 10, self = true } },
			},
			{
				id = "wildbloom",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 8,
				effects = { { fx = "Dmg", shape = "All", mul = 6 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5 },
			moves = {
				{ id = "harvest", on = "Nth", every = 12, effects = { { fx = "Dmg", shape = "All", mul = 2.5 } } },
			},
		},
	},
	-- M07 Nullblade (raid drop, Cursed School): the boss killer. A spear that cancels casts, a lone hunter's bonus, a pact with S05.
	M07 = {
		moves = {
			{ id = "edge", pip = 1, on = "Passive", vs = { Boss = 0.4 } },
			{
				id = "nullify",
				txt = "Boss spawns: seal it {fx1.secs:secs}, +{fx2.amount:pct} damage taken for {fx2.secs:secs}",
				pip = 3,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 8 }, { fx = "Weak", amount = 0.4, secs = 12 } },
			},
			{ id = "chain", pip = 3, on = "Nth", every = 4, effects = { { fx = "Dmg", shape = "Strong", mul = 3 } } },
			{
				id = "opening",
				txt = "Hits on a weakened enemy: +{fx1.mul:pct}",
				pip = 3,
				on = "Hit",
				when = { Weakened = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 0.5 } },
			},
			{ id = "restriction", pip = 7, on = "Passive", dmg = 0.5, spd = 0.3, when = { Alone = true } },
			{ id = "pact", pip = 5, on = "Passive", dmg = 0.8, spd = 0.4, when = { With = "S05" } },
			{
				id = "soulcut",
				pip = 7,
				evo = 1,
				on = "Hit",
				effects = { { fx = "PctCur", shape = "Target", pct = 0.04, bossMul = 0.5 } },
			},
			{
				id = "threepart",
				pip = 7,
				evo = 2,
				on = "Nth",
				every = 3,
				effects = { { fx = "Dmg", shape = "Strong", mul = 2.5 } },
			},
			{
				id = "reaper",
				pip = 7,
				evo = 2,
				on = "Kill",
				effects = { { fx = "Haste", who = "Self", add = 0.12, secs = 4, stacks = 4 } },
			},
			{
				id = "heavenfall",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): toughest takes {fx1.mul:pct}, foes under {fx2.pct:pct} health fall",
				on = "Tap",
				cooldown = 40,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Strong", mul = 9.5 },
					{ fx = "Exec", pct = 0.12, bossPct = 0.04 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "behead",
					on = "Nth",
					every = 4,
					effects = { { fx = "Exec", to = "target", pct = 0.2, bossPct = 0.015 } },
				},
			},
		},
	},

	-- M08 Maelstrom (roll and banner, Cursed School): every kill on the lane is a stored spirit; the spiral spends them all at once.
	M08 = {
		meters = { spirits = { max = 20 } },
		moves = {
			{ id = "absorb", pip = 1, on = "KillA", effects = { { fx = "Charge", key = "spirits", add = 1 } } },
			{
				id = "flow",
				pip = 1,
				on = "Hit",
				effects = { { fx = "Dmg", shape = "Target", mul = 0, perKey = "spirits", perMul = 0.02 } },
			},
			{
				id = "swarm",
				pip = 3,
				on = "Nth",
				every = 5,
				effects = { { fx = "Dmg", shape = "Rand", count = 4, mul = 0.6 } },
			},
			{
				id = "tide",
				pip = 3,
				on = "Cd",
				every = 8,
				effects = {
					{ fx = "Gather", shape = "All", frac = 0.3, maxShift = 10 },
					{ fx = "Slow", to = "all", amount = 0.3, secs = 3 },
				},
			},
			{
				id = "possess",
				txt = "Boss spawns: seal it {fx1.secs:secs}, +{fx2.amount:pct} damage taken for {fx2.secs:secs}",
				pip = 7,
				on = "Spawn",
				kinds = { Boss = true },
				effects = { { fx = "Seal", secs = 5 }, { fx = "Weak", amount = 0.2, secs = 10 } },
			},
			{ id = "vessel", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1 },
			{
				id = "legion",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 2,
				effects = { { fx = "Dmg", shape = "Rand", count = 3, mul = 1.8 } },
			},
			{
				id = "eye",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 6,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 5, dps = 2.5, slow = 0.4 } },
			},
			{
				id = "spiral",
				pip = 5,
				txt = "Tap ({cooldown:secs} cd): all take {fx1.mul:pct} +{fx1.perMul:pct} per spirit, lose {fx2.pct:pct} max health",
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 6, boss = true },
				effects = {
					{ fx = "Dmg", shape = "All", mul = 1.35, perKey = "spirits", perMul = 0.15, spend = "spirits" },
					{ fx = "PctMax", shape = "All", pct = 0.03, bossMul = 0.3 },
				},
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {},
		},
	},
	-- M09 Sevensplit (raid drop, Shibuya): every enemy has a weak point at seven to three. Mark it, cut it; past closing time it works harder.
	M09 = {
		moves = {
			{ id = "measure", pip = 1, on = "Nth", every = 3, effects = { { fx = "Weak", amount = 0.2, secs = 4 } } },
			{ id = "ratio", pip = 3, on = "Nth", every = 7, effects = { { fx = "Dmg", shape = "Strong", mul = 4.9 } } },
			{
				id = "point",
				txt = "Hits on a measured enemy: +{fx1.mul:pct}",
				pip = 3,
				on = "Hit",
				when = { Weakened = true },
				effects = { { fx = "Dmg", shape = "Target", mul = 0.6 } },
			},
			{ id = "overtime", pip = 5, on = "Passive", dmg = 0.2, spd = 0.2 },
			{ id = "contract", pip = 5, on = "Passive", who = "All", dmg = 0.6, spd = 0.25, when = { With = "S06" } },
			{
				id = "collapse",
				pip = 7,
				evo = 1,
				on = "Cd",
				every = 7,
				effects = { { fx = "Dmg", shape = "All", mul = 2 }, { fx = "Stun", to = "victims", secs = 1 } },
			},
			{
				id = "seventenths",
				pip = 7,
				evo = 2,
				on = "Nth",
				every = 7,
				effects = { { fx = "PctCur", shape = "Strong", pct = 0.15, bossMul = 0.1 } },
			},
			{
				id = "grid",
				pip = 7,
				evo = 2,
				on = "Cd",
				every = 9,
				effects = { { fx = "Weak", to = "all", amount = 0.3, secs = 6 } },
			},
		},
		capstone = {
			scale = { dmg = 1.5, dur = 1.25 },
			moves = {
				{
					id = "closing",
					txt = "Tap ({cooldown:secs} cd): toughest takes {fx1.mul:pct}, all lose {fx2.pct:pct} max health",
					on = "Tap",
					cooldown = 42,
					auto = { enemies = 5, boss = true },
					effects = {
						{ fx = "Dmg", shape = "Strong", mul = 13 },
						{ fx = "PctMax", shape = "All", pct = 0.07, bossMul = 0.25 },
					},
				},
			},
		},
	},
}
