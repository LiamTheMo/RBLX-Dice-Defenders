-- Rare dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Rare (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	R01 = entry("Hits can slow enemies, and every few hits freeze a normal enemy for 0.6s."),
	R02 = entry(
		"Every hit strikes the front enemy for 90% of its damage, the enemy behind it for 40% and a third for 20%."
	),
	R03 = entry("Fires 3 bolts per attack, each at a different enemy when possible."),
	R04 = entry("Hits stack poison (up to 4 stacks, 4s). A poisoned enemy that dies passes it on."),
	R05 = entry("Boosts the attack speed of the dice next to it by 6%, up and down and side to side."),
	R06 = entry("Hits mark an enemy: it takes +8% damage from every die per stack, up to 3 stacks (bosses half)."),
	R07 = entry("Enemies it kills pay 25% more MP."),
}
