-- Awards the experience badges of Config/Badges. Callers (MatchService) say what happened; this only talks to the platform.
-- Fire and forget: AwardBadge yields, so each call runs in its own thread under pcall, and a key is tried once per player per
-- server session (the platform ignores a badge the player already owns).
local BadgeServicePlatform = game:GetService("BadgeService")
local Players = game:GetService("Players")

local Badges = require(script.Parent.Parent.Config.Badges)

local BadgeService = {}

local tried: { [number]: { [string]: boolean } } = {}

local function award(player: Player, key: string)
	local def = Badges.Defs[key]
	if def == nil or def.Id == 0 or player.Parent == nil then
		return
	end
	local mine = tried[player.UserId]
	if mine == nil then
		mine = {}
		tried[player.UserId] = mine
	end
	if mine[key] then
		return
	end
	mine[key] = true
	task.spawn(function()
		local ok, err = pcall(function()
			if not BadgeServicePlatform:UserHasBadgeAsync(player.UserId, def.Id) then -- re-awarding logs a warning every time
				BadgeServicePlatform:AwardBadge(player.UserId, def.Id)
			end
		end)
		if not ok then
			mine[key] = nil -- a failed call may be tried again on the next trigger
			warn(("[BadgeService] %s: %s: %s"):format(tostring(player), key, tostring(err)))
		end
	end)
end

function BadgeService.Award(player: Player, key: string)
	award(player, key)
end

-- A finished Co-op / Solo run (not a Duel): the first run, then every wave badge `waves` reached.
function BadgeService.Run(player: Player, waves: number)
	award(player, "FirstRun")
	for _, key in Badges.WaveKeys(waves) do
		award(player, key)
	end
end

-- Roll.Buy results ({ {Id, Rarity, New} }): one badge per rarity rolled.
function BadgeService.Rolled(player: Player, results: { any })
	for _, r in results do
		local key = Badges.Rolls[r.Rarity]
		if key then
			award(player, key)
		end
	end
end

function BadgeService.BossDie(player: Player)
	award(player, "BossDie")
end

function BadgeService.Start()
	Players.PlayerRemoving:Connect(function(player)
		tried[player.UserId] = nil
	end)
end

return BadgeService
