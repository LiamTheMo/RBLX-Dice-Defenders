-- Epic dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Epic (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	E01 = entry("Hits burn enemies for 3s. Every 6s all burns cash in at once and spread within 10 studs."),
	E02 = entry("On summon or merge, copies the highest pip count on the board, up to pip 7."),
	E03 = entry("Every 7s pulls 5 enemies back 12% of the lane. Bosses are slowed 35% instead."),
	E11 = entry("Every 4th hit deals 3% of the enemy's current health (a quarter of that on bosses)."),
	E12 = entry("Marks 3 enemies; damage dealt to one is shared with the others at 30%."),
	E13 = entry("Pays MP on a timer. At most 3 Curse Coins per board."),
	E14 = entry("Every 8s a random die on the board gets +50% attack speed for 6s."),
}
