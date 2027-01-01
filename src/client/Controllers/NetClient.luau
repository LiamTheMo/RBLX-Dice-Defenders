-- Client side of the remotes: intent sender and State/Enemies relay. UX throttle
-- only; the server stays the authority (rate limit, seq, rules).
--   NetClient.State / .Enemies : Signals (snapshot) / (batch)
--   NetClient.Meta / .LastMeta : lobby payload (dice, deck, quests), same shape of API
--   NetClient.Catalog / .LastCatalog : display catalogue (sent once, before the first Meta)
--   NetClient.RollResult       : Signal (result) after one of this player's Roll requests succeeded
--   NetClient.Notice           : Signal (text), a display-only server line
--   NetClient.Broadcast / .Gifted : Signals (text), the banner lines (Controllers/Banner)
--   NetClient.Invite           : Signal (payload), a Co-op invite { FromUserId, FromName, Seconds }
--   NetClient.SecretRoll       : Signal (dieId, player name or nil), a global Secret-roll announcement
--   NetClient.Last             : latest State snapshot or nil
--   NetClient.Request(name, ...) -> (ok, code?)   yields
--   NetClient.Rejected         : Signal (name, code) on every false result

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local MatchClock = require(script.Parent.MatchClock)

local NetClient = {}

NetClient.State = Signal.new()
NetClient.Enemies = Signal.new()
NetClient.Rejected = Signal.new()
NetClient.Equipped = Signal.new() -- confirmed deck, saved team, cosmetic or title
NetClient.Meta = Signal.new()
NetClient.Catalog = Signal.new()
NetClient.RollResult = Signal.new()
NetClient.PurchaseFx = Signal.new() -- (payload) a Robux offer was granted: the reward animation (Remotes.PurchaseFx)
NetClient.Notice = Signal.new() -- (text): a display-only server line (a claimed global gift)
NetClient.Broadcast = Signal.new() -- (text): an admin announcement for every player (Remotes.Broadcast)
NetClient.Gifted = Signal.new() -- (text): an admin or global gift just landed (Remotes.Gifted)
NetClient.Invite = Signal.new() -- (payload { FromUserId, FromName, Seconds }): a friend invited this player to a Co-op party
NetClient.Trade = Signal.new() -- (payload { Kind = "Ask" | "Table" | "End", ... }): trading (Remotes.Trade)
NetClient.SecretRoll = Signal.new() -- (dieId, player name or nil): a Secret die was rolled somewhere (global chat line)
NetClient.Teleporting = Signal.new() -- (): this player is about to change servers (Remotes.Teleporting)
NetClient.Last = nil
NetClient.LastMeta = nil
NetClient.LastCatalog = nil

-- Minimum seconds between sends per intent (0.1 = 10 clicks/s for buttons), below the server's token buckets, plus
-- one request in flight per intent: an honest client can never trip RateLimited.
local MIN_INTERVAL = {
	Start = 1.0,
	Summon = 0.1,
	Merge = 0.1,
	EquipDeck = 0.1,
	TeamAction = 0.1,
	ClaimQuest = 0.1,
	ClaimQuests = 1.0, -- server bucket 1/s, burst 3
	RedeemCode = 1.0,
	ClaimCommunity = 1.0,
	Afk = 2.0, -- server bucket 0.2/s, burst 3
	ClaimBoardRewards = 1.0,
	SetWorld = 0.3,
	StartChallenge = 1.0, -- server bucket 1/s, burst 3
	StartRaid = 1.0, -- same bucket
	StartRanger = 1.0, -- same bucket
	ViewPlayer = 0.5, -- server bucket 2/s, burst 4
	SaveSettings = 2.0,
	BagAction = 0.1,
	Roll = 0.1,
	Buy = 0.1,
	UpgradeDie = 0.1,
	BuyMarket = 0.3, -- server bucket 4/s, burst 6
	TradeAction = 0.15, -- server bucket 8/s, burst 12
	EvolveDie = 0.5, -- server bucket 2/s, burst 4
	RaiseMastery = 0.3, -- server bucket 4/s, burst 6
	EquipTitle = 0.3, -- server bucket 4/s, burst 6
	ClaimRefund = 1.0, -- server bucket 1/s, burst 3
	FinishOnboarding = 1.0, -- server bucket 1/s, burst 3
	Cast = 0.5, -- server bucket 2/s, burst 4 (Config/Movesets.CastGap is the real gap)
	TraitReroll = 0.1,
	TraitSwap = 0.1,
	AdminAction = 1.0,
	AdminGift = 1.0,
	AdminAnnounce = 1.0,
	AdminRoll = 0.5,
	AdminBoss = 0.5,
	Spectate = 0.5,
	PartyAction = 0.5,
	QueueDuel = 1.0, -- server bucket 1/s, burst 3
	SetSpeed = 1.0, -- server bucket 1/s, burst 3
	Tap = 0.1, -- server bucket 12/s, burst 15 (the cooldown itself is in Match.Tap)
	PickRule = 0.5,
	TurnBoard = 0.5,
	SendWave = 0.5,
	Surrender = 1.0, -- server bucket 1/s, burst 2
	LeaveDuel = 1.0, -- server bucket 1/s, burst 2
}
-- Requests of an intent allowed in flight at once (default 1). A slow round trip would otherwise cap a spammed button below
-- its 10 clicks/s: each upgrade / summon / merge / power-up press is its own action, so a few may overlap (server bucket 10/s, burst 12).
local MAX_INFLIGHT = { UpgradeDie = 3, Summon = 3, Merge = 3, Tap = 5 } -- taps overlap on a slow round trip: a dropped one plays but never hits
local pending = {}
local seq = 0
local lastSent = {}
local functions = {}

-- What a player does inside a match: an admin who looks on at somebody else's (State.Watching) sends none of it.
local PLAY = {
	Summon = true,
	Merge = true,
	Cast = true,
	Tap = true,
	PickRule = true,
	TurnBoard = true,
	SendWave = true,
	SetSpeed = true,
	Surrender = true,
	FinishOnboarding = true,
}

local function reject(name: string, code: string)
	NetClient.Rejected:Fire(name, code)
	return false, code
end

function NetClient.Request(name: string, ...): (boolean, string?)
	if PLAY[name] and NetClient.Last and NetClient.Last.Watching then
		return false, "Watching"
	end
	local remote = functions[name]
	if remote == nil then
		return reject(name, "Network")
	end
	local now = os.clock()
	if
		(pending[name] or 0) >= (MAX_INFLIGHT[name] or 1)
		or (lastSent[name] and now - lastSent[name] < (MIN_INTERVAL[name] or 1))
	then
		return reject(name, "Throttled")
	end
	lastSent[name] = now
	seq += 1
	pending[name] = (pending[name] or 0) + 1
	local ok, result, code = pcall(remote.InvokeServer, remote, seq, ...)
	pending[name] -= 1
	if not ok then
		return reject(name, "Network")
	end
	if result ~= true then
		return reject(name, if type(code) == "string" then code else "Rejected")
	end
	local action = ...
	if
		name == "EquipDeck"
		or (name == "TeamAction" and action == "Load")
		or (name == "BagAction" and action == "Equip")
		or (name == "EquipTitle" and action ~= "")
	then
		NetClient.Equipped:Fire()
	end
	return true, if type(code) == "string" then code else nil
end

function NetClient.Start()
	-- Waiting for the server's remotes must not block the other controllers.
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("Remotes")
		for _, name in
			{
				"Start",
				"Summon",
				"Merge",
				"EquipDeck",
				"TeamAction",
				"ClaimQuest",
				"ClaimQuests",
				"RedeemCode",
				"ClaimCommunity",
				"Afk",
				"ClaimBoardRewards",
				"SetWorld",
				"StartChallenge",
				"StartRaid",
				"StartRanger",
				"ViewPlayer",
				"SaveSettings",
				"BagAction",
				"Roll",
				"Buy",
				"UpgradeDie",
				"EvolveDie",
				"BuyMarket",
				"TradeAction",
				"RaiseMastery",
				"EquipTitle",
				"ClaimRefund",
				"FinishOnboarding",
				"Cast",
				"TraitReroll",
				"TraitSwap",
				"AdminAction",
				"AdminGift",
				"AdminAnnounce",
				"AdminRoll",
				"AdminBoss",
				"Spectate",
				"PartyAction",
				"QueueDuel",
				"SetSpeed",
				"Tap",
				"PickRule",
				"TurnBoard",
				"SendWave",
				"Surrender",
				"LeaveDuel",
				"LoadingDone",
			}
		do
			functions[name] = folder:WaitForChild(name)
		end
		folder:WaitForChild("State").OnClientEvent:Connect(function(snapshot)
			NetClient.Last = snapshot
			MatchClock.Set(snapshot.Clock)
			NetClient.State:Fire(snapshot)
		end)
		folder:WaitForChild("Enemies").OnClientEvent:Connect(function(batch)
			NetClient.Enemies:Fire(batch)
		end)
		-- Before Meta: each remote drains its queued events when first connected.
		folder:WaitForChild("Catalog").OnClientEvent:Connect(function(catalog)
			NetClient.LastCatalog = catalog
			NetClient.Catalog:Fire(catalog)
		end)
		folder:WaitForChild("Meta").OnClientEvent:Connect(function(meta)
			NetClient.LastMeta = meta
			NetClient.Meta:Fire(meta)
		end)
		folder:WaitForChild("RollResult").OnClientEvent:Connect(function(result)
			NetClient.RollResult:Fire(result)
		end)
		folder:WaitForChild("PurchaseFx").OnClientEvent:Connect(function(payload)
			if type(payload) == "table" then
				NetClient.PurchaseFx:Fire(payload)
			end
		end)
		folder:WaitForChild("Announce").OnClientEvent:Connect(function(data)
			if type(data) == "table" and type(data.Id) == "string" then
				NetClient.SecretRoll:Fire(data.Id, if type(data.Name) == "string" then data.Name else nil)
			end
		end)
		folder:WaitForChild("Notice").OnClientEvent:Connect(function(notice)
			if type(notice) == "table" and type(notice.Text) == "string" then
				NetClient.Notice:Fire(string.sub(notice.Text, 1, 80))
			end
		end)
		for name, signal in { Broadcast = NetClient.Broadcast, Gifted = NetClient.Gifted } do -- the banner lines (Controllers/Banner)
			folder:WaitForChild(name).OnClientEvent:Connect(function(payload)
				if type(payload) == "table" and type(payload.Text) == "string" then
					signal:Fire(string.sub(payload.Text, 1, 120))
				end
			end)
		end
		folder:WaitForChild("Teleporting").OnClientEvent:Connect(function()
			NetClient.Teleporting:Fire()
		end)
		folder:WaitForChild("Trade").OnClientEvent:Connect(function(p)
			if type(p) == "table" then
				NetClient.Trade:Fire(p)
			end
		end)
		folder:WaitForChild("CoopInvite").OnClientEvent:Connect(function(p)
			if
				type(p) == "table"
				and type(p.FromUserId) == "number"
				and type(p.FromName) == "string"
				and #p.FromName <= 40
				and type(p.Seconds) == "number"
			then
				NetClient.Invite:Fire(p)
			end
		end)
	end)
end

return NetClient
