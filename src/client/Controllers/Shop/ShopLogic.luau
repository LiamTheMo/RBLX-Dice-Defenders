--!strict
-- Shop menu logic: pure, no Instances. Turns the server's Catalog.Shop offers plus the Meta / State balances into the View's
-- sections and decides what a price press does. The server checks every purchase again; nothing here sells or grants anything.

local ShopLogic = {}

ShopLogic.VIP_ID = "VipPass" -- View item id of the VIP game pass card (not a Catalog.Shop offer)
ShopLogic.AUTO_ID = "AutoRollPass" -- same for the Auto Roll pass
ShopLogic.DISPLAY_ID = "DisplayAllPass" -- same for the Display All pass
ShopLogic.SPEED_ID = "TripleSpeedPass" -- same for the 3x Speed pass
local PASS_IDS = { ShopLogic.VIP_ID, ShopLogic.AUTO_ID, ShopLogic.DISPLAY_ID, ShopLogic.SPEED_ID } -- in card order
local PASS_KEYS = { -- pass card id -> data key
	[ShopLogic.VIP_ID] = "Vip",
	[ShopLogic.AUTO_ID] = "AutoRoll",
	[ShopLogic.DISPLAY_ID] = "DisplayAll",
	[ShopLogic.SPEED_ID] = "TripleSpeed",
}
local PASS_NAMES = {
	[ShopLogic.VIP_ID] = "VIP",
	[ShopLogic.AUTO_ID] = "Auto Roll",
	[ShopLogic.DISPLAY_ID] = "Display All",
	[ShopLogic.SPEED_ID] = "3x Speed",
}

export type Section = { Kind: string, Heading: string, Items: { any }? }

-- Product art per offer (View ART keys); an offer not listed shows the gem bag.
local ART = {
	Starter = "HeroArt",
	MythBundle = "MythArt",
	ShibuyaBundle = "ShibuyaArt",
	CullingBundle = "CullingArt",
	Gems400 = "Gem",
	Gems1200 = "BundleGemGroup",
	Gems3500 = "BundleGemPouch",
	Gems8000 = "BundleGemBarrel",
	Gems16000 = "BundleGemChest",
	Lapis200 = "BundleLapisGroup",
	Lapis500 = "BundleLapisPouch",
	Lapis1200 = "BundleLapisBarrel",
	Lapis3000 = "BundleLapisChest",
	Gold5k = "Coin",
	Gold20k = "BundleGoldGroup",
	Gold60k = "BundleGoldPouch",
	Crystals10 = "TraitCrystal",
	Crystals50 = "BundleTraitGroup",
	Crystals100 = "BundleTraitPouch",
	Crystals200 = "BundleTraitBarrel",
	Crystals500 = "BundleTraitChest",
	TabRare10 = "Chest",
	TabEpic5 = "Chest",
	TabLeg1 = "Chest",
	TabMyth1 = "Chest",
	TabSecret1 = "Chest",
	TabCommon10 = "Chest",
	RollPot1 = "RollPotion",
	SuperPot1 = "SuperPotion",
}
local HEROES = { -- offers shown as a big bullet-list card
	Starter = "STARTER PACK",
	ShibuyaBundle = "SHIBUYA BUNDLE",
	CullingBundle = "CULLING BUNDLE",
	MythBundle = "MYTHIC BUNDLE",
}
-- Card sections in shop order after the Starter hero: Tab -> heading.
local TABS = {
	{ "Featured", "OFFERS" },
	{ "Crystals", "TRAIT CRYSTALS" },
	{ "Lapis", "LAPIS" }, -- only while the event is open
	{ "Gems", "GEMS" },
	{ "Gold", "GOLD" },
	{ "Tablets", "DICE SHARDS" },
	{ "Boosts", "BOOSTS" },
}
-- Hero bullet icon per Rewards.Lines Kind (View BULLET keys).
local BULLET_ICON = {
	Gems = "Gem",
	Gold = "Coin",
	Die = "Dice3",
	Xp = "Potion",
	Item = "Chest",
	TraitCrystals = "Crystal",
	RaidTokens = "RaidToken",
	Lapis = "Lapis",
}
local CURRENCY_NAME = {
	Gems = "Gems",
	Gold = "Gold",
	Xp = "XP",
	TraitCrystals = "Trait Crystals",
	RaidTokens = "Raid Tokens",
	Lapis = "Lapis",
}
-- A bought one-time offer reads "Purchased"; "Owned" is only for a game pass (the VIP card).
local LABEL = { Owned = "Purchased", Unavailable = "Not available yet", Region = "Not in your region" }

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

-- Amount with a k / M / B suffix and at most 2 decimals: 1200 -> "1.2k", 20000 -> "20k", 1234567 -> "1.23M". Floors; never negative.
local UNITS = { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "k" } }
function ShopLogic.short(n: number): string
	n = math.max(0, math.floor(n))
	for i, unit in UNITS do
		if n >= unit[1] then
			local v = math.floor(n / unit[1] * 100 + 0.5) / 100
			if v >= 1000 and i > 1 then
				return ShopLogic.short(UNITS[i - 1][1]) -- 999,999 rounds up into the next unit
			end
			return (string.gsub(string.gsub(string.format("%.2f", v), "0+$", ""), "%.$", "")) .. unit[2]
		end
	end
	return tostring(n)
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
	local access = if type(snap) == "table" and type(snap.FeatureAccess) == "table" then snap.FeatureAccess else {}
	local offers = {} -- what this player may see
	for _, offer in catalog.Shop.Offers do
		if offer.Lock == nil or access[offer.Lock] == true then
			table.insert(offers, offer)
		end
	end
	local owned = type(meta) == "table" and type(meta.RollDiscountPct) == "number" and meta.RollDiscountPct > 0
	return {
		Vip = { Owned = owned, Offer = if type(meta) == "table" then meta.VipOffer else nil }, -- the VIP game pass (Meta)
		AutoRoll = {
			Owned = type(meta) == "table" and meta.AutoRollOwned == true,
			Offer = if type(meta) == "table" then meta.AutoRollOffer else nil,
		},
		DisplayAll = {
			Owned = type(meta) == "table" and meta.DisplayAllOwned == true,
			Offer = if type(meta) == "table" then meta.DisplayAllOffer else nil,
		},
		TripleSpeed = {
			Owned = type(meta) == "table" and meta.TripleSpeedOwned == true,
			Offer = if type(meta) == "table" then meta.TripleSpeedOffer else nil,
		},
		Catalog = catalog,
		Offers = offers,
		Bought = bought,
		Gold = if type(snap) == "table" then snap.Gold else nil,
		Gems = if type(meta) == "table" then meta.Gems else nil,
		GemBuyAllowed = if type(meta) == "table" then meta.GemBuyAllowed else nil, -- false = region-restricted (server; also false until its answer arrives)
		RollPotionUntil = if type(meta) == "table" and type(meta.RollPotionUntil) == "number"
			then meta.RollPotionUntil
			else 0,
		SuperRollUntil = if type(meta) == "table" and type(meta.SuperRollUntil) == "number"
			then meta.SuperRollUntil
			else 0,
	}
end

-- "Owned" (limit reached), "Unavailable" (Robux offer without a product), "Region" (Gem / random-die offer, restricted region), "Poor" (balance below the price) or "Ready".
function ShopLogic.status(offer: any, data: any): string
	if offer.Limit ~= nil and (data.Bought[offer.Id] or 0) >= offer.Limit then
		return "Owned"
	elseif offer.Currency == "Robux" then
		if offer.Available and offer.PaidRandom and data.GemBuyAllowed == false then
			return "Region" -- Robux for Gems / random dice, in a region that restricts paid random items
		end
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
	elseif status == "Region" then
		return "Toast", "Gem purchases aren't available in your region"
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

-- The rarity a bundle cell is tinted with: a die's own, a shard's (TabletLegendary), else a fixed one per currency.
local function rarityOf(catalog: any, line: any): string
	if line.Kind == "Die" then
		for _, entry in catalog.Dice or {} do
			if entry.Id == line.Id then
				return entry.Rarity or "Common"
			end
		end
	elseif line.Kind == "Item" then
		for _, entry in catalog.Items or {} do
			if entry.Id == line.Id then
				return entry.Rarity or "Rare"
			end
		end
	elseif line.Kind == "Gems" then
		return "Epic"
	elseif line.Kind == "Gold" then
		return "Legendary"
	elseif line.Kind == "TraitCrystals" then
		return "Epic"
	end
	return "Rare"
end

local function bullets(catalog: any, offer: any): { any }
	local out = {}
	for _, line in offer.Rewards do
		local amount = ShopLogic.short(line.Amount)
		local text
		local currency = CURRENCY_NAME[line.Kind]
		if currency then
			text = `{amount} {currency}`
		elseif line.Kind == "Die" then
			text = `{amount} {nameOf(catalog, line)} Die`
		else
			local name = nameOf(catalog, line)
			if line.Amount ~= 1 and string.sub(name, -1) ~= "s" then
				name ..= "s" -- 3 Mythic Shards
			end
			text = `{amount} {name}`
		end
		local cellName = currency or nameOf(catalog, line)
		if line.Kind == "Item" and string.sub(tostring(line.Id), 1, 6) == "Tablet" then
			cellName = `{string.sub(tostring(line.Id), 7)} Shard`
		end
		table.insert(out, {
			Icon = BULLET_ICON[line.Kind] or "Chest",
			Text = text,
			Qty = if currency then amount else `{amount}x`,
			Name = cellName,
			Rarity = rarityOf(catalog, line),
			DieId = if line.Kind == "Die" then line.Id else nil,
			ArtKey = if line.Kind == "Item" then line.Id else nil,
		})
	end
	if offer.RollPotion then
		local at = #out + 1 -- the potion sits before the shards
		for k, bullet in out do
			if bullet.ArtKey then
				at = k
				break
			end
		end
		table.insert(out, at, {
			Icon = "RollPotion",
			Text = `{offer.RollPotion // 60} min Roll Potion`,
			Qty = `{offer.RollPotion // 60}m`,
			Name = "Potion", -- as the Codes menu cell
			Rarity = "Rare",
		})
	end
	if offer.RandomDie then
		table.insert(out, {
			Icon = "Dice3",
			Text = `1 Random {offer.RandomDie} Die`,
			RandomRarity = offer.RandomDie,
			Qty = "1x",
			Name = "Random Die",
			Rarity = offer.RandomDie,
		})
	end
	return out
end

-- Card text of a potion or a first-buy gem pack: what it does, or the time left while a potion runs (client clock vs
-- the server's os.time).
local function descOf(offer: any, data: any): string?
	local seconds, untilAt, what = offer.RollPotion, data.RollPotionUntil, "x1.5 Legendary+ luck"
	if offer.SuperRollPotion then
		seconds, untilAt, what = offer.SuperRollPotion, data.SuperRollUntil, "x2 Legendary+ luck"
	end
	if seconds == nil then
		return if offer.FirstBonus and (data.Bought[offer.Id] or 0) == 0 then "FIRST TIME" else nil
	end
	local left = untilAt - os.time()
	if left > 0 then
		return `{what} ACTIVE\n{math.ceil(left / 60)} min left`
	end
	return `{what}\nfor {seconds // 60} min`
end

-- "+300% VALUE" on a pack: its currency per Robux against the cheapest pack of that currency (the base rate); nil for the base
-- pack, an offer with no currency or less than +5%. A bundle counts everything in it instead (bundleTag).
local VALUE_TABS = { Gems = "Gems", TraitCrystals = "Crystals", Gold = "Gold", Lapis = "Lapis" } -- currency -> the shop tab of its packs
local function amountOf(offer: any, kind: string): number
	local n = 0
	for _, line in offer.Rewards do
		if line.Kind == kind then
			n += line.Amount
		end
	end
	return n
end

-- Robux per unit of a currency at its best (largest-pack) rate, or of one shard at its shop price.
local function unitRobux(data: any, kind: string): number
	local best = 0
	for _, o in data.Offers do
		local n = amountOf(o, kind)
		if o.Tab == VALUE_TABS[kind] and o.Currency == "Robux" and o.Price > 0 and n > 0 then
			best = math.max(best, n / o.Price)
		end
	end
	return if best > 0 then 1 / best else 0
end
local function tabletRobux(data: any, rarity: string): number
	for _, o in data.Offers do
		for _, line in o.Rewards do
			if
				o.Tab == "Tablets"
				and line.Kind == "Item"
				and line.Id == "Tablet" .. rarity
				and o.Currency == "Robux"
			then
				return o.Price / line.Amount
			end
		end
	end
	return 0
end

-- A bundle (several reward lines): everything in it priced at the shop's own rates (currencies at the best pack rate,
-- shards and the random die at the shard price, Roll Potion time at the best potion pack) against the bundle's price.
local function bundleTag(offer: any, data: any): string?
	local worth = 0
	for _, line in offer.Rewards do
		if VALUE_TABS[line.Kind] then
			worth += line.Amount * unitRobux(data, line.Kind)
		elseif line.Kind == "Item" and type(line.Id) == "string" and string.sub(line.Id, 1, 6) == "Tablet" then
			worth += line.Amount * tabletRobux(data, string.sub(line.Id, 7))
		elseif line.Kind == "Die" then -- as a random die of its rarity
			worth += line.Amount * tabletRobux(data, rarityOf(data.Catalog, line))
		end
	end
	if offer.RandomDie then
		worth += tabletRobux(data, offer.RandomDie)
	end
	if offer.RollPotion then
		local perSecond = math.huge -- the best Roll Potion pack rate
		for _, o in data.Offers do
			if o.Tab == "Boosts" and o.RollPotion and o.Currency == "Robux" then
				perSecond = math.min(perSecond, o.Price / o.RollPotion)
			end
		end
		worth += if perSecond < math.huge then offer.RollPotion * perSecond else 0
	end
	local pct = math.floor(worth / offer.Price * 100 - 100 + 0.5)
	return if pct >= 5 then `+{pct}% VALUE` else nil
end

function ShopLogic.valueTag(offer: any, data: any): string?
	if offer.Currency ~= "Robux" or offer.Price <= 0 then
		return nil
	end
	if #offer.Rewards > 1 then
		return bundleTag(offer, data)
	end
	local kind
	for _, k in { "Gems", "TraitCrystals", "Gold", "Lapis" } do -- a bundle with Gems is rated by its Gems
		if amountOf(offer, k) > 0 then
			kind = k
			break
		end
	end
	if kind == nil then
		return nil
	end
	local amount = amountOf(offer, kind)
	local base
	for _, o in data.Offers do
		if
			o.Tab == VALUE_TABS[kind]
			and o.Currency == "Robux"
			and o.Price > 0
			and (base == nil or o.Price < base.Price)
		then
			base = o
		end
	end
	if base == nil or base.Id == offer.Id or amountOf(base, kind) == 0 then
		return nil
	end
	local ratio = (amount / offer.Price) / (amountOf(base, kind) / base.Price)
	local pct = math.floor(ratio * 100 - 100 + 0.5) -- the bonus over the base pack
	return if pct >= 5 then `+{pct}% VALUE` else nil
end

-- One View item for an offer: price + currency, art, and the button state (Label replaces the price when set).
local function item(offer: any, data: any, withBullets: boolean?): any
	local status = ShopLogic.status(offer, data)
	local art, pile = ART[offer.Id] or "GemBag", nil
	for _, line in offer.Rewards do -- a shard offer shows its shard; a pack of several is a pile
		if
			ART[offer.Id] ~= "HeroArt"
			and ART[offer.Id] ~= "MythArt"
			and line.Kind == "Item"
			and type(line.Id) == "string"
			and string.sub(line.Id, 1, 6) == "Tablet"
		then
			art, pile = line.Id, if line.Amount > 1 then line.Amount else nil
			break
		end
	end
	local name, struck = offer.Name, nil
	local only = if #offer.Rewards == 1 then offer.Rewards[1] else nil
	if only and only.Kind == "TraitCrystals" then
		name = `{ShopLogic.short(only.Amount)} Trait Crystals`
	end
	if only and (only.Kind == "Gems" or only.Kind == "Gold" or only.Kind == "Lapis") then -- a currency pack: "1.2k Gems"
		name = `{ShopLogic.short(only.Amount)} {only.Kind}`
		if offer.FirstBonus and (data.Bought[offer.Id] or 0) == 0 then -- the first buy pays double: the real amount over the crossed-out normal one
			name, struck = ShopLogic.short(only.Amount * 2), `{ShopLogic.short(only.Amount)} {only.Kind}`
		end
	end
	return {
		Id = offer.Id,
		Name = name,
		Struck = struck,
		Price = offer.Price,
		Currency = offer.Currency,
		Art = art,
		Pile = pile,
		Extra = if offer.RandomDie then "RandomDie" .. offer.RandomDie else nil, -- a bundle's second hero sprite (View ART key)
		RandomPool = if offer.RandomDie then randomPool(data.Catalog, offer) else nil, -- { {Id, Name} } for the odds popup
		Desc = descOf(offer, data),
		Value = ShopLogic.valueTag(offer, data),
		Label = LABEL[status],
		Enabled = status == "Ready",
		Bullets = if withBullets then bullets(data.Catalog, offer) else nil,
		Left = if offer.Limit then `{offer.Limit - (data.Bought[offer.Id] or 0)}/{offer.Limit} LEFT` else nil, -- purchases left on this account
	}
end

-- A game pass card (a PASS_IDS id, which is also its art key): Robux price, or "Owned" once the pass is held.
function ShopLogic.passItem(data: any, id: string): any
	local pass = data[PASS_KEYS[id]]
	local offer = pass.Offer
	return {
		Id = id,
		Name = PASS_NAMES[id],
		Price = if offer then offer.Robux else 0,
		Currency = "Robux",
		Art = id,
		Desc = if id == ShopLogic.VIP_ID
			then `{if offer then offer.Pct else 10}% off rolls\n+10% gems, VIP title`
			elseif id == ShopLogic.AUTO_ID then "Rolls for you,\nhands-free"
			elseif id == ShopLogic.SPEED_ID then "Play your matches\nat 3x speed"
			else "Show all 5 equipped\ndice in the lobby",
		Label = if pass.Owned then "Owned" else nil,
		Enabled = not pass.Owned,
	}
end

-- The View items of these offer and pass ids, in their order (the Roll menu's shop tiles); one that is not sold is left out.
function ShopLogic.items(data: any, ids: { string }): { any }
	local out = {}
	for _, id in if data then ids else {} do
		local pass, offer = PASS_KEYS[id] and data[PASS_KEYS[id]], ShopLogic.offer(data, id)
		if pass and (pass.Owned or pass.Offer) then
			table.insert(out, ShopLogic.passItem(data, id))
		elseif offer then
			table.insert(out, item(offer, data))
		end
	end
	return out
end

-- The data key of a pass card id (a PASS_KEYS value), or nil for an offer id.
function ShopLogic.passKey(id: any): string?
	return PASS_KEYS[id]
end

-- Every game pass in card order: { Id = card id (also its ShopSprites key), Key = Config/Passes key, Name }.
function ShopLogic.passes(): { { Id: string, Key: string, Name: string } }
	local out = {}
	for i, id in PASS_IDS do
		out[i] = { Id = id, Key = PASS_KEYS[id], Name = PASS_NAMES[id] }
	end
	return out
end

function ShopLogic.sections(data: any): { Section }
	if data == nil then
		return { { Kind = "Loading", Heading = "Loading shop…" } }
	end
	local sections: { Section } = {}
	for _, offer in data.Offers do
		local heading = HEROES[offer.Id]
		if heading and ShopLogic.status(offer, data) ~= "Owned" then -- a used-up bundle is gone; the first card left carries the "BUNDLES" section title
			table.insert(sections, {
				Kind = "Hero",
				Heading = heading,
				Title = if #sections == 0 then "BUNDLES" else nil,
				Items = { item(offer, data, true) },
			})
		end
	end
	local passes = {}
	for _, id in PASS_IDS do
		local pass = data[PASS_KEYS[id]]
		if pass.Owned or pass.Offer then
			table.insert(passes, ShopLogic.passItem(data, id))
		end
	end
	if #passes > 0 then
		table.insert(sections, { Kind = "Cards", Heading = "GAMEPASSES", Items = passes })
	else
		table.insert(sections, { Kind = "Soon", Heading = "GAMEPASSES" })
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
	return sections
end

local function data_vip(data: any): string
	local parts = {}
	for _, id in PASS_IDS do
		local pass = data[PASS_KEYS[id]]
		table.insert(parts, `{pass.Owned}:{pass.Offer ~= nil}`)
	end
	return table.concat(parts, ":")
end

-- Changes whenever a render would look different (offers' states and their prices): the controller redraws only then.
function ShopLogic.key(data: any?): string
	if data == nil then
		return "-"
	end
	local parts = {}
	for _, offer in data.Offers do
		table.insert(parts, `{offer.Id}:{ShopLogic.status(offer, data)}:{data.Bought[offer.Id] or 0}`)
	end
	table.insert(parts, `vip:{data_vip(data)}`)
	table.insert(parts, `potions:{data.RollPotionUntil}:{data.SuperRollUntil}`)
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
