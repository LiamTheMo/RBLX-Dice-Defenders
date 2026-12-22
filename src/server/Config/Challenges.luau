-- Challenges (docs/GROWTH_PLAN.md, docs/EVO_MATERIALS.md): a Solo run of a RANDOM released Story map, played to wave 30 at a hard enemy-HP
-- multiplier, paying Story-style Gold / Gems / XP by the waves played (Rules/Match + MatchService.stageSpec, times Tier.RewardMul)
-- plus the tier's evolution materials (Config/EvoMats) rolled once on a clear. Three tiers run at once: ONE Half-hourly, THREE Daily and
-- ONE Weekly. The map, the one twist (Modifier) and the featured materials are a pure function of the clock (Rules/Challenges owns the keys),
-- so every player sees the same set and the client never names a modifier or a drop: it only sends (kind, index).
-- HP: Tier.Mul x BaseHp over the Story's stage-1 enemies: Half 6x, Daily 8x, Weekly 10x. Every number is *tune*.
local EvoMats = require(script.Parent.EvoMats)
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)

local Challenges = {}

Challenges.ClearWave = 30 -- every challenge is a wave-30 run (Story stage 6 of its map)
Challenges.Stage = 6 -- the Story stage whose pay formula, clear wave and boss cadence a challenge borrows
Challenges.BaseHp = 2 -- Stages.HpMul[3]: the unit the tier multipliers 3 / 4 / 5 scale
Challenges.DailyCount = 3 -- Daily challenges per UTC day
Challenges.KeepSeconds = 3 * 86400 -- a finished key is remembered this long (profile.Challenges), then pruned
Challenges.MaxKeys = 240 -- hard bound on profile.Challenges (144 half-hourly + 9 daily + 1 weekly per 3 days, plus raid keys)

-- Modifier fields read by Rules/Match: SpeedMul (enemy speed), BossHpMul (bosses only), SpawnMul (enemies per second), MaxMergePip (a merge of
-- two dice at this pip or higher is refused), Lives (starting lives). HP is the tier's, so no plain HpMul modifier exists any more.
Challenges.Order = table.freeze({ "Swift", "Swarm", "IronBosses", "LowMerge", "Fragile" })
Challenges.Modifiers = table.freeze({
	Swift = table.freeze({ Name = "SWIFT ENEMIES", Desc = "Enemies move 40% faster.", SpeedMul = 1.4 }),
	Swarm = table.freeze({ Name = "SWARM", Desc = "50% more enemies per wave.", SpawnMul = 1.5 }),
	IronBosses = table.freeze({ Name = "IRON BOSSES", Desc = "Bosses have 50% more HP.", BossHpMul = 1.5 }),
	LowMerge = table.freeze({ Name = "NO HIGH MERGES", Desc = "Dice cannot merge above 4 pips.", MaxMergePip = 4 }),
	Fragile = table.freeze({ Name = "FRAGILE", Desc = "You only have 2 lives.", Lives = 2 }),
})

-- Tiers. Seconds = window length (Weekly: a Monday-start UTC week). Mul = difficulty over BaseHp. RewardMul scales the Story pay of the
-- run. Gems / TraitCrystals = flat extra on a clear. Drops[pool] = { Count = kinds featured from the pool (all of it when >= its size),
-- Chance = per featured kind, Min / Max = copies }. Half-hourly: rare and small. Daily: sure ores and cores, rare hearts. Weekly: big.
local function drop(count: number, chance: number, min: number, max: number)
	return table.freeze({ Count = count, Chance = chance, Min = min, Max = max })
end
Challenges.Tiers = table.freeze({
	Half = table.freeze({
		Name = "HALF-HOURLY",
		Seconds = 1800,
		Mul = 3,
		RewardMul = 1.25,
		Gems = 0,
		TraitCrystals = 0,
		Drops = table.freeze({
			Epic = drop(4, 0.10, 1, 1),
			Legendary = drop(4, 0.03, 1, 1),
			Mythic = drop(1, 0.003, 1, 1),
		}),
	}),
	Daily = table.freeze({
		Name = "DAILY",
		Seconds = 86400,
		Mul = 4,
		RewardMul = 1.5,
		Gems = 50,
		TraitCrystals = 1,
		Drops = table.freeze({
			Epic = drop(4, 1, 3, 4),
			Legendary = drop(4, 1, 1, 2),
			Mythic = drop(1, 0.10, 1, 1),
		}),
	}),
	Weekly = table.freeze({
		Name = "WEEKLY",
		Seconds = 7 * 86400,
		Mul = 5,
		RewardMul = 2,
		Gems = 250,
		TraitCrystals = 3,
		Drops = table.freeze({
			Epic = drop(4, 1, 14, 18),
			Legendary = drop(4, 1, 5, 7),
			Mythic = drop(2, 0.5, 1, 2),
		}),
	}),
})

-- The Story worlds a challenge may pick: World 1 plus every later world that is not admin-locked (FeatureLocks), in id order.
function Challenges.Worlds(): { number }
	local out = { 1 }
	for world = 2, 4 do
		local lock = FeatureLocks.Definitions["World" .. world]
		if lock and lock.Locked ~= true then
			table.insert(out, world)
		end
	end
	return out
end

-- The enemy-HP multiplier of a tier (Match.runHpMul).
function Challenges.HpMul(tier: string): number
	return Challenges.Tiers[tier].Mul * Challenges.BaseHp
end

-- The pool of an item id (Epic / Legendary / Mythic), for display.
function Challenges.PoolOf(id: string): string?
	for pool, ids in EvoMats.Pools do
		if table.find(ids, id) then
			return pool
		end
	end
	return nil
end

return table.freeze(Challenges)
