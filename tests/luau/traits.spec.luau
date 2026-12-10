local Server = game:GetService("ServerScriptService").Server
local Traits = require(Server.Rules.Traits)
local Match = require(Server.Rules.Match)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local TraitDefs = require(game:GetService("ReplicatedStorage").Shared.TraitDefs)

test("a reroll spends a crystal and stores a known trait on the die", function()
	local p = ProfileSchema.Default()
	p.TraitCrystals = 3
	local ok, id = Traits.Reroll(p, "C01", Random.new(1))
	expect(ok, "rolled")
	expect(TraitDefs.ById[id] ~= nil and p.Dice.C01.Trait == id, "stored")
	expectEq(p.TraitCrystals, 2, "one crystal spent")
	expectEq(Traits.Of(p).C01, id, "Of reads it")
end)

test("a reroll is refused without crystals, for unknown or unowned dice, and changes nothing", function()
	local p = ProfileSchema.Default()
	local ok, code = Traits.Reroll(p, "C01", Random.new(1))
	expect(not ok and code == "NoCrystals", "no crystals")
	p.TraitCrystals = 5
	expectEq(select(2, Traits.Reroll(p, "ZZ", Random.new(1))), "UnknownDie", "unknown")
	expectEq(select(2, Traits.Reroll(p, "M01", Random.new(1))), "NotOwned", "not owned")
	expectEq(p.TraitCrystals, 5, "untouched")
end)

test("odds follow the rarity weights and every trait can roll", function()
	local rng, seen, common = Random.new(7), {}, 0
	for _ = 1, 4000 do
		local t = TraitDefs.Pick(rng:NextNumber(), rng:NextNumber())
		seen[t.Id] = true
		if t.Rarity == "Common" then
			common += 1
		end
	end
	for _, t in TraitDefs.List do
		expect(seen[t.Id], t.Id .. " can roll")
	end
	expect(common > 1700 and common < 2300, "about half Common, got " .. common)
end)

test("a trait raises the die's damage in a match and survives a profile clean", function()
	local plain = Match.New(1, Random.new(1), 0, { "C01" })
	local traited = Match.New(1, Random.new(1), 0, { "C01" }, nil, nil, nil, nil, nil, { C01 = "Apex" })
	expectEq(Match.ClassMul(traited, "C01"), Match.ClassMul(plain, "C01") * 1.5, "Apex +50% damage")
	expectEq(Match.Trait(traited, "C01").Spd, 0.25, "and +25% attack speed")
	local p = ProfileSchema.Default()
	p.Dice.C01.Trait = "Apex"
	p.Dice.C02.Trait = "Bogus"
	local back = ProfileSchema.Migrate(p)
	expectEq(back.Dice.C01.Trait, "Apex", "kept")
	expectEq(back.Dice.C02.Trait, nil, "unknown dropped")
end)
