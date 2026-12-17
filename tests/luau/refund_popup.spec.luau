-- Revamp refund claim popup, pure part (client Refund/RefundLogic): server record -> reward chips.

local RefundLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Refund.RefundLogic)

test("chips: gem and gold totals, then one cell per rarity in rarity order with its copies", function()
	local c = RefundLogic.chips({
		Gems = 64416,
		Coins = 4390,
		Breakdown = {
			Epic = { Copies = 4, Gems = 4000, Coins = 0 },
			Common = { Copies = 11, Gems = 1870, Coins = 20 },
			Secret = { Copies = 0, Gems = 0, Coins = 0 },
		},
	})
	expectEq(#c.Totals, 2, "gem and gold")
	expectEq(c.Totals[1].Kind, "Gem", "gems first")
	expectEq(c.Totals[1].Text, "64.42k", "compact amount")
	expectEq(c.Totals[2].Kind, "Coin", "then gold")
	expectEq(#c.Rarities, 2, "a rarity with no copies is left out")
	expectEq(c.Rarities[1].Id, "Common", "rarity order")
	expectEq(c.Rarities[1].Label, "x11", "copies")
	expectEq(c.Rarities[2].Id, "Epic", "epic second")
end)

test("chips: nothing owed, or junk, shows no popup", function()
	expectEq(RefundLogic.chips(nil), nil, "nil")
	expectEq(RefundLogic.chips({ Gems = 0, Coins = 0 }), nil, "zero")
	expectEq(RefundLogic.chips({ Gems = 0 / 0, Coins = -5, Breakdown = 7 }), nil, "NaN and negative")
	local c = RefundLogic.chips({ Gems = 100, Coins = 0, Breakdown = "x" })
	expect(#c.Totals == 1 and c.Totals[1].Kind == "Gem" and #c.Rarities == 0, "only gems, bad breakdown ignored")
end)

test("chips: crystals alone still show a popup with a Trait Crystal cell", function()
	local c = RefundLogic.chips({ Gems = 0, Coins = 0, Crystals = 1200, Breakdown = {} })
	expect(#c.Totals == 1 and c.Totals[1].Kind == "TraitCrystal" and c.Totals[1].Text == "1.2k", "crystal chip")
end)

test("rowStart centres a row", function()
	expectEq(RefundLogic.rowStart(2, 96, 12, 656), (656 - 204) / 2, "two cells")
	expectEq(RefundLogic.rowStart(0, 96, 12, 656), 328, "empty row")
end)
