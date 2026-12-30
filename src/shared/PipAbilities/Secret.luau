-- Secret dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Secret (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	S01 = entry(
		"Beam 100%, pulls target back 5% every 3s (Boss 1%). Every 12th hit: lift, pull 30% (never Boss), +200%."
	),
	S02 = entry("Slash volley: the target takes 100% and 2 behind 25%, all bleed 8%/s for 3s."),
	S03 = entry("Shadow bolt. Every 15th hit: 10% current health from all enemies (bosses 2.5%)."),
	S04 = entry("Slash hits the front enemy and pierces 2 more for 40%."),
	S05 = entry(
		"Sworn blade 100%. Tap (45s cd): the queen arrives, all dice +80% damage 10s, strongest enemy takes 800%."
	),
	S06 = entry("Lava bomb 100%. Every hit burns the target for 25% per second for 5s."),
	S07 = entry(
		"Drag any die with the same pips onto it: it is sewn in, +1 pip, and True Mohido uses its abilities (last 2 dice)."
	),
	S08 = entry("Golden blades deal 100% damage."),
	S09 = entry("Dawn shards deal 100% damage."),
	S10 = entry("Clay fists deal 100% damage."),
	S11 = entry("Ash feathers deal 100% damage."),
}
