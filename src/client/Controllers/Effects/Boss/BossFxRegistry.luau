--!strict
-- Routes boss VFX hooks to the module that owns them (Effects/Boss/<Boss>Fx), so BossFx, BossObjectFx and
-- EnemyView need one call each and a new boss adds only its lines here. A module is required on first use and then keeps its own
-- state. Every call is pcall-guarded: a failing effect never breaks the animation, the enemy loop or the snapshot handler.
-- A module implements any of: Ability(id, hook, model, rig, info), State(record, enemies), Sync(snapshot, enemies),
-- Object(record), Spawned(e, enemies), Hp(e), Killed(e), Removed(e), Clear().

local Registry = {}

-- ability id / object kind / boss look -> module name (a ModuleScript next to this one)
Registry.Abilities = table.freeze({
	WingGale = "KingAntFx",
	BroodSac = "KingAntFx",
	Chrysalis = "KingAntFx",
	Updraft = "KingAntFx",
	Devour = "KingAntFx",
	HiveFrenzy = "KingAntFx",
	GravityHymn = "MageOrcFx",
	RaiderCall = "MageOrcFx",
	HellfireMeteor = "MageOrcFx",
	WarChant = "MageOrcFx",
	HexBarrier = "MageOrcFx",
	BladeRush = "CrimsonKnightFx",
	ShadowRanks = "CrimsonKnightFx",
	ParryStance = "CrimsonKnightFx",
	VowMark = "CrimsonKnightFx",
	CrimsonFury = "CrimsonKnightFx",
	TwinReap = "CrescentLordFx",
	VenomBloom = "CrescentLordFx",
	ReapingGuard = "CrescentLordFx",
	CrimsonGyre = "CrescentLordFx",
	MeridianCompass = "MeridianFistFx",
	PulseStep = "MeridianFistFx",
	SkyHammer = "MeridianFistFx",
	FaultlineKick = "MeridianFistFx",
	FrostFans = "LotusOracleFx",
	FrozenLotus = "LotusOracleFx",
	RimeNeedles = "LotusOracleFx",
	WinterMirror = "LotusOracleFx",
	PaleGarden = "LotusOracleFx",
	HighwayDash = "HighwayHagFx",
	HairSnare = "HighwayHagFx",
	EmberToll = "HighwayHagFx",
	TunnelHowl = "HighwayHagFx",
	CrimsonPirouette = "CrimsonAcrobatFx",
	TrapezeVault = "CrimsonAcrobatFx",
	HatTrick = "CrimsonAcrobatFx",
	GrandFinale = "CrimsonAcrobatFx",
	VoidPalm = "VoidSeerFx",
	EchoStep = "VoidSeerFx",
	FateSpiral = "VoidSeerFx",
	Singularity = "VoidSeerFx",
	TidalSurge = "AbyssalTideFx",
	ShoalStorm = "AbyssalTideFx",
	PearlShell = "AbyssalTideFx",
	DrownedShore = "AbyssalTideFx",
	RootLash = "BriarSentinelFx",
	ThornOrbs = "BriarSentinelFx",
	LeechBuds = "BriarSentinelFx",
	LotusCannon = "BriarSentinelFx",
	SoulTwist = "SeamShifterFx",
	SoulSurge = "SeamShifterFx",
	StitchedIdol = "SeamShifterFx",
	TrueForm = "SeamShifterFx",
	SeveringLine = "HexEmperorFx",
	WeighingCut = "HexEmperorFx",
	CinderArrow = "HexEmperorFx",
	BoneShrine = "HexEmperorFx",
	ReelDrop = "HighRollerFx",
	TokenRain = "HighRollerFx",
	JackpotPunch = "HighRollerFx",
	LuckyDoors = "HighRollerFx",
	GavelFall = "GrandMagistrateFx",
	VerdictSeal = "GrandMagistrateFx",
	ScalesOfLaw = "GrandMagistrateFx",
	IronDock = "GrandMagistrateFx",
	SkySpear = "StormSovereignFx",
	ChargeMarks = "StormSovereignFx",
	ThunderBeast = "StormSovereignFx",
	StormAnchor = "StormSovereignFx",
	CedarFist = "CedarKeeperFx",
	SapHeart = "CedarKeeperFx",
	TwinSting = "ScorpionGuardFx",
	VenomSac = "ScorpionGuardFx",
	HoofQuake = "HeavenBullFx",
	StarFall = "HeavenBullFx",
	HeavenChain = "HeavenBullFx",
	BlackWave = "BlackFerrymanFx",
	DrownedLantern = "BlackFerrymanFx",
	KeyTurn = "EreshkigalFx",
	AshWings = "EreshkigalFx",
	GateLock = "EreshkigalFx",
	Rampart = "GilgameshFx",
	CedarAxe = "GilgameshFx",
	CityGate = "GilgameshFx",
	VeilDance = "IshtarFx",
	FallingStars = "IshtarFx",
	MorningStar = "IshtarFx",
	TwinFists = "EnkiduFx",
	WildHerd = "EnkiduFx",
	WakingMountain = "EnkiduFx",
	SunkenWall = "GilgameshDrownedFx",
	TarAxe = "GilgameshDrownedFx",
	SunkenGate = "GilgameshDrownedFx",
	Undertow = "IshtarDrownedFx",
	DrownedStars = "IshtarDrownedFx",
	PaleStar = "IshtarDrownedFx",
})
Registry.Objects = table.freeze({
	EggSac = "KingAntFx",
	Chrysalis = "KingAntFx",
	GravityRune = "MageOrcFx",
	MeteorCore = "MageOrcFx",
	RitualTotem = "MageOrcFx",
	ParrySword = "CrimsonKnightFx",
	OathSeal = "CrimsonKnightFx",
	VenomSeed = "CrescentLordFx",
	ReaperKnot = "CrescentLordFx",
	GyreHeart = "CrescentLordFx",
	MeridianSeal = "MeridianFistFx",
	PulseCore = "MeridianFistFx",
	LotusBud = "LotusOracleFx",
	NeedleCore = "LotusOracleFx",
	IceMirror = "LotusOracleFx",
	GardenHeart = "LotusOracleFx",
	HairKnot = "HighwayHagFx",
	TollLantern = "HighwayHagFx",
	SpiralCoin = "HighwayHagFx",
	PhantomHat = "CrimsonAcrobatFx",
	HexBrooch = "CrimsonAcrobatFx",
	FateEye = "VoidSeerFx",
	VoidCore = "VoidSeerFx",
	GiantClam = "AbyssalTideFx",
	TideIdol = "AbyssalTideFx",
	RootKnot = "BriarSentinelFx",
	LeechBud = "BriarSentinelFx",
	SunLotus = "BriarSentinelFx",
	SoulIdol = "SeamShifterFx",
	SoulCocoon = "SeamShifterFx",
	HexSeal = "HexEmperorFx",
	CinderCore = "HexEmperorFx",
	BoneShrine = "HexEmperorFx",
	GoldToken = "HighRollerFx",
	JackpotCore = "HighRollerFx",
	LuckyDoor = "HighRollerFx",
	WaxSeal = "GrandMagistrateFx",
	JudgeScale = "GrandMagistrateFx",
	IronDock = "GrandMagistrateFx",
	ChargeOrb = "StormSovereignFx",
	StormCore = "StormSovereignFx",
	StormStaff = "StormSovereignFx",
	SapHeart = "CedarKeeperFx",
	VenomSac = "ScorpionGuardFx",
	HeavenChain = "HeavenBullFx",
	DrownedLantern = "BlackFerrymanFx",
	GateLock = "EreshkigalFx",
	CityGate = "GilgameshFx",
	FallingStars = "IshtarFx",
	MorningStar = "IshtarFx",
	WakingMountain = "EnkiduFx",
	SunkenGate = "GilgameshDrownedFx",
	DrownedStars = "IshtarDrownedFx",
	PaleStar = "IshtarDrownedFx",
})
Registry.Bosses = table.freeze({
	W1B1 = "KingAntFx",
	W1B2 = "MageOrcFx",
	W1B3 = "CrimsonKnightFx",
	W2B1 = "CrescentLordFx",
	W2B2 = "MeridianFistFx",
	W2B3 = "LotusOracleFx",
	W3B1 = "HighwayHagFx",
	W3B2 = "CrimsonAcrobatFx",
	W3B3 = "VoidSeerFx",
	W4B1 = "AbyssalTideFx",
	W4B2 = "BriarSentinelFx",
	W4B3 = "SeamShifterFx",
	RB1 = "HexEmperorFx",
	RB2 = "HighRollerFx",
	RB3 = "GrandMagistrateFx",
	RB4 = "StormSovereignFx",
	RB5 = "CedarKeeperFx",
	RB6 = "ScorpionGuardFx",
	RB7 = "HeavenBullFx",
	RB8 = "BlackFerrymanFx",
	RB13 = "EreshkigalFx",
	RB10 = "GilgameshFx",
	RB11 = "IshtarFx",
	RB12 = "EnkiduFx",
	RB14 = "GilgameshDrownedFx",
	RB15 = "IshtarDrownedFx",
})

local loaded: { [string]: any } = {}

local function module(name: string?): any?
	if name == nil then
		return nil
	end
	local m = loaded[name]
	if m == nil then
		local ok, result = pcall(function()
			return require((script.Parent :: any)[name])
		end)
		if not ok then
			warn("[BossFxRegistry] " .. name .. " failed to load: " .. tostring(result))
			return nil
		end
		loaded[name] = result
		m = result
	end
	return m
end

local function call(m: any, fn: string, ...: any)
	local f = if m then m[fn] else nil
	if type(f) == "function" then
		local ok, err = pcall(f, ...)
		if not ok then
			warn("[BossFxRegistry] " .. fn .. " failed: " .. tostring(err))
		end
		return ok
	end
	return false
end

-- True when a module owns `info.Ability` (the caller then skips its generic placeholder).
function Registry.Ability(hook: string, model: Model, rig: any, info: any): boolean
	local name = Registry.Abilities[info.Ability]
	if name == nil then
		return false
	end
	local owner = module(name)
	if type(owner) ~= "table" or type(owner.Ability) ~= "function" then
		return false -- preserve the generic effect if this module cannot load
	end
	return call(owner, "Ability", info.Ability, hook, model, rig, info)
end

-- A Phase = "state" A record (strike / clear / reflect / ward_end ...): routed by its ability id.
function Registry.State(record: any, enemies: any): boolean
	if record.Info and record.Info.Op == "strike" then
		Registry.Sound(record.Ability, "State", record)
	end
	local name = Registry.Abilities[record.Ability]
	if name == nil then
		for _, m in loaded do -- a shared state id (GlacialArmor = a boss shield fraction): every loaded module may read it
			call(m, "AnyState", record, enemies)
		end
		return false
	end
	call(module(name), "State", record, enemies)
	return true
end

-- True when a module draws this breakable object kind.
function Registry.Object(record: any): boolean
	if record.Info then
		Registry.Sound(record.Info.Kind, "Object", record)
	end
	local name = Registry.Objects[record.Info and record.Info.Kind]
	if name == nil then
		return false
	end
	local owner = module(name)
	if type(owner) ~= "table" or type(owner.Object) ~= "function" then
		return false -- keep the generic, interactable object and counter
	end
	return call(owner, "Object", record)
end

-- The State snapshot (BossEffects: regen / ward / mark / slow): only modules already in use are asked.
function Registry.Sync(snapshot: any, enemies: any)
	for _, m in loaded do
		call(m, "Sync", snapshot, enemies)
	end
end

-- Boss lifecycle of an enemy entry `e` (EnemyView's table; e.look = the Worlds variant id).
local audio: any
function Registry.Sound(variant: string, hook: string, info: any, model: Model?)
	if audio == nil then
		local ok, provider = pcall(function()
			return require(script.Parent.Parent.CombatAudio)
		end)
		if not ok then
			warn("[BossFxRegistry] Audio unavailable: " .. tostring(provider))
		end
		audio = if ok then provider else false
	end
	call(audio, "Boss", variant, hook, info, if model then model.Name else nil)
end
local function lifecycle(hook: string, e: any, ...: any)
	call(module(Registry.Bosses[e.look]), hook, e, ...)
end

-- A cinematic may already carry the recorded boss cues on its scene track.
function Registry.Spawned(e: any, enemies: any, premixed: boolean?)
	if not premixed then
		Registry.Sound(e.variant, "Spawned", e, e.rig and e.rig.model)
	end
	lifecycle("Spawned", e, enemies)
end
function Registry.Hp(e: any)
	lifecycle("Hp", e)
end
function Registry.Killed(e: any, premixed: boolean?)
	if not premixed then
		Registry.Sound(e.variant, "Killed", e, e.rig and e.rig.model)
	end
	lifecycle("Killed", e)
end
function Registry.Removed(e: any)
	for _, m in loaded do -- every loaded module: emitters anchored on ANY enemy part must be released before the part is destroyed
		call(m, "Removed", e)
	end
end

function Registry.Clear()
	for _, m in loaded do
		call(m, "Clear")
	end
end

return Registry
