-- Die masteries (docs/REVAMP_PLAN.md section 8): copies of a die past its max level buy small permanent perks for that die.
-- Server (Rules/Mastery, Match) and client (Bag Dice detail) read this one table; every number is a relative tag *tune*.
--   Levels[rarity][n] = { Cost = copies to reach mastery n from n - 1, Dmg = TOTAL hit-damage fraction at n (0.02 = +2%),
--                         Crit = TOTAL crit damage percent points at n (summed over all dice, like die-level crit) }
-- Perks never replace pip abilities. MP-on-kill was considered and left out: it needs a Match hook per kill.
local DieMastery = {}

local function lv(cost: number, dmg: number, crit: number)
	return table.freeze({ Cost = cost, Dmg = dmg, Crit = crit })
end

DieMastery.Levels = table.freeze({
	Common = table.freeze({ lv(10, 0.02, 0), lv(25, 0.04, 0), lv(60, 0.06, 1) }),
	Rare = table.freeze({ lv(8, 0.02, 0), lv(20, 0.04, 0), lv(45, 0.06, 1) }),
	Epic = table.freeze({ lv(5, 0.02, 0), lv(12, 0.04, 0), lv(25, 0.06, 1), lv(50, 0.08, 1) }),
	Legendary = table.freeze({ lv(3, 0.02, 0), lv(6, 0.04, 1), lv(12, 0.06, 1), lv(24, 0.08, 2) }),
	Mythic = table.freeze({ lv(2, 0.02, 1), lv(4, 0.04, 1), lv(8, 0.06, 2), lv(16, 0.08, 2), lv(32, 0.10, 3) }),
	Exclusive = table.freeze({ lv(1, 0.02, 1), lv(3, 0.04, 2), lv(6, 0.06, 2), lv(12, 0.08, 3), lv(24, 0.10, 4) }),
	Secret = table.freeze({ lv(1, 0.02, 1), lv(2, 0.04, 2), lv(4, 0.06, 2), lv(8, 0.08, 3), lv(16, 0.10, 4) }),
})

-- The most mastery levels a die of `rarity` has (0 for an unknown rarity).
function DieMastery.Max(rarity: any): number
	local list = DieMastery.Levels[rarity]
	return if list then #list else 0
end

-- Copies mastery level `n` costs (1..Max), or nil.
function DieMastery.Cost(rarity: any, n: number): number?
	local row = DieMastery.Levels[rarity]
	row = if row then row[n] else nil
	return if row then row.Cost else nil
end

-- Total perk at mastery level `n` (0 = none): { Dmg, Crit }.
function DieMastery.Perk(rarity: any, n: number): { Dmg: number, Crit: number }
	local row = DieMastery.Levels[rarity]
	row = if row then row[n] else nil
	return if row then { Dmg = row.Dmg, Crit = row.Crit } else { Dmg = 0, Crit = 0 }
end

-- Total copies spent to stand at mastery level `n` (used by the refund).
function DieMastery.Spent(rarity: any, n: number): number
	local total = 0
	for i = 1, math.min(n, DieMastery.Max(rarity)) do
		total += DieMastery.Cost(rarity, i) or 0
	end
	return total
end

return table.freeze(DieMastery)
