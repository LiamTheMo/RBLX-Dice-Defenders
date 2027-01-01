local Shared = game:GetService("ReplicatedStorage").Shared
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Boss = Controllers.Effects.Boss
local Registry = require(Boss.BossFxRegistry)
local Logic = require(Controllers.BossClipLogic)
local Kits = require(Shared.BossKits)
local Lib = require(Shared.BossAbilityLib)

test("emitter hosts resolve the correct animated part or bone", function()
	local joint = require(Controllers.RigJoint)
	local part = { Position = "part" }
	local bone = { TransformedWorldCFrame = { Position = "bone" } }
	local rig = { motors = { HandL = { Part1 = part } }, bones = { Claw_L = bone } }
	expectEq(joint.Anchor(rig, "HandL"), part)
	expectEq(joint.Anchor(rig, "Claw_L"), bone)
	expectEq(joint.Position(rig, "Claw_L"), "bone")
	expectEq(joint.Anchor(rig, "missing"), nil)
end)

test("all assigned boss kits have effects and object routes", function()
	local unique = {}
	for _, assignments in Kits.Assign do
		for _, kit in assignments do
			for _, phase in Kits.Kits[kit].Phases do
				for _, id in phase.Abilities do
					unique[id] = true
					expect(Registry.Abilities[id] ~= nil, id)
					local ability = Kits.Ability(kit, id)
					if ability.Object then
						expect(Registry.Objects[ability.Object.Kind] ~= nil, ability.Object.Kind)
					end
				end
			end
		end
	end
	local count = 0
	for _ in unique do
		count += 1
	end
	expectEq(count, 96, "assigned abilities")
end)

-- Every assigned boss: its kit and the clip file of the model that plays it (W2 and W4 share the World 2 rigs' names).
local CLIPS = {
	HiveSovereign = "KingAntNew",
	HexWarlord = "MageOrcNew",
	CrimsonKnight = "CrimsonKnightNew",
	CrescentReaper = "CrescentLord",
	MeridianFist = "DrumbeatFiend",
	LotusOracle = "MountainSerpent",
	HighwayHag = "HighwayHag",
	CrimsonAcrobat = "CrimsonAcrobat",
	VoidSeer = "VoidSeer",
	AbyssalTide = "AbyssalTide",
	BriarSentinel = "BriarSentinel",
	SeamShifter = "SeamShifter",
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
}

test("every boss plays its own clips and strikes on the server beat", function()
	for _, assignments in Kits.Assign do
		for _, kit in assignments do
			local data = require(Controllers.BossClipData[CLIPS[kit]])
			local boss = CLIPS[kit]:gsub("New$", "")
			for _, suffix in { "Entrance", "Phase2", "Phase3", "Stagger", "Death" } do
				if suffix ~= "Phase3" or #Kits.Kits[kit].Phases > 2 then
					expectEq(Logic.Validate(data.Clips[boss .. "_" .. suffix]), nil, boss .. suffix)
				end
			end
			for _, phase in Kits.Kits[kit].Phases do
				for _, id in phase.Abilities do
					local c, def = data.Clips[boss .. "_" .. id], Lib.Abilities[id]
					expectEq(Logic.Validate(c), nil, id)
					expect(
						math.abs(Logic.EventTime(c, "impact") - def.CastAt) <= 1 / 30,
						id .. " strikes within a frame of the cast"
					)
					expectEq(Logic.Frame(c, def.ClipSeconds), c.Frames - 1, id)
				end
			end
		end
	end
end)
