-- ITEMS tab: every owned item in one grid (Meta.Items joined with the Catalog via BagLogic.inventory). USE (items with a Catalog Use text) and SELL (Sell x qty) send BagAction; the server applies
-- its own config bundle and price.

local BagLogic = require(script.Parent.Parent.BagLogic)
local WeaponEquip = require(script.Parent.WeaponEquip)

local Items = {}

Items.Id = "ITEMS"
Items.Label = "ITEMS"
Items.Icon = "IconPotion"
Items.Fallback = "IconPotion"
Items.Grid = "Items"
Items.Placeholder = "Search"
Items.DefaultSort = "Rarity" -- the fixed order: there is no sort control
-- Category pills above the grid. Soon categories show COMING SOON over the grid; Weapons lists the Catalog.Weapons the player owns.
Items.Tabs = {
	{ Id = "Consumables", Label = "Consumables" },
	{ Id = "Materials", Label = "Materials" },
	{ Id = "Weapons", Label = "Weapons" },
	{ Id = "Board", Label = "Board", Soon = true },
	{ Id = "Cosmetics", Label = "Cosmetics", Soon = true },
}
Items.DetailW = 366 -- mockup detail panel width
Items.EmptyText = "No items yet"
Items.EmptyTexts = { Weapons = "No weapons yet", Materials = "No materials yet" } -- only shown before the Catalog arrives

local UNTIL = { PotionRoll = "RollPotionUntil", PotionShard = "TabletPotionUntil" } -- a potion's running time in Meta

function Items.GetItems(meta, catalog, sprites, category: string?) -- sprites = BagSprites (nil in headless specs)
	local items = {}
	if category == "Weapons" then
		for _, w in catalog and catalog.Weapons or {} do -- only weapons the player owns are listed
			local owned, equipped = WeaponEquip.State(meta, w)
			if not owned then
				continue
			end
			table.insert(items, {
				Id = w.Id,
				Name = w.Name,
				Rarity = w.Rarity,
				Weapon = true,
				Locked = not owned,
				Equipped = equipped,
				Description = w.Description,
				Stats = w.Stats,
				Icon = BagLogic.iconFor(w.Id, nil, sprites),
				TopTag = string.upper(w.Rarity),
			})
		end
		return items
	end
	if category ~= nil and category ~= "Consumables" and category ~= "Materials" then
		return items -- the rest is Soon
	end
	for _, it in BagLogic.inventory(meta, catalog, "Items") do
		if (it.Kind == "Material") ~= (category == "Materials") then
			continue -- stage materials live in their own tab
		end
		local left = if UNTIL[it.Id] then (meta[UNTIL[it.Id]] or 0) - os.time() else 0
		table.insert(items, {
			Id = it.Id,
			Name = if string.match(it.Id, "^Tablet%a+$") then "Shard" else it.Name, -- the cell colour already shows the rarity,
			Rarity = it.Rarity,
			Quantity = it.Quantity,
			Description = it.Description .. (if left > 0 then ` Active: {math.ceil(left / 60)} min left.` else ""),
			Icon = BagLogic.iconFor(it.Id, it.Icon, sprites),
			Sell = it.Sell,
			Use = it.Use,
			TopTag = string.upper(it.Rarity),
			Footer = "x" .. BagLogic.formatCount(it.Quantity),
		})
	end
	return items
end

-- No stepper: SELL and USE open the quantity popup (Bag/QtyPopup); shards pick a die there too.
function Items.Detail(item)
	if item.Weapon then -- no buttons: nothing to use, sell or equip yet; the effect numbers are the Stats rows
		local stats = {}
		for i, s in item.Stats or {} do
			stats[i] = { Icon = "IconSword", Label = s.Label, Value = s.Value }
		end
		return {
			Name = item.Name,
			Rarity = item.Rarity,
			Header = string.upper(item.Rarity),
			Upper = true,
			TopY = 10,
			ArtY = 57,
			ArtH = 140,
			NameY = 197,
			Icon = item.Icon,
			StatusTag = if item.Equipped then "EQUIPPED" else nil,
			Description = item.Description,
			Stats = stats,
			Buttons = WeaponEquip.Buttons(item),
		}
	end
	local tablet = string.match(item.Id, "^Tablet(%a+)$") -- TabletCommon -> "Common": USE picks a die in the Dice tab
	local useHint = if item.Use == nil and tablet == nil then "Can't be used" else nil
	local sellHint = if item.Sell == nil then "Can't be sold" else nil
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
