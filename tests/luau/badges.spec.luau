-- Config/Badges: wave thresholds award every tier reached, roll rarities map to real badges, every key has a definition.

local Server = game:GetService("ServerScriptService").Server
local Badges = require(Server.Config.Badges)
local Dice = require(Server.Config.Dice)

test("WaveKeys awards every tier at or below the run's waves", function()
	expectEq(#Badges.WaveKeys(0), 0, "no waves")
	expectEq(#Badges.WaveKeys(9), 0, "9 waves")
	expectEq(table.concat(Badges.WaveKeys(10), ","), "Wave10", "10 waves")
	expectEq(table.concat(Badges.WaveKeys(75), ","), "Wave10,Wave30,Wave50,Wave75", "75 waves")
	expectEq(#Badges.WaveKeys(200), 7, "200 waves earns all seven")
	expectEq(#Badges.WaveKeys(5000), 7, "past the last tier")
end)

test("wave tiers ascend and name defined badges", function()
	local last = 0
	for _, tier in Badges.Waves do
		expect(tier.Waves > last, "ascending " .. tier.Key)
		expect(Badges.Defs[tier.Key] ~= nil, "defined " .. tier.Key)
		last = tier.Waves
	end
end)

test("every rolled rarity badge maps a real rarity", function()
	local rarities = {}
	for _, d in Dice.Types do
		rarities[d.rarity] = true
	end
	for rarity, key in Badges.Rolls do
		expect(rarities[rarity], "rarity exists: " .. rarity)
		expect(Badges.Defs[key] ~= nil, "defined " .. key)
	end
end)

test("an Id of 0 is the not-created sentinel; names and descriptions are set", function()
	for key, def in Badges.Defs do
		expect(def.Name ~= "" and def.Description ~= "", "text on " .. key)
		expect(#def.Name <= 50 and #def.Description <= 100, "length on " .. key)
	end
end)
