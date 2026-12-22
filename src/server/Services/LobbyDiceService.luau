-- Publishes each player's first equipped dice as the Player attribute LobbyDice so every client can draw the lobby follower
-- dice (Shared/LobbyFollowerLogic, Controllers/LobbyFollowers). Server-authoritative: built from profile.Deck (validated and
-- ownership-checked by Rules/Deck on equip) and re-filtered against profile.Dice; clients cannot set attributes for others.
-- Polled like PlayerLevelService, because decks change through equip, teams and admin paths.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyFollowerLogic = require(ReplicatedStorage.Shared.LobbyFollowerLogic)
local LobbyFollowers = require(script.Parent.Parent.Config.LobbyFollowers)
local ProfileService = require(script.Parent.ProfileService)
local VipService = require(script.Parent.VipService)

local LobbyDiceService = {}

local POLL_SECONDS = 2

local function sync(player: Player)
	local profile = ProfileService.Get(player)
	if profile then
		local cap = LobbyFollowers.maxFollowerDice(VipService.Owns(player, "DisplayAll"))
		local value = LobbyFollowerLogic.encode(profile.Deck, profile.Dice, cap)
		if player:GetAttribute(LobbyFollowerLogic.ATTRIBUTE) ~= value then
			player:SetAttribute(LobbyFollowerLogic.ATTRIBUTE, value)
		end
	end
end

function LobbyDiceService.Start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				sync(player)
			end
			task.wait(POLL_SECONDS)
		end
	end)
end

return LobbyDiceService
