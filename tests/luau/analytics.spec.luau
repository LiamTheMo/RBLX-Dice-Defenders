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
	for _, method in { "LogEconomyEvent", "LogFunnelStepEvent", "LogCustomEvent" } do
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

test("each Guidebook chapter has its own funnel in the current order (a new order needs a new funnel name)", function()
	local config = require(Server.Config.Quests)
	local seen = 0
	for funnel, ids in
		{
			GuidebookV6 = { "G3", "G18", "G2", "S1", "G11", "G19", "G5", "G6", "G9", "GF" },
			Guidebook2V2 = { "G12", "G13", "G14", "G15", "G16", "G17", "G8", "G10", "GF2" },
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

-- The steps sent of one funnel, in order.
local function sent(funnel: string): { string }
	local names = {}
	for _, call in calls do
		if call.args[1] == funnel then
			table.insert(names, call.args[4])
			expectEq(call.args[3], #names, "step numbers in order")
		end
	end
	return names
end

test("the new-player funnels: in order, each step once over many sessions, never an older player, no Duel", function()
	fake()
	local loaded = nil
	local p = { UserId = 9 }
	function p:GetAttribute()
		return loaded
	end
	local profile = {
		Funnels = {},
		RunsPlayed = 0,
		Lent = "",
		Login = { Streak = 0 },
		Stats = { Merges = 0, Summons = 0, Rolls = 0 },
		StagesCleared = {},
	}
	Analytics.Progress(p, profile)
	expectEq(#calls, 1, "Joined only: the loading screen is still up")
	loaded = true
	Analytics.Progress(
		p,
		profile,
		{ mode = "Duel", wave = 9, phase = "Playing" },
		{ summons = 5, merges = 2, bossKills = 1, pressed = true }
	)
	expectEq(table.concat(sent("OnboardingV2"), ","), "Joined,Game Loaded", "a Duel is no run")
	profile.Stats.Rolls = 5
	Analytics.Progress(p, profile)
	local match, seat = { mode = "Solo", wave = 5, phase = "Playing" }, { summons = 1, bossKills = 0 }
	profile.Lent = "L08"
	Analytics.Progress(p, profile, match, seat)
	expectEq(sent("OnboardingV2")[4], "First Summon")
	expectEq(#sent("OnboardingV2"), 4, "stops at the merge though wave 5 is there")
	expectEq(table.concat(sent("FirstRollV1"), ","), "Game Loaded,Rolled Before Playing,First Run Started")
	seat.merges, seat.bossKills = 1, 1
	Analytics.Progress(p, profile, match, seat)
	expectEq(#sent("FirstBossV1"), 1, "beaten, but the star was never pressed")
	seat.pressed = true
	Analytics.Progress(p, profile, match, seat)
	Analytics.Progress(p, profile, match, seat)
	expectEq(#sent("FirstBossV1"), 3, "pressed and beaten")
	expectEq(#sent("OnboardingV2"), 6, "each step once")
	profile.RunsPlayed, profile.Stats.Merges, profile.StagesCleared.W1S1 = 1, 1, true
	match.phase = "Ended"
	Analytics.Progress(p, profile, match, seat)
	expectEq(#sent("OnboardingV2"), 8, "the finished run is not the second run")
	Analytics.Progress(p, profile, { mode = "Coop", wave = 0, phase = "Playing" }, { summons = 0, bossKills = 0 })
	expectEq(sent("OnboardingV2")[9], "Second Run Started")
	profile.Login.Streak = 1
	Analytics.Progress(p, profile)
	profile.Login.Streak, profile.Lent = 2, ""
	Analytics.Progress(p, profile)
	expectEq(table.concat(sent("ComeBackV1"), ","), "Die Borrowed,Day 1 Claimed,Day 2 Claimed")
	local n = #calls
	Analytics.Progress(p, { StagesCleared = { W1S1 = true } })
	Analytics.Progress(p, nil)
	expectEq(#calls, n, "older players and a missing profile send nothing")
	local funnels = 2 -- the two Guidebook chapters
	for _ in Analytics.Steps do
		funnels += 1
	end
	expect(funnels <= 10, "Roblox shows ten funnels")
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
	for _, method in { "LogEconomyEvent", "LogCustomEvent" } do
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
end)
