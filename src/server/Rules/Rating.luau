-- Dice Rating (docs/DICE_RATING.md section 2). Pure: no Roblox services. Apply mutates profile.Rating once
-- per duel run id and returns the DuelResult numbers; the caller credits the returned Gold.

local Config = require(script.Parent.Parent.Config.Rating)
local RankRewards = require(script.Parent.Parent.Config.RankRewards)

local Rating = {}

local MAX_INT = 2 ^ 31 - 1

export type Rank = { Index: number, Name: string }

function Rating.RankOf(dr: number): Rank
	local best = Config.Ranks[1]
	for _, rank in Config.Ranks do
		if dr >= rank.Min then
			best = rank
		end
	end
	return { Index = best.Index, Name = best.Name }
end

-- Tier 1..TiersPerRank within the rank (every TierSize DR from its Min; the top tier is open-ended).
function Rating.TierOf(dr: number): number
	local rank = Rating.RankOf(dr)
	local floor = 0
	for _, r in Config.Ranks do
		if r.Index == rank.Index then
			floor = r.Min
		end
	end
	return math.min(Config.TiersPerRank, math.floor((dr - floor) / Config.TierSize) + 1)
end

-- DR of the next tier, or nil in the top tier (Gold III).
function Rating.NextRankAt(dr: number): number?
	local at = Config.TierSize * (math.floor(dr / Config.TierSize) + 1)
	local top = Config.Ranks[#Config.Ranks].Min + Config.TierSize * (Config.TiersPerRank - 1)
	if dr >= top then
		return nil
	end
	return at
end

-- The snapshot sent to clients (docs section 7).
function Rating.View(record)
	local dr = record.DR
	local rank = Rating.RankOf(dr)
	return {
		DR = dr,
		Rank = rank.Name,
		RankIndex = rank.Index,
		Tier = Rating.TierOf(dr),
		NextRankAt = Rating.NextRankAt(dr),
		Streak = record.Streak,
		BestStreak = record.BestStreak,
		Wins = record.Wins,
		Losses = record.Losses,
		Draws = record.Draws,
		LostDR = Rating.Restorable(record), -- DR the last Duel loss cost and DR Restore would give back right now
	}
end

local function bump(n: number): number
	return math.min(MAX_INT, n + 1)
end

-- DR a Restore would give back now: the last Duel loss's cost, only while that loss is still the latest settled match
-- (LostDRRunId == LastDuelRunId), so a newer match, a win or an early-forfeit win voids it.
function Rating.Restorable(record): number
	local lost = record.LostDR
	if type(lost) ~= "number" or lost <= 0 or record.LostDRRunId ~= record.LastDuelRunId then
		return 0
	end
	return math.min(lost, MAX_INT - record.DR)
end

-- Gives back the DR the last Duel loss cost (record.LostDR) once; returns the DR restored (0 when there is nothing).
function Rating.Restore(record): number
	local restored = Rating.Restorable(record)
	if restored <= 0 then
		return 0
	end
	record.DR += restored
	record.LostDR = 0
	return restored
end

-- "Draw" is kept only for old callers: Match/DuelSettle never produce it (docs section 9).
function Rating.Apply(profile, outcome: string, opponentDr: number, runId: number)
	local record = profile.Rating
	if type(record) ~= "table" then
		return false, "NoRating"
	end
	if outcome ~= "Win" and outcome ~= "Loss" and outcome ~= "Draw" then
		return false, "BadOutcome"
	end
	if type(opponentDr) ~= "number" or opponentDr ~= opponentDr or opponentDr < 0 then
		return false, "BadOpponent"
	end
	if type(runId) ~= "number" or runId ~= runId or runId < 1 or runId > MAX_INT or runId % 1 ~= 0 then
		return false, "BadRunId"
	end
	if record.LastDuelRunId == runId then
		return false, "AlreadyApplied"
	end

	local before = record.DR
	local rankBefore = Rating.RankOf(before)
	local gap = Rating.RankOf(opponentDr).Index - rankBefore.Index
	local delta, bonus, gold = 0, 0, 0

	if outcome == "Win" then
		local n = math.min(record.Streak + 1, Config.StreakCap)
		local step = if rankBefore.Index >= #Config.Ranks then Config.TopRankStreakStep else Config.StreakStep
		bonus = math.min(step * record.Streak, Config.StreakBonusCap)
		delta = Random.new(runId):NextInteger(Config.WinMin, Config.WinMax) + bonus -- the same run id always rolls the same
		gold = Config.WinGold * n
		record.Streak = math.min(record.Streak + 1, MAX_INT)
		record.BestStreak = math.max(record.BestStreak, record.Streak)
		record.Wins = bump(record.Wins)
	elseif outcome == "Loss" then
		delta = math.clamp(Config.LossBase + Config.GapStep * gap, Config.LossMin, Config.LossMax)
		record.Streak = 0
		record.Losses = bump(record.Losses)
	end -- "Draw": no change (the Draws counter is legacy and never incremented)

	local after = math.clamp(before + delta, 0, MAX_INT)
	record.DR = after
	if profile.Milestones then -- trophy road steps above the new DR can be claimed again on the way back up
		for _, step in RankRewards.List do
			if step.DR > after then
				profile.Milestones[step.Id] = nil
			end
		end
	end
	record.LostDR = math.max(0, before - after) -- the last Loss's cost, for the DR Restore offer; any later match replaces it
	record.LostDRRunId = runId -- the loss Restore may undo: valid only while it is still LastDuelRunId
	record.LastDuelRunId = runId

	return true,
		{
			Outcome = outcome,
			DRBefore = before,
			DRAfter = after,
			DRDelta = after - before,
			StreakBonus = bonus,
			Streak = record.Streak,
			RankBefore = rankBefore.Name,
			RankAfter = Rating.RankOf(after).Name,
			Gold = gold,
		}
end

return Rating
