-- The boss ABILITY LIBRARY (docs/BOSS_ABILITIES_V2.md, how to edit: docs/BOSS_ABILITY_AUTHORING.md). Pure data. A boss is NOT tied to
-- an ability: Shared/BossKits lists ability ids per boss, the server (Rules/BossAbilities scheduler + Match / Rules/BossPrims ops)
-- runs whatever the kit names, and the client plays the A record by Fx / Marks. Change a number here to retune it everywhere.
--
-- One entry (key = ability id):
--   Name, Theme     display text (original names, no licensed terms) and the anime-theme tag the doc groups by
--   CastAt          seconds from the windup start (the boss stops walking) to the effect; ClipSeconds the whole hold (>= CastAt)
--   Ops             effect primitives run IN ORDER at the cast (Rules/BossPrims.Ops + the legacy ops in Match): { Op = "Silence", ... }
--   Object          optional breakable object (docs 3.2): Kind, Mode ("Cancel" = spawns at the windup, breaking it before the cast
--                   cancels the whole ability; "Persist" = spawns at the cast, the Ops' seal lasts until it is broken or expires),
--                   Anchor (Route / Cell / Socket), Hits (equipped-weapon hits), Seconds (Persist life), OnBreak / OnExpire (op lists)
--   Fx              client BossFx hook set: a legacy boss key (the hand-made VFX) or "Generic" (placeholder ring + Marks)
--   Marks           VFX beat keys ("B.<id>.<beat>"): Windup, Cast, Cancel; objects add Object (spawn), Break, Expire
--   Color           placeholder VFX colour; Hits = what it touches (doc only): Lane (enemies), Board (dice), Boss (self)
local Lib = {}

-- The ops a Ops / OnBreak / OnExpire entry may name (the spec checks every entry against this list).
Lib.OpNames = table.freeze({
	"Portal",
	"Lock",
	"Shuffle",
	"Shield",
	"Pillar",
	"Dive", -- legacy: the six migrated abilities
	"Summon",
	"Heal",
	"Haste",
	"ShieldAura",
	"Silence",
	"Swap",
	"Stun",
	"BossHit",
	"Sp",
	"Cleanse",
})
Lib.ObjectModes = table.freeze({ "Cancel", "Persist" })
Lib.ObjectAnchors = table.freeze({ "Route", "Cell", "Socket" })

local function freezeDeep(t: any): any
	if type(t) == "table" and not table.isfrozen(t) then
		for _, v in t do
			freezeDeep(v)
		end
		table.freeze(t)
	end
	return t
end

local abilities: { [string]: any } = {}

-- def.Marks is filled in: Windup / Cast always, Cancel for Cancel objects, Object / Break / Expire for any object.
local function A(id: string, theme: string, name: string, def: any)
	def.Id, def.Name, def.Theme = id, name, theme
	def.CastAt = def.CastAt or 1.0
	def.ClipSeconds = def.ClipSeconds or (def.CastAt + 0.8)
	def.Fx = def.Fx or "Generic"
	def.Color = def.Color or "#FFFFFF"
	local marks = { Windup = `B.{id}.windup`, Cast = `B.{id}.cast` }
	if def.Object then
		marks.Object, marks.Break, marks.Expire = `B.{id}.object`, `B.{id}.break`, `B.{id}.expire`
		if def.Object.Mode == "Cancel" then
			marks.Cancel = `B.{id}.cancel`
		end
	end
	def.Marks = marks
	abilities[id] = def
end

-- ===== Legacy (migrated unchanged from Bosses.Ability; the hand-made BossFx sets keep playing them) =====
A("PortalSummon", "Gate", "Rift Gate", {
	Hits = "Lane",
	Fx = "GoblinKing",
	Color = "#6B7F99",
	CastAt = 1.0,
	ClipSeconds = 1.8,
	Ops = {
		{
			Op = "Portal",
			SummonGrunts = 3,
			SummonFast = 1, -- the fast one comes out in the middle; spawns are spaced like a regular wave (Formulas.SpawnInterval)
			PortalAhead = 4.5, -- studs ahead of the boss along the route where the portal opens
			PortalHits = 3, -- equipped-weapon hits to break the portal; until then it keeps spawning
			RunnerEvery = 3,
			SummonHpGrowth = 0.10,
			MaxRouteFraction = 0.95,
		},
	},
})
A("HammerLock", "Frost", "Frost Lock", {
	Hits = "Board",
	Fx = "CursedKing",
	Color = "#9B30FF",
	Ops = { { Op = "Lock", LockCount = 3, MaxLocked = 6, LockHits = 3, LockOnSeconds = 0.8 } },
})
A("DiceShuffle", "Orc", "War Dice", {
	Hits = "Board",
	Fx = "CourtJester",
	Color = "#FF40D0",
	Ops = { { Op = "Shuffle", Dice = 5, Change = 2 } },
})
A("GlacialArmor", "Ribbon", "Ribbon Veil", {
	Hits = "Boss",
	Fx = "AvalancheKing",
	Color = "#84F2FD",
	Ops = { { Op = "Shield", ShieldAdd = 0.15, ShieldCap = 0.30 } },
})
A("WhiteoutPillars", "Drum", "Drum Totems", {
	Hits = "Board",
	Fx = "BlizzardShaman",
	Color = "#7ADCFC",
	Ops = { { Op = "Pillar", Dice = 3, Sockets = 3, Hits = 10 } },
})
A("WhiteoutDive", "Silk", "Thread Lunge", {
	Hits = "Lane",
	Fx = "IceDragon",
	Color = "#B4EEFD",
	Ops = { { Op = "Dive", Advance = 0.25, MaxRouteFraction = 0.9 } },
})

-- ===== World 1, Rift Dungeon: Rift Warden (gate guardian), Frost Matriarch (ice elf), Orc Warlord (orc horde, ants) =====
A("GateBulwark", "Gate", "Gate Bulwark", {
	Hits = "Boss",
	Color = "#4B2C8F",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Shield", ShieldAdd = 0.10, ShieldCap = 0.25 }, { Op = "ShieldAura", Pct = 0.5, Radius = 14 } },
	Object = {
		Kind = "RuneAnchor",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 4,
		OnBreak = { { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 15 } },
	},
})
A("KnightMuster", "Gate", "Knight Muster", {
	Hits = "Lane",
	Color = "#1B1633",
	Ops = { { Op = "Summon", Kinds = { "Grunt", "Grunt", "Runner" }, HpMul = 1.5, Gap = 0.5 } },
})
A("RiftSlam", "Gate", "Rift Slam", {
	Hits = "Board",
	Color = "#27D6FF",
	Ops = { { Op = "Silence", Dice = 2, Seconds = 5, Pick = "Random" } },
})
A("FrostSeal", "Frost", "Frost Seal", {
	Hits = "Board",
	Color = "#A8E6FF",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 10, Pick = "Top", Seal = true } },
	Object = {
		Kind = "IceCrystal",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 4,
		Seconds = 10,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 } },
		OnExpire = { { Op = "Haste", Mul = 1.3, Seconds = 4, Radius = 60 } },
	},
})
A("IceShards", "Frost", "Ice Shards", {
	Hits = "Board",
	Color = "#D8EEF8",
	Ops = { { Op = "Shuffle", Dice = 3, Change = 1, Mode = "Down" } },
})
A("WinterGuard", "Frost", "Winter Guard", {
	Hits = "Lane",
	Color = "#9AA8C8",
	Ops = { { Op = "ShieldAura", Pct = 0.4, Radius = 16 }, { Op = "Heal", Pct = 0.05, Radius = 16 } },
})
A("WarBanner", "Orc", "War Banner", {
	Hits = "Lane",
	Color = "#B3222B",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Haste", Mul = 1.5, Seconds = 6, Radius = 60 } },
	Object = {
		Kind = "Banner",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 3,
		OnBreak = { { Op = "Stun", Seconds = 2 }, { Op = "Sp", Amount = 20 } },
	},
})
A("AxeCleave", "Orc", "Axe Cleave", {
	Hits = "Board",
	Color = "#FF5A2A",
	Ops = { { Op = "Silence", Dice = 2, Seconds = 6, Pick = "Top" } },
})
A("AntSwarm", "Hive", "Ant Swarm", {
	Hits = "Lane",
	Color = "#4C6B2E",
	Ops = { { Op = "Summon", Kinds = { "Runner", "Runner", "Runner", "Runner" }, HpMul = 0.7, Gap = 0.3 } },
})

-- ===== World 2, Moonlit Mountain: Ribbon Queen (silk ribbons), Drum Demon (drum rooms), Silk Matriarch (threads) =====
A("RibbonBind", "Ribbon", "Ribbon Bind", {
	Hits = "Board",
	Color = "#E02060",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 9, Pick = "Random", Seal = true } },
	Object = {
		Kind = "Ribbon",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "Sp", Amount = 10 } },
		OnExpire = { { Op = "Heal", Pct = 0.04, Radius = 60 } },
	},
})
A("SashWhirl", "Ribbon", "Sash Whirl", {
	Hits = "Board",
	Color = "#D4A83A",
	Ops = { { Op = "Swap", Pairs = 2 } },
})
A("Encore", "Ribbon", "Encore", {
	Hits = "Lane",
	Color = "#E02060",
	Ops = { { Op = "Heal", Pct = 0.25, Radius = 16 }, { Op = "Haste", Mul = 1.25, Seconds = 3, Radius = 16 } },
})
A("DrumRoll", "Drum", "Drum Roll", {
	Hits = "Lane",
	Color = "#FFB347",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Haste", Mul = 1.5, Seconds = 5, Radius = 60 } },
	Object = {
		Kind = "DrumSkin",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 4,
		OnBreak = { { Op = "Stun", Seconds = 1.5 }, { Op = "BossHit", Pct = 0.03 } },
	},
})
A("ThunderBeat", "Drum", "Thunder Beat", {
	Hits = "Board",
	Color = "#FFB347",
	Ops = { { Op = "Silence", Dice = 3, Seconds = 4, Pick = "Top" } },
})
A("OffBeat", "Drum", "Off Beat", {
	Hits = "Board",
	Color = "#E8D8B0",
	Ops = { { Op = "Shuffle", Dice = 4, Change = 1 } },
})
A("WebTrap", "Silk", "Web Trap", {
	Hits = "Board",
	Color = "#FF3040",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 8, Pick = "Random", Seal = true } },
	Object = {
		Kind = "Thread",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "Sp", Amount = 10 } },
		OnExpire = { { Op = "Summon", Kinds = { "Runner", "Runner" }, HpMul = 0.8, Gap = 0.4 } },
	},
})
A("Spiderlings", "Silk", "Spiderlings", {
	Hits = "Lane",
	Color = "#8A1C24",
	Ops = { { Op = "Summon", Kinds = { "Runner", "Runner", "Runner", "Runner" }, HpMul = 0.6, Gap = 0.3 } },
})
A("CocoonWeave", "Silk", "Cocoon Weave", {
	Hits = "Boss",
	Color = "#E4E0D0",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Shield", ShieldAdd = 0.20, ShieldCap = 0.30 } },
	Object = {
		Kind = "CocoonThread",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 5,
		OnBreak = { { Op = "BossHit", Pct = 0.04 } },
	},
})

-- ===== World 3, Spiral Town: Shrine Beast (yokai curses), Core Mothership (abduction, machines), Black Mound (eyes) =====
A("CurseTalisman", "Yokai", "Curse Talisman", {
	Hits = "Board",
	Color = "#FF9A3A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 2, Seconds = 10, Pick = "Top", Seal = true } },
	Object = {
		Kind = "Talisman",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 10,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.04 } },
		OnExpire = { { Op = "Shuffle", Dice = 2, Change = 1, Mode = "Down" } },
	},
})
A("SpiritCall", "Yokai", "Spirit Call", {
	Hits = "Lane",
	Color = "#CFD6E6",
	Ops = { { Op = "Summon", Kinds = { "Grunt", "Grunt", "Grunt" }, HpMul = 1.0, Gap = 0.5 } },
})
A("Stampede", "Yokai", "Stampede", {
	Hits = "Lane",
	Color = "#D9531E",
	Ops = { { Op = "Dive", Advance = 0.2, MaxRouteFraction = 0.9 } },
})
A("AbductionBeam", "Alien", "Abduction Beam", {
	Hits = "Board",
	Color = "#2EE6C8",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Swap", Pairs = 2 }, { Op = "Silence", Dice = 2, Seconds = 8, Pick = "Random", Seal = true } },
	Object = {
		Kind = "BeamPylon",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 4,
		Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "Sp", Amount = 15 } },
		OnExpire = { { Op = "Haste", Mul = 1.25, Seconds = 3, Radius = 60 } },
	},
})
A("DroneDeploy", "Alien", "Drone Deploy", {
	Hits = "Lane",
	Color = "#39E0C8",
	Ops = { { Op = "Summon", Kinds = { "Runner", "Runner", "Runner", "Runner" }, HpMul = 0.7, Gap = 0.3 } },
})
A("ShieldGrid", "Alien", "Shield Grid", {
	Hits = "Boss",
	Color = "#1FA39A",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Shield", ShieldAdd = 0.15, ShieldCap = 0.30 }, { Op = "ShieldAura", Pct = 0.5, Radius = 16 } },
	Object = {
		Kind = "ShieldNode",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 5,
		OnBreak = { { Op = "Sp", Amount = 20 } },
	},
})
A("SpiralCharge", "Alien", "Spiral Charge", {
	Hits = "Board",
	Color = "#E0359A",
	CastAt = 4.0,
	ClipSeconds = 4.8,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 5, Pick = "Top" } },
	Object = {
		Kind = "Capacitor",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 4,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.05 } },
	},
})
A("EyeBloom", "Mass", "Eye Bloom", {
	Hits = "Lane",
	Color = "#E87FA8",
	Ops = { { Op = "Summon", Kinds = { "Grunt", "Grunt", "Grunt" }, HpMul = 0.9, Gap = 0.4 } },
})
A("Engulf", "Mass", "Engulf", {
	Hits = "Lane",
	Color = "#0F0F12",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Heal", Pct = 0.20, Radius = 18 }, { Op = "ShieldAura", Pct = 0.3, Radius = 18 } },
	Object = {
		Kind = "Eyeball",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 4,
		OnBreak = { { Op = "BossHit", Pct = 0.03 } },
	},
})
A("GazeLock", "Mass", "Gaze Lock", {
	Hits = "Board",
	Color = "#FFE6F0",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 6, Pick = "Random", Seal = true } },
	Object = {
		Kind = "Eye",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "Sp", Amount = 10 } },
	},
})
A("SpiralWail", "Mass", "Spiral Wail", {
	Hits = "Board",
	Color = "#E87FA8",
	Ops = { { Op = "Shuffle", Dice = 3, Change = 1, Mode = "Down" } },
})

-- ===== World 4, Cursed City (event): Patchwork Calamity (barrier domain), Ember Colossus (volcano), Grove Titan (forest) =====
A("DomainBarrier", "Domain", "Domain Barrier", {
	Hits = "Board",
	Color = "#2D7BFF",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Silence", Dice = 5, Seconds = 12, Pick = "Top", Seal = true } },
	Object = {
		Kind = "BarrierTalisman",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 5,
		Seconds = 12,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.05 } },
		OnExpire = { { Op = "Haste", Mul = 1.3, Seconds = 6, Radius = 60 } },
	},
})
A("CursedMend", "Domain", "Cursed Mend", {
	Hits = "Lane",
	Color = "#B07AA8",
	Ops = { { Op = "Heal", Pct = 0.15, Radius = 16 } },
})
A("StitchSwap", "Domain", "Stitch Swap", {
	Hits = "Board",
	Color = "#E6A8E0",
	Ops = { { Op = "Swap", Pairs = 3 }, { Op = "Shuffle", Dice = 2, Change = 1, Mode = "Down" } },
})
A("MagmaVent", "Volcano", "Magma Vent", {
	Hits = "Board",
	Color = "#E86A1E",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 10, Pick = "Random", Seal = true } },
	Object = {
		Kind = "Vent",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 4,
		Seconds = 10,
		OnBreak = { { Op = "Cleanse" } },
		OnExpire = { { Op = "Shuffle", Dice = 2, Change = 1, Mode = "Down" } },
	},
})
A("Eruption", "Volcano", "Eruption", {
	Hits = "Board",
	Color = "#FFB347",
	CastAt = 4.0,
	ClipSeconds = 4.8,
	Ops = { { Op = "Shuffle", Dice = 4, Change = 2, Mode = "Down" } },
	Object = {
		Kind = "CoolingRune",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 5,
		OnBreak = { { Op = "Sp", Amount = 20 }, { Op = "BossHit", Pct = 0.03 } },
	},
})
A("MoltenStride", "Volcano", "Molten Stride", {
	Hits = "Lane",
	Color = "#C1121F",
	Ops = { { Op = "Dive", Advance = 0.22, MaxRouteFraction = 0.9 } },
})
A("RootBind", "Forest", "Root Bind", {
	Hits = "Board",
	Color = "#7A4A2A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 9, Pick = "Random", Seal = true } },
	Object = {
		Kind = "Root",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "Sp", Amount = 10 } },
		OnExpire = { { Op = "Heal", Pct = 0.05, Radius = 60 } },
	},
})
A("Bloom", "Forest", "Bloom", {
	Hits = "Lane",
	Color = "#A8E86A",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Heal", Pct = 0.30, Radius = 20 } },
	Object = {
		Kind = "FlowerBud",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 3,
		OnBreak = { { Op = "BossHit", Pct = 0.05 }, { Op = "Sp", Amount = 15 } },
	},
})
A("Saplings", "Forest", "Saplings", {
	Hits = "Lane",
	Color = "#4C5E2E",
	Ops = { { Op = "Summon", Kinds = { "Grunt", "Grunt", "Grunt", "Grunt", "Grunt" }, HpMul = 0.8, Gap = 0.35 } },
})
A("BarkArmor", "Forest", "Bark Armor", {
	Hits = "Boss",
	Color = "#7A4A2A",
	Ops = { { Op = "Shield", ShieldAdd = 0.15, ShieldCap = 0.30 }, { Op = "ShieldAura", Pct = 0.3, Radius = 14 } },
})

Lib.Abilities = freezeDeep(abilities)

return table.freeze(Lib)
