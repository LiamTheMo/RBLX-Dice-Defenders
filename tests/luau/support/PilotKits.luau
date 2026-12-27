-- Test fixture: small hand-made kits that use most of the engine's vocabulary (meters, crits, lanes, window stamps, evo rows). The engine
-- specs swap them in for the real kits (Shared/Movesets), so retuning a die never breaks a spec about the engine.
-- PilotKits.Use(Data) puts them into Data.Dice.
local PilotKits = {}

function PilotKits.Use(Data)
	for id, moves in PilotKits.Moves() do
		Data.Dice[id] = Data.Normalize({ moves = moves, meters = if id == "C01" then { mana = { max = 25 } } else nil })
	end
end

function PilotKits.Moves()
	local function grant(add)
		return { { fx = "Charge", key = "mana", add = add, grant = { every = 5, key = "splash" } } }
	end
	return {
		C01 = {
			-- splash comes first so a flag earned on a shot is spent on the NEXT one
			{
				id = "splash",
				pip = 7,
				on = "Hit",
				spend = { key = "splash", n = 1 },
				effects = { { fx = "Dmg", shape = "Zone", mul = 1.8, radius = 10 } },
			},
			{ id = "fill", pip = 3, on = "Kill", kinds = { Grunt = true }, effects = grant(1) },
			{ id = "fillBig", pip = 5, on = "Kill", kinds = { Brute = true, Boss = true }, effects = grant(3) },
			{
				id = "overflow",
				pip = 3,
				on = "Tap",
				cooldown = 6,
				need = { key = "mana", n = 5 },
				auto = { enemies = 8, boss = true, full = "mana" },
				effects = { { fx = "Dmg", shape = "All", mul = 0.3, perKey = "mana", perMul = 0.2, spend = "mana" } },
			},
		},
		C02 = {
			{ id = "echo", pip = 3, on = "Crit", effects = { { fx = "Repeat", mul = 1 } } },
			{ id = "rush", pip = 5, on = "Kill", effects = { { fx = "Haste", add = 0.1, secs = 1.5, stacks = 3 } } },
			{
				id = "flurry",
				pip = 7,
				on = "Atk",
				every = 10,
				effects = { { fx = "Dmg", shape = "Rand", per = "pip", mul = 0.45 } },
			},
		},
		C03 = {
			{
				id = "slam",
				pip = 1,
				on = "Tap",
				cooldown = 30,
				auto = { enemies = 5, boss = true },
				effects = {
					{ fx = "Dmg", shape = "Front", count = 3, mul = 5 },
					{ fx = "Stun", to = "victims", secs = 1.5 },
					{ fx = "Weak", to = "victims", amount = 0.25, secs = 4, kinds = { Boss = true } },
				},
			},
			{
				id = "quake",
				pip = 3,
				on = "Nth",
				every = 4,
				effects = {
					{ fx = "Dmg", shape = "Zone", mul = 0.45, radius = 10, self = true },
					{ fx = "Slow", to = "victims", amount = 0.25, secs = 1.5 },
				},
			},
			{
				id = "crack",
				pip = 5,
				on = "Hit",
				kinds = { Brute = true, Boss = true },
				effects = { { fx = "Weak", amount = 0.1, secs = 4 } },
			},
		},
		C04 = {
			{ id = "rend", pip = 3, on = "Hit", shot = 2, effects = { { fx = "Bleed", dps = 0.45, secs = 4 } } },
			{ id = "pair", pip = 5, on = "Kill", effects = { { fx = "CritNext", other = true } } },
			{ id = "edge", pip = 5, on = "Passive", dmg = 0.12 },
			{
				id = "orbit",
				pip = 7,
				on = "Cd",
				every = 10,
				effects = { { fx = "Dmg", shape = "Weak", count = 6, mul = 1.5 } },
			},
		},
		C05 = {
			{ id = "mark", pip = 3, on = "Hit", armed = "Wave", effects = { { fx = "Weak", amount = 0.1, secs = 4 } } },
			{
				id = "last",
				pip = 5,
				on = "Lane",
				at = 0.75,
				cooldown = 4,
				effects = { { fx = "Dmg", shape = "Crosser", mul = 5 } },
			},
			{ id = "pierce", pip = 7, on = "Nth", every = 3, effects = { { fx = "Pierce", count = 3, mul = 1 } } },
		},
		M04 = {
			-- blue shot (odd shots) gathers, red shot (even) bursts; a red shot within 2 s of a blue one detonates purple (5+)
			{
				id = "gather",
				pip = 3,
				on = "Nth",
				every = 2,
				phase = 1,
				effects = { { fx = "Gather", shape = "Zone", radius = 8, frac = 0.35 } },
			},
			{ id = "red", pip = 3, on = "Nth", every = 2, effects = { { fx = "Dmg", shape = "Target", mul = 5 } } },
			{
				id = "purple",
				pip = 5,
				on = "Nth",
				every = 2,
				after = { id = "gather", within = 2, consume = true },
				effects = { { fx = "Dmg", shape = "Zone", mul = 5, radius = 10, self = true } },
			},
			{ id = "focus", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1 },
			{
				id = "rift",
				pip = 7,
				evo = 1,
				on = "Nth",
				every = 8,
				effects = { { fx = "Zone", at = "Front", radius = 12, secs = 5, dps = 2.5 } },
			},
			{
				id = "collapse",
				pip = 7,
				on = "Tap",
				cooldown = 45,
				auto = { enemies = 8, boss = true },
				effects = {
					{ fx = "Gather", shape = "All", frac = 1, evo = 1 },
					{ fx = "PctMax", shape = "All", pct = 0.04, bossMul = 0.1 },
					{ fx = "Zone", at = "Front", radius = 12, secs = 6, dps = 2.5, evo = 2 },
					{ fx = "DHaste", amount = 0.1, secs = 1.5, evo = 2 },
				},
			},
		},
	}
end

return PilotKits
