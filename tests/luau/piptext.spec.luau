-- Pip text (Shared/PipText, Shared/PipAbilities, Shared/Movesets): every pip row shows its numbers, the numbers in a generated row ARE
-- the data's numbers, and the list of dice still on placeholder rows is visible. Also checks the worked example of
-- docs/MOVESET_AUTHORING.md (EXAMPLE below is that entry: keep them identical).

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Moveset = require(Server.Rules.Moveset)
local Dice = require(Server.Config.Dice)
local Movesets = require(Shared.Movesets)
local PipAbilities = require(Shared.PipAbilities)
local PipText = require(Shared.PipText)
local PipTiers = require(Shared.PipTiers)
local Display = require(Shared.Display)

local TIERS = { "pip3", "pip5", "pip7", "evo1", "evo2" }

-- The worked example of docs/MOVESET_AUTHORING.md: one fictional die using every feature of the vocabulary that has text.
local EXAMPLE = {
	meters = { charge = { max = 6 } },
	moves = {
		-- pip 3-4: NEW ABILITIES
		{
			id = "arc",
			pip = 3,
			on = "Nth",
			every = 4,
			effects = {
				{ fx = "Dmg", shape = "Chain", count = 3, mul = 1.2 },
				{ fx = "Slow", to = "victims", amount = 0.25, secs = 1.5 },
			},
		},
		{
			id = "gain",
			pip = 3,
			on = "Kill",
			kinds = { Brute = true },
			effects = { { fx = "Charge", key = "charge", add = 2 } },
		},
		{
			id = "curse",
			pip = 3,
			on = "Hit",
			streak = 3,
			effects = { { fx = "Curse", amount = 0.2, secs = 4, stacks = 3 } },
		},
		-- pip 5-6: a NEW PASSIVE and a team ability
		{ id = "tough", pip = 5, on = "Passive", dmg = 0.15, spd = 0.1, vs = { Brute = 0.5 }, when = { Row = true } },
		{
			id = "ally",
			pip = 5,
			on = "Ally",
			of = "MergeA",
			chance = 0.5,
			effects = { { fx = "Emp", who = "Row", add = 0.3, secs = 5 } },
		},
		-- evolution rows (Legendary and up)
		{ id = "evoHit", pip = 7, evo = 1, on = "Crit", effects = { { fx = "Freeze", secs = 1.5, bossSlow = 0.2 } } },
		{
			id = "evoLink",
			pip = 7,
			evo = 2,
			on = "Hit",
			armed = "Wave",
			effects = { { fx = "Link", count = 4, share = 0.25, secs = 6 } },
		},
	},
	-- pip 7: everything earlier is enhanced, plus one signature tap with a choice of target
	capstone = {
		scale = { dmg = 1.5, count = 2, dur = 1.25 },
		moves = {
			{
				id = "storm",
				on = "Tap",
				pick = "Enemy",
				cooldown = 45,
				need = { key = "charge", n = 4 },
				auto = { enemies = 8, boss = true },
				effects = { { fx = "Exec", to = "pick", pct = 0.15, bossPct = 0.05 } },
			},
		},
	},
}

local function digits(s: string): boolean
	return string.find(s, "%d") ~= nil
end

local function words(s: string): number
	local n = 0
	for _ in string.gmatch(s, "%S+") do
		n += 1
	end
	return n
end

-- Every number a row may show for a move: each numeric field, resolved tags, x100, scale deltas, and products inside one table.
local function allowed(def, tags): { [string]: boolean }
	local set = {}
	local function add(v: number)
		for _, x in { v, v * 100, (v - 1) * 100, (1 - v) * 100 } do
			set[PipText.num(x)] = true
		end
	end
	local function walk(t: any, parent: any?)
		local nums = {}
		for _, v in t do
			local n = if type(v) == "number" then v else nil
			if type(v) == "string" then
				for _, group in tags do
					n = n or group[v]
				end
			end
			if n then
				add(n)
				table.insert(nums, n)
			elseif type(v) == "table" then
				walk(v, t)
			end
		end
		for _, a in nums do
			for _, b in nums do
				add(a * b)
			end
		end
	end
	walk(def)
	return set
end

-- The numbers shown in a text that are not in the data: [] when every number is the data's.
local function strays(text: string, set): { string }
	local out = {}
	for n in string.gmatch(text, "%d+%.?%d*") do
		n = n:gsub("%.$", "")
		if not set[n] then
			table.insert(out, n)
		end
	end
	return out
end

test("formatting helpers write numbers one way", function()
	expectEq(PipText.pct(1.2), "120%")
	expectEq(PipText.pct(0.045), "4.5%")
	expectEq(PipText.secs(1.5), "1.5s")
	expectEq(PipText.secs(4), "4s")
	expectEq(PipText.studs(8), "8 studs")
	expectEq(PipText.cd(45), "45s cooldown")
	expectEq(PipText.mult(1.5), "1.5x")
	expectEq(
		PipText.ord(1) .. PipText.ord(2) .. PipText.ord(3) .. PipText.ord(4) .. PipText.ord(11) .. PipText.ord(22),
		"1st2nd3rd4th11th22nd"
	)
	expectEq(PipText.count(1, "enemy", "enemies"), "1 enemy")
	expectEq(PipText.count(3, "enemy", "enemies"), "3 enemies")
end)

test("a template fills {field:fmt} from the move and its effects; tags resolve first; unknown fields show ?", function()
	local move = { on = "Nth", every = 4, effects = { { fx = "Dmg", count = 3, mul = "high" } } }
	local text = PipText.render("Every {every:ord} hit: {fx1.count} hits for {fx1.mul:pct}", move, Movesets.Tags)
	expectEq(text, "Every 4th hit: 3 hits for 500%")
	expect(string.find(PipText.render("{nope}", move, Movesets.Tags), "?", 1, true), "an unknown field is visible")
end)

test(
	"the worked example is valid and generates a row for every tier with its numbers, within the word limits",
	function()
		expectEq(
			#Moveset.ValidateDef("EXAMPLE", EXAMPLE),
			0,
			table.concat(Moveset.ValidateDef("EXAMPLE", EXAMPLE), "; ")
		)
		local rows = PipText.tiers(EXAMPLE, Movesets.Tags)
		for _, key in TIERS do
			expect(rows[key] ~= nil and digits(rows[key]), key .. " has text with numbers: " .. tostring(rows[key]))
		end
		for _, move in EXAMPLE.moves do
			local line = PipText.line(move, Movesets.Tags)
			expect(words(line) <= 14, ("%s has %d words: %s"):format(move.id, words(line), line))
		end
		for _, move in EXAMPLE.capstone.moves do
			expect(words(PipText.line(move, Movesets.Tags)) <= 14, "the signature move is short")
		end
		expect(
			string.find(rows.pip7, "All earlier effects", 1, true) and string.find(rows.pip7, "+50% damage", 1, true),
			rows.pip7
		)
		expect(string.find(rows.pip3, "Every 4th hit", 1, true) and string.find(rows.pip3, "120%", 1, true), rows.pip3)
	end
)

test(
	"the numbers in a generated row are the data's numbers: every number is in the data, and changing the data changes the text",
	function()
		local rows = PipText.tiers(EXAMPLE, Movesets.Tags)
		local set = allowed(EXAMPLE, Movesets.Tags)
		for _, key in TIERS do
			local bad = strays(rows[key], set)
			expectEq(
				#bad,
				0,
				key .. " shows numbers that are not in the data: " .. table.concat(bad, ",") .. " in " .. rows[key]
			)
		end
		-- change one number: the text follows it
		local before = rows.pip3
		EXAMPLE.moves[1].every = 5
		EXAMPLE.moves[1].effects[1].mul = 2
		local after = PipText.tiers(EXAMPLE, Movesets.Tags).pip3
		EXAMPLE.moves[1].every = 4
		EXAMPLE.moves[1].effects[1].mul = 1.2
		expect(string.find(after, "Every 5th hit", 1, true) and string.find(after, "200%", 1, true), after)
		expect(before ~= after and not string.find(after, "120%", 1, true), "the old number is gone")
		-- a tag resolves to the tag's number
		local tagged = PipText.line(
			{ id = "t", pip = 3, on = "Hit", effects = { { fx = "Dmg", shape = "Zone", radius = 8, mul = "med" } } },
			Movesets.Tags
		)
		expect(string.find(tagged, Movesets.Tags.dmg.med * 100 .. "%", 1, true), tagged)
		-- the capstone scale is shown
		EXAMPLE.capstone.scale.dmg = 2
		local scaled = PipText.tiers(EXAMPLE, Movesets.Tags).pip7
		EXAMPLE.capstone.scale.dmg = 1.5
		expect(string.find(scaled, "+100% damage", 1, true), scaled)
	end
)

test("a hand-written template holds no digits of its own (its numbers come from placeholders)", function()
	local function stripped(t: string): string
		return (t:gsub("{[^}]*}", ""))
	end
	for id, def in Movesets.Dice do
		for _, move in def.moves do
			if move.txt then
				expect(not digits(stripped(move.txt)), id .. "." .. move.id .. " writes a number in its txt")
			end
		end
	end
	expect(not digits(stripped("Every {every:ord} hit: {fx1.count} hits")), "the check itself")
end)

test(
	"rarity files hold exactly their rarity's dice (Movesets and PipAbilities), and every die has a PipAbilities entry",
	function()
		local seen = {}
		for _, rarity in Movesets.Rarities do
			for id, def in require(Shared.Movesets[rarity]) do
				expectEq(Display.Dice[id].Rarity, rarity, id .. " is in the wrong Movesets file")
				expect(def.moves ~= nil, id .. " has moves")
			end
			for id in require(Shared.PipAbilities[rarity]) do
				expectEq(Display.Dice[id].Rarity, rarity, id .. " is in the wrong PipAbilities file")
				expect(seen[id] == nil, id .. " listed twice")
				seen[id] = true
			end
		end
		for id in Dice.Types do
			expect(seen[id], id .. " has no PipAbilities row")
		end
	end
)

test("every pip row of every die shows a number, unless its entry is explicitly marked legacy", function()
	local legacy, missing = {}, {}
	for id, info in Dice.Types do
		local e = PipAbilities.Dice[id]
		if e.legacy then
			table.insert(legacy, id)
		else
			for _, key in TIERS do
				local text = e[key]
				if text ~= nil then
					if text == "" then
						table.insert(missing, id .. "." .. key .. " is empty")
					elseif not digits(text) then
						table.insert(missing, id .. "." .. key .. " has no number: " .. text)
					end
				end
			end
			if Movesets.Dice[id] and not digits(e.base) then
				table.insert(missing, id .. ".base (its Dice description) has no number: " .. e.base)
			end
		end
		expect(info.description == e.base, id .. " base is the description")
	end
	table.sort(legacy)
	print("  legacy rows without numbers (hand-written pilots): " .. table.concat(legacy, " "))
	expectEq(#missing, 0, table.concat(missing, "; "))
end)

test("generated rows stay within the word limits and use only the data's numbers (every die with an entry)", function()
	for id, def in Movesets.Dice do
		local e = PipAbilities.Dice[id]
		if not e.legacy then
			local set = allowed(def, Movesets.Tags)
			for _, key in TIERS do
				if e.Source[key] == "data" then
					expect(words(e[key]) <= 30, ("%s.%s has %d words"):format(id, key, words(e[key])))
					expectEq(
						#strays(e[key], set),
						0,
						id .. "." .. key .. " shows a number that is not in the data: " .. e[key]
					)
				end
			end
			for _, move in def.moves do
				expect(words(PipText.line(move, Movesets.Tags)) <= 14, id .. "." .. move.id .. " is over 14 words")
			end
		end
	end
end)

test("progress: dice still on the placeholder rows are listed; the placeholder applies to them only", function()
	local onPlaceholder, real = {}, {}
	for id in Dice.Types do
		local e = PipAbilities.Dice[id]
		if Movesets.Dice[id] == nil then
			table.insert(onPlaceholder, id)
			for _, key in { "pip3", "pip5", "pip7" } do
				expectEq(e.Source[key], "placeholder", id .. "." .. key)
			end
		else
			table.insert(real, id)
			for key, source in e.Source do
				expect(
					source ~= "placeholder" or key:sub(1, 3) == "evo",
					id .. "." .. key .. " must not be a placeholder with an entry"
				)
			end
		end
	end
	table.sort(onPlaceholder)
	table.sort(real)
	print(("  PLACEHOLDER pips (%d of 77): %s"):format(#onPlaceholder, table.concat(onPlaceholder, " ")))
	print(("  real entries (%d): %s"):format(#real, table.concat(real, " ")))
	expectEq(#onPlaceholder + #real, 77, "every die is one or the other")
	expect(#real >= 7, "C01-C05 and M04 are real")
	for _, row in PipTiers.Rows do
		expect(row.placeholder == true, "the mechanism stays flagged")
	end
end)

test(
	"a die with an entry but no Evo data still evolves on the placeholder Evo bonus; one with Evo data gets the same stat row plus its moves",
	function()
		local Match = require(Server.Rules.Match)
		local Board = require(Server.Rules.Board)
		Movesets.Dice.L04 =
			{ moves = { { id = "x", pip = 3, on = "Hit", effects = { { fx = "MP", cost = "tiny" } } } } }
		local state = Match.New(1, Random.new(3), 0, Dice.Deck)
		Board.Summon(state.board, 1, "L04", 1)
		state.board[1].pip = 7
		state.evo = { L04 = 1 }
		local dmg = Moveset.Bonus(state, state.board[1], 0, 1)
		expect(math.abs(dmg - PipTiers.Evo[1].dmg) < 1e-9, "placeholder Evo only: " .. dmg)
		Movesets.Dice.L04.moves[1].evo = 1
		Movesets.Dice.L04.moves[1].pip = 7
		Movesets.Dice.L04.ready = nil
		Movesets.Normalize(Movesets.Dice.L04)
		expect(
			math.abs(Moveset.Bonus(state, state.board[1], 0, 1) - PipTiers.Evo[1].dmg) < 1e-9,
			"Evo moves come on top of the stat row, never instead of it"
		)
		Movesets.Dice.L04 = nil
	end
)

-- One sample of every effect, with the numbers its phrase must show (the doc's effect index).
local SAMPLES = {
	Dmg = { shape = "Zone", radius = 8, mul = 1.2 },
	Repeat = { mul = 1 },
	Pierce = { count = 3, mul = 0.5 },
	Charge = { key = "mana", add = 2, grant = { every = 5, key = "splash" } },
	Haste = { add = 0.25, secs = 4, stacks = 3 },
	Weak = { amount = 0.25, secs = 4 },
	Slow = { amount = 0.4, secs = 1.5 },
	Stun = { secs = 1.5 },
	Bleed = { dps = 0.45, secs = 4 },
	CritNext = {},
	PctCur = { shape = "All", pct = 0.04, bossMul = 0.25 },
	PctMax = { shape = "All", pct = 0.04, bossMul = 0.1 },
	Gather = { shape = "Zone", radius = 8, frac = 0.6 },
	Shadow = { cap = 3, mul = 0.25 },
	Arise = { secs = 9 },
	ShadowHit = { share = 0.05 },
	MP = { cost = 2 },
	Refund = { cost = 0.5 },
	Boon = { add = 0.25, secs = 4 },
	PipUp = { n = 2 },
	DLock = { n = 2, secs = 4 },
	DPipDown = { n = 1 },
	DGrunts = { n = 2, hpMul = 0.5 },
	DSilence = { secs = 3 },
	DDrain = { cost = 0.5 },
	DHaste = { amount = 0.1, secs = 1.5 },
	DSwap = {},
	Freeze = { secs = 1.5, bossSlow = 0.2 },
	Root = { secs = 1.5 },
	Seal = { secs = 4 },
	Link = { count = 4, share = 0.25, secs = 6 },
	Curse = { amount = 0.2, secs = 4, stacks = 3, store = 0.5 },
	Exec = { pct = 0.1, bossPct = 0.05 },
	Pull = { frac = 0.1 },
	Burn = { dps = 0.45, secs = 4 },
	Poison = { dps = 0.45, secs = 4, stacks = 2 },
	Zone = { at = "Front", radius = 10, secs = 5, dps = 0.5, slow = 0.3 },
	Emp = { who = "Row", add = 0.3, secs = 5 },
	Recoil = { amount = 0.2, secs = 1.5 },
	Free = { n = 1 },
	Life = { n = 1, cap = 1 },
	Pip = { who = "Rand", n = 1 },
	Spawn = { n = 2 },
	Eat = { pip = 1, key = "devour", add = 3 },
	Remold = {},
	Swap = {},
	Rotate = { n = 1 },
	Morph = { secs = 9 },
	Wild = {},
	Reset = { who = "All" },
	Mimic = {},
}
local NO_NUMBER = { CritNext = true, DSwap = true, Swap = true, Remold = true, Wild = true, Mimic = true, Reset = true }

test(
	"the text vocabulary has a phrase for every effect the engine runs, each showing its numbers in at most 14 words",
	function()
		for _, name in Moveset.EffectNames() do
			expect(PipText.Effects[name] ~= nil, name .. " has no phrase in PipText")
			local sample = SAMPLES[name]
			expect(sample ~= nil, name .. " has no sample in this spec")
			local e = table.clone(sample)
			e.fx = name
			local line = PipText.line({ id = "s", pip = 3, on = "Hit", effects = { e } }, Movesets.Tags)
			expect(not string.find(line, "?", 1, true) and not string.find(line, "nil", 1, true), name .. ": " .. line)
			expect(NO_NUMBER[name] or digits(line), name .. " shows no number: " .. line)
			expect(words(line) <= 14, ("%s has %d words: %s"):format(name, words(line), line))
			if not NO_NUMBER[name] then
				expectEq(#strays(line, allowed({ e }, Movesets.Tags)), 0, name .. " shows a stray number: " .. line)
			end
		end
	end
)

test("every trigger has a phrase: one sample of each reads with its numbers", function()
	local triggers = {
		{ on = "Hit" },
		{ on = "Hit", armed = "Wave" },
		{ on = "Hit", streak = 3 },
		{ on = "Crit" },
		{ on = "Kill" },
		{ on = "Kill", kinds = { Brute = true, Boss = true } },
		{ on = "Nth", every = 4 },
		{ on = "Atk", every = 10 },
		{ on = "Cd", every = 10 },
		{ on = "Lane", at = 0.75 },
		{ on = "Tap", cooldown = 45 },
		{ on = "Wave" },
		{ on = "Clear" },
		{ on = "Spawn", kinds = { Boss = true } },
		{ on = "Leak", cooldown = 30 },
		{ on = "KillA", every = 5 },
		{ on = "Summon", every = 3 },
		{ on = "MergeA" },
		{ on = "PU" },
		{ on = "Merged" },
		{ on = "Ally", of = "Summon" },
		{ on = "Opp", of = "Cast", every = 2 },
		{ on = "Hit", chance = 0.25 },
		{ on = "Hit", when = { Types = 5 } },
		{ on = "Hit", after = { id = "gather", within = 2 } },
	}
	for _, t in triggers do
		t.id, t.pip = "t", 3
		t.effects = { { fx = "Stun", secs = 1.5 } }
		local line = PipText.line(t, Movesets.Tags)
		expect(not string.find(line, "?", 1, true), line)
		expect(words(line) <= 14, line)
		expect(digits(line), line)
	end
	local passive = PipText.line(
		{ id = "p", pip = 5, on = "Passive", dmg = 0.2, spd = 0.1, who = "Row", pu = 0.15, when = { Board = true } },
		Movesets.Tags
	)
	expect(string.find(passive, "+20% damage", 1, true) and string.find(passive, "15%", 1, true), passive)
end)

test(
	"PipAbilities.Build takes each tier from legacy text, the die's data, or the placeholder, and marks missing tiers locked",
	function()
		local built = PipAbilities.Build("M04", { base = "b" }, EXAMPLE)
		for _, key in TIERS do
			expectEq(built.Source[key], "data", key)
			expect(built[key] ~= "" and digits(built[key]), key .. ": " .. built[key])
		end
		local legacy = PipAbilities.Build("M04", { base = "b", pip3 = "hand written", legacy = true }, EXAMPLE)
		expectEq(legacy.Source.pip3, "legacy", "hand-written text wins")
		expectEq(legacy.Source.pip5, "data", "the rest is generated")
		local partial = PipAbilities.Build("C06", { base = "b" }, { moves = { EXAMPLE.moves[1] } })
		expectEq(partial.Source.pip3, "data", "written")
		expectEq(partial.Source.pip5, "missing", "not written yet: locked")
		expectEq(partial.pip5, "", "empty text")
		local none = PipAbilities.Build("C06", { base = "b" }, nil)
		expectEq(none.Source.pip7, "placeholder", "no entry: the PipTiers row")
		expectEq(none.pip7, PipTiers.Text(PipTiers.Rows[3]), "same numbers the server applies")
	end
)
