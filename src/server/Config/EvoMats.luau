-- Evolution materials (docs/EVO_MATERIALS.md). Seven universal ESSENCE STONES (one shape, seven colours) and one item per evolvable die:
--   Epic      (1)          Violet: every evolution spends it.
--   Legendary (5)          Amber, Azure, Jade, Crimson, Pearl: a Legendary die spends two, a Mythic / Secret die three; the set differs die to die.
--   Mythic    (1)          Prismatic: only Mythic and Secret dice spend it.
--   Relics    (1 per die)  die-specific, dropped only by Ranger levels (EvoMats.Relic says where and how often).
-- Challenges (Config/Challenges) drop the stones; Ranger (Config/Ranger) drops relics. Ids key saved counts: never reuse.
-- Every number is *tune*: Amounts is the whole cost table, Relic.Chance the whole grind.

local EvoMats = {}

local function mat(name: string, rarity: string, desc: string, look: string)
	return table.freeze({ Name = name, Rarity = rarity, Kind = "Material", Description = desc, Look = look })
end

EvoMats.Pools = table.freeze({
	Epic = table.freeze({ "EssenceViolet" }),
	Legendary = table.freeze({ "EssenceAmber", "EssencePearl", "EssenceAzure", "EssenceJade", "EssenceCrimson" }),
	Mythic = table.freeze({ "EssencePrismatic" }),
})

-- Die relics: [die id] = { die name, item name, flavour, Look }; homages to what the die is based on. Item id = "Relic" .. die id.
local RELICS = {
	L01 = { "Carapax", "Ant King's Jaw", "a pincer torn from the king of the ants", "jade green + bronze" },
	L02 = { "Warchant", "Orc Shaman Tusk", "a war shaman's tusk, still warm with fire", "blood red + iron grey" },
	L03 = { "Lunaris", "Six-Eyed Moon", "a crescent blade shard that watches back", "silver + pale violet" },
	L04 = { "Dream Rail", "Dream Ticket", "a punched ticket for the train nobody wakes from", "indigo + soft cyan" },
	L05 = { "Gigabot", "Kaiju Reactor", "the power core of a giant kaiju suit", "steel blue + orange glow" },
	L06 = { "Phantom", "Stray Soul", "a spirit that slipped out of its body", "smoke grey + ghost white" },
	L07 = { "Sealcube", "Prison Eye", "the eye of a cube that seals anyone it sees", "gold + deep blue" },
	L08 = { "Arbiter", "Adapting Wheel", "an eight-spoke wheel that turns after every hit", "emerald + white" },
	L09 = { "Gavel", "Judge's Gavel", "a gavel that has never let the guilty walk", "walnut brown + brass" },
	L10 = { "Massfall", "Star Core", "a pebble that weighs as much as a star", "rose pink + white glow" },
	L11 = {
		"Framelock",
		"Last Film Reel",
		"a reel where every second has the same number of frames",
		"cyan + film black",
	},
	M01 = { "Dreadwing", "Dragon's Wrath", "a fang from the dragon that burned nations", "black + ember orange" },
	M02 = {
		"Solstice",
		"Sun Earrings",
		"rising-sun earrings passed down with the first dance",
		"sun gold + white flare",
	},
	M03 = { "Hellrush", "Turbo Mask", "a cursed mask for those who outrun ghosts", "magma red + black" },
	M04 = { "Twin Void", "Void Blindfold", "it hides eyes that see the infinite", "violet + black, two-tone" },
	M05 = { "Joker", "Wild Card", "a card that shows whatever face you need", "hot pink + black, gold star" },
	M06 = { "Growth", "World Seed", "a seed that never stops growing", "leaf green + warm gold glow" },
	M07 = {
		"Nullblade",
		"Broken Chain Link",
		"a link of the endless chain that bound a hunter's spear",
		"dark steel + jade green",
	},
	M08 = { "Maelstrom", "Spirit Orb", "a black orb that tastes of everything it swallowed", "indigo + black swirl" },
	S01 = { "Abductor", "Saucer Beacon", "it calls the mothership down", "toxic teal + lilac" },
	S02 = { "Ruinshrine", "Cursed Finger", "a finger of the king of curses", "ruby + cracked stone grey" },
	S03 = { "Revenant", "Shadow Crown", "the crown of the monarch of shadows", "black + purple flame" },
	S04 = { "Sanguine", "Knight's Plume", "the red plume of the blood-red commander", "crimson + gold trim" },
	S05 = { "Soulbound", "Promise Ring", "a silver ring that still holds its promise", "silver + soft violet glow" },
}
EvoMats.RelicDice = table.freeze({
	"L01",
	"L02",
	"L03",
	"L04",
	"L05",
	"L06",
	"L07",
	"L08",
	"L09",
	"L10",
	"L11",
	"M01",
	"M02",
	"M03",
	"M04",
	"M05",
	"M06",
	"M07",
	"M08",
	"S01",
	"S02",
	"S03",
	"S04",
	"S05",
})

-- Essence stones: ONE shape (a jagged glowing crystal shard), so only the colour tells them apart.
local function stone(name: string, rarity: string, use: string, colour: string)
	return mat(
		name .. " Essence",
		rarity,
		`A glowing {string.lower(name)} essence stone. Dropped by Challenges. {use}`,
		colour
	)
end
local items = {
	EssenceViolet = stone("Violet", "Epic", "Every evolution needs it.", "violet purple"),
	EssenceAmber = stone("Amber", "Legendary", "Used to evolve dice.", "bright orange"),
	EssenceAzure = stone("Azure", "Legendary", "Used to evolve dice.", "sky blue"),
	EssenceJade = stone("Jade", "Legendary", "Used to evolve dice.", "emerald green"),
	EssenceCrimson = stone("Crimson", "Legendary", "Used to evolve dice.", "blood red"),
	EssencePearl = stone("Pearl", "Legendary", "Used to evolve dice.", "silver white"),
	EssencePrismatic = stone(
		"Prismatic",
		"Mythic",
		"Used to evolve Mythic and Secret dice.",
		"rainbow, shifting through every colour"
	),
}
for _, die in EvoMats.RelicDice do
	local info = RELICS[die]
	items["Relic" .. die] = mat(
		info[2],
		if string.sub(die, 1, 1) == "L" then "Legendary" elseif string.sub(die, 1, 1) == "M" then "Mythic" else "Secret",
		`{string.upper(string.sub(info[3], 1, 1))}{string.sub(info[3], 2)}. Dropped by Ranger levels. Used to evolve {info[1]}.`,
		info[4]
	)
end
items.EmperorHeart = mat(
	"Emperor's Heart",
	"Secret",
	"The still-beating heart of the Hex Emperor. Dropped by the raid. Used for Ruinshrine's second evolution.",
	"black crystal heart + crimson glow"
)
EvoMats.Items = table.freeze(items)

-- Which materials each evolvable die spends: Violet, its Legendary stones, and (Mythic / Secret) Prismatic. Ten pairs and ten triples exist, so at most two dice
-- share a set; the relic is always the die's own.
local function recipe(legendary, prismatic: boolean?)
	return table.freeze({
		Epic = EvoMats.Pools.Epic,
		Legendary = table.freeze(legendary),
		Mythic = if prismatic then "EssencePrismatic" else nil,
	})
end
local AM, PE, AZ, JA, CR = "EssenceAmber", "EssencePearl", "EssenceAzure", "EssenceJade", "EssenceCrimson"
EvoMats.Recipe = table.freeze({
	L01 = recipe({ AM, AZ }),
	L02 = recipe({ AM, CR }),
	L03 = recipe({ PE, AZ }),
	L04 = recipe({ PE, JA }),
	L05 = recipe({ AM, PE }),
	L06 = recipe({ AZ, JA }),
	L07 = recipe({ PE, CR }),
	L08 = recipe({ AZ, CR }),
	L09 = recipe({ AM, JA }),
	L10 = recipe({ JA, CR }),
	L11 = recipe({ PE, AZ }),
	M01 = recipe({ AM, JA, CR }, true),
	M02 = recipe({ AM, PE, AZ }, true),
	M03 = recipe({ AM, AZ, CR }, true),
	M04 = recipe({ PE, AZ, JA }, true),
	M05 = recipe({ PE, AZ, CR }, true),
	M06 = recipe({ AM, AZ, JA }, true),
	M07 = recipe({ AM, PE, CR }, true),
	M08 = recipe({ PE, AZ, JA }, true),
	S01 = recipe({ AM, PE, JA }, true),
	S02 = recipe({ AZ, JA, CR }, true),
	S03 = recipe({ PE, JA, CR }, true),
	S04 = recipe({ AM, PE, CR }, true),
	S05 = recipe({ AM, PE, AZ }, true),
})

-- Cost per rarity and stage: Epic = Violet, Legendary = of EACH of the die's Legendary stones, Mythic = Prismatic, Relic = its own relics.
local function row(epic: number, legendary: number, mythic: number?, relic: number)
	return table.freeze({ Epic = epic, Legendary = legendary, Mythic = mythic, Relic = relic })
end
EvoMats.Amounts = table.freeze({
	Legendary = table.freeze({ row(18, 5, nil, 3) }),
	Mythic = table.freeze({ row(28, 7, 1, 4), row(44, 12, 3, 8) }),
	Secret = table.freeze({ row(40, 10, 3, 5), row(68, 16, 6, 8) }),
})

-- Evolutions that need the raid: this item replaces the die's relic at that stage (Config/Raids pays it: 3 on the week's first clear, then 1). *tune*
EvoMats.Raid = table.freeze({ S02 = table.freeze({ Stage = 2, Id = "EmperorHeart", Amount = 12 }) })

-- Where a die's relic drops: every Ranger level of the world the die is themed on, one independent roll per clear, with a slightly better
-- chance each level. A locked world's relics wait until FeatureLocks opens it.
local HOME = {
	L03 = 2,
	L04 = 2,
	M02 = 2,
	L05 = 3,
	L06 = 3,
	M03 = 3,
	M05 = 3,
	M06 = 3,
	S01 = 3,
	L07 = 4,
	L08 = 4,
	L09 = 4,
	L10 = 4,
	L11 = 4,
	M04 = 4,
	M07 = 4,
	M08 = 4,
	S02 = 4,
	S05 = 4,
} -- the rest: World 1
local CHANCE = { -- [rarity letter of the die id] = chance at Ranger level 1, 2, 3
	L = table.freeze({ 0.25, 0.3, 0.35 }),
	M = table.freeze({ 0.1, 0.12, 0.14 }),
	S = table.freeze({ 0.03, 0.04, 0.05 }),
}
local relics = {}
for _, die in EvoMats.RelicDice do
	relics[die] = table.freeze({ Id = "Relic" .. die, World = HOME[die] or 1, Chance = CHANCE[string.sub(die, 1, 1)] })
end
EvoMats.Relic = table.freeze(relics)

-- Gold each stage costs on top of the materials.
EvoMats.Gold = table.freeze({
	Legendary = table.freeze({ 15000 }),
	Mythic = table.freeze({ 20000, 35000 }),
	Secret = table.freeze({ 30000, 50000 }),
})

-- The ordered { { Id, Amount } } a die's evolution `stage` costs, or nil (no recipe / stage out of range).
function EvoMats.Cost(die: string, rarity: string, stage: number): { { Id: string, Amount: number } }?
	local amounts = EvoMats.Amounts[rarity]
	local a = if amounts then amounts[stage] else nil
	local r = EvoMats.Recipe[die]
	if a == nil or r == nil then
		return nil
	end
	local lines = {}
	for _, id in r.Epic do
		table.insert(lines, { Id = id, Amount = a.Epic })
	end
	for _, id in r.Legendary do
		table.insert(lines, { Id = id, Amount = a.Legendary })
	end
	if r.Mythic and a.Mythic then
		table.insert(lines, { Id = r.Mythic, Amount = a.Mythic })
	end
	local raid = EvoMats.Raid[die]
	if raid and raid.Stage == stage then
		table.insert(lines, { Id = raid.Id, Amount = raid.Amount })
	else
		table.insert(lines, { Id = EvoMats.Relic[die].Id, Amount = a.Relic })
	end
	return lines
end

-- Display table for the Catalog: [die id] = { [stage] = { { Id, Amount } } } for every die with a recipe.
function EvoMats.Recipes()
	local Dice = require(script.Parent.Dice) -- lazy: Inventory requires this module and Dice must stay a leaf
	local out = {}
	for die in EvoMats.Recipe do
		local cfg = Dice.Types[die]
		local stages = {}
		for stage = 1, 2 do
			local lines = if cfg then EvoMats.Cost(die, cfg.rarity, stage) else nil
			if lines then
				table.insert(lines, 1, { Id = "Gold", Amount = EvoMats.Gold[cfg.rarity][stage] })
			end
			stages[stage] = lines
		end
		out[die] = stages
	end
	return out
end

return table.freeze(EvoMats)
