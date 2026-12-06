-- VIP game pass ownership per player: looked up once per join in its own thread (pcall, up to 3 tries) and cached,
-- then kept current by PromptGamePassPurchaseFinished. Readers only read the cache and never yield. A failed lookup
-- reads as "not VIP" (the player pays full price until they rejoin). Changed(player) fires when the answer changes.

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
local owned: { [Player]: boolean } = {} -- absent = not VIP

local function set(player: Player, value: boolean)
	if (owned[player] == true) ~= value then
		owned[player] = if value then true else nil
		VipService.Changed:Fire(player)
	end
end

-- Yields: run it in its own thread.
function VipService.Fetch(player: Player)
	if Passes.Vip.Id == 0 then
		return
	end
	local delay = 1
	for attempt = 1, VipService.ATTEMPTS do
		local ok, has =
			pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Passes.Vip.Id)
		if player.Parent == nil then
			return
		end
		if ok and type(has) == "boolean" then
			set(player, has)
			return
		end
		warn(("[VipService] %s: pass lookup %d failed: %s"):format(tostring(player), attempt, tostring(has)))
		if attempt < VipService.ATTEMPTS then
			task.wait(delay)
			delay *= 2
		end
	end
end

-- PromptGamePassPurchaseFinished is not proof of purchase (its `purchased` flag can be spoofed), so only ownership
-- asked of the platform counts. The ownership cache lags a fresh purchase, hence the retries. Yields.
local verifying: { [Player]: boolean } = {}
function VipService.Verify(player: Player)
	if Passes.Vip.Id == 0 or verifying[player] then
		return
	end
	verifying[player] = true
	for attempt = 1, VERIFY_ATTEMPTS do
		local ok, has =
			pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Passes.Vip.Id)
		if player.Parent == nil then
			break
		end
		if ok and has == true then
			set(player, true)
			break
		end
		if attempt < VERIFY_ATTEMPTS then
			task.wait(VERIFY_DELAY_SECONDS)
		end
	end
	verifying[player] = nil
end

function VipService.IsVip(player: Player): boolean
	if owned[player] == true then
		return true
	end
	local profile = ProfileService.Get(player)
	return profile ~= nil and profile.GrantedPasses ~= nil and profile.GrantedPasses.Vip == true -- admin grant
end

function VipService.Start()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(VipService.Fetch, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(VipService.Fetch, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		verifying[player] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and passId == Passes.Vip.Id and Passes.Vip.Id ~= 0 then
			task.spawn(VipService.Verify, player)
		end
	end)
end

return VipService
