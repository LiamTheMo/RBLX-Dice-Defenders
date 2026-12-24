-- Lobby leaderboards: the Wave board packs the mode into the stored integer and only ever rises.

local L = require(game:GetService("ServerScriptService").Server.Rules.Leaderboard)

test("exempt players are left out and everyone below moves up", function()
	local owner = next(L.Exempt)
	local rows = L.Ranked({ { key = "1", value = 90 }, { key = owner, value = 80 }, { key = "2", value = 70 } })
	expect(#rows == 2 and rows[1].key == "1" and rows[2].key == "2", "1 then 2")
end)

test("wave encoding round trips with its mode", function()
	local wave, mode = L.DecodeWave(L.EncodeWave(37, "Coop"))
	expectEq(wave, 37, "wave")
	expectEq(mode, "Coop", "mode")
	wave, mode = L.DecodeWave(L.EncodeWave(12, "Solo"))
	expectEq(mode, "Solo", "solo")
	wave, mode = L.DecodeWave(L.EncodeWave(9, nil))
	expectEq(wave, 9, "unknown wave")
	expectEq(mode, nil, "unknown mode shows no label")
end)

test("a higher wave beats a lower one whatever the mode", function()
	expectEq(L.EncodeWave(11, "Solo") > L.EncodeWave(10, "Coop"), true, "11 solo > 10 coop")
end)

test("NextWave only raises", function()
	expectEq(L.NextWave(nil, 5, "Solo"), 50, "first result")
	expectEq(L.NextWave(51, 5, "Solo"), nil, "same wave keeps the old mode")
	expectEq(L.NextWave(51, 4, "Solo"), nil, "lower wave")
	expectEq(L.NextWave(51, 6, "Solo"), 60, "higher wave")
	expectEq(L.NextWave(nil, 0, "Solo"), nil, "wave 0 is not ranked")
end)

local Rewards = require(game:GetService("ServerScriptService").Server.Rules.Rewards)

test("ties share a rank and the next rank skips them", function()
	local waves = { 170, 170, 150, 120 }
	expectEq(L.Rank(waves, 170), 1, "both at 170 are #1")
	expectEq(L.Rank(waves, 150), 3, "after two #1s the next is #3")
	expectEq(L.Rank(waves, 0), nil, "no wave is unplaced")
end)

test("rank past the last tier is unplaced, and a tie on the last rank still pays", function()
	local waves = table.create(99, 200)
	table.insert(waves, 100)
	expectEq(L.Rank(waves, 100), 100, "99 ahead = #100")
	expectEq(L.Rank(waves, 99), nil, "outside the top 100")
end)

test("tiers: 1, 2, 3, 4-10, 11-50, 51-100 and every bundle is a valid reward", function()
	local expect = { [1] = 1, [2] = 2, [3] = 3, [4] = 4, [10] = 4, [11] = 5, [50] = 5, [51] = 6, [100] = 6 }
	for rank, index in expect do
		expectEq(L.TierOf(rank), L.Tiers[index], "rank " .. rank)
	end
	expectEq(L.TierOf(101), nil, "101 is unrewarded")
	expectEq(L.TierOf(0), nil, "0 is unplaced")
	for i, tier in L.Tiers do
		expectEq(Rewards.Valid(tier.Bundle), true, "tier " .. i .. " is a valid bundle")
	end
end)

test("two boards' rewards merge into one bundle", function()
	local m = L.Merge({ L.Tiers[1].Bundle, L.Tiers[1].Bundle })
	expectEq(m.Gems, 200000, "gems add")
	expectEq(m.Items.TabletMythic, 6, "items add")
	expectEq(Rewards.Valid(m), true, "still valid")
end)

test("maps 1 to 3 have their own Wave board, the event map has none", function()
	local seen = {}
	for world = 1, 3 do
		local name = L.StoreName(L.WaveBoards[world], 2)
		expect(not seen[name], "own store " .. name)
		seen[name] = true
	end
	expectEq(L.WaveBoards[4], nil, "Cursed School")
end)

test("seasons end on a fixed clock and the next one starts by itself", function()
	local ends = 1800745200
	for _, c in
		{
			{ ends - 60 * 86400, 2, ends }, -- season 2 began before the clock did
			{ ends - 1, 2, ends },
			{ ends, 3, ends + 30 * 86400 },
			{ ends + 30 * 86400 - 1, 3, ends + 30 * 86400 },
			{ ends + 30 * 86400, 4, ends + 60 * 86400 },
		}
	do
		local season, at = L.SeasonAt(c[1])
		expectEq(season, c[2], "season")
		expectEq(at, c[3], "its end")
	end
end)

test("season store names: season 1 keeps the original, later ones are new", function()
	expectEq(L.StoreName("Wave", 1), "DD_LB_Wave_v1", "original")
	expectEq(L.StoreName("Wave2", 2), "DD_LB_Wave2_s2", "new season")
	expectEq(L.StoreName("DR", 2), "DD_LB_DR_v1", "DR is never reset")
end)
