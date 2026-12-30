-- Common dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Common (Shared/PipText), so a die with an entry needs no text here.
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	C01 = entry("Hits Grunts for 5% more damage."),
	C02 = entry("Strikes 1.75 times a second. Every 6th hit adds 75 flat damage."),
	C03 = entry(
		"Slow, heavy hits, +12% damage to armored enemies. Tap (30s cd): smash 3 front enemies for 500%, stun 1.5s."
	),
	C04 = entry("Fires 2 shots: one at the front enemy, one at a random living enemy."),
	C05 = entry("Always aims at the enemy with the most health and deals 100% damage to bosses."),
	C06 = entry("Hits slow enemies by 15% for 1.5s."),
	C07 = entry("Every few attacks chain to more enemies for 60% of the hit."),
	C08 = entry("Two slashes per attack, each at a different enemy, 100% each."),
	C09 = entry("A crow dives at the front enemy for 100% damage."),
	C10 = entry("Whip hits the front enemy, and the enemy behind it for 40%."),
	C11 = entry("Bolt 100%. Each hit +4% attack speed, max 5 stacks, 2s."),
	C12 = entry("Slap 100% on the front enemy. Every 5th hit: pull it back 4% (Boss 1%)."),
	C13 = entry("Tag 80%. Tagged enemy takes +8% damage from all dice for 3s."),
	C14 = entry("Slow, heavy hits that deal 60% more damage to Brutes and Bosses."),
	C15 = entry(
		"Hits roll 40–260%. PvE merge copies the highest-pip neighbour's type if possible. Result gains +20% damage for 5s."
	),
	C16 = entry("Punch, then an echo punch for 25% damage 0.35 s later."),
	C17 = entry("Shout ring: enemies within 6 studs of the target take 20%."),
	C18 = entry("Thrust hits the front enemy and 2 behind for 100%, 30%, 15%."),
	C19 = entry(
		"Spark 80%. PvE merge grants a random teammate die +1 pip and their board +12% speed for 4s. Solo buffs you."
	),
	C20 = entry("Nail 100% to the front enemy."),
	C21 = entry("Clay seals deal 100% damage."),
	C22 = entry("Reed spears deal 100% damage."),
}
