--!strict
-- Shop menu logic: pure, no Instances. Turns the server's Catalog.Shop offers plus the Meta / State balances into the View's
-- sections and decides what a price press does. The server checks every purchase again; nothing here sells or grants anything.

local ShopLogic = {}

ShopLogic.VIP_ID = "VipPass" -- View item id of the VIP game pass card (not a Catalog.Shop offer)

export type Section = { Kind: string, Heading: string, Items: { any }? }

-- Product art per offer (View ART keys); an offer not listed shows the gem bag.
local ART = {
	Starter = "HeroArt",
	Gems400 = "Gems3",
	Gems1200 = "GemBag",
	Gems3500 = "ChestOpenGems",
	Gems8000 = "ChestOpenGems",
	MythBundle = "Chest",
	Gold5k = "Coin",
	Gold20k = "Coin",
	Gold60k = "Coin",
	TabRare10 = "Chest",
	TabEpic5 = "Chest",
	TabLeg1 = "Chest",
	TabMyth1 = "Chest",
	TabSecret1 = "Chest",
	TabCommon10 = "Chest",
	RollPot1 = "RollPotion",
	TabPot1 = "TabletPotion",
	TabPot5 = "TabletPotion",
	RollPot5 = "RollPotion",
}
local HEROES = { Starter = "STARTER PACK", MythBundle = "MYTHIC BUNDLE" } -- offers shown as a big bullet-list card
-- Card sections in shop order after the Starter hero: Tab -> heading.
local TABS = {
	{ "Featured", "OFFERS" },
	{ "Gems", "GEMS" },
	{ "Gold", "GOLD" },
	{ "Tablets", "DICE TABLETS" },
	{ "Boosts", "BOOSTS" },
}
-- Hero bullet icon per Rewards.Lines Kind (View BULLET keys).
local BULLET_ICON = { Gems = "Gem", Gold = "Coin", Die = "Dice3", Xp = "Potion", Item = "Chest" }
-- A bought one-time offer reads "Purchased"; "Owned" is only for a game pass (the VIP card).
local LABEL = { Owned = "Purchased", Unavailable = "Not available yet" }

-- Whole number with thousands commas: 1200 -> "1,200". Floors; never negative.
function ShopLogic.priceText(n: number): string
	local s = tostring(math.max(0, math.floor(n)))
	while true do
		local r, count = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		s = r
		if count == 0 then
			return s
		end
	end
end

-- The live inputs of one render, or nil until the Catalog (with its Shop) has arrived. `meta` and `snap` may be nil.
function ShopLogic.data(catalog: any, meta: any, snap: any): any?
	if type(catalog) ~= "table" or type(catalog.Shop) ~= "table" then
		return nil
	end
	local bought = {}
	if type(meta) == "table" and type(meta.Purchases) == "table" then
		for _, row in meta.Purchases do
			bought[row.Id] = row.Count
		end
	end
	local owned = type(meta) == "table" and type(meta.RollDiscountPct) == "number" and meta.RollDiscountPct > 0
	return {
		Vip = { Owned = owned, Offer = if type(meta) == "table" then meta.VipOffer else nil }, -- the VIP game pass (Meta)
		Catalog = catalog,
		Offers = catalog.Shop.Offers,
		Bought = bought,
		Gold = if type(snap) == "table" then snap.Gold else nil,
		Gems = if type(meta) == "table" then meta.Gems else nil,
		RollPotionUntil = if type(meta) == "table" and type(meta.RollPotionUntil) == "number"
			then meta.RollPotionUntil
			else 0,
		TabletPotionUntil = if type(meta) == "table" and type(meta.TabletPotionUntil) == "number"
			then meta.TabletPotionUntil
			else 0,
	}
end

-- "Owned" (limit reached), "Unavailable" (Robux offer without a product), "Poor" (balance below the price) or "Ready".
function ShopLogic.status(offer: any, data: any): string
	if offer.Limit ~= nil and (data.Bought[offer.Id] or 0) >= offer.Limit then
		return "Owned"
	elseif offer.Currency == "Robux" then
		return if offer.Available then "Ready" else "Unavailable"
	end
	local balance = data[offer.Currency]
	return if type(balance) == "number" and balance >= offer.Price then "Ready" else "Poor"
end

function ShopLogic.offer(data: any, id: any): any?
	if data ~= nil then
		for _, offer in data.Offers do
			if offer.Id == id then
				return offer
			end
		end
	end
	return nil
end

-- What a price press does: ("Toast", text), ("Buy") for a Gold / Gems offer, ("Prompt", productId) for a Robux one.
function ShopLogic.press(offer: any?, data: any): (string, any?)
	if offer == nil then
		return "Toast", "Shop is loading"
	end
	local status = ShopLogic.status(offer, data)
	if status == "Owned" then
		return "Toast", "Already purchased"
	elseif status == "Unavailable" then
		return "Toast", LABEL.Unavailable
	elseif status == "Poor" then
		return "Toast", "Not enough " .. offer.Currency
	end
	return if offer.Currency == "Robux" then "Prompt" else "Buy", offer.ProductId
end

-- Display name of the thing a rewards line gives (Catalog lookup by Id), "" if unknown.
local function nameOf(catalog: any, line: any): string
	local list = ({
		Die = catalog.Dice,
		Item = catalog.Items,
		Cosmetic = catalog.Cosmetics,
	})[line.Kind]
	for _, entry in list or {} do
		if entry.Id == line.Id then
			return entry.Name
		end
	end
	return ""
end

-- The dice a random-die offer can give, each with its display name (equal odds: the View divides 100 by the count).
local function randomPool(catalog: any, offer: any): { any }
	local out = {}
	for _, id in offer.RandomPool or {} do
		table.insert(out, { Id = id, Name = nameOf(catalog, { Kind = "Die", Id = id }) })
	end
	return out
end

local function bullets(catalog: any, offer: any): { any }
	local out = {}
	for _, line in offer.Rewards do
		local amount = ShopLogic.priceText(line.Amount)
		local text
		if line.Kind == "Gold" or line.Kind == "Gems" then
			text = `{amount} {line.Kind}`
		elseif line.Kind == "Xp" then
			text = `{amount} XP`
		elseif line.Kind == "Die" then
			text = `{amount} {nameOf(catalog, line)} Die`
		else
			local name = nameOf(catalog, line)
			if line.Amount ~= 1 and string.sub(name, -1) ~= "s" then
				name ..= "s" -- 3 Mythic Tablets
			end
			text = `{amount} {name}`
		end
		table.insert(out, {
			Icon = BULLET_ICON[line.Kind] or "Chest",
			Text = text,
			DieId = if line.Kind == "Die" then line.Id else nil,
			ArtKey = if line.Kind == "Item" and string.sub(tostring(line.Id), 1, 6) == "Tablet" then line.Id else nil,
		})
	end
	if offer.RollPotion then
		table.insert(out, { Icon = "RollPotion", Text = `{offer.RollPotion // 60} min Roll Potion` })
	end
	if offer.RandomDie then
		table.insert(out, { Icon = "Dice3", Text = `1 Random {offer.RandomDie} Die`, RandomRarity = offer.RandomDie })
	end
	return out
end

-- Card text of a potion or a first-buy gem pack: what it does, or the time left while a potion runs (client clock vs
-- the server's os.time).
local function descOf(offer: any, data: any): string?
	local seconds, untilAt, what = offer.RollPotion, data.RollPotionUntil, "Legendary+ luck"
	if offer.TabletPotion then
		seconds, untilAt, what = offer.TabletPotion, data.TabletPotionUntil, "tablet drops"
	end
	if seconds == nil then
		return if offer.FirstBonus and (data.Bought[offer.Id] or 0) == 0 then "FIRST BUY:\nDOUBLE GEMS" else nil
	end
	local left = untilAt - os.time()
	if left > 0 then
		return `x1.5 {what} ACTIVE\n{math.ceil(left / 60)} min left`
	end
	return `x1.5 {what}\nfor {seconds // 60} min`
end

-- One View item for an offer: price + currency, art, and the button state (Label replaces the price when set).
local function item(offer: any, data: any, withBullets: boolean?): any
	local status = ShopLogic.status(offer, data)
	local art, pile = ART[offer.Id] or "GemBag", nil
	for _, line in offer.Rewards do -- a tablet offer shows its tablet; a pack of several is a pile
		if line.Kind == "Item" and type(line.Id) == "string" and string.sub(line.Id, 1, 6) == "Tablet" then
			art, pile = line.Id, if line.Amount > 1 then line.Amount else nil
			break
		end
	end
	return {
		Id = offer.Id,
		Name = offer.Name,
		Price = offer.Price,
		Currency = offer.Currency,
		Art = art,
		Pile = pile,
		Extra = if offer.RandomDie then "RandomDie" .. offer.RandomDie else nil, -- a bundle's second hero sprite (View ART key)
		RandomPool = if offer.RandomDie then randomPool(data.Catalog, offer) else nil, -- { {Id, Name} } for the odds popup
		Desc = descOf(offer, data),
		Label = LABEL[status],
		Enabled = status == "Ready",
		Bullets = if withBullets then bullets(data.Catalog, offer) else nil,
	}
end

-- The VIP game pass card (Id "VipPass"): Robux price, or "Owned" once the pass is held.
function ShopLogic.vipItem(data: any): any
	local vip = data.Vip
	local offer = vip.Offer
	return {
		Id = ShopLogic.VIP_ID,
		Name = "VIP",
		Price = if offer then offer.Robux else 0,
		Currency = "Robux",
		Art = "VipPass",
		Desc = `{if offer then offer.Pct else 10}% off every\nroll, forever`,
		Label = if vip.Owned then "Owned" else nil,
		Enabled = not vip.Owned,
	}
end

function ShopLogic.sections(data: any): { Section }
	if data == nil then
		return { { Kind = "Loading", Heading = "Loading shop…" } }
	end
	local sections: { Section } = {}
	for _, offer in data.Offers do
		local heading = HEROES[offer.Id]
		if heading then
			table.insert(sections, { Kind = "Hero", Heading = heading, Items = { item(offer, data, true) } })
		end
	end
	for _, tab in TABS do
		local cards = {}
		for _, offer in data.Offers do
			if offer.Tab == tab[1] and not HEROES[offer.Id] then
				table.insert(cards, item(offer, data))
			end
		end
		if #cards > 0 then
			table.insert(sections, { Kind = "Cards", Heading = tab[2], Items = cards })
		end
	end
	local vip = data.Vip
	if vip.Owned or vip.Offer then
		table.insert(sections, { Kind = "Cards", Heading = "GAMEPASSES", Items = { ShopLogic.vipItem(data) } })
	else
		table.insert(sections, { Kind = "Soon", Heading = "GAMEPASSES" })
	end
	return sections
end

local function data_vip(data: any): string
	return `{data.Vip.Owned}:{data.Vip.Offer ~= nil}`
end

-- Changes whenever a render would look different (offers' states and their prices): the controller redraws only then.
function ShopLogic.key(data: any?): string
	if data == nil then
		return "-"
	end
	local parts = {}
	for _, offer in data.Offers do
		table.insert(parts, `{offer.Id}:{ShopLogic.status(offer, data)}`)
	end
	table.insert(parts, `vip:{data_vip(data)}`)
	table.insert(parts, `potions:{data.RollPotionUntil}:{data.TabletPotionUntil}`)
	return table.concat(parts, "|")
end

-- One flight at a time: begin() is true once until finish().
function ShopLogic.guard(): { begin: () -> boolean, finish: () -> () }
	local busy = false
	return {
		begin = function()
			if busy then
				return false
			end
			busy = true
			return true
		end,
		finish = function()
			busy = false
		end,
	}
end

return ShopLogic
