-- Evolution materials (docs/EVO_MATERIALS.md). Seven universal ESSENCE STONES (one shape, seven colours) and one item per evolvable die:
--   Epic      (1)          Violet: every evolution spends it.
--   Legendary (5)          Amber, Azure, Jade, Crimson, Pearl: a Legendary die spends two, a Mythic / Secret die three; the set differs die to die.
--   Mythic    (1)          Prismatic: only Mythic and Secret dice spend it.
--   Raid      (1 per raid) Hex Ember (Shibuya), Colony Seal (The Culling): every evolution of that raid's dice spends it, beside Violet.
--   Relics    (1 per die)  die-specific, dropped only by Ranger levels (EvoMats.Relic says where and how often).
-- Challenges (Config/Challenges) drop the stones, Ranger (Config/Ranger) the relics. A raid's material and the relics of its dice are only sold,
-- for Raid Tokens (Config/Market). Ids key saved counts: never reuse.
-- Every number is *tune*: Amounts is the whole cost table, Relic.Chance the whole grind.

local Balance = require(script.Parent.Balance)
local Display = require(game:GetService("ReplicatedStorage").Shared.Display)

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
	L01 = { "Borru", "Ant King's Jaw", "a pincer torn from the king of the ants", "jade green + bronze" },
	L02 = { "Kargolan", "Orc Shaman Tusk", "a war shaman's tusk, still warm with fire", "blood red + iron grey" },
	L03 = { "Kakushido", "Six-Eyed Moon", "a crescent blade shard that watches back", "silver + pale violet" },
	L04 = { "Anmo", "Dream Ticket", "a punched ticket for the train nobody wakes from", "indigo + soft cyan" },
	L05 = { "Vemora", "Kaiju Reactor", "the power core of a giant kaiju suit", "steel blue + orange glow" },
	L06 = { "Raikashi", "Stray Soul", "a spirit that slipped out of its body", "smoke grey + ghost white" },
	L07 = { "Kanjako", "Prison Eye", "the eye of a cube that seals anyone it sees", "gold + deep blue" },
	L08 = { "Mahuragu", "Adapting Wheel", "an eight-spoke wheel that turns after every hit", "emerald + white" },
	L09 = { "Hagurama", "Judge's Gavel", "a gavel that has never let the guilty walk", "walnut brown + brass" },
	L10 = { "Tsakuma", "Star Core", "a pebble that weighs as much as a star", "rose pink + white glow" },
	L11 = {
		"Neoyo",
		"Last Film Reel",
		"a reel where every second has the same number of frames",
		"cyan + film black",
	},
	L12 = { "Mechumaro", "Puppet Core", "a machine heart that ran for years on saved energy", "copper + mint light" },
	L13 = {
		"Dogan",
		"Leviathan Tooth",
		"a tooth from something that never stopped being hungry",
		"cream + teal cord",
	},
	M01 = { "Komysh", "Dragon's Wrath", "a fang from the dragon that burned nations", "black + ember orange" },
	M02 = {
		"Tenjiru",
		"Sun Earrings",
		"rising-sun earrings passed down with the first dance",
		"sun gold + white flare",
	},
	M03 = { "Okoron", "Turbo Mask", "a cursed mask for those who outrun ghosts", "magma red + black" },
	M04 = { "Gajou", "Void Blindfold", "it hides eyes that see the infinite", "violet + black, two-tone" },
	M05 = { "Hasoko", "Wild Card", "a card that shows whatever face you need", "hot pink + black, gold star" },
	M06 = { "Honamy", "World Seed", "a seed that never stops growing", "leaf green + warm gold glow" },
	M07 = {
		"Tajii",
		"Broken Chain Link",
		"a link of the endless chain that bound a hunter's spear",
		"dark steel + jade green",
	},
	M08 = { "Gatoh", "Spirit Orb", "a black orb that tastes of everything it swallowed", "indigo + black swirl" },
	M09 = {
		"Nonamin",
		"Spotted Wrap",
		"the cloth from a blade that always hits the same point",
		"cream with dark spots + gold pin",
	},
	S01 = { "Sarpon", "Saucer Beacon", "it calls the mothership down", "toxic teal + lilac" },
	S02 = { "Sokuno", "Cursed Finger", "a finger of the king of curses", "ruby + cracked stone grey" },
	S03 = { "Monarch Jino", "Shadow Crown", "the crown of the monarch of shadows", "black + purple flame" },
	S04 = { "Agrys", "Knight's Plume", "the red plume of the blood-red commander", "crimson + gold trim" },
	S05 = { "Yotta", "Promise Ring", "a silver ring that still holds its promise", "silver + soft violet glow" },
	S06 = {
		"Jagu",
		"Molten Heartstone",
		"a stone that has not cooled since the first eruption",
		"black rock + molten orange core",
	},
	S07 = {
		"True Mohido",
		"Threadbound Needle",
		"a bone needle that is still tied to what it sewed last",
		"bone white + slate cloth, magenta thread",
	},
	L14 = {
		"Humbaba",
		"Cedar Heart",
		"the glowing heartwood of the oldest tree in the forest",
		"deep green + amber sap",
	},
	L15 = {
		"Lamassu",
		"Gate Feather",
		"a stone feather from the wing that shades the gate",
		"pale limestone + turquoise",
	},
	M10 = { "Gugalanna", "Sky Horn", "a horn tip that still smells of thunder", "burnt copper + storm blue" },
	M11 = { "Shamash", "Sun Disc", "a bronze disc that is warm even at midnight", "bronze + bright orange" },
	S08 = {
		"King Gilga",
		"King's Cup",
		"the golden cup that fell when he finally stood up",
		"royal gold + deep crimson",
	},
	S09 = { "Ashtara", "Seventh Veil", "the last veil, woven from the light before sunrise", "dawn rose + turquoise" },
	S10 = { "Enkiru", "Wild Clay", "a handful of clay with a heartbeat", "red clay + grass green" },
	S11 = { "Ereshka", "Seventh Key", "the key to the gate nobody walks back through", "tarnished silver + ash" },
	S12 = {
		"Tiamat",
		"First Tear",
		"a drop of the sea that was there before the world",
		"teal sea glass + violet, gold",
	},
}
-- [die] = the raid that drops it. Its relic is only sold: in the Raid Shop (Config/Market) or a raid bundle (Config/Shop).
EvoMats.RaidRelics = table.freeze({
	L12 = "Shibuya",
	L13 = "Shibuya",
	M09 = "Shibuya",
	S06 = "Shibuya",
	L09 = "The Culling",
	L10 = "The Culling",
	M07 = "The Culling",
	S05 = "The Culling",
})
-- [raid] = the material every evolution of its dice spends.
EvoMats.RaidMats = table.freeze({ Shibuya = "HexEmber", ["The Culling"] = "ColonySeal" })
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
	"L12",
	"L13",
	"M01",
	"M02",
	"M03",
	"M04",
	"M05",
	"M06",
	"M07",
	"M08",
	"M09",
	"S01",
	"S02",
	"S03",
	"S04",
	"S05",
	"S06",
	"S07",
	"L14",
	"L15",
	"M10",
	"M11",
	"S08",
	"S09",
	"S10",
	"S11",
	"S12",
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
local EVENT = {} -- [die] = it comes with Legends of Uruk
for _, list in Balance.EventDice do
	for _, die in list do
		EVENT[die] = true
	end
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
	HexEmber = mat(
		"Hex Ember",
		"Epic",
		"A coal from the burning streets that will not go out. Every evolution of a Shibuya raid die needs it. Sold in the Raid Shop for Raid Tokens.",
		"black coal + crimson and orange fire"
	),
	ColonySeal = mat(
		"Colony Seal",
		"Epic",
		"The seal every player of the game wears. Every evolution of a die from The Culling needs it. Sold in the Raid Shop for Raid Tokens.",
		"teal metal + pale electric glow"
	),
}
for _, die in EvoMats.RelicDice do
	local info = RELICS[die]
	items["Relic" .. die] = mat(
		info[2],
		Display.Dice[die].Rarity,
		`{string.upper(string.sub(info[3], 1, 1))}{string.sub(info[3], 2)}. {if EvoMats.RaidRelics[die]
			then "Sold in the Raid Shop for Raid Tokens"
			elseif EVENT[die] then "Sold in the Odyssey Shop for Lapis and dropped by Ranger levels"
			else "Dropped by Ranger levels"}. Used to evolve {info[1]}.`,
		info[4]
	)
end
EvoMats.Items = table.freeze(items)

-- Which materials each evolvable die spends: Violet, its Legendary stones, and (Mythic / Secret) Prismatic. Ten pairs and ten triples exist, so at most three dice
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
	L12 = recipe({ AM, CR }),
	L13 = recipe({ AZ, JA }),
	M01 = recipe({ AM, JA, CR }, true),
	M02 = recipe({ AM, PE, AZ }, true),
	M03 = recipe({ AM, AZ, CR }, true),
	M04 = recipe({ PE, AZ, JA }, true),
	M05 = recipe({ PE, AZ, CR }, true),
	M06 = recipe({ AM, AZ, JA }, true),
	M07 = recipe({ AM, PE, CR }, true),
	M08 = recipe({ PE, AZ, JA }, true),
	M09 = recipe({ AM, AZ, CR }, true),
	S01 = recipe({ AM, PE, JA }, true),
	S02 = recipe({ AZ, JA, CR }, true),
	S03 = recipe({ PE, JA, CR }, true),
	S04 = recipe({ AM, PE, CR }, true),
	S05 = recipe({ AM, PE, AZ }, true),
	S06 = recipe({ AM, JA, CR }, true),
	S07 = recipe({ PE, AZ, CR }, true),
	L14 = recipe({ JA, CR }),
	L15 = recipe({ PE, AM }),
	M10 = recipe({ AM, CR, PE }, true),
	M11 = recipe({ AM, PE, JA }, true),
	S08 = recipe({ AZ, AM, JA }, true),
	S09 = recipe({ PE, CR, AZ }, true),
	S10 = recipe({ JA, AM, CR }, true),
	S11 = recipe({ PE, AZ, JA }, true),
	S12 = recipe({ CR, JA, AZ }, true),
})

-- Cost per rarity and stage: Epic = Violet, Legendary = of EACH of the die's Legendary stones, Mythic = Prismatic, Relic = its own relics,
-- Raid = its raid's material (raid dice only; sold in fives).
local function row(epic: number, legendary: number, mythic: number?, relic: number, raid: number)
	return table.freeze({ Epic = epic, Legendary = legendary, Mythic = mythic, Relic = relic, Raid = raid })
end
EvoMats.Amounts = table.freeze({
	Legendary = table.freeze({ row(18, 5, nil, 3, 5) }),
	Mythic = table.freeze({ row(28, 7, 1, 4, 10), row(44, 12, 3, 8, 15) }),
	Exclusive = table.freeze({ row(34, 8, 2, 4, 12), row(56, 14, 4, 7, 20) }),
	Secret = table.freeze({ row(40, 10, 3, 5, 15), row(68, 16, 6, 8, 25) }),
})

-- Evolutions that need the raid: Raid Tokens (a currency, profile.RaidTokens) replace the die's relic at that stage (Config/Raids pays 10 a clear
-- in Shibuya's last stage, 20 in The Culling's). *tune*
EvoMats.Raid = table.freeze({ S02 = table.freeze({ Stage = 2, Id = "RaidTokens", Amount = 120 }) })

-- Where a die's relic drops: every Ranger level of the world the die is themed on, one independent roll per clear, with a slightly better
-- chance each level. RaidRelics have no World: Ranger never drops them.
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
	L11 = 4,
	M04 = 4,
	M08 = 4,
	S02 = 4,
	S07 = 4,
} -- the rest: World 1
local CHANCE = { -- [rarity letter of the die id] = chance at Ranger level 1, 2, 3
	L = table.freeze({ 0.25, 0.3, 0.35 }),
	M = table.freeze({ 0.1, 0.12, 0.14 }),
	S = table.freeze({ 0.03, 0.04, 0.05 }),
}
local relics = {}
for _, die in EvoMats.RelicDice do
	relics[die] = table.freeze({
		Id = "Relic" .. die,
		World = if EvoMats.RaidRelics[die] then nil else HOME[die] or 1,
		Chance = CHANCE[string.sub(die, 1, 1)],
	})
end
EvoMats.Relic = table.freeze(relics)

-- Gold each stage costs on top of the materials.
EvoMats.Gold = table.freeze({
	Legendary = table.freeze({ 15000 }),
	Mythic = table.freeze({ 20000, 35000 }),
	Exclusive = table.freeze({ 25000, 42000 }),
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
	local home = EvoMats.RaidRelics[die]
	if home then
		table.insert(lines, { Id = EvoMats.RaidMats[home], Amount = a.Raid })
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
