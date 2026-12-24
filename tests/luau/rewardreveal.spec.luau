-- The reward show's cards (RewardRevealLogic): one per reward, best last, summed, with their words.
local Logic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.RewardRevealLogic)

test("cards: summed per reward, currencies first, the rarest die last", function()
	local cards = Logic.Cards({
		{ Kind = "Die", Id = "M01" },
		{ Kind = "Die", Id = "C01", Amount = 2 },
		{ Kind = "Gem", Amount = 200 },
		{ Kind = "Item", Id = "TabletEpic", Amount = 2 },
		{ Kind = "Coin", Amount = 1000 },
		{ Kind = "Gem", Amount = 50 },
		{ Kind = "Coin", Amount = 0, Id = "zero" },
		{ Kind = "Item", Id = "PotionRoll", Amount = 1 },
	}, {
		{ Id = "TabletEpic", Name = "Epic Shard", Rarity = "Epic" },
		{ Id = "PotionRoll", Name = "Roll Potion", Rarity = "Rare" },
	})
	local names = {}
	for _, c in cards do
		table.insert(names, `{c.Name} {c.Text}`)
	end
	expectEq(
		table.concat(names, "|"),
		"Gold +1,000|Gems +250|Roll Potion |Epic Shard \u{00D7}2|Manacite \u{00D7}2|" .. cards[6].Name .. " ",
		"order, sums and words"
	)
	expectEq(cards[6].Rarity, "Mythic", "best last")
end)

test("a die the roll cutscene showed has no card; unknown kinds are dropped", function()
	local cards = Logic.Cards(
		{ { Kind = "Die", Id = "E01" }, { Kind = "Die", Id = "E02" }, { Kind = "What" } },
		nil,
		{ E01 = true }
	)
	expectEq(#cards, 1, "one left")
	expectEq(cards[1].Id, "E02", "the other die")
end)

test("long lists go faster, short ones stay readable", function()
	expectEq(Logic.Hold(1), 1.5, "one card")
	expect(Logic.Hold(12) < Logic.Hold(7), "faster")
	expectEq(Logic.Hold(100), 0.6, "never a blur")
end)

test("count-up: whole numbers only, never falling, ending on the amount", function()
	for _, kind in { "Coin", "Item", "Die" } do
		for _, amount in { 2, 7, 150, 14500 } do
			local card = Logic.Cards({ { Kind = kind, Id = "x", Amount = amount } })[1]
			local last = 0
			for step = 0, 60 do
				local text = Logic.Text(card, math.max(1, amount * step / 60))
				local digits = string.gsub(text, "[^%d%.]", "")
				local n = tonumber(digits) or -1
				expect(n >= last and n <= amount and n % 1 == 0, `{kind} {amount} step {step}: {text}`)
				last = n
			end
			expectEq(last, amount, kind .. " ends on its amount")
		end
	end
	expectEq(Logic.Cards({ { Kind = "Item", Id = "x", Amount = 1 } })[1].Text, "", "a single one has no number")
end)

test("a gifted game pass is the last card, under its own name and label", function()
	local cards = Logic.Cards({
		{ Kind = "Pass", Id = "VipPass", Name = "VIP", Rarity = "Legendary", Label = "GAME PASS" },
		{ Kind = "Die", Id = "M05" },
	})
	local card = cards[2]
	expectEq(card.Name .. "|" .. card.Label .. "|" .. card.Text, "VIP|GAME PASS|", "words")
end)
