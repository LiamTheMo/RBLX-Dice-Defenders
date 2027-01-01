-- One-time revamp refund (Rules/Refund, docs/REVAMP_REFUND.md): when a profile loads, Rules/Refund.OnJoin decides it once
-- (flag Balance.RevampRefund.Enabled) and resets the dice with it when ResetInventory is on. Nothing is paid on join: the record
-- waits (Meta.Refund) for the claim popup, whose ClaimRefund remote pays it once. Nothing happens while the flag is off.

local Players = game:GetService("Players")

local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local ProfileSchema = require(script.Parent.Parent.Rules.ProfileSchema)
local Refund = require(script.Parent.Parent.Rules.Refund)
local ProfileService = require(script.Parent.ProfileService)

local RefundService = {}

local function onLoaded(player: Player)
	local profile = ProfileService.Get(player)
	if profile == nil or player.Parent ~= Players then
		return
	end
	if Refund.OnJoin(profile, ProfileSchema.VERSION) then -- no yield from here to MarkChanged
		ProfileService.MarkChanged(player) -- Changed pushes Meta with the pending record
		ProfileService.SaveSoon(player)
	end
end

-- ClaimRefund (seq): pays the pending record. Idempotent: a repeat answers AlreadyClaimed and pays nothing.
local function handleClaim(player: Player): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	local before = Analytics.Snap(profile)
	local ok, result = Refund.Claim(profile)
	if not ok then
		return false, result
	end
	Analytics.Settle(player, profile, before, Analytics.Reason.RevampRefund)
	ProfileService.MarkChanged(player)
	ProfileService.SaveSoon(player) -- the pay and the "taken" flag share one save, so a crash cannot pay it twice
	return true, nil
end

function RefundService.Start()
	ProfileService.Loaded:Connect(function(player)
		task.spawn(onLoaded, player)
	end)
	Net.Handle("ClaimRefund", handleClaim)
end

return RefundService
