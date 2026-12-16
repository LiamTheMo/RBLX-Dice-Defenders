-- Mythic dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Mythic (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	M01 = entry(
		"Dragonfire breath hits the 3 front enemies for 100% and marks them with Dread 4s: +15% damage from all dice."
	),
	M02 = entry("Sun slash 200%, pierces 3 enemies, burn 2% max health/s 5s (Bosses 1%)"),
	M03 = entry("Slash 100%. Each hit +5% attack speed, max 12 stacks. At max: next shot crits."),
	M04 = entry(
		"Singularity: With exactly one Twin Void on your board, it deals 10× damage and attacks 2× as fast. 10% of those hits deal 20× damage."
	),
}
