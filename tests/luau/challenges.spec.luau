-- Hourly / Daily challenges: the deterministic pick, flat rewards, one pay per key, the remote shape, the profile sanitiser,
-- and that a modifier really changes the match.

local Server = game:GetService("ServerScriptService").Server
local Challenges = require(Server.Rules.Challenges)
local Config = require(Server.Config.Challenges)
local Rewards = require(Server.Rules.Rewards)
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)
local Stages = require(Server.Config.Stages)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)
local Balance = require(Server.Config.Balance)
local Board = require(Server.Rules.Board)

local DAY, HOUR = 86400, 3600
local T = 20000 * DAY + 5 * HOUR + 123 -- a fixed os.time(): hour 5 of day 20000

local function fresh()
	local p = ProfileSchema.Default()
	p.StagesCleared.W1S1 = true
	return p
end

test("pick: the hour's and the day's sets are a pure function of the clock", function()
	local a, b = Challenges.Pick("Hourly", T), Challenges.Pick("Hourly", T + 1800)
	expectEq(#a, 1, "one hourly")
	expectEq(a[1].Key, b[1].Key, "the same hour, the same challenge")
	expectEq(a[1].Modifier, b[1].Modifier, "same modifier")
	expectEq(a[1].EndsAt, 20000 * DAY + 6 * HOUR, "ends at the next full hour")
	local d1, d2 = Challenges.Pick("Daily", T), Challenges.Pick("Daily", T + 10 * HOUR)
	expectEq(#d1, Config.DailyCount, "three daily")
	local seen = {}
	for i, e in d1 do
		expectEq(e.Key, d2[i].Key, "same day, same key " .. i)
		expectEq(e.Modifier, d2[i].Modifier, "same day, same modifier " .. i)
		expect(Config.Modifiers[e.Modifier] ~= nil and not seen[e.Modifier], "a known, distinct modifier " .. i)
		seen[e.Modifier] = true
	end
	local mods, days = {}, {}
	for h = 0, 47 do
		mods[Challenges.Find("Hourly", 1, T + h * HOUR).Modifier] = true
		days[Challenges.Find("Daily", 1, T + h * DAY).Modifier] = true
	end
	local n = 0
	for _ in mods do
		n += 1
	end
	expect(n >= 3, "48 hours show at least 3 different modifiers")
	expect(Challenges.Pick("Daily", T + DAY)[1].Key ~= d1[1].Key, "a new day has new keys")
	expectEq(Challenges.Find("Hourly", 2, T), nil, "bad index")
	expectEq(Challenges.Find("Weekly", 1, T), nil, "bad kind")
	expectEq(Challenges.Find("Daily", 1, -1), nil, "bad time")
	expectEq(Challenges.Resolve(d1[2].Key).Modifier, d1[2].Modifier, "a key resolves to the same entry")
	for _, bad in { "", "H", "Hx", "D5", "D5_4", "D5_", "H" .. ("9"):rep(30), "H99999999999", 5, true } do
		expectEq(Challenges.Resolve(bad), nil, "bad key " .. tostring(bad))
	end
end)

test("rewards: flat, valid bundles of World 1 materials, crystals or gems", function()
	local mats = {}
	for _, id in Stages.Material[1] do
		mats[id] = true
	end
	local function check(e)
		expect(Rewards.Valid(e.Bundle), "valid bundle " .. e.Key)
		for id in e.Bundle.Items or {} do
			expect(mats[id], "a world 1 material")
		end
		expect(next(e.Bundle) ~= nil, "pays something")
	end
	for h = 0, 200 do
		check(Challenges.Find("Hourly", 1, T + h * HOUR))
	end
	for d = 0, 60 do
		for i = 1, 3 do
			local e = Challenges.Find("Daily", i, T + d * DAY)
			check(e)
			expectEq(
				e.Bundle.Items[next(e.Bundle.Items)],
				Config.DailyRewards[i].N,
				"slot pay never scales with the day"
			)
		end
	end
	expectEq(Challenges.Resolve("D5_C").Kind, "Chest", "the chest key resolves")
	local view = Challenges.View(fresh(), T)
	expectEq(#view.Daily, 3, "view rows")
	expect(not view.Locked and view.Hourly.Rewards[1] ~= nil and view.Chest.Rewards[1] ~= nil, "view shape")
	expect(Challenges.View(ProfileSchema.Default(), T).Locked, "locked until Stage 1 is cleared")
end)

test("claim: one pay per key, the chest once when all three daily are done", function()
	local p = fresh()
	local h = Challenges.Find("Hourly", 1, T)
	local ok, paid = Challenges.Claim(p, h.Key, T)
	expect(ok and Rewards.Valid(paid), "paid")
	local after = { Gems = p.Gems, TraitCrystals = p.TraitCrystals, Items = table.clone(p.Items) }
	expect(p.Challenges[h.Key] == true, "flag set")
	local again, code = Challenges.Claim(p, h.Key, T + 10)
	expect(not again and code == "AlreadyDone", "second claim refused")
	expectEq(p.Gems, after.Gems, "no second gem pay")
	expectEq(p.TraitCrystals, after.TraitCrystals, "no second crystal pay")
	for id, n in p.Items do
		expectEq(n, after.Items[id], "no second item pay " .. id)
	end
	local _, late = Challenges.Claim(p, Challenges.Find("Hourly", 1, T + HOUR).Key, T)
	expectEq(late, "Expired", "a future key is not claimable")
	local q = fresh()
	local _, expired = Challenges.Claim(q, h.Key, T + 2 * HOUR + 1)
	expectEq(expired, "Expired", "an hour ended more than the grace ago")
	expect(Challenges.Claim(q, h.Key, T + HOUR + 60), "a run that began in the hour may finish a little after it")
	expectEq(select(2, Challenges.Claim(q, "nope", T)), "BadKey", "bad key")
	expectEq(select(2, Challenges.Claim(q, "D5_C", T)), "BadKey", "the chest is never claimed by key")

	local day = fresh()
	local chestKey = `D{T // DAY}_C`
	local gemsBefore = 0
	for i = 1, 3 do
		local e = Challenges.Find("Daily", i, T)
		local ok2, bundle = Challenges.Claim(day, e.Key, T)
		expect(ok2, "daily " .. i)
		if i < 3 then
			expect(
				not day.Challenges[chestKey] and (bundle.Items[Stages.Material[1][5]] == nil),
				"no chest before the third"
			)
		else
			expect(day.Challenges[chestKey] == true, "chest flagged on the third")
			expectEq(bundle.Items[Stages.Material[1][5]], Config.DailyChest.N, "the chest pays its tier 5 material")
			expect((bundle.Gems or 0) >= Config.DailyChest.Gems, "and gems")
		end
		gemsBefore = day.Gems
	end
	local _, dup = Challenges.Claim(day, `D{T // DAY}_3`, T)
	expectEq(dup, "AlreadyDone", "no second chest")
	expectEq(day.Gems, gemsBefore, "nothing paid again")
	local bad = fresh()
	bad.Challenges = nil
	expectEq(select(2, Challenges.Claim(bad, h.Key, T)), "BadKey", "a corrupt profile is refused, not thrown")
end)

test("remote shape: (kind, index) only", function()
	local shape = RemoteGuard.Specs.StartChallenge
	expectEq(shape.argc, 3, "seq, kind, index")
	expect(shape.check("Hourly", 1) and shape.check("Daily", 1) and shape.check("Daily", 3), "valid")
	for _, bad in
		{
			{ "Hourly", 2 },
			{ "Daily", 0 },
			{ "Daily", 4 },
			{ "Daily", 1.5 },
			{ "Weekly", 1 },
			{ 1, 1 },
			{ "Daily", "1" },
			{ "Daily", 0 / 0 },
			{ "Hourly", nil },
			{ "", 1 },
		}
	do
		expect(not shape.check(bad[1], bad[2]), "rejects " .. tostring(bad[1]) .. "," .. tostring(bad[2]))
	end
	expect(Balance.Remotes.StartChallenge.rate > 0 and Balance.Remotes.StartChallenge.burst > 0, "has a bucket")
end)

test("profile: Challenges defaults to {}, a missing field loads, bad data is cleaned, old keys pruned", function()
	expectEq(next(ProfileSchema.Default().Challenges), nil, "default empty")
	local old = ProfileSchema.Default()
	old.Challenges = nil
	local loaded = ProfileSchema.Migrate(old)
	expect(
		type(loaded.Challenges) == "table" and next(loaded.Challenges) == nil,
		"a save without the field loads as {}"
	)
	expectEq(loaded.Version, ProfileSchema.VERSION, "no version bump")
	local now = os.time()
	local good = Challenges.Find("Hourly", 1, now).Key
	local stale = Challenges.Find("Hourly", 1, now - 10 * DAY).Key
	local p = ProfileSchema.Default()
	p.Challenges = {
		[good] = true,
		[stale] = true,
		["H5"] = true,
		["nonsense"] = true,
		["D5_C"] = "yes",
		[("H"):rep(40)] = true,
		[7] = true,
	}
	local c = ProfileSchema.Migrate(p).Challenges
	expect(c[good] == true, "a current key survives")
	expect(c[stale] == nil and c["H5"] == nil, "old keys are pruned")
	expect(c.nonsense == nil and c["D5_C"] == nil and c[7] == nil, "malformed keys and non-booleans are dropped")
	local many = {}
	for h = 0, 150 do
		many[`H{now // HOUR - h}`] = true
	end
	local n = 0
	for _ in Challenges.Clean(many, now) do
		n += 1
	end
	expect(n <= Config.MaxKeys, "the key count is bounded")
	expectEq(next(Challenges.Clean("junk", now)), nil, "a non-table is {}")
end)

-- A fresh Solo state; steps until `count` enemies exist (or the time runs out), returns the state.
local function runUntil(state, count)
	local t = state.lastNow
	for _ = 1, 4000 do
		if #state.enemies >= count then
			break
		end
		t += 0.1
		Match.Step(state, t)
	end
	return state
end

local function plain()
	local state = Match.New(7, Random.new(3), 0, Dice.Deck)
	state.stage = 1
	return state
end

test("modifier: Swift makes enemies faster, Tough gives them more HP", function()
	local base = runUntil(plain(), 1)
	local swift = plain()
	expect(Match.SetModifier(swift, "Swift"), "set")
	runUntil(swift, 1)
	expectNear(swift.enemies[1].speed, base.enemies[1].speed * Config.Modifiers.Swift.SpeedMul, 1e-9, "speed x1.4")
	local tough = plain()
	Match.SetModifier(tough, "Tough")
	runUntil(tough, 1)
	expect(tough.enemies[1].hp > base.enemies[1].hp, "more HP")
	expect(not Match.SetModifier(plain(), "Nope") and not Match.SetModifier(plain(), 5), "unknown ids are refused")
end)

test("modifier: Swarm sends more enemies, IronBosses buffs only the boss, Fragile cuts lives", function()
	local base, swarm = plain(), plain()
	Match.SetModifier(swarm, "Swarm")
	for _, s in { base, swarm } do
		local t = 0
		for _ = 1, 100 do
			t += 0.1
			Match.Step(s, t)
		end
	end
	expect(swarm.nextEnemyId > base.nextEnemyId, "more enemies have spawned in the same time")
	local function queueAt(modifier, wave) -- the queue of `wave`, as the sim builds it
		local s = plain()
		if modifier then
			Match.SetModifier(s, modifier)
		end
		s.wave = wave - 1
		local t = 0
		for _ = 1, 600 do
			t += 0.1
			Match.Step(s, t)
			if s.wave == wave then
				break
			end
		end
		return s.queue
	end
	local b0, b1 = queueAt(nil, 5)[1], queueAt("IronBosses", 5)[1]
	expect(b0.kind == "Boss" and b1.kind == "Boss", "wave 5 is a boss wave")
	expectNear(b1.hp / b0.hp, Config.Modifiers.IronBosses.BossHpMul, 0.01, "boss HP x2.5")
	expectEq(queueAt("IronBosses", 1)[1].hp, queueAt(nil, 1)[1].hp, "other enemies are untouched")
	local frail = plain()
	Match.SetModifier(frail, "Fragile")
	expectEq(frail.lives, 2, "2 lives")
	expectEq(plain().lives, Balance.StartLives, "a plain run keeps its lives")
end)

test("modifier: LowMerge refuses a merge above pip 4, allows pip 3", function()
	local function board(pip)
		local state = plain()
		Match.SetModifier(state, "LowMerge")
		state.phase = "Playing"
		for cell = 1, 2 do
			Board.Summon(state.board, cell, "C03", state.nextDieId)
			state.nextDieId += 1
			state.board[cell].pip = pip
		end
		return state
	end
	local low = board(3)
	expect(Match.TryMerge(low, 1, 2), "pip 3 + 3 = 4 is allowed")
	local high = board(4)
	local ok, code = Match.TryMerge(high, 1, 2)
	expect(not ok and code == "IllegalMerge", "pip 4 + 4 would make 5: refused")
	expectEq(high.board[1].pip, 4, "the board is unchanged")
	local free = plain()
	free.phase = "Playing"
	for cell = 1, 2 do
		Board.Summon(free.board, cell, "C03", free.nextDieId)
		free.nextDieId += 1
		free.board[cell].pip = 4
	end
	expect(Match.TryMerge(free, 1, 2), "no modifier: the same merge works")
end)
