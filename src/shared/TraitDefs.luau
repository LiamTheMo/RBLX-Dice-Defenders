-- Dice traits: one per owned die (Trait Reroll NPC), a permanent buff on that die type in every match.
-- Shared by the server (Rules/Traits, Match) and the client (the reroll menu): pure data and pure functions, no services.
-- dmg / spd are fractions (0.10 = +10% damage / attack speed). The roll odds are here for the menu's Index; the roll itself runs on the server (Rules/Traits).

local TraitDefs = {}

TraitDefs.Cost = 1 -- Trait Crystals per reroll
TraitDefs.GuideStep = "G8" -- the Guidebook step that needs a reroll: shown as SOON, skipped by the chain and the final count, while rerolls are closed
TraitDefs.RerollOpen = false -- false: the menu shows COMING SOON and the server refuses every reroll (set true once the traits are final)

-- Effect fields (all optional; fractions: 0.10 = +10%):
--   Dmg / Spd        flat damage / attack speed
--   Boss             damage to bosses            Opener  damage to enemies above 75% HP     Exec  damage to enemies under 25% HP
--   Siphon           extra kill MP for this die's kills
--   Focus            { Step, Max }: damage per consecutive hit on one enemy, stacking up to Max
--   Pyre             a kill splashes this share of the killing hit onto nearby enemies
--   Momentum         { Spd, Secs }: attack speed after this die merges
--   Overload         { Every, Mul }: every Nth attack deals Mul x damage
--   Echo             chance an attack fires again at once
--   Hex              { Pct, Secs }: hits mark the enemy, a marked enemy takes Pct more damage from every die
--   Jackpot          { Chance, Mul, Spd, Secs }: an attack deals Mul x damage and gives this die Spd attack speed for Secs
-- (no crit fields on purpose: crit damage from die levels is account-wide and huge, so per-die crit would dwarf everything else)
local function t(id: string, name: string, rarity: string, effect: { [string]: any })
	effect.Id, effect.Name, effect.Rarity = id, name, rarity
	return table.freeze(effect)
end

local ROMAN = { "I", "II", "III" }
local list = {}
-- Common to Epic: five families, level I / II / III = Common / Rare / Epic.
for level, rarity in { "Common", "Rare", "Epic" } do
	local nth = ROMAN[level]
	table.insert(list, t("Sharp" .. level, "Sharp " .. nth, rarity, { Dmg = ({ 0.02, 0.04, 0.06 })[level] }))
	table.insert(list, t("Nimble" .. level, "Nimble " .. nth, rarity, { Spd = ({ 0.02, 0.04, 0.06 })[level] }))
	table.insert(list, t("Siphon" .. level, "Siphon " .. nth, rarity, { Siphon = ({ 0.05, 0.10, 0.15 })[level] }))
	table.insert(list, t("Opener" .. level, "Opener " .. nth, rarity, { Opener = ({ 0.05, 0.10, 0.15 })[level] }))
	table.insert(list, t("Hunter" .. level, "Hunter " .. nth, rarity, { Boss = ({ 0.04, 0.08, 0.12 })[level] }))
end
table.insert(list, t("Executioner", "Executioner", "Legendary", { Exec = 0.30 }))
table.insert(list, t("Focus", "Focus", "Legendary", { Focus = { Step = 0.04, Max = 5 } }))
table.insert(list, t("Pyre", "Pyre", "Legendary", { Pyre = 0.25 }))
table.insert(list, t("Momentum", "Momentum", "Legendary", { Momentum = { Spd = 0.25, Secs = 6 } }))
table.insert(list, t("Overload", "Overload", "Mythic", { Dmg = 0.08, Spd = 0.10, Overload = { Every = 5, Mul = 3 } }))
table.insert(list, t("Echo", "Echo", "Mythic", { Dmg = 0.10, Spd = 0.10, Echo = 0.12 }))
table.insert(list, t("Hex", "Hex", "Mythic", { Dmg = 0.12, Spd = 0.06, Hex = { Pct = 0.10, Secs = 4 } }))
table.insert(
	list,
	t(
		"Fortune",
		"Fortune",
		"Secret",
		{ Dmg = 0.10, Spd = 0.10, Jackpot = { Chance = 0.08, Mul = 5, Spd = 0.25, Secs = 4 } }
	)
)
TraitDefs.List = table.freeze(list)

TraitDefs.ById = (function()
	local by = {}
	for _, trait in TraitDefs.List do
		by[trait.Id] = trait
	end
	return table.freeze(by)
end)()

-- Roll odds: per rarity, then even among that rarity's traits. Published in the menu's Index; the server rolls with them.
TraitDefs.Rarities = table.freeze({ "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" })
-- Percent per rarity (sums to 100); a Legendary trait is 1% each, a Mythic 0.4%, the Secret 0.1%.
TraitDefs.Weights = table.freeze({ Common = 50, Rare = 30, Epic = 14.7, Legendary = 4, Mythic = 1.2, Secret = 0.1 })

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

local function pct(x: number): string
	return `{math.floor(x * 100 + 0.5)}%`
end

-- One line per effect: "+4% Damage" / "Every 5th attack deals x3 damage".
function TraitDefs.Describe(trait): string
	local parts = {}
	local function add(text: string)
		table.insert(parts, text)
	end
	if trait.Dmg then
		add(`+{pct(trait.Dmg)} Damage`)
	end
	if trait.Spd then
		add(`+{pct(trait.Spd)} Atk Speed`)
	end
	if trait.Siphon then
		add(`+{pct(trait.Siphon)} MP from kills`)
	end
	if trait.Opener then
		add(`+{pct(trait.Opener)} Damage to enemies above 75% HP`)
	end
	if trait.Boss then
		add(`+{pct(trait.Boss)} Damage to bosses`)
	end
	if trait.Exec then
		add(`+{pct(trait.Exec)} Damage to enemies under 25% HP`)
	end
	if trait.Focus then
		add(`Each hit on the same enemy: +{pct(trait.Focus.Step)} Damage, up to {trait.Focus.Max} times`)
	end
	if trait.Pyre then
		add(`Kills explode for {pct(trait.Pyre)} of the hit`)
	end
	if trait.Momentum then
		add(`After merging: +{pct(trait.Momentum.Spd)} Atk Speed for {trait.Momentum.Secs}s`)
	end
	if trait.Overload then
		add(`Every {trait.Overload.Every}th attack deals x{trait.Overload.Mul} Damage`)
	end
	if trait.Echo then
		add(`{pct(trait.Echo)} chance to attack twice`)
	end
	if trait.Hex then
		add(`Hits mark enemies: +{pct(trait.Hex.Pct)} Damage from every die for {trait.Hex.Secs}s`)
	end
	if trait.Jackpot then
		local j = trait.Jackpot
		add(`Jackpot: {pct(j.Chance)} of attacks deal x{j.Mul} Damage and give +{pct(j.Spd)} Atk Speed for {j.Secs}s`)
	end
	return table.concat(parts, ", ")
end

return TraitDefs
