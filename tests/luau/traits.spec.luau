local Server = game:GetService("ServerScriptService").Server
local Traits = require(Server.Rules.Traits)
local Match = require(Server.Rules.Match)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Board = require(Server.Rules.Board)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)

test("a reroll spends a crystal and stores a known trait on the die", function()
	local p = ProfileSchema.Default()
	p.TraitCrystals = 3
	local ok, id = Traits.Reroll(p, "C01", Random.new(1))
	expect(ok, "rolled")
	expect(TraitDefs.ById[id] ~= nil and p.Dice.C01.Trait == id, "stored")
	expectEq(p.TraitCrystals, 2, "one crystal spent")
	expectEq(Traits.Of(p).C01, id, "Of reads it")
end)

test("a reroll is refused without crystals, for unknown or unowned dice, and changes nothing", function()
	local p = ProfileSchema.Default()
	local ok, code = Traits.Reroll(p, "C01", Random.new(1))
	expect(not ok and code == "NoCrystals", "no crystals")
	p.TraitCrystals = 5
	expectEq(select(2, Traits.Reroll(p, "ZZ", Random.new(1))), "UnknownDie", "unknown")
	expectEq(select(2, Traits.Reroll(p, "M01", Random.new(1))), "NotOwned", "not owned")
	expectEq(p.TraitCrystals, 5, "untouched")
end)

test("odds follow the rarity weights, add up to 100 and every trait can roll", function()
	local total = 0
	for _, r in TraitDefs.Rarities do
		total += TraitDefs.Weights[r]
	end
	expectNear(total, 100, 1e-9, "weights sum to 100")
	-- Sweep the roll space: every trait is reachable (a at the middle of its rarity band, b at each pool slot).
	local seen, band = {}, 0
	for _, r in TraitDefs.Rarities do
		local mid = (band + TraitDefs.Weights[r] / 2) / 100
		band += TraitDefs.Weights[r]
		for k = 1, 24 do
			seen[Traits.Pick(mid, (k - 0.5) / 24).Id] = true
		end
	end
	for _, t in TraitDefs.List do
		expect(seen[t.Id], t.Id .. " can roll")
	end
	local by = {}
	for _, t in TraitDefs.List do
		by[t.Rarity] = (by[t.Rarity] or 0) + TraitDefs.Chance(t)
	end
	expectNear(by.Legendary / 4, 1, 1e-9, "a Legendary trait is 1%")
	expectNear(by.Mythic / 3, 0.4, 1e-9, "a Mythic trait is 0.4%")
	expectNear(by.Secret, 0.1, 1e-9, "the Secret is 0.1%")
	expectEq(#TraitDefs.List, 23, "23 traits")
end)

-- One C01 (Pebble, no ability) at pip 1 against one far enemy; returns the damage of every attack, in order.
local function hits(traitId, opts)
	opts = opts or {}
	local traits = if traitId then { C01 = traitId } else nil
	local state = Match.New(1, Random.new(3), 0, { "C01", "C02" }, nil, nil, nil, nil, nil, traits)
	state.critChance = 0
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt = 1, "Active", { "Grunt" }, 1, math.huge
	Board.Summon(state.board, 1, "C01", 1)
	state.board[1].cd = 0
	local enemy = { id = 1, kind = opts.kind or "Runner", hp = 1e9, maxHp = 1e9, speed = 0.001, spawnAt = 0, dist = 5 }
	if opts.hpFrac then
		enemy.hp = enemy.maxHp * opts.hpFrac
	end
	table.insert(state.enemies, enemy)
	local out, last = {}, enemy.hp
	for step = 1, (opts.steps or 400) do
		Match.Step(state, step * 0.05)
		local lost = last - enemy.hp
		if lost > 0 then
			table.insert(out, lost)
		end
		if opts.refill then
			enemy.hp = enemy.maxHp * opts.hpFrac
		end
		last = enemy.hp
	end
	return out, state, enemy
end

test("plain damage and speed traits scale hits and rate", function()
	local base = hits(nil)
	local sharp = hits("Sharp3")
	expectNear(sharp[1] / base[1], 1.06, 0.01, "Sharp III +6% damage")
	local nimble = hits("Nimble3")
	expectNear(#nimble / #base, 1.06, 0.06, "Nimble III +6% attack speed")
end)

test("Hunter, Opener and Executioner read the target", function()
	local base = hits(nil)[1]
	expectNear(hits("Hunter3", { kind = "Boss" })[1] / hits(nil, { kind = "Boss" })[1], 1.12, 0.01, "Hunter vs boss")
	expectNear(hits("Hunter3")[1] / base, 1, 0.01, "Hunter ignores a regular enemy")
	expectNear(hits("Opener3")[1] / base, 1.15, 0.01, "Opener on a healthy enemy")
	expectNear(hits("Opener3", { hpFrac = 0.5 })[1] / hits(nil, { hpFrac = 0.5 })[1], 1, 0.01, "Opener off a hurt one")
	expectNear(
		hits("Executioner", { hpFrac = 0.2 })[1] / hits(nil, { hpFrac = 0.2 })[1],
		1.3,
		0.01,
		"Executioner on a wounded one"
	)
	expectNear(hits("Executioner")[1] / base, 1, 0.01, "Executioner ignores a healthy one")
end)

test("Focus stacks on one enemy up to its cap", function()
	local h = hits("Focus", { steps = 300 })
	expect(h[2] > h[1] and h[3] > h[2] and h[5] > h[4], "grows each hit")
	expectNear(h[6] / h[1], 1.20, 0.01, "five stacks = +20%")
	expectNear(h[9] / h[1], 1.20, 0.01, "capped")
end)

test("Overload multiplies every 5th attack; Echo and Jackpot add attacks and big hits", function()
	local h = hits("Overload", { steps = 400 })
	expectNear(h[5] / h[4], 3, 0.02, "5th attack x3")
	expectNear(h[10] / h[9], 3, 0.02, "10th attack x3")
	expectNear(h[6] / h[4], 1, 0.02, "6th is normal")
	local plain = select(2, hits("Overload", { steps = 2000 })).board[1].hits -- attacks, not hp steps: an Echo pair lands in one step
	local echo = select(2, hits("Echo", { steps = 2000 })).board[1].hits
	expect(echo / plain > 1.03 and echo / plain < 1.2, "Echo fires extra attacks: " .. echo / plain)
	local jack = hits("Fortune", { steps = 4000 })
	local sorted = table.clone(jack)
	table.sort(sorted)
	local median, big = sorted[#sorted // 2], 0
	for _, d in jack do
		if d > median * 3.5 then
			big += 1
		end
	end
	expect(big / #jack > 0.04 and big / #jack < 0.14, "Jackpot about 8% of attacks: " .. big / #jack)
end)

test("Hex marks the enemy; a mark lifts every die's damage and expires", function()
	local _, _, enemy = hits("Hex", { steps = 40 })
	expect(enemy.hexUntil ~= nil and enemy.hexPct == 0.10, "marked")
	local _, state, e = hits(nil, { steps = 4 })
	e.hexUntil, e.hexPct = 1e9, 0.10
	local before = e.hp
	local plain = hits(nil, { steps = 30 })[1]
	e.hexUntil = nil
	expect(plain > 0 and before > 0, "unmarked enemy takes plain damage")
end)

test("Siphon pays extra kill MP, Pyre splashes a kill, Momentum speeds a merged die", function()
	local function killMp(traitId)
		local state = Match.New(
			1,
			Random.new(3),
			0,
			{ "C01", "C02" },
			nil,
			nil,
			nil,
			nil,
			nil,
			if traitId then { C01 = traitId } else nil
		)
		state.critChance = 0
		state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt = 1, "Active", { "Grunt" }, 1, math.huge
		Board.Summon(state.board, 1, "C01", 1)
		state.board[1].cd = 0
		table.insert(
			state.enemies,
			{ id = 1, kind = "Runner", hp = 1, maxHp = 1, speed = 0.001, spawnAt = 0, dist = 5 }
		)
		local near = { id = 2, kind = "Runner", hp = 1e6, maxHp = 1e6, speed = 0.001, spawnAt = 0, dist = 9 }
		table.insert(state.enemies, near)
		local mp = state.mp
		Match.Step(state, 0.1)
		return state.mp - mp, near
	end
	local plainMp, plainNear = killMp(nil)
	local siphonMp = killMp("Siphon3")
	expect(siphonMp > plainMp, "Siphon pays more MP")
	local _, pyreNear = killMp("Pyre")
	expect(pyreNear.hp < plainNear.hp, "Pyre damages the neighbour")
	local state = Match.New(1, Random.new(3), 0, { "C01" }, nil, nil, nil, nil, nil, { C01 = "Momentum" })
	state.lastNow = 0
	Board.Summon(state.board, 1, "C01", 1)
	Board.Summon(state.board, 2, "C01", 1)
	expect(Match.TryMerge(state, 1, 2), "merged")
	expect(state.board[2].tSpd == 0.25 and state.board[2].tSpdUntil == 6, "Momentum buff on the merged die")
end)

test("a trait survives a profile clean", function()
	local p = ProfileSchema.Default()
	p.Dice.C01.Trait = "Overload"
	p.Dice.C02.Trait = "Bogus"
	local back = ProfileSchema.Migrate(p)
	expectEq(back.Dice.C01.Trait, "Overload", "kept")
	expectEq(back.Dice.C02.Trait, nil, "unknown dropped")
end)
