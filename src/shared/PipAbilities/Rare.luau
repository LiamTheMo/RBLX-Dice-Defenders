-- Rare dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Rare (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	R01 = entry("Hits mark an enemy: it takes +8% damage from every die per stack, up to 3 stacks (bosses half)."),
	R02 = entry("Enemies it kills pay 25% more MP."),
	R03 = entry("Bites the front enemy. Every 3rd attack: a second ant hits another enemy for 60%."),
	R04 = entry("Fires 3 bolts per attack, each at a different enemy when possible."),
	R05 = entry("Hits can slow enemies, and every few hits freeze a normal enemy for 0.6s."),
	R06 = entry("Hits stack poison (up to 4 stacks, 4s). A poisoned enemy that dies passes it on."),
	R07 = entry("Drum bomb 60% splash, 6 studs"),
	R08 = entry("Claw swipe 120% damage, slows 10%"),
	R09 = entry("Whip 100%, chains to 1 more enemy for 60%."),
	R10 = entry("Gaze 130%. Curse: +8% damage taken 4s, 3 stacks."),
	R11 = entry("Note 90%. Every 4th shot: heavy note, 8 studs 70%, slow 25%."),
	R12 = entry("Throw 100% to the front enemy and 100% to the next."),
	R13 = entry("Beam pierces 4 enemies for 85% and bleeds them 20%/s 3 s."),
	R14 = entry("Curtain zone 8 studs, 3 s, 40%/s, slow 15%."),
	R15 = entry("Clap hits 2 enemies in a chain: 90%, 70%."),
	R16 = entry("Coin 100%, +40% damage but 20% slower."),
}
