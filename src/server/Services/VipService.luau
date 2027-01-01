-- Game pass ownership per player (every Config/Passes key): looked up once per join in its own thread (pcall, up to 3 tries) and
-- cached, then kept current by PromptGamePassPurchaseFinished. Readers only read the cache and never yield. A failed lookup
-- reads as "not owned" (the player waits until they rejoin). Changed(player) fires when an answer changes.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passes = require(script.Parent.Parent.Config.Passes)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local ProfileService = require(script.Parent.ProfileService)

local VipService = {}

VipService.ATTEMPTS = 3
VipService.Changed = Signal.new()

local VERIFY_ATTEMPTS = 5
local VERIFY_DELAY_SECONDS = 2
local owned: { [string]: { [Player]: boolean } } = {} -- [Config/Passes key][player]; absent = not owned
local verifying: { [string]: { [Player]: boolean } } = {}
for key in Passes do
	owned[key], verifying[key] = {}, {}
end

local function set(key: string, player: Player, value: boolean)
	if (owned[key][player] == true) ~= value then
		owned[key][player] = if value then true else nil
		VipService.Changed:Fire(player)
	end
end

-- Yields: run it in its own thread.
local function fetch(key: string, player: Player)
	local id = Passes[key].Id
	if id == 0 then
		return
	end
	local delay = 1
	for attempt = 1, VipService.ATTEMPTS do
		local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
		if player.Parent == nil then
			return
		end
		if ok and type(has) == "boolean" then
			set(key, player, has)
			return
		end
		warn(("[VipService] %s: %s pass lookup %d failed: %s"):format(tostring(player), key, attempt, tostring(has)))
		if attempt < VipService.ATTEMPTS then
			task.wait(delay)
			delay *= 2
		end
	end
end

function VipService.Fetch(player: Player)
	for key in Passes do
		task.spawn(fetch, key, player)
	end
end

-- PromptGamePassPurchaseFinished is not proof of purchase (its `purchased` flag can be spoofed), so only ownership
-- asked of the platform counts. The ownership cache lags a fresh purchase, hence the retries. Yields.
local function verify(key: string, player: Player)
	local id = Passes[key].Id
	if id == 0 or verifying[key][player] then
		return
	end
	verifying[key][player] = true
	for attempt = 1, VERIFY_ATTEMPTS do
		local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
		if player.Parent == nil then
			break
		end
		if ok and has == true then
			set(key, player, true)
			break
		end
		if attempt < VERIFY_ATTEMPTS then
			task.wait(VERIFY_DELAY_SECONDS)
		end
	end
	verifying[key][player] = nil
end

-- Bought or admin-granted (Profile.GrantedPasses[key]).
function VipService.Owns(player: Player, key: string): boolean
	if owned[key][player] == true then
		return true
	end
	local profile = ProfileService.Get(player)
	return profile ~= nil and profile.GrantedPasses ~= nil and profile.GrantedPasses[key] == true
end

function VipService.IsVip(player: Player): boolean
	return VipService.Owns(player, "Vip")
end

-- The VIP title (Shared/TitleDefs) goes to everyone who has the pass, once the pass and the profile are both known.
local function grantTitle(player: Player)
	local profile = ProfileService.Get(player)
	if profile and VipService.IsVip(player) and profile.Titles.Granted.VIP ~= true then
		profile.Titles.Granted.VIP = true
		ProfileService.MarkChanged(player)
	end
end

function VipService.Start()
	VipService.Changed:Connect(grantTitle)
	ProfileService.Loaded:Connect(grantTitle)
	Players.PlayerAdded:Connect(VipService.Fetch)
	for _, player in Players:GetPlayers() do
		VipService.Fetch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		for key in Passes do
			owned[key][player] = nil
			verifying[key][player] = nil
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key in Passes do
			if passId == Passes[key].Id and passId ~= 0 then
				task.spawn(verify, key, player)
			end
		end
	end)
end

return VipService
