-- The numbers of rare dice and Shiny cards: who needs one, handing them out, what a save may hold, and the words of the menus.
local Server = game:GetService("ServerScriptService").Server
local HowMany = require(game:GetService("ReplicatedStorage").Shared.HowMany)
local Numbers = require(Server.Rules.Numbers)
local ProfileSchema = require(Server.Rules.ProfileSchema)

test("only Mythic, Exclusive and Secret dice and their cards are counted", function()
	local p = ProfileSchema.Default()
	expectEq(Numbers.Missing(p), nil, "starter dice")
	p.Dice.L01, p.Items.ShinyC01 = { Level = 1, Copies = 0 }, 1
	expectEq(Numbers.Missing(p), nil, "a Legendary and a Common card")
	p.Dice.M05, p.Items.ShinyS05 = { Level = 1, Copies = 0 }, 3
	local need = Numbers.Missing(p)
	expect(need.M05 == 1 and need.ShinyS05 == 3, "one die, three cards")
end)

test("two players of one server get the numbers after everybody else's", function()
	local a, b = ProfileSchema.Default(), ProfileSchema.Default()
	a.Items.ShinyS05, b.Items.ShinyS05 = 2, 1
	a.Dice.M05 = { Level = 1, Copies = 0 }
	local old = { ShinyS05 = 40, M05 = "junk" }
	local counts = Numbers.Count(old, { ShinyS05 = 3, M05 = 1 })
	expect(counts.ShinyS05 == 43 and counts.M05 == 1 and old.ShinyS05 == 40, "counted, the old table untouched")
	expect(
		Numbers.Give(a, "ShinyS05", 41, 2) and Numbers.Give(b, "ShinyS05", 43, 1) and Numbers.Give(a, "M05", 1, 1),
		"given"
	)
	expect(a.CardNo.ShinyS05[1] == 41 and a.CardNo.ShinyS05[2] == 42 and b.CardNo.ShinyS05[1] == 43, "each its own")
	expectEq(a.Dice.M05.No, 1, "the first M05")
	expect(Numbers.Missing(a) == nil and not Numbers.Give(a, "M05", 9, 1), "a number stays for ever")
	a.Dice.M05.Level, a.Dice.M05.Copies = 3, 5
	local again = ProfileSchema.Migrate(ProfileSchema.DeepCopy(a))
	expect(again.Dice.M05.No == 1 and again.CardNo.ShinyS05[2] == 42, "saved")
end)

test("a card that left while it was counted takes no number", function()
	local p = ProfileSchema.Default()
	p.Items.ShinyS05 = 1
	expect(Numbers.Give(p, "ShinyS05", 5, 3) and #p.CardNo.ShinyS05 == 1, "only what is still there")
end)

test("a save never holds more numbers than cards", function()
	local clean = Numbers.Clean(
		{ ShinyS05 = { 9, 9, -1, 2, "x", 4 }, ShinyC01 = { 1 }, Nope = { 1 } },
		{ ShinyS05 = 2, ShinyC01 = 1 }
	)
	expect(#clean.ShinyS05 == 2 and clean.ShinyS05[1] == 2 and clean.ShinyS05[2] == 9, "two, sorted")
	expect(clean.ShinyC01 == nil and clean.Nope == nil and next(Numbers.Clean("x", {})) == nil, "nothing else")
end)

test("the words", function()
	expectEq(HowMany.Text("M05", nil, 0), nil, "nothing known")
	expectEq(HowMany.Text("M05", { 3 }, 0), "#3", "the total stays hidden for now")
	expectEq(HowMany.Text("ShinyM05", { 1, 2, 3, 4, 5, 6, 7 }, 0), "#1, #2, #3, #4, #5, #6 ...", "a long row is cut")
end)
