-- Evolution materials (docs/EVO_MATERIALS.md). Theme: colour-forged "sunsteel" (blades that take the colour of the wielder, anime-style).
-- Three shared pools and one die-specific relic:
--   Epic ORES      (4 colours)  every evolution spends two of them.
--   Legendary CORES (4)         every evolution spends two of them (the pair differs die to die).
--   Mythic HEARTS  (2)          only Mythic and Secret dice spend one.
--   Relics         (1 per die)  die-specific, dropped only by Ranger levels (EvoMats.Relic says where and how often).
-- Challenges (Config/Challenges) drop ores / cores / hearts; Ranger (Config/Ranger) drops relics. Ids key saved counts: never reuse.
-- Every number is *tune*: Amounts is the whole cost table, Relic.Chance the whole grind.
local EvoMats = {}

local function mat(name: string, rarity: string, desc: string, look: string)
	return table.freeze({ Name = name, Rarity = rarity, Kind = "Material", Description = desc, Look = look })
end

EvoMats.Pools = table.freeze({
	Epic = table.freeze({ "OreCrimson", "OreAzure", "OreJade", "OreAmber" }),
	Legendary = table.freeze({ "CoreSolar", "CoreLunar", "CoreTempest", "CoreAbyss" }),
	Mythic = table.freeze({ "HeartDawn", "HeartEclipse" }),
})

-- Die relics: [die id] = { Name = "<die> Sigil", Look }. Relic item id = "Relic" .. die id.
local RELIC_LOOK = {
	L01 = { "Carapax", "jade green + bronze" },
	L02 = { "Warchant", "blood red + iron grey" },
	L03 = { "Lunaris", "silver + pale violet" },
	L04 = { "Dream Rail", "indigo + soft cyan" },
	L05 = { "Gigabot", "steel blue + orange glow" },
	L06 = { "Phantom", "smoke grey + ghost white" },
	L07 = { "Sealcube", "gold + deep blue" },
	L08 = { "Arbiter", "emerald + white" },
	M01 = { "Dreadwing", "black + ember orange" },
	M02 = { "Solstice", "sun gold + white flare" },
	M03 = { "Hellrush", "magma red + black" },
	M04 = { "Twin Void", "violet + black, two-tone" },
	S01 = { "Abductor", "toxic teal + lilac" },
	S02 = { "Ruinshrine", "ruby + cracked stone grey" },
	S03 = { "Revenant", "bone white + purple flame" },
	S04 = { "Sanguine", "crimson + gold trim" },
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
	"S01",
	"S02",
	"S03",
	"S04",
})

local items = {
	OreCrimson = mat(
		"Crimson Ore",
		"Epic",
		"Red sunsteel ore. Dropped by Challenges. Used to evolve dice.",
		"red, glowing ember veins"
	),
	OreAzure = mat(
		"Azure Ore",
		"Epic",
		"Blue sunsteel ore. Dropped by Challenges. Used to evolve dice.",
		"deep blue, cool water-light veins"
	),
	OreJade = mat(
		"Jade Ore",
		"Epic",
		"Green sunsteel ore. Dropped by Challenges. Used to evolve dice.",
		"green, wind-swirl veins"
	),
	OreAmber = mat(
		"Amber Ore",
		"Epic",
		"Yellow sunsteel ore. Dropped by Challenges. Used to evolve dice.",
		"yellow-gold, crackling spark veins"
	),
	CoreSolar = mat(
		"Solar Core",
		"Legendary",
		"A blazing core of sunsteel. Dropped by Challenges. Used to evolve dice.",
		"orange-gold sphere, white-hot centre"
	),
	CoreLunar = mat(
		"Lunar Core",
		"Legendary",
		"A cold core of sunsteel. Dropped by Challenges. Used to evolve dice.",
		"silver sphere, pale violet glow"
	),
	CoreTempest = mat(
		"Tempest Core",
		"Legendary",
		"A storm trapped in sunsteel. Dropped by Challenges. Used to evolve dice.",
		"teal-white sphere, swirling cloud"
	),
	CoreAbyss = mat(
		"Abyss Core",
		"Legendary",
		"A dark core of sunsteel. Dropped by Challenges. Used to evolve dice.",
		"purple-black sphere, magenta rim light"
	),
	HeartDawn = mat(
		"Dawn Heart",
		"Mythic",
		"The heart of a rising sun. Rare Challenge drop. Used to evolve Mythic and Secret dice.",
		"rainbow prism heart, white-gold halo"
	),
	HeartEclipse = mat(
		"Eclipse Heart",
		"Mythic",
		"The heart of a dying sun. Rare Challenge drop. Used to evolve Mythic and Secret dice.",
		"black heart, crimson corona"
	),
}
for _, die in EvoMats.RelicDice do
	local info = RELIC_LOOK[die]
	items["Relic" .. die] = mat(
		info[1] .. " Sigil",
		if string.sub(die, 1, 1) == "L" then "Legendary" elseif string.sub(die, 1, 1) == "M" then "Mythic" else "Secret",
		`Dropped by Ranger levels. Used to evolve {info[1]}.`,
		info[2]
	)
end
EvoMats.Items = table.freeze(items)

-- Which materials each evolvable die spends: two ores, two cores, and (Mythic / Secret) one heart. Every (ores, cores) pair is unique.
local function recipe(ores, cores, heart: string?)
	return table.freeze({ Epic = table.freeze(ores), Legendary = table.freeze(cores), Mythic = heart })
end
local CR, AZ, JA, AM = "OreCrimson", "OreAzure", "OreJade", "OreAmber"
local SO, LU, TE, AB = "CoreSolar", "CoreLunar", "CoreTempest", "CoreAbyss"
EvoMats.Recipe = table.freeze({
	L01 = recipe({ JA, AM }, { SO, TE }),
	L02 = recipe({ CR, AM }, { SO, AB }),
	L03 = recipe({ AZ, JA }, { LU, TE }),
	L04 = recipe({ AZ, AM }, { LU, AB }),
	L05 = recipe({ CR, AZ }, { SO, LU }),
	L06 = recipe({ CR, AZ }, { TE, AB }),
	L07 = recipe({ CR, JA }, { LU, TE }),
	L08 = recipe({ JA, AM }, { LU, AB }),
	M01 = recipe({ CR, AM }, { SO, LU }, "HeartEclipse"),
	M02 = recipe({ AZ, AM }, { SO, LU }, "HeartDawn"),
	M03 = recipe({ CR, JA }, { SO, TE }, "HeartEclipse"),
	M04 = recipe({ AZ, JA }, { LU, AB }, "HeartEclipse"),
	S01 = recipe({ AZ, JA }, { SO, AB }, "HeartDawn"),
	S02 = recipe({ CR, AM }, { LU, TE }, "HeartEclipse"),
	S03 = recipe({ CR, AZ }, { LU, AB }, "HeartEclipse"),
	S04 = recipe({ CR, JA }, { SO, LU }, "HeartEclipse"),
})

-- Cost per rarity and stage: Epic / Legendary = { amount of the die's first, of its second }, Mythic = hearts, Relic = its own relics.
local function row(epic, legendary, mythic: number?, relic: number)
	return table.freeze({
		Epic = table.freeze(epic),
		Legendary = table.freeze(legendary),
		Mythic = mythic,
		Relic = relic,
	})
end
EvoMats.Amounts = table.freeze({
	Legendary = table.freeze({ row({ 9, 9 }, { 5, 5 }, nil, 3) }),
	Mythic = table.freeze({ row({ 14, 14 }, { 8, 8 }, 1, 4), row({ 22, 22 }, { 13, 13 }, 3, 8) }),
	Secret = table.freeze({ row({ 20, 20 }, { 11, 11 }, 3, 5), row({ 34, 34 }, { 18, 18 }, 6, 8) }),
})

-- Where a die's relic drops: a Ranger level (1..3) of a world, one independent roll per clear. Legendary relics: level 1, Mythic: 2,
-- Secret: 3. Everything is World 1 while Worlds 2-4 are locked: move a die's World when its world opens.
local function relic(die: string, level: number, chance: number)
	return table.freeze({ Id = "Relic" .. die, World = 1, Level = level, Chance = chance })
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
	for i, id in r.Epic do
		table.insert(lines, { Id = id, Amount = a.Epic[i] })
	end
	for i, id in r.Legendary do
		table.insert(lines, { Id = id, Amount = a.Legendary[i] })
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
