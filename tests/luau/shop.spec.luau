-- Shop menu logic: price text, sections per tab from a Catalog, button states, press decisions, single-flight guard.

local Shop = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Shop
local ShopLogic = require(Shop.ShopLogic)
local Server = game:GetService("ServerScriptService").Server
local Catalog = require(Server.Rules.Catalog)

-- Gives every Robux offer a developer product (only the gem packs have one in the config so far).
local function withProducts(offers)
	for _, o in offers do
		if o.Currency == "Robux" then
			o.ProductId, o.Available = 4242, true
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
		"STARTER PACK|LEGENDARY BUNDLE|GEMS|GOLD|DICE TABLETS|BOOSTS|GAMEPASSES|SHARDS",
		"one page, in order"
	)
	local hero = (section(s, "STARTER PACK").Items :: { any })[1]
	expect(hero.Id == "Starter" and hero.Price == 399 and hero.Currency == "Robux", "hero offer")
	local text = {}
	for _, b in hero.Bullets do
		table.insert(text, b.Icon .. ":" .. b.Text)
	end
	expectEq(table.concat(text, "|"), "Coin:2,000 Gold|Gem:1,200 Gems|Dice3:1 Frost Die", "bullets from the Catalog")
	local leg = (section(s, "LEGENDARY BUNDLE").Items :: { any })[1]
	expect(leg.Id == "LegBundle" and leg.Price == 499 and leg.Currency == "Robux", "Legendary bundle offer")
	text = {}
	for _, b in leg.Bullets do
		table.insert(text, b.Icon .. ":" .. b.Text)
	end
	expectEq(table.concat(text, "|"), "Chest:1 Legendary Tablet|Dice3:1 Random Legendary Die", "tablet and random die")
end)

test("one page contains every pack, the Luck Potion text and upcoming features", function()
	local s = ShopLogic.sections(data(0, 0))
	expectEq(ids(section(s, "GEMS")), "Gems400:99,Gems1200:249,Gems3500:699,Gems8000:1499", "gem packs and Robux prices")
	expectEq(ids(section(s, "GOLD")), "Gold5k:49,Gold20k:179,Gold60k:499", "gold packs")
	expectEq(
		ids(section(s, "DICE TABLETS")),
		"TabCommon10:100,TabRare10:49,TabEpic5:149,TabLeg1:149",
		"tablet packs"
	)
	local boosts = section(s, "BOOSTS").Items :: { any }
	expectEq(ids(section(s, "BOOSTS")), "Luck1:49,Luck5:199", "potions")
	expectEq(boosts[1].Desc, "x1.5 Legendary+ luck\nfor 30 min", "potion text")
	expect(section(s, "GAMEPASSES").Kind == "Soon" and section(s, "SHARDS").Kind == "Soon", "upcoming sections")
end)

test("Luck Potion card shows the time left while one runs", function()
	local d = data(0, 0)
	d.LuckUntil = os.time() + 600
	local card = (section(ShopLogic.sections(d), "BOOSTS").Items :: { any })[1]
	expect(string.find(card.Desc, "ACTIVE", 1, true) ~= nil and string.find(card.Desc, "10 min", 1, true) ~= nil, "active text")
	expect(card.Enabled == false, "no product yet: still off")
	local live = data(0, 0, nil, withProducts)
	live.LuckUntil = os.time() + 600
	expect(((section(ShopLogic.sections(live), "BOOSTS").Items :: { any })[1]).Enabled, "a potion can be bought again to stack")
	expect(ShopLogic.key(live) ~= ShopLogic.key(data(0, 0, nil, withProducts)), "the key changes when luck starts")
end)

test("the page shows a loading state before the Catalog arrives", function()
	expectEq(ShopLogic.data(nil, nil, nil), nil, "no data")
	expectEq(ShopLogic.data({}, nil, nil), nil, "a Catalog without Shop")
	local sections = ShopLogic.sections(nil)
	expect(#sections == 1 and sections[1].Kind == "Loading", "loading state")
end)

test("button state: Robux offers without a product say Not available yet and are off", function()
	local s = ShopLogic.sections(data(0, 0))
	for _, item in section(s, "GOLD").Items :: { any } do
		expect(item.Label == "Not available yet" and item.Enabled == false, item.Id)
	end
	local hero = (section(s, "STARTER PACK").Items :: { any })[1]
	expect(hero.Label == "Not available yet" and hero.Enabled == false, "Starter")
	local pack = find(section(ShopLogic.sections(data(0, 0)), "GEMS").Items :: { any }, "Gems400")
	expect(pack.Label == nil and pack.Enabled == true, "a gem pack with its created product is on")
end)

test("button state: a Robux offer with a product is on; Owned once the limit is reached", function()
	local d = data(0, 0, nil, withProducts)
	local hero = (section(ShopLogic.sections(d), "STARTER PACK").Items :: { any })[1]
	expect(hero.Label == nil and hero.Enabled == true, "Starter ready")
	local owned = data(0, 0, { { Id = "Starter", Count = 1 } }, withProducts)
	local o = ShopLogic.sections(owned)
	local h2 = (section(o, "STARTER PACK").Items :: { any })[1]
	expect(h2.Label == "Owned" and h2.Enabled == false, "Starter owned")
	local pack = find(section(o, "GEMS").Items :: { any }, "Gems400")
	expect(pack.Label == nil and pack.Enabled == true, "an unlimited pack stays on")
end)

test("button state: a Gems offer is on only when the balance covers the price", function()
	local function cards(gold, gems)
		return section(ShopLogic.sections(data(gold, gems)), "DICE TABLETS").Items :: { any }
	end
	expect(find(cards(0, 100), "TabCommon10").Enabled, "exact balance")
	local c = cards(0, 99)
	expect(not find(c, "TabCommon10").Enabled, "one short")
	expect(find(c, "TabCommon10").Label == nil, "an unaffordable offer still shows its price")
	local unknown = ShopLogic.sections(ShopLogic.data(Catalog.Build(), nil, nil))
	expect(not find(section(unknown, "DICE TABLETS").Items :: { any }, "TabCommon10").Enabled, "no balance known: off")
end)

test("press: toast, Buy or Prompt", function()
	local d = data(0, 100)
	local function press(id, dd)
		return ShopLogic.press(ShopLogic.offer(dd or d, id), dd or d)
	end
	local action, arg = press("TabCommon10")
	expect(action == "Buy" and arg == nil, "an affordable Gems offer buys")
	action, arg = press("TabCommon10", data(0, 99))
	expect(action == "Toast" and arg == "Not enough Gems", "short of Gems")
	action, arg = press("Starter")
	expect(action == "Toast" and arg == "Not available yet", "no product: never prompts")
	action, arg = press("Nope")
	expectEq(action, "Toast", "unknown offer")
	local live = data(0, 0, { { Id = "Starter", Count = 0 } }, withProducts)
	action, arg = press("Starter", live)
	expect(action == "Prompt" and arg == 4242, "an available Robux offer prompts its product")
	local bought = data(0, 0, { { Id = "Starter", Count = 1 } }, withProducts)
	action, arg = press("Starter", bought)
	expect(action == "Toast" and arg == "Already owned", "owned: no prompt")
end)

test("key changes only with a visible change", function()
	local a = ShopLogic.key(data(300, 100))
	expectEq(ShopLogic.key(data(300, 100)), a, "same inputs")
	expectEq(ShopLogic.key(data(301, 101)), a, "balances that change no state")
	expect(ShopLogic.key(data(0, 99)) ~= a, "Gems crossing a price")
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
	expectEq(card.Desc, "10% off every\nroll, forever", "perk text")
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
