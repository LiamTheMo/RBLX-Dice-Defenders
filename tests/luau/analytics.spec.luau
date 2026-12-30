-- Infrastructure/Analytics: events reach the backend with the right enums, amounts and balances, Settle diffs a profile,
-- funnels and onboarding fire once and in range, buckets and dedupe limit the rate, a throwing backend never propagates.

local Server = game:GetService("ServerScriptService").Server
local Analytics = require(Server.Infrastructure.Analytics)
local ProfileSchema = require(Server.Rules.ProfileSchema)

local now = 0
local calls
local function fake(throwing)
	calls = {}
	local b = {}
	for _, method in { "LogEconomyEvent", "LogOnboardingFunnelStepEvent", "LogFunnelStepEvent", "LogCustomEvent" } do
		b[method] = function(_, player, ...)
			if throwing then
				error("boom")
			end
			table.insert(calls, { method = method, args = { ... } })
		end
	end
	now = 0
	Analytics.SetBackend(b, function()
		return now
	end)
end
local player = { UserId = 7 }

test("onboarding follows the new guide and emits named milestones once", function()
	fake()
	local order = {
		Analytics.Onboard.Joined,
		Analytics.Onboard.RunStarted,
		Analytics.Onboard.FirstSummon,
		Analytics.Onboard.FirstMerge,
		Analytics.Onboard.RunFinished,
		Analytics.Onboard.FirstStageCleared,
		Analytics.Onboard.SecondRunStarted,
	}
	for i, step in order do
		expectEq(step, i, "step order")
		expect(Analytics.Onboarding(player, step), "milestone sent")
		expectEq(calls[i].args[1], i, "reported index")
	end
	expect(not Analytics.Onboarding(player, Analytics.Onboard.RunStarted), "duplicate suppressed")
end)

test("each Guidebook chapter has its own funnel in the current order (a new order needs a new funnel name)", function()
	local config = require(Server.Config.Quests)
	local seen = 0
	for funnel, ids in
		{
			GuidebookV5 = { "G3", "G18", "G2", "S1", "G11", "G19", "G5", "G6", "G9", "GF" },
			Guidebook2V1 = { "G12", "G13", "G14", "G15", "G16", "G17", "G8", "G10", "GF2" },
		}
	do
		for i, id in ids do
			local name, step = Analytics.GuidebookStep(config.List, id)
			expectEq(name, funnel, "funnel of " .. id)
			expectEq(step, i, "step for " .. id)
			seen += 1
		end
	end
	for _, quest in config.List do
		seen -= if quest.Guide or quest.GuideFinal then 1 else 0
	end
	expectEq(seen, 0, "every guide step is in a funnel")
	expectEq((Analytics.GuidebookStep(config.List, "DA3")), nil, "a daily quest is in none")
end)

test("the first-match funnel stops at the first hint the player has not done", function()
	fake()
	Analytics.FirstMatch(player, { true, true, false, false, false, true })
	expectEq(#calls, 2, "2x speed alone does not mark the merge as done")
	Analytics.FirstMatch(player, { true, true, true, true, false, true })
	expectEq(#calls, 4, "only the new steps are sent")
	expectEq(calls[4].args[4], "First Merge", "name")
	Analytics.FirstMatch(player, { true, true, true, true, true, true })
	expectEq(calls[6].args[3], 6, "the early speed press counts once the rest is done")
end)

test("every first-match hint the player acts on is in the funnel", function()
	local Steps =
		require(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.OnboardingSteps).Steps
	local acts = 0
	for _, step in Steps do
		acts += if step.Done then 1 else 0 -- Hearts has no Done: it is a timed note
	end
	expectEq(#Analytics.FirstMatchSteps, acts + 1, "one funnel step per hint, after Run Started")
end)

test("Source and Sink: enums, positive amount, ending balance, sku and fields", function()
	fake()
	expect(
		Analytics.Source(player, Analytics.Currency.Gems, 50, 150, Analytics.Reason.CodeRedeem, { fields = { "X", 3 } }),
		"sent"
	)
	expect(Analytics.Sink(player, Analytics.Currency.Gold, 20, 80, Analytics.Reason.DieUpgrade), "sent")
	expectEq(calls[1].method, "LogEconomyEvent", "method")
	expectEq(
		snap(calls[1].args),
		snap({
			Enum.AnalyticsEconomyFlowType.Source,
			"Gems",
			50,
			150,
			"Gameplay",
			"CodeRedeem",
			{ CustomField01 = "X", CustomField02 = "3" },
		}),
		"source args"
	)
	expectEq(calls[2].args[1], Enum.AnalyticsEconomyFlowType.Sink, "sink flow")
	expect(not Analytics.Source(player, "Bananas", 5, 5, Analytics.Reason.RunPayout), "unknown currency refused")
	expect(not Analytics.Source(player, "Gems", -5, 5, Analytics.Reason.RunPayout), "negative refused")
	expect(not Analytics.Source(player, "Gems", 5, 5, "Nope"), "unknown reason refused")
	expectEq(#calls, 2, "only the two valid events went out")
end)

test("Settle: a mixed change is one event per moved balance with the profile's balances", function()
	fake()
	local p = ProfileSchema.Default()
	p.Gems = 1000
	local before = Analytics.Snap(p)
	p.Gems = 900
	p.Items.TabletCommon = 3
	p.Items.GoldPouch = 1
	local sent = Analytics.Settle(player, p, before, Analytics.Reason.ShopBuy, { sku = "TabCommon10" })
	expectEq(sent, 3, "gems sink, shards source, consumables source")
	local byCurrency = {}
	for _, c in calls do
		byCurrency[c.args[2]] = c.args
	end
	expectEq(byCurrency.Gems[1], Enum.AnalyticsEconomyFlowType.Sink, "gems sink")
	expectEq(byCurrency.Gems[3], 100, "amount positive")
	expectEq(byCurrency.Gems[4], 900, "balance after")
	expectEq(byCurrency.Gems[6], "TabCommon10", "sku override")
	expectEq(byCurrency.Tablets[4], 3, "shard group balance")
	expectEq(byCurrency.Tablets[7].CustomField03, "TabletCommon", "item id in field 3")
	expectEq(byCurrency.Consumables[7].CustomField03, "GoldPouch", "consumable id")
	expectEq(byCurrency.Gems[7], nil, "currency rows have no field 3")
	expectEq(Analytics.Settle(player, p, Analytics.Snap(p), Analytics.Reason.RollBuy), 0, "no change, no events")
end)

test("Settle: dice copies and DR move as events", function()
	fake()
	local p = ProfileSchema.Default()
	local before = Analytics.Snap(p)
	p.Rating.DR += 30
	p.Dice.Zzz = { Level = 1, Copies = 4 }
	Analytics.Settle(player, p, before, Analytics.Reason.DuelPayout)
	local seen = {}
	for _, c in calls do
		seen[c.args[2]] = c.args[3]
	end
	expectEq(seen.DR, 30, "DR delta")
	expectEq(seen.DiceCopies, 5, "one unlock plus four copies")
end)

test("Purchase: IAP once per PurchaseId, retries never log again", function()
	fake()
	local p = ProfileSchema.Default()
	local before = Analytics.Snap(p)
	p.Gems = 400
	expectEq(Analytics.Purchase(player, p, before, "Gems400", "rcpt-1", 99), 1, "first")
	expectEq(calls[1].args[5], "IAP", "IAP transaction type")
	expectEq(calls[1].args[6], "Gems400", "offer sku")
	expectEq(calls[1].args[7].CustomField02, "99", "robux price field")
	expectEq(Analytics.Purchase(player, p, before, "Gems400", "rcpt-1", 99), 0, "same receipt")
	expectEq(Analytics.Purchase(player, p, before, "Gems400", "rcpt-2", 99), 1, "another receipt")
end)

test("Settle: caller fields keep their columns on currency and item rows", function()
	fake()
	local p = ProfileSchema.Default()
	local before = Analytics.Snap(p)
	p.Gems = 5
	p.Items.TabletCommon += 1 -- the default profile already holds the starter one
	Analytics.Settle(player, p, before, Analytics.Reason.RollBuy, { fields = { "Std", "2" } })
	for _, c in calls do
		expectEq(c.args[7].CustomField01, "Std", "field 1 stable")
		expectEq(c.args[7].CustomField02, "2", "field 2 stable")
	end
	expectEq(calls[#calls].args[7].CustomField03, "TabletCommon", "item id last")
	fake()
	Analytics.Purchase(player, p, before, "Gems400", "rcpt-9", 99)
	for _, c in calls do
		expectEq(c.args[7].CustomField02, "99", "robux in field 2 on every row")
	end
end)

test("Global bucket: server-wide budget of 120 + 20 per player, drops counted", function()
	local b = {}
	for _, method in { "LogEconomyEvent", "LogOnboardingFunnelStepEvent", "LogCustomEvent" } do
		b[method] = function() end
	end
	now = 0
	Analytics.SetBackend(b, function()
		return now
	end, function()
		return 1
	end)
	local sent = 0
	for i = 1, 200 do
		if Analytics.Source({ UserId = i }, "Gems", 1, 1, Analytics.Reason.RunPayout) then
			sent += 1
		end
	end
	expectEq(sent, 140, "120 + 20 * 1 burst")
	expectEq(Analytics.Stats().dropped, 60, "global drops counted")
	now = 6 -- 140 / 60 per second
	expect(Analytics.Source({ UserId = 999 }, "Gems", 1, 1, Analytics.Reason.RunPayout), "refilled")
end)

test("Custom: value default, NaN refused", function()
	fake()
	Analytics.Custom(player, Analytics.Event.RunWaves, 12, { "Coop", "Lost" })
	Analytics.Custom(player, "Plain")
	expectEq(calls[1].args[1], "RunWaves", "name")
	expectEq(calls[1].args[2], 12, "value")
	expectEq(calls[1].args[3].CustomField02, "Lost", "field")
	expectEq(calls[2].args[2], 1, "default value")
	expect(not Analytics.Custom(player, "X", 0 / 0), "NaN refused")
	for runs, name in { "Run 1", "Run 2", "Run 3-5", "Run 3-5", "Run 3-5", "Run 6+" } do
		expectEq(Analytics.RunBucket(runs), name, "which run")
	end
end)

test("Rate limit: burst then refill; another player is independent", function()
	fake()
	local sent = 0
	for _ = 1, 50 do
		if Analytics.Source(player, "Gems", 1, 1, Analytics.Reason.RunPayout) then
			sent += 1
		end
	end
	expectEq(sent, 30, "economy burst")
	expect(Analytics.Source({ UserId = 8 }, "Gems", 1, 1, Analytics.Reason.RunPayout), "other player")
	now = 4 -- 0.5 token per second
	expect(Analytics.Source(player, "Gems", 1, 1, Analytics.Reason.RunPayout), "refilled")
	expect(Analytics.Source(player, "Gems", 1, 1, Analytics.Reason.RunPayout), "refilled twice")
	expect(not Analytics.Source(player, "Gems", 1, 1, Analytics.Reason.RunPayout), "then empty")
	expect(Analytics.Stats().dropped >= 20, "drops counted")
end)

test("A throwing backend never propagates and pauses after repeated failures", function()
	fake(true)
	for _ = 1, 8 do
		local ok = pcall(function()
			Analytics.Source(player, "Gems", 1, 1, Analytics.Reason.RunPayout)
			Analytics.Custom(player, "A")
			Analytics.Settle(player, ProfileSchema.Default(), Analytics.Snap({ Gems = 5 }), Analytics.Reason.RollBuy)
		end)
		expect(ok, "no throw")
	end
	expect(Analytics.Stats().errors >= 5, "errors counted")
	local errors = Analytics.Stats().errors
	Analytics.Source(player, "Gems", 1, 1, Analytics.Reason.RunPayout)
	expectEq(Analytics.Stats().errors, errors, "paused: the backend is not called again")
	Analytics.SetBackend(nil)
	expect(pcall(Analytics.Source, player, "Gems", 1, 1, Analytics.Reason.RunPayout), "missing service: no throw")
end)

test("Settle: Trait Crystals gained and spent are logged", function()
	fake()
	local p = ProfileSchema.Default()
	p.TraitCrystals = 5
	local before = Analytics.Snap(p)
	p.TraitCrystals = 2
	Analytics.Settle(player, p, before, Analytics.Reason.DieUpgrade)
	local last = calls[#calls].args
	expectEq(last[1], Enum.AnalyticsEconomyFlowType.Sink, "reroll is a sink")
	expectEq(last[2], "TraitCrystals", "currency")
	expectEq(last[3], 3, "amount")
	expectEq(last[4], 2, "balance after")
end)

test("Canonical tables stay within Roblox limits", function()
	local n = 0
	for _ in Analytics.Currency do
		n += 1
	end
	expect(n <= 10, "at most 10 currencies")
	expect(Analytics.Funnels == nil, "funnels are called by name, there is no registry to outgrow")
	expect(#Analytics.Onboard == 0 and Analytics.Onboard.FirstStageCleared == 6, "onboarding steps are named constants")
end)
