local Logic =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll.Cutscene.RollAdminLogic)

test("DieIds strips tiers, dedupes, sorts", function()
	local ids = Logic.DieIds({ "S01_2", "A01_1", "S01_1", "junk" })
	expectEq(#ids, 2)
	expectEq(ids[1], "A01")
	expectEq(ids[2], "S01")
end)

test("Cycle wraps and handles empty", function()
	expectEq(Logic.Cycle(0, 3, 1), 1)
	expectEq(Logic.Cycle(3, 3, 1), 1)
	expectEq(Logic.Cycle(1, 0, 1), 0)
end)

test("Shot 0 or out of range is nil", function()
	expectEq(Logic.Shot(0, 4), nil)
	expectEq(Logic.Shot(5, 4), nil)
	expectEq(Logic.Shot(2, 4), 2)
end)

local Track =
	require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll.Cutscene.RollTrackLogic)

test("RollTrackLogic Pick / Gain / StartAt", function()
	expectEq(Track.Pick({ Rare = 5 }, "Rare"), 5)
	expectEq(Track.Pick({ Rare = 5 }, "Epic"), nil)
	expectEq(Track.Pick({ Rare = 5 }, nil), nil)
	expectEq(Track.Gain(100, 100), 1)
	expectEq(Track.Gain(0, 100), 0)
	expectEq(Track.Gain(-5, 100), 0)
	expectEq(Track.StartAt(0.3, 2.2), 0.3)
	expectEq(Track.StartAt(nil, 2.2), 0)
	expectEq(Track.StartAt(-1, 2.2), 0)
	expect(math.abs(Track.StartAt(99, 2.2) - 2.15) < 1e-9)
end)
