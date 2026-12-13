-- Dice traits: one per owned die (Trait Reroll NPC), a permanent buff on that die type in every match.
-- Shared by the server (Rules/Traits, Match) and the client (the reroll menu): pure data and pure functions, no services.
-- dmg / spd are fractions (0.10 = +10% damage / attack speed). The roll odds are here for the menu's Index; the roll itself runs on the server (Rules/Traits).

local TraitDefs = {}

TraitDefs.Cost = 1 -- Trait Crystals per reroll
TraitDefs.GuideStep = "G8" -- the Guidebook step that needs a reroll: shown as SOON, skipped by the chain and the final count, while rerolls are closed
-- Public availability is controlled by FeatureLocks.TraitReroll.

-- Effect fields (all optional; fractions: 0.10 = +10%):
--   Odds             percent chance of one reroll landing on this trait (Mythic / Secret only; the others split their rarity evenly)
--   Dmg / Spd        flat damage / attack speed
--   Boss             damage to bosses            Opener  damage to enemies above 75% HP     Exec  damage to enemies under 25% HP
--   Siphon           extra kill MP for this die's kills
--   Focus            { Step, Max }: damage per consecutive hit on one enemy, stacking up to Max
--   Pyre             a kill splashes this share of the killing hit onto nearby enemies
--   Momentum         { Spd, Secs }: attack speed after this die merges
--   Overload         { Every, Mul }: every Nth attack deals Mul x damage
--   Echo             chance an attack fires again at once
--   Hex              { Pct, Secs }: hits mark the enemy, a marked enemy takes Pct more damage from every die
--   Decree           { Every, Spd, Secs }: every Nth attack gives ALL the seat's dice Spd attack speed for Secs (refreshes, no stack)
--   Convert          { Over, Per, Dmg, Spd, Max }: MP above Over is drained into a bank; every Per banked MP gives this die Dmg damage and Spd attack speed, up to Max steps
--   Jackpot          { Chance, Mul, Spd, Secs }: an attack deals Mul x damage and gives this die Spd attack speed for Secs
--   Dot              every damage-over-time effect this die applies (poison, burn, any future DoT) deals this much more (1.0 = +100%); does nothing on a die without a DoT
--   MergeTwice       the die's merge ability (Gavel, Harlequin, Marauder) fires twice; does nothing on a die without one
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
	table.insert(list, t("Sharp" .. level, "Sharp " .. nth, rarity, { Dmg = ({ 0.06, 0.12, 0.24 })[level] }))
	table.insert(list, t("Nimble" .. level, "Nimble " .. nth, rarity, { Spd = ({ 0.08, 0.16, 0.34 })[level] }))
	table.insert(list, t("Siphon" .. level, "Siphon " .. nth, rarity, { Siphon = ({ 0.07, 0.14, 0.28 })[level] }))
	table.insert(list, t("Opener" .. level, "Opener " .. nth, rarity, { Opener = ({ 0.20, 0.35, 0.70 })[level] }))
	table.insert(list, t("Hunter" .. level, "Hunter " .. nth, rarity, { Boss = ({ 0.10, 0.20, 0.45 })[level] }))
end
table.insert(list, t("Executioner", "Executioner", "Legendary", { Exec = 3.0 }))
table.insert(list, t("Focus", "Tunnel Vision", "Legendary", { Focus = { Step = 0.12, Max = 5 } }))
table.insert(list, t("Pyre", "Pyre", "Legendary", { Dmg = 0.20, Pyre = 3.0 }))
table.insert(list, t("Momentum", "Adrenaline", "Legendary", { Dmg = 0.25, Momentum = { Spd = 1.5, Secs = 10 } }))
table.insert(
	list,
	t("Overload", "Overload", "Secret", { Odds = 0.1, Dmg = 0.30, Spd = 0.25, Overload = { Every = 5, Mul = 7 } })
)
table.insert(list, t("Affliction", "Torment", "Mythic", { Odds = 0.7, Dmg = 0.10, Dot = 1.0 }))
table.insert(list, t("Twin", "Twin", "Mythic", { Odds = 0.4, Dmg = 0.10, MergeTwice = true }))
table.insert(list, t("Echo", "Echo", "Mythic", { Odds = 0.5, Dmg = 0.30, Spd = 0.25, Echo = 0.50 }))
table.insert(
	list,
	t("Hex", "Deathmark", "Mythic", { Odds = 0.6, Dmg = 0.30, Spd = 0.20, Hex = { Pct = 0.50, Secs = 4 } })
)
table.insert(
	list,
	t("Fortune", "Fortune", "Secret", {
		Odds = 0.2,
		Dmg = 0.35,
		Spd = 0.35,
		Convert = { Over = 10000, Per = 1000, Dmg = 0.01, Spd = 0.005, Max = 100 },
		Jackpot = { Chance = 0.15, Mul = 8, Spd = 0.5, Secs = 4 },
	})
)
table.insert(
	list,
	t("Apex", "Sovereign", "Mythic", {
		Odds = 0.3,
		Dmg = 1.0,
		Spd = 0.70,
		Boss = 1.0,
		Exec = 1.5,
		Pyre = 1.5,
		Decree = { Every = 8, Spd = 0.30, Secs = 4 },
	})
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
-- Percent per rarity (sums to 100). Common to Legendary split their share evenly (a Legendary trait is 1%); a Mythic or Secret trait
-- sets its own `Odds` (percent): the better the trait, the rarer (Mythic and Secret odds climb in steps of 0.1%, 0.1% to 0.7%; they sum to the rarity's weight).
TraitDefs.Weights = table.freeze({ Common = 48.2, Rare = 30, Epic = 15, Legendary = 4, Mythic = 2.5, Secret = 0.3 })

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
	return trait.Odds or TraitDefs.Weights[trait.Rarity] / total / same * 100
end

local function pct(x: number): string
	return `{math.floor(x * 100 + 0.5)}%`
end

-- One line per effect: "+4% Damage" / "Every 5th attack deals x3 damage".
function TraitDefs.DescribeLines(trait): { string }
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
	if trait.Dot then
		add(`+{pct(trait.Dot)} Damage over time`)
	end
	if trait.MergeTwice then
		add("Merge ability triggers twice")
	end
	if trait.Decree then
		local d = trait.Decree
		add(`Every {d.Every}th attack: ALL dice +{pct(d.Spd)} Atk Speed for {d.Secs}s`)
	end
	if trait.Convert then
		local c = trait.Convert
		add(
			`MP over {c.Over} becomes stats: every {c.Per} MP = +{pct(c.Dmg)} Damage, +{pct(c.Spd)} Atk Speed (up to {c.Max}x)`
		)
	end
	if trait.Jackpot then
		local j = trait.Jackpot
		add(`Jackpot: {pct(j.Chance)} of attacks deal x{j.Mul} Damage and give +{pct(j.Spd)} Atk Speed for {j.Secs}s`)
	end
	return parts
end

function TraitDefs.Describe(trait): string
	return table.concat(TraitDefs.DescribeLines(trait), ", ")
end

return TraitDefs
