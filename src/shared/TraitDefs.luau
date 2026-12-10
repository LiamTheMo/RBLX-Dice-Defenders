-- Dice traits: one per owned die (Trait Reroll NPC), a permanent buff on that die type in every match.
-- Shared by the server (Rules/Traits, Match) and the client (the reroll menu): pure data and pure functions, no services.
-- dmg / spd are fractions (0.10 = +10% damage / attack speed). Roll odds are per rarity (Weights), then even among its traits.

local TraitDefs = {}

TraitDefs.Cost = 1 -- Trait Crystals per reroll
TraitDefs.Rarities = table.freeze({ "Common", "Rare", "Epic", "Legendary", "Mythic" })
TraitDefs.Weights = table.freeze({ Common = 50, Rare = 28, Epic = 14, Legendary = 6, Mythic = 2 })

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

-- The trait for roll values a (0..1: the rarity) and b (0..1: which of that rarity's traits).
function TraitDefs.Pick(a: number, b: number)
	local total = 0
	for _, r in TraitDefs.Rarities do
		total += TraitDefs.Weights[r]
	end
	local at, rarity = a * total, TraitDefs.Rarities[#TraitDefs.Rarities]
	for _, r in TraitDefs.Rarities do
		at -= TraitDefs.Weights[r]
		if at < 0 then
			rarity = r
			break
		end
	end
	local pool = {}
	for _, trait in TraitDefs.List do
		if trait.Rarity == rarity then
			table.insert(pool, trait)
		end
	end
	return pool[math.min(#pool, math.floor(b * #pool) + 1)]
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
