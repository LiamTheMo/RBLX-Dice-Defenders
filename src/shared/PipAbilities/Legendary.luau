-- Legendary dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Legendary (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	L01 = entry("Every 10s a Time Rift slows nearby enemies 60% for 4s (bosses 30%); every 3rd rift also rewinds them 15%."),
	L02 = entry(
		"Merges next to Spiral Gear keep the dragged die's type. Every few merges also spawn a free pip-1 die."
	),
	L03 = entry("While its whole row is full, every die in that row deals +40% damage and attacks 15% faster."),
	L04 = entry(
		"While its whole column is full, every die in that column attacks 15% faster and deals +100% damage to Brutes and Bosses."
	),
	L05 = entry("While all 15 cells are full, every die you own deals +60% damage and attacks 25% faster."),
	L06 = entry(
		"Every die you own deals +10% damage and attacks 4% faster for each different die type on your board (up to 5)."
	),
	L07 = entry("Every 5th hit deals 2% of the enemy's current health (0.5% on bosses)."),
	L08 = entry("+2% damage for every wave cleared this match, up to +200%."),
	L09 = entry(
		"Links up to 6 enemies and shares 15% of its damage to each of the others. Bosses are never linked; Brutes share half."
	),
	L10 = entry("Every 12s re-triggers the timer abilities of adjacent dice (Dome Veil at most once per 10s)."),
	L11 = entry("Pays 5% extra on the MP you earn, and Power Up costs 15% less."),
}
