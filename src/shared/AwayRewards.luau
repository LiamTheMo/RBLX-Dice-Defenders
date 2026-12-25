--!strict
-- Rewards for time away, shared so the menus can count up between server pushes; the server alone pays (Rules/Claims.Chest,
-- Services/AwayService). All numbers are *tune*.
--   Away chest: fills from the last claim, online or not, and stops when full.
--   AFK chamber: a lobby player idle for AfkAfter seconds is moved to a server of their own and paid every AfkEvery seconds.
local AwayRewards = {
	ChestSeconds = 12 * 3600,
	ChestMin = 3600, -- the soonest it can be opened
	ChestGems = 150,
	ChestShard = "TabletRare",
	ChestShards = 4,

	AfkAfter = 15 * 60,
	AfkEvery = 5 * 60,
	AfkHop = 15 * 60, -- Roblox disconnects anyone idle for 20 minutes; a move to a new server starts that clock over
	AfkGems = 5,
	AfkGold = 50,
	AfkBonus = 0.2, -- each of VIP and Roblox Plus
}

-- How full the chest is (0-1) and what it holds.
function AwayRewards.Chest(at: number, now: number): (number, number, number)
	local full = math.clamp((now - at) / AwayRewards.ChestSeconds, 0, 1)
	return full, math.floor(AwayRewards.ChestGems * full), math.floor(AwayRewards.ChestShards * full)
end

-- One AFK payment: Gems, Gold.
function AwayRewards.Afk(vip: boolean, plus: boolean): (number, number)
	local k = 1 + (if vip then AwayRewards.AfkBonus else 0) + (if plus then AwayRewards.AfkBonus else 0)
	return math.round(AwayRewards.AfkGems * k), math.round(AwayRewards.AfkGold * k)
end

return table.freeze(AwayRewards)
