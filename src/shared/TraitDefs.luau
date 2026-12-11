-- Dice traits: one per owned die (Trait Reroll NPC), a permanent buff on that die type in every match.
-- Shared by the server (Rules/Traits, Match) and the client (the reroll menu): pure data and pure functions, no services.
-- dmg / spd are fractions (0.10 = +10% damage / attack speed). The roll odds are here for the menu's Index; the roll itself runs on the server (Rules/Traits).

local TraitDefs = {}

TraitDefs.Cost = 1 -- Trait Crystals per reroll
TraitDefs.RerollOpen = false -- false: the menu shows COMING SOON and the server refuses every reroll (set true once the traits are final)

local function t(id: string, name: string, rarity: string, dmg: number, spd: number)
	return table.freeze({ Id = id, Name = name, Rarity = rarity, Dmg = dmg, Spd = spd })
end

TraitDefs.List = table.freeze({
	t("Sturdy", "Sturdy", "Common", 0.05, 0),
	t("Nimble", "Nimble", "Common", 0, 0.05),
	t("Sharp", "Sharp", "Rare", 0.10, 0),
	t("Swift", "Swift", "Rare", 0, 0.10),
	t("Keen", "Keen", "Epic", 0.15, 0.05),
	t("Frenzied", "Frenzied", "Epic", 0.05, 0.15),
	t("Ruthless", "Ruthless", "Legendary", 0.30, 0.05),
	t("Tempo", "Tempo", "Legendary", 0.15, 0.20),
	t("Apex", "Apex", "Mythic", 0.50, 0.25),
})

TraitDefs.ById = (function()
	local by = {}
	for _, trait in TraitDefs.List do
		by[trait.Id] = trait
	end
	return table.freeze(by)
end)()

-- Roll odds: per rarity, then even among that rarity's traits. Published in the menu's Index; the server rolls with them.
TraitDefs.Rarities = table.freeze({ "Common", "Rare", "Epic", "Legendary", "Mythic" })
TraitDefs.Weights = table.freeze({ Common = 50, Rare = 28, Epic = 14, Legendary = 6, Mythic = 2 })

-- Percent chance of one reroll landing on `trait`.
function TraitDefs.Chance(trait): number
	local total, same = 0, 0
	for _, r in TraitDefs.Rarities do
		total += TraitDefs.Weights[r]
	end
	for _, other in TraitDefs.List do
		if other.Rarity == trait.Rarity then
			same += 1
		end
	end
	return TraitDefs.Weights[trait.Rarity] / total / same * 100
end

-- "+10% Damage" / "+15% Damage, +5% Atk Speed".
function TraitDefs.Describe(trait): string
	local parts = {}
	if trait.Dmg > 0 then
		table.insert(parts, `+{math.floor(trait.Dmg * 100 + 0.5)}% Damage`)
	end
	if trait.Spd > 0 then
		table.insert(parts, `+{math.floor(trait.Spd * 100 + 0.5)}% Atk Speed`)
	end
	return table.concat(parts, ", ")
end

return TraitDefs
