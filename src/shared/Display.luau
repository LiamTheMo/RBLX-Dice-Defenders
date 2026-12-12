-- Names and colours the client draws with. Keyed by the same ids the server sends.

local Bosses = require(script.Parent.Bosses)

local Display = {}

Display.Dice = table.freeze({
	C01 = table.freeze({ Name = "Pebble", Rarity = "Common", Color = Color3.fromHex("#EC407A") }),
	C02 = table.freeze({ Name = "Needle", Rarity = "Common", Color = Color3.fromHex("#1E88E5") }),
	C03 = table.freeze({ Name = "Hammer", Rarity = "Common", Color = Color3.fromHex("#FB8C00") }),
	C04 = table.freeze({ Name = "Twinshot", Rarity = "Common", Color = Color3.fromHex("#8E24AA") }),
	C05 = table.freeze({ Name = "Longshot", Rarity = "Common", Color = Color3.fromHex("#00A86B") }),
	C06 = table.freeze({ Name = "Chill", Rarity = "Common", Color = Color3.fromHex("#A4D5E9") }),
	C07 = table.freeze({ Name = "Spark", Rarity = "Common", Color = Color3.fromHex("#E8BB27") }),
	C08 = table.freeze({ Name = "Anvil", Rarity = "Common", Color = Color3.fromHex("#6B7380") }),
	C09 = table.freeze({ Name = "Wager", Rarity = "Common", Color = Color3.fromHex("#7A3FB5") }),
	C10 = table.freeze({ Name = "Shackle", Rarity = "Common", Color = Color3.fromHex("#3F6B4F") }),
	C11 = table.freeze({ Name = "Blast", Rarity = "Common", Color = Color3.fromHex("#D9622B") }),
	R01 = table.freeze({ Name = "Frost", Rarity = "Rare", Color = Color3.fromHex("#42AFD7") }),
	R02 = table.freeze({ Name = "Arc", Rarity = "Rare", Color = Color3.fromHex("#8866CC") }),
	R03 = table.freeze({ Name = "Volley", Rarity = "Rare", Color = Color3.fromHex("#DB7157") }),
	R04 = table.freeze({ Name = "Venom", Rarity = "Rare", Color = Color3.fromHex("#8EA112") }),
	R05 = table.freeze({ Name = "Beacon", Rarity = "Rare", Color = Color3.fromHex("#AE8104") }),
	R06 = table.freeze({ Name = "Hex", Rarity = "Rare", Color = Color3.fromHex("#5B2A86") }),
	R07 = table.freeze({ Name = "Tithe", Rarity = "Rare", Color = Color3.fromHex("#B8860B") }),
	E01 = table.freeze({ Name = "Emberstorm", Rarity = "Epic", Color = Color3.fromHex("#AE3204") }),
	E02 = table.freeze({ Name = "Mirror", Rarity = "Epic", Color = Color3.fromHex("#12A1A1") }),
	E03 = table.freeze({ Name = "Gravity", Rarity = "Epic", Color = Color3.fromHex("#736326") }),
	E11 = table.freeze({ Name = "Reaper", Rarity = "Epic", Color = Color3.fromHex("#7CF5D0") }),
	E12 = table.freeze({ Name = "Tether", Rarity = "Epic", Color = Color3.fromHex("#1E6F8F") }),
	E13 = table.freeze({ Name = "Mint", Rarity = "Epic", Color = Color3.fromHex("#2E8B57") }),
	E14 = table.freeze({ Name = "Surge", Rarity = "Epic", Color = Color3.fromHex("#F2A900") }),
	L01 = table.freeze({ Name = "Chrono", Rarity = "Legendary", Color = Color3.fromHex("#266E73") }),
	L02 = table.freeze({ Name = "Forge", Rarity = "Legendary", Color = Color3.fromHex("#AE5F04") }),
	L03 = table.freeze({ Name = "Meridian", Rarity = "Legendary", Color = Color3.fromHex("#F0D6B4") }),
	L04 = table.freeze({ Name = "Pillar", Rarity = "Legendary", Color = Color3.fromHex("#B8C8E6") }),
	L05 = table.freeze({ Name = "Mosaic", Rarity = "Legendary", Color = Color3.fromHex("#281A6B") }),
	L06 = table.freeze({ Name = "Pantheon", Rarity = "Legendary", Color = Color3.fromHex("#16264A") }),
	L07 = table.freeze({ Name = "Sunder", Rarity = "Legendary", Color = Color3.fromHex("#8C1D18") }),
	L08 = table.freeze({ Name = "Overgrowth", Rarity = "Legendary", Color = Color3.fromHex("#2D6A3E") }),
	L09 = table.freeze({ Name = "Nexus", Rarity = "Legendary", Color = Color3.fromHex("#1B4FA0") }),
	L10 = table.freeze({ Name = "Prism", Rarity = "Legendary", Color = Color3.fromHex("#7C4DFF") }),
	L11 = table.freeze({ Name = "Vault", Rarity = "Legendary", Color = Color3.fromHex("#3A4A5C") }),
	M01 = table.freeze({ Name = "Astral", Rarity = "Mythic", Color = Color3.fromHex("#46459B") }),
	M02 = table.freeze({ Name = "Eclipse", Rarity = "Mythic", Color = Color3.fromHex("#F5C542") }),
	M03 = table.freeze({ Name = "Gavel", Rarity = "Mythic", Color = Color3.fromHex("#363652") }),
	M04 = table.freeze({ Name = "Harlequin", Rarity = "Mythic", Color = Color3.fromHex("#D4025E") }),
	M05 = table.freeze({ Name = "Marauder", Rarity = "Mythic", Color = Color3.fromHex("#1A6803") }),
	S01 = table.freeze({ Name = "Wyvern", Rarity = "Secret", Color = Color3.fromHex("#D8190F") }),
	S02 = table.freeze({ Name = "Doomsday", Rarity = "Secret", Color = Color3.fromHex("#FF2D2D") }),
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
