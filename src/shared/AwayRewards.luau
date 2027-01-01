--!strict
-- Rewards for time away, shared so the screen can count up between server pushes; the server alone pays (Services/AwayService).
-- All numbers are *tune*.
--   AFK chamber: a lobby player idle for AfkAfter seconds is moved to a server of their own and paid every AfkEvery seconds.
local AwayRewards = {
	AfkAfter = 15 * 60,
	AfkEvery = 5 * 60,
	AfkHop = 15 * 60, -- Roblox disconnects anyone idle for 20 minutes; a move to a new server starts that clock over
	AfkGems = 5,
	AfkGold = 50,
	AfkBonus = 0.2, -- each of VIP and Roblox Plus
}

-- One AFK payment: Gems, Gold.
function AwayRewards.Afk(vip: boolean, plus: boolean): (number, number)
	local k = 1 + (if vip then AwayRewards.AfkBonus else 0) + (if plus then AwayRewards.AfkBonus else 0)
	return math.round(AwayRewards.AfkGems * k), math.round(AwayRewards.AfkGold * k)
end

return table.freeze(AwayRewards)
