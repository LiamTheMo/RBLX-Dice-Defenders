-- Weekly Co-op raid: the Monday-week key, pay-once rules, the remote shape, the shared profile.Challenges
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
	expect(raid.Modifier.BossVariant == "HexEmperor", "the Hex Emperor")
	for _, reward in { raid.First, raid.Repeat } do
		local b = Raids.Bundle(reward)
		expect(Rewards.Valid(b), "valid bundle")
		for id in b.Items or {} do
			expect(
				id == "EmperorHeart" or Inventory.Items[id].Kind ~= "Material",
				"no evolution material but the Heart: Challenges and Ranger drop those"
			)
		end
	end
end)

test("keys: the week is Monday to Sunday UTC", function()
	expectEq(Raids.Week(SUNDAY), Raids.Week(SUNDAY - 6 * DAY), "Monday..Sunday is one week")
	expectEq(Raids.Week(SUNDAY + DAY), Raids.Week(SUNDAY) + 1, "the next Monday is a new week")
	expectEq(Raids.Find(1, SUNDAY + DAY - 1).WeekEndsAt, SUNDAY + DAY, "the week ends at Sunday midnight")
	local e = Raids.Find(1, T)
	expectEq(e.Stage, 3, "stage")
	expectEq(e.Boss, "HexEmperor", "boss")
	expectEq(Raids.Find(2, T), nil, "bad index")
	expectEq(Raids.Find(1, -1), nil, "bad time")
	expectEq(Raids.KeyEnd(`R{Raids.Week(T)}`), SUNDAY + DAY, "week key ends with its week")
	for _, bad in { "A20000_1", "R", "Rx", "R99999999999", "H5", "" } do
		expectEq(Raids.KeyEnd(bad), nil, "bad key " .. bad)
	end
end)

test("locked: stage 3 needs stages 1-2 cleared", function()
	expect(Raids.Locked(ProfileSchema.Default(), 1) and not Raids.Locked(fresh(), 1), "locked, then open")
end)

local NEVER = {
	NextNumber = function()
		return 1
	end,
} -- no die ever drops
local ALWAYS = {
	NextNumber = function()
		return 0
	end,
}

test(
	"raid dice: each drops by its own chance, only from the raid, and the Heart pays Ruinshrine's second evolution",
	function()
		local Balance = require(game:GetService("ServerScriptService").Server.Config.Balance)
		local EvoMats = require(game:GetService("ServerScriptService").Server.Config.EvoMats)
		local p = fresh()
		local ok, paid = Raids.Claim(p, 1, Raids.Week(T), T, ALWAYS)
		expect(ok, "claimed")
		for _, id in Balance.RaidDice do
			expectEq(paid.Dice[id], 1, id .. " dropped")
			expect(p.Dice[id] ~= nil, id .. " owned")
		end
		expectEq(p.Items.EmperorHeart, 3, "three Hearts on the first clear")
		local ok2, none = Raids.Claim(p, 1, Raids.Week(T), T, NEVER)
		expect(ok2 and none.Dice == nil, "a bad roll drops no die")
		expectEq(p.Items.EmperorHeart, 4, "one Heart on a repeat")
		local has = {}
		for stage = 1, 2 do
			for _, line in EvoMats.Cost("S02", "Secret", stage) :: any do
				has[stage .. line.Id] = line.Amount
			end
		end
		expect(has["1RelicS02"] and not has["1EmperorHeart"], "evolution 1 keeps the relic")
		expect(has["2EmperorHeart"] == 12 and not has["2RelicS02"], "evolution 2 needs the raid")
	end
)

test("claim: the week's first clear pays big, later clears the small pay, a new week pays big again", function()
	local p = fresh()
	local week = Raids.Week(T)
	local gems0 = p.Gems
	local ok, paid, first = Raids.Claim(p, 1, week, T, NEVER)
	expect(ok and first == true and Rewards.Valid(paid), "first clear")
	expectEq(p.Gems - gems0, Config.List[1].First.Gems, "big gems")
	expect(p.Challenges[`R{week}`] == true, "week flagged")
	local gems = p.Gems
	local ok2, paid2, first2 = Raids.Claim(p, 1, week, T + 60, NEVER)
	expect(ok2 and first2 == false, "later clear pays")
	expectEq(p.Gems - gems, Config.List[1].Repeat.Gems, "small gems")
	expectEq(paid2.TraitCrystals, Config.List[1].Repeat.TraitCrystals, "small crystals")
	local ok3, _, first3 = Raids.Claim(p, 1, week + 1, T + 7 * DAY, NEVER)
	expect(ok3 and first3 == true, "next week is a first clear again")
	expectEq(select(2, Raids.Claim(p, 1, week, T + 8 * DAY, NEVER)), "Expired", "an old week cannot be claimed")
	expect(
		Raids.Claim(p, 1, week + 1, SUNDAY + 7 * DAY + 600, NEVER),
		"a run that began in the week may end a little after it"
	)
	expectEq(select(2, Raids.Claim(p, 2, week, T, NEVER)), "BadKey", "bad index")
	expectEq(select(2, Raids.Claim(p, 1, -1, T, NEVER)), "BadKey", "bad week")
	expectEq(select(2, Raids.Claim(p, 1, 1.5, T, NEVER)), "BadKey", "fractional week")
	local bad = fresh()
	bad.Challenges = nil
	expectEq(select(2, Raids.Claim(bad, 1, week, T, NEVER)), "BadKey", "a corrupt profile is refused")
	expectEq(select(2, Challenges.Claim(p, `R{week}`, T)), "BadKey", "the challenge claimer never pays a raid key")
end)

test("view: Meta.Raid carries only config-derived display data", function()
	local p = fresh()
	local v = Raids.View(p, T, 1)
	expect(not v.Locked and not v.FirstDone and v.WeekEndsAt == SUNDAY + DAY, "fresh")
	expect(v.Rewards[1] ~= nil and v.Portrait == "HexEmperor" and v.BossName == "Hex Emperor", "rewards and boss")
	Raids.Claim(p, 1, Raids.Week(T), T, NEVER)
	local v2 = Raids.View(p, T, 1)
	expect(not v2.Locked and v2.FirstDone, "first clear taken, still open")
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

test(
	"profile: the week key lives in profile.Challenges, bad and old ones and the removed daily keys are pruned, no version bump",
	function()
		local now = os.time()
		local goodWeek = `R{Raids.Week(now)}`
		local daily = `A{now // DAY}_1` -- a daily try, from before the limit was removed
		local p = ProfileSchema.Default()
		local version = ProfileSchema.Migrate(ProfileSchema.Default()).Version
		p.Challenges = {
			[goodWeek] = true,
			[daily] = true,
			[`R{Raids.Week(now) - 5}`] = true,
			["R"] = true,
			[`R{Raids.Week(now) + 1}`] = "yes",
		}
		local loaded = ProfileSchema.Migrate(p)
		local c = loaded.Challenges
		expect(c[goodWeek] == true, "the current key survives")
		expect(c[daily] == nil and c[`R{Raids.Week(now) - 5}`] == nil, "old keys are pruned")
		expect(c["R"] == nil and c[`R{Raids.Week(now) + 1}`] == nil, "malformed keys and non-booleans are dropped")
		expectEq(loaded.Version, version, "no version bump")
		local many = {}
		for d = 0, 300 do
			many[`R{Raids.Week(now) + d}`] = true
		end
		local n = 0
		for _ in Challenges.Clean(many, now) do
			n += 1
		end
		expect(n <= 240, "the key count stays bounded")
	end
)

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
