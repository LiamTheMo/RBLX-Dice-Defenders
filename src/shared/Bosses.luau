-- The three boss variants (Enemy Kind stays "Boss"; the S record's Variant picks the look). Pure data and one pure roll,
-- shared by the server (which variant comes next), the HUD (name, colour, portrait) and the specs.

local Kits = require(script.Parent.BossKits)

local Bosses = {}

-- Bosses.List is World 1's (every existing consumer); Bosses.ByWorld[w] is the roll pool of world w, Bosses.All both.
Bosses.List = table.freeze({ "GoblinKing", "CursedKing", "CourtJester" })
Bosses.ByWorld = table.freeze({
	table.freeze({ "GoblinKing", "CursedKing", "CourtJester" }),
	table.freeze({ "AvalancheKing", "BlizzardShaman", "IceDragon" }),
	table.freeze({ "GoblinKing", "CursedKing", "CourtJester" }), -- World 3 reuses World 1's variant IDs with its own kits
	table.freeze({ "AvalancheKing", "BlizzardShaman", "IceDragon" }), -- World 4 (event) likewise reuses World 2's IDs
})
Bosses.All = table.freeze({
	"GoblinKing",
	"CursedKing",
	"CourtJester",
	"AvalancheKing",
	"BlizzardShaman",
	"IceDragon",
})

-- Portrait is the key into Sprites.Boss; Abilities = the variant's signature (phase 1) ability id. The full ability sets are data in
-- Shared/BossKits (per world), the numbers in Shared/BossAbilityLib; Bosses.Ability below is a flat legacy view of the signature.
Bosses.Info = table.freeze({
	GoblinKing = table.freeze({
		Name = "King Ant", -- World 1's first boss look (W1B1, the King Ant model); World 3's W3B1 shares this variant id
		Color = Color3.fromHex("#8A2A3A"),
		Portrait = "KingAnt",
		Abilities = table.freeze({ "WingGale" }),
	}),
	CursedKing = table.freeze({
		Name = "Mage Orc", -- World 1's second boss look (W1B2, the Mage Orc model); World 3's W3B2 shares this variant id
		Color = Color3.fromHex("#6B1E5A"),
		Portrait = "MageOrc",
		Abilities = table.freeze({ "GravityHymn" }),
	}),
	CourtJester = table.freeze({
		Name = "Crimson Knight", -- World 1's third boss look (W1B3); World 3's W3B3 shares this variant id
		Color = Color3.fromHex("#B3122B"),
		Portrait = "CrimsonKnight",
		Abilities = table.freeze({ "BladeRush" }),
	}),
	-- World 2 portraits are in BossPortraitSprites. Ability events drive presentation only.
	AvalancheKing = table.freeze({
		Name = "Scythe Demon",
		Color = Color3.fromHex("#4E83C3"),
		Portrait = "AvalancheKing",
		Abilities = table.freeze({ "TwinReap" }),
	}),
	BlizzardShaman = table.freeze({
		Name = "Fist Demon",
		Color = Color3.fromHex("#67319F"),
		Portrait = "BlizzardShaman",
		Abilities = table.freeze({ "MeridianCompass" }),
	}),
	HexEmperor = table.freeze({ -- the raid boss: in no world's roll pool, only named by Config/Raids
		Name = "Hex Emperor",
		Color = Color3.fromHex("#C1122B"),
		Portrait = "HexEmperor",
		Abilities = table.freeze({ "SeveringLine" }),
	}),
	-- the three bosses of the raid "The Culling", in the order they come
	HighRoller = table.freeze({
		Name = "High Roller",
		Color = Color3.fromHex("#6B2FA0"),
		Portrait = "HighRoller",
		Abilities = table.freeze({ "ReelDrop" }),
	}),
	GrandMagistrate = table.freeze({
		Name = "Grand Magistrate",
		Color = Color3.fromHex("#C98A1E"),
		Portrait = "GrandMagistrate",
		Abilities = table.freeze({ "GavelFall" }),
	}),
	StormSovereign = table.freeze({
		Name = "Storm Sovereign",
		Color = Color3.fromHex("#1FA9C9"),
		Portrait = "StormSovereign",
		Abilities = table.freeze({ "SkySpear" }),
	}),
	-- Legends of Uruk (docs/EVENT_URUK.md): the three bosses of "Walls of Uruk", then the two of "The Black Flood"
	CedarKeeper = table.freeze({
		Name = "Humbaba",
		Color = Color3.fromHex("#4E8F3B"),
		Portrait = "CedarKeeper",
		Abilities = table.freeze({ "CedarFist" }),
	}),
	ScorpionGuard = table.freeze({
		Name = "Scorpion Man",
		Color = Color3.fromHex("#A85430"),
		Portrait = "ScorpionGuard",
		Abilities = table.freeze({ "TwinSting" }),
	}),
	HeavenBull = table.freeze({
		Name = "Gugalanna",
		Color = Color3.fromHex("#3E7BD0"),
		Portrait = "HeavenBull",
		Abilities = table.freeze({ "HoofQuake" }),
	}),
	BlackFerryman = table.freeze({
		Name = "Drowned Boatman",
		Color = Color3.fromHex("#3FA88C"),
		Portrait = "BlackFerryman",
		Abilities = table.freeze({ "BlackWave" }),
	}),
	Ereshkigal = table.freeze({
		Name = "Ereshka",
		Color = Color3.fromHex("#6FC3D0"),
		Portrait = "Ereshkigal",
		Abilities = table.freeze({ "KeyTurn" }),
	}),
	Gilgamesh = table.freeze({
		Name = "King Gilga",
		Color = Color3.fromHex("#D99A2B"),
		Portrait = "Gilgamesh",
		Abilities = table.freeze({ "Rampart" }),
	}),
	Ishtar = table.freeze({
		Name = "Ashtara",
		Color = Color3.fromHex("#D64678"),
		Portrait = "Ishtar",
		Abilities = table.freeze({ "VeilDance" }),
	}),
	Enkidu = table.freeze({
		Name = "Enkiru",
		Color = Color3.fromHex("#7CC04A"),
		Portrait = "Enkidu",
		Abilities = table.freeze({ "TwinFists" }),
	}),
	GilgameshDrowned = table.freeze({
		Name = "Drowned Gilga",
		Color = Color3.fromHex("#8E7CD0"),
		Portrait = "GilgameshDrowned",
		Abilities = table.freeze({ "SunkenWall" }),
	}),
	IshtarDrowned = table.freeze({
		Name = "Drowned Ashtara",
		Color = Color3.fromHex("#C4567A"),
		Portrait = "IshtarDrowned",
		Abilities = table.freeze({ "Undertow" }),
	}),
	IceDragon = table.freeze({
		Name = "Rainbow Demon",
		Color = Color3.fromHex("#2F72BE"),
		Portrait = "IceDragon",
		Abilities = table.freeze({ "FrostFans" }),
	}),
})

-- Legacy flat view of each variant's FIRST ability (World 1 / 2 kit): { Id, First, Interval, CastAt, ClipSeconds } plus that ability's
-- first op's numbers (PortalHits, LockCount, Advance, ...). The real data is Shared/BossAbilityLib + Shared/BossKits; this stays so
-- the existing readers (client Frost / DiceWiring, specs) keep working. Use Kits.Ability(kit, id) for anything new.
Bosses.Ability = (function()
	local view = {}
	for _, id in Bosses.All do
		local kitName = Kits.KitOf(if table.find(Bosses.ByWorld[1], id) then 1 else 2, id)
		local kit = Kits.Kits[kitName]
		local _, abilityId = Kits.Pick(kitName, 0, 0)
		local ability = Kits.Ability(kitName, abilityId)
		local flat = {
			Id = abilityId,
			First = kit.First,
			Interval = kit.Interval,
			CastAt = ability.CastAt,
			ClipSeconds = ability.ClipSeconds,
		}
		for key, value in ability.Ops[1] do
			flat[key] = value
		end
		view[id] = table.freeze(flat)
	end
	return table.freeze(view)
end)()

-- Variant of the n-th boss of a run: a pure function of (runId, n, previous), never equal to `previous`.
-- `world` (1-4, default 1) picks the pool; World 1 and 2 results are unchanged.
function Bosses.Roll(runId: number, n: number, previous: string?, world: number?): string
	local pool = {}
	for _, id in Bosses.ByWorld[world or 1] or Bosses.ByWorld[1] do
		if id ~= previous then
			table.insert(pool, id)
		end
	end
	return pool[Random.new(runId * 131 + n):NextInteger(1, #pool)]
end

function Bosses.IsVariant(value: any): boolean
	return type(value) == "string" and Bosses.Info[value] ~= nil
end

return table.freeze(Bosses)
