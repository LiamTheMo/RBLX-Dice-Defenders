-- Secret dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Secret (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	S01 = entry("Beam 120%, pulls target back 5% (Boss 1%). Every 12th hit: lift, pull 30% (never Boss), 300%."),
	S02 = entry("A slash volley hits 3 enemies for 80% and bleeds them 25%/s 3 s."),
	S03 = entry("Shadow bolt 300%. Every 15th hit: 10% current health to all, boss 2.5%."),
	S04 = entry("Slash hits the front for 130% and pierces 2 more for 60%."),
}
