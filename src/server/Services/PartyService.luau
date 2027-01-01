-- Roblox glue of the Co-op parties (decisions live in Rules/Party). Owns this server's party registry, the pending invites and
-- the two MemoryStore maps that make a party reachable from other servers:
--   CoopCodes_v1  code -> { JobId, PlaceId, Host }          a friend types the code; their server teleports them to JobId
--   CoopQueue_v1  host UserId -> { JobId, PlaceId, Host, At } parties that searched for a random partner; a NEWER searcher
--                                 claims an older entry and teleports there (the older one waits, so the two never cross)
-- A player who arrives by teleport carries { CoopCode } or { CoopHost } in its TeleportData; the arrival is only let in when this
-- server really holds that open party. Studio cannot teleport: only same-server parties work there.
-- When the host's server cannot take the joiner (full), both go to one freshly reserved server instead: the joiner's server
-- reserves it and teleports the joiner, and asks the host's server over MessagingService (CoopMove_v1) to teleport the host.
-- Both arrive with { CoopServer = true, Members = { leaderId, otherId } }: the leader gets a party there, the other joins it,
-- and MatchService starts the Co-op match once both profiles have loaded.
--   PartyService.Changed(player)   the player's party view changed (MatchService re-pushes the State)
--   PartyService.Handle(player, action, arg) -> (ok, code?)   actions: Rules/Party.ACTIONS
--   PartyService.View(player) -> { Code, Leader, Members = {{UserId, Name}}, Searching } | nil
--   PartyService.Partner(player) -> Player?

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MessagingService = game:GetService("MessagingService")

local Config = require(script.Parent.Parent.Config.Matchmaking)
local MemoryStoreGateway = require(script.Parent.Parent.Infrastructure.MemoryStoreGateway)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local TeleportGateway = require(script.Parent.Parent.Infrastructure.TeleportGateway)
local Party = require(script.Parent.Parent.Rules.Party)
local ProfileService = require(script.Parent.ProfileService)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)

local PartyService = {}

PartyService.Changed = Signal.new()
PartyService.PickOf = nil :: ((Player) -> any)? -- set by MatchService: the leader's run pick, carried to a fresh server

local CODE_TTL = 3600 -- seconds a code stays findable (refreshed while the party lives)
local ENTRY_TTL = 15 -- a searching party re-posts its queue entry every poll; a dead server's entry expires
local INVITE_SECONDS = 20
local INVITE_COOLDOWN = 3 -- per inviter and target
local MOVE_TOPIC = "CoopMove_v1"
local ARRIVE_WAIT = 30 -- seconds a follower waits for its leader to arrive in the fresh server

local registry = Party.new()
local rng = Random.new()
local codes = nil -- MemoryStoreGateway
local queue = nil -- MemoryStoreGateway
local teleport = nil -- TeleportGateway
local invites: { [number]: { From: number, PartyId: number, Until: number } } = {} -- by invited UserId
local lastInvite: { [string]: number } = {} -- "from:to" -> os.clock()
local searchedAt: { [number]: number } = {} -- party id -> os.time it started searching
local moving: { [number]: boolean } = {} -- UserIds with a teleport in flight
local friendPair: { [string]: boolean } = {} -- "low:high" UserIds -> the two are Roblox friends (checked when the second joins)

local function playerOf(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

local function notify(userId: number, text: string)
	local player = playerOf(userId)
	if player then
		Net.Fire("Notice", player, { Text = text })
	end
end

local function fireChanged(party: Party.Info?)
	if party == nil then
		return
	end
	for _, id in party.Members do
		local member = playerOf(id)
		if member then
			PartyService.Changed:Fire(member)
		end
	end
end

function PartyService.View(player: Player): any?
	local party = registry:Of(player.UserId)
	if party == nil then
		return nil
	end
	local members = {}
	for _, id in party.Members do
		local member = playerOf(id)
		table.insert(members, { UserId = id, Name = if member then member.DisplayName else "?" })
	end
	return { Code = party.Code, Leader = party.Leader, Members = members, Searching = party.Searching }
end

function PartyService.Partner(player: Player): Player?
	local id = registry:Partner(player.UserId)
	return if id then playerOf(id) else nil
end

local function publish(party: Party.Info)
	if codes then
		task.spawn(
			codes.Set,
			codes,
			party.Code,
			{ JobId = game.JobId, PlaceId = game.PlaceId, Host = party.Leader },
			CODE_TTL
		)
	end
end

local function unpublish(party: Party.Info)
	if codes then
		task.spawn(codes.Remove, codes, party.Code)
	end
	if queue then
		task.spawn(queue.Remove, queue, tostring(party.Leader))
	end
	searchedAt[party.Id] = nil
end

local function newParty(userId: number): Party.Info
	local code = Party.NewCode(rng)
	while registry:ByCode(code) do
		code = Party.NewCode(rng) -- 32^5 codes: a clash with a live party of this server is rare, never kept
	end
	local party = registry:Create(userId, code) :: Party.Info
	publish(party)
	return party
end

local function leave(userId: number)
	local party, disbanded = registry:Leave(userId)
	if party == nil then
		return
	end
	if queue then
		task.spawn(queue.Remove, queue, tostring(userId)) -- a leader that left no longer waits under its own key
	end
	if disbanded then
		unpublish(party)
	else
		publish(party) -- the new leader's id is the code's Host
		searchedAt[party.Id] = nil
	end
	fireChanged(party)
	local gone = playerOf(userId)
	if gone then
		PartyService.Changed:Fire(gone)
	end
end

local function teleportTo(player: Player, placeId: number, jobId: string, data: any): boolean
	if teleport == nil or RunService:IsStudio() or moving[player.UserId] then
		return false
	end
	moving[player.UserId] = true
	pcall(Net.Fire, "Teleporting", player, {})
	local ok = teleport:TeleportToInstance(player, placeId, jobId, data, true) -- once: a full server falls back to a fresh one
	moving[player.UserId] = nil
	return ok
end

local function teleportReserved(player: Player, accessCode: string, data: any): boolean
	if teleport == nil or RunService:IsStudio() or moving[player.UserId] then
		return false
	end
	moving[player.UserId] = true
	pcall(Net.Fire, "Teleporting", player, {})
	local ok = teleport:TeleportPlayerToReserved(player, accessCode, data, game.PlaceId)
	moving[player.UserId] = nil
	return ok
end

-- The host's server could not take `player`: reserve a server, send `player` there and ask the host's server to send the host.
local function moveBothToFresh(player: Player, entry: any): boolean
	if teleport == nil or RunService:IsStudio() or moving[player.UserId] or type(entry.Host) ~= "number" then
		return false
	end
	pcall(Net.Fire, "Teleporting", player, {})
	local reserved, code = teleport:ReserveServer(game.PlaceId)
	if not reserved then
		return false
	end
	local sent = pcall(function()
		MessagingService:PublishAsync(
			MOVE_TOPIC,
			{ JobId = entry.JobId, Host = entry.Host, Code = code, Joiner = player.UserId }
		)
	end)
	return sent and teleportReserved(player, code, { CoopServer = true, Members = { entry.Host, player.UserId } })
end

local function pairKey(a: number, b: number): string
	return `{math.min(a, b)}:{math.max(a, b)}`
end

-- True when the player's current partner is a Roblox friend (Co-op bonus gems); false until the check has finished.
function PartyService.FriendsTogether(player: Player): boolean
	local other = registry:Partner(player.UserId)
	return other ~= nil and friendPair[pairKey(player.UserId, other)] == true
end

-- Puts the player into this server's party `party` (leaving a party of their own that nobody else is in).
local function joinParty(player: Player, party: Party.Info): (boolean, string?)
	local mine = registry:Of(player.UserId)
	if mine and mine.Id == party.Id then
		return true, nil
	end
	if mine and #mine.Members == 1 then
		leave(player.UserId) -- an empty party of mine is not worth keeping
	end
	local ok, code = registry:Join(player.UserId, party.Id)
	if not ok then
		return false, code
	end
	searchedAt[party.Id] = nil
	if queue then
		task.spawn(queue.Remove, queue, tostring(party.Leader))
	end
	task.spawn(function()
		local checked, yes = pcall(player.IsFriendsWith, player, party.Leader)
		friendPair[pairKey(player.UserId, party.Leader)] = checked and yes == true
	end)
	fireChanged(party)
	return true, nil
end

local function handleCreate(player: Player): (boolean, string?)
	local mine = registry:Of(player.UserId)
	if mine then
		publish(mine) -- the window shows its code again: findable for another CODE_TTL
		return true, nil
	end
	newParty(player.UserId)
	PartyService.Changed:Fire(player)
	return true, nil
end

local function handleJoin(player: Player, rawCode: string): (boolean, string?)
	local code = Party.CleanCode(rawCode) :: string
	local local_ = registry:ByCode(code)
	if local_ then
		if table.find(local_.Members, player.UserId) then
			return false, "OwnCode" -- your own party's code
		end
		return joinParty(player, local_)
	end
	if codes == nil or not codes:Available() or RunService:IsStudio() then
		return false, "BadCode" -- no other server to look at
	end
	local ok, entry = codes:Get(code)
	if not ok then
		return false, "Unavailable"
	end
	if type(entry) ~= "table" or type(entry.JobId) ~= "string" or entry.JobId == game.JobId then
		return false, "BadCode"
	end
	if
		not teleportTo(player, entry.PlaceId, entry.JobId, { CoopCode = code }) and not moveBothToFresh(player, entry)
	then
		return false, "Unavailable"
	end
	return true, nil
end

-- The target's Co-op Invites setting (trade requests follow it too). Yields for "Friends"; a failed friend check refuses.
function PartyService.TakesInvites(target: Player, from: Player): boolean
	local profile = ProfileService.Get(target)
	local who = if profile then profile.Settings.coopInvites else nil
	if who == "Friends" then
		local ok, friends = pcall(target.IsFriendsWith, target, from.UserId)
		return ok and friends == true
	end
	return who ~= "Off"
end

local function handleInvite(player: Player, targetId: number): (boolean, string?)
	local target = playerOf(targetId)
	if target == nil or target == player then
		return false, "NotInServer"
	end
	local key = `{player.UserId}:{targetId}`
	local now = os.clock()
	if lastInvite[key] and now - lastInvite[key] < INVITE_COOLDOWN then
		return false, "Cooldown"
	end
	lastInvite[key] = now
	if not PartyService.TakesInvites(target, player) then
		return false, "InvitesOff"
	end
	if target.Parent == nil or player.Parent == nil then -- the friend check can take a moment
		return false, "NotInServer"
	end
	local party = registry:Of(player.UserId)
	if party == nil then
		party = newParty(player.UserId)
		PartyService.Changed:Fire(player)
	end
	if party.Leader ~= player.UserId then
		return false, "NotLeader"
	end
	if #party.Members >= Party.MAX then
		return false, "PartyFull"
	end
	if registry:Of(targetId) and #(registry:Of(targetId) :: Party.Info).Members > 1 then
		return false, "AlreadyInParty"
	end
	invites[targetId] = { From = player.UserId, PartyId = party.Id, Until = now + INVITE_SECONDS }
	Net.Fire(
		"CoopInvite",
		target,
		{ FromUserId = player.UserId, FromName = player.DisplayName, Seconds = INVITE_SECONDS }
	)
	return true, nil
end

local function handleAccept(player: Player, fromId: number): (boolean, string?)
	local invite = invites[player.UserId]
	if invite == nil or invite.From ~= fromId or os.clock() > invite.Until then
		invites[player.UserId] = nil
		return false, "InviteExpired"
	end
	invites[player.UserId] = nil
	local party = registry:Of(fromId)
	if party == nil or party.Id ~= invite.PartyId then
		return false, "InviteExpired"
	end
	return joinParty(player, party)
end

local function handleDecline(player: Player, fromId: number): (boolean, string?)
	local invite = invites[player.UserId]
	if invite and invite.From == fromId then
		invites[player.UserId] = nil
		notify(fromId, `{player.DisplayName} declined your co-op invite`)
	end
	return true, nil
end

-- Random partner: pair with a searching party in THIS server at once, else wait in the queue for another server.
local function handleSearch(player: Player, on: boolean): (boolean, string?)
	local party = registry:Of(player.UserId)
	if not on then
		if party and party.Searching then
			party.Searching = false
			searchedAt[party.Id] = nil
			if queue then
				task.spawn(queue.Remove, queue, tostring(party.Leader))
			end
			fireChanged(party)
		end
		return true, nil
	end
	if party and (#party.Members >= Party.MAX or party.Leader ~= player.UserId) then
		return false, if #party.Members >= Party.MAX then "PartyFull" else "NotLeader"
	end
	for _, other in registry:All() do
		if other.Searching and #other.Members == 1 and other.Leader ~= player.UserId then
			return joinParty(player, other)
		end
	end
	party = party or newParty(player.UserId)
	party.Searching = true
	searchedAt[party.Id] = os.time()
	fireChanged(party)
	return true, nil
end

local HANDLERS = {
	Create = handleCreate,
	Join = handleJoin,
	Invite = handleInvite,
	Accept = handleAccept,
	Decline = handleDecline,
	Search = handleSearch,
}

function PartyService.Handle(player: Player, action: string, arg: any): (boolean, string?)
	if action == "Leave" then
		leave(player.UserId)
		return true, nil
	end
	local handler = HANDLERS[action]
	if handler == nil then
		return false, "BadArgs"
	end
	return handler(player, arg)
end

-- A searching leader looks at the queue: re-posts its own entry, then claims an OLDER entry from another server.
local function pollParty(party: Party.Info)
	local leader = playerOf(party.Leader)
	local at = searchedAt[party.Id]
	if leader == nil or at == nil or queue == nil or not queue:Available() then
		return
	end
	queue:Set(
		tostring(party.Leader),
		{ JobId = game.JobId, PlaceId = game.PlaceId, Host = party.Leader, At = at },
		ENTRY_TTL
	)
	local ok, rows = queue:List(20)
	if not ok then
		return
	end
	for _, row in rows do
		local entry = row.Value
		if
			type(entry) == "table"
			and entry.JobId ~= game.JobId
			and type(entry.At) == "number"
			and type(entry.Host) == "number"
			and (entry.At < at or (entry.At == at and entry.Host < party.Leader))
		then
			local claimed, value = queue:Claim(row.Key)
			if claimed and value ~= nil then
				if
					party.Searching
					and (
						teleportTo(leader, value.PlaceId, value.JobId, { CoopHost = value.Host })
						or moveBothToFresh(leader, value)
					)
				then
					return
				end
				return -- the claim is spent; the host posts its entry again next poll
			end
		end
	end
end

local function pollOnce()
	for _, party in table.clone(registry:All()) do
		if party.Searching then
			pollParty(party)
		end
	end
end

-- A player who arrived by teleport asks for a place in the party it was sent to; refused unless this server holds it open.
local function onArrived(player: Player)
	local ok, joinData = pcall(player.GetJoinData, player)
	local data = if ok and type(joinData) == "table" then joinData.TeleportData else nil
	if type(data) ~= "table" then
		return
	end
	local party
	if data.CoopCode ~= nil then
		local code = Party.CleanCode(data.CoopCode)
		party = if code then registry:ByCode(code) else nil
	elseif type(data.CoopHost) == "number" then
		party = registry:Of(data.CoopHost)
		if party and not party.Searching then
			party = nil
		end
	elseif
		data.CoopServer == true
		and game.PrivateServerId ~= ""
		and game.PrivateServerOwnerId == 0 -- only a reserved server we sent the pair to; TeleportData is client-forgeable
		and type(data.Members) == "table"
		and table.find(data.Members, player.UserId)
	then
		local leaderId, otherId = data.Members[1], data.Members[2]
		if type(leaderId) ~= "number" or type(otherId) ~= "number" then
			return
		end
		if player.UserId == leaderId then
			party = registry:Of(leaderId)
			if party == nil then
				party = newParty(leaderId)
				PartyService.Changed:Fire(player)
			end
		else
			local deadline = os.clock() + ARRIVE_WAIT
			repeat
				party = registry:Of(leaderId)
				if party == nil then
					task.wait(0.5)
				end
			until party ~= nil or player.Parent == nil or os.clock() > deadline
		end
	end
	if party and player.Parent ~= nil then
		joinParty(player, party)
	end
end

function PartyService.Init()
	local lobbyOnly = game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0
	teleport = TeleportGateway.new({})
	if lobbyOnly then
		codes = MemoryStoreGateway.new({ name = "CoopCodes_v1" })
		queue = MemoryStoreGateway.new({ name = "CoopQueue_v1" })
	end
end

-- The joiner's server asks this (the host's) server to send the host to the reserved server; only a lone host moves.
local function onMove(message)
	local m = message.Data
	if type(m) ~= "table" or m.JobId ~= game.JobId or type(m.Host) ~= "number" or type(m.Code) ~= "string" then
		return
	end
	local host, party = playerOf(m.Host), registry:Of(m.Host)
	if host == nil or party == nil or party.Leader ~= m.Host or #party.Members > 1 or type(m.Joiner) ~= "number" then
		return
	end
	local pick = if PartyService.PickOf then PartyService.PickOf(host) else nil
	task.spawn(teleportReserved, host, m.Code, { CoopServer = true, Members = { m.Host, m.Joiner }, Pick = pick })
end

function PartyService.Start()
	if queue ~= nil and not RunService:IsStudio() then -- lobby servers only: they hold the hosts
		task.spawn(pcall, MessagingService.SubscribeAsync, MessagingService, MOVE_TOPIC, onMove)
	end
	Players.PlayerAdded:Connect(onArrived)
	for _, player in Players:GetPlayers() do
		task.spawn(onArrived, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		leave(player.UserId)
		invites[player.UserId] = nil
		moving[player.UserId] = nil
	end)
	game:BindToClose(function()
		for _, party in registry:All() do
			unpublish(party)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.PollSeconds)
			pollOnce()
		end
	end)
end

return PartyService
