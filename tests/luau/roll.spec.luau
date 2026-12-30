-- Roll menu logic (client, display only): odds rows from a Catalog pool, prices and affordability, pity text, featured
-- dice and toasts. The server owns every number; nothing here is sample data.

local Roll = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Roll
local RollLogic = require(Roll.RollLogic)
local ShopLogic = require(Roll.Parent.Shop.ShopLogic)
local Catalog = require(game:GetService("ServerScriptService").Server.Rules.Catalog)

local Display = require(game:GetService("ReplicatedStorage").Shared.Display)

local POOL = Catalog.Build().Roll.Pools[1] -- the Standard pool exactly as the server sends it

test("pctText", function()
	for n, want in { [0] = "0%", [0.2] = "0.2%", [4.8] = "4.8%", [31] = "31%", [63.79] = "63.79%", [0.01] = "0.01%" } do
		expectEq(RollLogic.pctText(n), want, tostring(n))
	end
	expectEq(RollLogic.pctText(0.0125), "0.0125%", "4 places by default")
	expectEq(RollLogic.pctText(66.7514991825, 2), "66.75%", "2 places")
end)

test("oddsRows: the Catalog's basis points as true percentages in display order, summing to 100%", function()
	local rows = RollLogic.oddsRows(POOL)
	expectEq(#rows, 6, "six rows: the existing row art")
	local sum = 0
	for i, r in RollLogic.ORDER do
		expectEq(rows[i].Rarity, r, "order " .. i)
		sum += rows[i].Pct
	end
	expectNear(sum, 100, 1e-9, "sum")
	local text = {}
	for _, row in rows do
		text[row.Rarity] = row.Text
	end
	for r, want in
		{ Secret = "0.01%", Mythic = "0.1%", Legendary = "1%", Epic = "10%", Rare = "30%", Common = "58.89%" }
	do
		expectEq(text[r], want, r)
	end
	expectEq(#RollLogic.oddsRows(nil), 0, "no Catalog yet: no rows")
	local partial = RollLogic.oddsRows({ Odds = { { Rarity = "Common", Bp = 10000 } } })
	expect(partial[1].Text == "0%" and partial[6].Text == "100%", "a rarity the pool leaves out shows 0%")
end)

test("prices from the Catalog; canAfford", function()
	expectEq(RollLogic.price(POOL, 1), 100, "one roll")
	expectEq(RollLogic.price(POOL, 10), 1000, "ten rolls")
	expectEq(RollLogic.price(POOL, 5), 500, "any count is the single price x count")
	expectEq(RollLogic.price(POOL, 10, 10), 900, "VIP ten")
	expectEq(RollLogic.price(POOL, 1, 10), 90, "VIP one")
	expectEq(RollLogic.price(nil, 1), nil, "no Catalog")
	expectEq(RollLogic.canAfford(nil, 100), false, "no balance")
	expectEq(RollLogic.canAfford(99, 100), false, "below")
	expectEq(RollLogic.canAfford(100, 100), true, "equal")
	expectEq(RollLogic.canAfford(101, 100), true, "above")
	expectEq(RollLogic.canAfford(500, nil), false, "no price")
end)

test("buttons: ROLL 1 and the big one, which rolls what the Gems cover up to its cap", function()
	local function big(gems: number, cap: number, vip: number?)
		return RollLogic.buttons(POOL, gems, true, vip, cap)[2]
	end
	local b = RollLogic.buttons(POOL, 150, true, nil, 10)
	expect(#b == 2 and b[1].Count == 1 and b[1].Price == 100 and b[1].Enabled, "ROLL 1 affordable")
	expect(b[2].Count == 10 and b[2].Price == 1000 and not b[2].Enabled, "ROLL 10 shown, off")
	for _, c in
		{
			{ 5000, 10, 0, 10, 1000 },
			{ 700, 10, 0, 7, 700 }, -- fewer than ten: what they cover
			{ 5000, 50, 0, 50, 5000 }, -- Roll Max on
			{ 99999, 50, 0, 50, 5000 },
			{ 2345, 50, 0, 23, 2300 },
			{ 5000, 50, 10, 50, 4500 }, -- VIP
			{ 1000, 50, 10, 11, 990 },
		}
	do
		local got = big(c[1], c[2], c[3])
		expect(
			got.Count == c[4] and got.Price == c[5] and got.Enabled,
			`{c[1]} Gems, cap {c[2]}: {got.Count} for {got.Price}`
		)
	end
	expect(not big(400, 50).Enabled and big(400, 50).Count == 10, "4 rolls: only ROLL 1")
	local barred = RollLogic.buttons(POOL, 5000, false, nil, 10)
	expect(not barred[1].Enabled and not barred[2].Enabled, "not allowed: off")
	local loading = RollLogic.buttons(nil, 5000, true, nil, 10)
	expect(not loading[1].Enabled and loading[1].Price == "-" and loading[2].Price == "-", "no Catalog: off, no price")
end)

test("tiles: the shop's own offers with what they are worth in rolls", function()
	local catalog = Catalog.Build()
	local meta = {
		GemBuyAllowed = true,
		VipOffer = { PassId = 1, Robux = 299, Pct = 10 },
		AutoRollOwned = true,
	}
	local ids = { "Gems1200", "Gems8000", "RollPot1", "SuperPot1", "VipPass", "AutoRollPass", "Nope" }
	local tiles = RollLogic.tiles(ShopLogic.data(catalog, meta, nil), POOL, ids, 0)
	expectEq(#tiles, 6, "an unknown id is left out")
	expect(tiles[1].Name == "1k Gems" and tiles[1].Sub == "10 rolls" and tiles[1].Tone == "Money", "a gem pack")
	expectEq(tiles[1].Tag, "+51%", "its bonus, short")
	expectEq(tiles[2].Sub, "50 rolls", "5k Gems")
	expect(tiles[3].Sub == "x1.5 luck, 30 min" and tiles[3].Tone == "Potion", "Roll Potion")
	expect(tiles[4].Sub == "x2 luck, 30 min" and tiles[4].Tone == "Super", "Super Roll Potion")
	expect(tiles[5].Price == 299 and tiles[5].Sub == "10% off rolls" and tiles[5].Enabled, "VIP for sale")
	expect(tiles[6].Label == "Owned" and not tiles[6].Enabled, "Auto Roll owned")
	expectEq(#RollLogic.tiles(nil, nil, ids, 0), 0, "nothing loaded yet")
	local event = { Currency = "Lapis", Prices = { { Count = 1, Lapis = 20 } } }
	local packs = { "Lapis200", "Lapis3000" }
	expectEq(#RollLogic.tiles(ShopLogic.data(catalog, meta, {}), event, packs, 0), 0, "the event is closed: no Lapis")
	tiles = RollLogic.tiles(ShopLogic.data(catalog, meta, { FeatureAccess = { EventUruk = true } }), event, packs, 0)
	expect(tiles[1].Name == "200 Lapis" and tiles[1].Sub == "10 rolls" and tiles[1].Tag == nil, "the first Lapis pack")
	expect(tiles[2].Sub == "150 rolls" and tiles[2].Tag == "+86%" and tiles[2].Enabled, "the biggest one")
end)

test("pity: the two guarantees as bars from the Catalog and Meta.Pity, fraction", function()
	local meta = { Pity = { { Pool = "Other", Count = 5 }, { Pool = "Standard", Count = 32, Secret = 700 } } }
	local bars = RollLogic.pityBars(POOL, meta)
	expect(bars[1].Rarity == "Mythic" and bars[1].Count == 32 and bars[1].Max == POOL.Pity.Max, "Mythic bar")
	expect(bars[2].Rarity == "Secret" and bars[2].Count == 700 and bars[2].Max == POOL.Pity.Secret, "Secret bar")
	for _, none in { {}, { Pity = { { Pool = "Other", Count = 5, Secret = 5 } } } } do
		bars = RollLogic.pityBars(POOL, none)
		expect(bars[1].Count == 0 and bars[2].Count == 0, "no row of this pool")
	end
	expectEq(RollLogic.pityBars(POOL, nil)[2].Count, 0, "no Meta")
	expectEq(RollLogic.pityFraction(40, 80), 0.5, "half")
	expectEq(RollLogic.pityFraction(200, 80), 1, "clamp high")
	expectEq(RollLogic.pityFraction(-5, 80), 0, "clamp low")
	expectEq(RollLogic.pityFraction(10, 0), 0, "zero max")
end)

test("featured: the Catalog ids with their rarity and Display name", function()
	local f = RollLogic.featured(POOL)
	expectEq(#f, #POOL.Featured, "all featured dice")
	for i, id in POOL.Featured do
		expect(f[i].Id == id and f[i].Rarity == Display.Dice[id].Rarity and f[i].Name == Display.Dice[id].Name, id)
	end
	expectEq(#RollLogic.featured(nil), 0, "no Catalog")
end)

test(
	"diceOdds: every die once, featured first in its rarity, sums to its rarity; the Roll Potion moves Common to the best three",
	function()
		local luck = Catalog.Build().Roll.Luck
		expect(RollLogic.luck({ Roll = { Luck = luck } }, { RollPotionUntil = 10 }, 9) == luck, "potion running")
		expectEq(RollLogic.luck({ Roll = { Luck = luck } }, { RollPotionUntil = 10 }, 10), nil, "potion over")
		local both = RollLogic.luck({ Roll = { Luck = luck } }, { RollPotionUntil = 10, SuperRollUntil = 10 }, 9)
		expect(both.Mul == 2 and both.Rarities == luck.Rarities, "the Super one first")
		for _, boost in { false, luck } do
			local rows, total, count = {}, 0, 0
			for _, row in RollLogic.oddsRows(POOL, boost or nil) do
				rows[row.Rarity] = row.Pct
			end
			for _, group in RollLogic.diceOdds(POOL, boost or nil) do
				local sum, last = 0, true
				for _, die in group.Dice do
					sum += die.Pct
					count += 1
					expect(last or not die.Featured, die.Id .. " featured dice come first")
					last = die.Featured
				end
				expectNear(sum, rows[group.Rarity], 1e-9, group.Rarity)
				total += sum
			end
			expectNear(total, 100, 1e-9, "all dice")
			expectEq(count, #POOL.Dice, "every die once")
		end
		expectNear(RollLogic.oddsRows(POOL, luck)[2].Pct, 0.15, 1e-9, "Mythic x1.5")
	end
)

test("result toasts", function()
	expectEq(RollLogic.resultToast({ { Id = "R05", Rarity = "Rare", New = true } }), "+1 Maichiru (new)", "new")
	expectEq(RollLogic.resultToast({ { Id = "C01", Rarity = "Common", New = false } }), "+1 Jouha", "owned")
	local ten = {}
	for i = 1, 10 do
		ten[i] = { Id = "C01", Rarity = "Common", New = i <= 2 }
	end
	expectEq(RollLogic.resultToast(ten), "10 dice (2 new)", "ten, two new")
	for _, r in ten do
		r.New = false
	end
	expectEq(RollLogic.resultToast(ten), "10 dice", "ten, none new")
end)

test("no client sample data or 'coming soon' path is left in the Roll menu", function()
	expectEq(
		__sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/Roll/SampleData"],
		nil,
		"SampleData deleted"
	)
	for _, name in { "Roll", "RollLogic", "View" } do
		local source = __sources["StarterPlayer/StarterPlayerScripts/Client/Controllers/Roll/" .. name]
		expect(source ~= nil, name .. " scanned")
		expect(not string.find(string.lower(source or ""), "coming soon", 1, true), name .. ": no 'coming soon'")
		expect(not string.find(source or "", "SampleData", 1, true), name .. ": no SampleData")
	end
end)

test("pool: a missing Catalog or a malformed pool reads as no pool, so the menu never indexes nil", function()
	expectEq(RollLogic.pool(nil, "Standard"), nil, "no Catalog")
	expectEq(RollLogic.pool({}, "Standard"), nil, "no Roll section")
	expectEq(RollLogic.pool({ Roll = {} }, "Standard"), nil, "no Pools")
	local partial = table.clone(POOL)
	partial.Odds = nil
	expectEq(RollLogic.pool({ Roll = { Pools = { partial } } }, "Standard"), nil, "pool without Odds")
	expect(RollLogic.pool({ Roll = { Pools = { POOL } } }, "Standard") == POOL, "a whole pool is returned")
	expectEq(
		#RollLogic.oddsRows(RollLogic.pool({ Roll = { Pools = { partial } } }, "Standard")),
		0,
		"no rows, no error"
	)
end)

test("films: each rolled Secret with a film once; with the animation skipped only a new one", function()
	local ready = { S08 = true }
	local results = {
		{ Id = "S09", Rarity = "Secret", New = true },
		{ Id = "S08", Rarity = "Secret", New = false },
		{ Id = "S08", Rarity = "Secret", New = false },
	}
	expectEq(table.concat(RollLogic.films(results, ready), " "), "S08", "once, and only what is ready")
	expectEq(#RollLogic.films(results, ready, true), 0, "nothing new")
	results[3].New = true
	expectEq(#RollLogic.films(results, ready, true), 1, "a new one")
end)
