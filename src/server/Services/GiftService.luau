-- Global admin gifts across servers. The ONLY creator is handleCreate (AdminGift remote, admin re-checked here). A gift
-- lives in a MemoryStore sorted map; every server delivers it three ways (MessagingService nudge, a 10 s poll, a check
-- when a profile loads) and every delivery re-reads the gift from the store, so message contents are never trusted.
-- One claim per account per gift: Rules/Gift.Claim (Profile.Gifts) inside the profile's session lease, which keeps a
-- player on one live server. Studio / no MessagingService: local only, nothing throws.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Config.Gifts)
local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local InMemoryMemoryStore = require(script.Parent.Parent.Infrastructure.InMemoryMemoryStore)
local MemoryStoreGateway = require(script.Parent.Parent.Infrastructure.MemoryStoreGateway)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Admin = require(script.Parent.Parent.Rules.Admin)
local Gift = require(script.Parent.Parent.Rules.Gift)
local Rewards = require(script.Parent.Parent.Rules.Rewards)
local ProfileService = require(script.Parent.ProfileService)
local ShopService = require(script.Parent.ShopService)

local GiftService = {}

local board = nil
local ctx = nil

local function claimFor(player: Player, id: string, record: any)
	local profile = ProfileService.Get(player)
	if profile == nil or player.Parent ~= Players then
		return
	end
	local before, holdings = Analytics.Snap(profile), ShopService.Holdings(profile)
	local ok = Gift.Claim(profile, id, record, os.time()) -- no yield from here to MarkChanged
	if not ok then
		return
	end
	Analytics.Settle(player, profile, before, Analytics.Reason.GlobalGift, { fields = { id } })
	ProfileService.MarkChanged(player)
	ProfileService.SaveSoon(player)
	ShopService.FireGain(player, profile, holdings, nil, Gift.Describe(record.Bundle))
end

-- Delivers the live gifts to `players` (all current players when nil). Yields once (the store read).
local function deliver(players: { Player }?)
	local ok, gifts = Gift.Active(board, os.time())
	if not ok then
		return
	end
	for _, player in players or Players:GetPlayers() do
		for _, entry in gifts do
			claimFor(player, entry.Id, entry.Record)
		end
	end
end

-- A gift for the players in THIS server right now: paid at once, no store row, no id (it cannot be claimed later).
local function grantHere(admin: Player, kind, id, quantity): (boolean, string?)
	local bundle = Gift.Bundle(kind, id, quantity)
	if bundle == nil then
		return false, "BadGift"
	end
	local paid = 0
	for _, player in Players:GetPlayers() do
		local profile = ProfileService.Get(player)
		if profile ~= nil then
			local before, holdings = Analytics.Snap(profile), ShopService.Holdings(profile)
			if Rewards.Apply(profile, bundle) then -- no yield from here to MarkChanged
				Analytics.Settle(player, profile, before, Analytics.Reason.GlobalGift, { fields = { "server" } })
				ProfileService.MarkChanged(player)
				ProfileService.SaveSoon(player)
				ShopService.FireGain(player, profile, holdings, nil, Gift.Describe(bundle))
				paid += 1
			end
		end
	end
	print(("[Admin] %d server gift: %s %s x%d to %d players"):format(admin.UserId, kind, id, quantity, paid))
	return true, nil
end

local function handleCreate(player: Player, kind, id, quantity, serverOnly): (boolean, string?)
	if not Admin.IsAllowed(player.UserId) then
		return false, "Forbidden"
	end
	if serverOnly then
		return grantHere(player, kind, id, quantity)
	end
	local ok, result = Gift.Create(ctx, kind, id, quantity)
	if not ok then
		return false, result
	end
	print(
		("[Admin] %d global gift %s: %s %s x%d window %ds"):format(
			player.UserId,
			result,
			kind,
			id,
			quantity,
			Config.GiftWindowSeconds
		)
	)
	task.spawn(function()
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(Config.Topic, { id = result })
		end)
		deliver()
	end)
	return true, nil
end

function GiftService.Init()
	local live = not RunService:IsStudio()
	board = if live then MemoryStoreGateway.new({ name = Config.MapName }) else InMemoryMemoryStore.new()
	ctx = {
		board = board,
		state = { busy = false, lastAt = -math.huge },
		newId = function()
			return HttpService:GenerateGUID(false)
		end,
		now = os.time,
	}
	Net.Handle("AdminGift", handleCreate)
end

function GiftService.Start()
	ProfileService.Loaded:Connect(function(player)
		task.spawn(deliver, { player })
	end)
	task.spawn(pcall, function() -- SubscribeAsync yields; fails quietly in Studio
		game:GetService("MessagingService"):SubscribeAsync(Config.Topic, function(message)
			local data = message.Data
			if type(data) == "table" and Gift.IsId(data.id) then
				task.spawn(deliver) -- the id is only a nudge: deliver re-reads the store
			end
		end)
	end)
	task.spawn(function()
		while true do
			pcall(deliver)
			task.wait(Config.PollSeconds)
		end
	end)
end

return GiftService
