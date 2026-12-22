-- Evolution materials (docs/EVO_MATERIALS.md). Seven universal ESSENCE STONES (one shape, seven colours) and one item per evolvable die:
--   Epic      (1)          Violet: every evolution spends it.
--   Legendary (5)          Amber, Azure, Jade, Crimson, Pearl: a Legendary die spends two, a Mythic / Secret die three; the set differs die to die.
--   Mythic    (1)          Prismatic: only Mythic and Secret dice spend it.
--   Relics    (1 per die)  die-specific, dropped only by Ranger levels (EvoMats.Relic says where and how often).
-- Challenges (Config/Challenges) drop the stones; Ranger (Config/Ranger) drops relics. Ids key saved counts: never reuse.
-- Every number is *tune*: Amounts is the whole cost table, Relic.Chance the whole grind.
local FeatureLocks = require(game:GetService("ReplicatedStorage").Shared.FeatureLocks)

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
	S01 = { "Abductor", "Saucer Beacon", "it calls the mothership down", "toxic teal + lilac" },
	S02 = { "Ruinshrine", "Cursed Finger", "a finger of the king of curses", "ruby + cracked stone grey" },
	S03 = { "Revenant", "Shadow Crown", "the crown of the monarch of shadows", "black + purple flame" },
	S04 = { "Sanguine", "Knight's Plume", "the red plume of the blood-red commander", "crimson + gold trim" },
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
	"M01",
	"M02",
	"M03",
	"M04",
	"M05",
	"M06",
	"S01",
	"S02",
	"S03",
	"S04",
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
EvoMats.Items = table.freeze(items)

-- Which materials each evolvable die spends: Violet, its Legendary stones, and (Mythic / Secret) Prismatic. Every Legendary set is unique.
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
	M01 = recipe({ AM, JA, CR }, true),
	M02 = recipe({ AM, PE, AZ }, true),
	M03 = recipe({ AM, AZ, CR }, true),
	M04 = recipe({ PE, AZ, JA }, true),
	M05 = recipe({ PE, AZ, CR }, true),
	M06 = recipe({ AM, AZ, JA }, true),
	S01 = recipe({ AM, PE, JA }, true),
	S02 = recipe({ AZ, JA, CR }, true),
	S03 = recipe({ PE, JA, CR }, true),
	S04 = recipe({ AM, PE, CR }, true),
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

-- Where a die's relic drops: a Ranger level (1..3) of the die's own world, one independent roll per clear. Legendary relics: level 1,
-- Mythic: 2, Secret: 3 (World 2 has three dice and no Secret, so they take one level each). While a world is locked its dice can still be
-- rolled, so their relics drop in World 1; they move home by themselves when FeatureLocks opens the world.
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
	M04 = 4,
	S02 = 4,
} -- the rest: World 1
local LEVEL = { L04 = 2, M02 = 3 }
local function relic(die: string, level: number, chance: number)
	local home = HOME[die] or 1
	local lock = FeatureLocks.Definitions["World" .. home]
	return table.freeze({
		Id = "Relic" .. die,
		World = if lock and lock.Locked then 1 else home,
		Level = if lock and lock.Locked then level else LEVEL[die] or level,
		Chance = chance,
	})
end
local relics = {}
for _, die in EvoMats.RelicDice do
	local kind = string.sub(die, 1, 1)
	relics[die] = if kind == "L"
		then relic(die, 1, 0.25)
		elseif kind == "M" then relic(die, 2, 0.12)
		else relic(die, 3, 0.05)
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
	table.insert(lines, { Id = EvoMats.Relic[die].Id, Amount = a.Relic })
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
