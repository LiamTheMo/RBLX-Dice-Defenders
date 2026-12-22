-- Player titles: the shared registry, the derived "earned" set, the EquipTitle rule and the saved Equipped field.

local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)
local Server = game:GetService("ServerScriptService").Server
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Titles = require(Server.Rules.Titles)

local STATS = {
	Level = 1,
	RunsPlayed = 1,
	BestWave = 1,
	DuelWins = 1,
	Kills = 1,
	PlaySeconds = 1,
	DiceOwned = 1,
	Rolls = 1,
	TrialCleared = 1,
	Owner = 1,
	Beta = 1,
} -- Owner and Beta are granted, not derived

test("registry: unique short ids, known stats, frozen, readable names", function()
	expect(#TitleDefs.List >= 20, "about two dozen titles")
	local seen = {}
	for _, t in TitleDefs.List do
		expect(table.isfrozen(t), t.id .. " frozen")
		expect(not seen[t.id] and #t.id <= TitleDefs.MAX_ID, t.id .. " unique id within the remote limit")
		seen[t.id] = true
		expect(STATS[t.stat] ~= nil, t.id .. " stat " .. t.stat .. " is derived by Rules/Titles")
		expect(t.goal >= 1 and #t.text >= 3 and #t.text <= 16 and #t.hint > 0, t.id .. " fields")
	end
	expectEq(TitleDefs.clean("T13"), "T13")
	expectEq(TitleDefs.clean("zzz"), "")
	expectEq(TitleDefs.clean(5), "")
	expect(
		TitleDefs.Shape("") and TitleDefs.Shape("T01") and not TitleDefs.Shape(("x"):rep(9)) and not TitleDefs.Shape(5),
		"shape"
	)
end)

test("BETA is a granted title and the owner and hard titles animate", function()
	local p = ProfileSchema.Default()
	expect(not Titles.Earned(Titles.Stats(p, 1), p.Titles.Granted).BETA, "not earned until granted")
	p.Titles.Granted.BETA = true
	expect(Titles.Earned(Titles.Stats(p, 1), p.Titles.Granted).BETA, "granted")
	expectEq(TitleDefs.clean("BETA"), "BETA", "BETA is a known id")
	expect(
		TitleDefs.ById.OWNER.fx ~= nil
			and TitleDefs.ById.T15.fx ~= nil
			and TitleDefs.ById.BETA.fx ~= nil
			and TitleDefs.ById.T01.fx == nil,
		"fx on hard titles only"
	)
end)

test("a fresh profile has only Newcomer; stats unlock titles at their goals", function()
	local p = ProfileSchema.Default()
	local e = Titles.Earned(Titles.Stats(p, 1))
	expect(e.T01 and not e.T02 and not e.T07 and not e.T16, "Newcomer only")
	p.BestWave, p.Rating.Wins, p.RunsPlayed, p.TrialCleared = 47, 10, 10, true
	p.Stats.Kills, p.PlaySeconds, p.Stats.Rolls = 1000, 36000, 100
	e = Titles.Earned(Titles.Stats(p, 20))
	for _, id in { "T01", "T02", "T03", "T04", "T07", "T11", "T12", "T13", "T16", "T17", "T19", "T21", "T24", "T25" } do
		expect(e[id], id .. " earned")
	end
	expect(not e.T05 and not e.T14 and not e.T18 and not e.T20, "higher tiers stay locked")
	expectEq(Titles.Stats(p, 20).DiceOwned >= 1, true, "starter dice count")
end)

test("equip: earned only, unequip with the empty id, unknown and locked refused", function()
	local p = ProfileSchema.Default()
	expectEq(p.Titles.Equipped, "")
	local ok, code = Titles.Equip(p, "T06", 1)
	expect(not ok and code == "Locked" and p.Titles.Equipped == "", "locked refused")
	ok, code = Titles.Equip(p, "nope", 1)
	expect(not ok and code == "UnknownTitle", "unknown refused")
	expect(Titles.Equip(p, "T01", 1) and p.Titles.Equipped == "T01", "Newcomer equips")
	expectEq(Titles.View(p, 1).Equipped, "T01")
	expect(Titles.Equip(p, "", 1) and p.Titles.Equipped == "", "unequip")
	p.Titles.Equipped = "T06" -- a stat dropped (admin edit): not shown, not announced
	expectEq(Titles.Equipped(p, 1), "")
	expectEq(Titles.View(p, 1).Equipped, "")
	expectEq(Titles.Equipped(p, 50), "T06")
end)

test("profile schema: Titles defaults, old profiles load, garbage is cleaned", function()
	expectEq(ProfileSchema.Default().Titles.Equipped, "")
	local p = ProfileSchema.Migrate({ Version = ProfileSchema.VERSION })
	expectEq(p.Titles.Equipped, "", "missing field")
	p = ProfileSchema.Migrate({ Version = ProfileSchema.VERSION, Titles = { Equipped = "T05" } })
	expectEq(p.Titles.Equipped, "T05", "kept")
	for _, bad in { "x", 5, { Equipped = 7 }, { Equipped = "ZZ" }, { Equipped = {} } } do
		expectEq(
			ProfileSchema.Migrate({ Version = ProfileSchema.VERSION, Titles = bad }).Titles.Equipped,
			"",
			"cleaned"
		)
	end
end)
