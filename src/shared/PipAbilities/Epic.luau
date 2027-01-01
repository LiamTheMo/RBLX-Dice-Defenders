-- Epic dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Epic (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	E01 = entry("On summon or merge, copies the highest pip count on the board, minus 2."),
	E02 = entry("Slow stone bolt. +25% damage to armored enemies."),
	E03 = entry("Ice arrow hits for 100%, slows 20% for 1.5s."),
	E04 = entry(
		"Hits burn 3s. Detonate burns within 10 studs every 6s. PvE merge blasts all in reach for 300% plus 35%/s burn for 3s."
	),
	E05 = entry("Flail hits the front enemy, and the enemy behind it for 30%."),
	E06 = entry("Three wind blades per attack, each at a different enemy, 100% each."),
	E07 = entry(
		"Every 7s pulls 5 enemies back 12% (bosses slowed 35%). Tap (45s cd): pull the front enemy back 50%, hit for 200%."
	),
	E08 = entry("Hit 100%, +1 note (max 6). At 6 notes: six ghosts strike random enemies for 50%, notes reset."),
	E09 = entry("Slow heavy punch, then a bubble hits enemies within 5 studs for 20%."),
	E10 = entry("Two hounds bite alternately; each bite gives 4% speed for 4s, up to 3."),
	E11 = entry("Every 4th hit deals 3% of the enemy's current health (a quarter of that on bosses)."),
	E12 = entry("Hits have a 20% chance of a flash for +200% damage."),
	E13 = entry("Axe throws deal 100% damage."),
	E14 = entry("Storm feathers deal 100% damage."),
}
