-- Weekly Co-op raid (docs/GROWTH_PLAN.md "Raid mode"). A raid is a normal World 1 stage run of two players whose every boss is one
-- variant, with these Match fields (Rules/Match.SetModifier: HpMul, BossHpMul, Lives, plus BossVariant). Pay is flat on purpose: no HP
-- term, no per-wave term. Every number is *tune*. Rules/Raids owns the attempt and weekly keys (profile.Challenges "A<day>_<n>", "R<week>").
local Raids = {}

Raids.AttemptsPerDay = 2 -- per player, UTC day
Raids.List = table.freeze({
	table.freeze({
		Id = "CrimsonSiege",
		Name = "CRIMSON SIEGE",
		Desc = "Four Crimson Knight waves with armoured ranks. Bring a friend.",
		Stage = 3, -- World 1 stage 3: clear wave 20, bosses on waves 5, 10, 15 and 20 (both players need stages 1-2 cleared)
		Modifier = table.freeze({ HpMul = 1.25, BossHpMul = 2, Lives = 3, BossVariant = "CourtJester" }), -- CourtJester = the Crimson Knight look
		-- Rewards: Mats = { [tier 1..5] = count } of World 1 materials (Stages.Material[1]); First = this week's first clear, Repeat = every later clear.
		First = table.freeze({ Mats = table.freeze({ [4] = 2, [5] = 1 }), TraitCrystals = 5, Gems = 250 }),
		Repeat = table.freeze({ Mats = table.freeze({ [4] = 1 }), TraitCrystals = 2, Gems = 75 }),
	}),
})

return table.freeze(Raids)
