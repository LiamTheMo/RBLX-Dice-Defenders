-- Lobby follower dice entitlement (Shared/LobbyFollowerLogic): how many equipped dice trail a player in the lobby.
local LobbyFollowerLogic = require(game:GetService("ReplicatedStorage").Shared.LobbyFollowerLogic)

local LobbyFollowers = {}

LobbyFollowers.Default = LobbyFollowerLogic.FOLLOWER_SLOTS -- 3
LobbyFollowers.Extended = LobbyFollowerLogic.MAX_SLOTS -- 5: the Display All game pass (Config/Passes)

function LobbyFollowers.maxFollowerDice(displayAll: boolean): number
	return if displayAll then LobbyFollowers.Extended else LobbyFollowers.Default
end

return LobbyFollowers
