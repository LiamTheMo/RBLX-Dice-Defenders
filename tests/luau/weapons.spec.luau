-- Weapons: BagAction Equip/Unequip, the v17 -> v18 profile migration, the Catalog stat rows and the shared data.

local Server = game:GetService("ServerScriptService").Server
local Bag = require(Server.Rules.Bag)
local Catalog = require(Server.Rules.Catalog)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Inventory = require(Server.Config.Inventory)
local Weapons = require(game:GetService("ReplicatedStorage").Shared.Weapons)

local function rejected(p, code, action, id, label)
	local before = snap(p)
	local ok, got = Bag.Act(p, action, id, 1)
	expect(not ok and got == code, ("%s: %s (got %s)"):format(label, code, tostring(got)))
	expectEq(snap(p), before, label .. ": profile unchanged")
end

test("a new profile owns the Default weapon, equipped", function()
	local p = ProfileSchema.Default()
	expectEq(p.Weapons.Equipped, "WoodenBat", "default equipped")
	expectEq(next(p.Weapons.Owned), nil, "nothing else owned")
end)

test("equip: the Default weapon is always owned; an unowned or unknown id is refused unchanged", function()
	local p = ProfileSchema.Default()
	rejected(p, "NotOwned", "Equip", "Icicle", "unowned Icicle")
	rejected(p, "UnknownItem", "Equip", "Nope", "unknown id")
	expect(Bag.Shape("Equip", "WoodenBat", 1) and Bag.Shape("Unequip", "Icicle", 1), "Shape accepts weapon ids")
	expect(Bag.Act(p, "Unequip", "WoodenBat", 1), "unequip the bat")
	expectEq(p.Weapons.Equipped, "", "bare hands")
	expect(Bag.Act(p, "Equip", "WoodenBat", 1), "Default re-equips with nothing owned")
	expectEq(p.Weapons.Equipped, "WoodenBat", "bat equipped")
end)

test("equip an owned Icicle, swap back, unequip only clears the weapon named", function()
	local p = ProfileSchema.Default()
	p.Weapons.Owned.Icicle = true
	p.Cosmetics.Owned.ThornDice = true
	expect(Bag.Act(p, "Equip", "ThornDice", 1), "cosmetic still equips")
	expect(Bag.Act(p, "Equip", "Icicle", 1), "icicle equips")
	expectEq(p.Weapons.Equipped, "Icicle", "icicle equipped")
	expect(Bag.Act(p, "Unequip", "WoodenBat", 1), "unequip a weapon that is not held")
	expectEq(p.Weapons.Equipped, "Icicle", "unchanged")
	expect(Bag.Act(p, "Unequip", "Icicle", 1), "unequip icicle")
	expectEq(p.Weapons.Equipped, "", "none")
	expect(Bag.Act(p, "Unequip", "", 1), "unequip all (cosmetics)")
	expectEq(next(p.Cosmetics.Equipped), nil, "cosmetics cleared")
end)

test("migration v17 -> v18: Weapons starts empty with the bat equipped; junk is dropped", function()
	local old = ProfileSchema.Default()
	old.Version = 17
	old.Weapons = { Owned = { Icicle = true }, Equipped = "Icicle" } -- stray value of a field that did not exist yet
	local p = ProfileSchema.Migrate(old)
	expectEq(p.Version, ProfileSchema.VERSION, "upgraded")
	expectEq(p.Weapons.Equipped, "WoodenBat", "default equipped")
	expectEq(next(p.Weapons.Owned), nil, "stray ownership dropped")
	old.Weapons = nil
	expectEq(ProfileSchema.Migrate(old).Weapons.Equipped, "WoodenBat", "missing table")
end)

test('cleanWeapons: unknown or Default ids leave Owned; an unowned Equipped falls back; "" is kept', function()
	local function load(weapons)
		local d = ProfileSchema.Default()
		d.Weapons = weapons
		return ProfileSchema.Migrate(d).Weapons
	end
	local w = load({ Owned = { Icicle = true, WoodenBat = true, Fake = true, X = 1 }, Equipped = "Icicle" })
	expect(
		w.Owned.Icicle == true and w.Owned.WoodenBat == nil and w.Owned.Fake == nil and w.Owned.X == nil,
		"owned cleaned"
	)
	expectEq(w.Equipped, "Icicle", "owned equipped kept")
	expectEq(load({ Owned = {}, Equipped = "Icicle" }).Equipped, "WoodenBat", "unowned equipped falls back")
	expectEq(load({ Owned = {}, Equipped = 5 }).Equipped, "WoodenBat", "non-string falls back")
	expectEq(load({ Owned = {}, Equipped = "" }).Equipped, "", "bare hands kept")
	expectEq(next(load({ Owned = "x", Equipped = "WoodenBat" }).Owned), nil, "bad Owned table")
end)

test("Catalog weapon rows add Hands and the swing / stab time after the effect rows", function()
	local rows = {}
	for _, row in Catalog.Build().Weapons do
		rows[row.Id] = row
	end
	local function last2(row)
		local n = #row.Stats
		return row.Stats[n - 1], row.Stats[n]
	end
	local h, s = last2(rows.WoodenBat)
	expect(h.Label == "Hands" and h.Value == "Two-handed", "bat hands")
	expect(s.Label == "Swing" and s.Value == "1.4 s", "bat swing")
	h, s = last2(rows.Icicle)
	expect(h.Label == "Hands" and h.Value == "One-handed", "icicle hands")
	expect(s.Label == "Stab" and s.Value == "0.6 s", "icicle stab")
end)

test("Shared.Weapons covers every Inventory weapon with sane numbers", function()
	for id in Inventory.Weapons do
		local w = Weapons.ById[id]
		expect(w ~= nil, id .. " has data")
		expect(w.Cooldown > 0 and w.Scale > 0 and (w.Hands == 1 or w.Hands == 2), id .. " numbers")
		expect(w.HitFrame > 0 and #w.GripPos == 3 and #w.GripRotDeg == 3, id .. " frame and grip")
		expect(w.IdleClip ~= "" and w.AttackClip ~= "", id .. " clip names")
	end
	expectEq(#Weapons.AppendStats("Nope", {}), 0, "unknown id adds nothing")
end)
