local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Net = require(script.Parent.Parent.Infrastructure.Net)
local Dice = require(script.Parent.Parent.Config.Dice)
local Passes = require(script.Parent.Parent.Config.Passes)
local TitleDefs = require(game:GetService("ReplicatedStorage").Shared.TitleDefs)
local Admin = require(script.Parent.Parent.Rules.Admin)
local Gift = require(script.Parent.Parent.Rules.Gift)
local MatchService = require(script.Parent.MatchService)
local ProfileService = require(script.Parent.ProfileService)
local ShopService = require(script.Parent.ShopService)
local VipService = require(script.Parent.VipService)

local AdminService = {}
local busy = false
local TOPIC = "AdminBroadcast"
local subscribed = false

local function edit(action, userId, kind, id, quantity)
	local player = Players:GetPlayerByUserId(userId)
	if kind == "World" then
		if not player then
			return false, "NoLiveMatch"
		end
		MatchService.AdminWorld(player, tonumber(id) or 1)
		return true
	end
	if kind == "MP" then
		return MatchService.AdminMP(player, if action == "Give" then quantity else -quantity)
	end
	if not player then
		return ProfileService.EditOffline(userId, function(profile)
			return Admin.Apply(profile, action, kind, id, quantity)
		end)
	end
	local profile = ProfileService.Get(player)
	if not profile then
		return false, "ProfileBusy"
	end
	local holdings = ShopService.Holdings(profile)
	local ok, code = Admin.Apply(profile, action, kind, id, quantity)
	if not ok then
		return false, code
	end
	if action == "Give" then
		local bundle = Gift.Shape(kind, id, quantity) and Gift.Bundle(kind, id, quantity)
		local text = if bundle
			then Gift.Describe(bundle)
			elseif kind == "Passes" then `Gift: {Passes[id].Name} game pass`
			elseif kind == "Titles" then `New title: {TitleDefs.ById[id].text}! Equip it in your Profile.`
			elseif kind == "Shiny" then `Gift: Shiny {Dice.Types[id].name}`
			elseif kind == "OdysseyPass" then `Gift: Odyssey Pass {if id == "Skip" then "+10 levels" else id}`
			else ("Gift: %d %s"):format(quantity, if id ~= "" then id else kind)
		if kind == "Passes" then
			Net.Fire("PurchaseFx", player, { Offer = "gain", Gift = text, Pass = id })
		elseif kind == "Xp" then
			Net.Fire("PurchaseFx", player, { Offer = "gain", Gift = text, Xp = quantity })
		elseif not ShopService.FireGain(player, profile, holdings, nil, text) then
			Net.Fire("Gifted", player, { Text = text }) -- a cosmetic has no reward card: the banner says it
		end
	end
	if kind == "Passes" then
		VipService.Changed:Fire(player) -- re-push the VIP discount and shop state
	end
	local resetting = action == "Reset"
	if resetting then
		MatchService.AdminReset(player)
	end
	ProfileService.MarkChanged(player)
	if resetting then
		ProfileService.BlockForReset(player)
	end
	local saved, saveCode = ProfileService.SaveNow(player)
	if resetting then
		-- Rejoin to discard client-local settings. The release save retries pending writes.
		task.delay(0.75, function()
			if player.Parent == Players then
				player:Kick(
					if saved
						then "Your game profile was reset. Rejoin to start fresh."
						else "Your session closed after an admin profile edit. Please rejoin."
				)
			end
		end)
	end
	if saved then
		return true
	end
	if saveCode == "NotLoaded" or saveCode == "LeaseLost" or saveCode == "StaleRevision" then
		return false, "SaveUncertain"
	end
	return true, "SavePending"
end

local function handle(player, action, userId, kind, id, quantity)
	if not Admin.IsAllowed(player.UserId) then
		return false, "Forbidden"
	end
	if busy then
		return false, "AdminBusy"
	end
	busy = true
	local ran, ok, code = pcall(edit, action, userId, kind, id, quantity)
	busy = false
	if not ran then
		warn("[Admin] Edit error: " .. tostring(ok))
		return false, "SaveUncertain"
	end
	if ok then
		print(("[Admin] %d %s %s %s x%d for %d"):format(player.UserId, action, kind, id, quantity, userId))
	end
	return ok, code
end

local function deliver(text: any)
	if not Admin.AnnounceShape(text) then
		return
	end
	for _, player in Players:GetPlayers() do
		pcall(Net.Fire, "Broadcast", player, { Text = text })
	end
end

-- Filtered once here (the sender's context), then every server shows the same line. Studio skips the filter.
local function handleAnnounce(player, text)
	if not Admin.IsAllowed(player.UserId) then
		return false, "Forbidden"
	end
	text = string.match(text, "^%s*(.-)%s*$")
	if #text == 0 then
		return false, "BadText"
	end
	if not RunService:IsStudio() then
		local ok, filtered = pcall(function()
			return TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
				:GetNonChatStringForBroadcastAsync()
		end)
		if not ok then
			return false, "Unavailable"
		end
		text = filtered
	end
	if not Admin.AnnounceShape(text) then
		return false, "BadText"
	end
	print(("[Admin] %d announce: %s"):format(player.UserId, text))
	local published = subscribed
		and pcall(function()
			game:GetService("MessagingService"):PublishAsync(TOPIC, { Text = text })
		end)
	if not published then
		deliver(text) -- Studio, or no subscription: this server only
	end
	return true
end

local function showButton(player)
	if Admin.IsAllowed(player.UserId) then
		player:SetAttribute("AdminPanelAllowed", true)
	end
end

function AdminService.Init()
	Net.Handle("AdminAction", handle)
	Net.Handle("AdminAnnounce", handleAnnounce)
end

function AdminService.Start()
	if not RunService:IsStudio() then
		task.spawn(function()
			local delay = 2
			while not subscribed do
				subscribed = pcall(function()
					game:GetService("MessagingService"):SubscribeAsync(TOPIC, function(message)
						local data = message.Data
						deliver(if type(data) == "table" then data.Text else nil)
					end)
				end)
				if not subscribed then
					task.wait(delay)
					delay = math.min(delay * 2, 60)
				end
			end
		end)
	end
	Players.PlayerAdded:Connect(showButton)
	for _, player in Players:GetPlayers() do
		showButton(player)
	end
end

return AdminService
