-- The World 3 bosses: their clips hit on the server's beat, and every hook runs on engine stand-ins, uses only real meshes and valid
-- emitter layers, and gives everything back.
local C = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Effects = C.Effects
local Shared = game:GetService("ReplicatedStorage").Shared
local Lib = require(Shared.BossAbilityLib).Abilities
local Kits = require(Shared.BossKits)
local Registry = require(Effects.Boss.BossFxRegistry)
local Logic = require(C.BossClipLogic)
local Core = require(Effects.FxCore)
local EmitterRules = require(Effects.EmitterLayers)
local Meshes = require(Effects.FxMeshes)
local Feel = require(Effects.FeelLogic)

-- kit = boss key; the channelled ability of each is the one a Cancel object can break
local BOSSES = { HighwayHag = "W3B1", CrimsonAcrobat = "W3B2", VoidSeer = "W3B3" }
local function abilities(kit)
	local ids, channel = {}, nil
	for _, phase in Kits.Kits[kit].Phases do
		for _, id in phase.Abilities do
			ids[id] = Lib[id]
			if Lib[id].Object and Lib[id].Object.Mode == "Cancel" then
				channel = id
			end
		end
	end
	return ids, channel
end

for kit, key in BOSSES do
	test(kit .. ": clips land on the cast, drive real bones and use real feel presets", function()
		local ids = abilities(kit)
		local clips = require(C.BossClipData[kit]).Clips
		local walk = require(C.BossWalkData[kit]).Joints
		for id, def in ids do
			local clip = clips[kit .. "_" .. id]
			expectEq(Logic.Validate(clip), nil, id)
			expectEq(Logic.EventTime(clip, "impact"), def.CastAt, id)
			expectEq(clip.Duration, def.ClipSeconds, id)
			expectEq(Registry.Abilities[id], kit .. "Fx", id)
			if def.Object then
				expectEq(Registry.Objects[def.Object.Kind], kit .. "Fx", id)
			end
		end
		expectEq(Registry.Bosses[key], kit .. "Fx")
		for _, suffix in { "Entrance", "Phase2", "Phase3", "Stagger", "Death" } do
			expectEq(Logic.Validate(clips[kit .. "_" .. suffix]), nil, suffix)
		end
		for name, clip in clips do
			local moving = false -- an export of the wrong rig once left every bone in its rest pose
			for _, keys in clip.Joints do
				for i, v in keys do
					moving = moving or math.abs(v - (if i % 7 == 0 then 1 else 0)) > 0.01
				end
			end
			expect(moving, name .. " never moves a bone")
			for _, event in clip.Events or {} do
				expect(event.feel == nil or Feel.Presets[event.feel] ~= nil, name .. " " .. tostring(event.feel))
			end
		end
		for _, bone in { "Head", "Hand_L", "Hand_R", "Forearm_L", "Forearm_R" } do
			expect(walk[bone], bone)
		end
	end)
end

-- A value that accepts every operation: enough geometry to run the drawing code without an engine.
local any = {}
local mt = {}
local function same()
	return any
end
for _, op in { "__add", "__sub", "__mul", "__div", "__unm", "__call" } do
	mt[op] = same
end
mt.__index = function(_, key)
	return if key == "Magnitude" or key == "X" or key == "Y" or key == "Z" then 10 else any
end
mt.__newindex = function() end
setmetatable(any, mt)

local created, warned = 0, nil
CFrame = any
Vector3 = any
Vector2 = any
Rect = any
NumberSequence = any
ColorSequence = any
warn = function(message)
	warned = message
end
workspace = {
	GetAttribute = function()
		return false
	end,
	FindFirstChild = same,
	CurrentCamera = any,
}
Instance = {
	new = function(class)
		local host = class == "Part"
		if host then
			created += 1
		end
		return setmetatable({}, {
			__index = function(_, key)
				return if key == "Destroy" and host
					then function()
						created -= 1
					end
					else any
			end,
		})
	end,
}
local later = {}
task = {
	delay = function(_, fn)
		table.insert(later, fn)
	end,
}

local scheduler = Core.newScheduler(function()
	return function() end
end, 200)
local now, parts, plays, lowTier, reduced, counter = 0, 0, 0, false, false, {}
local function fake(node, body)
	__defineModule(node.__path, function()
		return body
	end)
end
fake(C.MatchClock, {
	Now = function()
		return now
	end,
	Mult = function()
		return 2
	end,
})
fake(C.RigJoint, { Position = same })
fake(C.Settings.SettingsLogic, {
	get = function()
		return reduced
	end,
})
fake(Shared.Layout, { Y = 4, PadTop = 3.4, CellPosition = same, PositionAt = same })
fake(Effects.BossFxData, { Socket = same })
fake(Effects.Feel, {})
fake(Effects.HitCounter, {
	Set = function(key, _, hits)
		counter[key] = hits
	end,
})
-- the real module (its rules check every spec below), minus the playing
EmitterRules.Play = function(spec)
	expectEq(Core.validateSpec(spec), nil, spec[1].texture)
	for _, layer in spec do
		expectEq(EmitterRules.validateExtras(layer), nil, layer.texture)
	end
	plays += 1
	local done = false
	return {
		cancel = function()
			if not done then
				done = true
				plays -= 1
			end
		end,
		isDone = function()
			return done
		end,
	}
end
fake(Effects.FxLib, {
	Run = scheduler.run,
	Tier = function()
		return if lowTier then "Low" else "High"
	end,
	Part = function(key)
		expect(Meshes[key], key)
		parts += 1
		return setmetatable({}, { __index = same })
	end,
	Release = function()
		parts -= 1
	end,
})
local model = { GetPivot = same, GetExtentsSize = same }
local rig = { model = model }

local function run(seconds)
	for _ = 1, math.ceil(seconds / 0.05) do
		now += 0.1 -- a room at 2x
		scheduler.step(0.05)
		local due = later
		later = {}
		for _, fn in due do
			fn()
		end
	end
	expectEq(warned, nil)
end

local function cast(Fx, id, hook, cancelled)
	Fx.Ability(id, hook, model, rig, {
		Id = 5,
		CastAt = now + Lib[id].CastAt,
		Position = any,
		Seat = 1,
		Arena = "Solo",
		Info = {
			Cells = { 1, 7, 12 },
			Seconds = 5,
			Delay = 7,
			From = 10,
			Distance = 30,
			ObjectId = 9,
			Ids = { 6, 7 },
			Also = { { Op = "Swap", Cells = { 2, 3, 4, 8 } }, { Op = "Haste", Seconds = 5 } },
			Cancelled = cancelled,
		},
	})
end

local function object(Fx, id, op, hits)
	local def = Lib[id].Object
	Fx.Object({
		Id = 5,
		Ability = id,
		Info = {
			Op = op,
			ObjectId = 9,
			Kind = def.Kind,
			Mode = def.Mode,
			Cell = if def.Anchor == "Cell" then 1 else nil,
			Dist = if def.Anchor == "Route" then 20 else nil,
			Socket = 1,
			Hits = hits,
			MaxHits = def.Hits,
			ExpireAt = now + 6,
		},
	})
end

local function empty(what)
	expectEq(parts, 0, what .. " meshes")
	expectEq(created, 0, what .. " hosts")
	expectEq(scheduler.live(), 0, what .. " scenes")
end

-- every module built on BossFxKit: kit key -> module
local DRAWN = {
	HiveSovereign = "KingAntFx",
	HexWarlord = "MageOrcFx",
	CrimsonKnight = "CrimsonKnightFx",
	CrescentReaper = "CrescentLordFx",
	MeridianFist = "MeridianFistFx",
	LotusOracle = "LotusOracleFx",
	AbyssalTide = "AbyssalTideFx",
	BriarSentinel = "BriarSentinelFx",
	SeamShifter = "SeamShifterFx",
	HexEmperor = "HexEmperorFx",
	HighRoller = "HighRollerFx",
	GrandMagistrate = "GrandMagistrateFx",
	StormSovereign = "StormSovereignFx",
	CedarKeeper = "CedarKeeperFx",
	ScorpionGuard = "ScorpionGuardFx",
	HeavenBull = "HeavenBullFx",
	BlackFerryman = "BlackFerrymanFx",
	Ereshkigal = "EreshkigalFx",
	Gilgamesh = "GilgameshFx",
	Ishtar = "IshtarFx",
	Enkidu = "EnkiduFx",
	GilgameshDrowned = "GilgameshDrownedFx",
	IshtarDrowned = "IshtarDrownedFx",
}
for kit in BOSSES do
	DRAWN[kit] = kit .. "Fx"
end

for kit, name in DRAWN do
	local Fx = require(Effects.Boss[name])
	local ids, channel = abilities(kit)

	for _, mode in { "full", "low", "reduced" } do
		test(kit .. ": every ability draws and retires: " .. mode, function()
			lowTier, reduced = mode ~= "full", mode == "reduced"
			local ant = { id = 6, kind = "Normal", seat = 1, part = { Position = any, Parent = any } }
			Fx.Sync({}, { [5] = { id = 5, kind = "Boss", rig = rig, part = ant.part }, [6] = ant })
			for id, def in ids do
				cast(Fx, id, "Windup")
				run(0.2)
				expect(scheduler.live() > 0, id .. " windup")
				if def.Object then
					object(Fx, id, "spawn", def.Object.Hits)
					expectEq(counter.obj9, def.Object.Hits, id)
				end
				cast(Fx, id, "Cast")
				run(0.3)
				expect(scheduler.live() > 0 and scheduler.live() <= 24, id .. " live scenes " .. scheduler.live())
				if def.Object then
					object(Fx, id, "hit", 1)
					run(0.1)
					object(Fx, id, "break", 0)
					expectEq(counter.obj9, nil, id)
				end
				Fx.State({ Ability = id, Info = { Op = "strike", Cells = { 7 }, Seat = 1 } })
				run(6)
				empty(id)
				expectEq(ant.hover, nil, id .. " leaves an ant in the air")
			end
		end)
	end

	test(kit .. ": a broken or lost channel folds without its slam", function()
		if not channel then
			return
		end
		lowTier, reduced = false, false
		for _, lost in { true, false } do
			cast(Fx, channel, "Windup")
			object(Fx, channel, "spawn", 5)
			run(0.5)
			if not lost then
				object(Fx, channel, "break", 0)
				cast(Fx, channel, "Cast", true)
				run(1)
			else
				run(8)
			end
			empty(channel)
		end
	end)

	test(kit .. ": entrance, phases, death and a match that ends early leave nothing behind", function()
		local e = { id = 5, rig = rig, part = { Position = any }, spawnAt = now, hp = 100, maxHp = 100 }
		Fx.Spawned(e)
		run(4.5)
		expectEq(scheduler.live(), 1, "the standing aura")
		e.hp = 50
		Fx.Hp(e)
		run(2)
		e.hp = 10
		Fx.Hp(e)
		run(2)
		expectEq(scheduler.live(), 1)
		Fx.Killed(e)
		run(4)
		empty("death")
		Fx.Spawned(e)
		cast(Fx, next(ids), "Cast")
		Fx.Clear()
		run(1)
		empty("clear")
	end)
end
