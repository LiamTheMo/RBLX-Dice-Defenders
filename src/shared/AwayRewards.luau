--!strict
-- Rewards for time away, shared so the menus can count up between server pushes; the server alone pays (Rules/Claims.Chest,
-- Services/AwayService). All numbers are *tune*.
--   Away chest: fills from the last claim, online or not, and stops when full.
--   AFK chamber: a lobby player idle for AfkAfter seconds is moved to a server of their own and paid every AfkEvery seconds.
local AwayRewards = {
	ChestSeconds = 24 * 3600,
	ChestMin = 3600, -- the soonest it can be opened
	ChestPays = table.freeze({ Gems = 2500, TraitCrystals = 5, Gold = 5000 }), -- a full chest

	AfkAfter = 15 * 60,
	AfkEvery = 5 * 60,
	AfkHop = 15 * 60, -- Roblox disconnects anyone idle for 20 minutes; a move to a new server starts that clock over
	AfkGems = 5,
	AfkGold = 50,
	AfkBonus = 0.2, -- each of VIP and Roblox Plus
}

-- How full the chest is (0-1) and what it holds (a Rewards bundle).
function AwayRewards.Chest(at: number, now: number): (number, { [string]: number })
	local full = math.clamp((now - at) / AwayRewards.ChestSeconds, 0, 1)
	local bundle = {}
	for currency, n in AwayRewards.ChestPays do
		bundle[currency] = math.floor(n * full)
	end
	return full, bundle
end

-- One AFK payment: Gems, Gold.
function AwayRewards.Afk(vip: boolean, plus: boolean): (number, number)
	local k = 1 + (if vip then AwayRewards.AfkBonus else 0) + (if plus then AwayRewards.AfkBonus else 0)
	return math.round(AwayRewards.AfkGems * k), math.round(AwayRewards.AfkGold * k)
end

return table.freeze(AwayRewards)
