-- The lobby market: config, purchases, daily limits and the profile sanitiser.
local Server = game:GetService("ServerScriptService").Server
local Config = require(Server.Config.Market)
local Market = require(Server.Rules.Market)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Rewards = require(Server.Rules.Rewards)

local NOW = 1_800_000_000

test("config: every offer is a valid one-line gain with a price", function()
	for shop, def in Config.Shops do
		local seen = {}
		for _, list in { def.Offers, def.Pool or {} } do
			for _, o in list do
				expect(not seen[o.Id], "unique id " .. o.Id)
				seen[o.Id] = true
				expect(Rewards.Valid(o.Bundle) and #Rewards.Lines(o.Bundle) == 1, shop .. " " .. o.Id)
				expect(o.Price > 0 and (o.Limit or 1) > 0 and o.Section, "price, limit and section " .. o.Id)
			end
		end
	end
end)

test("buy: takes the price, gives the goods, stops at the daily limit and restocks", function()
	local p = ProfileSchema.Default()
	p.Gold = 100000
	for i = 1, 3 do
		expect(Market.Buy(p, "Gold", "RollPotion", NOW), "buy " .. i)
	end
	expectEq(p.Gold, 77500, "paid")
	expectEq(p.Items.PotionRoll, 3, "got them")
	local ok, code = Market.Buy(p, "Gold", "RollPotion", NOW)
	expect(not ok and code == "SoldOut", "limit")
	expectEq(p.Gold, 77500, "a refusal is free")
	expectEq(Market.View(p, NOW).Gold[1].Left, 0, "shown as sold out")
	expect(Market.Buy(p, "Gold", "RollPotion", NOW + 86400), "next day")
	expectEq(Market.View(p, NOW + 86400).Gold[1].Left, 2, "restocked")
end)

test("raid shop: evolution items have no limit, ten Trait Crystals a day, the rest changes daily", function()
	local EvoMats = require(Server.Config.EvoMats)
	local p = ProfileSchema.Default()
	p.RaidTokens = 100000
	for _, id in { "RelicS06", EvoMats.RaidMats["The Culling"] } do
		for i = 1, 40 do
			expect(Market.Buy(p, "Raid", id, NOW), id .. " buy " .. i)
		end
	end
	expectEq(p.Items.RelicS06, 40, "got them all")
	expect(Market.Buy(p, "Raid", "TraitCrystal", NOW), "crystals")
	expectEq(p.TraitCrystals, 10, "ten")
	local _, code = Market.Buy(p, "Raid", "TraitCrystal", NOW)
	expectEq(code, "SoldOut", "once a day")
	local function idsOn(now)
		local ids, on = {}, {}
		for _, row in Market.View(p, now).Raid do
			expect(not on[row.Id], row.Id .. " once on the shelf")
			on[row.Id] = true
			table.insert(ids, row.Id)
		end
		return table.concat(ids, " "), on, #ids
	end
	local today, on, n = idsOn(NOW)
	expectEq(n, #Config.Shops.Raid.Offers + Config.Shops.Raid.Picks, "fixed and picked")
	expectEq((idsOn(NOW)), today, "the same shelf all day")
	expect(idsOn(NOW + 86400) ~= today, "another one tomorrow")
	for _, o in Config.Shops.Raid.Pool do
		local ok, why = Market.Buy(p, "Raid", o.Id, NOW)
		expect(ok == (on[o.Id] == true) and (ok or why == "SoldOut"), o.Id .. " sells only on its day")
	end
	local kept = Market.Clean(p.Market)
	expectEq(kept.B["Raid.TraitCrystal"], 1, "counts survive a save")
end)

test("buy: refusals change nothing", function()
	local p = ProfileSchema.Default()
	local ok, code = Market.Buy(p, "Raid", "TraitCrystal", NOW)
	expect(not ok and code == "Insufficient", "no tokens")
	expectEq(p.TraitCrystals, 0, "nothing given")
	for _, row in Market.View(p, NOW).Raid do
		expectEq(row.Left, row.Limit, "nothing counted")
	end
	expect(not Market.Shape("Raid", "Nope") and not Market.Shape(nil, 1) and not Market.Shape("Gold", nil), "shape")
end)

test("the daily essence is what the menu showed", function()
	local p = ProfileSchema.Default()
	p.Gold = 8000
	local give
	for _, row in Market.View(p, NOW).Gold do
		give = if row.Id == "DailyEssence" then row.Give else give
	end
	expect(Market.Buy(p, "Gold", "DailyEssence", NOW), "bought")
	expectEq(p.Items[give.Id], 1, "same essence")
end)

test("clean: keeps today's counts, drops junk", function()
	local out =
		Market.Clean({ Day = 5, B = { ["Gold.RollPotion"] = 2, ["Gold.Nope"] = 1, ["Raid.TraitCrystal"] = "x" } })
	expectEq(out.B["Gold.RollPotion"], 2, "kept")
	expect(out.B["Gold.Nope"] == nil and out.B["Raid.TraitCrystal"] == nil, "junk dropped")
	expectEq(Market.Clean(nil).Day, 0, "missing")
end)

test("deal: one offer a day is cheaper, every offer gets its turn, and the shown price is the paid one", function()
	for shop, def in Config.Shops do
		local seen, n = {}, 0
		for day = 1, #def.Offers do
			local id = Market.Deal(shop, day)
			n += if seen[id] then 0 else 1
			seen[id] = true
		end
		expectEq(n, #def.Offers, shop .. " walks through all")
	end
	local p = ProfileSchema.Default()
	p.RaidTokens = 100000
	local deals = 0
	for _, row in Market.View(p, NOW).Raid do
		local before = p.RaidTokens
		if row.Was then
			deals += 1
			expectEq(row.Price, math.ceil(row.Was * 0.75), "a quarter off")
		end
		expect(Market.Buy(p, "Raid", row.Id, NOW), row.Id)
		expectEq(before - p.RaidTokens, row.Price, "paid what was shown for " .. row.Id)
	end
	expectEq(deals, 1, "one deal")
	for _, row in Market.View(p, NOW).Raid do
		expect(row.Own >= 1 and type(row.About) == "string" and row.About ~= "", row.Id .. " is owned and explained")
	end
end)

test(
	"odyssey shop: closed to players while the event is locked, sells the item of every event die that evolves",
	function()
		local Balance = require(Server.Config.Balance)
		local EvoMats = require(Server.Config.EvoMats)
		local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)
		local p = ProfileSchema.Default()
		p.Lapis = 450
		if FeatureLocks.IsLocked("EventUruk") then
			local ok, code = Market.Buy(p, "Uruk", "RelicS08", NOW)
			expect(not ok and code == "Locked" and p.Lapis == 450, "a player waits for the event")
		end
		local deal = Market.Deal("Uruk", NOW // 86400) == "RelicS08"
		expect(Market.Buy(p, "Uruk", "RelicS08", NOW, true), "an admin buys")
		expect(p.Items.RelicS08 == 1 and (deal or p.Lapis == 0), "for Lapis")
		local sold = {}
		for _, o in Config.Shops.Uruk.Offers do
			sold[o.Id] = true
		end
		for _, list in Balance.EventDice do
			for _, die in list do
				expect(sold["Relic" .. die] or EvoMats.Recipe[die] == nil, die)
			end
		end
	end
)

test("menu layout: a new line per section and after five tiles, nothing overlaps", function()
	local Logic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Market.MarketLogic)
	for shop, sections in { Gold = 3, Raid = 3, Uruk = 2 } do
		local rows = Market.View(ProfileSchema.Default(), NOW)[shop]
		local heads, tiles, height = Logic.layout(rows)
		local seen = {}
		for i, t in tiles do
			local key = `{t.X},{t.Y}`
			expect(not seen[key], key .. " used twice")
			seen[key] = true
			expect(t.Y + Logic.LINE <= height and t.X <= 4 * (Logic.TILE + Logic.GAP), "inside " .. rows[i].Id)
		end
		expectEq(#heads, sections, shop .. " sections")
	end
end)
