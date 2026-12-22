local Shared = game:GetService("ReplicatedStorage").Shared
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Boss = Controllers.Effects.Boss
local Art = require(Boss.WorldBossArt)
local Registry = require(Boss.BossFxRegistry)
local Stage = require(Controllers.BossStageClips)
local Logic = require(Controllers.BossClipLogic)
local Textures = require(Controllers.Effects.FxTextures)
local Kits = require(Shared.BossKits)
local Worlds = require(Shared.Worlds)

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
	for world, assignments in Kits.Assign do
		for _, kit in assignments do
			for _, phase in Kits.Kits[kit].Phases do
				for _, id in phase.Abilities do
					unique[id] = true
					expect(Registry.Abilities[id] ~= nil, id)
					local ability = Kits.Ability(kit, id)
					if ability.Object then
						expect(Registry.Objects[ability.Object.Kind] ~= nil, ability.Object.Kind)
					end
					if world >= 2 then
						local look = Art.ByAbility[id]
						if look == nil then
							continue -- a boss whose own module draws everything (Highway Hag)
						end
						local style = Art.Looks[look]
						expect(Registry.Bosses[look] ~= nil, look)
						for _, key in { style.seal, style.mote, style.marks[id] } do
							expect(Textures["FxTex_" .. key].Texture ~= nil, key)
						end
					end
				end
			end
		end
	end
	local count = 0
	for _ in unique do
		count += 1
	end
	expectEq(count, 51, "assigned abilities")
end)

test("later boss rigs play complete stage clips and strike on the server beat", function()
	for look, style in Art.Looks do
		local info = Worlds.Looks[look]
		local boss = if look:sub(1, 2) == "W2" or look == "W4B1" then info.Model else info.Ability
		local source = if look:sub(1, 2) == "W2" then require(Controllers.BossClipData[boss]) else nil
		local data = Stage.For(boss, source)
		for _, suffix in { "Entrance", "Phase2", "Phase3", "Stagger", "Death" } do
			expectEq(Logic.Validate(data.Clips[boss .. "_" .. suffix]), nil, boss .. suffix)
		end
		for id in style.marks do
			local c = data.Clips[boss .. "_" .. id]
			local def = require(Shared.BossAbilityLib).Abilities[id]
			expectEq(Logic.Validate(c), nil, id)
			expectEq(Logic.EventTime(c, "impact"), def.CastAt, id)
			expectEq(Logic.Frame(c, def.CastAt), 2, id)
			expectEq(Logic.SpeedFor(c, "impact", def.CastAt / 2), 2, id)
			expectEq(Logic.Frame(c, def.ClipSeconds), 4, id)
		end
	end
end)
