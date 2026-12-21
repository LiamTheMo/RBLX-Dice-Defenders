--!strict
-- One-time Starter bundle popup, pure part (StarterOffer.luau draws it; starter_offer.spec covers this).
-- Display only: the server prices and grants the offer. "Shown" is the saved client setting `starterOfferSeen` (SettingsDefs).

local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))

local StarterOfferLogic = {}

StarterOfferLogic.OFFER_ID = "Starter"

local CHIP = { Gold = "Coin", Gems = "Gem", TraitCrystals = "TraitCrystal" } -- Catalog reward Kind -> RewardCell chip Kind

-- Reward cells of an offer (Catalog.Shop.Offers entry) plus the extra line for what has no cell (a potion).
function StarterOfferLogic.chips(offer: any): ({ any }, string?)
	local chips = {}
	for _, line in offer.Rewards or {} do
		local kind = CHIP[line.Kind] or if line.Kind == "Item" then "Item" else nil
		if kind and type(line.Amount) == "number" then
			table.insert(chips, { Kind = kind, Id = line.Id, Text = NumberFormat.Compact(line.Amount) })
		end
	end
	if type(offer.RandomDie) == "string" then
		table.insert(chips, { Kind = "RandomDie", Id = offer.RandomDie, Text = "1", Label = "Dice" })
	end
	local note = if type(offer.RollPotion) == "number" then `+ {offer.RollPotion // 60} min Roll Potion` else nil
	return chips, note
end

-- Show once: the moment the player claims the last Guidebook chapter I step, never if already seen or bought.
function StarterOfferLogic.shouldShow(chapterJustDone: boolean, seen: any, bought: boolean): boolean
	return chapterJustDone and (seen or 0) < 1 and not bought
end

return StarterOfferLogic
