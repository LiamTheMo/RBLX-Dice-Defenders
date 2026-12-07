-- The single source of truth for Roblox AnalyticsService (docs/ANALYTICS_PLAN.md). Server only: AnalyticsService
-- no-ops in a LocalScript and in Studio. Every call is wrapped in pcall, validated, rate limited and de-duplicated, so
-- analytics can never break gameplay or exceed the per-place request cap. Call sites use the constants below, never raw
-- strings, and fire events from the SERVICE layer after a Rules function succeeded (Rules stay pure).
--
--   Economy (preferred, one pair of calls per player action):
--     local before = Analytics.Snap(profile)            -- BEFORE the rule runs
--     local ok, code = Rule(profile, ...)
--     if ok then Analytics.Settle(player, profile, before, Analytics.Reason.RollBuy, { fields = { "Standard" } }) end
--   Funnels:   Analytics.Funnel(player, Analytics.Funnels.Shop, Analytics.Steps.Shop.Opened)
--   Onboarding: Analytics.Onboarding(player, Analytics.Onboard.FirstRoll)

local Analytics = {}

-- Canonical names ----------------------------------------------------------------------------------------------------

-- At most 10 currencies per place (Roblox cap); items and dice are folded into three groups, the item id is a field.
Analytics.Currency = table.freeze({
	Gold = "Gold",
	Gems = "Gems",
	Xp = "Xp",
	DR = "DR", -- Dice Rating (Profile.Rating.DR)
	Tablets = "Tablets", -- every TabletX item; CustomField01 = item id
	Consumables = "Consumables", -- GoldPouch and any other non-tablet item; CustomField01 = item id
	DiceCopies = "DiceCopies", -- sum of (1 + Copies) over owned dice: rolls gain it, level-ups spend it
})

-- transactionType values (the names of Enum.AnalyticsEconomyTransactionType).
Analytics.Tx = table.freeze({
	IAP = "IAP",
	TimedReward = "TimedReward",
	Onboarding = "Onboarding",
	Shop = "Shop",
	Gameplay = "Gameplay",
	ContextualPurchase = "ContextualPurchase",
})

-- Why a balance moved. The reason is the itemSku of Settle events (stable, few values); detail goes in custom fields.
-- Value = default transactionType.
local REASONS = {
	RunPayout = "Gameplay", -- Quests.SettleRun: Gold, Gems, Xp and random tablet drops
	DuelPayout = "Gameplay", -- DuelSettle.Run: DR delta, Gold, Xp, Gems
	QuestClaim = "Gameplay", -- Claims: daily/weekly quest, achievement, mastery
	MilestoneClaim = "Gameplay", -- Claims: play milestones
	LoginClaim = "TimedReward", -- Claims: daily login streak reward
	CodeRedeem = "Gameplay", -- Rules/Redeem promo code
	RollBuy = "Shop", -- Rules/Roll.Buy: Gems -> dice
	DieUpgrade = "Gameplay", -- Rules/Upgrade.Die: Gold + copies -> level
	BagSell = "Shop", -- Bag Sell: items -> Gold
	BagUse = "Gameplay", -- Bag Use: item -> bundle (pouch, tome)
	BagTablet = "Gameplay", -- Bag Tablet: tablet -> die copies
	ShopBuy = "Shop", -- Rules/Shop.Buy with Gold or Gems (itemSku = offerId)
	ShopIAP = "IAP", -- Robux receipt (itemSku = offerId)
	GlobalGift = "TimedReward", -- Rules/Gift: an admin gift for every player (itemSku = GlobalGift, field = gift id)
	TutorialGift = "Onboarding", -- the first-milestone (P10) gift claimed while the tutorial is in its Gift stage
}
Analytics.Reason = table.freeze((function()
	local names = {}
	for name in REASONS do
		names[name] = name
	end
	return names
end)())

-- Funnel definitions: ordered step names; the step number is the index. At most 9 recurring funnels (one slot is
-- Roblox's onboarding funnel), 100 steps each.
local FUNNELS = {
	Shop = { "Opened", "Prompted", "Purchased" },
	Duel = { "Searching", "Started", "Ended" },
	Roll = { "Opened", "Bought", "EpicPlus", "LegendaryPlus" },
	Login = { "Offered", "Claimed" },
	Waves = { "Wave10", "Wave30", "Wave50", "Wave70" }, -- post-tutorial wave milestones (the one world); see MatchService.tick
	Tutorial = { "RunStarted", "RollDone", "RevealClosed", "PlayOpened" }, -- play first: the run, the roll reward, then the player opens Play for their own game
}
local ONBOARDING = {
	"Joined",
	"FirstRoll",
	"StarterDiceDone",
	"FirstMatchStarted",
	"Wave5",
	"TargetWave", -- the tutorial wave (was Wave10 while it was 10; same step number)
	"RewardReady", -- the tutorial's gameplay is done (Tutorial.Finish): the First Steps reward waits to be claimed
	"QuestClaimed", -- the reward was claimed: this is where the tutorial really ends
}

local function indexOf(list)
	local map = {}
	for i, name in list do
		map[name] = i
	end
	return table.freeze(map)
end

local funnelNames, steps = {}, {}
for name, list in FUNNELS do
	funnelNames[name] = name
	steps[name] = indexOf(list)
end
Analytics.Funnels = table.freeze(funnelNames) -- Analytics.Funnels.Shop
Analytics.Steps = table.freeze(steps) -- Analytics.Steps.Shop.Opened == 1
Analytics.Onboard = indexOf(ONBOARDING) -- Analytics.Onboard.FirstRoll == 2

-- Client-reported moments (the Telemetry gateway remote): key -> { funnel, step }. Only these may be sent by a client.
local CLIENT = {
	ShopOpened = { Analytics.Funnels.Shop, Analytics.Steps.Shop.Opened },
	ShopPrompted = { Analytics.Funnels.Shop, Analytics.Steps.Shop.Prompted }, -- a Robux product prompt was shown
	RollOpened = { Analytics.Funnels.Roll, Analytics.Steps.Roll.Opened },
	TutorialRevealClosed = { Analytics.Funnels.Tutorial, Analytics.Steps.Tutorial.RevealClosed },
	TutorialPlayOpened = { Analytics.Funnels.Tutorial, Analytics.Steps.Tutorial.PlayOpened },
}
Analytics.ClientKeys = indexOf((function()
	local keys = {}
	for key in CLIENT do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end)())

-- Custom event names (at most 100 per place; prefer fields). The only one: the wave a run ended on.
Analytics.Event = table.freeze({ RunWaves = "RunWaves" })

-- Limits --------------------------------------------------------------------------------------------------------------

-- Token buckets per player: burst, refill per second. Place cap is 120 + 20 * CCU requests per minute (all events).
local BUCKETS = {
	economy = { burst = 30, perSecond = 0.5 },
	funnel = { burst = 20, perSecond = 0.25 }, -- funnel steps, onboarding and custom events
}
-- One server-wide bucket too: Roblox budgets about 120 + 20 * players events per minute for the whole server.
local GLOBAL_BASE, GLOBAL_PER_PLAYER = 120, 20
local CLIENT_REOPEN_SECONDS = 10 -- a client may not restart a funnel it opened less than this long ago
local DEDUPE_KEEP = 64 -- remembered dedupe keys per player
local MAX_FIELD_CHARS = 50
local FAIL_LIMIT, FAIL_PAUSE = 5, 60 -- consecutive backend errors before a pause (seconds)

-- State ---------------------------------------------------------------------------------------------------------------

local WEAK = { __mode = "k" } -- keyed by Player: a leaving player's entries are collected, Forget just frees them sooner
local backend: any = nil
local clock: () -> number = os.clock
local buckets = setmetatable({}, WEAK) -- [player] = { [category] = { tokens, at } }
local dedupe = setmetatable({}, WEAK) -- [player] = { set, list }
local sessions = setmetatable({}, WEAK) -- [player] = { [funnel] = { id, fired } }
local onboarding = setmetatable({}, WEAK) -- [player] = highest step fired this session
local playerCount: () -> number = function()
	local ok, n = pcall(function()
		return #game:GetService("Players"):GetPlayers()
	end)
	return if ok and type(n) == "number" then n else 0
end
local globalBucket = nil :: { tokens: number, at: number }?
local counter = 0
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

-- Clears buckets, dedupe, funnel sessions, onboarding progress, counters and the error pause (keeps the backend).
function Analytics.Reset()
	buckets, dedupe, sessions, onboarding =
		setmetatable({}, WEAK), setmetatable({}, WEAK), setmetatable({}, WEAK), setmetatable({}, WEAK)
	failures, pausedUntil, counter = 0, 0, 0
	globalBucket = nil
	stats = { sent = 0, dropped = 0, errors = 0 }
	customNames, customCount = {}, 0
end

-- Frees a player's state (call from PlayerRemoving; optional, tables are weak).
function Analytics.Forget(player: any)
	buckets[player], dedupe[player], sessions[player], onboarding[player] = nil, nil, nil, nil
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

-- The tracked balances of a profile, taken BEFORE a rule runs: { Gold, Gems, Xp, DR, DiceCopies, Items = {[id]=n} }.
-- Cheap (one pass over Items and Dice); safe on a malformed profile (missing parts count as 0).
function Analytics.Snap(profile: any)
	local snap = { Gold = 0, Gems = 0, Xp = 0, DR = 0, DiceCopies = 0, Items = {} }
	if type(profile) ~= "table" then
		return snap
	end
	for _, key in { "Gold", "Gems", "Xp" } do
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
-- Tablets/Consumables rows, so columns mean the same on every row. Returns the number of events sent.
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
	for _, currency in { "Gold", "Gems", "Xp", "DR", "DiceCopies" } do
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

-- Funnels -------------------------------------------------------------------------------------------------------------

local function newSessionId(player): string
	counter += 1
	return string.format("%d-%d-%d", os.time(), player.UserId or 0, counter)
end

-- Logs `step` (Analytics.Steps.<Funnel>.<Name>) of a recurring funnel. Step 1 always opens a NEW traversal (a new
-- funnelSessionId); a later step joins the open one (or opens one if none) and is sent once per traversal. The last step
-- closes the traversal. fields = {a, b, c}? Returns true if sent.
function Analytics.Funnel(player: any, funnel: string, step: number, fields: any?, fromClient: boolean?): boolean
	local list = FUNNELS[funnel]
	local name = list and list[step]
	if name == nil then
		stats.dropped += 1
		return false
	end
	local perPlayer = sessions[player]
	if perPlayer == nil then
		perPlayer = {}
		sessions[player] = perPlayer
	end
	local session = perPlayer[funnel]
	if session ~= nil and step == 1 and fromClient and clock() - session.openedAt < CLIENT_REOPEN_SECONDS then
		stats.dropped += 1 -- a client repeating step 1 must not burn the funnel bucket
		return false
	end
	if session == nil or step == 1 then
		session = { id = newSessionId(player), fired = {}, openedAt = clock() }
		perPlayer[funnel] = session
	end
	if session.fired[step] then
		stats.dropped += 1
		return false
	end
	session.fired[step] = true
	if step == #list then
		perPlayer[funnel] = nil
	end
	return send(player, "funnel", "LogFunnelStepEvent", funnel, session.id, step, name, fieldsOf(fields))
end

-- Drops an open traversal without a last step (the match ended another way, the player closed the menu).
function Analytics.FunnelAbandon(player: any, funnel: string)
	local perPlayer = sessions[player]
	if perPlayer then
		perPlayer[funnel] = nil
	end
end

-- One-time new-player funnel step (Analytics.Onboard.<Name>). Once per step per player per server session, and only
-- forward: a step at or below the highest one already sent is ignored. Roblox itself ignores repeats across sessions.
function Analytics.Onboarding(player: any, step: number): boolean
	local name = ONBOARDING[step]
	if name == nil or step <= (onboarding[player] or 0) then
		stats.dropped += 1
		return false
	end
	onboarding[player] = step
	return send(player, "funnel", "LogOnboardingFunnelStepEvent", step, name, nil)
end

-- The tutorial's gameplay just finished (Tutorial.Finish returned true). It only ends when the First Steps reward is claimed
-- (handleClaimQuest sends QuestClaimed); a player who had claimed it already is Done now, so both steps go out together.
function Analytics.TutorialRewardReady(player: any, profile: any)
	Analytics.Onboarding(player, Analytics.Onboard.RewardReady)
	if profile.Tutorial and profile.Tutorial.Stage == "Done" then
		Analytics.Onboarding(player, Analytics.Onboard.QuestClaimed)
	end
end

-- A client moment reported through the Telemetry remote: `key` must be in Analytics.ClientKeys (validate with
-- Analytics.IsClientKey in the RemoteGuard spec). Anything else is ignored, so a client can only open funnel steps.
function Analytics.IsClientKey(key: any): boolean
	return type(key) == "string" and CLIENT[key] ~= nil
end

function Analytics.Client(player: any, key: any): boolean
	local entry = if type(key) == "string" then CLIENT[key] else nil
	return entry ~= nil and Analytics.Funnel(player, entry[1], entry[2], nil, true)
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

return Analytics
