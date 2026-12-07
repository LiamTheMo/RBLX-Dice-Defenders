-- Dice Rating (DR) tuning for the 1v1 Duel (docs/DICE_RATING.md section 2). All values are *tuned*
-- except the streak shape (+1 DR per streak step capped at +10, +100 gold per step, cap 10).
local function rank(index: number, name: string, min: number)
	return table.freeze({ Index = index, Name = name, Min = min })
end

return table.freeze({
	-- Ascending by Min. Each rank has 3 tiers of TierSize DR (I, II, III); the top tier (Gold III) keeps counting above 8000.
	Ranks = table.freeze({
		rank(1, "Bronze", 0),
		rank(2, "Silver", 3000),
		rank(3, "Gold", 6000),
	}),
	TierSize = 1000,
	TiersPerRank = 3,
	WinMin = 25, -- a win pays a random whole number of DR from WinMin to WinMax (seeded by the run id), whatever the opponent
	WinMax = 30,
	LossBase = -20,
	GapStep = 3, -- per rank of (opponent - mine)
	LossMin = -35, -- a loss after the gap (more negative = costlier)
	LossMax = -5,
	StreakStep = 1, -- DR per streak step beyond the first win, up to StreakBonusCap
	TopRankStreakStep = 1, -- the same in the top rank
	StreakBonusCap = 10, -- most extra DR a streak adds
	StreakCap = 10, -- gold only: streak steps that pay gold
	WinGold = 100, -- gold per streak step (n capped at StreakCap)
})
