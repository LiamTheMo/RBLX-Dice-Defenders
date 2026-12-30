-- Names and colours the client draws with. Keyed by the same ids the server sends.

local Bosses = require(script.Parent.Bosses)

local Display = {}

-- One colour per rarity, for every menu cell, label and effect.
Display.RarityColor = table.freeze({
	Common = Color3.fromRGB(170, 170, 185),
	Uncommon = Color3.fromRGB(90, 205, 125),
	Rare = Color3.fromRGB(80, 150, 255),
	Epic = Color3.fromRGB(170, 100, 240),
	Legendary = Color3.fromRGB(249, 199, 53),
	Mythic = Color3.fromRGB(247, 142, 236),
	Exclusive = Color3.fromRGB(64, 224, 208), -- between Mythic and Secret: only from a season pass
	Secret = Color3.fromRGB(255, 111, 111),
})

Display.Dice = table.freeze({
	C01 = table.freeze({ Name = "Jouha", Rarity = "Common", Color = Color3.fromHex("#B46BFF"), World = 1 }),
	C02 = table.freeze({ Name = "E-Rank Jino", Rarity = "Common", Color = Color3.fromHex("#B9A7E8"), World = 1 }),
	C03 = table.freeze({ Name = "Tonkuma", Rarity = "Common", Color = Color3.fromHex("#9FC5E8"), World = 1 }),
	C04 = table.freeze({ Name = "Kesako", Rarity = "Common", Color = Color3.fromHex("#7BD34A"), World = 1 }),
	C05 = table.freeze({ Name = "Tai-Gyo", Rarity = "Common", Color = Color3.fromHex("#7FD1AE"), World = 1 }),
	C06 = table.freeze({ Name = "Giryo", Rarity = "Common", Color = Color3.fromHex("#2E7FD6"), World = 2 }),
	C07 = table.freeze({ Name = "Zanitzu", Rarity = "Common", Color = Color3.fromHex("#F2C318"), World = 2 }),
	C08 = table.freeze({ Name = "Inasuki", Rarity = "Common", Color = Color3.fromHex("#5B7A8C"), World = 2 }),
	C09 = table.freeze({ Name = "Kesugo", Rarity = "Common", Color = Color3.fromHex("#8F7FD0"), World = 2 }),
	C10 = table.freeze({ Name = "Matsury", Rarity = "Common", Color = Color3.fromHex("#E8789A"), World = 2 }),
	C11 = table.freeze({ Name = "Turbo Gram", Rarity = "Common", Color = Color3.fromHex("#FFD23F"), World = 3 }),
	C12 = table.freeze({ Name = "Mamu", Rarity = "Common", Color = Color3.fromHex("#FF7AC8"), World = 3 }),
	C13 = table.freeze({ Name = "Saika", Rarity = "Common", Color = Color3.fromHex("#E8E0C8"), World = 3 }),
	C14 = table.freeze({ Name = "Turbo Niko", Rarity = "Common", Color = Color3.fromHex("#F5C542"), World = 3 }),
	C15 = table.freeze({ Name = "Kindo", Rarity = "Common", Color = Color3.fromHex("#39D6A5"), World = 3 }),
	C16 = table.freeze({ Name = "Yajo", Rarity = "Common", Color = Color3.fromHex("#E8E3D6"), World = 4 }),
	C17 = table.freeze({ Name = "Inamaky", Rarity = "Common", Color = Color3.fromHex("#F2F0E8"), World = 4 }),
	C18 = table.freeze({ Name = "Mekki", Rarity = "Common", Color = Color3.fromHex("#8A9097"), World = 4 }),
	C19 = table.freeze({ Name = "Shakko", Rarity = "Common", Color = Color3.fromHex("#6FD6A0"), World = 4 }),
	C20 = table.freeze({ Name = "Nabaru", Rarity = "Common", Color = Color3.fromHex("#B8864A"), World = 4 }),
	C21 = table.freeze({ Name = "Clay Scribe", Rarity = "Common", Color = Color3.fromHex("#C98B5E"), World = 1 }),
	C22 = table.freeze({ Name = "Reed Boatman", Rarity = "Common", Color = Color3.fromHex("#8FA65A"), World = 1 }),
	R01 = table.freeze({ Name = "Go Gunho", Rarity = "Rare", Color = Color3.fromHex("#FFD166"), World = 1 }),
	R02 = table.freeze({ Name = "Yoo Janhu", Rarity = "Rare", Color = Color3.fromHex("#FFC94D"), World = 1 }),
	R03 = table.freeze({ Name = "Mini Borru", Rarity = "Rare", Color = Color3.fromHex("#8C3A3A"), World = 1 }),
	R04 = table.freeze({ Name = "Carberos", Rarity = "Rare", Color = Color3.fromHex("#2E4A7A"), World = 1 }),
	R05 = table.freeze({ Name = "Maichiru", Rarity = "Rare", Color = Color3.fromHex("#9FC6D9"), World = 2 }),
	R06 = table.freeze({ Name = "Shanobo", Rarity = "Rare", Color = Color3.fromHex("#8E5CC8"), World = 2 }),
	R07 = table.freeze({ Name = "Tengar", Rarity = "Rare", Color = Color3.fromHex("#D8332E"), World = 2 }),
	R08 = table.freeze({ Name = "Nazuka", Rarity = "Rare", Color = Color3.fromHex("#E56B9A"), World = 2 }),
	R09 = table.freeze({ Name = "Eiru", Rarity = "Rare", Color = Color3.fromHex("#FF8FD0"), World = 3 }),
	R10 = table.freeze({ Name = "Jejo", Rarity = "Rare", Color = Color3.fromHex("#FFE066"), World = 3 }),
	R11 = table.freeze({ Name = "Ren Sawa", Rarity = "Rare", Color = Color3.fromHex("#9AA5FF"), World = 3 }),
	R12 = table.freeze({ Name = "Zuumo", Rarity = "Rare", Color = Color3.fromHex("#2D6A4F"), World = 3 }),
	R13 = table.freeze({ Name = "Chazo", Rarity = "Rare", Color = Color3.fromHex("#E7C9C4"), World = 4 }),
	R14 = table.freeze({ Name = "Ijachy", Rarity = "Rare", Color = Color3.fromHex("#2A2347"), World = 4 }),
	R15 = table.freeze({ Name = "Tadoh", Rarity = "Rare", Color = Color3.fromHex("#E0C14A"), World = 4 }),
	R16 = table.freeze({ Name = "Mei Mou", Rarity = "Rare", Color = Color3.fromHex("#C9A24A"), World = 4 }),
	R17 = table.freeze({ Name = "Temple Lion", Rarity = "Rare", Color = Color3.fromHex("#E0A33C"), World = 1 }),
	R18 = table.freeze({ Name = "Scorpion Man", Rarity = "Rare", Color = Color3.fromHex("#A8542F"), World = 1 }),
	E01 = table.freeze({ Name = "Balion", Rarity = "Epic", Color = Color3.fromHex("#2B1B4A"), World = 1 }),
	E02 = table.freeze({ Name = "Arkitex", Rarity = "Epic", Color = Color3.fromHex("#8A8F98"), World = 1 }),
	E03 = table.freeze({ Name = "Berukka", Rarity = "Epic", Color = Color3.fromHex("#9FE0FF"), World = 1 }),
	E04 = table.freeze({ Name = "Rangoko", Rarity = "Epic", Color = Color3.fromHex("#F26A1B"), World = 2 }),
	E05 = table.freeze({ Name = "Gyamai", Rarity = "Epic", Color = Color3.fromHex("#7C7F86"), World = 2 }),
	E06 = table.freeze({ Name = "Sonemo", Rarity = "Epic", Color = Color3.fromHex("#4FD0A8"), World = 2 }),
	E07 = table.freeze({ Name = "Ayosei", Rarity = "Epic", Color = Color3.fromHex("#FF5FB8"), World = 3 }),
	E08 = table.freeze({ Name = "Beetavin", Rarity = "Epic", Color = Color3.fromHex("#D9C7A0"), World = 3 }),
	E09 = table.freeze({ Name = "Mr. Shrumpy", Rarity = "Epic", Color = Color3.fromHex("#FF6B35"), World = 3 }),
	E10 = table.freeze({ Name = "Magumo", Rarity = "Epic", Color = Color3.fromHex("#5B4BB0"), World = 4 }),
	E11 = table.freeze({ Name = "Mohido", Rarity = "Epic", Color = Color3.fromHex("#6F8F6A"), World = 4 }),
	E12 = table.freeze({ Name = "Itodory", Rarity = "Epic", Color = Color3.fromHex("#E62B3F"), World = 4 }),
	E13 = table.freeze({ Name = "Cedar Cutter", Rarity = "Epic", Color = Color3.fromHex("#3F7A4A"), World = 1 }),
	E14 = table.freeze({ Name = "Storm Bird", Rarity = "Epic", Color = Color3.fromHex("#5D7FB8"), World = 1 }),
	L01 = table.freeze({ Name = "Borru", Rarity = "Legendary", Color = Color3.fromHex("#D6B45A"), World = 1 }),
	L02 = table.freeze({ Name = "Kargolan", Rarity = "Legendary", Color = Color3.fromHex("#8A3B1C"), World = 1 }),
	L03 = table.freeze({ Name = "Kakushido", Rarity = "Legendary", Color = Color3.fromHex("#C9B8FF"), World = 2 }),
	L04 = table.freeze({ Name = "Anmo", Rarity = "Legendary", Color = Color3.fromHex("#7A58D6"), World = 2 }),
	L05 = table.freeze({ Name = "Vemora", Rarity = "Legendary", Color = Color3.fromHex("#3E8E7E"), World = 3 }),
	L06 = table.freeze({ Name = "Raikashi", Rarity = "Legendary", Color = Color3.fromHex("#BFE9FF"), World = 3 }),
	L07 = table.freeze({ Name = "Kanjako", Rarity = "Legendary", Color = Color3.fromHex("#4D8FE6"), World = 4 }),
	L08 = table.freeze({ Name = "Mahuragu", Rarity = "Legendary", Color = Color3.fromHex("#F2F1E6"), World = 4 }),
	L09 = table.freeze({ Name = "Hagurama", Rarity = "Legendary", Color = Color3.fromHex("#D9A441"), World = 4 }),
	L10 = table.freeze({ Name = "Tsakuma", Rarity = "Legendary", Color = Color3.fromHex("#FF7AB6"), World = 4 }),
	L11 = table.freeze({ Name = "Neoyo", Rarity = "Legendary", Color = Color3.fromHex("#4FC3F7"), World = 4 }),
	L12 = table.freeze({ Name = "Mechumaro", Rarity = "Legendary", Color = Color3.fromHex("#5FE3B0"), World = 4 }),
	L13 = table.freeze({ Name = "Dogan", Rarity = "Legendary", Color = Color3.fromHex("#2BC4C4"), World = 4 }),
	L14 = table.freeze({ Name = "Humbaba", Rarity = "Legendary", Color = Color3.fromHex("#4E8F3A"), World = 1 }),
	L15 = table.freeze({ Name = "Lamassu", Rarity = "Legendary", Color = Color3.fromHex("#D9C49A"), World = 1 }),
	M01 = table.freeze({ Name = "Komysh", Rarity = "Mythic", Color = Color3.fromHex("#F26B1D"), World = 1 }),
	M02 = table.freeze({ Name = "Tenjiru", Rarity = "Mythic", Color = Color3.fromHex("#FFB300"), World = 2 }),
	M03 = table.freeze({ Name = "Okoron", Rarity = "Mythic", Color = Color3.fromHex("#FF3B30"), World = 3 }),
	M04 = table.freeze({ Name = "Gajou", Rarity = "Mythic", Color = Color3.fromHex("#2F6BFF"), World = 4 }),
	M05 = table.freeze({
		Name = "Hasoko",
		Rarity = "Mythic",
		Color = Color3.fromHex("#E0359A"),
		World = 3,
		Joker = true,
	}), -- Joker: the board view lets it pair with any die of its pip
	M06 = table.freeze({ Name = "Honamy", Rarity = "Mythic", Color = Color3.fromHex("#4FD16A"), World = 3 }),
	M07 = table.freeze({ Name = "Tajii", Rarity = "Mythic", Color = Color3.fromHex("#2FBF8F"), World = 4 }),
	M08 = table.freeze({ Name = "Gatoh", Rarity = "Mythic", Color = Color3.fromHex("#5A3FC0"), World = 4 }),
	M09 = table.freeze({ Name = "Nonamin", Rarity = "Mythic", Color = Color3.fromHex("#F2C14E"), World = 4 }),
	M10 = table.freeze({ Name = "Gugalanna", Rarity = "Mythic", Color = Color3.fromHex("#B5532A"), World = 1 }),
	M11 = table.freeze({ Name = "Shamash", Rarity = "Mythic", Color = Color3.fromHex("#F2A02E"), World = 1 }),
	S01 = table.freeze({ Name = "Sarpon", Rarity = "Secret", Color = Color3.fromHex("#7CFFB2"), World = 3 }),
	S02 = table.freeze({ Name = "Sokuno", Rarity = "Secret", Color = Color3.fromHex("#B01E1E"), World = 4 }),
	S03 = table.freeze({ Name = "Monarch Jino", Rarity = "Secret", Color = Color3.fromHex("#7A3FE4"), World = 1 }),
	S04 = table.freeze({ Name = "Agrys", Rarity = "Secret", Color = Color3.fromHex("#8A1C2B"), World = 1 }),
	S05 = table.freeze({ Name = "Yotta", Rarity = "Secret", Color = Color3.fromHex("#F2E9FF"), World = 4 }),
	S06 = table.freeze({ Name = "Jagu", Rarity = "Secret", Color = Color3.fromHex("#FF6A1F"), World = 4 }),
	S07 = table.freeze({
		Name = "True Mohido",
		Rarity = "Secret",
		Color = Color3.fromHex("#FF4FA3"),
		World = 4,
		Sews = true, -- the board view lets it pair with any die of its pip
	}),
	S08 = table.freeze({ Name = "King Gilga", Rarity = "Secret", Color = Color3.fromHex("#D9252F"), World = 1 }),
	S09 = table.freeze({ Name = "Ashtara", Rarity = "Secret", Color = Color3.fromHex("#F27C8D"), World = 1 }),
	S10 = table.freeze({ Name = "Enkiru", Rarity = "Secret", Color = Color3.fromHex("#A9714B"), World = 1 }),
	S11 = table.freeze({ Name = "Ereshka", Rarity = "Secret", Color = Color3.fromHex("#9FB3B8"), World = 1 }),
	S12 = table.freeze({ Name = "Tiamat", Rarity = "Exclusive", Color = Color3.fromHex("#20CEB1"), World = 1 }),
})

-- Catalogue dice with no server config yet: shown as "Not available yet".
Display.Locked = table.freeze({})

Display.Enemies = table.freeze({
	Grunt = table.freeze({ Name = "Castle Slime", Color = Color3.fromHex("#F5F5F5") }),
	Runner = table.freeze({ Name = "Mushroom Bandit", Color = Color3.fromHex("#00E5FF") }),
	Brute = table.freeze({ Name = "Castle Guard", Color = Color3.fromHex("#3949AB") }),
	Boss = table.freeze({ Name = "Thorn Warden", Color = Color3.fromHex("#101010") }), -- generic fallback
	GoblinKing = table.freeze({ Name = Bosses.Info.GoblinKing.Name, Color = Bosses.Info.GoblinKing.Color }),
	CursedKing = table.freeze({ Name = Bosses.Info.CursedKing.Name, Color = Bosses.Info.CursedKing.Color }),
	CourtJester = table.freeze({ Name = Bosses.Info.CourtJester.Name, Color = Bosses.Info.CourtJester.Color }),
	-- World 2 (Frost Peaks): the three ordinary kinds under their template names, then the bosses.
	SnowSlime = table.freeze({ Name = "Snow Slime", Color = Color3.fromHex("#45A5EA") }),
	FrostBandit = table.freeze({ Name = "Frost Bandit", Color = Color3.fromHex("#1C6CEA") }),
	GlacierGuard = table.freeze({ Name = "Glacier Guard", Color = Color3.fromHex("#679CD5") }),
	AvalancheKing = table.freeze({ Name = Bosses.Info.AvalancheKing.Name, Color = Bosses.Info.AvalancheKing.Color }),
	BlizzardShaman = table.freeze({ Name = Bosses.Info.BlizzardShaman.Name, Color = Bosses.Info.BlizzardShaman.Color }),
	HexEmperor = table.freeze({ Name = Bosses.Info.HexEmperor.Name, Color = Bosses.Info.HexEmperor.Color }),
	HighRoller = table.freeze({ Name = Bosses.Info.HighRoller.Name, Color = Bosses.Info.HighRoller.Color }),
	GrandMagistrate = table.freeze({
		Name = Bosses.Info.GrandMagistrate.Name,
		Color = Bosses.Info.GrandMagistrate.Color,
	}),
	StormSovereign = table.freeze({ Name = Bosses.Info.StormSovereign.Name, Color = Bosses.Info.StormSovereign.Color }),
	CedarKeeper = table.freeze({ Name = Bosses.Info.CedarKeeper.Name, Color = Bosses.Info.CedarKeeper.Color }),
	ScorpionGuard = table.freeze({ Name = Bosses.Info.ScorpionGuard.Name, Color = Bosses.Info.ScorpionGuard.Color }),
	HeavenBull = table.freeze({ Name = Bosses.Info.HeavenBull.Name, Color = Bosses.Info.HeavenBull.Color }),
	BlackFerryman = table.freeze({ Name = Bosses.Info.BlackFerryman.Name, Color = Bosses.Info.BlackFerryman.Color }),
	Ereshkigal = table.freeze({ Name = Bosses.Info.Ereshkigal.Name, Color = Bosses.Info.Ereshkigal.Color }),
	Gilgamesh = table.freeze({ Name = Bosses.Info.Gilgamesh.Name, Color = Bosses.Info.Gilgamesh.Color }),
	Ishtar = table.freeze({ Name = Bosses.Info.Ishtar.Name, Color = Bosses.Info.Ishtar.Color }),
	Enkidu = table.freeze({ Name = Bosses.Info.Enkidu.Name, Color = Bosses.Info.Enkidu.Color }),
	GilgameshDrowned = table.freeze({
		Name = Bosses.Info.GilgameshDrowned.Name,
		Color = Bosses.Info.GilgameshDrowned.Color,
	}),
	IshtarDrowned = table.freeze({ Name = Bosses.Info.IshtarDrowned.Name, Color = Bosses.Info.IshtarDrowned.Color }),
	IceDragon = table.freeze({ Name = Bosses.Info.IceDragon.Name, Color = Bosses.Info.IceDragon.Color }),
})

-- World 2 look of each ordinary kind (also the EnemyModels template name); bosses use their Variant in every world.
Display.W2Kinds = table.freeze({ Grunt = "SnowSlime", Runner = "FrostBandit", Brute = "GlacierGuard" })

-- Display.Enemies / EnemyModels key for a record: its boss Variant, else the kind's World 2 name in World 2, else the Kind.
function Display.EnemyKey(kind: string, variant: string?, world: number?): string
	return variant or (if world == 2 then Display.W2Kinds[kind] else nil) or kind
end

-- Pip count shown on a die; pip 7 is the star tier.
function Display.PipLabel(pip: number): string
	if pip >= 7 then
		return "7\u{2605}"
	end
	return tostring(pip)
end

return table.freeze(Display)
