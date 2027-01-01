-- RedeemCode remote: thin glue between the guard, the profile and Rules/Redeem.
-- Replies are ok, or one of Invalid, Expired, AlreadyRedeemed, RateLimited (plus the
-- guard's own codes). Never trusts anything from the client but the typed text.

local Players = game:GetService("Players")

local Balance = require(script.Parent.Parent.Config.Balance)
local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
local Codes = require(script.Parent.Parent.Config.Codes)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local Redeem = require(script.Parent.Parent.Rules.Redeem)
local ProfileService = require(script.Parent.ProfileService)
local ShopService = require(script.Parent.ShopService)

local RedeemService = {}

-- shortcut: the guessing limiter lives only for this server session; rejoining resets it (5 free guesses, then one per
-- 15/30/60.. s lock). Enough for a secret code of 8+ characters; store failures per UserId before shipping a short one.
local sessions = {} -- player -> { limiter, lastLog }

local function handleRedeem(player: Player, text: string): (boolean, string?)
	local profile = ProfileService.Get(player)
	if profile == nil or player.Parent == nil then
		return false, "NotLoaded"
	end
	local session = sessions[player]
	if session == nil then
		session = { limiter = Redeem.NewLimiter(), lastLog = -math.huge }
		sessions[player] = session
	end
	local now = os.time()
	local before = Analytics.Snap(profile)
	local holdings = ShopService.Holdings(profile)
	local ok, code, abuse = Redeem.Attempt(session.limiter, profile, text, now)
	if ok then
		local entry = Codes.ByCode[Redeem.Normalize(text)] -- log the stable Id, never the typed (possibly secret) code
		Analytics.Settle(player, profile, before, Analytics.Reason.CodeRedeem, { fields = { entry and entry.Id } })
		ShopService.FireGain(player, profile, holdings, nil, nil, true)
		ProfileService.MarkChanged(player)
		return true, nil
	end
	local failures = session.limiter.failures
	if abuse then
		warn(("[Redeem] kicking %s: %d failed codes"):format(tostring(player), failures))
		player:Kick("Disconnected.")
	elseif failures > Balance.Redeem.freeFailures and now - session.lastLog >= Balance.LogInterval then
		session.lastLog = now
		warn(("[Redeem] %s locked: %d failed codes"):format(tostring(player), failures))
	end
	return false, code
end

-- The Rewards NPC's one-time gift for joining the group and favoriting the game. Only the player's own client can see a favorite,
-- so that is on the honour system; the group membership is verified here.
local function handleClaimCommunity(player: Player): (boolean, string?)
	local okGroup, inGroup = pcall(player.IsInGroupAsync, player, Balance.CommunityGroupId)
	if not (okGroup and inGroup) then
		return false, "NotInGroup"
	end
	local profile = ProfileService.Get(player)
	if profile == nil or player.Parent == nil then
		return false, "NotLoaded"
	end
	local before = Analytics.Snap(profile)
	local holdings = ShopService.Holdings(profile)
	local ok, code = Redeem.ClaimId(profile, "community", os.time())
	if not ok then
		return false, code
	end
	Analytics.Settle(player, profile, before, Analytics.Reason.CodeRedeem, { fields = { "community" } })
	ShopService.FireGain(player, profile, holdings)
	ProfileService.MarkChanged(player)
	return true, nil
end

function RedeemService.Init()
	Net.Handle("RedeemCode", handleRedeem)
	Net.Handle("ClaimCommunity", handleClaimCommunity)
end

function RedeemService.Start()
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
end

return RedeemService
