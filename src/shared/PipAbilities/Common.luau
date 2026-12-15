-- Common dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Common (Shared/PipText), so a die with an entry needs no text here.
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	C01 = entry("Hits Grunts for 5% more damage."),
	C02 = entry("Strikes 1.75 times a second. Every 6th hit adds 75 flat damage."),
	C03 = entry("Slow, heavy hits that deal 12% more damage to armored enemies."),
	C04 = entry("Fires 2 shots: one at the front enemy, one at a random living enemy."),
	C05 = entry("Always aims at the enemy with the most health and deals 100% damage to bosses."),
	C06 = entry("Hits slow enemies by 15% for 1.5s."),
	C07 = entry("Every few attacks chain to more enemies for 60% of the hit."),
	C08 = entry("Slow, heavy hits that deal 60% more damage to Brutes and Bosses."),
	C09 = entry("Every hit rolls between 40% and 260% of its damage, 100% on average."),
	C10 = entry("Hits have a small chance to root a normal enemy for 1.5s, once per enemy."),
	C11 = entry("Hits splash enemies within 8 studs for 50% of the damage."),
}
