-- Legendary dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Legendary (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	L01 = entry("Hits the strongest enemy. Every 5th attack: dive for 200% extra, stun 1s (not bosses)."),
	L02 = entry("Fire blast: the target takes 100%, enemies within 8 studs take 30%."),
	L03 = entry("Crescent hits the front enemy and splits to 2 more for 20%."),
	L04 = entry("While its whole row is full, every die in that row deals +40% damage and attacks 15% faster."),
	L05 = entry("Stomp: the target takes 100%, enemies within 10 studs take 30%."),
	L06 = entry("Shot 100%. Ghost echo repeats every shot at 40%."),
	L07 = entry(
		"Every 10s a sealing field slows nearby enemies 60% for 4s (bosses 30%); every 3rd field also pushes them back 15%."
	),
	L08 = entry("Hits teach it: +3% damage per hit on a kind, up to +30%."),
}
