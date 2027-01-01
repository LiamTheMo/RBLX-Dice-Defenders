-- A raid boss standing on one of the lobby's walk-up spots (TraitNpc's signs with a Boss): the Hex Emperor keeps the Raid Shop.
-- Each client builds its own copy, as in a match (bones only move locally). He breathes, and strikes a pose when you walk up.
local BossClips = require(script.Parent.BossClips)
local EnemyFx = require(script.Parent.Effects.EnemyFx)
local EnemyRig = require(script.Parent.EnemyRig)
local LobbyBeacons = require(script.Parent.LobbyBeacons)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)

local HEIGHT = 10 -- studs, about two players
local GREET, LEAVE = 16, 24 -- he greets a player this near, and again only after they went this far
local SEEN = 160 -- studs past which he holds still

local LobbyBoss = {}

-- boss = { Model = EnemyModels name, Look = EnemyFxData key, Greet = clip }; root = the spot (3 studs over the floor, facing the way he looks).
function LobbyBoss.Stand(boss, root: BasePart)
	while EnemyRig.Height("Boss", boss.Model) == nil do -- the server loads the boss models after it starts
		task.wait(1)
	end
	local rig = EnemyRig.New("Boss", workspace, boss.Model)
	local model = rig.model
	model.Name = boss.Model -- BossClips finds his clips by it
	model:ScaleTo(HEIGHT / EnemyRig.Height("Boss", boss.Model))
	local feet = root.Position - Vector3.yAxis * 3
	local ahead = feet + root.CFrame.LookVector
	EnemyRig.Step(rig, 0, feet, ahead, true)
	EnemyFx.Attach({ rig = rig }, boss.Look, SettingsLogic.get("reducedMotion") == true)

	local solid = Instance.new("Part") -- his body does not collide: nobody walks through him
	solid.Name = "Solid"
	solid.Anchored, solid.CanQuery, solid.CanTouch, solid.Transparency = true, false, false, 1
	solid.Size = Vector3.new(3, HEIGHT, 3)
	solid.CFrame = CFrame.new(feet + Vector3.yAxis * HEIGHT / 2)
	solid.Parent = model

	local greeted = false
	LobbyBeacons.OnTick(function(player, now)
		local far = if player then (player.Position - feet).Magnitude else math.huge
		if far > SEEN then
			return
		end
		if far > LEAVE then
			greeted = false
		elseif far < GREET and not greeted then
			greeted = true
			BossClips.Play(model, boss.Greet, { Feel = false }) -- no camera shake in the lobby
		end
		local breath = math.sin(now * 1.6)
		local idle = {
			Chest = CFrame.Angles(math.rad(1.6) * breath, 0, 0),
			Head = CFrame.Angles(math.rad(-1.2) * breath, math.rad(5) * math.sin(now * 0.45), 0),
			UpperArm_L = CFrame.Angles(0, 0, math.rad(1.5) * breath),
			UpperArm_R = CFrame.Angles(0, 0, math.rad(-1.5) * breath),
		}
		local clip = BossClips.Pose(model)
		if clip then
			for name, pose in clip.poses do
				idle[name] = (idle[name] or CFrame.identity):Lerp(pose, clip.weight)
			end
		end
		EnemyRig.Step(rig, 0, feet, ahead, true, { poses = idle, weight = 1 })
	end, function() end)
end

return LobbyBoss
