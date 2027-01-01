-- One-time Starter offer popup logic: reward cells from the real Starter offer, and the show-once rule.

local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Logic = require(Controllers.StarterOffer.StarterOfferLogic)
local SettingsDefs = require(game:GetService("ReplicatedStorage").Shared.SettingsDefs)

test("chips: a Starter-shaped offer shows gems, gold, crystals, shards and the random die", function()
	local chips, note = Logic.chips({
		Rewards = {
			{ Kind = "Gems", Amount = 10000 },
			{ Kind = "Gold", Amount = 15000 },
			{ Kind = "Item", Id = "TabletLegendary", Amount = 3 },
		},
		RandomDie = "Legendary",
		RollPotion = 1800,
	})
	expectEq(#chips, 4, "three lines plus the random die")
	expectEq(chips[1].Kind, "Gem", "gems")
	expectEq(chips[2].Kind, "Coin", "gold")
	expectEq(chips[3].Id, "TabletLegendary", "shard")
	expectEq(chips[4].Kind, "RandomDie", "random die")
	expectEq(note, "+ 30 min Roll Potion", "potion note")
end)

test("shouldShow: once, only when Guidebook chapter I was just finished", function()
	expect(Logic.shouldShow(true, 0, false), "chapter I done, unseen")
	expect(not Logic.shouldShow(false, 0, false), "chapter I not done")
	expect(not Logic.shouldShow(true, 1, false), "already shown")
	expect(not Logic.shouldShow(true, 0, true), "already bought")
end)

test("the saved flag is a registry setting that cleans to 0 or 1", function()
	local def
	for _, d in SettingsDefs.DEFS do
		if d.id == "starterOfferSeen" then
			def = d
		end
	end
	expect(def ~= nil, "registered")
	expectEq(def.default, 0, "default unseen")
	expectEq(SettingsDefs.clean(def, 1), 1, "1 kept")
	expectEq(SettingsDefs.clean(def, 5), 1, "clamped")
end)
