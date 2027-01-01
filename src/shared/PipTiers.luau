-- Generic pip-tier and evolution bonuses: the PLACEHOLDER every die gets until it has its own entry in Shared/Movesets (nothing once all 63 do)
-- (docs/MOVESET_FRAMEWORK.md "Evolution implementation"). One table feeds both the server (Rules/Moveset.Bonus) and the
-- texts (PipAbilities), so a number and its description can never drift. Rows stack: a die at pip 7 has the 3, 5 and 7 rows.
-- dmg = extra damage fraction, spd = extra attack-speed fraction. Pure data: client and server may require it.
local PipTiers = {}

PipTiers.Rows = table.freeze({
	table.freeze({ pip = 3, dmg = 0.06, spd = 0, placeholder = true }),
	table.freeze({ pip = 5, dmg = 0.08, spd = 0.04, placeholder = true }),
	table.freeze({ pip = 7, dmg = 0.10, spd = 0.06, placeholder = true }),
})

-- Evolution rows (Legendary and better), on top of pip 7: stage 1, then stage 2 for the dice in SecondEvo.
PipTiers.Evo = table.freeze({
	table.freeze({ stage = 1, dmg = 0.35, spd = 0.15, placeholder = true }), -- a major upgrade: more than all three pip rows together
	table.freeze({ stage = 2, dmg = 0.45, spd = 0.20, placeholder = true }),
})

PipTiers.EvoRarities = table.freeze({ Legendary = true, Mythic = true, Exclusive = true, Secret = true })

-- Dice with a second evolution (framework open question 8, default).
PipTiers.SecondEvo = table.freeze({
	M01 = true,
	M02 = true,
	M03 = true,
	M04 = true,
	M05 = true,
	M06 = true,
	M07 = true,
	M08 = true,
	M09 = true,
	S01 = true,
	S02 = true,
	S03 = true,
	S04 = true,
	S05 = true,
	S06 = true,
	S07 = true,
	M10 = true,
	M11 = true,
	S08 = true,
	S09 = true,
	S10 = true,
	S11 = true,
	S12 = true,
})

-- Cumulative (damage, attack speed) fractions for a die at `pip` with evolution `evo` (0 = none).
function PipTiers.Bonus(pip: number, evo: number?): (number, number)
	local dmg, spd = 0, 0
	for _, row in PipTiers.Rows do
		if pip >= row.pip then
			dmg += row.dmg
			spd += row.spd
		end
	end
	for _, row in PipTiers.Evo do
		if (evo or 0) >= row.stage then
			dmg += row.dmg
			spd += row.spd
		end
	end
	return dmg, spd
end

-- "+6% damage." / "+8% damage, +4% attack speed." for a Rows or Evo entry.
function PipTiers.Text(row): string
	local parts = {}
	if row.dmg > 0 then
		table.insert(parts, ("+%d%% damage"):format(math.floor(row.dmg * 100 + 0.5)))
	end
	if row.spd > 0 then
		table.insert(parts, ("+%d%% attack speed"):format(math.floor(row.spd * 100 + 0.5)))
	end
	return table.concat(parts, ", ") .. "."
end

return table.freeze(PipTiers)
