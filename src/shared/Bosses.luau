-- The three boss variants (Enemy Kind stays "Boss"; the S record's Variant picks the look). Pure data and one pure roll,
-- shared by the server (which variant comes next), the HUD (name, colour, portrait) and the specs.

local Kits = require(script.Parent.BossKits)

local Bosses = {}

-- Bosses.List is World 1's (every existing consumer); Bosses.ByWorld[w] is the roll pool of world w, Bosses.All both.
Bosses.List = table.freeze({ "GoblinKing", "CursedKing", "CourtJester" })
Bosses.ByWorld = table.freeze({
	table.freeze({ "GoblinKing", "CursedKing", "CourtJester" }),
	table.freeze({ "AvalancheKing", "BlizzardShaman", "IceDragon" }),
	table.freeze({ "GoblinKing", "CursedKing", "CourtJester" }), -- World 3 reuses World 1's abilities (docs/WORLD_REPLACEMENT.md)
	table.freeze({ "AvalancheKing", "BlizzardShaman", "IceDragon" }), -- World 4 (event) reuses World 2's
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
		Name = "Goblin King",
		Color = Color3.fromHex("#4E6B2A"),
		Portrait = "GoblinKing",
		Abilities = table.freeze({ "PortalSummon" }),
	}),
	CursedKing = table.freeze({
		Name = "Cursed King",
		Color = Color3.fromHex("#6B1E5A"),
		Portrait = "CursedKing",
		Abilities = table.freeze({ "HammerLock" }),
	}),
	CourtJester = table.freeze({
		Name = "Court Jester",
		Color = Color3.fromHex("#E8451E"),
		Portrait = "CourtJester",
		Abilities = table.freeze({ "DiceShuffle" }),
	}),
	-- World 2 portraits are in BossPortraitSprites. Ability events drive presentation only.
	AvalancheKing = table.freeze({
		Name = "Avalanche King",
		Color = Color3.fromHex("#4E83C3"),
		Portrait = "AvalancheKing",
		Abilities = table.freeze({ "GlacialArmor" }),
	}),
	BlizzardShaman = table.freeze({
		Name = "Blizzard Shaman",
		Color = Color3.fromHex("#67319F"),
		Portrait = "BlizzardShaman",
		Abilities = table.freeze({ "WhiteoutPillars" }),
	}),
	IceDragon = table.freeze({
		Name = "Ice Dragon",
		Color = Color3.fromHex("#2F72BE"),
		Portrait = "IceDragon",
		Abilities = table.freeze({ "WhiteoutDive" }),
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
