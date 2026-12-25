-- Shop menu logic: price text, sections per tab from a Catalog, button states, press decisions, single-flight guard.

local Shop = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Shop
local ShopLogic = require(Shop.ShopLogic)
local Server = game:GetService("ServerScriptService").Server
local Catalog = require(Server.Rules.Catalog)

-- Gives every Robux offer the same developer product id (the config has distinct real ones).
local function withProducts(offers)
	for _, o in offers do
		if o.Currency == "Robux" then
			o.ProductId, o.Available = 4242, true
		end
	end
end

-- Takes every developer product away again, to show an offer that is not for sale.
local function noProducts(offers)
	for _, o in offers do
		o.ProductId, o.Available = nil, o.Currency ~= "Robux"
	end
end

-- The Common shard pack is a Robux offer now; the Gems / Gold button logic is still covered by turning it back into a Gems one.
local function asGems(offers)
	for _, o in offers do
		if o.Id == "TabCommon10" then
			o.Currency, o.Price, o.ProductId, o.Available = "Gems", 100, nil, true
		end
	end
end

local function data(gold, gems, purchases, mutate)
	local catalog = Catalog.Build()
	if mutate then
		mutate(catalog.Shop.Offers)
	end
	return ShopLogic.data(
		catalog,
		{ Gems = gems, Purchases = purchases or { { Id = "Starter", Count = 0 } } },
		{ Gold = gold }
	)
end

local function find(items, id)
	for _, item in items do
		if item.Id == id then
			return item
		end
	end
	return nil
end

test("priceText", function()
	for n, want in
		{ [99] = "99", [399] = "399", [1200] = "1,200", [3500] = "3,500", [1000000] = "1,000,000", [0] = "0" }
	do
		expectEq(ShopLogic.priceText(n), want, tostring(n))
	end
	expectEq(ShopLogic.priceText(1234.9), "1,234", "float floors")
	expectEq(ShopLogic.priceText(-5), "0", "never negative")
end)

local function section(sections, heading)
	for _, sec in sections do
		if sec.Heading == heading then
			return sec
		end
	end
	error("no section " .. heading)
end

local function ids(sec)
	local out = {}
	for _, item in sec.Items :: { any } do
		table.insert(out, item.Id .. ":" .. item.Price)
	end
	return table.concat(out, ",")
end

test("sections: two bundle heroes with their real contents, then a card section per tab", function()
	local s = ShopLogic.sections(data(1000, 100))
	local order = {}
	for _, sec in s do
		table.insert(order, sec.Heading)
	end
	expectEq(
		table.concat(order, "|"),
		"STARTER PACK|SHIBUYA BUNDLE|CULLING BUNDLE|MYTHIC BUNDLE|GAMEPASSES|TRAIT CRYSTALS|GEMS|GOLD|DICE SHARDS|BOOSTS",
		"one page, in order"
	)
	local hero = (section(s, "STARTER PACK").Items :: { any })[1]
	expect(hero.Id == "Starter" and hero.Price == 99 and hero.Currency == "Robux", "hero offer")
	local text = {}
	for _, b in hero.Bullets do
		table.insert(text, b.Icon .. ":" .. b.Text)
	end
	expectEq(
		table.concat(text, "|"),
		"Coin:15k Gold|Gem:10k Gems|Crystal:25 Trait Crystals|RollPotion:30 min Roll Potion|Chest:3 Legendary Shards|Dice3:1 Random Legendary Die",
		"bullets from the Catalog"
	)
	local leg = (section(s, "MYTHIC BUNDLE").Items :: { any })[1]
	expect(leg.Id == "MythBundle" and leg.Price == 499 and leg.Currency == "Robux", "Mythic bundle offer")
	text = {}
	for _, b in leg.Bullets do
		table.insert(text, b.Icon .. ":" .. b.Text)
	end
	expectEq(
		table.concat(text, "|"),
		"Coin:40k Gold|Gem:25k Gems|Crystal:25 Trait Crystals|Chest:3 Mythic Shards|Dice3:1 Random Mythic Die",
		"shard and random die"
	)
	local raid = (section(s, "SHIBUYA BUNDLE").Items :: { any })[1]
	text = {}
	for _, b in raid.Bullets do
		table.insert(text, `{b.Icon}:{b.Text}:{b.Rarity}`)
	end
	expectEq(
		table.concat(text, "|"),
		"Gem:25k Gems:Epic|Crystal:25 Trait Crystals:Epic|RaidToken:100 Raid Tokens:Rare|Chest:10 Hex Embers:Epic|Chest:4 Spotted Wraps:Mythic|Dice3:1 Sevensplit Die:Mythic",
		"raid bundle"
	)
	expect(
		raid.Art == "ShibuyaArt" and raid.RandomPool == nil and #raid.Bullets <= ShopLogic.HERO_SLOTS,
		"its picture, nothing random, one line"
	)
	expectEq(raid.Value, "+586% VALUE", "its die counts as a shard of its rarity")
end)

test("value tags: a bundle counts everything in it, the base pack has none, bigger packs read a percent", function()
	local s = ShopLogic.sections(data(0, 0))
	expectEq((section(s, "STARTER PACK").Items :: { any })[1].Value, "+1895% VALUE", "starter, Roll Potion included")
	local packs = section(s, "GEMS").Items :: { any }
	expectEq(find(packs, "Gems400").Value, nil, "base pack")
	local big = find(packs, "Gems8000").Value
	expect(type(big) == "string" and string.find(big, "VALUE") ~= nil, "a bigger pack carries a value tag")
	expectEq(
		(section(s, "MYTHIC BUNDLE").Items :: { any })[1].Value,
		"+2566% VALUE",
		"everything in it at the shop's own prices"
	)
end)

test("one page contains every pack, the Roll Potion text and upcoming features", function()
	local s = ShopLogic.sections(data(0, 0))
	expectEq(
		ids(section(s, "GEMS")),
		"Gems400:49,Gems1200:65,Gems3500:119,Gems8000:195,Gems16000:599",
		"gem packs and Robux prices"
	)
	expectEq(ids(section(s, "GOLD")), "Gold5k:49,Gold20k:179,Gold60k:499", "gold packs")
	expectEq(
		ids(section(s, "DICE SHARDS")),
		"TabCommon10:49,TabRare10:99,TabEpic5:149,TabLeg1:299,TabMyth1:2999,TabSecret1:24999",
		"shard packs"
	)
	local boosts = section(s, "BOOSTS").Items :: { any }
	expectEq(ids(section(s, "BOOSTS")), "TabPot1:49,TabPot5:199,RollPot1:49,RollPot5:199", "potions")
	expectEq(find(boosts, "RollPot1").Desc, "x1.5 Legendary+ luck\nfor 30 min", "roll potion text")
	expectEq(find(boosts, "TabPot1").Desc, "x1.5 shard drops\nfor 30 min", "shard potion text")
	expect(section(s, "GAMEPASSES").Kind == "Soon", "upcoming sections")
	for _, sec in s do
		expect(sec.Heading ~= "SHARDS", "no Shards section")
	end
end)

test("Roll Potion card shows the time left while one runs", function()
	local d = data(0, 0)
	d.RollPotionUntil = os.time() + 600
	local card = find(section(ShopLogic.sections(d), "BOOSTS").Items :: { any }, "RollPot1")
	expect(
		string.find(card.Desc, "ACTIVE", 1, true) ~= nil and string.find(card.Desc, "10 min", 1, true) ~= nil,
		"active text"
	)
	local live = data(0, 0, nil, withProducts)
	live.RollPotionUntil = os.time() + 600
	expect(
		find(section(ShopLogic.sections(live), "BOOSTS").Items :: { any }, "RollPot1").Enabled,
		"a potion can be bought again to stack"
	)
	expect(ShopLogic.key(live) ~= ShopLogic.key(data(0, 0, nil, withProducts)), "the key changes when luck starts")
end)

test("the page shows a loading state before the Catalog arrives", function()
	expectEq(ShopLogic.data(nil, nil, nil), nil, "no data")
	expectEq(ShopLogic.data({}, nil, nil), nil, "a Catalog without Shop")
	local sections = ShopLogic.sections(nil)
	expect(#sections == 1 and sections[1].Kind == "Loading", "loading state")
end)

test("button state: Robux offers without a product say Not available yet and are off", function()
	local s = ShopLogic.sections(data(0, 0, nil, noProducts))
	for _, item in section(s, "GOLD").Items :: { any } do
		expect(item.Label == "Not available yet" and item.Enabled == false, item.Id)
	end
	local hero = (section(s, "STARTER PACK").Items :: { any })[1]
	expect(hero.Label == "Not available yet" and hero.Enabled == false, "Starter")
	local pack = find(section(ShopLogic.sections(data(0, 0)), "GEMS").Items :: { any }, "Gems400")
	expect(pack.Label == nil and pack.Enabled == true, "a gem pack with its created product is on")
end)

test("button state: a Robux offer with a product is on; a bundle leaves the shop once its limit is reached", function()
	local d = data(0, 0, nil, withProducts)
	local hero = (section(ShopLogic.sections(d), "STARTER PACK").Items :: { any })[1]
	expect(hero.Label == nil and hero.Enabled == true, "Starter ready")
	local owned = data(0, 0, { { Id = "Starter", Count = 1 } }, withProducts)
	local o = ShopLogic.sections(owned)
	expect(
		o[1].Heading == "SHIBUYA BUNDLE" and o[1].Title == "BUNDLES",
		"Starter gone, the next bundle takes the title"
	)
	expectEq(hero.Left, "1/1 LEFT", "Starter limit")
	expectEq((o[1].Items :: { any })[1].Left, "3/3 LEFT", "Shibuya limit")
	local function mythic(count)
		return data(0, 0, {
			{ Id = "Starter", Count = 1 },
			{ Id = "ShibuyaBundle", Count = 3 },
			{ Id = "CullingBundle", Count = 3 },
			{ Id = "MythBundle", Count = count },
		}, withProducts)
	end
	expectEq((ShopLogic.sections(mythic(2))[1].Items :: { any })[1].Left, "1/3 LEFT", "two bought")
	expect(ShopLogic.key(mythic(1)) ~= ShopLogic.key(mythic(2)), "each purchase redraws the count")
	expectEq(ShopLogic.sections(mythic(3))[1].Heading, "GAMEPASSES", "no bundle left")
	local pack = find(section(o, "GEMS").Items :: { any }, "Gems400")
	expect(pack.Label == nil and pack.Enabled == true, "an unlimited pack stays on")
end)

test("button state: a Gems offer is on only when the balance covers the price", function()
	local function cards(gold, gems)
		return section(ShopLogic.sections(data(gold, gems, nil, asGems)), "DICE SHARDS").Items :: { any }
	end
	expect(find(cards(0, 100), "TabCommon10").Enabled, "exact balance")
	local c = cards(0, 99)
	expect(not find(c, "TabCommon10").Enabled, "one short")
	expect(find(c, "TabCommon10").Label == nil, "an unaffordable offer still shows its price")
	local unknownCatalog = Catalog.Build()
	asGems(unknownCatalog.Shop.Offers)
	local unknown = ShopLogic.sections(ShopLogic.data(unknownCatalog, nil, nil))
	expect(not find(section(unknown, "DICE SHARDS").Items :: { any }, "TabCommon10").Enabled, "no balance known: off")
end)

test("press: toast, Buy or Prompt", function()
	local d = data(0, 100, nil, asGems)
	local function press(id, dd)
		return ShopLogic.press(ShopLogic.offer(dd or d, id), dd or d)
	end
	local action, arg = press("TabCommon10")
	expect(action == "Buy" and arg == nil, "an affordable Gems offer buys")
	action, arg = press("TabCommon10", data(0, 99, nil, asGems))
	expect(action == "Toast" and arg == "Not enough Gems", "short of Gems")
	action, arg = press("Starter", data(0, 100, nil, noProducts))
	expect(action == "Toast" and arg == "Not available yet", "no product: never prompts")
	action, arg = press("Nope")
	expectEq(action, "Toast", "unknown offer")
	local live = data(0, 0, { { Id = "Starter", Count = 0 } }, withProducts)
	action, arg = press("Starter", live)
	expect(action == "Prompt" and arg == 4242, "an available Robux offer prompts its product")
	local bought = data(0, 0, { { Id = "Starter", Count = 1 } }, withProducts)
	action, arg = press("Starter", bought)
	expect(action == "Toast" and arg == "Already purchased", "owned: no prompt")
end)

test("key changes only with a visible change", function()
	local a = ShopLogic.key(data(300, 100, nil, asGems))
	expectEq(ShopLogic.key(data(300, 100, nil, asGems)), a, "same inputs")
	expectEq(ShopLogic.key(data(301, 101, nil, asGems)), a, "balances that change no state")
	expect(ShopLogic.key(data(0, 99, nil, asGems)) ~= a, "Gems crossing a price")
	expectEq(ShopLogic.key(nil), "-", "no data")
end)

test("guard", function()
	local g = ShopLogic.guard()
	expectEq(g.begin(), true, "first begin")
	expectEq(g.begin(), false, "second begin")
	g.finish()
	expectEq(g.begin(), true, "after finish")
end)

test("GAMEPASSES: the VIP card shows its Robux price, then Owned; no offer and not owned keeps Coming soon", function()
	local function gamepasses(meta)
		local d = ShopLogic.data(Catalog.Build(), meta, { Gold = 0 })
		for _, sec in ShopLogic.sections(d) do
			if sec.Heading == "GAMEPASSES" then
				return sec, d
			end
		end
		error("no GAMEPASSES section")
	end
	local soon = gamepasses({ Gems = 0, Purchases = {} })
	expectEq(soon.Kind, "Soon", "no pass configured")
	local sale, d = gamepasses({
		Gems = 0,
		Purchases = {},
		RollDiscountPct = 0,
		VipOffer = { PassId = 7, Robux = 299, Pct = 10 },
	})
	local card = sale.Items[1]
	expect(sale.Kind == "Cards" and card.Id == ShopLogic.VIP_ID and card.Name == "VIP", "a VIP card")
	expect(card.Price == 299 and card.Currency == "Robux" and card.Enabled and card.Label == nil, "299 Robux, buyable")
	expectEq(card.Desc, "10% off rolls\nGain +10% more gems", "perk text")
	expectEq(d.Vip.Offer.PassId, 7, "the press reads the pass id")
	local owned = gamepasses({ Gems = 0, Purchases = {}, RollDiscountPct = 10 })
	local o = owned.Items[1]
	expect(o.Label == "Owned" and not o.Enabled, "Owned once the discount is held")
	expect(
		ShopLogic.key(ShopLogic.data(Catalog.Build(), { Purchases = {}, RollDiscountPct = 10 }, {}))
			~= ShopLogic.key(ShopLogic.data(Catalog.Build(), { Purchases = {}, RollDiscountPct = 0 }, {})),
		"the key changes when VIP is bought"
	)
end)

test("GAMEPASSES: Display All sells for its price, then reads Owned and redraws the shop", function()
	local function at(meta)
		meta.Purchases = {}
		local d = ShopLogic.data(Catalog.Build(), meta, {})
		return ShopLogic.passItem(d, ShopLogic.DISPLAY_ID), ShopLogic.key(d)
	end
	local sale, before = at({ DisplayAllOffer = { PassId = 9, Robux = 89 } })
	expect(sale.Name == "Display All" and sale.Price == 89 and sale.Enabled, "89 Robux, buyable")
	expectEq(ShopLogic.passKey(ShopLogic.DISPLAY_ID), "DisplayAll", "the press reads the offer")
	local owned, after = at({ DisplayAllOwned = true })
	expect(owned.Label == "Owned" and not owned.Enabled and before ~= after, "Owned, and the shop redraws")
end)

test("GAMEPASSES: 3x Speed sells for its price, then reads Owned and redraws the shop", function()
	local function at(meta)
		meta.Purchases = {}
		local d = ShopLogic.data(Catalog.Build(), meta, {})
		return ShopLogic.passItem(d, ShopLogic.SPEED_ID), ShopLogic.key(d)
	end
	local sale, before = at({ TripleSpeedOffer = { PassId = 9, Robux = 59 } })
	expect(sale.Name == "3x Speed" and sale.Price == 59 and sale.Enabled, "59 Robux, buyable")
	local owned, after = at({ TripleSpeedOwned = true })
	expect(owned.Label == "Owned" and not owned.Enabled and before ~= after, "Owned, and the shop redraws")
end)

test("shard offers show their real shard; a pack of several is a pile; gem packs show no first-buy tag", function()
	local s = ShopLogic.sections(data(0, 0, { { Id = "Starter", Count = 0 }, { Id = "Gems400", Count = 1 } }))
	local tablets = section(s, "DICE SHARDS").Items :: { any }
	local rare, epic, leg = find(tablets, "TabRare10"), find(tablets, "TabEpic5"), find(tablets, "TabLeg1")
	expect(rare.Art == "TabletRare" and rare.Pile == 10, "10 Rare Shards: Rare art, a pile")
	expect(epic.Art == "TabletEpic" and epic.Pile == 5, "5 Epic Shards: a pile")
	expect(leg.Art == "TabletLegendary" and leg.Pile == nil, "one shard: a single image")
	expect(
		find(tablets, "TabMyth1").Art == "TabletMythic" and find(tablets, "TabSecret1").Art == "TabletSecret",
		"Mythic and Secret"
	)
	local bundle = (section(s, "MYTHIC BUNDLE").Items :: { any })[1]
	expect(bundle.Art == "MythArt", "the Mythic Bundle keeps its own hero art, not a shard")
	local gems = section(s, "GEMS").Items :: { any }
	expectEq(find(gems, "Gems1200").Desc, nil, "no first-time bonus")
	expectEq(find(gems, "Gems1200").Struck, nil, "no crossed-out amount")
end)

test("heroHeight: the price row stays below the reward cells at every button height", function()
	for _, fx in { 1, 0.7, 0.5 } do
		for _, btnH in { 54, 60, 110, 140 } do
			local base = if fx < 0.85 then 200 else 252
			local rowW = 1058 * fx - math.floor(base * 0.9)
			local h = ShopLogic.heroHeight(base, rowW, fx, btnH)
			local ch = math.min(108, ShopLogic.heroCell(rowW, fx))
			expect(h >= base, "never shorter than the base")
			expect(h - btnH - 14 >= ShopLogic.HERO_CELL_Y + ch + 10, "no overlap fx " .. fx .. " btn " .. btnH)
		end
	end
	expectEq(ShopLogic.heroHeight(252, 900, 1, 60), 252, "desktop unchanged")
end)
