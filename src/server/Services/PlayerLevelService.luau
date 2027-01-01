-- Publishes every player's account level and equipped title as Player attributes so every client can draw the overhead tag
-- (Shared/NameTagLogic). The level is derived from the profile Xp, which many paths change (rewards, admin, codes),
-- so a light poll keeps it in sync instead of hooking each of them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progression = require(script.Parent.Parent.Config.Progression)
local NameTagLogic = require(ReplicatedStorage.Shared.NameTagLogic)
local Titles = require(script.Parent.Parent.Rules.Titles)
local ProfileService = require(script.Parent.ProfileService)

local PlayerLevelService = {}

local POLL_SECONDS = 2

local function sync(player: Player)
	local profile = ProfileService.Get(player)
	if profile then
		local level = Progression.Level(profile.Xp, Progression.Account)
		if player:GetAttribute(NameTagLogic.LEVEL_ATTRIBUTE) ~= level then
			player:SetAttribute(NameTagLogic.LEVEL_ATTRIBUTE, level)
		end
		local title = Titles.Equipped(profile, level, player.UserId)
		if player:GetAttribute(NameTagLogic.TITLE_ATTRIBUTE) ~= title then
			player:SetAttribute(NameTagLogic.TITLE_ATTRIBUTE, title)
		end
	end
end

function PlayerLevelService.Start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				sync(player)
			end
			task.wait(POLL_SECONDS)
		end
	end)
end

return PlayerLevelService
