-- The Trade menu's words and card list.
local TradeLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Trade.TradeLogic)

test("the cards left to offer: only cards, what is on the table taken off, the rarest first", function()
	local items = {
		{ Id = "PotionRoll", Quantity = 5 },
		{ Id = "ShinyM05", Quantity = 2 },
		{ Id = "ShinyS12", Quantity = 1 },
		{ Id = "ShinyS05", Quantity = 1 },
	}
	local rarity = { M05 = "Mythic", S12 = "Exclusive", S05 = "Secret" }
	local out = TradeLogic.Cards(items, { "ShinyM05", "ShinyS12" }, function(die)
		return rarity[die]
	end)
	expectEq(#out, 2, "two kinds left")
	expect(out[1].Id == "ShinyS05" and out[2].Id == "ShinyM05" and out[2].Left == 1, "order and count")
	expectEq(#TradeLogic.Cards(nil, nil, function() end), 0, "before the first Meta")
	local own = TradeLogic.Cards(items, { "ShinyM05#7" }, function(die)
		return rarity[die]
	end, { ShinyM05 = { 7 }, ShinyS12 = { 3 } })
	expectEq(#own, 3, "the counted one is on the table")
	expect(
		own[2].Card == "ShinyS12#3" and own[3].Card == "ShinyM05" and own[3].Left == 1,
		"one without a number is left"
	)
end)

test("the line at the bottom warns before a gift and counts down", function()
	local view = { Mine = { "ShinyM05" }, Theirs = {}, Name = "Bo", Ready = false, TheirReady = false }
	expectEq(select(2, TradeLogic.Status(view, nil)), "Warn", "nothing back")
	view.Theirs = { "ShinyS05" }
	view.Ready = true
	expectEq(TradeLogic.Status(view, nil), "Waiting for Bo")
	expectEq(TradeLogic.Status(view, 4.2), "Trading in 5")
	expectEq(TradeLogic.Status(view, -0.1), "Trading in 1", "never 0")
	expectEq(TradeLogic.Text("Throttled"), nil, "no toast for a double press")
	expect(TradeLogic.Text("Nope") ~= nil, "an unknown code still says something")
end)
