-- Hourly and Daily challenge modes (docs/GROWTH_PLAN.md). A challenge is a normal Solo run of World 1 Stage 1 with ONE modifier from
-- this list applied by Rules/Match (state.modifier); clearing it pays a flat reward once per key (Rules/Challenges owns the keys).
-- Every number is *tune*. Rewards are flat on purpose: no HP term, no per-wave term, so they never snowball.
local Stages = require(script.Parent.Stages)

local Challenges = {}

Challenges.Stage = 1 -- the stage every challenge run plays (world 1)
Challenges.DailyCount = 3 -- modifiers per UTC day
Challenges.KeepSeconds = 3 * 86400 -- a finished key is remembered this long (profile.Challenges), then pruned
Challenges.MaxKeys = 96 -- hard bound on profile.Challenges (72 hourly + 4 daily keys per 3 days)

-- Modifier fields read by Rules/Match: SpeedMul (enemy speed), HpMul (every enemy's HP), BossHpMul (bosses only), SpawnMul (enemies
-- per second), MaxMergePip (a merge of two dice at this pip or higher is refused), Lives (starting lives).
Challenges.Order = table.freeze({ "Swift", "Tough", "Swarm", "IronBosses", "LowMerge", "Fragile" })
Challenges.Modifiers = table.freeze({
	Swift = table.freeze({ Name = "SWIFT ENEMIES", Desc = "Enemies move 40% faster.", SpeedMul = 1.4 }),
	Tough = table.freeze({ Name = "TOUGH ENEMIES", Desc = "Enemies have 60% more HP.", HpMul = 1.6 }),
	Swarm = table.freeze({ Name = "SWARM", Desc = "50% more enemies per wave.", SpawnMul = 1.5 }),
	IronBosses = table.freeze({ Name = "IRON BOSSES", Desc = "Bosses have 2.5x HP.", BossHpMul = 2.5 }),
	LowMerge = table.freeze({ Name = "NO HIGH MERGES", Desc = "Dice cannot merge above 4 pips.", MaxMergePip = 4 }),
	Fragile = table.freeze({ Name = "FRAGILE", Desc = "You only have 2 lives.", Lives = 2 }),
})

-- A reward is { Tier?, N?, Gems?, TraitCrystals? }: Tier 1..5 = that stage material of World 1 (Stages.Material), N copies.
-- Hourly: one entry per hour, picked by the hour's seed. Daily: one per slot, then the chest once all of the day's are cleared.
Challenges.HourlyRewards = table.freeze({
	table.freeze({ Tier = 1, N = 2 }),
	table.freeze({ Tier = 2, N = 1 }),
	table.freeze({ Tier = 3, N = 1 }),
	table.freeze({ TraitCrystals = 2 }),
	table.freeze({ Gems = 50 }),
})
Challenges.DailyRewards = table.freeze({
	table.freeze({ Tier = 2, N = 2 }),
	table.freeze({ Tier = 3, N = 1 }),
	table.freeze({ Tier = 4, N = 1 }),
})
Challenges.DailyChest = table.freeze({ Tier = 5, N = 1, Gems = 100 })

-- The Rewards bundle of one reward entry (World 1 materials).
function Challenges.Bundle(reward: any)
	local bundle = { Gems = reward.Gems, TraitCrystals = reward.TraitCrystals }
	if reward.Tier then
		bundle.Items = { [Stages.Material[1][reward.Tier]] = reward.N or 1 }
	end
	return bundle
end

return table.freeze(Challenges)
