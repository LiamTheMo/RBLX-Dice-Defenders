-- Lobby leaderboards: the Wave board packs the mode into the stored integer and only ever rises.

local L = require(game:GetService("ServerScriptService").Server.Rules.Leaderboard)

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
