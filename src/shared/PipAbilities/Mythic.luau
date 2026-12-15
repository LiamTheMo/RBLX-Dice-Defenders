-- Mythic dice pip rows: `base` = the die's Config/Dice description (a spec keeps them equal). pip3 / pip5 / pip7 / evo1 / evo2 are
-- GENERATED from the die's entry in Shared/Movesets/Mythic (Shared/PipText), so a die with an entry needs no text here. An entry written
-- by hand carries `legacy = true`: its numbers are not in the text (a spec lists them, and the digit check skips them).
local function entry(base: string)
	return table.freeze({ base = base })
end

return {
	M01 = entry(
		"Singularity: With exactly one Twin Void on your board, it deals 10× damage and attacks 2× as fast. 10% of those hits deal 20× damage."
	),
	M02 = entry("Every 15s, all enemies take 1.5× damage (1.25× on bosses) for 5s."),
	M03 = entry(
		"Merge two Oath Chains: Duel locks 2 of the opponent's dice for 5s. Co-op / Solo: every Oath Chain merge gives ALL dice, teammates' too, +15% damage and +7.5% attack speed for the rest of the match (up to 100 merges)."
	),
	M04 = entry(
		"Merge two Trick Masks: Duel knocks the opponent's 2 highest-pip dice down to a lower pip. Co-op: 2 random dice on your teammate's board gain 1-2 pips (Solo: on your own board)."
	),
	M05 = entry(
		"Merge two Hex Cleavers: Duel sends 6 Grunts into the opponent's lane. Co-op: pays 2 Summons' worth of MP."
	),
}
