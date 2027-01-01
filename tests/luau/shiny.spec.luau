-- The Shiny look of a die: a card in the Items, switched in the Bag, seen on the board and by others in the lobby, never a stat.
local Server = game:GetService("ServerScriptService").Server
local Bag = require(Server.Rules.Bag)
local Match = require(Server.Rules.Match)
local ProfileSchema = require(Server.Rules.ProfileSchema)
local Rewards = require(Server.Rules.Rewards)
local Roll = require(Server.Rules.Roll)
local RollConfig = require(Server.Config.Roll)
local TradeRules = require(game:GetService("ReplicatedStorage").Shared.TradeRules)
local Followers = require(game:GetService("ReplicatedStorage").Shared.LobbyFollowerLogic)

local function always(n)
	return {
		NextInteger = function(_, lo, hi)
			return if hi == 10_000 then n else lo
		end,
	}
end

test("a lucky die brings its card, one per die and draw", function()
	expectEq(next(Rewards.ShinyLuck({ C01 = 5 }, always(RollConfig.ShinyBp + 1))), nil, "no luck")
	expect(Rewards.ShinyLuck({ C01 = 1 }, always(RollConfig.ShinyBp)).C01, "luck")
	local hits, rng = 0, Random.new(3)
	for _ = 1, 20000 do
		hits += if Rewards.ShinyLuck({ R05 = 1 }, rng).R05 then 1 else 0
	end
	expect(math.abs(hits / 200 - 1) < 0.25, "about 1 in 100, got " .. hits / 200 .. "%")
end)

test("a roll writes the look and tells it on one card", function()
	local p = ProfileSchema.Default()
	p.Gems = 1000
	local ok, _, result = Roll.Buy(p, "Standard", 10, true, always(1))
	expect(ok, "bought")
	local told = 0
	for _, row in result.Results do
		told += if row.Shiny then 1 else 0
	end
	expectEq(told, 1, "ten copies of one die, one Shiny card")
	local id = result.Results[1].Id
	expectEq(p.Items["Shiny" .. id], 1, "one card")
	expectEq(TradeRules.Look(p, id), true, "worn from the start")
end)

test("the switch needs at least one card; without it the look is gone, with a new one it is back", function()
	local p = ProfileSchema.Default()
	expect(Bag.Shape("Shiny", "C01", 1) and not Bag.Shape("Shiny", "C01", 2), "shape")
	local ok, code = Bag.Act(p, "Shiny", "C01", 1)
	expect(not ok and code == "NotOwned", "no card")
	p.Items.ShinyC01 = 1
	expectEq(TradeRules.Look(p, "C01"), true, "on")
	expect(Bag.Act(p, "Shiny", "C01", 1) and TradeRules.Look(p, "C01") == false, "off")
	expectEq(TradeRules.Look(ProfileSchema.Migrate(ProfileSchema.DeepCopy(p)), "C01"), false, "the save keeps it off")
	expect(Bag.Act(p, "Shiny", "C01", 1) and TradeRules.Look(p, "C01") == true, "on again")
	expectEq(p.Items.ShinyC01, 1, "never used up")
	expect(not Bag.Act(p, "Use", "ShinyC01", 1), "no USE")
	p.Items.ShinyC01 = nil
	expectEq(TradeRules.Look(p, "C01"), nil, "traded away")
	p.Items.ShinyM05 = 1
	expect(p.Dice.M05 == nil and not Bag.Act(p, "Shiny", "M05", 1), "a card alone is not the die")
end)

test("a look saved on the die becomes its card, once", function()
	local p = ProfileSchema.Default()
	p.Dice.C01.Shiny, p.Dice.C02.Shiny, p.Items.ShinyC02 = true, false, 1
	local back = ProfileSchema.Migrate(p)
	expect(back.Items.ShinyC01 == 1 and back.Items.ShinyC02 == 2, "cards")
	expect(TradeRules.Look(back, "C01") == true and TradeRules.Look(back, "C02") == false, "switches")
	expectEq(ProfileSchema.Migrate(ProfileSchema.DeepCopy(back)).Items.ShinyC02, 2, "not again")
end)

test("only worn looks reach the match and the lobby", function()
	local match = Match.New(1, Random.new(1), 0, { "C01", "C02", "C03", "C04", "C05" })
	local owner = {
		Dice = { C01 = { Trait = "Sharp3" }, C02 = { ShinyOff = true }, C03 = {} },
		Items = { ShinyC01 = 1, ShinyC02 = 1 },
	}
	Match.SetShiny(match, 1, owner)
	local seat = Match.Seat(match, 1)
	expect(seat.shiny.C01 and not seat.shiny.C02 and not seat.shiny.C03, "seat")
	local value = Followers.encode({ "C01", "C02" }, owner, 5)
	expectEq(value, "*C01:Sharp3,C02", "text")
	local ids, traits, shiny = Followers.parse(value)
	expect(ids[1] == "C01" and traits.C01 == "Sharp3" and shiny.C01 and not shiny.C02, "read back")
end)
