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
	L06 = entry(
		"Shot 100%, its ghost echo repeats at 40%. Tap (40s cd): this die +20% damage and +20% speed for 6.5s."
	),
	L07 = entry(
		"Every 10s a sealing field slows nearby enemies 60% for 4s (bosses 30%); every 3rd field also pushes them back 15%."
	),
	L08 = entry("Hits teach it: +3% damage per hit on a kind, up to +30%."),
	L09 = entry("Gavel 100%. Every 5th hit: a verdict stuns 1s (not bosses), +12% damage taken for 4s."),
	L10 = entry("Falling star: the target takes 100%, enemies within 8 studs take 35%."),
	L11 = entry("Fast strikes 100%. Every 6th hit freezes the target 0.8s. Bosses are slowed 20% instead."),
	L12 = entry("Palm shot 100%. Every hit saves 1 energy, max 15: the cannon spends it."),
	L13 = entry("Biting fish 100%. Every 3rd attack the target is bitten again for 75%."),
	L14 = entry("Root lashes deal 100% damage."),
	L15 = entry("Stone hooves deal 100% damage."),
}
