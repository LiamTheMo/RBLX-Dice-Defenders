-- Paid items policy per player (docs/GDD.md): PolicyService's ArePaidRandomItemsRestricted and IsPaidItemTradingAllowed, fetched once
-- per join in its own thread (pcall, retried with backoff up to every 30 s until it answers) and cached. FAIL CLOSED: unknown
-- (not answered yet) or failing = not allowed, except in Studio, where 3 failures count as allowed so the flow can be tested. Readers
-- (the Roll handler) only read the cache and never yield. Changed(player) fires once the answer is cached.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)

local PlayerPolicy = {}

PlayerPolicy.ATTEMPTS = 3
PlayerPolicy.Changed = Signal.new()

local allowed: { [Player]: boolean } = {} -- absent = unknown = not allowed
local mayTrade: { [Player]: boolean } = {} -- same

-- The engine calls Fetch makes; specs pass their own.
local LIVE = {
	lookup = function(player: Player)
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end,
	wait = function(seconds: number)
		task.wait(seconds)
	end,
	isStudio = function(): boolean
		return RunService:IsStudio()
	end,
	warn = function(message: string)
		warn(message)
	end,
}

-- Looks the policy up (pcall, ATTEMPTS tries, 1 s then 2 s apart) and caches it; a player who left meanwhile
-- (Parent nil) gets nothing cached. Yields: run it in its own thread.
function PlayerPolicy.Fetch(player: Player, io: typeof(LIVE)?)
	local env = io or LIVE
	local delay = 1
	local attempt = 0
	while true do
		attempt += 1
		local ok, info = pcall(env.lookup, player)
		if player.Parent == nil then
			return -- left while waiting: nothing to cache
		end
		if ok and type(info) == "table" and type(info.ArePaidRandomItemsRestricted) == "boolean" then
			allowed[player] = not info.ArePaidRandomItemsRestricted
			mayTrade[player] = info.IsPaidItemTradingAllowed == true
			PlayerPolicy.Changed:Fire(player)
			return
		end
		env.warn(("[PlayerPolicy] %s: policy lookup %d failed: %s"):format(tostring(player), attempt, tostring(info)))
		if attempt >= PlayerPolicy.ATTEMPTS and env.isStudio() then
			allowed[player], mayTrade[player] = true, true -- Studio cannot always fetch it; let the flow be tested
			PlayerPolicy.Changed:Fire(player)
			return
		end
		-- Live: stay closed (unknown) but keep asking, so a flaky lookup at join does not lock Roll for the whole session.
		env.wait(delay)
		delay = math.min(delay * 2, 30)
		if player.Parent == nil then
			return
		end
	end
end

-- True only when this player's policy was fetched and allows paid random items (or Studio could not fetch it).
function PlayerPolicy.RollAllowed(player: Player): boolean
	return allowed[player] == true
end

-- Trading (a card can come from something bought with Robux): Roblox forbids it in some countries.
function PlayerPolicy.TradeAllowed(player: Player): boolean
	return mayTrade[player] == true
end

-- Drops a leaving player's cached answer.
function PlayerPolicy.Forget(player: Player)
	allowed[player], mayTrade[player] = nil, nil
end

function PlayerPolicy.Start()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(PlayerPolicy.Fetch, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(PlayerPolicy.Fetch, player)
	end
	Players.PlayerRemoving:Connect(PlayerPolicy.Forget)
end

return PlayerPolicy
