-- When what happens in Ashtara's roll (EventRoll), by the best rarity of the roll. Pure.
--   Times.Of(rank, many) -> { THROW, BLOOM, FALL, DIE, KNEEL?, Total }     rank 1 Common .. 6 Secret; many = more than one die
--   HIT = seconds its fall takes. The pace of the normal roll (a Mythic is 7.2 s in both): no moment under 0.7 s.
--   Times.Beat(rank)     -> the second her star takes the colour of that rarity: it climbs from white, one beat each
local Times = {}

Times.HOLD = 0.9 -- she waits here for the server's answer
Times.THROW, Times.BLOOM, Times.HIT = 1.1, 1.85, 0.3
local FIRST, BEAT = 0.35, 0.42

function Times.Beat(rank: number): number
	return Times.BLOOM + FIRST + BEAT * (rank - 1)
end

function Times.Of(rank: number, many: boolean)
	local secret = rank == 6
	local fall = Times.Beat(rank) + 0.42 + 0.06 * rank + (if secret then 0.4 else 0)
	local die = fall + 0.75
	local over = die + (if many then 2.2 else 1.35) + 0.12 * (rank - 1)
	return {
		THROW = Times.THROW,
		BLOOM = Times.BLOOM,
		FALL = fall,
		DIE = die,
		KNEEL = if secret then over else nil,
		Total = over + (if secret then 2.8 else 0),
	}
end

return Times
