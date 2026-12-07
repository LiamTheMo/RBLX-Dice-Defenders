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
	for _, method in { "LogEconomyEvent", "LogFunnelStepEvent", "LogOnboardingFunnelStepEvent", "LogCustomEvent" } do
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
	expectEq(sent, 3, "gems sink, tablets source, consumables source")
	local byCurrency = {}
	for _, c in calls do
		byCurrency[c.args[2]] = c.args
	end
	expectEq(byCurrency.Gems[1], Enum.AnalyticsEconomyFlowType.Sink, "gems sink")
	expectEq(byCurrency.Gems[3], 100, "amount positive")
	expectEq(byCurrency.Gems[4], 900, "balance after")
	expectEq(byCurrency.Gems[6], "TabCommon10", "sku override")
	expectEq(byCurrency.Tablets[4], 3, "tablet group balance")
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
	p.Items.TabletCommon = 1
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

test("Onboarding: in range, once, forward only", function()
	fake()
	expect(Analytics.Onboarding(player, Analytics.Onboard.Joined), "step 1")
	expect(not Analytics.Onboarding(player, Analytics.Onboard.Joined), "repeat")
	expect(not Analytics.Onboarding(player, 0), "zero")
	expect(not Analytics.Onboarding(player, 99), "past the last")
	expect(Analytics.Onboarding(player, Analytics.Onboard.Wave5), "skipping ahead is fine")
	expect(not Analytics.Onboarding(player, Analytics.Onboard.FirstRoll), "going back is refused")
	expectEq(#calls, 2, "two sent")
	expectEq(calls[1].method, "LogOnboardingFunnelStepEvent", "method")
	expectEq(calls[1].args[1], 1, "step")
	expectEq(calls[1].args[2], "Joined", "name")
end)
test("Onboarding: the tutorial ends at the reward claim, not at the end of its gameplay", function()
	fake()
	Analytics.TutorialRewardReady(player, { Tutorial = { Stage = "Gift" } })
	expectEq(#calls, 1, "only RewardReady while the reward is unclaimed")
	expectEq(calls[1].args[1], Analytics.Onboard.RewardReady, "step 7")
	expectEq(calls[1].args[2], "RewardReady", "named for what happened")
	expectEq(Analytics.Onboard.QuestClaimed, Analytics.Onboard.RewardReady + 1, "finished comes after")
	expect(Analytics.Onboarding(player, Analytics.Onboard.QuestClaimed), "the claim sends the last step")
	expectEq(calls[2].args[2], "QuestClaimed", "step 8 name")
	fake()
	Analytics.TutorialRewardReady(player, { Tutorial = { Stage = "Done" } })
	expectEq(#calls, 2, "reward already claimed: both steps go out together")
end)

test("Funnel: step 1 opens a session, steps fire once, the last step closes it", function()
	fake()
	local F, S = Analytics.Funnels.Waves, Analytics.Steps.Waves
	expect(Analytics.Funnel(player, F, S.Wave10), "start")
	expect(Analytics.Funnel(player, F, S.Wave30), "wave 30")
	expect(not Analytics.Funnel(player, F, S.Wave30), "wave 30 once")
	expect(Analytics.Funnel(player, F, S.Wave70), "end")
	expectEq(calls[1].args[1], "Waves", "funnel name")
	expectEq(calls[1].args[2], calls[2].args[2], "same session id")
	expectEq(calls[3].args[3], 4, "step number")
	expectEq(calls[3].args[4], "Wave70", "step name")
	expect(Analytics.Funnel(player, F, S.Wave10), "the next traversal")
	expect(calls[4].args[2] ~= calls[1].args[2], "a new session id")
	expect(not Analytics.Funnel(player, "Nope", 1), "unknown funnel")
	expect(not Analytics.Funnel(player, F, 99), "step out of range")
end)

test("Client keys: only the allowlist opens a step", function()
	fake()
	expect(Analytics.IsClientKey("ShopOpened") and not Analytics.IsClientKey("Purchased"), "allowlist")
	expect(not Analytics.IsClientKey(5), "not a string")
	expect(Analytics.Client(player, "ShopOpened"), "known key")
	expect(not Analytics.Client(player, "Gems"), "unknown key")
	expectEq(calls[1].args[1], "Shop", "funnel")
end)

test("Tutorial funnel: the server opens it, two client moments join it, the run start closes it", function()
	fake()
	local S = Analytics.Steps.Tutorial
	expect(Analytics.Funnel(player, "Tutorial", S.RollDone), "roll done opens a traversal")
	expect(Analytics.Client(player, "TutorialRevealClosed"), "reveal closed joins it")
	expect(Analytics.Client(player, "TutorialPlayOpened"), "play opened joins it")
	expect(Analytics.Funnel(player, "Tutorial", S.RunStarted), "run started closes it")
	expectEq(calls[1].args[2], calls[4].args[2], "one traversal id")
	expectEq(calls[4].args[4], "RunStarted", "last step name")
end)

test("Funnel: a client cannot restart a funnel opened less than 10 s ago", function()
	fake()
	expect(Analytics.Client(player, "ShopOpened"), "first")
	expect(not Analytics.Client(player, "ShopOpened"), "repeat inside 10 s")
	now = 11
	expect(Analytics.Client(player, "ShopOpened"), "after 10 s")
	expect(Analytics.Funnel(player, "Shop", 1), "the server may always restart")
end)

test("Global bucket: server-wide budget of 120 + 20 per player, drops counted", function()
	local b = {}
	for _, method in { "LogEconomyEvent", "LogFunnelStepEvent", "LogOnboardingFunnelStepEvent", "LogCustomEvent" } do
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
			Analytics.Funnel(player, "Shop", 1)
			Analytics.Onboarding(player, 1)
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

test("Canonical tables stay within Roblox limits", function()
	local n = 0
	for _ in Analytics.Currency do
		n += 1
	end
	expect(n <= 10, "at most 10 currencies")
	n = 0
	for _ in Analytics.Funnels do
		n += 1
	end
	expect(n <= 9, "at most 9 recurring funnels")
end)
