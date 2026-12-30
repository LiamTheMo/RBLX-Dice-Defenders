-- Odyssey Pass menu logic: which card is which, what waits, and the season's edges.

local PassLogic = require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Pass.PassLogic)
local Catalog = require(game:GetService("ServerScriptService").Server.Rules.Catalog)

local function pass(level, free, paid, premium)
	return { Level = level, Into = 0, Free = free, Paid = paid, Premium = premium }
end

test("cards", function()
	local p = pass(3, 2, 0, false)
	expectEq(PassLogic.cell(p, 2, false), "Claimed", "free, claimed")
	expectEq(PassLogic.cell(p, 3, false), "Ready", "free, reached")
	expectEq(PassLogic.cell(p, 4, false), "Ahead", "free, not reached")
	expectEq(PassLogic.cell(p, 1, true), "Locked", "premium row without Premium")
	expectEq(PassLogic.claimable(p), 1, "only the free row counts")
	p.Premium = true
	expectEq(PassLogic.cell(p, 1, true), "Ready", "premium row opens at once")
	expectEq(PassLogic.claimable(p), 4, "both rows")
	expectEq(PassLogic.claimable(nil), 0, "no pass yet")
end)

test("the real season", function()
	local catalog = Catalog.Build()
	local ends = catalog.Pass.EndsAt
	local function state(p, now)
		return PassLogic.state(catalog, { Pass = p }, now)
	end
	local s = state(pass(40, 0, 0, false), ends - 86400 * 3)
	expectEq(s.Ends, "Ends in 3d", "days")
	expectEq(s.CanBuy and s.CanSkip, true, "level 40 may still skip 10")
	expectEq(s.PremiumPrice, 499, "Premium price")
	expectEq(s.SkipPrice, 499, "skip price")
	expectEq(state(pass(41, 0, 0, false), ends - 60).CanSkip, false, "never sells fewer levels than it says")
	expectEq(state(pass(5, 0, 0, false), ends).CanBuy, false, "nothing is sold after the end")
	expectEq(state(pass(50, 0, 0, true), ends - 60).XpText, "ALL LEVELS REACHED", "full")
	for n, row in catalog.Pass.Levels do
		for _, lines in { row.Free, row.Paid } do
			expect(PassLogic.chip(lines).Text ~= "", "a picture for level " .. n)
			expect(PassLogic.words(lines, function()
				return "Item"
			end) ~= "", "words for level " .. n)
		end
	end
	expectEq(PassLogic.chip(catalog.Pass.Levels[50].Paid).Text, "SHINY", "level 50 shows the Shiny look")

	local open, shut = { FeatureAccess = { EventUruk = true } }, { FeatureAccess = {} }
	expectEq(PassLogic.shown(catalog, { Pass = pass(1, 1, 0, false) }, shut, ends - 60), false, "locked event: no tile")
	expectEq(PassLogic.shown(catalog, { Pass = pass(1, 1, 0, false) }, open, ends - 60), true, "tile")
	expectEq(PassLogic.shown(catalog, { Pass = pass(1, 1, 0, false) }, open, ends), false, "ended")
	expectEq(
		PassLogic.shown(catalog, { Pass = pass(2, 1, 0, false) }, open, ends),
		true,
		"ended, still something to claim"
	)
end)
