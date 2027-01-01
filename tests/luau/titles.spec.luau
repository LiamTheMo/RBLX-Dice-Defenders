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
	GuideDone = 1,
	Legendary = 1,
	Mythic = 1,
	Secret = 1,
	Owner = 1,
	Beta = 1,
	DevPick = true, -- granted in the admin panel
	Vip = true, -- granted by VipService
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

test("BETA is a granted title", function()
	local p = ProfileSchema.Default()
	expect(not Titles.Earned(Titles.Stats(p, 1), p.Titles.Granted).BETA, "not earned until granted")
	p.Titles.Granted.BETA = true
	expect(Titles.Earned(Titles.Stats(p, 1), p.Titles.Granted).BETA, "granted")
	expectEq(TitleDefs.clean("BETA"), "BETA", "BETA is a known id")
end)

test("the admin panel gives any title but the owner's, and takes back only a given one", function()
	local Admin = require(Server.Rules.Admin)
	local p = ProfileSchema.Default()
	expect(Admin.Shape("Give", 123, "Titles", "DEVPICK", 1), "allowed")
	for _, bad in { "OWNER", "zzz", "" } do
		expect(not Admin.Shape("Give", 123, "Titles", bad, 1), "refused: " .. bad)
	end
	expect(not Admin.Shape("Give", 123, "Titles", "DEVPICK", 2), "one at a time")
	expect(Admin.Apply(p, "Give", "Titles", "DEVPICK", 1))
	p = ProfileSchema.Migrate(p) -- saved and loaded
	expect(Titles.Equip(p, "DEVPICK", 1), "can be worn")
	expect(Admin.Apply(p, "Take", "Titles", "DEVPICK", 1))
	expectEq(Titles.Equipped(p, 1), "", "taken off with it")
	expectEq(select(2, Admin.Apply(p, "Take", "Titles", "T01", 1)), "NotOwned", "Newcomer was earned, not given")
end)

test("every title has its own animated look, and its sprites exist", function()
	local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
	local Logic = require(Controllers.TitleFxLogic)
	local FxTextures = require(Controllers.Effects.FxTextures)
	for _, t in TitleDefs.List do
		local l = Logic.Looks[t.id]
		expect(l ~= nil and #l.Colors >= 3 and l.Speed > 0, t.id .. " flows")
		if l.Bits then
			expect(FxTextures[l.Bits.Tex] and FxTextures[l.Bits.Tex].Texture ~= nil, t.id .. " sprite " .. l.Bits.Tex)
			for _, time in { 0, 0.7, 12.34, 9999.9 } do
				for i = 1, l.Bits.N do
					local x, y, size, turn, alpha = Logic.bit(l.Bits, i, time)
					expect(x > -0.4 and x < 1.4 and math.abs(y) < 1.2, t.id .. " stays near the text")
					expect(
						size >= 0 and size < 3 and turn == turn and alpha >= -1e-6 and alpha <= 1.000001,
						t.id .. " sane"
					)
				end
			end
		end
	end
end)

test("title gradient: covers the text wherever it sits in its box, and flows without a jump", function()
	local Logic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.TitleFxLogic)
	local l = Logic.Looks.OWNER
	for _, box in { { 0, 0.1 }, { 0.45, 0.1 }, { 0.9, 0.1 }, { 0, 1 }, { 0, 5 } } do
		local keys = Logic.keys(l, box[1], box[2], 1.5)
		expect(#keys <= 20 and keys[1][1] == 0 and keys[#keys][1] == 1, "valid sequence")
		for i = 2, #keys do
			expect(keys[i][1] > keys[i - 1][1], "times rise")
		end
	end
	for k = 0, 40 do -- no seam: a tiny step in time is a tiny step in colour
		local a, b = Logic.palette(l.Colors, k / 8 - 0.0005), Logic.palette(l.Colors, k / 8 + 0.0005)
		expect(math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02, "seamless")
	end
end)

test("title progress: capped numbers for the bars, hours for play time, none for granted titles", function()
	local stats = Titles.View(ProfileSchema.Default(), 7).Stats
	local frac, str = TitleDefs.progress(TitleDefs.ById.T04, stats)
	expect(math.abs(frac - 0.35) < 1e-9 and str == "7 / 20", "level 7 of 20")
	frac, str = TitleDefs.progress(TitleDefs.ById.T21, { PlaySeconds = 9000 })
	expect(frac == 0.25 and str == "2 / 10 hrs", "hours")
	frac, str = TitleDefs.progress(TitleDefs.ById.T19, { Kills = 5000 })
	expect(frac == 1 and str == "1000 / 1000", "capped")
	expectEq(TitleDefs.progress(TitleDefs.ById.BETA, stats), nil, "granted")
	expectEq(TitleDefs.progress(TitleDefs.ById.T04, nil), nil, "no stats yet")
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
