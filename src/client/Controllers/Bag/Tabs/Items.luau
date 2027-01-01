-- ITEMS tab: every owned item in one grid (Meta.Items joined with the Catalog via BagLogic.inventory). USE (items with a Catalog Use text) and
-- SELL (Sell x qty) send BagAction; the server applies
-- its own config bundle and price.

local BagLogic = require(script.Parent.Parent.BagLogic)
local QuestLogic = require(script.Parent.Parent.Parent.QuestLog.QuestLogic)
local SharedSprites = require(script.Parent.Parent.Parent.SharedSprites)
local Sprites = require(script.Parent.Parent.Parent.Sprites)
local Display = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Display"))
local HowMany = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("HowMany"))
local TradeRules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TradeRules"))

local Items = {}

Items.Id = "ITEMS"
Items.Label = "ITEMS"
Items.Icon = "IconPotion"
Items.Fallback = "IconPotion"
Items.Grid = "Items"
Items.Placeholder = "Search"
Items.DefaultSort = "Rarity" -- the fixed order: there is no sort control
-- Category pills above the grid. Soon categories show COMING SOON over the grid.
Items.Tabs = {
	{ Id = "Consumables", Label = "Consumables" },
	{ Id = "Cards", Label = "Cards" },
	{ Id = "Materials", Label = "Materials" },
	{ Id = "Board", Label = "Board", Soon = true },
	{ Id = "Cosmetics", Label = "Cosmetics", Soon = true },
}
Items.DetailW = 366 -- mockup detail panel width
Items.EmptyText = "No items yet"
Items.EmptyTexts = { Materials = "No materials yet", Cards = "Rolls and drops can bring the Shiny card of a die" } -- only shown before the Catalog arrives

local AMBER, GREEN, BLUE = Color3.fromRGB(255, 166, 40), Color3.fromRGB(96, 214, 80), Color3.fromRGB(64, 150, 255) -- stat cell colours
local UNTIL = { PotionRoll = "RollPotionUntil", PotionSuper = "SuperRollUntil" } -- a potion's running time in Meta

function Items.GetItems(meta, catalog, sprites, category: string?) -- sprites = BagSprites (nil in headless specs)
	local items = {}
	if category ~= nil and category ~= "Consumables" and category ~= "Materials" and category ~= "Cards" then
		return items -- the rest is Soon
	end
	for _, it in BagLogic.inventory(meta, catalog, "Items") do
		local tab = if it.Kind == "Material" then "Materials" elseif it.Kind == "Card" then "Cards" else "Consumables"
		if tab ~= (category or "Consumables") then
			continue
		end
		local die = TradeRules.Parse(it.Id)
		local left = if UNTIL[it.Id] then (meta[UNTIL[it.Id]] or 0) - os.time() else 0
		table.insert(items, {
			Id = it.Id,
			Name = if string.match(it.Id, "^Tablet%a+$")
				then "Shard"
				elseif die then Display.Dice[die].Name
				else it.Name, -- the cell colour already shows the rarity
			FullName = it.Name,
			Rarity = it.Rarity,
			Quantity = it.Quantity,
			Description = it.Description,
			Minutes = if left > 0 then math.ceil(left / 60) else nil, -- a running potion
			Material = it.Kind == "Material" or nil,
			Icon = if die then QuestLogic.dieArt(die) else BagLogic.iconFor(it.Id, it.Icon, sprites),
			Shiny = die ~= nil or nil, -- the star
			Number = if die then HowMany.Text(it.Id, (meta.CardNo or {})[it.Id]) else nil,
			Sell = it.Sell,
			Use = it.Use,
			TopTag = string.upper(it.Rarity),
			Footer = "x" .. BagLogic.formatCount(it.Quantity),
		})
	end
	return items
end

-- What each sentence of an item's description is about: its plate in the detail panel.
local ROW = {
	Use = { SharedSprites.Ability.Press, Color3.fromRGB(150, 236, 120) },
	From = { Sprites.HudIcon.Areas, Color3.fromRGB(88, 190, 255) },
	Info = { Sprites.HudIcon.Guide, Color3.fromRGB(206, 214, 236) },
}
local ORDER = { "Use", "From", "Info" }

function Items.Rows(item): { any }
	local text = {}
	for line in string.gmatch(item.Description .. " ", "(.-%.)%s") do
		local key = if string.find(line, "^Earned")
				or string.find(line, "^Dropped")
				or string.find(line, "^Sold")
			then "From"
			elseif item.Material and not string.find(line, "evol") then "Info"
			else "Use"
		text[key] = if text[key] then `{text[key]} {line}` else line
	end
	local rows = {}
	for _, key in ORDER do
		if text[key] then
			table.insert(
				rows,
				{ Key = key, Kind = "merge", Label = string.upper(key), Text = text[key], Look = ROW[key] }
			)
		end
	end
	return rows
end

-- Same panel as a die: tag, art, name, stat cells, plates. Only buttons that do something: USE and SELL open the quantity popup
-- (Bag/QtyPopup; shards pick a die there too), a material opens the Evolve menu.
function Items.Detail(item)
	local tablet = string.match(item.Id, "^Tablet(%a+)$") -- TabletCommon -> "Common": USE picks a die in the Dice tab
	local buttons = {}
	if item.Use or tablet then
		table.insert(
			buttons,
			{ Id = "Use", Label = "USE", Style = "Green", Icon = "IconFlaskWhite", Enabled = true, Send = true }
		)
	end
	if item.Material then
		table.insert(buttons, { Id = "Evolve", Label = "EVOLVE", Style = "Purple", Enabled = true })
	elseif item.Sell then
		table.insert(
			buttons,
			{ Id = "Sell", Label = "SELL", Style = "Red", Icon = "Coins", Enabled = true, Send = true }
		)
	end
	local stats = {
		{ Icon = Sprites.HudIcon.Bag, Tint = AMBER, Label = "You own", Value = BagLogic.formatCount(item.Quantity) },
	}
	local gives = if tablet then "1 copy" else item.Use
	if gives then
		table.insert(stats, { Icon = item.Icon, Tint = GREEN, Label = "Each gives", Value = gives })
	end
	if item.Sell then
		local price = BagLogic.formatCount(item.Sell) .. " Gold"
		table.insert(stats, { Icon = Sprites.Coin, Tint = AMBER, Label = "Sells for", Value = price })
	end
	if item.Number then
		table.insert(stats, { Icon = Sprites.Stat.Target, Tint = BLUE, Label = "Number", Value = item.Number })
	end
	if item.Minutes then
		table.insert(
			stats,
			{ Icon = Sprites.TopBar.Timer, Tint = BLUE, Label = "Active", Value = `{item.Minutes} min` }
		)
	end
	return {
		BtnW = if #buttons == 1 then { 330 } else { 159, 157 },
		Name = item.FullName or item.Name,
		Rarity = item.Rarity,
		TabletRarity = tablet,
		TopY = 14,
		ArtY = 34,
		ArtH = 150,
		NameY = 192,
		Ys = { Sub = 240, Desc = 246 }, -- Desc: the stat cells, then the plates
		Icon = item.Icon,
		Stats = stats,
		Tiers = Items.Rows(item),
		Quantity = item.Quantity,
		Buttons = buttons,
	}
end

return Items
