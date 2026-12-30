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
		Starter = { "Robux", 99 },
		MythBundle = { "Robux", 499 },
		ShibuyaBundle = { "Robux", 579 },
		CullingBundle = { "Robux", 579 },
		Gems400 = { "Robux", 49 },
		Gems1200 = { "Robux", 65 },
		Gems3500 = { "Robux", 119 },
		Gems8000 = { "Robux", 195 },
		Gems16000 = { "Robux", 599 },
		Gold5k = { "Robux", 49 },
		Gold20k = { "Robux", 179 },
		Gold60k = { "Robux", 499 },
		TabCommon10 = { "Robux", 25 },
		TabRare10 = { "Robux", 49 },
		TabEpic5 = { "Robux", 79 },
		TabLeg1 = { "Robux", 99 },
		TabMyth1 = { "Robux", 499 },
		TabSecret1 = { "Robux", 4999 },
		TabPot1 = { "Robux", 49 },
		TabPot5 = { "Robux", 199 },
		DrRestore = { "Robux", 25 },
		DoubleRewards = { "Robux", 49 },
		RollPot1 = { "Robux", 49 },
		RollPot5 = { "Robux", 199 },
		SuperPot1 = { "Robux", 99 },
		Lapis200 = { "Robux", 99 },
		Lapis500 = { "Robux", 199 },
		Lapis1200 = { "Robux", 399 },
		Lapis3000 = { "Robux", 799 },
		PassPremium = { "Robux", 499 },
		PassSkip10 = { "Robux", 499 },
		Crystals10 = { "Robux", 599 },
		Crystals50 = { "Robux", 1999 },
		Crystals100 = { "Robux", 2999 },
		Crystals200 = { "Robux", 4799 },
		Crystals500 = { "Robux", 7499 },
	}
	local created = {
		Starter = 3738128753,
		MythBundle = 3738128771,
		ShibuyaBundle = 3752339648,
		CullingBundle = 3752339679,
		Gems400 = 3738121902,
		Gems1200 = 3738121987,
		Gems3500 = 3738122006,
		Gems8000 = 3738122026,
		Gems16000 = 3741862804,
		Gold5k = 3738128920,
		Gold20k = 3738128935,
		Gold60k = 3738128953,
		Crystals10 = 3742876229,
		Crystals50 = 3742876462,
		Crystals100 = 3742876487,
		Crystals200 = 3742876514,
		Crystals500 = 3742876533,
		TabCommon10 = 3740224431,
		TabRare10 = 3738128967,
		TabEpic5 = 3738128995,
		TabLeg1 = 3738129094,
		TabMyth1 = 3738129112,
		TabSecret1 = 3738129136,
		TabPot1 = 3738134919,
		TabPot5 = 3738134937,
		DrRestore = 3738134955,
		DoubleRewards = 3745363971,
		RollPot1 = 3738129149,
		RollPot5 = 3738129169,
		SuperPot1 = 3756026105,
		Lapis200 = 3756036438,
		Lapis500 = 3756036484,
		Lapis1200 = 3756036563,
		Lapis3000 = 3756036613,
		PassPremium = 3756384404,
		PassSkip10 = 3756384429,
	}
	expectEq(#ShopConfig.Offers, 36, "offer count")
	for _, o in ShopConfig.Offers do
		expect(want[o.Id] and o.Currency == want[o.Id][1] and o.Price == want[o.Id][2], o.Id .. " currency and price")
		expect(#o.Id >= 1 and #o.Id <= 16 and ShopConfig.ById[o.Id] == o, o.Id .. " id")
		expectEq(o.ProductId, created[o.Id], o.Id .. " product id (every offer is Robux and has one)")
	end
	for id, product in created do
		expect(ShopConfig.ByProduct[product] == ShopConfig.ById[id], id .. " maps from its product")
	end
	local starter = ShopConfig.ById.Starter
	expect(starter.Limit == 1 and starter.Grant.Gems == 10000 and starter.Grant.Gold == 15000, "Starter bundle")
	expect(
		starter.RandomDie == "Legendary" and starter.Grant.Items.TabletLegendary == 3,
		"Starter: a random Legendary die and 3 Legendary Shards"
	)
	expect(ShopConfig.ById.Gems3500.Grant.Gems == 2500, "gem pack grants its Gems")
	expect(ShopConfig.ById.Gold20k.Grant.Gold == 20000, "gold pack grants its Gold")
	local leg = ShopConfig.ById.MythBundle
	expectEq(leg.Limit, 3, "Mythic Bundle: three per account")
	expect(leg.RandomDie == "Mythic" and leg.Grant.Items.TabletMythic == 3, "Mythic bundle")
	local EvoMats = require(Server.Config.EvoMats)
	for id, die in { ShibuyaBundle = "M09", CullingBundle = "M07" } do -- three purchases hold what both evolutions ask of the raid
		local o = ShopConfig.ById[id]
		local relic, mat = 0, 0
		for _, stage in EvoMats.Amounts.Mythic do
			relic, mat = relic + stage.Relic, mat + stage.Raid
		end
		expect(o.Grant.Dice[die] == 1 and o.Limit == 3, id .. " gives its Mythic die, three times at most")
		expect(o.Grant.Items["Relic" .. die] * 3 >= relic, id .. " relics")
		expect(o.Grant.Items[EvoMats.RaidMats[EvoMats.RaidRelics[die]]] * 3 >= mat, id .. " raid material")
	end
	expect(ShopConfig.ById.RollPot5.RollPotion == 5 * ShopConfig.ById.RollPot1.RollPotion, "5 potions are 5x the time")
	expect(
		not table.find(ShopConfig.Listed, ShopConfig.ById.RollPot5)
			and table.find(ShopConfig.Listed, ShopConfig.ById.SuperPot1),
		"the 5-pack is retired, the Super Roll Potion sold"
	)
end)

test("Shape: a string of 1..16 bytes", function()
	expect(Shop.Shape("a") and Shop.Shape(("x"):rep(16)), "1 and 16 bytes")
	for _, bad in { "", ("x"):rep(17), 5, true, {}, 0 / 0 } do
		expect(not Shop.Shape(bad), "bad " .. tostring(bad))
	end
	expect(not Shop.Shape(nil), "nil")
end)

-- No offer is bought with Gems or Gold at the moment (a merchant is planned): Buy refuses every one and charges nothing.
test("Buy: every offer is Robux, so the Buy remote refuses all of them untouched", function()
	for _, o in ShopConfig.Offers do
		refused(profile(1e9, 1e9), o.Id, "NotAvailable")
	end
	refused(profile(1000, 1000), "Nope", "UnknownOffer")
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

test("RandomDie: the Mythic bundle grants its shard and one Mythic die, chosen by the server Rng", function()
	local bundle = ShopConfig.ById.MythBundle
	local seen = {}
	for seed = 1, 40 do
		Shop.Rng = Random.new(seed)
		local p = profile(0, 0)
		local io = newIo({ true })
		expectEq(Shop.Process(p, bundle, "r" .. seed, io), "PurchaseGranted", "granted")
		expectEq(p.Items.TabletMythic, 3, "three Mythic Shards")
		local got, count = nil, 0
		for id, entry in p.Dice do
			if Dice.Types[id].rarity == "Mythic" then
				got, count = id, count + 1
			end
		end
		expectEq(count, 1, "exactly one Mythic die")
		seen[got] = true
	end
	Shop.Rng = Random.new()
	local kinds = 0
	for _ in seen do
		kinds += 1
	end
	expect(kinds > 1, "more than one Legendary can come up")
end)

test("raid bundles: each of the three purchases pays the whole card and is counted", function()
	for id, want in
		{ ShibuyaBundle = { "M09", "HexEmber", "RelicM09" }, CullingBundle = { "M07", "ColonySeal", "RelicM07" } }
	do
		local o = ShopConfig.ById[id]
		local p = profile(0, 0)
		local io = newIo({ true })
		for i = 1, 3 do
			expectEq(Shop.Process(p, o, id .. i, io), "PurchaseGranted", id)
		end
		expect(p.Gems == 150000 and p.TraitCrystals == 225 and p.RaidTokens == 300, id .. " currencies")
		expect(p.Items[want[2]] == 30 and p.Items[want[3]] == 12, id .. " evolution items")
		expect(p.Dice[want[1]] ~= nil, id .. " die")
		expectEq(p.Purchases[id], 3, id .. " purchases counted")
	end
end)

test("potions are paid as Bag items, one per 30 minutes, and start nothing by themselves", function()
	local p = profile(0, 0)
	local io = newIo({ true })
	for i, id in { "RollPot1", "RollPot5", "TabPot1", "TabPot5", "SuperPot1" } do
		Shop.Process(p, ShopConfig.ById[id], "l" .. i, io)
	end
	expectEq(p.Items.PotionRoll, 12, "1 + 5 Roll Potions, and as many for the retired Shard Potions")
	expectEq(p.Items.PotionSuper, 1, "Super Roll Potion")
	expect(p.RollPotionUntil == 0, "no time runs before USE")
	local shards = ShopConfig.ById.Starter.Grant.Items.TabletLegendary
	Shop.Process(p, ShopConfig.ById.Starter, "s", io)
	expectEq(p.Items.PotionRoll, 13, "the Starter Pack's potion")
	expectEq(p.Items.TabletLegendary, shards, "beside its shards")
	expectEq(ShopConfig.ById.Starter.Grant.Items.PotionRoll, nil, "the config is not written")
end)

test("receipts: a new PurchaseId grants once; the same id twice grants once", function()
	local starter = ShopConfig.ById.Starter
	local p = profile(0, 0)
	local io, log = newIo({ true })
	expectEq(Shop.Process(p, starter, "r1", io), "PurchaseGranted", "first")
	expect(p.Gems == 10000 and p.Gold == 15000 and p.Items.TabletLegendary == 3, "bundle granted")
	local legendary = 0
	for id in p.Dice do
		legendary += if Dice.Types[id] and Dice.Types[id].rarity == "Legendary" then 1 else 0
	end
	expectEq(legendary, 1, "one random Legendary die")
	expect(p.Purchases.Starter == 1 and p.Receipts[1] == "r1", "counted and recorded")
	expectEq(Shop.Process(p, starter, "r1", io), "PurchaseGranted", "the retry")
	expect(p.Gems == 10000 and p.Gold == 15000 and p.Purchases.Starter == 1 and #p.Receipts == 1, "no second grant")
	expectEq(log.changed, 1, "changed once")
	local packs = profile(0, 0)
	expect(
		Shop.Process(packs, ShopConfig.ById.Gems400, "a", io) == "PurchaseGranted"
			and Shop.Process(packs, ShopConfig.ById.Gems400, "b", io) == "PurchaseGranted"
			and packs.Gems == 1000,
		"two distinct purchases of an unlimited pack both pay (500 each)"
	)
end)

test("receipts: a second paid Starter receipt still grants (the player was charged); each id pays once", function()
	local starter = ShopConfig.ById.Starter
	local p = profile(0, 0)
	local io = newIo({ true })
	Shop.Process(p, starter, "r1", io)
	expectEq(Shop.Process(p, starter, "r2", io), "PurchaseGranted", "second receipt granted")
	expect(p.Gems == 20000 and p.Gold == 30000, "paid for each receipt")
	expectEq(p.Purchases.Starter, 1, "the counter stays within 0..Limit, so the save stays valid")
	expectEq(Shop.Process(p, starter, "r2", io), "PurchaseGranted", "its retry finds the id")
	expect(#p.Receipts == 2 and p.Gems == 20000, "still once per id")
	local ok, code = Shop.Buy(p, "Starter")
	expect(not ok and code == "NotAvailable", "Robux offers never go through Buy")
end)

test("receipts: a failed save is NotProcessedYet and the retry does not grant again", function()
	local pack = ShopConfig.ById.Gems1200
	local p = profile(0, 0)
	local io, log = newIo({ false, true })
	expectEq(Shop.Process(p, pack, "r1", io), "NotProcessedYet", "save failed")
	expect(p.Gems == 1000, "the grant is on the profile, so an autosave cannot lose it")
	expectEq(Shop.Process(p, pack, "r1", io), "PurchaseGranted", "retry saves")
	expect(p.Gems == 1000 and #p.Receipts == 1, "granted exactly once")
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

test("gem packs pay their Gems every time (no first-buy bonus)", function()
	expect(not ShopConfig.ById.Gems1200.FirstBonus, "no FirstBonus on gem packs")
	local p = profile(0, 0)
	local io = newIo({ true })
	Shop.Process(p, ShopConfig.ById.Gems1200, "a", io)
	Shop.Process(p, ShopConfig.ById.Gems1200, "b", io)
	expectEq(p.Gems, 2000, "2 x 1,000")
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

test("DoubleRewards: repeats the last run's reward once; nothing left pays the fallback Gems", function()
	local p = profile(0, 0)
	p.DoubleRun = { RunId = 4, Bundle = { Gold = 300, Gems = 40, Xp = 90, Items = { TabletCommon = 2 } } }
	local io = newIo({ true })
	local offer = ShopConfig.ById.DoubleRewards
	expectEq(Shop.Process(p, offer, "x1", io), "PurchaseGranted", "granted")
	expect(
		p.Gold == 300 and p.Gems == 40 and p.Xp == 90 and p.Items.TabletCommon == 3,
		"the run's reward again (the starter shard + 2)"
	)
	expectEq(p.DoubleRun.RunId, 0, "used up")
	Shop.Process(p, offer, "x2", io)
	expectEq(p.Gold, 300, "a second receipt doubles nothing more")
	expectEq(p.Gems, 40 + offer.DoubleFallbackGems, "the charge is compensated in Gems")
end)
