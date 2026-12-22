-- Weekly Co-op raid: the UTC day / Monday-week keys, attempts, pay-once rules, the remote shape, the shared profile.Challenges
-- sanitiser, and a real Co-op Match that applies the raid's fields (HP, lives, every boss the same variant).

local Server = game:GetService("ServerScriptService").Server
local Raids = require(Server.Rules.Raids)
local Config = require(Server.Config.Raids)
local Challenges = require(Server.Rules.Challenges)
local Rewards = require(Server.Rules.Rewards)
local Match = require(Server.Rules.Match)
local Dice = require(Server.Config.Dice)
local Stages = require(Server.Config.Stages)
local Inventory = require(Server.Config.Inventory)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)
local Balance = require(Server.Config.Balance)

local DAY = 86400
-- Day 0 was a Thursday, so day 20002 (20002 % 7 = 3) is a Sunday: the Monday-start week turns over at day 20003.
local SUNDAY = 20002 * DAY
local T = SUNDAY + 5 * 3600 + 123

local function fresh()
	local p = ProfileSchema.Default()
	p.StagesCleared.W1S1 = true
	p.StagesCleared.W1S2 = true
	return p
end

test("config: the raid is valid and flat", function()
	expect(Raids.ValidConfig(), "ValidConfig")
	local raid = Config.List[1]
	expectEq(Config.AttemptsPerDay, 2, "two attempts a day")
	expect(raid.Modifier.BossVariant == "CourtJester", "the Crimson Knight")
	for _, reward in { raid.First, raid.Repeat } do
		local b = Raids.Bundle(reward)
		expect(Rewards.Valid(b), "valid bundle")
		for id in b.Items or {} do
			expect(Inventory.Items[id] ~= nil and Inventory.Items[id].Kind == "Material", "an evolution material")
		end
	end
	expect(
		Raids.Bundle(raid.First).Items.OreCrimson ~= nil and Raids.Bundle(raid.Repeat).Items.OreCrimson == nil,
		"the ore is the weekly bonus only"
	)
end)

test("keys: the week is Monday to Sunday UTC, the day is UTC", function()
	expectEq(Raids.Week(SUNDAY), Raids.Week(SUNDAY - 6 * DAY), "Monday..Sunday is one week")
	expectEq(Raids.Week(SUNDAY + DAY), Raids.Week(SUNDAY) + 1, "the next Monday is a new week")
	expectEq(Raids.Find(1, SUNDAY + DAY - 1).WeekEndsAt, SUNDAY + DAY, "the week ends at Sunday midnight")
	local e = Raids.Find(1, T)
	expectEq(e.Stage, 3, "stage")
	expectEq(e.Boss, "CourtJester", "boss")
	expectEq(Raids.Find(2, T), nil, "bad index")
	expectEq(Raids.Find(1, -1), nil, "bad time")
	expectEq(Raids.KeyEnd(`A{T // DAY}_1`), SUNDAY + DAY, "attempt key ends with its day")
	expectEq(Raids.KeyEnd(`R{Raids.Week(T)}`), SUNDAY + DAY, "week key ends with its week")
	for _, bad in { "A20000_0", "A20000_3", "A_1", "R", "Rx", "R99999999999", "A99999999999_1", "H5", "" } do
		expectEq(Raids.KeyEnd(bad), nil, "bad key " .. bad)
	end
end)

test("attempts: two a UTC day, spent one at a time, refreshed by the next day", function()
	local p = fresh()
	expectEq(Raids.AttemptsLeft(p, T), 2, "two to start")
	expect(Raids.Spend(p, T), "first")
	expectEq(Raids.AttemptsLeft(p, T), 1, "one left")
	expect(Raids.Spend(p, T + 100), "second")
	expect(not Raids.Spend(p, T + 200), "third refused")
	expectEq(Raids.AttemptsLeft(p, T + 200), 0, "none left")
	expectEq(Raids.AttemptsLeft(p, T + DAY), 2, "tomorrow is fresh")
	expect(Raids.Spend(p, T + DAY), "tomorrow works")
	local bad = fresh()
	bad.Challenges = nil
	expect(not Raids.Spend(bad, T), "a corrupt profile is refused, not thrown")
	expect(not Raids.Spend(p, 0 / 0), "bad time")
	expect(
		Raids.Locked(ProfileSchema.Default(), 1) and not Raids.Locked(fresh(), 1),
		"stage 3 needs stages 1-2 cleared"
	)
end)

test("claim: the week's first clear pays big, later clears the small pay, a new week pays big again", function()
	local p = fresh()
	local week = Raids.Week(T)
	local gems0 = p.Gems
	local ok, paid, first = Raids.Claim(p, 1, week, T)
	expect(ok and first == true and Rewards.Valid(paid), "first clear")
	expectEq(p.Items.OreCrimson, Config.List[1].First.Items.OreCrimson, "the ore once")
	expectEq(p.Gems - gems0, Config.List[1].First.Gems, "big gems")
	expect(p.Challenges[`R{week}`] == true, "week flagged")
	local gems = p.Gems
	local ok2, paid2, first2 = Raids.Claim(p, 1, week, T + 60)
	expect(ok2 and first2 == false, "later clear pays")
	expectEq(p.Gems - gems, Config.List[1].Repeat.Gems, "small gems")
	expectEq(p.Items.OreCrimson, Config.List[1].First.Items.OreCrimson, "no second ore")
	expect(paid2.Items.CoreSolar == 1, "one core")
	local ok3, _, first3 = Raids.Claim(p, 1, week + 1, T + 7 * DAY)
	expect(ok3 and first3 == true, "next week is a first clear again")
	expectEq(select(2, Raids.Claim(p, 1, week, T + 8 * DAY)), "Expired", "an old week cannot be claimed")
	expect(
		Raids.Claim(p, 1, week + 1, SUNDAY + 7 * DAY + 600),
		"a run that began in the week may end a little after it"
	)
	expectEq(select(2, Raids.Claim(p, 2, week, T)), "BadKey", "bad index")
	expectEq(select(2, Raids.Claim(p, 1, -1, T)), "BadKey", "bad week")
	expectEq(select(2, Raids.Claim(p, 1, 1.5, T)), "BadKey", "fractional week")
	local bad = fresh()
	bad.Challenges = nil
	expectEq(select(2, Raids.Claim(bad, 1, week, T)), "BadKey", "a corrupt profile is refused")
	expectEq(select(2, Challenges.Claim(p, `R{week}`, T)), "BadKey", "the challenge claimer never pays a raid key")
	expectEq(select(2, Challenges.Claim(p, `A{T // DAY}_1`, T)), "BadKey", "nor an attempt key")
end)

test("view: Meta.Raid carries only config-derived display data", function()
	local p = fresh()
	local v = Raids.View(p, T, 1)
	expect(not v.Locked and v.Attempts == 2 and v.MaxAttempts == 2 and not v.FirstDone, "fresh")
	expect(v.Rewards[1] ~= nil and v.Portrait == "CrimsonKnight" and v.BossName == "Crimson Knight", "rewards and boss")
	Raids.Spend(p, T)
	Raids.Claim(p, 1, Raids.Week(T), T)
	local v2 = Raids.View(p, T, 1)
	expect(v2.Attempts == 1 and v2.FirstDone, "one spent, first clear taken")
	expect(#v2.Rewards < #v.Rewards or v2.Rewards[1].Amount ~= v.Rewards[1].Amount, "shows the repeat pay next")
	expect(Raids.View(ProfileSchema.Default(), T, 1).Locked, "locked below stage 3")
	expectEq(Raids.View(p, T, 9), nil, "bad index")
end)

test("remote shape: StartRaid(index) only", function()
	local shape = RemoteGuard.Specs.StartRaid
	expectEq(shape.argc, 2, "seq, index")
	expect(shape.check(1), "valid")
	for _, bad in { 0, 2, 1.5, "1", true, 0 / 0, math.huge } do
		expect(not shape.check(bad), "rejects " .. tostring(bad))
	end
	expect(not shape.check(nil), "rejects nil")
	expect(Balance.Remotes.StartRaid.rate > 0 and Balance.Remotes.StartRaid.burst > 0, "has a bucket")
end)

test("profile: attempt and week keys share profile.Challenges, bad and old ones are pruned, no version bump", function()
	local now = os.time()
	local good, goodWeek = `A{now // DAY}_1`, `R{Raids.Week(now)}`
	local old = `A{now // DAY - 10}_1`
	local p = ProfileSchema.Default()
	local version = ProfileSchema.Migrate(ProfileSchema.Default()).Version
	p.Challenges = {
		[good] = true,
		[goodWeek] = true,
		[old] = true,
		[`R{Raids.Week(now) - 5}`] = true,
		["A5_9"] = true,
		["R"] = true,
		[`A{now // DAY}_2`] = "yes",
	}
	local loaded = ProfileSchema.Migrate(p)
	local c = loaded.Challenges
	expect(c[good] == true and c[goodWeek] == true, "current keys survive")
	expect(c[old] == nil and c[`R{Raids.Week(now) - 5}`] == nil, "old keys are pruned")
	expect(
		c["A5_9"] == nil and c["R"] == nil and c[`A{now // DAY}_2`] == nil,
		"malformed keys and non-booleans are dropped"
	)
	expectEq(loaded.Version, version, "no version bump")
	local many = {}
	for d = 0, 300 do
		many[`A{now // DAY + d}_1`] = true
	end
	local n = 0
	for _ in Challenges.Clean(many, now) do
		n += 1
	end
	expect(n <= 240, "the key count stays bounded")
end)

-- Two-seat Co-op states on the raid stage.
local function raidState()
	local state = Match.New(7, Random.new(3), 0, Dice.Deck, Dice.Deck)
	state.stage = Config.List[1].Stage
	return state
end

local function plainState()
	local state = Match.New(7, Random.new(3), 0, Dice.Deck, Dice.Deck)
	state.stage = Config.List[1].Stage
	return state
end

local function bossQueue(state, wave)
	state.wave = wave - 1
	local t = 0
	for _ = 1, 600 do
		t += 0.1
		Match.Step(state, t)
		if state.wave == wave then
			break
		end
	end
	return state.queue
end

test("match: the raid's fields apply in a real Co-op match", function()
	local mod = Config.List[1].Modifier
	local state = raidState()
	expectEq(state.mode, "Coop", "two seats")
	expect(Match.SetModifier(state, mod), "a raid field table is accepted")
	expectEq(state.lives, math.min(Balance.StartLives, mod.Lives), "lives capped")
	expectEq(state.nextBossVariant, mod.BossVariant, "the first boss is the raid boss")
	expect(not Match.SetModifier(plainState(), 5) and not Match.SetModifier(plainState(), true), "junk is refused")
	for _, entry in Match.BossPlan(state, 4) do
		expectEq(entry.Variant, mod.BossVariant, "every planned boss is the raid boss")
	end
	local b0 = bossQueue(plainState(), 5)[1]
	local raidQueue = raidState()
	Match.SetModifier(raidQueue, mod)
	local b1 = bossQueue(raidQueue, 5)[1]
	expect(b0.kind == "Boss" and b1.kind == "Boss", "wave 5 is a boss wave")
	expectNear(b1.hp / b0.hp, mod.HpMul * mod.BossHpMul, 0.01, "boss HP x HpMul x BossHpMul")
	local w1 = raidState()
	Match.SetModifier(w1, mod)
	local p1 = plainState()
	expectNear(bossQueue(w1, 1)[1].hp / bossQueue(p1, 1)[1].hp, mod.HpMul, 0.02, "ordinary enemies get HpMul only")
end)

test("match: the boss variant stays the raid boss after every boss spawns", function()
	local mod = Config.List[1].Modifier
	local state = raidState()
	Match.SetModifier(state, mod)
	state.lives = 1e6 -- an undefended board must survive to the third boss
	local t = 0
	for _ = 1, 20000 do
		t += 0.1
		Match.Step(state, t)
		if state.bossCount >= 3 or state.phase ~= "Playing" then
			break
		end
	end
	for wave, variant in state.bossByWave do
		expectEq(variant, mod.BossVariant, "wave " .. wave .. " boss")
	end
	expect(state.bossCount >= 1, "at least one boss spawned")
	expectEq(state.nextBossVariant, mod.BossVariant, "the next one too")
end)
