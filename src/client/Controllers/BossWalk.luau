--!strict
-- Boss walk cycles baked from Assets/Models/Enemies/Boss/<Boss>/anim/walk.json (see tools/gen_boss_walk.py).
-- Pure lookup: Pose returns Motor6D.Transform per joint for a phase 0..1 (Motor6D C1 = identity, C0 from rig.json),
-- Stride the studs of path per cycle for an arena (natural stride x the layout factor, so the feet never slide).

local Layout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Layout"))

local BossWalk = {}

export type Data = { Stride: number, Frames: number, Joints: { [string]: { number } } }

-- Variant (template name) -> its module in BossWalkData. Loaded on first use: all of them together are 1.5 MB of keyframes.
BossWalk.Modules = {
	GoblinKing = "GoblinKing",
	CursedKing = "CursedKing",
	CourtJester = "CourtJester",
	-- World 2 (Frost Peaks): the three ordinary kinds (template names SnowSlime/FrostBandit/GlacierGuard) and the bosses.
	SnowSlime = "SnowSlime",
	FrostBandit = "FrostBandit",
	GlacierGuard = "GlacierGuard",
	AvalancheKing = "AvalancheKing",
	BlizzardShaman = "BlizzardShaman",
	IceDragon = "IceDragon",
	CrescentLord = "CrescentLord",
	DrumbeatFiend = "DrumbeatFiend",
	MountainSerpent = "MountainSerpent",
	PorcelainMaw = "PorcelainMaw",
	OrbWeaver = "OrbWeaver",
	SilkRevenant = "SilkRevenant",
	TongueFiend = "TongueFiend",
	PalmGaze = "PalmGaze",
	MirrorFiend = "MirrorFiend",
	SilkCrawler = "SilkCrawler",
	Nightwing = "Nightwing",
	MillepedeDemon = "MillepedeDemon",
	-- World 1 (Rift Dungeon) skinned models (Shared.EnemyAssets): Joints are Bone names, Transform in the bone's own frame.
	Ant = "Ant",
	Orc = "Orc",
	Knight = "Knight",
	ScoutAnt = "ScoutAnt",
	Goblin = "Goblin",
	Mage = "Mage",
	QueenAnt = "QueenAnt",
	HighOrc = "HighOrc",
	HeavyKnight = "HeavyKnight",
	HighwayHag = "HighwayHag",
	CrimsonAcrobat = "CrimsonAcrobat",
	VoidSeer = "VoidSeer",
	GrinningClerk = "GrinningClerk",
	MazeInvader = "MazeInvader",
	BrassBrawler = "BrassBrawler",
	LuckyCat = "LuckyCat",
	ConeSprite = "ConeSprite",
	SignalSkitter = "SignalSkitter",
	FareCollector = "FareCollector",
	SatelliteMaw = "SatelliteMaw",
	LanternWraith = "LanternWraith",
	-- World 4 (Cursed School) and the raid boss
	GutterMaw = "GutterMaw",
	SootToad = "SootToad",
	HollowChanter = "HollowChanter",
	SwarmWisp = "SwarmWisp",
	Stalkling = "Stalkling",
	PocketHex = "PocketHex",
	MossbackGlutton = "MossbackGlutton",
	ClayHusk = "ClayHusk",
	PorcelainReaver = "PorcelainReaver",
	AbyssalTide = "AbyssalTide",
	BriarSentinel = "BriarSentinel",
	SeamShifter = "SeamShifter",
	HexEmperor = "HexEmperor",
	-- raid "The Culling"
	HighRoller = "HighRoller",
	GrandMagistrate = "GrandMagistrate",
	StormSovereign = "StormSovereign",
	TokenRunner = "TokenRunner",
	BarrierWarden = "BarrierWarden",
	-- raids "Walls of Uruk" and "The Black Flood"
	CedarKeeper = "CedarKeeper",
	ScorpionGuard = "ScorpionGuard",
	HeavenBull = "HeavenBull",
	BlackFerryman = "BlackFerryman",
	Ereshkigal = "Ereshkigal",
	Gilgamesh = "Gilgamesh",
	Ishtar = "Ishtar",
	Enkidu = "Enkidu",
	GilgameshDrowned = "Gilgamesh", -- the same skeleton
	IshtarDrowned = "Ishtar",
	Jagu = "Jagu",
	Yotta = "Yotta",
	Rikka = "Rikka",
	Jino = "Jino",
	ShadeSpear = "ShadeSpear",
	ShadeGuard = "ShadeGuard",
	ShadeGiant = "ShadeGiant",
	ClaySoldier = "ClaySoldier",
	BronzeRam = "BronzeRam",
	DrownedGuard = "DrownedGuard",
	RiverHulk = "RiverHulk",
	KingAnt = "KingAntNew",
	MageOrc = "MageOrcNew",
	CrimsonKnight = "CrimsonKnightNew",
}

BossWalk.Data = setmetatable({}, {
	__index = function(loaded, variant)
		local name = BossWalk.Modules[variant]
		local data = if name then require(script.Parent.BossWalkData[name]) else nil
		loaded[variant] = data
		return data
	end,
}) :: { [string]: Data }

-- Balance studs per animation-stud on each layout (boss speed x cycle seconds of the path, from each anim spec).
BossWalk.Factor = table.freeze({ Solo = 1.4994, Coop = 2.259, Duel = 1.708 })

function BossWalk.Has(variant: string?): boolean
	return variant ~= nil and BossWalk.Modules[variant] ~= nil
end

function BossWalk.Stride(variant: string, arena: (number | string)?): number
	return BossWalk.Data[variant].Stride * BossWalk.Factor[Layout.ArenaOf(arena)]
end

local function cframeAt(list: { number }, frame: number): CFrame
	local i = frame * 7
	return CFrame.new(list[i + 1], list[i + 2], list[i + 3], list[i + 4], list[i + 5], list[i + 6], list[i + 7])
end

-- { [joint] = CFrame } at a cycle phase (wraps); lerps between the two neighbouring baked frames.
function BossWalk.Pose(variant: string, phase: number): { [string]: CFrame }
	local data = BossWalk.Data[variant]
	local at = (phase % 1) * data.Frames
	local a = math.floor(at)
	local t = at - a
	local b = (a + 1) % data.Frames
	local poses = {}
	for name, list in data.Joints do
		local from = cframeAt(list, a)
		poses[name] = if t < 1e-4 then from else from:Lerp(cframeAt(list, b), t)
	end
	return poses
end

-- Same pose table for a one-shot clip (ability data): `frame` is clamped to the first and last baked frame, no wrap.
function BossWalk.PoseClip(
	data: { Frames: number, Joints: { [string]: { number } } },
	frame: number
): { [string]: CFrame }
	local at = math.clamp(frame, 0, data.Frames - 1)
	local a = math.floor(at)
	local t = at - a
	local b = math.min(a + 1, data.Frames - 1)
	local poses = {}
	for name, list in data.Joints do
		local from = cframeAt(list, a)
		poses[name] = if t < 1e-4 or a == b then from else from:Lerp(cframeAt(list, b), t)
	end
	return poses
end

return BossWalk
