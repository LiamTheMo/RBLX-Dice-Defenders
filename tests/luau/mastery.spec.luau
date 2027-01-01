-- Die masteries (Shared/DieMastery, Rules/Mastery, profile Dice[id].Mas, Match.SetMastery, the RaiseMastery remote shape).

local Server = game:GetService("ServerScriptService").Server
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Server.Config.Balance)
local Dice = require(Server.Config.Dice)
local Progression = require(Server.Config.Progression)
local Match = require(Server.Rules.Match)
local Mastery = require(Server.Rules.Mastery)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local RemoteGuard = require(Server.Infrastructure.RemoteGuard)
local DieMastery = require(Shared.DieMastery)

local ON = table.freeze({ Enabled = true })

local function maxed(id: string, copies: number, mas: number?)
	local p = ProfileSchema.Default()
	p.Dice[id] = { Level = Progression.MaxLevel(Dice.Types[id].rarity), Copies = copies, Mas = mas }
	return p
end

test("the switch is off by default; every rarity has 3 to 5 levels, rising cost, damage and crit", function()
	expectEq(Balance.Masteries.Enabled, false, "off until the economy is signed off")
	for rarity in Progression.DieLevel.Offset do
		local n = DieMastery.Max(rarity)
		expect(n >= 3 and n <= 5, rarity .. " has 3 to 5 levels")
		local cost, dmg, crit = 0, 0, 0
		for i = 1, n do
			local row = DieMastery.Levels[rarity][i]
			expect(row.Cost > 0 and row.Cost >= cost and row.Dmg > dmg and row.Crit >= crit, rarity .. " row " .. i)
			cost, dmg, crit = row.Cost, row.Dmg, row.Crit
		end
		expect(dmg <= 0.1, rarity .. " stays a small perk")
	end
end)

test("Raise: needs the top level, spends the copies, one level at a time, stops at the max", function()
	local id = "L07"
	local low = ProfileSchema.Default()
	low.Dice[id] = { Level = 1, Copies = 99 }
	local ok, code = Mastery.Raise(low, id)
	expect(not ok and code == "LevelTooLow" and low.Dice[id].Copies == 99, "below the top level changes nothing")
	local p = maxed(id, 10)
	local c1 = DieMastery.Cost("Legendary", 1)
	expect(Mastery.Raise(p, id), "first level")
	expectEq(p.Dice[id].Mas, 1, "level 1")
	expectEq(p.Dice[id].Copies, 10 - c1, "copies spent")
	local poor = maxed(id, 0)
	local ok2, code2 = Mastery.Raise(poor, id)
	expect(not ok2 and code2 == "Insufficient" and poor.Dice[id].Mas == nil, "not enough copies")
	local top = maxed(id, 1000, DieMastery.Max("Legendary"))
	local ok3, code3 = Mastery.Raise(top, id)
	expect(not ok3 and code3 == "MaxMastery" and top.Dice[id].Copies == 1000, "max mastery")
end)

test("Raise: unknown, unowned and corrupt entries are refused without a write", function()
	expectEq(select(2, Mastery.Raise(ProfileSchema.Default(), "ZZZ")), "UnknownDie", "unknown")
	expectEq(select(2, Mastery.Raise(ProfileSchema.Default(), 5)), "UnknownDie", "non-string")
	local none = ProfileSchema.Default()
	none.Dice.L07 = nil
	expectEq(select(2, Mastery.Raise(none, "L07")), "NotOwned", "unowned")
	for _, bad in
		{ "x", { Level = 0 / 0, Copies = 1 }, { Level = 9, Copies = -1 }, { Level = 9, Copies = 5, Mas = 99 } }
	do
		local p = ProfileSchema.Default()
		p.Dice.L07 = bad
		expectEq(select(2, Mastery.Raise(p, "L07")), "BadAmount", "corrupt entry")
	end
end)

test("perks: damage and crit follow the levels, and are zero while the switch is off", function()
	local p = maxed("L07", 0, 2)
	p.Dice.M04 = { Level = Progression.MaxLevel("Mythic"), Copies = 0, Mas = 1 }
	local dmg = Mastery.DamageBy(p, ON)
	expectEq(dmg.L07, DieMastery.Perk("Legendary", 2).Dmg, "legendary damage")
	expectEq(dmg.M04, DieMastery.Perk("Mythic", 1).Dmg, "mythic damage")
	expectEq(
		Mastery.CritBonus(p, ON),
		DieMastery.Perk("Legendary", 2).Crit + DieMastery.Perk("Mythic", 1).Crit,
		"crit sums"
	)
	expectEq(next(Mastery.DamageBy(p)), nil, "off by default: no damage perk")
	expectEq(Mastery.CritBonus(p), 0, "off by default: no crit perk")
	expectEq(Mastery.Levels(p).L07, 2, "display levels ignore the switch")
end)

test("Match.SetMastery multiplies one die's class damage and ignores bad input", function()
	local state = Match.New(1, Random.new(1), 0, { "C01", "C02", "C03", "C04", "C05" })
	local base = Match.ClassMul(state, "C01")
	expect(Match.SetMastery(state, 1, { C01 = 0.10, ZZZ = 0.5, C02 = "x", C03 = -1, C04 = 5 }), "accepted")
	expect(math.abs(Match.ClassMul(state, "C01") - base * 1.10) < 1e-9, "C01 +10%")
	expectEq(Match.ClassMul(state, "C02"), Match.ClassMul(state, "C03"), "bad entries ignored")
	expect(not Match.SetMastery(state, 1, 5), "non-table refused")
end)

test("schema: Mas survives a save, a bad Mas is dropped, a v20 save migrates", function()
	local p = maxed("L07", 3, 2)
	expectEq(ProfileSchema.Migrate(p).Dice.L07.Mas, 2, "kept")
	p.Dice.L07.Mas = 99
	expectEq(ProfileSchema.Migrate(p).Dice.L07.Mas, nil, "beyond the rarity max")
	local old =
		ProfileSchema.Migrate({ Version = 20, Gems = 5, RunsPlayed = 3, Dice = { L01 = { Level = 2, Copies = 1 } } }) -- old L01 is the new L07
	expectEq(old.Version, ProfileSchema.VERSION, "version")
	expectEq(old.Dice.L07.Mas, nil, "no mastery yet")
	expectEq(old.Onboarded, true, "a player who finished a run has seen the steps")
	expectEq(
		ProfileSchema.Migrate({ Version = 20, RunsPlayed = 0 }).Onboarded,
		false,
		"a fresh v20 save still sees them"
	)
	expectEq(ProfileSchema.Default().Onboarded, false, "new profile")
end)

test(
	"RaiseMastery remote shape: one die id of 1 to 8 bytes; ClaimRefund and FinishOnboarding take only the seq",
	function()
		local shape = RemoteGuard.Specs.RaiseMastery
		expectEq(shape.argc, 2, "seq and id")
		expect(shape.check("L07") and shape.check(("x"):rep(8)), "valid")
		for _, bad in { "", ("x"):rep(9), 5, true, {}, 0 / 0 } do
			expect(not shape.check(bad), "rejects " .. tostring(bad))
		end
		expectEq(RemoteGuard.Specs.ClaimRefund.argc, 1, "ClaimRefund")
		expectEq(RemoteGuard.Specs.FinishOnboarding.argc, 1, "FinishOnboarding")
		for _, name in { "RaiseMastery", "ClaimRefund", "FinishOnboarding" } do
			expect(Balance.Remotes[name].rate > 0 and Balance.Remotes[name].burst > 0, name .. " has a bucket")
		end
	end
)

test("schema: stage flags of every world (W3, W4) survive a load", function()
	local Stages = require(Server.Config.Stages)
	local p = ProfileSchema.Default()
	p.StagesCleared = { [Stages.Flag(3, 1)] = true, [Stages.Flag(4, 2)] = true }
	local q = ProfileSchema.Migrate(p)
	expect(q.StagesCleared[Stages.Flag(3, 1)] and q.StagesCleared[Stages.Flag(4, 2)], "W3S1 and W4S2 kept")
end)
