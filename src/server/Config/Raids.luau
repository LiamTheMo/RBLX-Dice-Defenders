-- Weekly Co-op raid (docs/GROWTH_PLAN.md "Raid mode"). A raid is a normal World 1 stage run of two players whose every boss is one
-- variant, with these Match fields (Rules/Match.SetModifier: HpMul, BossHpMul, Lives, BossVariant, Burn), on the raid's own map. Pay is flat on purpose: no HP
-- term, no per-wave term. Every number is *tune*. Rules/Raids owns the weekly key (profile.Challenges "R<week>"); a raid may be played any number of times.
local Raids = {}

Raids.List = table.freeze({
	table.freeze({
		Id = "CrimsonSiege", -- the first raid's id, kept
		Name = "SHIBUYA",
		Desc = "The Hex Emperor burns the street. A die left in fire loses a pip: merge on the cell to put it out.",
		World = 1, -- the run's enemies, HP and stage rules
		Map = 5, -- its own street (Shared/Worlds.RaidMap, ReplicatedStorage.Maps.World5)
		Stage = 3, -- World 1 stage 3: clear wave 20, bosses on waves 5, 10, 15 and 20 (both players need stages 1-2 cleared)
		Modifier = table.freeze({
			-- 2026-12-24 sim (two merging bots): a level-10 Legendary duo clears it and meets the Shrine 2-3 times, a level-10 Epic duo
			-- falls on wave 20. At the old 1.25 x 2 the boss died in 1-3 s and never opened it.
			HpMul = 10,
			BossHpMul = 10,
			Lives = 3,
			BossVariant = "HexEmperor",
			-- The burning board (Rules/Burn): from wave From, every Every seconds one cell of each board catches fire (Max at once); the die
			-- on it loses a pip after Seconds. While his Shrine stands the gap is ShrineMul as long.
			Burn = table.freeze({ From = 2, Every = 12, Seconds = 14, Max = 4, Shrine = "BoneShrine", ShrineMul = 0.4 }),
		}),
		-- First = this week's first clear, Repeat = every later clear. The Heart is the only evolution material (Config/EvoMats.Raid):
		-- essence is Challenges only, relics Ranger only.
		First = table.freeze({ TraitCrystals = 5, Gems = 250, Items = table.freeze({ EmperorHeart = 3 }) }),
		Repeat = table.freeze({ TraitCrystals = 2, Gems = 75, Items = table.freeze({ EmperorHeart = 1 }) }),
		-- Raid-only dice (Balance.RaidDice): one independent roll each per clear.
		Dice = table.freeze({
			table.freeze({ Id = "S05", Chance = 0.01 }),
			table.freeze({ Id = "M07", Chance = 0.025 }),
			table.freeze({ Id = "L09", Chance = 0.06 }),
			table.freeze({ Id = "L10", Chance = 0.06 }),
		}),
	}),
})

return table.freeze(Raids)
