-- The single source of truth for Roblox AnalyticsService (docs/ANALYTICS_PLAN.md). Server only: AnalyticsService
-- no-ops in a LocalScript and in Studio. Every call is wrapped in pcall, validated, rate limited and de-duplicated, so
-- analytics can never break gameplay or exceed the per-place request cap. Call sites use the constants below, never raw
-- strings, and fire events from the SERVICE layer after a Rules function succeeded (Rules stay pure).
--
--   Economy (preferred, one pair of calls per player action):
--     local before = Analytics.Snap(profile)            -- BEFORE the rule runs
--     local ok, code = Rule(profile, ...)
--     if ok then Analytics.Settle(player, profile, before, Analytics.Reason.RollBuy, { fields = { "Standard" } }) end

local Analytics = {}

-- Canonical names ----------------------------------------------------------------------------------------------------

-- At most 10 currencies per place (Roblox cap); items and dice are folded into three groups, the item id is a field.
Analytics.Currency = table.freeze({
	Gold = "Gold",
	Gems = "Gems",
	Xp = "Xp",
	DR = "DR", -- Dice Rating (Profile.Rating.DR)
	Tablets = "Tablets", -- every TabletX item; CustomField01 = item id
	Consumables = "Consumables", -- GoldPouch and any other non-shard item; CustomField01 = item id
	DiceCopies = "DiceCopies", -- sum of (1 + Copies) over owned dice: rolls gain it, level-ups spend it
	RaidTokens = "RaidTokens", -- Profile.RaidTokens: raid clears gain it, a raid evolution spends it
	Lapis = "Lapis", -- Profile.Lapis: event mode clears gain it, the event banner spends it (the tenth and last currency Roblox allows)
	TraitCrystals = "TraitCrystals", -- Profile.TraitCrystals: run drops and shop gain it, the Trait Reroll spends it
})

-- transactionType values (the names of Enum.AnalyticsEconomyTransactionType).
Analytics.Tx = table.freeze({
	IAP = "IAP",
	TimedReward = "TimedReward",
	Shop = "Shop",
	Gameplay = "Gameplay",
})

-- Why a balance moved. The reason is the itemSku of Settle events (stable, few values); detail goes in custom fields.
-- Value = default transactionType.
local REASONS = {
	RunPayout = "Gameplay", -- Quests.SettleRun: Gold, Gems, Xp and random shard drops
	DuelPayout = "Gameplay", -- DuelSettle.Run: DR delta, Gold, Xp, Gems
	QuestClaim = "Gameplay", -- Claims: daily/weekly quest, achievement, mastery
	MilestoneClaim = "Gameplay", -- Claims: play milestones
	AfkReward = "TimedReward", -- Services/AwayService: the AFK chamber's payments
	LoginClaim = "TimedReward", -- Claims: daily login streak reward
	CodeRedeem = "Gameplay", -- Rules/Redeem promo code
	RollBuy = "Shop", -- Rules/Roll.Buy: Gems -> dice
	DieUpgrade = "Gameplay", -- Rules/Upgrade.Die: Gold + copies -> level
	TraitReroll = "Gameplay", -- Rules/Traits.Reroll: a Trait Crystal -> a new trait
	BagSell = "Shop", -- Bag Sell: items -> Gold
	BagUse = "Gameplay", -- Bag Use: item -> bundle (pouch, tome)
	BagTablet = "Gameplay", -- BagAction "Tablet": shard -> die copies
	ShopBuy = "Shop", -- Rules/Shop.Buy with Gold or Gems (itemSku = offerId)
	ShopIAP = "IAP", -- Robux receipt (itemSku = offerId)
	RevampRefund = "Gameplay", -- Rules/Refund: the one-time revamp refund (Gems + Gold, dice reset to the starters)
	GlobalGift = "TimedReward", -- Rules/Gift: an admin gift for every player (itemSku = GlobalGift, field = gift id)
}
Analytics.Reason = table.freeze((function()
	local names = {}
	for name in REASONS do
		names[name] = name
	end
	return names
end)())

-- Custom event names (at most 100 per place; prefer fields). RunWaves: the wave a run ended on.
Analytics.Event = table.freeze({ RunWaves = "RunWaves" })

-- Limits --------------------------------------------------------------------------------------------------------------

-- Token buckets per player: burst, refill per second. Place cap is 120 + 20 * CCU requests per minute (all events).
local BUCKETS = {
	economy = { burst = 30, perSecond = 0.5 },
	funnel = { burst = 20, perSecond = 0.25 }, -- custom events
}
-- One server-wide bucket too: Roblox budgets about 120 + 20 * players events per minute for the whole server.
local GLOBAL_BASE, GLOBAL_PER_PLAYER = 120, 20
local DEDUPE_KEEP = 64 -- remembered dedupe keys per player
local MAX_FIELD_CHARS = 50
local FAIL_LIMIT, FAIL_PAUSE = 5, 60 -- consecutive backend errors before a pause (seconds)

-- State ---------------------------------------------------------------------------------------------------------------

local WEAK = { __mode = "k" } -- keyed by Player: a leaving player's entries are collected, Forget just frees them sooner
local backend: any = nil
local clock: () -> number = os.clock
local buckets = setmetatable({}, WEAK) -- [player] = { [category] = { tokens, at } }
local dedupe = setmetatable({}, WEAK) -- [player] = { set, list }
local playerCount: () -> number = function()
	local ok, n = pcall(function()
		return #game:GetService("Players"):GetPlayers()
	end)
	return if ok and type(n) == "number" then n else 0
end
local globalBucket = nil :: { tokens: number, at: number }?
local failures, pausedUntil = 0, 0
local stats = { sent = 0, dropped = 0, errors = 0 }
local customNames, customCount = {}, 0

local function getBackend()
	if backend == nil then
		local ok, service = pcall(function()
			return game:GetService("AnalyticsService")
		end)
		backend = if ok then service else false
	end
	return backend
end

-- Swaps the AnalyticsService for a fake with the same four methods (called with `:`), optionally with a clock
-- (seconds) and a player count function. For specs and Studio-less runs. Clears all state.
function Analytics.SetBackend(fake: any, fakeClock: (() -> number)?, fakeCount: (() -> number)?)
	backend = if fake == nil then nil else fake
	clock = fakeClock or os.clock
	if fakeCount then
		playerCount = fakeCount
	end
	Analytics.Reset()
end

-- Clears buckets, dedupe, counters and the error pause (keeps the backend).
function Analytics.Reset()
	buckets, dedupe = setmetatable({}, WEAK), setmetatable({}, WEAK)
	failures, pausedUntil = 0, 0
	globalBucket = nil
	stats = { sent = 0, dropped = 0, errors = 0 }
	customNames, customCount = {}, 0
end

-- Frees a player's state (call from PlayerRemoving; optional, tables are weak).
function Analytics.Forget(player: any)
	buckets[player], dedupe[player] = nil, nil
end

-- { sent, dropped, errors } since the last Reset: dropped = rate limited, invalid, duplicate or paused.
function Analytics.Stats()
	return table.clone(stats)
end

local function take(player, category: string): boolean
	local spec = BUCKETS[category]
	local now = clock()
	local perPlayer = buckets[player]
	if perPlayer == nil then
		perPlayer = {}
		buckets[player] = perPlayer
	end
	local bucket = perPlayer[category]
	if bucket == nil then
		bucket = { tokens = spec.burst, at = now }
		perPlayer[category] = bucket
	end
	bucket.tokens = math.min(spec.burst, bucket.tokens + math.max(0, now - bucket.at) * spec.perSecond)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function takeGlobal(): boolean
	local ok, n = pcall(playerCount)
	local budget = GLOBAL_BASE + GLOBAL_PER_PLAYER * math.max(0, if ok and type(n) == "number" then n else 0)
	local now = clock()
	local bucket = globalBucket
	if bucket == nil then
		bucket = { tokens = budget, at = now }
		globalBucket = bucket
	end
	bucket.tokens = math.min(budget, bucket.tokens + math.max(0, now - bucket.at) * budget / 60)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- True the first time (player, key) is seen, false after (the last DEDUPE_KEEP keys per player are remembered).
local function firstTime(player, key: string): boolean
	local seen = dedupe[player]
	if seen == nil then
		seen = { set = {}, list = {} }
		dedupe[player] = seen
	end
	if seen.set[key] then
		return false
	end
	seen.set[key] = true
	table.insert(seen.list, key)
	if #seen.list > DEDUPE_KEEP then
		seen.set[table.remove(seen.list, 1)] = nil
	end
	return true
end

-- Array {a, b, c} -> { CustomField01 = "a", ... }: strings only, at most 3 (Settle keeps 03 for the item id), each cut to MAX_FIELD_CHARS.
local function fieldsOf(list: any): { [string]: string }?
	if type(list) ~= "table" then
		return nil
	end
	local out, any = {}, false
	for i = 1, 3 do
		if list[i] ~= nil then
			out[string.format("CustomField%02d", i)] = string.sub(tostring(list[i]), 1, MAX_FIELD_CHARS)
			any = true
		end
	end
	return if any then out else nil
end

-- Calls backend[method] under pcall. False when rate limited, paused or failed; never throws.
local function send(player, category: string, method: string, ...): boolean
	local now = clock()
	local service = getBackend()
	if not service or now < pausedUntil or type(player) ~= "table" and typeof(player) ~= "Instance" then
		stats.dropped += 1
		return false
	end
	if not take(player, category) or not takeGlobal() then
		stats.dropped += 1
		return false
	end
	local ok, err = pcall(service[method], service, player, ...)
	if ok then
		failures = 0
		stats.sent += 1
		return true
	end
	stats.errors += 1
	failures += 1
	if failures >= FAIL_LIMIT then
		failures, pausedUntil = 0, now + FAIL_PAUSE
		pcall(warn, "[Analytics] backend failing, paused: " .. tostring(err)) -- warn may be absent headless
	end
	return false
end

-- Economy -------------------------------------------------------------------------------------------------------------

local function isCurrency(name)
	return Analytics.Currency[name] ~= nil
end

-- One economy event. `endingBalance` is the balance AFTER the change; amount is positive for both flows.
-- opts = { sku = string?, tx = Analytics.Tx value?, fields = {a, b, c}?, dedupeKey = string? }. Returns true if sent.
-- Prefer Settle; use this for something Snap cannot see.
local function economy(player, flow, currency: string, amount: number, ending: number, reason: string, opts: any)
	opts = opts or {}
	if
		not isCurrency(currency)
		or type(amount) ~= "number"
		or amount ~= amount
		or amount <= 0
		or amount == math.huge
		or type(ending) ~= "number"
		or ending ~= ending
		or REASONS[reason] == nil
	then
		stats.dropped += 1
		return false
	end
	if opts.dedupeKey and not firstTime(player, "eco:" .. currency .. ":" .. flow .. ":" .. opts.dedupeKey) then
		stats.dropped += 1
		return false
	end
	return send(
		player,
		"economy",
		"LogEconomyEvent",
		Enum.AnalyticsEconomyFlowType[flow],
		currency,
		math.floor(amount + 0.5),
		math.max(0, math.floor(ending + 0.5)),
		opts.tx or REASONS[reason],
		opts.sku or reason,
		fieldsOf(opts.fields)
	)
end

-- A currency gain: Source(player, Analytics.Currency.Gems, 50, balanceAfter, Analytics.Reason.CodeRedeem, opts?).
function Analytics.Source(
	player: any,
	currency: string,
	amount: number,
	endingBalance: number,
	reason: string,
	opts: any?
): boolean
	return economy(player, "Source", currency, amount, endingBalance, reason, opts)
end

-- A currency spend: same arguments as Source (amount is positive).
function Analytics.Sink(
	player: any,
	currency: string,
	amount: number,
	endingBalance: number,
	reason: string,
	opts: any?
): boolean
	return economy(player, "Sink", currency, amount, endingBalance, reason, opts)
end

-- The tracked balances of a profile, taken BEFORE a rule runs: { Gold, Gems, Xp, DR, DiceCopies, TraitCrystals, Items = {[id]=n} }.
-- Cheap (one pass over Items and Dice); safe on a malformed profile (missing parts count as 0).
function Analytics.Snap(profile: any)
	local snap =
		{ Gold = 0, Gems = 0, Xp = 0, DR = 0, DiceCopies = 0, TraitCrystals = 0, RaidTokens = 0, Lapis = 0, Items = {} }
	if type(profile) ~= "table" then
		return snap
	end
	for _, key in { "Gold", "Gems", "Xp", "TraitCrystals", "RaidTokens", "Lapis" } do
		if type(profile[key]) == "number" then
			snap[key] = profile[key]
		end
	end
	if type(profile.Rating) == "table" and type(profile.Rating.DR) == "number" then
		snap.DR = profile.Rating.DR
	end
	if type(profile.Items) == "table" then
		for id, n in profile.Items do
			if type(n) == "number" then
				snap.Items[id] = n
			end
		end
	end
	if type(profile.Dice) == "table" then
		for _, entry in profile.Dice do
			if type(entry) == "table" then
				snap.DiceCopies += 1 + (if type(entry.Copies) == "number" then entry.Copies else 0)
			end
		end
	end
	return snap
end

local function group(itemId: string): string
	return if string.sub(itemId, 1, 6) == "Tablet" then Analytics.Currency.Tablets else Analytics.Currency.Consumables
end

local function sortedKeys(map)
	local keys = {}
	for key in map do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

-- Logs every balance that differs between `before` (Snap) and the profile now: a rise is a Source, a fall a Sink,
-- ending balance = the profile value now, so a mixed action (Roll: Gems down, dice up) is correct in one call.
-- Call it ONLY after the rule succeeded. opts = { sku = string? (default the reason), tx = Analytics.Tx value?
-- (default from the reason), fields = {a, b, c}? (detail: offer id, quest id, pool ...), dedupeKey = string? (log
-- the same action once, e.g. a receipt PurchaseId) }. At most 2 caller fields: CustomField03 is the item id of
-- Shards/Consumables rows, so columns mean the same on every row. Returns the number of events sent.
function Analytics.Settle(player: any, profile: any, before: any, reason: string, opts: any?): number
	if REASONS[reason] == nil or type(before) ~= "table" then
		stats.dropped += 1
		return 0
	end
	local now, sent = Analytics.Snap(profile), 0
	local function flow(currency: string, delta: number, ending: number, o: any)
		if delta ~= 0 then
			local fn = if delta > 0 then Analytics.Source else Analytics.Sink
			if fn(player, currency, math.abs(delta), ending, reason, o) then
				sent += 1
			end
		end
	end
	local base = opts or {}
	local currencyOpts = table.clone(base) -- caller fields are CustomField01/02 only; 03 is the item id on item rows
	currencyOpts.fields = if base.fields then { base.fields[1], base.fields[2] } else nil
	for _, currency in { "Gold", "Gems", "Xp", "DR", "DiceCopies", "TraitCrystals", "RaidTokens", "Lapis" } do
		flow(currency, now[currency] - before[currency], now[currency], currencyOpts)
	end
	local totals = { Tablets = 0, Consumables = 0 }
	for id, n in now.Items do
		totals[group(id)] += n
	end
	local ids = {}
	for id in now.Items do
		ids[id] = true
	end
	for id in before.Items do
		ids[id] = true
	end
	for _, id in sortedKeys(ids) do
		local o = table.clone(base)
		o.fields = { if base.fields then base.fields[1] else nil, if base.fields then base.fields[2] else nil, id }
		o.dedupeKey = if base.dedupeKey then base.dedupeKey .. ":" .. id else nil
		flow(group(id), (now.Items[id] or 0) - (before.Items[id] or 0), totals[group(id)], o)
	end
	return sent
end

-- A Robux receipt that granted something: Settle with the IAP transaction type, itemSku = offerId, dedupe on the
-- PurchaseId (a Roblox retry or a failed save never logs twice). `robux` goes in CustomField02 of every row (price tiers only, so
-- the combination count stays small). Revenue itself is already on Roblox's Monetization dashboard.
function Analytics.Purchase(
	player: any,
	profile: any,
	before: any,
	offerId: string,
	purchaseId: string,
	robux: number?
): number
	return Analytics.Settle(player, profile, before, Analytics.Reason.ShopIAP, {
		sku = offerId,
		tx = Analytics.Tx.IAP,
		fields = { nil, robux and tostring(robux) or nil },
		dedupeKey = "iap:" .. tostring(purchaseId),
	})
end

-- Custom ---------------------------------------------------------------------------------------------------------------

-- A custom event (Analytics.Event.<Name>), value defaults to 1. Names are capped at 100 per server session; fields
-- = {a, b, c}?. Never per frame; batch counters yourself.
function Analytics.Custom(player: any, eventName: string, value: number?, fields: any?): boolean
	if type(eventName) ~= "string" or (value ~= nil and (type(value) ~= "number" or value ~= value)) then
		stats.dropped += 1
		return false
	end
	if not customNames[eventName] then
		if customCount >= 100 then
			stats.dropped += 1
			return false
		end
		customNames[eventName], customCount = true, customCount + 1
	end
	return send(player, "funnel", "LogCustomEvent", eventName, value or 1, fieldsOf(fields))
end

-- Which run of the player this was, for RunWaves' third field: where first runs end is the question it answers.
function Analytics.RunBucket(runs: number): string
	return if runs <= 1 then "Run 1" elseif runs == 2 then "Run 2" elseif runs <= 5 then "Run 3-5" else "Run 6+"
end

-- Funnels --------------------------------------------------------------------------------------------------------------

-- One funnel per Guidebook chapter. Step numbers are stable within one funnel name: a new order in a chapter needs a new name.
local GUIDEBOOKS = { "GuidebookV6", "Guidebook2V2" }
function Analytics.GuidebookStep(quests, id: string): (string?, number?)
	local steps = {} -- [chapter] = steps so far
	for _, quest in quests do
		if quest.Guide or quest.GuideFinal then
			local chapter = quest.Chapter or 1
			steps[chapter] = (steps[chapter] or 0) + 1
			if quest.Id == id then
				return GUIDEBOOKS[chapter], steps[chapter]
			end
		end
	end
	return nil, nil
end

-- A step of a named funnel (Roblox shows ten), once per player and step; the session id is the user id, so a
-- player is one pass through it. Used for the Guidebook: step = the guide step's index, in claim order.
function Analytics.Funnel(player: any, funnel: string, step: number, stepName: string): boolean
	if type(funnel) ~= "string" or type(step) ~= "number" or not firstTime(player, funnel .. step) then
		return false
	end
	return send(player, "funnel", "LogFunnelStepEvent", funnel, tostring(player.UserId), step, stepName)
end

-- The funnels of a NEW player, over any number of sessions: { name, done(profile, match, seat, player) } per step. Only profiles made after
-- they existed are in them (profile.Funnels = { [funnel] = last step sent }; nil for older ones). A step goes out once every step before it
-- is done, so the numbers never count something the player skipped. All started fresh on 2026-12-31 (owner): the older names on the
-- dashboard are history. Add steps at the end only; another order needs a new funnel name and a new profile field.
local function live(match): boolean
	return match ~= nil and match.mode ~= "Duel"
end
local function wave(n: number)
	return function(profile, match): boolean
		return profile.StagesCleared.W1S1 == true or live(match) and match.wave >= n
	end
end
local function cleared(flag: string)
	return function(profile): boolean
		return profile.StagesCleared[flag] == true
	end
end
local function always(): boolean
	return true
end
local function started(profile, match): boolean
	return profile.RunsPlayed > 0 or live(match)
end
local function loaded(_, _, _, player): boolean
	return player:GetAttribute("GameLoaded") == true -- the loading screen is gone (Services/LoadingService)
end
Analytics.Steps = table.freeze({
	-- The path itself: the one to read first.
	OnboardingV2 = {
		{ "Joined", always },
		{ "Game Loaded", loaded },
		{ "First Run Started", started },
		{
			"First Summon",
			function(profile, match, seat): boolean
				return profile.Stats.Summons > 0 or live(match) and seat ~= nil and seat.summons > 0
			end,
		},
		{
			"First Merge",
			function(profile, match, seat): boolean
				return profile.Stats.Merges > 0 or live(match) and seat ~= nil and (seat.merges or 0) > 0
			end,
		},
		{ "First Boss Reached", wave(5) },
		{ "Second Boss Reached", wave(10) },
		{ "Stage 1 Cleared", cleared("W1S1") },
		{
			"Second Run Started",
			function(_, match): boolean
				return live(match) and match.phase == "Playing"
			end,
		},
		{ "Stage 2 Cleared", cleared("W1S2") },
		{ "Stage 3 Cleared", cleared("W1S3") },
		{ "World 1 Cleared", cleared("W1S6") },
	},
	-- The Roll menu that opens by itself: who rolls, and whether they still start a game.
	FirstRollV1 = {
		{ "Game Loaded", loaded },
		{
			"Rolled Before Playing",
			function(profile, match): boolean
				return profile.Stats.Rolls > 0 and not started(profile, match)
			end,
		},
		{ "First Run Started", started },
	},
	-- The dark screen with the star at the first boss.
	FirstBossV1 = {
		{ "First Boss Reached", wave(5) },
		{
			"Star Pressed",
			function(_, match, seat): boolean
				return live(match) and seat ~= nil and seat.pressed == true
			end,
		},
		{
			"First Boss Beaten",
			function(profile, match, seat): boolean
				return profile.StagesCleared.W1S1 == true or live(match) and seat ~= nil and seat.bossKills > 0
			end,
		},
	},
	-- "Come back tomorrow and this die is yours": whether they do.
	ComeBackV1 = {
		{
			"Die Borrowed",
			function(profile): boolean
				return profile.Lent ~= ""
			end,
		},
		{
			"Day 1 Claimed",
			function(profile): boolean
				return profile.Login.Streak >= 1
			end,
		},
		{
			"Day 2 Claimed",
			function(profile): boolean
				return profile.Login.Streak >= 2
			end,
		},
	},
})

-- Sends every step this player has reached since the last call. Cheap: call it after anything a step asks about.
function Analytics.Progress(player: any, profile: any, match: any?, seat: any?)
	local sent = profile and profile.Funnels
	if sent == nil then
		return
	end
	for funnel, steps in Analytics.Steps do
		while true do
			local n = (sent[funnel] or 0) + 1
			local step = steps[n]
			if step == nil or not step[2](profile, match, seat, player) then
				break
			end
			if not send(player, "funnel", "LogFunnelStepEvent", funnel, tostring(player.UserId), n, step[1]) then
				return -- over the budget: the next call tries this step again
			end
			sent[funnel] = n
		end
	end
end

return Analytics
