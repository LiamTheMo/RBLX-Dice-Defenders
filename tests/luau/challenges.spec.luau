-- Challenges (Half-hourly / Daily / Weekly): the deterministic pick, tier difficulty, drops and the evolution economy, one pay per key,
-- the remote shape, the profile sanitiser, and that a modifier really changes the match.

local Server = game:GetService("ServerScriptService").Server
local Challenges = require(Server.Rules.Challenges)
local Config = require(Server.Config.Challenges)
local EvoMats = require(Server.Config.EvoMats)
local Inventory = require(Server.Config.Inventory)
local Rewards = require(Server.Rules.Rewards)
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)
local Stages = require(Server.Config.Stages)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)
local Balance = require(Server.Config.Balance)
local Board = require(Server.Rules.Board)

local DAY, HALF = 86400, 1800
local T = 20000 * DAY + 5 * 3600 + 123 -- a fixed os.time()

local function fresh()
	local p = ProfileSchema.Default()
	for stage = 1, Stages.Count do
		p.StagesCleared[Stages.Flag(1, stage)] = true
	end
	return p
end

test("pick: every tier is a pure function of the clock", function()
	local a, b = Challenges.Find("Half", 1, T), Challenges.Find("Half", 1, T + 60)
	expectEq(a.Key, b.Key, "the same half hour, the same challenge")
	expectEq(a.EndsAt - a.StartsAt, HALF, "30 minutes")
	expect(Challenges.Find("Half", 1, T + HALF).Key ~= a.Key, "the next half hour is new")
	local d1, d2 = {}, {}
	for i = 1, Config.DailyCount do
		d1[i], d2[i] = Challenges.Find("Daily", i, T), Challenges.Find("Daily", i, T + 10 * 3600)
		expectEq(d1[i].Key, d2[i].Key, "same day, same key " .. i)
		expectEq(d1[i].Modifier, d2[i].Modifier, "same modifier " .. i)
		expect(Config.Modifiers[d1[i].Modifier] ~= nil, "a known modifier")
	end
	local w1, w2 = Challenges.Find("Weekly", 1, T), Challenges.Find("Weekly", 1, T + 3 * DAY)
	expect(w1.Key == w2.Key or w1.EndsAt < T + 3 * DAY, "a weekly lasts its Monday-start week")
	expectEq(w1.EndsAt - w1.StartsAt, 7 * DAY, "a week")
	local mods, worlds = {}, {}
	for h = 0, 95 do
		local e = Challenges.Find("Half", 1, T + h * HALF)
		mods[e.Modifier] = true
		worlds[e.World] = true
	end
	local n = 0
	for _ in mods do
		n += 1
	end
	expect(n >= 3, "two days of half hours show at least 3 modifiers")
	for world in worlds do
		expect(table.find(Config.Worlds(), world) ~= nil, "only released Story maps are picked")
	end
	expectEq(Challenges.Find("Hourly", 1, T), nil, "the old kind is gone")
	expectEq(Challenges.Find("Daily", 4, T), nil, "bad index")
	expectEq(Challenges.Find("Weekly", 2, T), nil, "bad weekly index")
	expectEq(Challenges.Find("Daily", 1, -1), nil, "bad time")
	expectEq(Challenges.Resolve(d1[2].Key).Modifier, d1[2].Modifier, "a key resolves to the same entry")
	for _, bad in
		{ "", "M", "Mx", "K", "D5", "D5_4", "D5_C", "D5_", "M" .. ("9"):rep(30), "M99999999999", "H5", 5, true }
	do
		expectEq(Challenges.Resolve(bad), nil, "bad key " .. tostring(bad))
	end
end)

test("difficulty: half-hourly 6x, daily 8x, weekly 10x on top of the map's Story stage 6; wave 30", function()
	local h, d, w = Challenges.Find("Half", 1, T), Challenges.Find("Daily", 1, T), Challenges.Find("Weekly", 1, T)
	expectEq(h.HpMul, 6 * Stages.StoryHpMul(h.World, 6), "half-hourly")
	expectEq(d.HpMul, 8 * Stages.StoryHpMul(d.World, 6), "daily")
	expectEq(w.HpMul, 10 * Stages.StoryHpMul(w.World, 6), "weekly")
	expectEq(Config.HpMul("Half", 1), 15, "World 1: 6 x 2.5")
	expectEq(Config.HpMul("Half", 2), 60, "World 2: 6 x 10")
	expectEq(Config.HpMul("Half", 3), 150, "World 3: 6 x 25, ready for when it opens")
	expectEq(Config.ClearWave, 30, "wave 30")
	expectEq(Stages.ClearWave(1, Config.Stage), 30, "stage 6 of World 1 is wave 30")
	expectEq(Stages.ClearWave(2, Config.Stage), 30, "and of every later world")
	expect(h.RewardMul < d.RewardMul and d.RewardMul < w.RewardMul, "harder pays more of the Story pay")
end)

test("drops: valid items, rarer and smaller at half-hourly, sure and big at weekly", function()
	local function stats(e)
		local sure, total = 0, 0
		for _, d in e.Drops do
			expect(
				Inventory.Items[d.Id] ~= nil and Inventory.Items[d.Id].Kind == "Material",
				"a real material " .. d.Id
			)
			expect(d.Chance > 0 and d.Chance <= 1 and d.Min >= 1 and d.Max >= d.Min, "sane chance and amounts")
			total += d.Chance * (d.Min + d.Max) / 2
			sure += if d.Chance >= 1 then 1 else 0
		end
		return sure, total
	end
	local hSure, hTotal = stats(Challenges.Find("Half", 1, T))
	local dSure, dTotal = stats(Challenges.Find("Daily", 1, T))
	local wSure, wTotal = stats(Challenges.Find("Weekly", 1, T))
	expectEq(hSure, 0, "nothing is guaranteed at half-hourly")
	expect(dSure >= 3 and wSure >= 6, "daily and weekly always pay Epic and Legendary essence")
	expect(hTotal < dTotal / 2 and dTotal < wTotal, "expected pay climbs by tier")
	local counts, worlds, split = {}, {}, false
	for day = 0, 59 do
		local first, mods = nil, {}
		for i = 1, 3 do
			local e = Challenges.Find("Daily", i, T + day * DAY)
			expect(not mods[e.Modifier], "the three dailies have different modifiers")
			mods[e.Modifier] = true
			local seen, n = {}, 0
			for _, d in e.Drops do
				expect(not seen[d.Id], "a kind is featured once")
				seen[d.Id] = true
				n += if Config.PoolOf(d.Id) == "Legendary" then 1 else 0
			end
			counts[n], worlds[e.World] = true, true
			split = split or (first ~= nil and first ~= e.World)
			first = first or e.World
		end
	end
	expect(counts[2] and counts[3] and not counts[1] and not counts[4], "a daily features 2 or 3 Legendary kinds")
	expect(split, "the dailies of one day can be on different maps")
	for _, world in Config.Worlds() do
		expect(worlds[world], "every released map comes up")
	end
	for _, pool in { "Epic", "Legendary", "Mythic" } do
		local ids = {}
		for _, d in Challenges.Find("Daily", 1, T).Drops do
			if table.find(EvoMats.Pools[pool], d.Id) then
				ids[d.Id] = true
			end
		end
		expect(next(ids) ~= nil, "a daily features the " .. pool .. " pool")
	end
	-- every daily features the Mythic stone
	local mythics = {}
	for i = 1, 3 do
		for _, d in Challenges.Find("Daily", i, T).Drops do
			if table.find(EvoMats.Pools.Mythic, d.Id) then
				mythics[d.Id] = true
			end
		end
	end
	local n = 0
	for _ in mythics do
		n += 1
	end
	expectEq(n, #EvoMats.Pools.Mythic, "a day's dailies cover every Mythic stone")
end)

-- Best case of `count` challenges of a tier for one material: count x the largest single drop of it.
local function maxPer(tier: string, id: string, count: number): number
	local pool = Config.PoolOf(id)
	local spec = Config.Tiers[tier].Drops[pool]
	return count * spec.Max
end

test("economy: no recipe can be bought with 1 half-hourly or daily challenge, even with perfect luck", function()
	for die, recipe in EvoMats.Recipe do
		local rarity = Dice.Types[die].rarity
		for stage in EvoMats.Amounts[rarity] do
			for _, line in EvoMats.Cost(die, rarity, stage) do
				if Config.PoolOf(line.Id) == "Epic" or Config.PoolOf(line.Id) == "Legendary" then -- Prismatic is gated by its own rarity
					for _, tier in { "Half", "Daily" } do
						expect(
							maxPer(tier, line.Id, 1) < line.Amount,
							`{die} stage {stage}: a single {tier} challenge can never cover {line.Id} x{line.Amount}`
						)
					end
				end
			end
		end
	end
end)

test(
	"economy: the cheapest evolution is about 3 dailies of essence; a weekly alone cannot finish any evolution",
	function()
		local cost = EvoMats.Cost("L01", "Legendary", 1)
		local worstDays = 0
		for _, line in cost do
			local pool = Config.PoolOf(line.Id)
			if pool then
				local spec = Config.Tiers.Daily.Drops[pool]
				local featured = math.min(1, (spec.Count + spec.MaxCount) / 2 / #EvoMats.Pools[pool]) -- how often this kind is on offer
				local avg = featured * spec.Chance * (spec.Min + spec.Max) / 2
				local dailies = line.Amount / avg
				expect(dailies >= 2.5 and dailies <= 4.5, `{line.Id}: about 3-4 dailies on average (got {dailies})`)
				worstDays = math.max(worstDays, dailies)
			end
		end
		for die in EvoMats.Recipe do
			local rarity = Dice.Types[die].rarity
			local relic = false
			for _, line in EvoMats.Cost(die, rarity, 1) do
				relic = relic or line.Id == EvoMats.Relic[die].Id
			end
			expect(relic, die .. " always needs its Ranger relic, so challenges alone never evolve a die")
		end
		-- later stages and higher rarities cost strictly more
		local function total(die, rarity, stage)
			local n = 0
			for _, line in EvoMats.Cost(die, rarity, stage) do
				n += line.Amount
			end
			return n
		end
		expect(total("L01", "Legendary", 1) < total("M01", "Mythic", 1), "Mythic costs more than Legendary")
		expect(total("M01", "Mythic", 1) < total("M01", "Mythic", 2), "stage 2 costs more than stage 1")
		expect(total("M01", "Mythic", 2) < total("S01", "Secret", 2), "Secret stage 2 is the most expensive")
		expect(total("S01", "Secret", 1) > total("M01", "Mythic", 1), "Secret stage 1 costs more than Mythic stage 1")
	end
)

test(
	"recipes: every evolvable die has one, at most two dice share a Legendary set, Prismatic only on Mythic and Secret",
	function()
		local seen = {}
		for _, die in EvoMats.RelicDice do
			local r = EvoMats.Recipe[die]
			expect(r ~= nil and EvoMats.Relic[die] ~= nil, die .. " has a recipe and a relic")
			expect(Inventory.Items["Relic" .. die] ~= nil, die .. " relic is an inventory item")
			local key = table.concat(r.Legendary, ",")
			expect((seen[key] or 0) < 2, die .. " shares its Legendary set with one die at most")
			seen[key] = (seen[key] or 0) + 1
			local rarity = Dice.Types[die].rarity
			expectEq(r.Mythic ~= nil, rarity ~= "Legendary", die .. " Prismatic only for Mythic and Secret")
			local c = EvoMats.Relic[die].Chance
			expect(c[1] > 0 and c[1] < c[2] and c[2] < c[3] and c[3] <= 1, die .. " drops more often each level")
		end
		local n = 0
		for _ in EvoMats.Recipe do
			n += 1
		end
		expectEq(n, #EvoMats.RelicDice, "no stray recipes")
	end
)

test(
	"relics: every die item but the raid dice's drops at all three Ranger levels of its own world and nowhere else",
	function()
		local Ranger = require(game:GetService("ServerScriptService").Server.Rules.Ranger)
		local home, n = {}, 0
		for world = 1, 4 do
			for level = 1, 3 do
				local drops = Ranger.Drops(world, level)
				expect(#drops > 0, `World {world} level {level} drops something`)
				for _, d in drops do
					home[d.Id] = home[d.Id] or world
					expectEq(home[d.Id], world, d.Id .. " drops in one world")
					n += 1
				end
			end
		end
		local Balance = require(game:GetService("ServerScriptService").Server.Config.Balance)
		expectEq(n, 3 * (#EvoMats.RelicDice - #Balance.RaidDice), "all of them, at every level")
		for _, die in EvoMats.RelicDice do
			if EvoMats.RaidRelics[die] then
				expectEq(home["Relic" .. die], nil, die .. " relic: the Raid Shop only")
				continue
			end
			expectEq(home["Relic" .. die], Dice.Types[die].world, die .. " relic drops in the world of its die")
		end
	end
)

test("claim: one pay per key, rolled materials, Gems and Trait Crystals", function()
	local p = fresh()
	local d = Challenges.Find("Daily", 1, T)
	local ok, paid = Challenges.Claim(p, d.Key, T, Random.new(5))
	expect(ok and Rewards.Valid(paid), "paid a valid bundle")
	expectEq(p.Gems, ProfileSchema.Default().Gems + Config.Tiers.Daily.Gems, "flat gems")
	local violet = 0
	for _, id in EvoMats.Pools.Epic do
		violet += p.Items[id] or 0
	end
	expect(violet >= 6 and violet <= 8, "Violet paid 6-8 copies")
	expect(p.Challenges[d.Key] == true, "flag set")
	local items = table.clone(p.Items)
	local again, code = Challenges.Claim(p, d.Key, T + 10, Random.new(5))
	expect(not again and code == "AlreadyDone", "second claim refused")
	for id, n in p.Items do
		expectEq(n, items[id], "no second item pay " .. id)
	end
	expectEq(
		select(2, Challenges.Claim(p, Challenges.Find("Half", 1, T + HALF).Key, T, Random.new(1))),
		"Expired",
		"a future key is not claimable"
	)
	local q = fresh()
	local h = Challenges.Find("Half", 1, T)
	expectEq(
		select(2, Challenges.Claim(q, h.Key, T + HALF + 3601, Random.new(1))),
		"Expired",
		"ended more than the grace ago"
	)
	expect(
		Challenges.Claim(q, h.Key, T + HALF + 60, Random.new(1)),
		"a run that began in the window may finish a little after it"
	)
	expectEq(select(2, Challenges.Claim(q, "nope", T, Random.new(1))), "BadKey", "bad key")
	local bad = fresh()
	bad.Challenges = nil
	expectEq(
		select(2, Challenges.Claim(bad, h.Key, T, Random.new(1))),
		"BadKey",
		"a corrupt profile is refused, not thrown"
	)
end)

test("roll: chances behave (seeded)", function()
	local rng = Random.new(99)
	local hits, trials = 0, 4000
	for _ = 1, trials do
		if next(Challenges.Roll({ { Id = "EssenceViolet", Chance = 0.10, Min = 1, Max = 1 } }, rng)) then
			hits += 1
		end
	end
	expect(hits > trials * 0.07 and hits < trials * 0.13, `10% roll hit {hits}/{trials}`)
	local always = Challenges.Roll({ { Id = "EssenceViolet", Chance = 1, Min = 3, Max = 4 } }, rng)
	expect(always.EssenceViolet >= 3 and always.EssenceViolet <= 4, "sure drops pay inside the range")
end)

test("view: shape, each locked until its own map's Story is cleared", function()
	local view = Challenges.View(fresh(), T)
	expectEq(#view.Daily, 3, "three dailies")
	expect(view.Half.Kind == "Half" and view.Weekly.Kind == "Weekly", "shape")
	expect(view.Half.Drops[1].Name ~= nil and view.Daily[1].HpMul == 8, "rows carry names and HP")
	local function rows(v)
		return { v.Half, v.Daily[1], v.Daily[2], v.Daily[3], v.Weekly }
	end
	for _, row in rows(Challenges.View(ProfileSchema.Default(), T)) do
		expect(row.Locked, "a new player: all locked")
	end
	for _, row in rows(Challenges.View(ProfileSchema.Default(), T, true)) do
		expect(not row.Locked, "an admin: none locked")
	end
	-- World 1 cleared only: exactly the World 1 ones open, in the view and on the server
	local p = ProfileSchema.Default()
	for stage = 1, Stages.Count do
		p.StagesCleared[Stages.Flag(1, stage)] = true
	end
	local seen = {}
	for i = 0, 39 do
		local at = T + i * 1800
		local row = Challenges.View(p, at).Half
		seen[row.World] = true
		expectEq(row.Locked, row.World ~= 1, "locked exactly off World 1")
		local entry, code = Challenges.Pick(p, "Half", 1, at)
		expect((entry ~= nil) == (row.World == 1), "the server agrees")
		expect(row.World == 1 or code == "StageLocked", "and says why")
	end
	expect(seen[1] and seen[2], "both maps came up")
end)

test("remote shape: (kind, index) only", function()
	local shape = RemoteGuard.Specs.StartChallenge
	expectEq(shape.argc, 3, "seq, kind, index")
	expect(
		shape.check("Half", 1) and shape.check("Daily", 1) and shape.check("Daily", 3) and shape.check("Weekly", 1),
		"valid"
	)
	for _, bad in
		{
			{ "Half", 2 },
			{ "Weekly", 2 },
			{ "Hourly", 1 },
			{ "Daily", 0 },
			{ "Daily", 4 },
			{ "Daily", 1.5 },
			{ 1, 1 },
			{ "Daily", "1" },
			{ "Daily", 0 / 0 },
			{ "Half", nil },
			{ "", 1 },
		}
	do
		expect(not shape.check(bad[1], bad[2]), "rejects " .. tostring(bad[1]) .. "," .. tostring(bad[2]))
	end
	expect(Balance.Remotes.StartChallenge.rate > 0 and Balance.Remotes.StartChallenge.burst > 0, "has a bucket")
end)

test("profile: Challenges defaults to {}, bad data is cleaned, old keys pruned, the key count is bounded", function()
	expectEq(next(ProfileSchema.Default().Challenges), nil, "default empty")
	local old = ProfileSchema.Default()
	old.Challenges = nil
	local loaded = ProfileSchema.Migrate(old)
	expect(
		type(loaded.Challenges) == "table" and next(loaded.Challenges) == nil,
		"a save without the field loads as {}"
	)
	local now = os.time()
	local good = Challenges.Find("Half", 1, now).Key
	local stale = Challenges.Find("Half", 1, now - 10 * DAY).Key
	local p = ProfileSchema.Default()
	p.Challenges = {
		[good] = true,
		[stale] = true,
		["M5"] = true,
		["H5"] = true,
		["nonsense"] = true,
		["D5_C"] = true,
		[("M"):rep(40)] = true,
		[7] = true,
	}
	local c = ProfileSchema.Migrate(p).Challenges
	expect(c[good] == true, "a current key survives")
	expect(c[stale] == nil and c["M5"] == nil, "old keys are pruned")
	expect(
		c.nonsense == nil and c["H5"] == nil and c["D5_C"] == nil and c[7] == nil,
		"retired and malformed keys are dropped"
	)
	local many = {}
	for h = 0, 400 do
		many[`M{now // HALF - h}`] = true
	end
	local n = 0
	for _ in Challenges.Clean(many, now) do
		n += 1
	end
	expect(n <= Config.MaxKeys, "the key count is bounded")
	expect(n >= 140, "three days of half-hour keys fit under the bound")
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

test("modifier: Swift makes enemies faster; a run's own HP multiplier scales every enemy", function()
	local base = runUntil(plain(), 1)
	local swift = plain()
	expect(Match.SetModifier(swift, "Swift"), "set")
	runUntil(swift, 1)
	expectNear(swift.enemies[1].speed, base.enemies[1].speed * Config.Modifiers.Swift.SpeedMul, 1e-9, "speed x1.4")
	local hard = plain()
	hard.runHpMul = Config.HpMul("Daily", 1)
	runUntil(hard, 1)
	expectNear(
		hard.enemies[1].hp / base.enemies[1].hp,
		Config.HpMul("Daily", 1) / Stages.StoryHpMul(1, 1),
		0.5,
		"runHpMul replaces the stage multiplier (and its World 1 ease)"
	)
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
	expectNear(b1.hp / b0.hp, Config.Modifiers.IronBosses.BossHpMul, 0.01, "boss HP x1.5")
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

test("co-op: the leader's pick starts, a stale or finished one does not", function()
	local function cleared()
		local p = ProfileSchema.Default()
		for _, world in Config.Worlds() do
			for stage = 1, Stages.Count do
				p.StagesCleared[Stages.Flag(world, stage)] = true
			end
		end
		return p
	end
	local leader, partner, fresh = cleared(), cleared(), ProfileSchema.Default()
	local key = Challenges.Find("Half", 1, T).Key
	local function start(now, who)
		local entry, code = Challenges.Pick(leader, "Half", 1, now)
		return Challenges.CoopReady(entry, code, key, who)
	end
	expect(start(T, partner), "both unlocked")
	expectEq(select(2, start(T, fresh)), "PartnerLocked", "the partner has not cleared the Story")
	expectEq(select(2, start(T, nil)), "NotLoaded", "the partner's profile is not in")
	expectEq(select(2, start(T + 1800, partner)), "ChallengeOver", "the half-hour rolled over while they waited")
	partner.Challenges[key] = true
	expect(start(T, partner), "a partner who finished it may help")
	expect(not Challenges.Claim(partner, key, T, Random.new(1)), "but is not paid twice")
	leader.Challenges[key] = true
	expectEq(select(2, start(T, partner)), "ChallengeOver", "the leader finished it")
	expectEq(select(2, Challenges.Pick(fresh, "Half", 1, T)), "StageLocked", "a locked leader cannot pick")
end)

test("ranger: every first clear pays more than a repeat, and more than the level before it", function()
	local Ranger = require(game:GetService("ServerScriptService").Server.Rules.Ranger)
	for world = 1, 4 do
		for level = 1, 3 do
			local first, again = Ranger.Pay(world, level, true), Ranger.Pay(world, level, false)
			expect(first.Gems >= again.Gems * 2 - 1 and first.TraitCrystals > 0 and again.TraitCrystals == nil, "first")
			if level > 1 then
				expect(first.Gems > Ranger.Pay(world, level - 1, true).Gems, "level")
			end
			if world > 1 then
				expect(first.Gems > Ranger.Pay(world - 1, level, true).Gems, "world")
			end
		end
	end
end)
