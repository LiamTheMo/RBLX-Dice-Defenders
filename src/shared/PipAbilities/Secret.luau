-- Secret dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Secret (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	S01 = entry(
		"Shots pierce 5 enemies. Every 10s Wyrmfire burns the whole lane for 2% of max health per second for 5s (bosses 1%)."
	),
	S02 = entry("Every 15 hits deals 10% of current health to every enemy (2.5% on bosses)."),
}
