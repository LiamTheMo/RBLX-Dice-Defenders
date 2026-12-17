-- Revamp refund claim popup, pure part (Refund.luau draws it; refund_popup.spec covers this): turns the server's pending record
-- (Meta.Refund = { Gems, Coins, Crystals, Breakdown = { [rarity] = { Copies, Gems, Coins } } }, docs/REVAMP_REFUND.md) into reward chips.
-- Every chip is one RewardCell, all the same square size; the amounts are display only (the server pays what it stored).

local NumberFormat = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("NumberFormat"))

local RefundLogic = {}

local RARITIES = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" }

local function whole(n: any): number
	return if type(n) == "number" and n == n and n > 0 and n < 2 ^ 40 then math.floor(n) else 0
end

-- { Totals = { chip, chip }, Rarities = { chip, ... } } or nil when there is nothing to claim. Totals are the gem and coin chips
-- (a zero amount is left out); Rarities follow the rarity order and show that rarity's Gems with its copy count as the label.
function RefundLogic.chips(pending: any)
	if type(pending) ~= "table" then
		return nil
	end
	local gems, coins, crystals = whole(pending.Gems), whole(pending.Coins), whole(pending.Crystals)
	if gems == 0 and coins == 0 and crystals == 0 then
		return nil
	end
	local totals, rarities = {}, {}
	if gems > 0 then
		table.insert(totals, { Kind = "Gem", Text = NumberFormat.Compact(gems), Label = "Gems" })
	end
	if coins > 0 then
		table.insert(totals, { Kind = "Coin", Text = NumberFormat.Compact(coins), Label = "Gold" })
	end
	if crystals > 0 then
		table.insert(totals, { Kind = "TraitCrystal", Text = NumberFormat.Compact(crystals), Label = "Trait Crystals" })
	end
	local breakdown = if type(pending.Breakdown) == "table" then pending.Breakdown else {}
	for _, rarity in RARITIES do
		local row = breakdown[rarity]
		if type(row) == "table" and whole(row.Copies) > 0 then
			table.insert(rarities, {
				Kind = "RandomDie",
				Id = rarity,
				Text = NumberFormat.Compact(whole(row.Gems)),
				Label = "x" .. NumberFormat.Compact(whole(row.Copies)),
			})
		end
	end
	return { Totals = totals, Rarities = rarities }
end

-- Where a row of `count` cells of `side` px with `gap` between starts inside a box `width` wide.
function RefundLogic.rowStart(count: number, side: number, gap: number, width: number): number
	return (width - (count * side + math.max(0, count - 1) * gap)) / 2
end

return RefundLogic
