-- The three boss variants (Enemy Kind stays "Boss"; the S record's Variant picks the look). Pure data and one pure roll,
-- shared by the server (which variant comes next), the HUD (name, colour, portrait) and the specs.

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

-- Portrait is the key into Sprites.Boss; Abilities lists the ability ids (tuning is in Bosses.Ability below).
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

-- Boss abilities (server rules in Rules/BossAbilities, playback in the client BossAbilityPlayer). All times are seconds
-- of the match clock. First/Interval: the first cast after the boss spawns, then cast to cast. A cast is a ClipSeconds
-- animation whose cast frame lies CastAt into it; the boss stands still for the whole clip (the windup starts CastAt
-- before the cast and the clip ends ClipSeconds after it started).
Bosses.Ability = table.freeze({
	GoblinKing = table.freeze({
		Id = "PortalSummon",
		First = 3,
		Interval = 14,
		CastAt = 1.0,
		ClipSeconds = 1.8,
		SummonGrunts = 3,
		SummonFast = 1, -- the fast one comes out in the middle; spawns are spaced like a regular wave (Formulas.SpawnInterval)
		PortalAhead = 4.5, -- studs ahead of the boss along the route where the portal opens, so it is seen and not hidden under him
		PortalHits = 3, -- equipped-weapon hits to break the portal; until then it keeps spawning
		RunnerEvery = 3, -- every 3rd spawn is the fast one
		SummonHpGrowth = 0.10, -- each spawn has this much more HP than the one before (of the first); the portal's own ramp *tune*
		MaxRouteFraction = 0.95, -- a boss past this fraction of its route summons nothing
	}),
	CursedKing = table.freeze({
		Id = "HammerLock",
		First = 3,
		Interval = 16,
		CastAt = 1.0,
		ClipSeconds = 1.8,
		LockCount = 3, -- unlocked dice locked per cast
		MaxLocked = 6, -- most dice one boss keeps locked at once
		LockHits = 3, -- equipped-weapon hits to break one lock (Match.LockHit)
		LockOnSeconds = 0.8, -- the lock-on marker on the chosen dice (VFX)
	}),
	CourtJester = table.freeze({
		Id = "DiceShuffle",
		First = 3,
		Interval = 12,
		CastAt = 1.0,
		ClipSeconds = 1.8,
		Dice = 5, -- dice hit per cast: each goes up or down 1 to Change pips (a die left with none is removed)
		Change = 2,
	}),
	-- World 2 (Enemies/Boss/<boss>/reference/ability.md). Shield and Advance are fractions of max HP / route length.
	AvalancheKing = table.freeze({
		Id = "GlacialArmor",
		First = 3,
		Interval = 16,
		CastAt = 1,
		ClipSeconds = 1.8,
		ShieldAdd = 0.15, -- shield gained per cast, of max HP
		ShieldCap = 0.30, -- total shield never exceeds this, of max HP
	}),
	BlizzardShaman = table.freeze({
		Id = "WhiteoutPillars",
		First = 3,
		Interval = 16,
		CastAt = 1,
		ClipSeconds = 1.8,
		Dice = 3, -- distinct unmarked dice one pillar marks
		Sockets = 3, -- arena pillar slots per seat (client PillarSockets); a cast with none free makes no pillar
		Hits = 10, -- equipped-weapon hits to break one
	}),
	IceDragon = table.freeze({
		Id = "WhiteoutDive",
		First = 3,
		Interval = 16,
		CastAt = 1,
		ClipSeconds = 1.8,
		Advance = 0.25, -- forward jump, of the route length (was 0.12; client Frost.landing reads this)
		MaxRouteFraction = 0.9, -- never lands beyond this; a boss already past it does not jump
	}),
})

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
