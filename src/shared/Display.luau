-- Names and colours the client draws with. Keyed by the same ids the server sends.

local Bosses = require(script.Parent.Bosses)

local Display = {}

Display.Dice = table.freeze({
	C01 = table.freeze({ Name = "Manacite", Rarity = "Common", Color = Color3.fromHex("#B46BFF"), World = 1 }),
	C02 = table.freeze({ Name = "Flurry", Rarity = "Common", Color = Color3.fromHex("#B9A7E8"), World = 1 }),
	C03 = table.freeze({ Name = "Mauler", Rarity = "Common", Color = Color3.fromHex("#9FC5E8"), World = 1 }),
	C04 = table.freeze({ Name = "Venomfang", Rarity = "Common", Color = Color3.fromHex("#7BD34A"), World = 1 }),
	C05 = table.freeze({ Name = "Deadeye", Rarity = "Common", Color = Color3.fromHex("#7FD1AE"), World = 1 }),
	C06 = table.freeze({ Name = "Ripple", Rarity = "Common", Color = Color3.fromHex("#2E7FD6"), World = 2 }),
	C07 = table.freeze({ Name = "Voltnap", Rarity = "Common", Color = Color3.fromHex("#F2C318"), World = 2 }),
	C08 = table.freeze({ Name = "Feral", Rarity = "Common", Color = Color3.fromHex("#5B7A8C"), World = 2 }),
	C09 = table.freeze({ Name = "Corvid", Rarity = "Common", Color = Color3.fromHex("#8F7FD0"), World = 2 }),
	C10 = table.freeze({ Name = "Ribbonlash", Rarity = "Common", Color = Color3.fromHex("#E8789A"), World = 2 }),
	C11 = table.freeze({ Name = "Hustle", Rarity = "Common", Color = Color3.fromHex("#FFD23F"), World = 3 }),
	C12 = table.freeze({ Name = "Telekin", Rarity = "Common", Color = Color3.fromHex("#FF7AC8"), World = 3 }),
	C13 = table.freeze({ Name = "Paper Tag", Rarity = "Common", Color = Color3.fromHex("#E8E0C8"), World = 3 }),
	C14 = table.freeze({ Name = "Lucky Cat", Rarity = "Common", Color = Color3.fromHex("#F5C542"), World = 3 }),
	C15 = table.freeze({ Name = "Shapeling", Rarity = "Common", Color = Color3.fromHex("#39D6A5"), World = 3 }),
	C16 = table.freeze({ Name = "Echo Fist", Rarity = "Common", Color = Color3.fromHex("#E8E3D6"), World = 4 }),
	C17 = table.freeze({ Name = "Hushword", Rarity = "Common", Color = Color3.fromHex("#F2F0E8"), World = 4 }),
	C18 = table.freeze({ Name = "Glaive", Rarity = "Common", Color = Color3.fromHex("#8A9097"), World = 4 }),
	C19 = table.freeze({ Name = "Mender", Rarity = "Common", Color = Color3.fromHex("#6FD6A0"), World = 4 }),
	C20 = table.freeze({ Name = "Poppet", Rarity = "Common", Color = Color3.fromHex("#B8864A"), World = 4 }),
	R01 = table.freeze({ Name = "Verdict", Rarity = "Rare", Color = Color3.fromHex("#FFD166"), World = 1 }),
	R02 = table.freeze({ Name = "Bounty", Rarity = "Rare", Color = Color3.fromHex("#FFC94D"), World = 1 }),
	R03 = table.freeze({ Name = "Swarmer", Rarity = "Rare", Color = Color3.fromHex("#8C3A3A"), World = 1 }),
	R04 = table.freeze({ Name = "Gate Hound", Rarity = "Rare", Color = Color3.fromHex("#2E4A7A"), World = 1 }),
	R05 = table.freeze({ Name = "Haze", Rarity = "Rare", Color = Color3.fromHex("#9FC6D9"), World = 2 }),
	R06 = table.freeze({ Name = "Papilio", Rarity = "Rare", Color = Color3.fromHex("#8E5CC8"), World = 2 }),
	R07 = table.freeze({ Name = "Taiko", Rarity = "Rare", Color = Color3.fromHex("#D8332E"), World = 2 }),
	R08 = table.freeze({ Name = "Bamboo", Rarity = "Rare", Color = Color3.fromHex("#E56B9A"), World = 2 }),
	R09 = table.freeze({ Name = "Silkflip", Rarity = "Rare", Color = Color3.fromHex("#FF8FD0"), World = 3 }),
	R10 = table.freeze({ Name = "Maleye", Rarity = "Rare", Color = Color3.fromHex("#FFE066"), World = 3 }),
	R11 = table.freeze({ Name = "Bassline", Rarity = "Rare", Color = Color3.fromHex("#9AA5FF"), World = 3 }),
	R12 = table.freeze({ Name = "Brolly", Rarity = "Rare", Color = Color3.fromHex("#2D6A4F"), World = 3 }),
	R13 = table.freeze({ Name = "Hemobow", Rarity = "Rare", Color = Color3.fromHex("#E7C9C4"), World = 4 }),
	R14 = table.freeze({ Name = "Duskveil", Rarity = "Rare", Color = Color3.fromHex("#2A2347"), World = 4 }),
	R15 = table.freeze({ Name = "Clapswap", Rarity = "Rare", Color = Color3.fromHex("#E0C14A"), World = 4 }),
	R16 = table.freeze({ Name = "Vowcoin", Rarity = "Rare", Color = Color3.fromHex("#C9A24A"), World = 4 }),
	E01 = table.freeze({ Name = "Umbra", Rarity = "Epic", Color = Color3.fromHex("#2B1B4A"), World = 1 }),
	E02 = table.freeze({ Name = "Effigy", Rarity = "Epic", Color = Color3.fromHex("#8A8F98"), World = 1 }),
	E03 = table.freeze({ Name = "Rimelord", Rarity = "Epic", Color = Color3.fromHex("#9FE0FF"), World = 1 }),
	E04 = table.freeze({ Name = "Ardent", Rarity = "Epic", Color = Color3.fromHex("#F26A1B"), World = 2 }),
	E05 = table.freeze({ Name = "Penance", Rarity = "Epic", Color = Color3.fromHex("#7C7F86"), World = 2 }),
	E06 = table.freeze({ Name = "Scargale", Rarity = "Epic", Color = Color3.fromHex("#4FD0A8"), World = 2 }),
	E07 = table.freeze({ Name = "Grasp", Rarity = "Epic", Color = Color3.fromHex("#FF5FB8"), World = 3 }),
	E08 = table.freeze({ Name = "Dissonance", Rarity = "Epic", Color = Color3.fromHex("#D9C7A0"), World = 3 }),
	E09 = table.freeze({ Name = "Snapfist", Rarity = "Epic", Color = Color3.fromHex("#FF6B35"), World = 3 }),
	E10 = table.freeze({ Name = "Shadowpack", Rarity = "Epic", Color = Color3.fromHex("#5B4BB0"), World = 4 }),
	E11 = table.freeze({ Name = "Soulmold", Rarity = "Epic", Color = Color3.fromHex("#6F8F6A"), World = 4 }),
	E12 = table.freeze({ Name = "Black Spark", Rarity = "Epic", Color = Color3.fromHex("#E62B3F"), World = 4 }),
	L01 = table.freeze({ Name = "Carapax", Rarity = "Legendary", Color = Color3.fromHex("#D6B45A"), World = 1 }),
	L02 = table.freeze({ Name = "Warchant", Rarity = "Legendary", Color = Color3.fromHex("#8A3B1C"), World = 1 }),
	L03 = table.freeze({ Name = "Lunaris", Rarity = "Legendary", Color = Color3.fromHex("#C9B8FF"), World = 2 }),
	L04 = table.freeze({ Name = "Dream Rail", Rarity = "Legendary", Color = Color3.fromHex("#7A58D6"), World = 2 }),
	L05 = table.freeze({ Name = "Gigabot", Rarity = "Legendary", Color = Color3.fromHex("#3E8E7E"), World = 3 }),
	L06 = table.freeze({ Name = "Phantom", Rarity = "Legendary", Color = Color3.fromHex("#BFE9FF"), World = 3 }),
	L07 = table.freeze({ Name = "Sealcube", Rarity = "Legendary", Color = Color3.fromHex("#4D8FE6"), World = 4 }),
	L08 = table.freeze({ Name = "Arbiter", Rarity = "Legendary", Color = Color3.fromHex("#F2F1E6"), World = 4 }),
	L09 = table.freeze({ Name = "Gavel", Rarity = "Legendary", Color = Color3.fromHex("#D9A441"), World = 4 }),
	L10 = table.freeze({ Name = "Massfall", Rarity = "Legendary", Color = Color3.fromHex("#FF7AB6"), World = 4 }),
	L11 = table.freeze({ Name = "Framelock", Rarity = "Legendary", Color = Color3.fromHex("#4FC3F7"), World = 4 }),
	L12 = table.freeze({ Name = "Marionette", Rarity = "Legendary", Color = Color3.fromHex("#5FE3B0"), World = 4 }),
	L13 = table.freeze({ Name = "Reefmaw", Rarity = "Legendary", Color = Color3.fromHex("#2BC4C4"), World = 4 }),
	M01 = table.freeze({ Name = "Dreadwing", Rarity = "Mythic", Color = Color3.fromHex("#F26B1D"), World = 1 }),
	M02 = table.freeze({ Name = "Solstice", Rarity = "Mythic", Color = Color3.fromHex("#FFB300"), World = 2 }),
	M03 = table.freeze({ Name = "Hellrush", Rarity = "Mythic", Color = Color3.fromHex("#FF3B30"), World = 3 }),
	M04 = table.freeze({ Name = "Twin Void", Rarity = "Mythic", Color = Color3.fromHex("#2F6BFF"), World = 4 }),
	M05 = table.freeze({
		Name = "Joker",
		Rarity = "Mythic",
		Color = Color3.fromHex("#E0359A"),
		World = 3,
		Joker = true,
	}), -- Joker: the board view lets it pair with any die of its pip
	M06 = table.freeze({ Name = "Growth", Rarity = "Mythic", Color = Color3.fromHex("#4FD16A"), World = 3 }),
	M07 = table.freeze({ Name = "Nullblade", Rarity = "Mythic", Color = Color3.fromHex("#2FBF8F"), World = 4 }),
	M08 = table.freeze({ Name = "Maelstrom", Rarity = "Mythic", Color = Color3.fromHex("#5A3FC0"), World = 4 }),
	M09 = table.freeze({ Name = "Sevensplit", Rarity = "Mythic", Color = Color3.fromHex("#F2C14E"), World = 4 }),
	S01 = table.freeze({ Name = "Abductor", Rarity = "Secret", Color = Color3.fromHex("#7CFFB2"), World = 3 }),
	S02 = table.freeze({ Name = "Ruinshrine", Rarity = "Secret", Color = Color3.fromHex("#B01E1E"), World = 4 }),
	S03 = table.freeze({ Name = "Revenant", Rarity = "Secret", Color = Color3.fromHex("#7A3FE4"), World = 1 }),
	S04 = table.freeze({ Name = "Sanguine", Rarity = "Secret", Color = Color3.fromHex("#8A1C2B"), World = 1 }),
	S05 = table.freeze({ Name = "Soulbound", Rarity = "Secret", Color = Color3.fromHex("#F2E9FF"), World = 4 }),
	S06 = table.freeze({ Name = "Caldera", Rarity = "Secret", Color = Color3.fromHex("#FF6A1F"), World = 4 }),
	S07 = table.freeze({
		Name = "Patchwork",
		Rarity = "Secret",
		Color = Color3.fromHex("#FF4FA3"),
		World = 4,
		Sews = true, -- the board view lets it pair with any die of its pip
	}),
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
