--!strict
-- The four worlds and their enemy variants (docs/WORLD_REPLACEMENT.md). Pure data and pure picks, shared by the server (which
-- variant spawns), the client (name, colour, model) and the specs. Player-facing names are originals (no licensed names).
-- World ids are the old ones: 1 = was Dice Kingdom, 2 = was Frost Peaks (saved flags "W1S1".. and BestWave2 keep their meaning);
-- 3 and 4 are new. 4 is a time-limited EVENT world, open while FeatureLocks.World4.Locked is false.
--
-- Enemy roles stay the existing kinds (Grunt = normal, Runner = fast, Brute = elite, Boss): stats are shared per role, a variant
-- is only a look. Model = the ReplicatedStorage.EnemyModels template name; every one is a TODO (the owner models them), and the
-- client falls back to the role's current model while a template is missing. Clip = the existing animation clip a new model
-- borrows until it gets its own (the role name; a boss borrows its Ability's walk).

local FeatureLocks = require(script.Parent.FeatureLocks)

local Worlds = {}

Worlds.Count = 4
-- Maps that belong to no world: [map] = its place name (ReplicatedStorage.Maps.World<map>); only Config/Raids names them.
Worlds.RaidMaps = table.freeze({ [5] = "Shibuya", [6] = "The Culling" })
Worlds.Roles = table.freeze({ "Grunt", "Runner", "Brute", "Boss" })

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local function variant(
	id: string,
	role: string,
	name: string,
	model: string,
	color: string,
	scale: number?,
	ability: string?
)
	return table.freeze({
		Id = id,
		Role = role,
		Name = name,
		Model = model, -- TODO art: EnemyModels template (missing = the role's current model)
		Color = hex(color), -- health bar / cube fallback colour
		Scale = scale or 1, -- optional fine-tune multiplier on the role's target height (Worlds.ScaleFor); 1 = exactly the role size
		Tint = nil :: Color3?, -- optional model tint (none yet)
		Ability = ability, -- bosses: the Bosses.Info variant id (HUD, walk, roll); its ability set is BossKits.Assign[world][variant]
	})
end

local function world(fields)
	local byRole: { [string]: { any } } = {}
	local byId = {}
	for _, v in fields.Variants do
		byRole[v.Role] = byRole[v.Role] or {}
		table.insert(byRole[v.Role], v)
		byId[v.Id] = v
	end
	local bossLook = {}
	for _, v in byRole.Boss do
		bossLook[v.Ability] = v.Id
	end
	for _, v in fields.Raid or {} do -- raid enemies have a look here but are never rolled or listed
		byId[v.Id] = v
		if v.Ability then
			bossLook[v.Ability] = v.Id
		end
	end
	for _, list in byRole do
		table.freeze(list)
	end
	fields.ByRole, fields.ById, fields.BossLook = table.freeze(byRole), table.freeze(byId), table.freeze(bossLook)
	return table.freeze(fields)
end

-- Boss variants per world (Bosses.ByWorld mirrors this). WHICH ABILITIES a boss runs is data in Shared/BossKits.Assign[world][variant]
-- (kit = phases of Shared/BossAbilityLib ids): a look's `Ability` field below is the rolled variant id, so re-pairing a look with another
-- ability set is one line there. World 3 / 4 reuse the variant ids (walk, portrait) of World 1 / 2 with their own kits.
local W1_BOSS = table.freeze({ "GoblinKing", "CursedKing", "CourtJester" })
local W2_BOSS = table.freeze({ "AvalancheKing", "BlizzardShaman", "IceDragon" })
Worlds.BossPool = table.freeze({ W1_BOSS, W2_BOSS, W1_BOSS, W2_BOSS })

Worlds.Info = table.freeze({
	world({
		Id = 1,
		Key = "RiftDungeon",
		Name = "Rift Dungeon",
		Legacy = "Dice Kingdom",
		Intro = "Seal the rift before the Sovereign rises.",
		Palette = table.freeze({ Primary = hex("#2A1B4D"), Secondary = hex("#0B0A14"), Accent = hex("#27D6FF") }),
		Icon = "BannerDice", -- TODO art: a Rift Dungeon banner (existing Play banner as a placeholder)
		Map = 1, -- Layout world whose routes and map it uses
		Variants = {
			variant("W1N1", "Grunt", "Rift Ant", "Ant", "#7B4FD6", 0.9),
			variant("W1N2", "Grunt", "Orc", "Orc", "#3A2A6B", 2),
			variant("W1N3", "Grunt", "Rift Knight", "Knight", "#6A55A8", 2),
			variant("W1F1", "Runner", "Scout Ant", "ScoutAnt", "#27D6FF", 0.9),
			variant("W1F2", "Runner", "Goblin", "Goblin", "#8F6BFF"),
			variant("W1F3", "Runner", "Rift Mage", "Mage", "#8F6BFF"),
			variant("W1E1", "Brute", "Queen Ant", "QueenAnt", "#4B2F8C", 0.9),
			variant("W1E2", "Brute", "High Orc", "HighOrc", "#1B1633", 2),
			variant("W1E3", "Brute", "Heavy Knight", "HeavyKnight", "#D8B35A", 2),
			variant("W1B1", "Boss", "King Ant", "KingAnt", "#3A2A33", 1, "GoblinKing"),
			variant("W1B2", "Boss", "Mage Orc", "MageOrc", "#6A2A6B", 1, "CursedKing"),
			variant("W1B3", "Boss", "Crimson Knight", "CrimsonKnight", "#8A1C2B", 1, "CourtJester"),
		},
		Raid = {
			variant("RB1", "Boss", "Hex Emperor", "HexEmperor", "#C1122B", 1, "HexEmperor"),
			variant("RB2", "Boss", "High Roller", "HighRoller", "#6B2FA0", 1, "HighRoller"),
			variant("RB3", "Boss", "Grand Magistrate", "GrandMagistrate", "#C98A1E", 1, "GrandMagistrate"),
			variant("RB4", "Boss", "Storm Sovereign", "StormSovereign", "#1FA9C9", 1, "StormSovereign"),
			variant("R2N1", "Runner", "Token Runner", "TokenRunner", "#D8B35A", 1.25),
			variant("R2E1", "Brute", "Barrier Warden", "BarrierWarden", "#7A3FC0"),
		},
	}),
	world({
		Id = 2,
		Key = "MoonlitMountain",
		Name = "Infinite Rooms",
		Legacy = "Frost Peaks",
		Intro = "Climb the lantern road to the moon shrine.",
		Palette = table.freeze({ Primary = hex("#1B2A5E"), Secondary = hex("#B3202E"), Accent = hex("#EAF0FF") }),
		Icon = "BannerFrost", -- TODO art
		Map = 2,
		Variants = {
			variant("W2N1", "Grunt", "Tongue Fiend", "TongueFiend", "#4C6B3A", 2),
			variant("W2N2", "Grunt", "Palm Gaze", "PalmGaze", "#D9DEF2", 2),
			variant("W2N3", "Grunt", "Mirror Fiend", "MirrorFiend", "#E0A040", 2),
			variant("W2F1", "Runner", "Silk Crawler", "SilkCrawler", "#6C7FD1"),
			variant("W2F2", "Runner", "Nightwing", "Nightwing", "#C23A4A"),
			variant("W2F3", "Runner", "Millepede Demon", "MillepedeDemon", "#8B315B"),
			variant("W2E1", "Brute", "Porcelain Maw", "PorcelainMaw", "#B3202E", 2),
			variant("W2E2", "Brute", "Orb Weaver", "OrbWeaver", "#3C4A8C", 2),
			variant("W2E3", "Brute", "Silk Revenant", "SilkRevenant", "#3C4A8C", 2),
			variant("W2B1", "Boss", "Scythe Demon", "CrescentLord", "#2A3A7A", 1, "AvalancheKing"),
			variant("W2B2", "Boss", "Fist Demon", "DrumbeatFiend", "#8C1F2B", 1, "BlizzardShaman"),
			variant("W2B3", "Boss", "Rainbow Demon", "MountainSerpent", "#2F6B5A", 1, "IceDragon"),
		},
	}),
	world({
		Id = 3,
		Key = "SpiralTown",
		Name = "Spiral Town",
		Legacy = nil,
		Intro = "Something strange hums under the town tonight.",
		Palette = table.freeze({ Primary = hex("#0F4C5C"), Secondary = hex("#E0359A"), Accent = hex("#FF9A3C") }),
		Icon = "BannerMagma",
		Map = 3,
		Variants = {
			variant("W3N1", "Grunt", "Grinning Clerk", "GrinningClerk", "#6FB6CC", 1.25),
			variant("W3N2", "Grunt", "Maze Invader", "MazeInvader", "#7FD0DE", 1.25),
			variant("W3N3", "Grunt", "Brass Brawler", "BrassBrawler", "#E3A626", 1.25),
			variant("W3F1", "Runner", "Lucky Cat", "LuckyCat", "#F0E6E8"),
			variant("W3F2", "Runner", "Cone Sprite", "ConeSprite", "#9A94EE"),
			variant("W3F3", "Runner", "Signal Skitter", "SignalSkitter", "#E0483F"),
			variant("W3E1", "Brute", "Fare Collector", "FareCollector", "#215055"),
			variant("W3E2", "Brute", "Satellite Maw", "SatelliteMaw", "#3D3BB4"),
			variant("W3E3", "Brute", "Lantern Wraith", "LanternWraith", "#5A3A96"),
			variant("W3B1", "Boss", "Highway Hag", "HighwayHag", "#B3283C", 1, "GoblinKing"),
			variant("W3B2", "Boss", "Crimson Acrobat", "CrimsonAcrobat", "#B5185E", 1, "CursedKing"),
			variant("W3B3", "Boss", "Void Seer", "VoidSeer", "#7B3FE0", 1, "CourtJester"),
		},
	}),
	world({
		Id = 4,
		Key = "CursedSchool",
		Name = "Cursed School",
		Legacy = nil,
		Intro = "The barrier is failing. Hold the school.",
		Event = true, -- time-limited: FeatureLocks.World4 (Locked = true = admins only)
		Palette = table.freeze({ Primary = hex("#0A0A12"), Secondary = hex("#C1121F"), Accent = hex("#2D7BFF") }),
		Icon = "BannerSchool",
		Map = 4,
		Variants = {
			variant("W4N1", "Grunt", "Gutter Maw", "GutterMaw", "#3C8484", 1.25),
			variant("W4N2", "Grunt", "Soot Toad", "SootToad", "#846C84", 1.25),
			variant("W4N3", "Grunt", "Hollow Chanter", "HollowChanter", "#B49CC8", 1.25),
			variant("W4F1", "Runner", "Swarm Wisp", "SwarmWisp", "#9C5478"),
			variant("W4F2", "Runner", "Stalkling", "Stalkling", "#4C5478"),
			variant("W4F3", "Runner", "Pocket Hex", "PocketHex", "#CC9C54"),
			variant("W4E1", "Brute", "Mossback Glutton", "MossbackGlutton", "#7A4444"),
			variant("W4E2", "Brute", "Clay Husk", "ClayHusk", "#CC8C70"),
			variant("W4E3", "Brute", "Porcelain Reaver", "PorcelainReaver", "#CCB4DC"),
			variant("W4B1", "Boss", "Abyssal Tide", "AbyssalTide", "#B43C54", 1, "AvalancheKing"),
			variant("W4B2", "Boss", "Briar Sentinel", "BriarSentinel", "#8C8494", 1, "BlizzardShaman"),
			variant("W4B3", "Boss", "Seam Shifter", "SeamShifter", "#6C84B4", 1, "IceDragon"),
		},
	}),
})

-- Every variant by id across the four worlds (ids are unique): the client looks a record's Look up here.
Worlds.Looks = (function()
	local all = {}
	for _, w in Worlds.Info do
		for id, v in w.ById do
			all[id] = v
		end
	end
	return table.freeze(all)
end)()

-- Target on-screen height in studs per role (a board cell is 6 studs; bosses are 52: much bigger than elites, they may overlap neighbouring lanes). A variant whose own model is loaded is scaled to exactly this
-- (times its optional fine-tune Scale), whatever the model's native size, so fast < normal < elite < boss in every world.
Worlds.TargetHeight = table.freeze({ Grunt = 4.0, Runner = 3.2, Brute = 6.0, Boss = 15 })

-- Scale for a variant's own model of measured `modelHeight` studs.
function Worlds.ScaleFor(look: { Role: string, Scale: number }, modelHeight: number): number
	return Worlds.TargetHeight[look.Role] / modelHeight * look.Scale
end

function Worlds.Valid(w: any): boolean
	return type(w) == "number" and w % 1 == 0 and w >= 1 and w <= Worlds.Count
end

-- Worlds 2-4 are the tougher, richer ones (shared Balance.World2 values, own wave pay in Balance.WorldPay).
function Worlds.Hard(w: number?): boolean
	return w ~= nil and w >= 2
end

-- Worlds a 1v1 Duel may be played on: the ones with their own map (a placeholder world borrows another's, so it is left out
-- until its map exists) and open to everyone (an admin-locked world stays out). A Duel only borrows the map, route and enemy looks; its scaling stays the Duel's own.
function Worlds.DuelPool(): { number }
	local pool = {}
	for w = 1, Worlds.Count do
		local lock = FeatureLocks.Definitions["World" .. w]
		if Worlds.Info[w].Map == w and not (lock and lock.Locked) then
			table.insert(pool, w)
		end
	end
	return pool
end

-- The Layout world (1, 2 or 3) whose routes and map a world plays on.
function Worlds.LayoutOf(w: any): number
	if Worlds.RaidMaps[w] then
		return w
	end
	local info = if Worlds.Valid(w) then Worlds.Info[w] else nil
	return if info then info.Map else 1
end

-- Display name of the place a run is played on: its own map's (snapshot.Map) or its world's; nil for an unknown id.
function Worlds.PlaceName(id: any): string?
	return Worlds.RaidMaps[id] or (if Worlds.Valid(id) then Worlds.Info[id].Name else nil)
end

-- Look (variant id) of a spawn: a pure function of (world, role, runId, seq), so the sim stays deterministic and never touches
-- the match rng. seq is the run's spawn slot counter: every lane of one slot shares it (Duel lanes get the same sequence).
-- A Boss takes the look of its `ability` (the variant Bosses.Roll chose). nil for an unknown world / role.
function Worlds.Look(w: any, role: string, ability: string?, runId: number, seq: number): string?
	local info = if Worlds.Valid(w) then Worlds.Info[w] else nil
	if info == nil then
		return nil
	end
	if role == "Boss" then
		return if ability then info.BossLook[ability] else nil
	end
	local pool = info.ByRole[role]
	if pool == nil then
		return nil
	end
	return pool[Random.new(runId * 7919 + seq * 104729 + w):NextInteger(1, #pool)].Id
end

return table.freeze(Worlds)
