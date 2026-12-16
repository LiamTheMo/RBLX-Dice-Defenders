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
	C08 = entry("Two slashes at random enemies, 60% damage each"),
	C09 = entry("Crow dives at the weakest enemy for 80% damage"),
	C10 = entry("Lash hits the front enemy 70% and one enemy behind 50%"),
	C11 = entry("Bolt 100%. Each hit +4% attack speed, max 5 stacks, 2s."),
	C12 = entry("Slap 100% on the front enemy. Every 5th hit: pull it back 4% (Boss 1%)."),
	C13 = entry("Tag 80%. Tagged enemy takes +8% damage from all dice for 3s."),
	C14 = entry("Slow, heavy hits that deal 60% more damage to Brutes and Bosses."),
	C15 = entry("Every hit rolls between 40% and 260% of its damage, 100% on average."),
	C16 = entry("Punch 90%, then an echo punch 60% 0.35 s later."),
	C17 = entry("Ring burst 6 studs, 70% to everything inside."),
	C18 = entry("Thrust pierces 3 enemies: 100%, 70%, 50%."),
	C19 = entry("Spark 80% to the front enemy."),
	C20 = entry("Nail 90% to the front enemy."),
}
