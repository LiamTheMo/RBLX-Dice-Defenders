-- Challenges (docs/GROWTH_PLAN.md, docs/EVO_MATERIALS.md): a Solo run of a RANDOM released Story map, played to wave 30 at a hard enemy-HP
-- multiplier, paying Story-style Gold / Gems / XP by the waves played (Rules/Match + MatchService.stageSpec, times Tier.RewardMul)
-- plus the tier's evolution materials (Config/EvoMats) rolled once on a clear. Three tiers run at once: ONE Half-hourly, THREE Daily and
-- ONE Weekly. The map, the one twist (Modifier) and the featured materials are a pure function of the clock (Rules/Challenges owns the keys),
-- so every player sees the same set and the client never names a modifier or a drop: it only sends (kind, index).
-- HP scales ON TOP of the Story: Tier.HpMul (Half 6x, Daily 8x, Weekly 10x) x the map's own Story stage 6. Every number is *tune*.
local EvoMats = require(script.Parent.EvoMats)
local Stages = require(script.Parent.Stages)
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)

local Challenges = {}

Challenges.ClearWave = 30 -- every challenge is a wave-30 run (Story stage 6 of its map)
Challenges.Stage = 6 -- the Story stage whose pay formula, clear wave and boss cadence a challenge borrows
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

-- Tiers. Seconds = window length (Weekly: a Monday-start UTC week). HpMul = enemy HP over the map's Story stage 6. RewardMul scales the Story pay of the
-- run. Gems / TraitCrystals = flat extra on a clear. Drops[pool] = { Count..MaxCount = kinds featured from the pool, picked per challenge
-- (all of it when >= its size), Chance = per featured kind, Min / Max = copies }. Numbers: owner, 2026-12-22.
local function drop(count: number, chance: number, min: number, max: number, maxCount: number?)
	return table.freeze({ Count = count, MaxCount = maxCount or count, Chance = chance, Min = min, Max = max })
end
Challenges.Tiers = table.freeze({
	Half = table.freeze({
		Name = "HALF-HOURLY",
		Seconds = 1800,
		HpMul = 6,
		RewardMul = 1.25,
		Gems = 500,
		TraitCrystals = 1,
		Drops = table.freeze({
			Epic = drop(1, 0.20, 1, 1),
			Legendary = drop(2, 0.80, 1, 2, 3),
			Mythic = drop(1, 0.10, 1, 1),
		}),
	}),
	Daily = table.freeze({
		Name = "DAILY",
		Seconds = 86400,
		HpMul = 8,
		RewardMul = 1.5,
		Gems = 2500,
		TraitCrystals = 5,
		Drops = table.freeze({
			Epic = drop(1, 1, 6, 8),
			Legendary = drop(2, 1, 1, 4, 3),
			Mythic = drop(1, 0.80, 1, 2),
		}),
	}),
	Weekly = table.freeze({
		Name = "WEEKLY",
		Seconds = 7 * 86400,
		HpMul = 10,
		RewardMul = 2,
		Gems = 10000,
		TraitCrystals = 25,
		Drops = table.freeze({
			Epic = drop(1, 1, 28, 36),
			Legendary = drop(5, 1, 5, 7),
			Mythic = drop(1, 1, 1, 2),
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

-- The whole enemy-HP multiplier of a tier on a map (Match.runHpMul).
function Challenges.HpMul(tier: string, world: number): number
	return Challenges.Tiers[tier].HpMul * Stages.StoryHpMul(world, Challenges.Stage)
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
