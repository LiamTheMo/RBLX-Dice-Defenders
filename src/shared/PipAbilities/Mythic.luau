-- Mythic dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Mythic (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	M01 = entry(
		"Breath hits the front enemy and 2 behind for 50%. Hit enemies get Dread: +15% damage taken 4s (bosses +7.5%)."
	),
	M02 = entry("Sun slash pierces 2 more enemies for 15% and burns all it hits 5s."),
	M03 = entry(
		"Slash 100%. Each hit +5% attack speed, max 12. Every 12th hit: next shot crits. Tap (45s cd): +33% speed 6.5s, 7 hits of 65%."
	),
	M04 = entry(
		"Singularity: With exactly one Gajou on your board, it deals 10× damage and attacks 2× as fast. 10% of those hits deal 20× damage."
	),
	M05 = entry(
		"Drag it onto any die with the same pips: Hasoko turns into that die and both stay. Hasoko on Hasoko merges for +1 pip."
	),
	M06 = entry(
		"Every 30s: +1 pip and it turns into a random die from your deck, even another Honamy. Stops at pip 7."
	),
	M07 = entry("Spear hits the strongest enemy. +40% damage to bosses."),
	M08 = entry("Spirit stream 100%. Every kill on your lane stores a spirit, max 20: each adds 2% damage."),
	M09 = entry("Blunt cut 100%. Every 3rd hit measures the target: +20% damage taken for 4s."),
	M10 = entry("Horns of fire deal 100% damage."),
	M11 = entry("Sun rays burn: 25% damage/s for 4s."),
}
