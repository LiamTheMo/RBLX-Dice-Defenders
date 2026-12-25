-- Rewards for time away (Shared/AwayRewards): the chest's claim, and the AFK chamber.
-- The chamber is a reserved server of this place holding one idle player (MatchService.tryAfkServer adopts them on arrival); their
-- client covers the screen (Controllers/AfkChamber) while the player attribute Afk is true. The clock and the pay are the server's.
-- A failed teleport, and Studio, run the chamber in place.
-- Player attributes: Afk, AfkNext (server time of the next payment), AfkGems, AfkGold (earned this visit), AfkVip, AfkPlus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local AwayRewards = require(ReplicatedStorage.Shared.AwayRewards)
local Claims = require(script.Parent.Parent.Rules.Claims)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local ProfileService = require(script.Parent.ProfileService)
local QueueService = require(script.Parent.QueueService)
local Rewards = require(script.Parent.Parent.Rules.Rewards)
local ShopService = require(script.Parent.ShopService)
local VipService = require(script.Parent.VipService)

local AwayService = {}

AwayService.InLobby = nil :: ((Player) -> boolean)? -- set by MatchService: not in a match and not on the way to one

local HOP_RETRY = 30
local afk: { [Player]: { Next: number, HopAt: number, Gems: number, Gold: number, Home: boolean } } = {}
local moving: { [Player]: boolean } = {}

local function inLobby(player: Player): boolean
	return AwayService.InLobby ~= nil and AwayService.InLobby(player)
end

local function plus(player: Player): boolean
	return player.HasRobloxSubscription or player.MembershipType == Enum.MembershipType.Premium
end

local function show(player: Player)
	local a = afk[player]
	player:SetAttribute("AfkNext", if a then a.Next else nil)
	player:SetAttribute("AfkGems", if a then a.Gems else nil)
	player:SetAttribute("AfkGold", if a then a.Gold else nil)
	player:SetAttribute("AfkVip", if a then VipService.IsVip(player) else nil)
	player:SetAttribute("AfkPlus", if a then plus(player) else nil)
	player:SetAttribute("Afk", if a then true else nil)
end

-- total: what they earned before a hop (client-carried, only ever displayed). home: this server is the chamber, so leaving it means a teleport.
local function begin(player: Player, total: any?, home: boolean)
	local now = workspace:GetServerTimeNow()
	local function shown(n: any): number
		return if type(n) == "number" and n >= 0 and n < 1e7 then math.floor(n) else 0
	end
	afk[player] = {
		Next = now + AwayRewards.AfkEvery,
		HopAt = now + AwayRewards.AfkHop,
		Gems = shown(total and total.Gems),
		Gold = shown(total and total.Gold),
		Home = home,
	}
	show(player)
end

-- A player who arrived in their chamber server (MatchService).
function AwayService.Arrive(player: Player, total: any)
	begin(player, if type(total) == "table" then total else nil, true)
end

-- Moves them to a fresh chamber server. Yields.
local function hop(player: Player, total: any): boolean
	if moving[player] then
		return false
	end
	moving[player] = true
	local ok = QueueService.TeleportToFreshServer(player, { Afk = total })
	moving[player] = nil
	return ok
end

local function handleAfk(player: Player, on: boolean): (boolean, string?)
	local a = afk[player]
	if not on then
		afk[player] = nil
		show(player)
		if a and a.Home then
			task.spawn(QueueService.TeleportToLobby, player) -- if it fails this server is an ordinary lobby
		end
		return true, nil
	end
	if a or moving[player] or not inLobby(player) then
		return false, "WrongPhase"
	end
	task.spawn(function()
		if not hop(player, { Gems = 0, Gold = 0 }) and player.Parent and inLobby(player) then
			begin(player, nil, false)
		end
	end)
	return true, nil
end

local function handleClaimChest(player: Player): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local before, holdings = Analytics.Snap(profile), ShopService.Holdings(profile)
	local ok, code = Claims.Chest(profile, os.time())
	if ok then
		Analytics.Settle(player, profile, before, Analytics.Reason.AwayChest)
		ShopService.FireGain(player, profile, holdings)
		ProfileService.MarkChanged(player)
	end
	return ok, code
end

local function pay(player: Player, a)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return
	end
	local gems, gold = AwayRewards.Afk(VipService.IsVip(player), plus(player))
	local before = Analytics.Snap(profile)
	if Rewards.Apply(profile, { Gems = gems, Gold = gold }) then
		a.Gems += gems
		a.Gold += gold
		Analytics.Settle(player, profile, before, Analytics.Reason.AfkReward)
		ProfileService.MarkChanged(player)
	end
end

local function tick()
	local now = workspace:GetServerTimeNow()
	for player, a in afk do
		if not inLobby(player) then
			afk[player] = nil -- a match began
			show(player)
			continue
		end
		if now >= a.Next then
			a.Next = now + AwayRewards.AfkEvery
			pay(player, a)
			show(player)
		end
		if now >= a.HopAt and not RunService:IsStudio() then
			a.HopAt = now + HOP_RETRY
			task.spawn(hop, player, { Gems = a.Gems, Gold = a.Gold })
		end
	end
end

function AwayService.Init()
	Net.Handle("Afk", handleAfk)
	Net.Handle("ClaimChest", handleClaimChest)
end

function AwayService.Start()
	Players.PlayerRemoving:Connect(function(player)
		afk[player], moving[player] = nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			tick()
		end
	end)
end

return AwayService
