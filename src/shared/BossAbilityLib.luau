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
--                   Anchor (Route / Cell / Socket), Hits (player taps), Seconds (Persist life), OnBreak / OnExpire (op lists),
--                   Leak (the water of the barge climbs that many times faster while it stands), Plug (no merge bails water while it stands),
--                   KeepAfterBossDeath (optional bool; default = Persist and not boss-only: see A() and docs/BOSS_ABILITY_AUTHORING.md)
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
	"Regen", -- boss heals Pct max HP per second while its object stands / Seconds last
	"Ward", -- lane enemies take Mul damage (0 = airborne), optional Rush speed, optional Reflect (damage absorbed silences dice)
	"Consume", -- the boss eats summoned lane ants and heals per ant
	"Slow", -- dice attack speed -Mul for Seconds (a gravity field on the board)
	"Mark", -- dice marked now lose Pips after Delay seconds unless the object that placed the mark is broken
	"Slash", -- silences every die of one board Row / Col; Taint = and leaves black water on them
	"Bail", -- the barge of a travelling raid (Rules/RaidTravel) loses Share of its height in water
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
	def.Color = def.Color or "#FFFFFF"
	local marks = { Windup = `B.{id}.windup`, Cast = `B.{id}.cast` }
	if def.Object then
		marks.Object, marks.Break, marks.Expire = `B.{id}.object`, `B.{id}.break`, `B.{id}.expire`
		if def.Object.Mode == "Cancel" then
			marks.Cancel = `B.{id}.cancel`
		end
		-- KeepAfterBossDeath: the object stands on after its boss dies. Default: Persist objects whose ability is not boss-only
		-- (a Regen, or a Ward on the boss itself); a Cancel object never stays (its cast never comes).
		if def.Object.KeepAfterBossDeath == nil then
			local bossOnly = false
			for _, op in def.Ops or {} do
				if op.Op == "Regen" or (op.Op == "Ward" and op.Self) then
					bossOnly = true
				end
			end
			def.Object.KeepAfterBossDeath = def.Object.Mode == "Persist" and not bossOnly
		end
	end
	def.Marks = marks
	abilities[id] = def
end

-- ===== Legacy (migrated unchanged from Bosses.Ability) =====
A("PortalSummon", "Gate", "Rift Gate", {
	Hits = "Lane",
	Color = "#6B7F99",
	CastAt = 1.0,
	ClipSeconds = 1.8,
	Ops = {
		{
			Op = "Portal",
			SummonGrunts = 3,
			SummonFast = 1, -- the fast one comes out in the middle; spawns are spaced like a regular wave (Formulas.SpawnInterval)
			PortalAhead = 4.5, -- studs ahead of the boss along the route where the portal opens
			PortalHits = 3, -- player taps to break the portal; until then it keeps spawning
			RunnerEvery = 3,
			SummonHpGrowth = 0.10,
			MaxRouteFraction = 0.95,
		},
	},
})
A("HammerLock", "Frost", "Frost Lock", {
	Hits = "Board",
	Color = "#9B30FF",
	Ops = { { Op = "Lock", LockCount = 3, MaxLocked = 6, LockHits = 3, LockOnSeconds = 0.8 } },
})
A("DiceShuffle", "Orc", "War Dice", {
	Hits = "Board",
	Color = "#FF40D0",
	Ops = { { Op = "Shuffle", Dice = 5, Change = 2 } },
})
A("GlacialArmor", "Ribbon", "Ribbon Veil", {
	Hits = "Boss",
	Color = "#84F2FD",
	Ops = { { Op = "Shield", ShieldAdd = 0.15, ShieldCap = 0.30 } },
})
A("WhiteoutPillars", "Drum", "Drum Totems", {
	Hits = "Board",
	Color = "#7ADCFC",
	Ops = { { Op = "Pillar", Dice = 3, Sockets = 3, Hits = 10 } },
})
A("WhiteoutDive", "Silk", "Thread Lunge", {
	Hits = "Lane",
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
	Ops = { { Op = "Summon", Kinds = { "Grunt", "Runner" }, HpMul = 3.0, Gap = 0.5 } },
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
	Ops = { { Op = "Summon", Kinds = { "Runner", "Runner" }, HpMul = 1.4, Gap = 0.3 } },
})

-- ===== World 1 third boss: Crimson Knight (loyal blood-red swordsman: a blade rush down a row, armoured ranks, a parry stance that answers
-- every blow with a board stun, a marked vow, a final fury) =====
A("BladeRush", "Crimson", "Blade Rush", {
	Hits = "Lane",
	Color = "#B3122B",
	Ops = {
		{ Op = "Dive", Advance = 0.12, MaxRouteFraction = 0.9 },
		{ Op = "Slash", Line = "Row", Seconds = 4 }, -- every die of one row of the board is struck silent
	},
})
A("ShadowRanks", "Crimson", "Shadow Ranks", {
	Hits = "Lane",
	Color = "#3A0E1C",
	Ops = { { Op = "Summon", Kinds = { "Brute" }, HpMul = 2.0, Gap = 0.5 } }, -- one armoured knight with doubled HP (halved count convention)
})
A("ParryStance", "Crimson", "Parry Stance", {
	Hits = "Boss",
	Color = "#FFD23A",
	Ops = {
		-- while the sword stands the boss takes a quarter damage and every 3% of its life absorbed silences a die (up to 4 times)
		{
			Op = "Ward",
			Self = true,
			Mul = 0.25,
			Seconds = 6,
			Bind = true,
			Reflect = { Per = 0.03, Dice = 1, Seconds = 4, Max = 4 },
		},
	},
	Object = {
		Kind = "ParrySword",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 4,
		Seconds = 6,
		KeepAfterBossDeath = false, -- the sword is the boss's own guard (quarter damage + reflect)
		OnBreak = { { Op = "Stun", Seconds = 2 }, { Op = "Sp", Amount = 15 } },
	},
})
A("VowMark", "Crimson", "Vow Mark", {
	Hits = "Board",
	Color = "#8A1C2B",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 1, Delay = 7, Pips = 2, Pick = "Top" } }, -- the strongest die loses 2 pips in 7 s unless the seal is broken
	Object = {
		Kind = "OathSeal",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 4,
		Seconds = 7,
		OnBreak = { { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("CrimsonFury", "Crimson", "Crimson Fury", {
	Hits = "Lane",
	Color = "#FF1F3D",
	Ops = {
		{ Op = "Haste", Mul = 1.4, Seconds = 6, Radius = 60 },
		{ Op = "Shield", ShieldAdd = 0.08, ShieldCap = 0.30 },
	},
})

-- ===== World 1 first boss: King Ant (the ant king: wing-beat gales, a hatching brood sac, a regrowth chrysalis, an updraft, devouring its brood, a frenzy) =====
A("WingGale", "Hive", "Wing Gale", {
	Hits = "Board",
	Color = "#8FA8C8",
	Ops = { { Op = "Swap", Pairs = 2 }, { Op = "Silence", Dice = 2, Seconds = 4, Pick = "Random" } },
})
A("BroodSac", "Hive", "Brood Sac", {
	Hits = "Lane",
	Color = "#C8B070",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Summon", Kinds = { "Runner" }, HpMul = 2.4, Gap = 0.3 } }, -- one scout now; the sac hatches more unless it is broken
	Object = {
		Kind = "EggSac",
		Mode = "Persist",
		Anchor = "Route",
		Hits = 4,
		Seconds = 9,
		OnBreak = { { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 15 } },
		OnExpire = { { Op = "Summon", Kinds = { "Runner", "Runner" }, HpMul = 2.6, Gap = 0.3 } },
	},
})
A("Chrysalis", "Hive", "Chrysalis", {
	Hits = "Boss",
	Color = "#C8B8A0",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Regen", Pct = 0.02, Seconds = 10 } }, -- 2% max HP per second while the cocoon stands
	Object = {
		Kind = "Chrysalis",
		Mode = "Persist",
		Anchor = "Route",
		Hits = 6,
		Seconds = 10,
		KeepAfterBossDeath = false, -- the cocoon only heals the boss: nothing to heal once it is dead
		OnBreak = { { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 15 } },
	},
})
A("Updraft", "Hive", "Updraft", {
	Hits = "Lane",
	Color = "#B8D0E8",
	Ops = { { Op = "Ward", Mul = 0, Seconds = 2, Radius = 60, Boss = false, Burst = { Mul = 1.5, Seconds = 3 } } }, -- airborne = no damage taken, then a landing sprint
})
A("Devour", "Hive", "Devour", {
	Hits = "Boss",
	Color = "#6B1E2A",
	Ops = {
		{ Op = "Consume", Pct = 0.04, Radius = 60, Max = 6 }, -- eats the summoned ants of its lane, 4% max HP back per ant
		{ Op = "Shield", ShieldAdd = 0.06, ShieldCap = 0.30 },
	},
})
A("HiveFrenzy", "Hive", "Hive Frenzy", {
	Hits = "Lane",
	Color = "#FF3040",
	Ops = {
		{ Op = "Dive", Advance = 0.15, MaxRouteFraction = 0.9 },
		{ Op = "Haste", Mul = 1.4, Seconds = 6, Radius = 60 },
	},
})

-- ===== World 1 second boss: Mage Orc (the high-orc shaman: a gravity hymn that slows the dice, raiders, falling meteors, a war chant, a barrier) =====
A("GravityHymn", "Hex", "Gravity Hymn", {
	Hits = "Board",
	Color = "#7A4AD6",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Slow", Dice = 4, Mul = 0.5, Seconds = 8, Pick = "Random", Seal = true } },
	Object = {
		Kind = "GravityRune",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 } },
		OnExpire = { { Op = "Haste", Mul = 1.25, Seconds = 3, Radius = 60 } },
	},
})
A("RaiderCall", "Hex", "Raider Call", {
	Hits = "Lane",
	Color = "#4B6B3A",
	Ops = { { Op = "Summon", Kinds = { "Grunt", "Runner" }, HpMul = 2.6, Gap = 0.4 } },
})
A("WarChant", "Hex", "War Chant", {
	Hits = "Lane",
	Color = "#27D6FF",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Ward", Mul = 0.6, Rush = 1.3, Seconds = 8, Radius = 60, Bind = true } }, -- allies take 40% less and run faster while the totem stands
	Object = {
		Kind = "RitualTotem",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 4,
		Seconds = 8,
		OnBreak = { { Op = "Stun", Seconds = 2 }, { Op = "Sp", Amount = 15 } },
	},
})
A("HellfireMeteor", "Hex", "Hellfire Meteor", {
	Hits = "Board",
	Color = "#FF5A2A",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Mark", Dice = 4, Delay = 2.5, Pips = 1, Pick = "Random" } }, -- 4 cells are marked; their dice lose a pip when the meteor lands
	Object = {
		Kind = "MeteorCore",
		Mode = "Persist",
		Anchor = "Route",
		Hits = 5,
		Seconds = 2.5,
		OnBreak = { { Op = "BossHit", Pct = 0.04 }, { Op = "Sp", Amount = 20 } }, -- breaking the core cancels the strike
	},
})
A("HexBarrier", "Hex", "Hex Barrier", {
	Hits = "Boss",
	Color = "#9B30FF",
	Ops = { { Op = "Shield", ShieldAdd = 0.14, ShieldCap = 0.30 }, { Op = "ShieldAura", Pct = 0.4, Radius = 14 } },
})

-- ===== World 2, Infinite Rooms: Ribbon Queen (silk ribbons), Drum Demon (drum rooms), Silk Matriarch (threads) =====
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
		OnExpire = { { Op = "Summon", Kinds = { "Runner" }, HpMul = 1.6, Gap = 0.4 } },
	},
})
A("Spiderlings", "Silk", "Spiderlings", {
	Hits = "Lane",
	Color = "#8A1C24",
	Ops = { { Op = "Summon", Kinds = { "Runner", "Runner" }, HpMul = 1.2, Gap = 0.3 } },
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

-- ===== World 3, Spiral Town: Highway Hag (road yokai: dash, hair, toll fire, howl), Crimson Acrobat (ribbons, hat, curtain), Void Seer (palm, echoes, fate, black hole) =====
A("HighwayDash", "Yokai", "Highway Dash", {
	Hits = "Lane",
	Color = "#FF8129",
	Ops = {
		{ Op = "Dive", Advance = 0.16, MaxRouteFraction = 0.9 },
		{ Op = "Haste", Mul = 1.3, Seconds = 5, Radius = 18 },
	},
})
A("HairSnare", "Yokai", "Hair Snare", {
	Hits = "Board",
	Color = "#F4E8E4",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Slow", Dice = 3, Mul = 0.5, Seconds = 9, Seal = true } },
	Object = {
		Kind = "HairKnot",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.04 } },
		OnExpire = { { Op = "Shuffle", Dice = 2, Change = 1, Mode = "Down" } },
	},
})
A("EmberToll", "Yokai", "Ember Toll", {
	Hits = "Board",
	Color = "#FF9A3A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 2, Delay = 7, Pips = 1, Pick = "Top" } },
	Object = {
		Kind = "TollLantern",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 4,
		Seconds = 7,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("TunnelHowl", "Yokai", "Tunnel Howl", {
	Hits = "Board",
	Color = "#FFC04A",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = {
		{ Op = "Silence", Dice = 4, Seconds = 5, Pick = "Random" },
		{ Op = "Summon", Kinds = { "Runner", "Runner" }, HpMul = 2.0, Gap = 0.4 },
	},
	Object = {
		Kind = "SpiralCoin",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("CrimsonPirouette", "Circus", "Crimson Pirouette", {
	Hits = "Board",
	Color = "#E0205E",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 5 }, { Op = "Swap", Pairs = 1 } },
})
A("TrapezeVault", "Circus", "Trapeze Vault", {
	Hits = "Lane",
	Color = "#FF6FB0",
	Ops = {
		{ Op = "Dive", Advance = 0.14, MaxRouteFraction = 0.9 },
		{ Op = "ShieldAura", Pct = 0.3, Radius = 16 },
	},
})
A("HatTrick", "Circus", "Hat Trick", {
	Hits = "Board",
	Color = "#C4215F",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 2, Seconds = 9, Pick = "Top", Seal = true } },
	Object = {
		Kind = "PhantomHat",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 4,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
		OnExpire = { { Op = "Shuffle", Dice = 2, Change = 1, Mode = "Down" } },
	},
})
A("GrandFinale", "Circus", "Grand Finale", {
	Hits = "Board",
	Color = "#FFD6E6",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = {
		{ Op = "Slow", Dice = 4, Mul = 0.5, Seconds = 6 },
		{ Op = "Haste", Mul = 1.35, Seconds = 5, Radius = 60 },
	},
	Object = {
		Kind = "HexBrooch",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("VoidPalm", "Void", "Void Palm", {
	Hits = "Board",
	Color = "#F03CD8",
	Ops = { { Op = "Slash", Line = "Row", Seconds = 5 } },
})
A("EchoStep", "Void", "Echo Step", {
	Hits = "Lane",
	Color = "#7B3FE0",
	Ops = {
		{ Op = "Dive", Advance = 0.14, MaxRouteFraction = 0.9 },
		{ Op = "Ward", Mul = 0.6, Seconds = 4, Radius = 16 }, -- he and the enemies near him take 40% less
	},
})
A("FateSpiral", "Void", "Fate Spiral", {
	Hits = "Board",
	Color = "#F03CD8",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 3, Delay = 6, Pips = 1, Pick = "Random" } },
	Object = {
		Kind = "FateEye",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 4,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 } },
	},
})
A("Singularity", "Void", "Singularity", {
	Hits = "Board",
	Color = "#7B3FE0",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Swap", Pairs = 3 }, { Op = "Silence", Dice = 3, Seconds = 5, Pick = "Random" } },
	Object = {
		Kind = "VoidCore",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})

-- ===== World 4, Cursed School (event): Abyssal Tide (sea: wave, shoal, clam, his own shore), Briar Sentinel (roots, thorn balls, leech buds, lotus), Seam Shifter (clay: reshaping hands, surge, idol, cocoon). Raid: Hex Emperor (cuts, seals, fire arrow, shrine) =====
A("TidalSurge", "Ocean", "Tidal Surge", {
	Hits = "Board",
	Color = "#2FC7C9",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = {
		{ Op = "Slash", Line = "Row", Seconds = 5 },
		{ Op = "Haste", Mul = 1.25, Seconds = 4, Radius = 18 },
	},
})
A("ShoalStorm", "Ocean", "Shoal Storm", {
	Hits = "Lane",
	Color = "#3E8FD0",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Summon", Kinds = { "Runner", "Runner", "Runner" }, HpMul = 1.5, Gap = 0.35 } },
})
A("PearlShell", "Ocean", "Pearl Shell", {
	Hits = "Board",
	Color = "#FF8E7A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 9, Pick = "Top", Seal = true } },
	Object = {
		Kind = "GiantClam",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 4,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
		OnExpire = { { Op = "Heal", Pct = 0.05, Radius = 60 } },
	},
})
A("DrownedShore", "Ocean", "Drowned Shore", {
	Hits = "Board",
	Color = "#8FF0E4",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = {
		{ Op = "Slow", Dice = 4, Mul = 0.5, Seconds = 6 },
		{ Op = "Heal", Pct = 0.08, Radius = 60 },
	},
	Object = {
		Kind = "TideIdol",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("RootLash", "Briar", "Root Lash", {
	Hits = "Board",
	Color = "#C2334D",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 8, Pick = "Random", Seal = true } },
	Object = {
		Kind = "RootKnot",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 } },
		OnExpire = { { Op = "Heal", Pct = 0.05, Radius = 60 } },
	},
})
A("ThornOrbs", "Briar", "Thorn Orbs", {
	Hits = "Board",
	Color = "#F2C65A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = {
		{ Op = "Slash", Line = "Col", Seconds = 5 },
		{ Op = "Swap", Pairs = 1 },
	},
})
A("LeechBuds", "Briar", "Leech Buds", {
	Hits = "Board",
	Color = "#A0203F",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 2, Delay = 7, Pips = 1, Pick = "Top" } },
	Object = {
		Kind = "LeechBud",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 4,
		Seconds = 7,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("LotusCannon", "Briar", "Lotus Cannon", {
	Hits = "Board",
	Color = "#FFD27A",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = {
		{ Op = "Silence", Dice = 4, Seconds = 5, Pick = "Random" },
		{ Op = "ShieldAura", Pct = 0.3, Radius = 16 },
	},
	Object = {
		Kind = "SunLotus",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("SoulTwist", "Clay", "Soul Twist", {
	Hits = "Board",
	Color = "#9A8BD0",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = {
		{ Op = "Swap", Pairs = 2 },
		{ Op = "Shuffle", Dice = 2, Change = 1, Mode = "Down" },
	},
})
A("SoulSurge", "Clay", "Soul Surge", {
	Hits = "Lane",
	Color = "#4FE3EC",
	Ops = {
		{ Op = "Dive", Advance = 0.14, MaxRouteFraction = 0.9 },
		{ Op = "Haste", Mul = 1.25, Seconds = 5, Radius = 16 },
	},
})
A("StitchedIdol", "Clay", "Stitched Idol", {
	Hits = "Board",
	Color = "#7A1F45",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 2, Seconds = 9, Pick = "Top", Seal = true } },
	Object = {
		Kind = "SoulIdol",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 4,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
		OnExpire = { { Op = "Summon", Kinds = { "Brute" }, HpMul = 1.2 } },
	},
})
A("TrueForm", "Clay", "True Form", {
	Hits = "Lane",
	Color = "#B7F6FF",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = {
		{ Op = "Heal", Pct = 0.1, Radius = 16 },
		{ Op = "Ward", Mul = 0.6, Seconds = 5, Radius = 16 },
	},
	Object = {
		Kind = "SoulCocoon",
		Mode = "Cancel",
		Anchor = "Route",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("SeveringLine", "Hex", "Severing Line", {
	Hits = "Board",
	Color = "#E0243C",
	Ops = {
		{ Op = "Slash", Line = "Row", Seconds = 5 },
		{ Op = "Slash", Line = "Col", Seconds = 5 },
	},
})
A("WeighingCut", "Hex", "Weighing Cut", {
	Hits = "Board",
	Color = "#FF5A5A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 3, Delay = 6, Pips = 1, Pick = "Top" } },
	Object = {
		Kind = "HexSeal",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 4,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 } },
	},
})
A("CinderArrow", "Hex", "Cinder Arrow", {
	Hits = "Board",
	Color = "#FF9A3A",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 6, Pick = "Random" } },
	Object = {
		Kind = "CinderCore",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("BoneShrine", "Hex", "Bone Shrine", {
	Hits = "Board",
	Color = "#8A1C2B",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 10, Pick = "Top", Seal = true } },
	Object = {
		Kind = "BoneShrine",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 10,
		OnBreak = { { Op = "Cleanse" }, { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.05 } },
		OnExpire = { { Op = "Haste", Mul = 1.3, Seconds = 6, Radius = 60 } },
	},
})

-- ===== Raid "The Culling": High Roller, Grand Magistrate, Storm Sovereign. The first ability of each is the cut of Rules/RaidFight =====
A("ReelDrop", "Reel", "Reel Drop", {
	Hits = "Board",
	Color = "#7CFF5A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 5 } },
})
A("TokenRain", "Reel", "Token Rain", {
	Hits = "Board",
	Color = "#FFC02E",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 8, Pick = "Random", Seal = true } },
	Object = {
		Kind = "GoldToken",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("JackpotPunch", "Reel", "Jackpot Punch", {
	Hits = "Board",
	Color = "#7CFF5A",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Shuffle", Dice = 3, Change = 2 }, { Op = "Slow", Dice = 4, Mul = 0.4, Seconds = 6 } },
	Object = {
		Kind = "JackpotCore",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("LuckyDoors", "Reel", "Lucky Doors", {
	Hits = "Board",
	Color = "#8A3FD0",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 8, Seal = true } },
	Object = {
		Kind = "LuckyDoor",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 5,
		Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("GavelFall", "Court", "Gavel Fall", {
	Hits = "Board",
	Color = "#FFC24A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 5, Pick = "Random" } },
})
A("VerdictSeal", "Court", "Verdict Seal", {
	Hits = "Board",
	Color = "#B3202E",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 3, Delay = 6, Pips = 1, Pick = "Top" } },
	Object = {
		Kind = "WaxSeal",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 4,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("ScalesOfLaw", "Court", "Scales of Law", {
	Hits = "Board",
	Color = "#FFD27A",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Shuffle", Dice = 4, Change = 1 }, { Op = "Silence", Dice = 2, Seconds = 5, Pick = "Top" } },
	Object = {
		Kind = "JudgeScale",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("IronDock", "Court", "Iron Dock", {
	Hits = "Board",
	Color = "#4A4458",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 9, Pick = "Random", Seal = true } },
	Object = {
		Kind = "IronDock",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("SkySpear", "Storm", "Sky Spear", {
	Hits = "Board",
	Color = "#40E4F5",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 5 } },
})
A("ChargeMarks", "Storm", "Charge Marks", {
	Hits = "Board",
	Color = "#40E4F5",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 3, Delay = 6, Pips = 1, Pick = "Top" } },
	Object = {
		Kind = "ChargeOrb",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("ThunderBeast", "Storm", "Thunder Beast", {
	Hits = "Board",
	Color = "#7CF0FF",
	CastAt = 3.0,
	ClipSeconds = 3.8,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 6 }, { Op = "Slow", Dice = 2, Mul = 0.4, Seconds = 6 } },
	Object = {
		Kind = "StormCore",
		Mode = "Cancel",
		Anchor = "Socket",
		Hits = 5,
		OnBreak = { { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})
A("StormAnchor", "Storm", "Storm Anchor", {
	Hits = "Board",
	Color = "#C98A2E",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = {
		{ Op = "Slow", Dice = 5, Mul = 0.5, Seconds = 10, Seal = true },
		{ Op = "Silence", Dice = 2, Seconds = 10, Pick = "Top", Seal = true },
	},
	Object = {
		Kind = "StormStaff",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 10,
		OnBreak = { { Op = "Cleanse" }, { Op = "Stun", Seconds = 2.5 }, { Op = "BossHit", Pct = 0.04 } },
	},
})

-- ===== Legends of Uruk (docs/EVENT_URUK.md). Rules/RaidFight runs these; the first of each boss is the blow his tasks end in =====
A("CedarFist", "Uruk", "Cedar Fist", {
	Hits = "Board",
	Color = "#8FD14A",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 5 } },
})
A("SapHeart", "Uruk", "Sap Heart", {
	Hits = "Boss",
	Color = "#FFB02E",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Regen", Pct = 0.004, Seconds = 8 } }, -- a raid boss: 3% of his health if nobody breaks it
	Object = {
		Kind = "SapHeart",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 8,
		KeepAfterBossDeath = false,
		OnBreak = { { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("TwinSting", "Uruk", "Twin Sting", {
	Hits = "Board",
	Color = "#D6F26A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 5 } },
})
A("VenomSac", "Uruk", "Venom Sac", {
	Hits = "Board",
	Color = "#B8E83A",
	CastAt = 1.2,
	ClipSeconds = 2.0,
	Ops = { { Op = "Mark", Dice = 3, Delay = 6, Pips = 1, Pick = "Top" } },
	Object = {
		Kind = "VenomSac",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("HoofQuake", "Uruk", "Hoof Quake", {
	Hits = "Board",
	Color = "#48DDF4",
	CastAt = 1.3,
	ClipSeconds = 2.1,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 5 } },
})
A("StarFall", "Uruk", "Star Fall", {
	Hits = "Board",
	Color = "#9CE8FF",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 5, Pick = "Random" } },
})
A("HeavenChain", "Uruk", "Heaven Chain", {
	Hits = "Board",
	Color = "#FFC24A",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 9, Pick = "Random", Seal = true } },
	Object = {
		Kind = "HeavenChain",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("BlackWave", "Flood", "Black Wave", {
	Hits = "Board",
	Color = "#63E0B4",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 5 } },
})
A("DrownedLantern", "Flood", "Drowned Lantern", {
	Hits = "Board",
	Color = "#63E0B4",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slow", Dice = 5, Mul = 0.5, Seconds = 8, Pick = "Random", Seal = true } },
	Object = {
		Kind = "DrownedLantern",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 5,
		Seconds = 8,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("KeyTurn", "Flood", "Seventh Key", {
	Hits = "Board",
	Color = "#C9F4F2",
	CastAt = 1.3,
	ClipSeconds = 2.1,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 5 } },
})
A("AshWings", "Flood", "Ash Owls", {
	Hits = "Board",
	Color = "#B9C8CC",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 5, Pick = "Random" } },
})
A("GateLock", "Flood", "Seven Gates", {
	Hits = "Board",
	Color = "#6FE8F2",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 9, Pick = "Random", Seal = true } },
	Object = {
		Kind = "GateLock",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
-- King Gilga and Ashtara, drowned: they fight the barge itself.
A("SunkenWall", "Flood", "Silver Chains", {
	Hits = "Board",
	Color = "#9A8AD0",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 5 } },
})
A("TarAxe", "Flood", "Drowned Armory", {
	Hits = "Board",
	Color = "#4FE8AE",
	CastAt = 1.3,
	ClipSeconds = 2.1,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 3, Taint = true } },
})
A("SunkenGate", "Flood", "Sunken Vault", {
	Hits = "Board",
	Color = "#9A8AD0",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Silence", Dice = 3, Seconds = 10, Pick = "Random", Seal = true } },
	Object = {
		Kind = "SunkenGate",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 10,
		Leak = 2.5,
		OnBreak = {
			{ Op = "Cleanse" },
			{ Op = "BossHit", Pct = 0.03 },
			{ Op = "Sp", Amount = 10 },
			{ Op = "Bail", Share = 0.25 },
		},
	},
})
A("Undertow", "Flood", "Undertow", {
	Hits = "Board",
	Color = "#C4567A",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 4 }, { Op = "Swap", Pairs = 2 } },
})
A("DrownedStars", "Flood", "Drowned Stars", {
	Hits = "Board",
	Color = "#4FE8AE",
	CastAt = 1.3,
	ClipSeconds = 2.1,
	Ops = { { Op = "Mark", Dice = 4, Delay = 6, Pips = 1, Pick = "Random", Taint = true } }, -- a clean die is tainted instead
	Object = {
		Kind = "DrownedStars",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("PaleStar", "Flood", "Pale Star", {
	Hits = "Boss",
	Color = "#4FE8AE",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Ward", Self = true, Bind = true, Mul = 0.4, Seconds = 9 } },
	Object = {
		Kind = "PaleStar",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 9,
		Plug = true,
		KeepAfterBossDeath = false,
		OnBreak = {
			{ Op = "Stun", Seconds = 2 },
			{ Op = "BossHit", Pct = 0.03 },
			{ Op = "Sp", Amount = 10 },
			{ Op = "Bail", Share = 0.2 },
		},
	},
})
A("Rampart", "Uruk", "Golden Chains", {
	Hits = "Board",
	Color = "#FFC02E",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 5 } },
})
A("CedarAxe", "Uruk", "Royal Armory", {
	Hits = "Board",
	Color = "#FFD98A",
	CastAt = 1.3,
	ClipSeconds = 2.1,
	Ops = { { Op = "Slash", Line = "Col", Seconds = 5 } },
})
A("CityGate", "Uruk", "Royal Vault", {
	Hits = "Board",
	Color = "#E0303C",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Silence", Dice = 4, Seconds = 9, Pick = "Random", Seal = true } },
	Object = {
		Kind = "CityGate",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 9,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("VeilDance", "Uruk", "Veil Dance", {
	Hits = "Board",
	Color = "#F27C8D",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 4 }, { Op = "Swap", Pairs = 2 } },
})
A("FallingStars", "Uruk", "Falling Stars", {
	Hits = "Board",
	Color = "#FFC24A",
	CastAt = 1.3,
	ClipSeconds = 2.1,
	Ops = { { Op = "Mark", Dice = 3, Delay = 6, Pips = 1, Pick = "Random" } },
	Object = {
		Kind = "FallingStars",
		Mode = "Persist",
		Anchor = "Cell",
		Hits = 3,
		Seconds = 6,
		OnBreak = { { Op = "Cleanse" }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("MorningStar", "Uruk", "Morning Star", {
	Hits = "Boss",
	Color = "#FFE08A",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Ward", Self = true, Bind = true, Mul = 0.4, Seconds = 9 } }, -- she takes 60% less while the star burns
	Object = {
		Kind = "MorningStar",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 9,
		KeepAfterBossDeath = false,
		OnBreak = { { Op = "Stun", Seconds = 2 }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})
A("TwinFists", "Uruk", "Twin Fists", {
	Hits = "Board",
	Color = "#C9694A",
	CastAt = 1.4,
	ClipSeconds = 2.2,
	Ops = { { Op = "Slash", Line = "Row", Seconds = 4 }, { Op = "Slash", Line = "Col", Seconds = 4 } },
})
A("WildHerd", "Uruk", "Wild Herd", {
	Hits = "Board",
	Color = "#9BE04A",
	CastAt = 1.3,
	ClipSeconds = 2.1,
	Ops = {
		{ Op = "Slow", Dice = 5, Mul = 0.4, Seconds = 6, Pick = "Random" },
		{ Op = "Haste", Mul = 1.3, Seconds = 6, Radius = 60 },
	},
})
A("WakingMountain", "Uruk", "Waking Mountain", {
	Hits = "Lane",
	Color = "#F3D2AC",
	CastAt = 1.5,
	ClipSeconds = 2.3,
	Ops = { { Op = "Ward", Bind = true, Mul = 0.5, Seconds = 9, Radius = 60 } }, -- he and everybody on the roads take half while the hill sits
	Object = {
		Kind = "WakingMountain",
		Mode = "Persist",
		Anchor = "Socket",
		Hits = 6,
		Seconds = 9,
		KeepAfterBossDeath = false,
		OnBreak = { { Op = "Stun", Seconds = 2 }, { Op = "BossHit", Pct = 0.03 }, { Op = "Sp", Amount = 10 } },
	},
})

-- World 2's three themed kits use distinct IDs, leaving the legacy abilities
-- available to old variants and other worlds.
for _, module in
	{
		script.Parent.CrescentLordAbilities,
		script.Parent.MeridianFistAbilities,
		script.Parent.LotusOracleAbilities,
	}
do
	for _, entry in require(module) do
		A(entry[1], entry[2], entry[3], entry[4])
	end
end

Lib.Abilities = freezeDeep(abilities)

return table.freeze(Lib)
