-- Legendary dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Legendary (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	L01 = entry("Hits the strongest for 200%. Every 5th attack: dive, 450%, stun 1s (not bosses)."),
	L02 = entry("Fire blast, 8 studs, 120%."),
	L03 = entry("Crescent 150% to the front, splits to 2 more at 80%"),
	L04 = entry("While its whole row is full, every die in that row deals +40% damage and attacks 15% faster."),
	L05 = entry("Stomp 130% to everything within 10 studs of the front enemy."),
	L06 = entry("Shot 100%. Ghost echo repeats every shot at 40%."),
	L07 = entry(
		"Every 10s a Time Rift slows nearby enemies 60% for 4s (bosses 30%); every 3rd rift also rewinds them 15%."
	),
	L08 = entry("Slash 130%. Hits give +4% damage vs that enemy kind (cap +60%)."),
}
