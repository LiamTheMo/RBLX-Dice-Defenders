-- ITEMS > Weapons: ownership, no footer when equipped and the EQUIP / UNEQUIP buttons.

local Bag = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Bag
local Items = require(Bag.Tabs.Items)
local Catalog = require(game:GetService("ServerScriptService").Server.Rules.Catalog)

local function rows(meta)
	local byId = {}
	for _, r in Items.GetItems(meta, Catalog.Build(), nil, "Weapons") do
		byId[r.Id] = r
	end
	return byId
end

test("weapons bag: Default owned and equipped, an unowned weapon is not listed", function()
	local r = rows({ Weapon = "WoodenBat", WeaponsOwned = {} })
	expect(not r.WoodenBat.Locked and r.WoodenBat.Equipped, "default equipped")
	expectEq(r.WoodenBat.Footer, nil, "no footer: the check mark says equipped")
	expectEq(r.Icicle, nil, "unowned icicle is not listed")
end)

test("weapons bag: owned weapon equips, equipped one unequips", function()
	local r = rows({ Weapon = "WoodenBat", WeaponsOwned = { Icicle = true } })
	expectEq(r.Icicle.Footer, nil, "no footer: only owned weapons are listed")
	local d = Items.Detail(r.Icicle)
	expect(d.Buttons[1].Id == "Equip" and d.Buttons[1].Enabled and d.Buttons[1].Send, "equip enabled")
	expect(d.Buttons[2].Id == "Unequip" and not d.Buttons[2].Enabled, "unequip disabled")
	local e = Items.Detail(r.WoodenBat)
	expectEq(e.StatusTag, "EQUIPPED", "tag")
	expect(not e.Buttons[1].Enabled and e.Buttons[2].Enabled, "equipped: unequip only")
end)

test("weapons bag: no Meta yet keeps Default owned, nothing equipped", function()
	local r = rows(nil)
	expect(not r.WoodenBat.Locked and not r.WoodenBat.Equipped and r.Icicle == nil, "nil meta")
end)

test("weapons bag: Hands and attack rows reach the detail", function()
	local d = Items.Detail(rows(nil).WoodenBat)
	local labels = {}
	for _, s in d.Stats do
		labels[s.Label] = s.Value
	end
	expectEq(labels.Hands, "Two-handed", "hands")
	expectEq(labels.Swing, "1.4 s", "swing")
end)
