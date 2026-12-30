-- Rules/Bag (BagAction): sell, use and shard Items; equip and unequip Cosmetics.
-- The client never sends a price or an amount; every rejection leaves the profile deep-equal.

local Server = game:GetService("ServerScriptService").Server
local Bag = require(Server.Rules.Bag)
local Economy = require(Server.Rules.Economy)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Inventory = require(Server.Config.Inventory)

local function profile()
	local p = ProfileSchema.Default()
	p.Gold = 100
	p.Items.TabletCommon = 10
	p.Items.GoldPouch = 3
	p.Cosmetics.Owned.ThornDice = true
	p.Cosmetics.Owned.SproutCap = true
	return p
end

-- Expects (false, code) and an untouched profile.
local function rejected(p, code, action, id, qty, label)
	local before = snap(p)
	local ok, got = Bag.Act(p, action, id, qty)
	expect(not ok and got == code, ("%s: %s (got %s)"):format(label, code, tostring(got)))
	expectEq(snap(p), before, label .. ": profile unchanged")
end

test("sell pays Sell x qty from the config and removes qty (only items that have a Sell)", function()
	local p = profile()
	local sold = 0
	for id, item in Inventory.Items do
		if item.Sell then
			sold += 1
			p.Items[id] = 10
			local gold = p.Gold
			expect(Bag.Act(p, "Sell", id, 4), "sold 4 " .. id)
			expectEq(p.Gold, gold + item.Sell * 4, "Gold = Sell x qty")
			expectEq(p.Items[id], 6, "4 removed")
			expect(Bag.Act(p, "Sell", id, 6), "sold the rest")
			expectEq(p.Items[id], nil, "an empty stack is removed")
		else
			rejected(p, "NotSellable", "Sell", id, 1, id .. " has no Sell")
		end
	end
	expectEq(sold, 0, "no catalogue item is sellable today (rewrite this test when one is)")
end)

test("sell refusals: NotSellable beats NotOwned and Insufficient; UnknownItem", function()
	local p = profile()
	rejected(p, "NotSellable", "Sell", "TabletCommon", 11, "qty > owned, still not sellable")
	p.Items.TabletCommon = nil
	rejected(p, "NotSellable", "Sell", "TabletCommon", 1, "none owned, still not sellable")
	rejected(p, "NotSellable", "Sell", "GoldPouch", 1, "Gold Pouch has no Sell")
	for _, id in { "Nope", "C01", "R05", "ThornDice", "", "LOGIN" } do
		rejected(p, "UnknownItem", "Sell", id, 1, "sell " .. id)
		rejected(p, "UnknownItem", "Use", id, 1, "use " .. id)
	end
end)

test("use: Gold Pouch x qty adds Gold, the used copies go", function()
	local p = profile()
	expect(Bag.Act(p, "Use", "GoldPouch", 3), "opened every pouch")
	expectEq(p.Gold, 100 + Inventory.Items.GoldPouch.Use.Gold * 3, "Gold x 3")
	expectEq(p.Items.GoldPouch, nil, "an empty stack is removed")
end)

test("use refusals: NotUsable, Insufficient, NotOwned", function()
	local p = profile()
	rejected(p, "NotUsable", "Use", "TabletCommon", 1, "a shard has no Use")
	rejected(p, "Insufficient", "Use", "GoldPouch", 4, "qty > owned")
	p.Items.GoldPouch = nil
	rejected(p, "NotOwned", "Use", "GoldPouch", 1, "none owned")
end)

test("Gold near MAX refuses with Overflow and changes nothing", function()
	local p = profile()
	p.Gold = Economy.MAX - 1
	rejected(p, "Overflow", "Use", "GoldPouch", 1, "pouch past MAX")
	p.Gold = Economy.MAX - Inventory.Items.GoldPouch.Use.Gold
	expect(Bag.Act(p, "Use", "GoldPouch", 1), "exactly MAX is fine")
	expectEq(p.Gold, Economy.MAX, "at MAX")
end)

test("equip sets the cosmetic's slot (replacing it); unequip one or all", function()
	local p = profile()
	expect(Bag.Act(p, "Equip", "ThornDice", 1), "equip dice skin")
	expect(Bag.Act(p, "Equip", "SproutCap", 1), "equip hat")
	expectEq(snap(p.Cosmetics.Equipped), snap({ DiceSkin = "ThornDice", Hat = "SproutCap" }), "one per slot")
	expect(Bag.Act(p, "Equip", "ThornDice", 1), "equipping twice is fine")
	expectEq(p.Cosmetics.Equipped.DiceSkin, "ThornDice", "still the one")
	expect(Bag.Act(p, "Unequip", "SproutCap", 1), "unequip one")
	expectEq(snap(p.Cosmetics.Equipped), snap({ DiceSkin = "ThornDice" }), "hat cleared only")
	expect(Bag.Act(p, "Unequip", "SproutCap", 1), "unequipping a non-equipped cosmetic is a no-op")
	expectEq(snap(p.Cosmetics.Equipped), snap({ DiceSkin = "ThornDice" }), "nothing else touched")
	expect(Bag.Act(p, "Equip", "SproutCap", 1), "re-equip hat")
	expect(Bag.Act(p, "Unequip", "", 1), "unequip all")
	expect(next(p.Cosmetics.Equipped) == nil, "every slot clear")
	expectEq(snap(p.Cosmetics.Owned), snap({ ThornDice = true, SproutCap = true }), "still owned")
end)

test("a new cosmetic in a taken slot replaces the equipped one", function()
	local p = profile()
	-- Two cosmetics share a slot only through a future config; simulate it on the stored map.
	p.Cosmetics.Equipped.DiceSkin = "SproutCap"
	expect(Bag.Act(p, "Equip", "ThornDice", 1), "equip into a taken slot")
	expectEq(p.Cosmetics.Equipped.DiceSkin, "ThornDice", "replaced")
end)

test("equip refusals: NotOwned, UnknownItem; cosmetics are never sold or used", function()
	local p = profile()
	rejected(p, "NotOwned", "Equip", "FireflyTrail", 1, "unowned cosmetic")
	for _, id in { "TabletCommon", "GoldPouch", "C01", "Nope" } do
		rejected(p, "UnknownItem", "Equip", id, 1, "equip " .. id)
		rejected(p, "UnknownItem", "Unequip", id, 1, "unequip " .. id)
	end
	rejected(p, "UnknownItem", "Sell", "ThornDice", 1, "sell cosmetic")
	rejected(p, "UnknownItem", "Use", "ThornDice", 1, "use cosmetic")
end)

test("Shape: the BagAction validator", function()
	local good = {
		{ "Sell", "Fragment", 1 },
		{ "Sell", "Fragment", 1e6 },
		{ "Use", "GoldPouch", 2 },
		{ "Equip", "ThornDice", 1 },
		{ "Unequip", "ThornDice", 1 },
		{ "Unequip", "", 1 },
	}
	for _, a in good do
		expect(Bag.Shape(a[1], a[2], a[3]) == true, "ok " .. a[1] .. " " .. a[2] .. " " .. a[3])
	end
	local bad = {
		{ "Nope", "Fragment", 1 },
		{ "sell", "Fragment", 1 },
		{ 5, "Fragment", 1 },
		{ "Sell", "", 1 },
		{ "Use", "", 1 },
		{ "Equip", "", 1 },
		{ "Sell", ("x"):rep(17), 1 },
		{ "Sell", 5, 1 },
		{ "Sell", "Fragment", 0 },
		{ "Sell", "Fragment", -1 },
		{ "Sell", "Fragment", 1.5 },
		{ "Sell", "Fragment", 0 / 0 },
		{ "Sell", "Fragment", 1e7 },
		{ "Sell", "Fragment", math.huge },
		{ "Sell", "Fragment", "1" },
		{ "Equip", "ThornDice", 2 },
		{ "Unequip", "", 2 },
	}
	for i, a in bad do
		expect(Bag.Shape(a[1], a[2], a[3]) ~= true, "bad case " .. i)
	end
	expectEq(Bag.MAX_QTY, 1e6, "qty cap")
end)

test("shard: one shard of the die's rarity becomes one spare copy of an owned die", function()
	local p = profile()
	p.Dice.C01 = { Level = 1, Copies = 0 }
	p.Dice.R05 = { Level = 1, Copies = 0 }
	p.Items.TabletCommon = 2
	expect(Bag.Act(p, "Tablet", "C01", 1), "shard used on a Common die")
	expectEq(p.Items.TabletCommon, 1, "one Common shard spent")
	expectEq(p.Dice.C01.Copies, 1, "one spare copy gained")
	rejected(p, "NotOwned", "Tablet", "R05", 1, "no Rare shards owned")
	rejected(p, "NotOwned", "Tablet", "C06", 1, "die not owned")
	rejected(p, "UnknownItem", "Tablet", "Nope", 1, "unknown die")
end)

test("Use: a potion adds 30 minutes each to what is left, and only its own timer", function()
	local now = 1_000_000
	Bag.Now = function()
		return now
	end
	local p = profile()
	p.Items.PotionRoll = 4
	expect(Bag.Act(p, "Use", "PotionRoll", 1), "used")
	expectEq(p.RollPotionUntil, now + 1800, "30 minutes from now")
	now += 600
	expect(Bag.Act(p, "Use", "PotionRoll", 2), "two more")
	expectEq(p.RollPotionUntil, 1_000_000 + 3 * 1800, "stacked on the time left")
	expectEq(p.Items.PotionRoll, 1, "three spent")
	p.Items.PotionSuper = 2
	expect(Bag.Act(p, "Use", "PotionSuper", 1), "Super used")
	expectEq(p.SuperRollUntil, now + 1800, "it runs at once")
	expectEq(p.RollPotionUntil, 1_000_000 + 4 * 1800, "the normal one waits for it")
	p.RollPotionUntil = 0
	expect(Bag.Act(p, "Use", "PotionRoll", 1), "a normal one while the Super runs")
	expectEq(p.RollPotionUntil, p.SuperRollUntil + 1800, "starts after it")
	local ok, code = Bag.Act(p, "Use", "PotionSuper", 2)
	expect(not ok and code == "Insufficient" and p.Items.PotionSuper == 1, "never more than owned")
	Bag.Now = os.time
end)
