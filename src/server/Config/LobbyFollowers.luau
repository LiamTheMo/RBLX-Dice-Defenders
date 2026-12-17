-- Lobby follower dice entitlement (Shared/LobbyFollowerLogic): how many equipped dice trail a player in the lobby.
local LobbyFollowerLogic = require(game:GetService("ReplicatedStorage").Shared.LobbyFollowerLogic)

local LobbyFollowers = {}

LobbyFollowers.Default = LobbyFollowerLogic.FOLLOWER_SLOTS -- 3
LobbyFollowers.Extended = LobbyFollowerLogic.MAX_SLOTS -- 5, for the future gamepass
-- Future gamepass id: leave nil until the product exists (none is created here). When set, owners get Extended.
LobbyFollowers.GamepassId = nil :: number?

-- Server-side entitlement hook: dice shown behind this player. `owns` = optional (player, gamepassId) -> boolean.
function LobbyFollowers.maxFollowerDice(player: Player, owns: ((Player, number) -> boolean)?): number
	local id = LobbyFollowers.GamepassId
	if id and owns and owns(player, id) then
		return LobbyFollowers.Extended
	end
	return LobbyFollowers.Default
end

return LobbyFollowers
