-- Roblox glue of the Duel queue: owns the MemoryStore and Teleport gateways, the per-server DuelQueue (all decisions
-- live in Rules/DuelQueue) and the poll loop. MatchService calls Enqueue/Cancel/State and listens to the signals.
--   QueueService.Changed(player)          the search state changed (Matched, ticket expired)
--   QueueService.Paired(players, dr)      both players of a Duel are in this public server: start it (seat order, DR from before)
--   QueueService.LocalBot(player, bot)    no human in time or the queue is unavailable: run the bot Duel in this server
-- Studio cannot use MemoryStore or teleports reliably: it always takes the same-server bot path.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.Parent.Config.Matchmaking)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local MemoryStoreGateway = require(script.Parent.Parent.Infrastructure.MemoryStoreGateway)
local TeleportGateway = require(script.Parent.Parent.Infrastructure.TeleportGateway)
local Admin = require(script.Parent.Parent.Rules.Admin)
local DuelQueue = require(script.Parent.Parent.Rules.DuelQueue)
local DuelRoom = require(script.Parent.Parent.Rules.DuelRoom)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local LoadingService = require(script.Parent.LoadingService)
local ProfileService = require(script.Parent.ProfileService)

local QueueService = {}

QueueService.Changed = Signal.new()
QueueService.LocalBot = Signal.new()
QueueService.Paired = Signal.new()
QueueService.HasPlot = nil :: (() -> boolean)? -- MatchService: a match slot is free

local queue = nil -- DuelQueue
local teleport = nil -- TeleportGateway
local duels = nil -- MemoryStoreGateway of the Duel descriptors (key = private server id)
local stopped = false
local SHUTDOWN_CANCEL_SECONDS = 5 -- BindToClose budget for removing the queue entries of leaving players

local function build()
	local localOnly = RunService:IsStudio()
	teleport = TeleportGateway.new({})
	duels = MemoryStoreGateway.new({ name = "DuelRooms_v1" })
	queue = DuelQueue.new({
		duels = duels,
		queue = MemoryStoreGateway.new({ name = "DuelQueue_v1" }),
		tickets = MemoryStoreGateway.new({ name = "DuelTickets_v1" }),
		teleport = teleport,
		now = os.time,
		rng = Random.new(),
		placeId = game.PlaceId, -- the reserved server runs this same place
		newMatchId = function()
			return HttpService:GenerateGUID(false)
		end,
		shouldStop = function()
			return stopped
		end,
		jobId = game.JobId,
		home = function(): string?
			local room = #Players:GetPlayers() <= Players.MaxPlayers - 2 -- one for the guest, one for whoever joins meanwhile
			local public = game.PrivateServerId == "" and game.JobId ~= ""
			return if public and room and QueueService.HasPlot and QueueService.HasPlot() then game.JobId else nil
		end,
		here = function(userId: number): Player?
			local player = Players:GetPlayerByUserId(userId)
			return if player and ProfileService.Get(player) and LoadingService.IsReady(player) then player else nil
		end,
		localOnly = localOnly,
	})
end

-- (true) or (false, code). Reads DR and the cooldown list from the loaded profile.
function QueueService.Enqueue(player: Player): boolean
	local profile = ProfileService.Get(player)
	if profile == nil or queue == nil or stopped then
		return false
	end
	return queue:Enqueue(player, {
		DR = profile.Rating.DR,
		Recent = table.clone(profile.Rating.Recent or {}),
		IsAdmin = Admin.IsAllowed(player.UserId),
		Fresh = profile.Rating.Wins + profile.Rating.Losses + profile.Rating.Draws == 0, -- first Duel: guided, vs a bot
	})
end

-- Stops the player's search (no-op when not searching). Returns true when a search was running.
function QueueService.Cancel(player: Player): boolean
	return queue ~= nil and queue:Cancel(player.UserId)
end

-- nil | "Searching" | "Matched"
function QueueService.State(player: Player): string?
	return if queue then queue:State(player.UserId) else nil
end

-- Duel server: the descriptor the lobby stored for THIS reserved server. Yields. (true, raw|nil) or (false, reason);
-- nil or false means "no trustworthy descriptor": the caller sends everyone home.
function QueueService.LoadDuelRoom(): (boolean, any?)
	local roomKey = DuelRoom.StoreKey(game.PrivateServerId)
	if duels == nil or roomKey == nil then
		return false, "Unavailable"
	end
	return duels:Get(roomKey)
end

-- Teleports one player to the public lobby server. Yields; returns (ok, reason?).
-- Tells the client(s) a server move is starting, before the (slow) reserve and teleport calls, so their moving screen shows first.
function QueueService.AnnounceMove(who: any)
	for _, player in if typeof(who) == "Instance" then { who } else who do
		pcall(Net.Fire, "Teleporting", player, {})
	end
end

function QueueService.TeleportToLobby(player: Player, teleportData: any?)
	if teleport == nil or RunService:IsStudio() then
		return false, "Unavailable"
	end
	QueueService.AnnounceMove(player)
	return teleport:TeleportToLobby(player, teleportData)
end

-- One player to a newly reserved server of this place that starts their Solo run (MatchService.trySoloServer). Yields; (ok, reason?).
-- `who` may be a list (a Co-op pair travels together); `data` replaces the Solo marker (Co-op: { CoopServer, Members }).
function QueueService.TeleportToFreshServer(who: any, data: any?)
	if teleport == nil or RunService:IsStudio() then
		return false, "Unavailable"
	end
	QueueService.AnnounceMove(who)
	local reserved, code = teleport:ReserveServer(game.PlaceId)
	if not reserved then
		return false, code
	end
	return teleport:TeleportPlayerToReserved(who, code, data or { SoloServer = true }, game.PlaceId)
end

local function pollOnce()
	local ok, events = pcall(queue.Poll, queue)
	if not ok then
		warn("[QueueService] Poll failed: " .. tostring(events))
		return
	end
	for _, event in events do
		if stopped then
			return
		end
		if event.Kind == "Start" then
			QueueService.Paired:Fire(event.Players, event.DR)
		elseif event.Player.Parent ~= nil then
			if event.Kind == "LocalBot" then
				QueueService.LocalBot:Fire(event.Player, event.Bot)
			else
				QueueService.Changed:Fire(event.Player)
			end
		end
	end
end

function QueueService.Init()
	build()
end

function QueueService.Start()
	Players.PlayerRemoving:Connect(function(player)
		task.spawn(queue.Cancel, queue, player.UserId) -- leaving the server removes the entry (the store call yields)
	end)
	game:BindToClose(function()
		stopped = true
		-- Cancel everyone in parallel (each Cancel yields on the MemoryStore) and wait a bounded time.
		local pending = 0
		for _, player in Players:GetPlayers() do
			if queue:State(player.UserId) ~= nil then
				pending += 1
				task.spawn(function()
					pcall(queue.Cancel, queue, player.UserId)
					pending -= 1
				end)
			end
		end
		local deadline = os.clock() + SHUTDOWN_CANCEL_SECONDS
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while not stopped do
			task.wait(Config.PollSeconds)
			if not stopped and queue:SearchingCount() > 0 then
				pollOnce()
			end
		end
	end)
end

return QueueService
