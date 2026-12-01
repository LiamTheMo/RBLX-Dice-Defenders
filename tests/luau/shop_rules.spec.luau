-- Config/Shop + Rules/Shop: Buy (exact price once, refusals leave the profile deep-equal), the economy rules, and the
-- Marketplace receipt path (exactly once per PurchaseId, a failed save retries without a second grant, the ring).

local Server = game:GetService("ServerScriptService").Server
local Dice = require(Server.Config.Dice)
local Inventory = require(Server.Config.Inventory)
local ShopConfig = require(Server.Config.Shop)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Shop = require(Server.Rules.Shop)

local function profile(gold, gems)
	local p = ProfileSchema.Default()
	p.Gold, p.Gems = gold, gems
	return p
end

-- An injected io whose k-th save returns saves[min(k, #saves)]; the log counts changed / save / warn calls.
local function newIo(saves)
	local log = { changed = 0, saves = 0, warns = 0 }
	local io = {
		changed = function()
			log.changed += 1
		end,
		save = function()
			log.saves += 1
			return saves[math.min(log.saves, #saves)] == true
		end,
		warn = function()
			log.warns += 1
		end,
	}
	return io, log
end

local function refused(p, id, code)
	local before = snap(p)
	local ok, got = Shop.Buy(p, id)
	expect(not ok and got == code, ("%s: %s (got %s)"):format(id, code, tostring(got)))
	expectEq(snap(p), before, id .. " " .. code .. " leaves the profile deep-equal")
end

test("Config/Shop: the offers, each Robux offer's developer product", function()
	local want = {
		Starter = { "Robux", 399 },
		LegBundle = { "Robux", 499 },
		Gems400 = { "Robux", 99 },
		Gems1200 = { "Robux", 249 },
		Gems3500 = { "Robux", 699 },
		Gems8000 = { "Robux", 1499 },
		Gold5k = { "Robux", 49 },
		Gold20k = { "Robux", 179 },
		Gold60k = { "Robux", 499 },
		TabCommon10 = { "Gems", 100 },
		TabRare10 = { "Robux", 49 },
		TabEpic5 = { "Robux", 149 },
		TabLeg1 = { "Robux", 149 },
		TabMyth1 = { "Robux", 349 },
		TabSecret1 = { "Robux", 699 },
		TabPot1 = { "Robux", 49 },
		TabPot5 = { "Robux", 199 },
		DrRestore = { "Robux", 49 },
		RollPot1 = { "Robux", 49 },
		RollPot5 = { "Robux", 199 },
	}
	local created = {
		Starter = 3738128753,
		LegBundle = 3738128771,
		Gems400 = 3738121902,
		Gems1200 = 3738121987,
		Gems3500 = 3738122006,
		Gems8000 = 3738122026,
		Gold5k = 3738128920,
		Gold20k = 3738128935,
		Gold60k = 3738128953,
		TabRare10 = 3738128967,
		TabEpic5 = 3738128995,
		TabLeg1 = 3738129094,
		TabMyth1 = 3738129112,
		TabSecret1 = 3738129136,
		TabPot1 = 3738134919,
		TabPot5 = 3738134937,
		DrRestore = 3738134955,
		RollPot1 = 3738129149,
		RollPot5 = 3738129169,
	}
	expectEq(#ShopConfig.Offers, 20, "offer count")
	for _, o in ShopConfig.Offers do
		expect(want[o.Id] and o.Currency == want[o.Id][1] and o.Price == want[o.Id][2], o.Id .. " currency and price")
		expect(#o.Id >= 1 and #o.Id <= 16 and ShopConfig.ById[o.Id] == o, o.Id .. " id")
		expectEq(o.ProductId, created[o.Id], o.Id .. " product id (every Robux offer has one; the Gems offer has none)")
	end
	for id, product in created do
		expect(ShopConfig.ByProduct[product] == ShopConfig.ById[id], id .. " maps from its product")
	end
	local starter = ShopConfig.ById.Starter
	expect(starter.Limit == 1 and starter.Grant.Gems == 1200 and starter.Grant.Gold == 2000, "Starter bundle")
	expect(starter.Grant.Dice.R01 == 1, "Starter grants one R01")
	expect(ShopConfig.ById.Gems3500.Grant.Gems == 3500, "gem pack grants its Gems")
	expect(ShopConfig.ById.Gold20k.Grant.Gold == 20000, "gold pack grants its Gold")
	local leg = ShopConfig.ById.LegBundle
	expect(leg.RandomDie == "Legendary" and leg.Grant.Items.TabletLegendary == 1, "Legendary bundle")
	expect(ShopConfig.ById.RollPot5.RollPotion == 5 * ShopConfig.ById.RollPot1.RollPotion, "5 potions are 5x the time")
end)

test("Shape: a string of 1..16 bytes", function()
	expect(Shop.Shape("a") and Shop.Shape(("x"):rep(16)), "1 and 16 bytes")
	for _, bad in { "", ("x"):rep(17), 5, true, {}, 0 / 0 } do
		expect(not Shop.Shape(bad), "bad " .. tostring(bad))
	end
	expect(not Shop.Shape(nil), "nil")
end)

test("Buy: a currency offer charges the exact price once and grants once", function()
	local p = profile(0, 250)
	local ok = Shop.Buy(p, "TabCommon10")
	expect(ok and p.Gems == 150 and p.Items.TabletCommon == 10, "100 Gems, +10 Common Tablets")
	expect(next(p.Purchases) == nil, "unlimited offers do not count")
	local exact = profile(0, 100)
	expect(Shop.Buy(exact, "TabCommon10") and exact.Gems == 0, "exactly the price is enough")
end)

test("Buy: UnknownOffer, NotAvailable, Insufficient and Overflow leave the profile deep-equal", function()
	refused(profile(1000, 1000), "Nope", "UnknownOffer")
	for _, id in { "Starter", "Gems400", "LegBundle", "Gold5k", "RollPot1", "TabLeg1" } do
		refused(profile(1e9, 1e9), id, "NotAvailable") -- Robux offers never go through Buy
	end
	refused(profile(1000, 99), "TabCommon10", "Insufficient")
	local full = profile(0, 1000)
	full.Items.TabletCommon = 1e9
	refused(full, "TabCommon10", "Overflow")
	local corrupt = profile(0, 1000)
	corrupt.Items = nil
	local ok = Shop.Buy(corrupt, "TabCommon10")
	expect(not ok and corrupt.Gems == 1000, "a corrupt stored table refuses and does not charge")
end)

test("economy: a currency offer never turns into more of a currency; only Robux offers grant Gold or Gems", function()
	for _, o in ShopConfig.Offers do
		if o.Currency ~= "Robux" then
			expect(o.Grant.Gems == nil and o.Grant.Gold == nil, o.Id .. " never turns Gold or Gems into Gold or Gems")
			for id, n in o.Grant.Items or {} do
				local sell = Inventory.Items[id].Sell or 0
				expect(sell * n < o.Price, ("%s: selling %d x %s stays below %d"):format(o.Id, n, id, o.Price))
			end
		end
	end
end)

test("RandomDie: the Legendary bundle grants its tablet and one Legendary die, chosen by the server Rng", function()
	local bundle = ShopConfig.ById.LegBundle
	local seen = {}
	for seed = 1, 40 do
		Shop.Rng = Random.new(seed)
		local p = profile(0, 0)
		local io = newIo({ true })
		expectEq(Shop.Process(p, bundle, "r" .. seed, io), "PurchaseGranted", "granted")
		expectEq(p.Items.TabletLegendary, 1, "one Legendary Tablet")
		local got, count = nil, 0
		for id, entry in p.Dice do
			if Dice.Types[id].rarity == "Legendary" then
				got, count = id, count + 1
			end
		end
		expectEq(count, 1, "exactly one Legendary die")
		seen[got] = true
	end
	Shop.Rng = Random.new()
	local kinds = 0
	for _ in seen do
		kinds += 1
	end
	expect(kinds > 1, "more than one Legendary can come up")
end)

test("RollPotion: a potion sets RollPotionUntil from now and a second one stacks on what is left", function()
	local now = 1_000_000
	Shop.Now = function()
		return now
	end
	local p = profile(0, 0)
	local io = newIo({ true })
	local potion = ShopConfig.ById.RollPot1
	Shop.Process(p, potion, "l1", io)
	expectEq(p.RollPotionUntil, now + 1800, "30 minutes from now")
	now += 600
	Shop.Process(p, potion, "l2", io)
	expectEq(p.RollPotionUntil, 1_000_000 + 3600, "stacked on the time left")
	now += 10_000 -- expired
	Shop.Process(p, ShopConfig.ById.RollPot5, "l3", io)
	expectEq(p.RollPotionUntil, now + 9000, "an expired potion restarts from now")
	Shop.Now = os.time
end)

test("receipts: a new PurchaseId grants once; the same id twice grants once", function()
	local starter = ShopConfig.ById.Starter
	local p = profile(0, 0)
	local io, log = newIo({ true })
	expectEq(Shop.Process(p, starter, "r1", io), "PurchaseGranted", "first")
	expect(p.Gems == 1200 and p.Gold == 2000 and p.Dice.R01 ~= nil, "bundle granted")
	expect(p.Purchases.Starter == 1 and p.Receipts[1] == "r1", "counted and recorded")
	expectEq(Shop.Process(p, starter, "r1", io), "PurchaseGranted", "the retry")
	expect(p.Gems == 1200 and p.Gold == 2000 and p.Purchases.Starter == 1 and #p.Receipts == 1, "no second grant")
	expectEq(log.changed, 1, "changed once")
	local packs = profile(0, 0)
	expect(
		Shop.Process(packs, ShopConfig.ById.Gems400, "a", io) == "PurchaseGranted"
			and Shop.Process(packs, ShopConfig.ById.Gems400, "b", io) == "PurchaseGranted"
			and packs.Gems == 1200,
		"two distinct purchases of an unlimited pack both pay (the first one doubled: 800 + 400)"
	)
end)

test("receipts: a second paid Starter receipt still grants (the player was charged); each id pays once", function()
	local starter = ShopConfig.ById.Starter
	local p = profile(0, 0)
	local io = newIo({ true })
	Shop.Process(p, starter, "r1", io)
	expectEq(Shop.Process(p, starter, "r2", io), "PurchaseGranted", "second receipt granted")
	expect(p.Gems == 2400 and p.Gold == 4000, "paid for each receipt")
	expectEq(p.Purchases.Starter, 1, "the counter stays within 0..Limit, so the save stays valid")
	expectEq(Shop.Process(p, starter, "r2", io), "PurchaseGranted", "its retry finds the id")
	expect(#p.Receipts == 2 and p.Gems == 2400, "still once per id")
	local ok, code = Shop.Buy(p, "Starter")
	expect(not ok and code == "NotAvailable", "Robux offers never go through Buy")
end)

test("receipts: a failed save is NotProcessedYet and the retry does not grant again", function()
	local pack = ShopConfig.ById.Gems1200
	local p = profile(0, 0)
	local io, log = newIo({ false, true })
	expectEq(Shop.Process(p, pack, "r1", io), "NotProcessedYet", "save failed")
	expect(p.Gems == 2400, "the grant (doubled, first buy) is on the profile, so an autosave cannot lose it")
	expectEq(Shop.Process(p, pack, "r1", io), "PurchaseGranted", "retry saves")
	expect(p.Gems == 2400 and #p.Receipts == 1, "granted exactly once")
	expectEq(log.saves, 2, "saved on each attempt")
	expectEq(log.changed, 1, "changed on the grant only")
end)

test("receipts: bad PurchaseIds, an ungrantable bundle and unknown products are NotProcessedYet", function()
	local pack = ShopConfig.ById.Gems400
	local p = profile(0, 0)
	local io = newIo({ true })
	for _, bad in { "", ("x"):rep(65), 5, true, {} } do
		expectEq(Shop.Process(p, pack, bad, io), "NotProcessedYet", "bad id " .. tostring(bad))
	end
	expect(p.Gems == 0 and #p.Receipts == 0, "nothing granted")
	local full = profile(0, 1e9)
	expectEq(Shop.Process(full, pack, "r1", io), "NotProcessedYet", "Overflow")
	expect(full.Gems == 1e9 and #full.Receipts == 0, "nothing recorded either")
	for _, product in { 1, 123456, "x", 0 / 0 } do
		expectEq(Shop.ProcessProduct(p, product, "r2", io), "NotProcessedYet", "unknown product " .. tostring(product))
	end
	expect(p.Gems == 0 and #p.Receipts == 0, "an unknown product grants nothing")
end)

test("receipts: the ring keeps the newest 100 and never holds a duplicate", function()
	local pack = ShopConfig.ById.Gems400
	local p = profile(0, 0)
	local io = newIo({ true })
	for n = 1, 250 do
		p.Gems = 0 -- keep the counter far from the cap
		Shop.Process(p, pack, "p" .. n, io)
	end
	expectEq(#p.Receipts, ShopConfig.MaxReceipts, "capped")
	expect(p.Receipts[1] == "p151" and p.Receipts[100] == "p250", "the newest 100, in order")
	p.Gems = 0
	Shop.Process(p, pack, "p250", io)
	expect(p.Gems == 0 and #p.Receipts == 100, "a recent id is not paid again")
	local seen = {}
	for _, id in p.Receipts do
		expect(not seen[id], "unique " .. id)
		seen[id] = true
	end
end)

test("FirstBonus: the first purchase of a gem pack pays double Gems, later ones normal", function()
	local pack = ShopConfig.ById.Gems1200
	expect(
		ShopConfig.ById.Gems400.FirstBonus
			and pack.FirstBonus
			and ShopConfig.ById.Gems3500.FirstBonus
			and ShopConfig.ById.Gems8000.FirstBonus,
		"every gem pack"
	)
	expect(not ShopConfig.ById.Gold5k.FirstBonus, "gold packs are not doubled")
	local p = profile(0, 0)
	local io = newIo({ true })
	Shop.Process(p, pack, "a", io)
	expectEq(p.Gems, 2400, "first: 2 x 1,200")
	expectEq(p.Purchases.Gems1200, 1, "counted")
	Shop.Process(p, pack, "b", io)
	expectEq(p.Gems, 3600, "second: 1,200")
	Shop.Process(p, ShopConfig.ById.Gems400, "c", io)
	expectEq(p.Gems, 4400, "another pack has its own first purchase")
	expectEq(p.Purchases.Gems1200, 1, "the counter stays at 1")
end)

test("TabletPotion: sets TabletPotionUntil from now and stacks, separate from the Roll Potion", function()
	local now = 2_000_000
	Shop.Now = function()
		return now
	end
	local p = profile(0, 0)
	local io = newIo({ true })
	Shop.Process(p, ShopConfig.ById.TabPot1, "t1", io)
	expectEq(p.TabletPotionUntil, now + 1800, "30 minutes")
	expectEq(p.RollPotionUntil, 0, "the Roll Potion is untouched")
	Shop.Process(p, ShopConfig.ById.TabPot5, "t2", io)
	expectEq(p.TabletPotionUntil, now + 1800 + 9000, "stacked")
	Shop.Now = os.time
end)

test("DrRestore: gives back the DR of the last Duel loss once; nothing to restore pays the fallback Gems", function()
	local p = profile(0, 0)
	p.Rating.DR, p.Rating.LostDR, p.Rating.LostDRRunId, p.Rating.LastDuelRunId = 400, 25, 7, 7
	local io = newIo({ true })
	expectEq(Shop.Process(p, ShopConfig.ById.DrRestore, "d1", io), "PurchaseGranted", "granted")
	expect(p.Rating.DR == 425 and p.Rating.LostDR == 0, "DR back, the loss used up")
	expectEq(p.Gems, 0, "no compensation when DR was restored")
	Shop.Process(p, ShopConfig.ById.DrRestore, "d2", io)
	expectEq(p.Rating.DR, 425, "a second receipt with nothing lost changes no DR")
	expectEq(p.Gems, ShopConfig.ById.DrRestore.RestoreFallbackGems, "the charge is compensated in Gems")
	expectEq(ShopConfig.ById.DrRestore.RestoreFallbackGems, 200, "200 Gems")
end)

test("DrRestore: a newer settled match voids the old loss; the player gets the Gems instead", function()
	local p = profile(0, 0)
	p.Rating.DR, p.Rating.LostDR, p.Rating.LostDRRunId, p.Rating.LastDuelRunId = 400, 25, 7, 8
	Shop.Process(p, ShopConfig.ById.DrRestore, "d3", newIo({ true }))
	expect(p.Rating.DR == 400 and p.Rating.LostDR == 25, "no DR restored for a stale loss")
	expectEq(p.Gems, 200, "Gems instead")
end)
