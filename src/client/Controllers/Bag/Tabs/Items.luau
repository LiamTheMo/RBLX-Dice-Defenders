-- ITEMS tab: every owned item in one grid (Meta.Items joined with the Catalog via BagLogic.inventory). USE (items with a Catalog Use text) and SELL (Sell x qty) send BagAction; the server applies
-- its own config bundle and price.

local BagLogic = require(script.Parent.Parent.BagLogic)

local Items = {}

Items.Id = "ITEMS"
Items.Label = "ITEMS"
Items.Icon = "IconPotion"
Items.Fallback = "IconPotion"
Items.Grid = "Items"
Items.Placeholder = "Search"
Items.SortOptions = {
	{ Id = "Rarity", Label = "Rarity" },
	{ Id = "Quantity", Label = "Quantity (High to Low)" },
	{ Id = "Name", Label = "Name" },
}
Items.DefaultSort = "Rarity"
Items.DetailW = 366 -- mockup detail panel width
Items.EmptyText = "No items yet"

function Items.GetItems(meta, catalog, sprites) -- sprites = BagSprites (nil in headless specs)
	local items = {}
	for _, it in BagLogic.inventory(meta, catalog, "Items") do
		table.insert(items, {
			Id = it.Id,
			Name = it.Name,
			Rarity = it.Rarity,
			Quantity = it.Quantity,
			Description = it.Description,
			Icon = BagLogic.iconFor(it.Id, it.Icon, sprites),
			Sell = it.Sell,
			Use = it.Use,
			UserLocked = it.UserLocked,
			CornerBadge = if it.UserLocked then "Lock" else nil, -- the padlock badge; not Locked (= unowned, sorted last)
			TopTag = string.upper(it.Rarity),
			Footer = "x" .. BagLogic.formatCount(it.Quantity),
		})
	end
	return items
end

-- No stepper: SELL and USE open the quantity popup (Bag/QtyPopup); tablets pick a die there too.
function Items.Detail(item)
	local locked = item.UserLocked == true
	local tablet = string.match(item.Id, "^Tablet(%a+)$") -- TabletCommon -> "Common": USE picks a die in the Dice tab
	local useHint = if locked then "Unlock it first" elseif item.Use == nil and tablet == nil then "Can't be used" else nil
	local sellHint = if locked then "Unlock it first" elseif item.Sell == nil then "Can't be sold" else nil
	return {
		BtnW = { 159, 157 },
		Name = item.Name,
		Rarity = item.Rarity,
		Header = string.upper(item.Rarity),
		TabletRarity = tablet,
		Upper = true,
		TopY = 10,
		ArtY = 57,
		ArtH = 140,
		NameY = 197,
		DescBox = true,
		DescSize = 26,
		Icon = item.Icon,
		Subline = { Kind = "Qty", Text = "Quantity: x" .. BagLogic.formatCount(item.Quantity), W = 229, H = 34 },
		Description = item.Description
			.. (if item.Sell then (" Sells for %s Gold each."):format(BagLogic.formatCount(item.Sell)) else ""),
		Quantity = item.Quantity,
		Buttons = {
			{
				Id = "Use",
				Label = "USE",
				Style = "Green",
				Icon = "IconFlaskWhite",
				Enabled = useHint == nil,
				Hint = useHint,
				Send = true,
			},
			{
				Id = "Sell",
				Label = "SELL",
				Style = "Red",
				Icon = "Coins",
				Enabled = sellHint == nil,
				Hint = sellHint,
				Send = true,
			},
		},
	}
end

return Items
