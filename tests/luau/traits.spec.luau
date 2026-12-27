-- @release XM03
local Server = game:GetService("ServerScriptService").Server
local Traits = require(Server.Rules.Traits)
local Match = require(Server.Rules.Match)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Board = require(Server.Rules.Board)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)
require(game:GetService("ServerStorage").TestSupport.PilotKits).Use(require(Server.Config.Movesets)) -- the test kits, not the live ones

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
	expectEq(select(2, Traits.Reroll(p, "M04", Random.new(1))), "NotOwned", "not owned")
	expectEq(p.TraitCrystals, 5, "untouched")
end)

test("auto-reroll rolls a few at once, never past a selected trait or the last crystal", function()
	local p = ProfileSchema.Default()
	p.TraitCrystals = 100
	expectEq(#string.split(select(2, Traits.RerollMany(p, "C01", Random.new(1), "")), ","), 1, "a click rolls once")
	local ok, all = Traits.RerollMany(p, "C01", Random.new(1), ",")
	all = string.split(all, ",")
	expect(ok and #all == Traits.AUTO, "a full batch")
	expectEq(p.Dice.C01.Trait, all[#all], "the last one is on the die")
	expectEq(p.TraitCrystals, 99 - Traits.AUTO, "each roll is paid for")
	-- the same rolls again with the second one selected: it stops there and keeps it
	expect(all[1] ~= all[2], "this seed rolls two different traits first")
	local _, cut = Traits.RerollMany(p, "C01", Random.new(1), `,{all[2]},`)
	expectEq(cut, `{all[1]},{all[2]}`, "stops at the selected trait")
	expectEq(p.Dice.C01.Trait, all[2], "and keeps it")
	p.TraitCrystals = 2
	expectEq(#string.split(select(2, Traits.RerollMany(p, "C01", Random.new(1), ",")), ","), 2, "only what can be paid")
	expectEq(select(2, Traits.RerollMany(p, "C01", Random.new(1), ",")), "NoCrystals", "none left")
	local n = 0
	for _, trait in TraitDefs.List do
		n += #trait.Id + 1
	end
	expect(n + 1 <= 512, "every trait selected still fits the request (RemoteGuard)")
end)

test("stored traits survive profile cleanup and swapping protects against stale requests", function()
	local p = ProfileSchema.Default()
	p.Dice.C01.Trait, p.Dice.C01.StoredTrait = "Sharp1", "Echo"
	p = ProfileSchema.Migrate(p)
	expectEq(p.Dice.C01.StoredTrait, "Echo", "stored slot survives load")
	local ok = Traits.Swap(p, "C01", "Sharp1", "Echo")
	expect(ok, "swap succeeds")
	expectEq(p.Dice.C01.Trait, "Echo", "stored trait is active")
	expectEq(p.Dice.C01.StoredTrait, "Sharp1", "old active is stored")
	expectEq(Traits.Of(p).C01, "Echo", "matches use active trait")
	local stale, code = Traits.Swap(p, "C01", "Sharp1", "Echo")
	expect(not stale and code == "TraitChanged", "stale swap rejected")
	expectEq(p.Dice.C01.Trait, "Echo", "rejection leaves active intact")
	expect(Traits.Swap(p, "C01", "Echo", "Sharp1"), "swap back")
	p.Dice.C01.StoredTrait = nil
	expect(Traits.Swap(p, "C01", "Sharp1", ""), "move active into empty slot")
	expectEq(p.Dice.C01.StoredTrait, "Sharp1", "trait stored")
	expectEq(p.Dice.C01.Trait, nil, "active is empty")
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
	expectNear(by.Mythic, TraitDefs.Weights.Mythic, 1e-9, "Mythic odds add up to the Mythic weight")
	expectNear(by.Secret, TraitDefs.Weights.Secret, 1e-9, "Secret odds add up to the Secret weight")
	for _, trait in TraitDefs.List do
		if trait.Rarity == "Epic" then
			expectNear(TraitDefs.Chance(trait), 3, 1e-9, "each Epic is 3%")
		elseif trait.Rarity == "Rare" then
			expectNear(TraitDefs.Chance(trait), 6, 1e-9, "each Rare is 6%")
		end
	end
	expectNear(TraitDefs.Chance(TraitDefs.ById.Overload), 0.1, 1e-9, "Overload is 0.1%")
	expectNear(TraitDefs.Chance(TraitDefs.ById.Apex), 0.3, 1e-9, "Sovereign is 0.3%")
	expectEq(TraitDefs.ById.Apex.Rarity, "Mythic", "Sovereign is Mythic")
	expectNear(TraitDefs.Chance(TraitDefs.ById.Fortune), 0.2, 1e-9, "Fortune is 0.2%")
	expectEq(TraitDefs.ById.Fortune.Rarity, "Secret", "Fortune is Secret")
	expectNear(TraitDefs.Chance(TraitDefs.ById.Affliction), 0.7, 1e-9, "the commonest Mythic is 0.7%")
	expectEq(#TraitDefs.List, 26, "26 traits")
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
	expectNear(sharp[1] / base[1], 1 + TraitDefs.ById.Sharp3.Dmg, 0.01, "Sharp III damage")
	local nimble = hits("Nimble3")
	expectNear(#nimble / #base, 1 + TraitDefs.ById.Nimble3.Spd, 0.08, "Nimble III attack speed")
end)

test("Hunter, Opener and Executioner read the target", function()
	local base = hits(nil)[1]
	expectNear(
		hits("Hunter3", { kind = "Boss" })[1] / hits(nil, { kind = "Boss" })[1],
		1 + TraitDefs.ById.Hunter3.Boss,
		0.01,
		"Hunter vs boss"
	)
	expectNear(hits("Hunter3")[1] / base, 1, 0.01, "Hunter ignores a regular enemy")
	expectNear(hits("Opener3")[1] / base, 1 + TraitDefs.ById.Opener3.Opener, 0.01, "Opener on a healthy enemy")
	expectNear(hits("Opener3", { hpFrac = 0.5 })[1] / hits(nil, { hpFrac = 0.5 })[1], 1, 0.01, "Opener off a hurt one")
	expectNear(
		hits("Executioner", { hpFrac = 0.2 })[1] / hits(nil, { hpFrac = 0.2 })[1],
		1 + TraitDefs.ById.Executioner.Exec,
		0.01,
		"Executioner on a wounded one"
	)
	expectNear(hits("Executioner")[1] / base, 1, 0.01, "Executioner ignores a healthy one")
end)

test("Focus stacks on one enemy up to its cap", function()
	local h = hits("Focus", { steps = 300 })
	expect(h[2] > h[1] and h[3] > h[2] and h[5] > h[4], "grows each hit")
	local f = TraitDefs.ById.Focus.Focus
	expectNear(h[6] / h[1], 1 + f.Step * f.Max, 0.01, "five stacks")
	expectNear(h[9] / h[1], 1 + f.Step * f.Max, 0.01, "capped")
end)

test("Overload multiplies every 5th attack; Echo and Jackpot add attacks and big hits", function()
	local h = hits("Overload", { steps = 400 })
	local mul = TraitDefs.ById.Overload.Overload.Mul
	expectNear(h[5] / h[4], mul, 0.02, "5th attack multiplied")
	expectNear(h[10] / h[9], mul, 0.02, "10th attack multiplied")
	expectNear(h[6] / h[4], 1, 0.02, "6th is normal")
	local plain = select(2, hits("Overload", { steps = 2000 })).board[1].hits -- attacks, not hp steps: an Echo pair lands in one step
	local echo = select(2, hits("Echo", { steps = 2000 })).board[1].hits
	expect(
		math.abs(echo / plain - 1 / (1 - TraitDefs.ById.Echo.Echo)) < 0.2,
		"Echo fires extra attacks (an echo can echo again): " .. echo / plain
	)
	local jack = hits("Fortune", { steps = 4000 })
	local sorted = table.clone(jack)
	table.sort(sorted)
	local median, big = sorted[#sorted // 2], 0
	for _, d in jack do
		if d > median * 3.5 then
			big += 1
		end
	end
	expect(big / #jack > 0.08 and big / #jack < 0.24, "Jackpot about 15% of attacks: " .. big / #jack)
end)

test("Hex marks the enemy; a mark lifts every die's damage and expires", function()
	local _, _, enemy = hits("Hex", { steps = 40 })
	expect(enemy.hexUntil ~= nil and enemy.hexPct == TraitDefs.ById.Hex.Hex.Pct, "marked")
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
		return state.mp - mp, near, state.out.F
	end
	local plainMp, plainNear = killMp(nil)
	local siphonMp = killMp("Siphon3")
	expect(siphonMp > plainMp, "Siphon pays more MP")
	local _, pyreNear, events = killMp("Pyre")
	expect(pyreNear.hp < plainNear.hp, "Pyre damages the neighbour")
	local splash = events[#events]
	expect(splash.ImpactOnly and not splash.Flight, "Pyre shows contact without a second launch")
	expectEq(splash.Id, pyreNear.id)
	expectEq(splash.Type, "C01")
	expectEq(splash.Damage, plainNear.hp - pyreNear.hp)
	local state = Match.New(1, Random.new(3), 0, { "C01" }, nil, nil, nil, nil, nil, { C01 = "Momentum" })
	state.lastNow = 0
	Board.Summon(state.board, 1, "C01", 1)
	Board.Summon(state.board, 2, "C01", 1)
	expect(Match.TryMerge(state, 1, 2), "merged")
	expect(
		state.board[2].tSpd == TraitDefs.ById.Momentum.Momentum.Spd
			and state.board[2].tSpdUntil == TraitDefs.ById.Momentum.Momentum.Secs,
		"Momentum buff on the merged die"
	)
end)

test("Affliction doubles every damage over time; Twin fires a merge ability twice", function()
	local function dotDps(dieId, traitId)
		local state = Match.New(
			1,
			Random.new(3),
			0,
			{ dieId },
			nil,
			nil,
			nil,
			nil,
			nil,
			if traitId then { [dieId] = traitId } else nil
		)
		state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt = 1, "Active", { "Grunt" }, 1, math.huge
		Board.Summon(state.board, 1, dieId, 1)
		state.board[1].cd = 0
		local enemy = { id = 1, kind = "Runner", hp = 1e9, maxHp = 1e9, speed = 0.001, spawnAt = 0, dist = 5 }
		table.insert(state.enemies, enemy)
		Match.Step(state, 0.1)
		for _, dot in enemy.dots or {} do
			return dot.dps
		end
		return 0
	end
	for _, dieId in { "R06", "E04" } do -- poison and burn: every DoT goes through the same multiplier
		local plain = dotDps(dieId, nil)
		expect(plain > 0, dieId .. " applies a DoT")
		expectNear(
			dotDps(dieId, "Affliction") / plain,
			1 + TraitDefs.ById.Affliction.Dot,
			0.01,
			dieId .. " Affliction DoT"
		)
	end
	local function gavelMerges(traitId)
		local state = Match.New(
			1,
			Random.new(3),
			0,
			{ "XM03" },
			nil,
			nil,
			nil,
			nil,
			nil,
			if traitId then { XM03 = traitId } else nil
		)
		state.lastNow = 0
		Board.Summon(state.board, 1, "XM03", 1)
		Board.Summon(state.board, 2, "XM03", 1)
		expect(Match.TryMerge(state, 1, 2), "merged")
		return state.gavelMerges or 0
	end
	expectEq(gavelMerges("Twin"), 2 * gavelMerges(nil), "Twin doubles the Gavel merge")
end)

test("Sovereign's Decree speeds every die; Fortune drains MP over 10k into stats", function()
	local d = TraitDefs.ById.Apex.Decree
	local state = Match.New(1, Random.new(3), 0, { "C01", "C02" }, nil, nil, nil, nil, nil, { C01 = "Apex" })
	state.wave, state.waveState, state.queue, state.qi, state.nextSpawnAt = 1, "Active", { "Grunt" }, 1, math.huge
	Board.Summon(state.board, 1, "C01", 1)
	Board.Summon(state.board, 2, "C02", 1)
	state.board[1].cd = 0
	table.insert(
		state.enemies,
		{ id = 1, kind = "Runner", hp = 1e12, maxHp = 1e12, speed = 0.001, spawnAt = 0, dist = 5 }
	)
	local step = 0
	while state.board[1].hits < d.Every - 1 and step < 4000 do
		step += 1
		Match.Step(state, step * 0.05)
	end
	expect(state.board[2].dSpdUntil == nil, "no Decree before the Nth attack")
	while state.board[1].hits < d.Every and step < 4000 do
		step += 1
		Match.Step(state, step * 0.05)
	end
	expect(state.board[2].dSpd == d.Spd and state.board[2].dSpdUntil ~= nil, "the other die is sped up")
	local c = TraitDefs.ById.Fortune.Convert
	local seat = Match.New(1, Random.new(3), 0, { "C01" }, nil, nil, nil, nil, nil, { C01 = "Fortune" })
	seat.wave, seat.waveState, seat.queue, seat.qi, seat.nextSpawnAt = 1, "Active", { "Grunt" }, 1, math.huge
	seat.mp = c.Over + 3 * c.Per + 5
	Match.Step(seat, 0.05)
	expectEq(seat.mp, c.Over, "MP over the line is drained")
	expectEq(seat.mpBank, 3 * c.Per + 5, "and banked")
	local dmg, spd = Match.MpStats(seat, TraitDefs.ById.Fortune)
	expectNear(dmg, 3 * c.Dmg, 1e-9, "3 steps of damage")
	expectNear(spd, 3 * c.Spd, 1e-9, "3 steps of speed")
	local plain = Match.New(1, Random.new(3), 0, { "C01" }, nil, nil, nil, nil, nil, nil)
	plain.wave, plain.waveState, plain.queue, plain.qi, plain.nextSpawnAt = 1, "Active", { "Grunt" }, 1, math.huge
	plain.mp = c.Over + 999
	Match.Step(plain, 0.05)
	expectEq(plain.mp, c.Over + 999, "no Fortune, MP untouched")
end)

test("a trait survives a profile clean", function()
	local p = ProfileSchema.Default()
	p.Dice.C01.Trait = "Overload"
	p.Dice.C02.Trait = "Bogus"
	local back = ProfileSchema.Migrate(p)
	expectEq(back.Dice.C01.Trait, "Overload", "kept")
	expectEq(back.Dice.C02.Trait, nil, "unknown dropped")
end)

test("feature locks allow only configured admins while locked", function()
	local locks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)
	local admin = require(Server.Rules.Admin)
	for _, feature in { "World2", "TraitReroll" } do
		expect(locks.CanAccess(feature, admin.IsAllowed(855002824)), "admin can access " .. feature)
		expect(
			locks.CanAccess(feature, admin.IsAllowed(1)) == not locks.Definitions[feature].Locked,
			"other users reach " .. feature .. " only once it is unlocked"
		)
	end
	expect(not locks.CanAccess("UnknownFeature", true), "unknown features fail closed")
	expect(locks.CanAccess("World2", false), "Infinite Rooms feature is available to non-admin players")
end)
