-- Ashtara's roll: its moments come in order, a better die takes longer, and a Common stays short (it is seen hundreds of times).
local Cut = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll.Cutscene
local Times = require(Cut.EventRollTimes)

test("every rarity: throw, bloom, colour, fall, die, end; only a Secret kneels", function()
	for _, many in { false, true } do
		local last = 0
		for rank = 1, 6 do
			local t = Times.Of(rank, many)
			expect(Times.HOLD < t.THROW and t.THROW < t.BLOOM, "she throws after the answer is there")
			expect(
				t.BLOOM < Times.Beat(rank) and Times.Beat(rank) + 0.25 < t.FALL,
				"its colour is seen before it falls"
			)
			expect(t.FALL < t.DIE and t.DIE + 0.9 < (t.KNEEL or t.Total), "the die is seen")
			expectEq(t.KNEEL ~= nil, rank == 6)
			expect(t.Total > last, "longer than the rarity below")
			last = t.Total
		end
	end
	expect(Times.Of(1, false).Total < 5, "a Common is quick")
	expect(math.abs(Times.Of(5, false).Total - 7.2) < 0.1, "a Mythic takes as long as in the normal roll")
end)

test("every sound of the roll is there", function()
	local assets = require(Cut.Parent.Parent.Effects.GameFeedbackAudioAssets)
	local keys = { "Hold", "Throw", "One", "Ring", "Kneel" }
	for rank = 1, 6 do
		table.insert(keys, "Step" .. rank)
		table.insert(keys, "Land" .. rank)
	end
	for _, key in keys do
		expect(assets["EventRoll" .. key] ~= nil, "EventRoll" .. key)
	end
end)
