-- Epic dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Epic (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	E01 = entry("On summon or merge, copies the highest pip count on the board, up to pip 7."),
	E02 = entry("Slow, heavy stone bolt that hits the front enemy hard."),
	E03 = entry("Ice arrow hits for 100%, slows 20% for 1.5s."),
	E04 = entry("Hits burn enemies for 3s. Every 6s all burns cash in at once and spread within 10 studs."),
	E05 = entry("Flail 200% to the front enemy, 100% to the one behind"),
	E06 = entry("Three wind blades at random enemies, 50% damage each"),
	E07 = entry("Every 7s pulls 5 enemies back 12% of the lane. Bosses are slowed 35% instead."),
	E08 = entry("Hit 100%, +1 note (max 6). At 6 notes: six ghosts strike random enemies for 90%, notes reset."),
	E09 = entry("Punch 260% single target, then bubble 5 studs 40%."),
	E10 = entry("Two hounds bite alternately for 100%; each bite gives 4% speed (stacks 3)."),
	E11 = entry("Every 4th hit deals 3% of the enemy's current health (a quarter of that on bosses)."),
	E12 = entry("Slash 100%, 15% crit chance, crits deal 2.5x."),
}
