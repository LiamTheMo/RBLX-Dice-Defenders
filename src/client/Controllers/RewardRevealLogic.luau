-- The cards of a reward show (RewardReveal), pure: which rewards get a card, in which order, with which words. No Roblox calls.
-- A group is a RewardFx group: { Kind = "Coin" | "Gem" | "Crystal" | "RaidToken" | "Lapis" | "Xp" | "Die" | "Item" | "Weapon" | "Pass", Id?, Amount?, Name?, Rarity?,
-- Label? (stands where the rarity does) }.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))

local RewardRevealLogic = {}

local ORDER =
	{ Coin = 1, Xp = 2, Gem = 3, Crystal = 4, RaidToken = 5, Lapis = 6, Item = 7, Weapon = 8, Die = 9, Pass = 10 } -- the best kind comes last
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Exclusive = 6, Secret = 7 }
RewardRevealLogic.RANK = table.freeze(RANK)
local NAME = {
	Coin = "Gold",
	Gem = "Gems",
	Crystal = "Trait Crystals",
	RaidToken = "Raid Tokens",
	Lapis = "Lapis",
	Xp = "XP",
}

-- groups -> { { Kind, Id?, Name, Rarity?, Amount, Text } }, one per reward; the same reward twice is one card with the sum.
-- items = Catalog.Items ({ { Id, Name, Rarity, Kind? } }); skip = { [die id] = true } already shown by the roll cutscene.
function RewardRevealLogic.Cards(groups: { any }, items: { any }?, skip: { [string]: boolean }?): { any }
	local info = {}
	for _, item in items or {} do
		info[item.Id] = item
	end
	local cards, byKey = {}, {}
	for _, g in groups do
		local amount = g.Amount or 1
		if ORDER[g.Kind] == nil or amount <= 0 or (g.Kind == "Die" and skip and skip[g.Id]) then
			continue
		end
		local key = g.Kind .. ":" .. tostring(g.Id)
		if byKey[key] then
			byKey[key].Amount += amount
			continue
		end
		local known = if g.Kind == "Die" then Display.Dice[g.Id] else info[g.Id]
		local card = {
			Kind = g.Kind,
			Id = g.Id,
			Name = g.Name or (known and known.Name) or NAME[g.Id] or NAME[g.Kind] or "Item",
			Rarity = g.Rarity or (known and known.Rarity),
			Material = g.Kind == "Item" and known and known.Kind == "Material",
			Label = g.Label,
			Amount = amount,
		}
		byKey[key] = card
		table.insert(cards, card)
	end
	table.sort(cards, function(a, b)
		if ORDER[a.Kind] ~= ORDER[b.Kind] then
			return ORDER[a.Kind] < ORDER[b.Kind]
		end
		local ra, rb = RANK[a.Rarity] or 0, RANK[b.Rarity] or 0
		return if ra ~= rb then ra < rb else tostring(a.Id) < tostring(b.Id)
	end)
	for _, card in cards do
		card.Text = RewardRevealLogic.Text(card, card.Amount)
	end
	return cards
end

-- "+1,450" (currencies), "x3" (dice and items), "" for a single one. `amount` may be a fraction: the count-up passes through them.
function RewardRevealLogic.Text(card: any, amount: number): string
	local whole = NumberFormat.Commas(math.floor(amount)) -- Commas reads a fraction's digits as more thousands
	if ORDER[card.Kind] <= ORDER.Crystal then
		return "+" .. whole
	end
	return if card.Amount > 1 then `\u{00D7}{whole}` else ""
end

-- Seconds a card stays when nobody presses: long lists go faster, so a big CLAIM ALL never drags.
function RewardRevealLogic.Hold(count: number): number
	return math.clamp(9 / math.max(1, count), 0.6, 1.5)
end

return RewardRevealLogic
