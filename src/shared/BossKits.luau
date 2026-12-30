-- Boss KITS: which abilities a boss uses, as DATA (docs/BOSS_ABILITY_AUTHORING.md). A kit lists ability ids from Shared/BossAbilityLib in
-- phases; Assign says which kit each boss variant of each world runs, so a boss LOOK (Worlds.luau) can be paired with any ability set
-- by editing one line here. Pure data and pure resolution, shared by the server scheduler (Rules/BossAbilities), the specs and the client.
--
-- Kit:  First / Interval  seconds to the first cast, then cast to cast (a phase may override Interval)
--       DuelSpan          Duel only: seconds of boss life that span the phases (phases follow the clock there, not HP, so both
--                         lanes always get the same abilities at the same time; Solo / Co-op follow HP lost)
--       Phases            { From = progress 0..1 (0 = full HP), Abilities = {ids cast in this order, then again}, Interval = n? }
--       Overrides         [abilityId] = partial table deep-merged over the library entry, e.g. { Ops = { [1] = { Hits = 5 } } }
local Lib = require(script.Parent.BossAbilityLib)

local Kits = {}

local function kit(first: number, interval: number, phases: { any }, overrides: any?, duelSpan: number?)
	return {
		First = first,
		Interval = interval,
		DuelSpan = duelSpan or 50,
		Phases = phases,
		Overrides = overrides or {},
	}
end

Kits.Kits = {
	-- World 1. Phase 1 is the boss's signature (the migrated legacy ability), later phases add the rest.
	RiftWarden = kit(3, 14, {
		{ From = 0, Abilities = { "PortalSummon" } },
		{ From = 0.34, Abilities = { "PortalSummon", "KnightMuster", "GateBulwark" } },
		{ From = 0.67, Abilities = { "PortalSummon", "RiftSlam", "KnightMuster", "GateBulwark" }, Interval = 11 },
	}),
	FrostMatriarch = kit(3, 16, {
		{ From = 0, Abilities = { "HammerLock" } },
		{ From = 0.34, Abilities = { "HammerLock", "FrostSeal", "IceShards" } },
		{ From = 0.67, Abilities = { "FrostSeal", "WinterGuard", "HammerLock", "IceShards" }, Interval = 13 },
	}),
	OrcWarlord = kit(3, 12, {
		{ From = 0, Abilities = { "DiceShuffle" } },
		{ From = 0.34, Abilities = { "DiceShuffle", "WarBanner", "AxeCleave" } },
		{ From = 0.67, Abilities = { "AntSwarm", "WarBanner", "DiceShuffle", "AxeCleave" }, Interval = 10 },
	}),
	-- Crimson Knight (World 1's third boss, ability variant CourtJester): a duellist. Blade rush strikes a whole row and armoured knights
	-- (ops Dive / Slash / Summon), then a parry stance that answers blows with board stuns (Ward + Reflect), then a vow mark on the
	-- strongest die (Mark) and a fury (Haste / Shield).
	CrimsonKnight = kit(3, 12, {
		{ From = 0, Abilities = { "BladeRush", "ShadowRanks" } },
		{ From = 0.34, Abilities = { "ParryStance", "BladeRush", "ShadowRanks" } },
		{ From = 0.67, Abilities = { "VowMark", "ParryStance", "BladeRush", "CrimsonFury" }, Interval = 10 },
	}),
	-- King Ant (World 1's first boss, ability variant GoblinKing; the ant king): an attrition swarm. Gales and a hatching brood sac (Swap /
	-- Silence / Summon), then a regrowth chrysalis (Regen) and an updraft that makes the lane untouchable (Ward), then it devours its own
	-- brood (Consume) and frenzies (the Rift Warden kit above stays defined but unassigned).
	HiveSovereign = kit(3, 12, {
		{ From = 0, Abilities = { "WingGale", "BroodSac" } },
		{ From = 0.34, Abilities = { "Chrysalis", "Updraft", "BroodSac" } },
		{ From = 0.67, Abilities = { "HiveFrenzy", "BroodSac", "Devour", "Updraft", "Chrysalis" }, Interval = 10 },
	}),
	-- Mage Orc (World 1's second boss, ability variant CursedKing; the high-orc shaman): a spellcaster that bends the board. A gravity hymn
	-- slows dice (Slow) with raiders, then falling meteors that mark cells (Mark) and a war chant that armours the lane (Ward), then both
	-- together with a barrier (the Frost Matriarch kit above stays defined but unassigned).
	HexWarlord = kit(3, 12, {
		{ From = 0, Abilities = { "GravityHymn", "RaiderCall" } },
		{ From = 0.34, Abilities = { "HellfireMeteor", "WarChant", "RaiderCall" } },
		{ From = 0.67, Abilities = { "WarChant", "HellfireMeteor", "HexBarrier", "GravityHymn" }, Interval = 10 },
	}),
	-- World 2
	RibbonQueen = kit(3, 16, {
		{ From = 0, Abilities = { "GlacialArmor" } },
		{ From = 0.34, Abilities = { "GlacialArmor", "RibbonBind", "SashWhirl" } },
		{ From = 0.67, Abilities = { "RibbonBind", "Encore", "SashWhirl", "GlacialArmor" }, Interval = 13 },
	}),
	DrumDemon = kit(3, 16, {
		{ From = 0, Abilities = { "WhiteoutPillars" } },
		{ From = 0.34, Abilities = { "WhiteoutPillars", "DrumRoll", "OffBeat" } },
		{ From = 0.67, Abilities = { "ThunderBeat", "DrumRoll", "WhiteoutPillars", "OffBeat" }, Interval = 13 },
	}),
	SilkMatriarch = kit(3, 16, {
		{ From = 0, Abilities = { "WhiteoutDive" } },
		{ From = 0.34, Abilities = { "WhiteoutDive", "WebTrap", "Spiderlings" } },
		{ From = 0.67, Abilities = { "WebTrap", "CocoonWeave", "Spiderlings", "WhiteoutDive" }, Interval = 13 },
	}),
	-- World 2's new kits keep separate IDs from the older W2 and W4 variants.
	CrescentReaper = kit(3, 12, {
		{ From = 0, Abilities = { "TwinReap", "VenomBloom" } },
		{ From = 0.34, Abilities = { "ReapingGuard", "VenomBloom", "TwinReap" } },
		{ From = 0.67, Abilities = { "CrimsonGyre", "VenomBloom", "TwinReap", "ReapingGuard" }, Interval = 10 },
	}),
	MeridianFist = kit(3, 14, {
		{ From = 0, Abilities = { "MeridianCompass", "SkyHammer" } },
		{ From = 0.34, Abilities = { "PulseStep", "SkyHammer", "MeridianCompass" } },
		{ From = 0.67, Abilities = { "FaultlineKick", "PulseStep", "SkyHammer", "MeridianCompass" }, Interval = 11 },
	}),
	LotusOracle = kit(3, 14, {
		{ From = 0, Abilities = { "FrostFans", "FrozenLotus" } },
		{ From = 0.34, Abilities = { "RimeNeedles", "WinterMirror", "FrostFans" } },
		{
			From = 0.67,
			Abilities = { "PaleGarden", "FrozenLotus", "WinterMirror", "RimeNeedles", "FrostFans" },
			Interval = 11,
		},
	}),
	-- World 3
	-- Highway Hag (W3B1): she sprints the road and ties dice up in her hair, then collects a burning toll, then howls a tunnel open.
	HighwayHag = kit(3, 13, {
		{ From = 0, Abilities = { "HighwayDash", "HairSnare" } },
		{ From = 0.34, Abilities = { "EmberToll", "HighwayDash", "HairSnare" } },
		{ From = 0.67, Abilities = { "TunnelHowl", "HairSnare", "EmberToll", "HighwayDash" }, Interval = 11 },
	}),
	-- Crimson Acrobat (W3B2): ribbons cut a column, she vaults ahead, hides dice in her hat, then drops the curtain on the whole board.
	CrimsonAcrobat = kit(3, 13, {
		{ From = 0, Abilities = { "CrimsonPirouette", "TrapezeVault" } },
		{ From = 0.34, Abilities = { "HatTrick", "CrimsonPirouette", "TrapezeVault" } },
		{ From = 0.67, Abilities = { "GrandFinale", "HatTrick", "CrimsonPirouette", "TrapezeVault" }, Interval = 11 },
	}),
	-- Void Seer (W3B3): a palm strike silences a row, he steps through his echoes, writes a fate on dice, then opens a black hole.
	VoidSeer = kit(3, 13, {
		{ From = 0, Abilities = { "VoidPalm", "EchoStep" } },
		{ From = 0.34, Abilities = { "FateSpiral", "VoidPalm", "EchoStep" } },
		{ From = 0.67, Abilities = { "Singularity", "FateSpiral", "VoidPalm", "EchoStep" }, Interval = 11 },
	}),
	-- World 4
	-- Abyssal Tide (W4B1): waves run down a row and he calls his shoal, then shuts dice in a clam, then raises his own shore.
	AbyssalTide = kit(3, 13, {
		{ From = 0, Abilities = { "TidalSurge", "ShoalStorm" } },
		{ From = 0.34, Abilities = { "PearlShell", "TidalSurge", "ShoalStorm" } },
		{ From = 0.67, Abilities = { "DrownedShore", "PearlShell", "TidalSurge", "ShoalStorm" }, Interval = 11 },
	}),
	-- Briar Sentinel (W4B2): roots tie dice down and thorn balls fall on a column, then buds drink from dice, then the lotus on his arm fires.
	BriarSentinel = kit(3, 13, {
		{ From = 0, Abilities = { "RootLash", "ThornOrbs" } },
		{ From = 0.34, Abilities = { "LeechBuds", "RootLash", "ThornOrbs" } },
		{ From = 0.67, Abilities = { "LotusCannon", "LeechBuds", "RootLash", "ThornOrbs" }, Interval = 11 },
	}),
	-- Seam Shifter (W4B3): he twists dice into each other and surges ahead as clay, then sews dice up in an idol, then sheds his skin.
	SeamShifter = kit(3, 13, {
		{ From = 0, Abilities = { "SoulTwist", "SoulSurge" } },
		{ From = 0.34, Abilities = { "StitchedIdol", "SoulTwist", "SoulSurge" } },
		{ From = 0.67, Abilities = { "TrueForm", "StitchedIdol", "SoulTwist", "SoulSurge" }, Interval = 11 },
	}),
	-- Hex Emperor (RB1, the raid boss, variant HexEmperor): cuts a row and a column, weighs dice, looses a fire arrow, then opens his shrine.
	HexEmperor = kit(3, 13, {
		{ From = 0, Abilities = { "SeveringLine", "WeighingCut" } },
		{ From = 0.34, Abilities = { "CinderArrow", "SeveringLine", "WeighingCut" } },
		{ From = 0.67, Abilities = { "BoneShrine", "CinderArrow", "SeveringLine", "WeighingCut" }, Interval = 11 },
	}),
	-- Raid "The Culling" (RB2-RB4): RaidFight runs their attacks; these phases only serve a boss that walks a lane.
	HighRoller = kit(3, 13, {
		{ From = 0, Abilities = { "ReelDrop", "TokenRain" } },
		{ From = 0.34, Abilities = { "LuckyDoors", "ReelDrop", "TokenRain" } },
		{ From = 0.67, Abilities = { "JackpotPunch", "LuckyDoors", "ReelDrop", "TokenRain" }, Interval = 11 },
	}),
	GrandMagistrate = kit(3, 13, {
		{ From = 0, Abilities = { "GavelFall", "VerdictSeal" } },
		{ From = 0.34, Abilities = { "IronDock", "GavelFall", "VerdictSeal" } },
		{ From = 0.67, Abilities = { "ScalesOfLaw", "IronDock", "GavelFall", "VerdictSeal" }, Interval = 11 },
	}),
	StormSovereign = kit(3, 13, {
		{ From = 0, Abilities = { "SkySpear", "ChargeMarks" } },
		{ From = 0.34, Abilities = { "StormAnchor", "SkySpear", "ChargeMarks" } },
		{ From = 0.67, Abilities = { "ThunderBeast", "StormAnchor", "SkySpear", "ChargeMarks" }, Interval = 11 },
	}),
	-- Legends of Uruk (RB5-RB9): as above.
	CedarKeeper = kit(3, 13, {
		{ From = 0, Abilities = { "CedarFist" } },
		{ From = 0.5, Abilities = { "SapHeart", "CedarFist" }, Interval = 11 },
	}),
	ScorpionGuard = kit(3, 13, {
		{ From = 0, Abilities = { "TwinSting" } },
		{ From = 0.5, Abilities = { "VenomSac", "TwinSting" }, Interval = 11 },
	}),
	HeavenBull = kit(3, 13, {
		{ From = 0, Abilities = { "HoofQuake" } },
		{ From = 0.34, Abilities = { "StarFall", "HoofQuake" } },
		{ From = 0.67, Abilities = { "HeavenChain", "StarFall", "HoofQuake" }, Interval = 11 },
	}),
	BlackFerryman = kit(3, 13, {
		{ From = 0, Abilities = { "BlackWave" } },
		{ From = 0.5, Abilities = { "DrownedLantern", "BlackWave" }, Interval = 11 },
	}),
	Ereshkigal = kit(3, 13, {
		{ From = 0, Abilities = { "KeyTurn" } },
		{ From = 0.34, Abilities = { "AshWings", "KeyTurn" } },
		{ From = 0.67, Abilities = { "GateLock", "AshWings", "KeyTurn" }, Interval = 11 },
	}),
	Gilgamesh = kit(3, 13, {
		{ From = 0, Abilities = { "Rampart" } },
		{ From = 0.34, Abilities = { "CedarAxe", "Rampart" } },
		{ From = 0.67, Abilities = { "CityGate", "CedarAxe", "Rampart" }, Interval = 11 },
	}),
	Ishtar = kit(3, 13, {
		{ From = 0, Abilities = { "VeilDance" } },
		{ From = 0.34, Abilities = { "FallingStars", "VeilDance" } },
		{ From = 0.67, Abilities = { "MorningStar", "FallingStars", "VeilDance" }, Interval = 11 },
	}),
	GilgameshDrowned = kit(3, 13, {
		{ From = 0, Abilities = { "SunkenWall" } },
		{ From = 0.34, Abilities = { "TarAxe", "SunkenWall" } },
		{ From = 0.67, Abilities = { "SunkenGate", "TarAxe", "SunkenWall" }, Interval = 11 },
	}),
	IshtarDrowned = kit(3, 13, {
		{ From = 0, Abilities = { "Undertow" } },
		{ From = 0.34, Abilities = { "DrownedStars", "Undertow" } },
		{ From = 0.67, Abilities = { "PaleStar", "DrownedStars", "Undertow" }, Interval = 11 },
	}),
	Enkidu = kit(3, 13, {
		{ From = 0, Abilities = { "TwinFists" } },
		{ From = 0.34, Abilities = { "WildHerd", "TwinFists" } },
		{ From = 0.67, Abilities = { "WakingMountain", "WildHerd", "TwinFists" }, Interval = 11 },
	}),
}

-- [world][boss variant id (Bosses.ByWorld)] = kit name. W3 / W4 reuse the six variant ids (and so their walk, portrait and model keys)
-- but run their own kits; the look of a variant is Worlds.luau's `Ability` field, so pairing a look with another set is a one-line edit here.
Kits.Assign = {
	[1] = {
		GoblinKing = "HiveSovereign",
		CursedKing = "HexWarlord",
		CourtJester = "CrimsonKnight",
		HexEmperor = "HexEmperor",
		HighRoller = "HighRoller",
		GrandMagistrate = "GrandMagistrate",
		StormSovereign = "StormSovereign",
		CedarKeeper = "CedarKeeper",
		ScorpionGuard = "ScorpionGuard",
		HeavenBull = "HeavenBull",
		BlackFerryman = "BlackFerryman",
		Ereshkigal = "Ereshkigal",
		Gilgamesh = "Gilgamesh",
		Ishtar = "Ishtar",
		Enkidu = "Enkidu",
		GilgameshDrowned = "GilgameshDrowned",
		IshtarDrowned = "IshtarDrowned",
	}, -- from HexEmperor on = raid bosses (never rolled); RiftWarden, FrostMatriarch, OrcWarlord (retired World 1 kits) stay defined
	[2] = { AvalancheKing = "CrescentReaper", BlizzardShaman = "MeridianFist", IceDragon = "LotusOracle" },
	[3] = { GoblinKing = "HighwayHag", CursedKing = "CrimsonAcrobat", CourtJester = "VoidSeer" },
	[4] = { AvalancheKing = "AbyssalTide", BlizzardShaman = "BriarSentinel", IceDragon = "SeamShifter" },
}

local function deepMerge(base: any, over: any): any
	local out = table.clone(base)
	for k, v in over do
		local b = out[k]
		out[k] = if type(v) == "table" and type(b) == "table" then deepMerge(b, v) else v
	end
	return out
end

local resolved: { [string]: { [string]: any } } = {}

-- The kit name of a boss variant in a world, or nil.
function Kits.KitOf(world: number?, variant: string): string?
	local byWorld = Kits.Assign[world or 1]
	return if byWorld then byWorld[variant] else nil
end

-- One ability of a kit with the kit's overrides applied (cached, never mutated). nil for an unknown kit or ability.
function Kits.Ability(kitName: string, abilityId: string): any?
	local cache = resolved[kitName]
	if cache == nil then
		cache = {}
		resolved[kitName] = cache
	end
	local hit = cache[abilityId]
	if hit == nil then
		local base = Lib.Abilities[abilityId]
		local k = Kits.Kits[kitName]
		if base == nil or k == nil then
			return nil
		end
		local over = k.Overrides[abilityId]
		hit = if over then deepMerge(base, over) else base
		hit = if over then table.freeze(hit) else hit
		cache[abilityId] = hit
	end
	return hit
end

-- Drops the resolved-ability cache (after editing Overrides at runtime; the specs do).
function Kits.Flush()
	table.clear(resolved)
end

-- The ability a kit's phase list runs at `progress` (0 = full HP .. 1) as its n-th cast in that phase (n counts from 0).
-- Returns the phase index, the ability id and the phase's interval.
function Kits.Pick(kitName: string, progress: number, cast: number): (number, string, number)
	local k = Kits.Kits[kitName]
	local index = 1
	for i, phase in k.Phases do
		if progress >= phase.From then
			index = i
		end
	end
	local phase = k.Phases[index]
	return index, phase.Abilities[cast % #phase.Abilities + 1], phase.Interval or k.Interval
end

-- Every problem of the data as a list of strings (empty = valid). The spec asserts it is empty.
function Kits.Validate(): { string }
	local errors: { string } = {}
	local function bad(msg: string)
		table.insert(errors, msg)
	end
	local ops = {}
	for _, name in Lib.OpNames do
		ops[name] = true
	end
	local function checkOps(where: string, list: any)
		if type(list) ~= "table" or #list == 0 then
			return bad(where .. ": no ops")
		end
		for i, op in list do
			if type(op) ~= "table" or not ops[op.Op] then
				bad(`{where}: op {i} unknown`)
			end
		end
	end
	for id, a in Lib.Abilities do
		checkOps(id, a.Ops)
		if a.Marks == nil or a.Marks.Windup == nil or a.Marks.Cast == nil then
			bad(id .. ": missing marks")
		end
		if not (a.CastAt > 0 and a.ClipSeconds >= a.CastAt) then
			bad(id .. ": bad telegraph")
		end
		local o = a.Object
		if o then
			if
				not table.find(Lib.ObjectModes, o.Mode)
				or not table.find(Lib.ObjectAnchors, o.Anchor)
				or not (o.Hits >= 1)
			then
				bad(id .. ": bad object")
			end
			if o.Mode == "Persist" and not (o.Seconds and o.Seconds > 0) then
				bad(id .. ": Persist object needs Seconds")
			end
			if o.Mode == "Cancel" and not (a.CastAt >= 2) then
				bad(id .. ": a Cancel object needs CastAt >= 2 s to be breakable")
			end
			if type(o.KeepAfterBossDeath) ~= "boolean" or (o.Mode == "Cancel" and o.KeepAfterBossDeath) then
				bad(id .. ": KeepAfterBossDeath must be a boolean, and false for a Cancel object")
			end
			if o.Mode == "Persist" and o.Anchor == "Cell" then
				local seals = false
				for _, op in a.Ops do
					seals = seals or ((op.Op == "Silence" or op.Op == "Slow") and op.Seal == true) or op.Op == "Mark"
				end
				if not seals then
					bad(id .. ": a Cell object needs a sealing Silence / Slow or a Mark op")
				end
			end
			checkOps(id .. ".OnBreak", o.OnBreak or { { Op = "Cleanse" } })
			if o.OnExpire then
				checkOps(id .. ".OnExpire", o.OnExpire)
			end
		end
	end
	for name, k in Kits.Kits do
		if #k.Phases == 0 or k.Phases[1].From ~= 0 then
			bad(name .. ": phase 1 must start at 0")
		end
		local last = -1
		for i, phase in k.Phases do
			if phase.From <= last and i > 1 then
				bad(`{name}: phases must ascend`)
			end
			last = phase.From
			if #phase.Abilities == 0 then
				bad(`{name}: phase {i} empty`)
			end
			for _, id in phase.Abilities do
				if Lib.Abilities[id] == nil then
					bad(`{name}: unknown ability {id}`)
				end
			end
		end
		for id in k.Overrides do
			if Lib.Abilities[id] == nil then
				bad(`{name}: override of unknown ability {id}`)
			end
		end
	end
	for world, byVariant in Kits.Assign do
		for variant, name in byVariant do
			if Kits.Kits[name] == nil then
				bad(`world {world} {variant}: unknown kit {name}`)
			end
		end
	end
	return errors
end

return Kits
