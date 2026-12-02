-- How many icons a reward flies as: logarithmic in the amount, so 8,000 gems is a dozen gems, not 8,000. No Roblox calls.

local RewardFxLogic = {}

RewardFxLogic.MIN = 3 -- any reward is at least this many icons
RewardFxLogic.MAX = 50
RewardFxLogic.PER_DECADE = 8 -- extra icons for every x10 of the amount

-- 10 -> 8, 25 -> 11, 100 -> 16, 1,000 -> 24, 8,000 -> 31, 100,000 -> 40, about 2 million and up -> 50 (MAX). Nil / <= 1 -> MIN.
function RewardFxLogic.count(amount: number?): number
	if type(amount) ~= "number" or amount <= 1 then
		return RewardFxLogic.MIN
	end
	local n = math.floor(RewardFxLogic.PER_DECADE * math.log10(amount) + 0.5)
	return math.clamp(n, RewardFxLogic.MIN, RewardFxLogic.MAX)
end

return RewardFxLogic
