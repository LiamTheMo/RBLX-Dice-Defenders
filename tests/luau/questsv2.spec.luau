-- @release XM03
-- Quests V2 (docs/QUESTS_V2.md): the rotating Daily / Weekly sets, run counters and their anti-exploit gates, Dice quests, chests,
-- Guidebook II, and the v22 -> v23 migration (retired Story quests paid exactly once).

local Server = game:GetService("ServerScriptService").Server
local Quests = require(Server.Rules.Quests)
local Config = require(Server.Config.Quests)
local Claims = require(Server.Rules.Claims)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local DiceQuestDefs = require(game:GetService("ReplicatedStorage").Shared.DiceQuestDefs)
local Rewards = require(Server.Rules.Rewards)
local Match = require(Server.Rules.Match)
local Board = require(Server.Rules.Board)
local Dice = require(Server.Config.Dice)
local Enemies = require(Server.Config.Enemies)

Quests.Rng = {
	NextNumber = function()
		return 0.9999 -- never the claim bonus
	end,
}

local DAY = 86400
local N = 20000 * DAY

local function fresh() -- a world is cleared: the day's set has no stand-ins for locked modes (stars.spec covers those)
	local p = ProfileSchema.Default()
	p.StagesCleared.W1S5, p.StagesCleared.W1S6 = true, true
	return p
end

local function active(over)
	local rs = {
		Summons = 10,
		Merges = 3,
		BossKills = 0,
		Pip5 = 0,
		Pip7 = 0,
		Peak = {},
		KillsBy = {},
		BossBy = {},
		Coop = false,
	}
	for k, v in over or {} do
		rs[k] = v
	end
	return rs
end

local function settle(p, runId, waves, kills, now, deck, rs, stage)
	return Quests.SettleRun(p, runId, waves, kills, now, deck, nil, nil, nil, nil, nil, stage, rs)
end

local function find(view, id)
	for _, q in view.Quests do
		if q.Id == id then
			return q
		end
	end
	error("quest missing " .. id)
end

test("DailySet and WeeklySet are deterministic, one per group, and never repeat the previous period", function()
	local lastDay, lastWeek
	for day = 0, 600 do
		local set = Quests.DailySet(day)
		expectEq(#set, 6, "six dailies")
		for i, q in set do
			expectEq(q.Period, "Daily", "daily pool")
			expectEq(q.Group, Config.Groups.Daily[i], "one per group, in order")
			if lastDay then
				expect(lastDay[i] ~= q, `day {day} slot {i} repeats yesterday's pick {q.Id}`)
			end
		end
		lastDay = set
	end
	for week = 0, 300 do
		local set = Quests.WeeklySet(week)
		expectEq(#set, 6, "six weeklies")
		for i, q in set do
			expectEq(q.Period, "Weekly", "weekly pool")
			if lastWeek then
				expect(lastWeek[i] ~= q, `week {week} band {i} repeats {q.Id}`)
			end
		end
		lastWeek = set
	end
	-- asking out of order (a clock going back, another server) gives the same sets
	local a = Quests.DailySet(20100)
	Quests.DailySet(5)
	local b = Quests.DailySet(20100)
	for i = 1, 6 do
		expect(a[i] == b[i], "the same day gives the same set whatever was asked before")
	end
	-- every pool quest is picked sometime
	local seen = {}
	for day = 20000, 20400 do
		for _, q in Quests.DailySet(day) do
			seen[q.Id] = true
		end
	end
	for _, defs in Config.Pools.Daily do
		for _, q in defs do
			expect(seen[q.Id], q.Id .. " rotates in")
		end
	end
	-- a locked feature's quests stay out: they could never be done
	local locks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks).Definitions
	expectEq(seen.DC6 == true, not locks.Challenges.Locked, "Challenge daily only while open")
	expectEq(seen.DF1 == true, not locks.Ranger.Locked, "Ranger daily only while open")
	expectEq(seen.DD4 == true, not locks.TraitReroll.Locked, "reroll daily only while open")
end)

test("catalog: groups can rotate, rewards are valid and fit the menu's four cells, every counter moves", function()
	for period, pools in Config.Pools do
		for group, defs in pools do
			expect(#defs >= 2, `{period} {group} has at least two quests`)
		end
	end
	local used = {}
	for _, q in Config.List do
		if q.Period then
			local kinds = 0
			for key, v in q.Reward do
				if type(v) == "table" then
					for _ in v do
						kinds += 1
					end
				else
					kinds += 1
				end
				expect(key ~= "Gold" or v > 0, q.Id)
			end
			expect(kinds >= 1 and kinds <= 4, q.Id .. " pays one to four kinds of reward")
			local bundle = table.clone(q.Reward)
			bundle.RandomDie = nil
			expect(Rewards.Valid(bundle), q.Id .. " reward is valid")
			expect(q.Chest or Config.Counters[q.Counter], q.Id .. " has a counter")
			used[q.Counter or ""] = true
		end
	end
	for counter in Config.Counters do
		expect(used[counter], counter .. " drives a quest")
	end
	expectEq(#Config.Endless, 17, "endless quests")
end)

test("a far-future day cannot stall the pick (no endless walk)", function()
	local set = Quests.DailySet(1e9)
	expectEq(#set, 6, "answered at once")
	expectEq(#Quests.WeeklySet(1e8), 6, "weekly too")
end)

test("the Active rule: a run feeds quests only with waves >= 5, >= 8 summons and >= 1 merge", function()
	local cases = {
		{ "AFK at wave 8, no summons", 8, active({ Summons = 0, Merges = 0 }) },
		{ "wave 4", 4, active() },
		{ "7 summons", 8, active({ Summons = 7 }) },
		{ "no merge", 8, active({ Merges = 0 }) },
		{ "no record", 8, nil },
	}
	for _, c in cases do
		local p = fresh()
		expect(settle(p, 1, c[2], 100, N, { "C01" }, c[3]), c[1] .. " settles")
		expect(next(p.Daily.C) == nil and next(p.Weekly.C) == nil, c[1] .. ": no daily or weekly counter")
		expect(next(p.DiceQuests) == nil and p.Stats.Summons == 0, c[1] .. ": no dice or stats counter")
		expectEq(p.Stats.Kills, 100, c[1] .. ": Stats.Kills still counts")
		expectEq(p.RunsPlayed, 1, c[1] .. ": the run is still played")
	end
	local ok = fresh()
	settle(ok, 1, 5, 100, N, { "C01" }, active({ Summons = 8, Merges = 1 }))
	expectEq(ok.Daily.C.Runs, 1, "exactly at the gate counts")
end)

test("run counters feed today's and this week's counters, the Stats and the stage clear", function()
	local p = fresh()
	local rs = active({ Summons = 30, Merges = 9, BossKills = 4, Pip5 = 2, Pip7 = 1, Coop = true })
	settle(p, 1, 31, 500, N, { "C01" }, rs)
	for _, state in { p.Daily.C, p.Weekly.C } do
		expectEq(state.Kills, 500, "kills")
		expectEq(state.Runs, 1, "runs")
		expectEq(state.BossKills, 4, "boss kills")
		expectEq(state.CoopKills, 500, "co-op kills")
		expectEq(state.CoopRuns, 1, "co-op runs")
		expect(
			state.InfWave10 == 1 and state.InfWave15 == 1 and state.InfWave20 == 1 and state.InfWave30 == 1,
			"Infinite waves reached"
		)
		expectEq(state.InfWaves, 31, "Infinite waves cleared")
		expect(state.Summons == 30 and state.Merges == 9 and state.Pip5 == 2 and state.Pip7 == 1, "build counters")
		expectEq(state.StageClears, nil, "not a stage run")
	end
	expect(p.Stats.Summons == 30 and p.Stats.Merges == 9, "stats")
	local q = fresh()
	settle(q, 1, 6, 10, N, { "C01" }, active(), { Bundle = {}, Flag = "W1S1" })
	expectEq(q.Daily.C.StageClears, 1, "a cleared stage counts")
	expectEq(q.Stats.StageClears, 1, "stat")
	expect(q.Daily.C.InfWaves == nil and q.Daily.C.RangerClears == nil, "a Story stage is not Infinite and not Ranger")
	local ranger = fresh()
	settle(ranger, 1, 15, 10, N, { "C01" }, active({ Ranger = true }), { Bundle = {}, Flag = "RW1L1" })
	expectEq(ranger.Daily.C.RangerClears, 1, "a cleared Ranger level counts")
	expectEq(ranger.Daily.C.InfWave15, nil, "its waves are not Infinite waves")
	local lost = fresh()
	settle(lost, 1, 6, 10, N, { "C01" }, active(), { Bundle = {} }) -- a lost stage has no Flag
	expectEq(lost.Daily.C.StageClears, nil, "a lost stage is no clear")
	local solo = fresh()
	settle(solo, 1, 6, 10, N, { "C01" }, active())
	expect(solo.Daily.C.CoopKills == nil and solo.Daily.C.CoopRuns == nil, "solo runs are not Co-op")
end)

test("per-run caps and the 12 counted runs a day", function()
	local p = fresh()
	settle(p, 1, 6, 900000, N, { "C01" }, active({ BossKills = 5000, KillsBy = { C01 = 900000 } }))
	expectEq(p.Daily.C.Kills, Config.Gate.Caps.Kills, "kills capped per run")
	expectEq(p.Daily.C.BossKills, Config.Gate.Caps.BossKills, "boss kills capped per run")
	expectEq(p.DiceQuests.C01.Kills, Config.Gate.Caps.Kills, "per-die kills capped per run")
	local q = fresh()
	for run = 1, 15 do
		settle(q, run, 6, 10, N + run, { "C01" }, active())
	end
	expectEq(q.Daily.C.Runs, Config.Gate.MaxRunsPerDay, "only 12 runs count a day")
	expectEq(q.Daily.C.Kills, 120, "kills of the extra runs do not count")
	expectEq(q.RunsPlayed, 15, "they are still played")
	settle(q, 16, 6, 10, N + DAY, { "C01" }, active())
	expectEq(q.Daily.C.Runs, 1, "the next day counts again")
end)

test("dice counters credit only owned dice of the deck; the best pip is kept", function()
	local p = fresh()
	local rs = active({
		Peak = { C01 = 5, C02 = 3, R01 = 6, Z99 = 4 },
		KillsBy = { C01 = 40, C02 = 7, R01 = 99, Z99 = 5 },
		BossBy = { C01 = 1 },
	})
	settle(p, 1, 6, 100, N, { "C01", "C02", "R01" }, rs) -- R01 is not owned
	expectEq(p.DiceQuests.C01.Kills, 40, "kills")
	expectEq(p.DiceQuests.C01.Boss, 1, "boss last hit")
	expectEq(p.DiceQuests.C01.Pip, 5, "pip")
	expectEq(p.DiceQuests.C02.Pip, 3, "pip 3")
	expect(p.DiceQuests.R01 == nil and p.DiceQuests.Z99 == nil, "unowned and unknown dice earn nothing")
	expectEq(p.Stats.PeakPip, 5, "best pip stat")
	settle(p, 2, 6, 100, N, { "C01" }, active({ Peak = { C01 = 4 }, KillsBy = { C01 = 10 } }))
	expectEq(p.DiceQuests.C01.Pip, 5, "a lower pip never lowers the best")
	expectEq(p.DiceQuests.C01.Kills, 50, "kills add up")
	local off = fresh()
	settle(off, 1, 6, 100, N, { "C02" }, active({ KillsBy = { C01 = 40 } })) -- C01 owned but not in the deck
	expect(off.DiceQuests.C01 == nil, "a die outside the deck earns nothing")
end)

test("Bump counts single events, rolls an elapsed period and ignores bad input", function()
	local p = fresh()
	Quests.Bump(p, "Rolls", 3, N)
	expectEq(p.Daily.C.Rolls, 3, "daily")
	expectEq(p.Weekly.C.Rolls, 3, "weekly")
	Quests.Bump(p, "Rolls", 2, N + 10)
	expectEq(p.Daily.C.Rolls, 5, "adds")
	Quests.Bump(p, "Evolves", 1, N)
	expectEq(p.Stats.Evolves, 1, "evolves also keep a stat")
	local before = ProfileSchema.DeepCopy(p)
	for _, bad in
		{
			{ "Nope", 1, N },
			{ "Rolls", 0, N },
			{ "Rolls", 1.5, N },
			{ "Rolls", 1, -1 },
			{ "Rolls", 1, 0 / 0 },
			{ 5, 1, N },
		}
	do
		Quests.Bump(p, bad[1], bad[2], bad[3])
	end
	expectEq(p.Daily.C.Rolls, before.Daily.C.Rolls, "bad input changes nothing")
	Quests.Bump(p, "Rolls", 1, N + DAY)
	expect(p.Daily.Day == 20001 and p.Daily.C.Rolls == 1, "a new day starts from zero")
	expectEq(p.Weekly.C.Rolls, 6, "the same week keeps counting")
end)

test("dice quests: 247 quests for the 77 dice, original names, 56,300 gems in all", function()
	local quests, gems, claims = 0, 0, {}
	expectEq(#DiceQuestDefs.Ids, 77, "77 dice")
	for _, die in DiceQuestDefs.Ids do
		local count = DiceQuestDefs.Count(die)
		local letter = string.sub(die, 1, 1)
		expectEq(count, if letter == "M" or letter == "S" then 4 else 3, die .. " ladder length")
		expectEq(DiceQuestDefs.Parse(DiceQuestDefs.QuestId(die, count)), die, "parse " .. die)
		expect(DiceQuestDefs.Parse(DiceQuestDefs.QuestId(die, count + 1)) == nil, die .. " has no slot " .. count + 1)
		for slot = 1, count do
			quests += 1
			local name, desc = DiceQuestDefs.Name(die, slot), DiceQuestDefs.Desc(die, slot)
			expect(type(name) == "string" and name ~= "" and type(desc) == "string" and desc ~= "", die .. " text")
			expect(not string.find(string.lower(name .. desc), "tablet"), die .. " says shard, never tablet")
			expect(DiceQuestDefs.Goal(die, slot) >= 1, die .. " goal")
			local reward = DiceQuestDefs.Reward(die, slot)
			expect(Rewards.Valid(reward), die .. " reward is a valid bundle")
			expectEq(reward.Gold, math.floor(reward.Gems * 1.5 + 0.5), die .. " gold is 1.5 x gems")
			gems += reward.Gems
			claims[DiceQuestDefs.QuestId(die, slot)] = true
		end
	end
	expectEq(quests, 247, "247 quests")
	expectEq(gems, 56300, "56,300 gems across the roster")
	expectEq(DiceQuestDefs.Name("M04", 1), "Void Walker", "per-die names follow the design table")
	expect(string.find(DiceQuestDefs.Desc("M04", 3), "Awaken Gajou", 1, true) ~= nil, "showcase wording")
	expectEq(DiceQuestDefs.Parse("DQ_C01_0"), nil, "slot 0")
	expectEq(DiceQuestDefs.Parse("DQ_C01_01"), nil, "written plainly")
	expectEq(DiceQuestDefs.Parse("DQ_Z99_1"), nil, "unknown die")
	expectEq(DiceQuestDefs.Parse("C01"), nil, "a die id is not a quest id")
	expectEq(DiceQuestDefs.Parse(5), nil, "non-string")
end)

test("dice quest progress: kills or boss hits, pip, level or evolve", function()
	local P = DiceQuestDefs.Progress
	expectEq(P("C01", 1, { Kills = 100 }), 100, "kills")
	expectEq(P("C01", 1, { Kills = 9999 }), 125, "capped at the goal")
	expectEq(P("M04", 1, { Kills = 9999, Boss = 2 }), 2, "Mythic reads boss last hits")
	expectEq(P("C01", 2, { Pip = 3 }), 3, "pip")
	expectEq(P("C01", 3, { Level = 4 }), 4, "level")
	expectEq(P("C01", 3, {}), 1, "a die with no state is level 1")
	expectEq(P("L01", 3, { Evo = 1 }), 1, "legendary evolve")
	expectEq(P("M04", 3, { Evo = 2 }), 1, "Evolve I done at stage 2")
	expectEq(P("M04", 4, { Evo = 1 }), 1, "Evolve II not yet")
	expectEq(P("M04", 4, { Evo = 2 }), 2, "Evolve II")
end)

local function owned(p, die)
	p.Dice[die] = p.Dice[die] or { Level = 1, Copies = 0 }
end

test("claiming a dice quest: owned, complete, once; pays gems, gold, crystals and copies", function()
	local p = fresh()
	local id = DiceQuestDefs.QuestId("L01", 2) -- Peak Form, 2 crystals + 1 copy
	local ok, code = Quests.Claim(p, id, N)
	expect(not ok and code == "NotOwned", "an unowned die's quest is refused")
	owned(p, "L01")
	ok, code = Quests.Claim(p, id, N)
	expect(not ok and code == "NotComplete", "not complete")
	p.DiceQuests.L01 = { Kills = 0, Boss = 0, Pip = 6, Claimed = {} }
	local reward = DiceQuestDefs.Reward("L01", 2)
	local gems, gold, crystals, copies = p.Gems, p.Gold, p.TraitCrystals, p.Dice.L01.Copies
	expect(Quests.Claim(p, id, N), "claimed")
	expectEq(p.Gems, gems + reward.Gems, "gems")
	expectEq(p.Gold, gold + reward.Gold, "gold")
	expectEq(p.TraitCrystals, crystals + reward.TraitCrystals, "crystals")
	expectEq(p.Dice.L01.Copies, copies + 1, "copy")
	expectEq(p.Stats.DiceQuestClaims, 1, "claim counted")
	local before = ProfileSchema.DeepCopy(p)
	ok, code = Quests.Claim(p, id, N + 1)
	expect(not ok and code == "AlreadyClaimed", "once")
	expectEq(p.Gems, before.Gems, "no double pay")
	ok, code = Quests.Claim(p, "DQ_L01_9", N)
	expect(not ok and code == "UnknownQuest", "no such slot")
	-- Level and Evolve are derived from the die itself
	owned(p, "C01")
	p.Dice.C01.Level = 6
	expect(Quests.Claim(p, "DQ_C01_3", N), "level 6 claims Brimming Core")
	p.Dice.L01.Evo = 1
	expect(Quests.Claim(p, "DQ_L01_3", N), "an evolved die claims its Evolve quest")
end)

test("dice quest claims survive a refused bundle: Overflow changes nothing", function()
	local p = fresh()
	owned(p, "C01")
	p.DiceQuests.C01 = { Kills = 125, Boss = 0, Pip = 0, Claimed = {} }
	p.Gold = 1e9
	local before = snap(p)
	local ok, code = Quests.Claim(p, "DQ_C01_1", N)
	expect(not ok and code == "Overflow", "Overflow")
	expectEq(snap(p), before, "unchanged, flag not set")
end)

test("View ships a compact DiceQuests row for owned dice only", function()
	local p = fresh()
	owned(p, "S03")
	p.Dice.S03.Evo = 2
	p.DiceQuests.S03 = { Kills = 0, Boss = 1, Pip = 7, Claimed = { ["1"] = true, ["3"] = true } }
	local view = Quests.View(p, N)
	local row
	for _, r in view.DiceQuests do
		if r.Id == "S03" then
			row = r
		end
		expect(p.Dice[r.Id] ~= nil, "only owned dice: " .. r.Id)
	end
	expect(row ~= nil and row.Boss == 1 and row.Pip == 7 and row.Evo == 2 and row.Level == 1, "counters and state")
	expectEq(row.Claimed, 1 + 4, "claimed slots as a bitmask (slots 1 and 3)")
	for key in row do
		expect(type(key) == "string", "string-keyed record")
	end
end)

test(
	"Endless quests: progress never resets, and one claim starts the next round unfinished however much was saved up",
	function()
		local p = fresh()
		local q = Config.EndlessOf.Rolls
		Quests.Bump(p, "Rolls", q.Goal - 1, N)
		local before = snap(p)
		local ok, code = Quests.Claim(p, q.Id, N)
		expect(not ok and code == "NotComplete", "one short")
		expectEq(snap(p), before, "a refusal changes nothing")
		Quests.Bump(p, "Rolls", q.Goal + 4, N + 30 * DAY) -- a month later: the daily and weekly counts start again, this one does not
		expectEq(p.Endless.C.Rolls, 2 * q.Goal + 3, "kept across periods")
		local row = find(Quests.View(p, N + 30 * DAY), q.Id)
		expect(row.Section == "Endless" and row.Progress == q.Goal and not row.Claimed, "row capped at the goal")
		local gems, crystals = p.Gems, p.TraitCrystals
		p.Endless.C.Rolls = 40 * q.Goal
		expect(Quests.Claim(p, q.Id, N), "forty goals saved up: one claim")
		ok, code = Quests.Claim(p, q.Id, N)
		expect(not ok and code == "NotComplete", "no second claim in a row")
		expectEq(p.Gems, gems + q.Reward.Gems, "gems paid once")
		expectEq(p.TraitCrystals, crystals + q.Reward.TraitCrystals, "crystals paid once")
		expectEq(p.Endless.C.Rolls, q.Goal - 1, "the next round starts one short at most")
		p.Endless.C.Rolls = q.Goal + 3
		expect(Quests.Claim(p, q.Id, N), "the next round pays")
		expectEq(p.Endless.C.Rolls, 3, "a small rest counts for the next round")
		expectEq(find(Quests.View(p, N), "G9").Progress, 1, "an Endless claim is a claimed quest for the Guidebook")
		p.Gems = 1e9
		p.Endless.C.Rolls = q.Goal
		ok, code = Quests.Claim(p, q.Id, N)
		expect(not ok and code == "Overflow" and p.Endless.C.Rolls == q.Goal, "a refused reward spends nothing")
		local saved = ProfileSchema.Migrate(ProfileSchema.DeepCopy(p))
		expect(saved.Endless.C.Rolls == q.Goal and saved.Endless.Claims == 2, "saved")
		p.Endless = { C = { Rolls = -4, Junk = 9 }, Claims = "x" }
		saved = ProfileSchema.Migrate(p)
		expect(next(saved.Endless.C) == nil and saved.Endless.Claims == 0, "bad data cleaned")
		p.Endless = nil
		expect(next(ProfileSchema.Migrate(p).Endless.C) == nil, "an old save loads empty")
	end
)

test("a chest opens with four of the six quests; the bonus roll stays", function()
	local day = 20000
	local p = fresh()
	local set = Quests.DailySet(day)
	p.Daily = { Day = day, C = {}, Claimed = {} }
	for _, q in set do
		p.Daily.C[q.Counter] = math.max(p.Daily.C[q.Counter] or 0, q.Goal)
	end
	local ok, code = Quests.Claim(p, "DCH", N)
	expect(not ok and code == "NotComplete", "chest closed while none is claimed")
	for i, q in set do
		expect(Quests.Claim(p, q.Id, N), "claimed " .. q.Id)
		if i == 4 then
			break
		end
		expect(not (Quests.Claim(p, "DCH", N)), "chest still closed after " .. i)
	end
	local gems = p.Gems
	expect(Quests.Claim(p, "DCH", N), "chest opens with four")
	expectEq(p.Gems, gems + Config.ById.DCH.Reward.Gems, "chest gems")
	expect(Quests.Claim(p, set[5].Id, N), "the other quests still pay")
	local _, again = Quests.Claim(p, "DCH", N)
	expectEq(again, "AlreadyClaimed", "once")
	expect(find(Quests.View(p, N), "DCH").Claimed, "view agrees")
	-- a quest outside today's set is not claimable
	local other
	for _, q in Config.Pools.Daily.A do
		if q ~= set[1] then
			other = q
		end
	end
	p.Daily.C[other.Counter] = other.Goal
	local _, notActive = Quests.Claim(p, other.Id, N)
	expectEq(notActive, "NotActive", "not in today's set")
	local _, retired = Quests.Claim(p, "D1", N)
	expectEq(retired, "UnknownQuest", "retired ids never pay")
end)

test("Guidebook II: its steps pay after chapter I, in order, with their own completion reward", function()
	local p = fresh()
	p.Stats.Summons, p.Stats.Merges, p.Stats.PeakPip, p.Stats.DiceQuestClaims = 20, 10, 5, 1
	p.Stats.Rerolls, p.Redeemed.release = 1, true
	p.StagesCleared.W1S1 = true
	p.Dice.C01.Level = 3
	local _, locked = Quests.Claim(p, "G12", N)
	expectEq(locked, "Locked", "chapter I first")
	for _, q in Config.List do
		if q.Guide and (q.Chapter or 1) == 1 then
			p.Claimed[q.Id] = true
		end
	end
	for _, id in { "G12", "G13", "G14", "G15", "G16", "G17", "G8", "G10" } do
		expect(Quests.Claim(p, id, N), id .. " claimed in order")
	end
	local view = Quests.View(p, N)
	expectEq(find(view, "GF2").Progress, 8, "eight chapter II steps")
	expectEq(find(view, "GF").Progress, 8, "chapter I counts only its own eight")
	local dice = 0
	for _ in p.Dice do
		dice += 1
	end
	expect(Quests.Claim(p, "GF2", N), "completion reward")
	expectEq(p.Claimed.GF2, true, "flag")
	local count = 0
	for _ in p.Dice do
		count += 1
	end
	expectEq(count, dice + 1, "a random Epic die joins")
end)

test("Title hook: a quest title is inert without Titles.Granted and never breaks a claim", function()
	local p = fresh()
	p.Titles = nil -- an old profile shape
	p.Stats.Rolls = 1
	p.Claimed.G3, p.Claimed.G18, p.Claimed.G2 = true, true, true
	expect(Quests.Claim(p, "S1", N), "claims without a Titles table")
	local q = fresh()
	q.Titles.Granted = nil
	q.Stats.Rolls = 1
	q.Claimed.G3, q.Claimed.G18, q.Claimed.G2 = true, true, true
	expect(Quests.Claim(q, "S1", N), "claims without Titles.Granted")
end)

-- Migration ------------------------------------------------------------------------------------------------------------
local function v22(fields)
	local base = ProfileSchema.DeepCopy(fresh())
	base.Version = 22
	base.Daily = { Day = 20000, Kills = 700, Runs = 4, Wave30 = 2, Wave50 = 1, Claimed = { D1 = true } }
	base.Weekly = { Week = 2857, Kills = 9000, Runs = 30, Wave50 = 5, Wave80 = 0, Wave100 = 0, Claimed = { W1 = true } }
	for k, v in fields or {} do
		base[k] = v
	end
	return base
end

test("v22 -> v23 pays an unclaimed completed Story quest once, then never again", function()
	local stored = v22({ BestWave = 32, RunsPlayed = 30, Gold = 10, Gems = 20, Claimed = { S4 = true } })
	local p = ProfileSchema.Migrate(stored)
	expectEq(p.Version, ProfileSchema.VERSION, "current version")
	-- S2 (300g/100G), S5 (1200/500) and S7 (1000/1000) were open and done; S4 was claimed; S6 (wave 50) is not done
	expectEq(p.Gold, 10 + 300 + 1200 + 1000, "gold paid once")
	expectEq(p.Gems, 20 + 100 + 500 + 1000, "gems paid once")
	for _, id in { "S2", "S4", "S5", "S7" } do
		expectEq(p.Claimed[id], true, id .. " flagged")
	end
	expectEq(p.Claimed.S6, nil, "an unfinished one stays open (and retired: never claimable)")
	local again = ProfileSchema.Migrate(ProfileSchema.DeepCopy(p))
	expectEq(again.Gold, p.Gold, "a second load pays nothing")
	expectEq(again.Gems, p.Gems, "no gems either")
	expectEq(stored.Gold, 10, "the stored profile was not touched")
	local ok, code = Quests.Claim(p, "S6", N)
	expect(not ok and code == "UnknownQuest", "a retired Story quest cannot be claimed later")
end)

test("v22 -> v23 folds Daily and Weekly counters and drops the retired claim flags", function()
	local p = ProfileSchema.Migrate(v22())
	expectEq(p.Daily.Day, 20000, "day kept")
	expectEq(p.Daily.C.Kills, 700, "kills folded")
	expectEq(p.Daily.C.Runs, 4, "runs folded")
	expectEq(next(p.Daily.Claimed), nil, "retired claim flags cleared")
	expectEq(p.Weekly.Week, 2857, "week kept")
	expect(p.Weekly.C.Kills == 9000 and p.Weekly.C.Runs == 30, "weekly folded")
	expectEq(next(p.Weekly.Claimed), nil, "retired weekly flags cleared")
	expectEq(snap(p.DiceQuests), snap({}), "dice quests start empty")
	expect(p.Stats.Summons == 0 and p.Stats.DiceQuestClaims == 0, "new stats start at zero")
	expect(type(p.Titles.Granted) == "table", "Titles.Granted exists")
	local b = ProfileSchema.Migrate(v22({ Daily = "junk", Weekly = 7, Claimed = "x", Gold = "x" }))
	expect(
		b.Daily.Day == 0 and next(b.Daily.C) == nil and next(b.Claimed) == nil,
		"malformed old fields cannot break the step"
	)
end)

test("v23 cleaners keep only known counters, dice and claim flags", function()
	local p = fresh()
	local pick = Quests.DailySet(20000)[1]
	p.Daily = {
		Day = 5,
		C = { Kills = 3, Bogus = 9, Rolls = -1, Runs = 1.5 },
		Claimed = { [pick.Id] = true, D1 = true, WG1 = true, Nope = true },
	}
	p.DiceQuests = {
		C01 = { Kills = 5, Boss = -1, Pip = 9, Claimed = { ["1"] = true, ["4"] = true, [2] = true } },
		Z99 = { Kills = 1, Boss = 0, Pip = 0, Claimed = {} },
		C02 = { Kills = 0, Boss = 0, Pip = 0, Claimed = {} },
		C03 = "x",
	}
	p.Stats.PeakPip = 99
	local clean = ProfileSchema.Migrate(ProfileSchema.DeepCopy(p))
	expectEq(snap(clean.Daily.C), snap({ Kills = 3 }), "whitelisted whole counters only")
	expectEq(snap(clean.Daily.Claimed), snap({ [pick.Id] = true }), "only daily-pool ids in Daily.Claimed")
	expectEq(
		snap(clean.DiceQuests),
		snap({ C01 = { Kills = 5, Boss = 0, Pip = 0, Claimed = { ["1"] = true, ["2"] = true } } }),
		"dice quests"
	)
	expectEq(clean.Stats.PeakPip, 0, "peak pip above 7 resets")
end)

-- Match tallies ----------------------------------------------------------------------------------------------------------
local function addEnemy(state, kind, hp, dist)
	local enemy = {
		id = state.nextEnemyId,
		kind = kind,
		hp = hp,
		maxHp = hp,
		speed = Enemies.Kinds[kind].speed,
		spawnAt = state.lastNow - dist / Enemies.Kinds[kind].speed,
		dist = dist,
	}
	state.nextEnemyId += 1
	table.insert(state.enemies, enemy)
	return enemy
end

local function runFor(state, seconds)
	local t = state.lastNow
	for _ = 1, math.floor(seconds / 0.1 + 0.5) do
		t += 0.1
		Match.Step(state, t)
	end
end

test("a match tallies merges (best pip per type, pip 5 and 7 reached) and credits the last hit to its die", function()
	local state = Match.New(1, Random.new(4), 0, { "C03", "C03", "C03", "C03", "C03" })
	state.infiniteHpMul = 1
	state.mp = 1e6
	Match.TrySummon(state)
	Match.TrySummon(state)
	local cells = {}
	for i, die in state.board do
		if die then
			table.insert(cells, i)
		end
	end
	expect(Match.TryMerge(state, cells[1], cells[2]), "merge")
	expectEq(state.peak.C03, 2, "first merge reaches pip 2")
	expectEq(state.merges, 1, "one merge")
	expectEq(state.summons, 2, "two summons")
	-- a hand-built pip 4 + pip 4 merge reaches pip 5, then 6 + 6 reaches 7
	local fresh = Match.New(1, Random.new(4), 0, { "C03", "C03", "C03", "C03", "C03" })
	Board.Summon(fresh.board, 1, "C03", 1)
	Board.Summon(fresh.board, 2, "C03", 2)
	fresh.board[1].pip, fresh.board[2].pip = 4, 4
	expect(Match.TryMerge(fresh, 1, 2), "merge to 5")
	expect(fresh.pip5 == 1 and fresh.pip7 == 0 and fresh.peak.C03 == 5, "pip 5 reached once")
	Board.Summon(fresh.board, 3, "C03", 3)
	Board.Summon(fresh.board, 4, "C03", 4)
	fresh.board[3].pip, fresh.board[4].pip = 6, 6
	expect(Match.TryMerge(fresh, 3, 4), "merge to 7")
	expect(fresh.pip7 == 1 and fresh.peak.C03 == 7, "pip 7 reached once")

	local hit = Match.New(1, Random.new(11), 0, Dice.Deck)
	hit.infiniteHpMul = 1
	hit.wave, hit.waveState = 1, "Active"
	hit.queue, hit.qi, hit.nextSpawnAt = { { kind = "Grunt", hp = 20 } }, 1, math.huge
	Board.Summon(hit.board, 7, "C01", 1)
	hit.nextDieId += 1
	local grunt = addEnemy(hit, "Grunt", 1, 50)
	local boss = addEnemy(hit, "Boss", 1, 50)
	runFor(hit, 3)
	expect(grunt.hp <= 0 and boss.hp <= 0, "both died")
	local killed = (hit.killsBy.C01 or 0)
	expect(killed >= 1, "the die that landed the last hit is credited: " .. tostring(killed))
	expectEq(hit.bossKills, 1, "one boss kill")
	expect((hit.bossBy.C01 or 0) <= 1, "a boss last hit belongs to the die")
end)

test("CLAIM ALL pays every ready quest once, skips the rest and never touches the Guidebook", function()
	local p, twin = fresh(), fresh()
	local ids, ready = {}, 0
	for _, q in Quests.View(p, N).Quests do
		table.insert(ids, q.Id)
	end
	for _, who in { p, twin } do
		who.Daily.Day = 20000
		for i, id in ids do
			local q = Config.ById[id]
			if q.Period == "Daily" and q.Counter and i % 2 == 0 then
				who.Daily.C[q.Counter] = q.Goal
			end
		end
		who.RunsPlayed = 1 -- the Guidebook's first step is ready too
	end
	for _, id in ids do -- the same quests one by one
		local q = Config.ById[id]
		if not q.Guide and not q.GuideFinal and Quests.Claim(twin, id, N) then
			ready += 1
		end
	end
	expect(ready >= 2, "the test needs several ready quests")
	local paid = Quests.ClaimAll(p, ids, N)
	expectEq(paid, ready, "all ready quests")
	expectEq(p.Gold, twin.Gold, "same Gold as one by one")
	expectEq(p.Gems, twin.Gems, "same Gems as one by one")
	expectEq(p.Claimed.G3, nil, "the Guidebook step waits")
	expectEq((Quests.ClaimAll(p, ids, N)), 0, "nothing twice")
end)
