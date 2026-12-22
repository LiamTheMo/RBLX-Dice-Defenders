-- The current rigs use three different naming conventions. Bind to the model
-- which actually loaded, including the legacy models for unfinished worlds.
local Lib = require(game:GetService("ReplicatedStorage").Shared.BossAbilityLib)
local Art = require(script.Parent.Effects.Boss.WorldBossArt)
local Stage = {}

local rigs = {
	CrescentLord = { "W2B1", "Chest", "Upper_L", "Upper_R" },
	DrumbeatFiend = { "W2B2", "Chest", "Upper_L", "Upper_R" },
	MountainSerpent = { "W2B3", "Chest", "Upper_L", "Upper_R" },
	GoblinKing = { "W3B1", "Torso", "ArmL", "ArmR" },
	CursedKing = { "W3B2", "Torso", "ArmL", "ArmR" },
	CourtJester = { "W3B3", "Torso", "ArmL", "ArmR" },
	FlowerCurse = { "W4B1", "Spine", "UpperArm_L", "UpperArm_R" },
	AvalancheKing = { "W4B1", "Torso", "ArmL", "ArmR" },
	BlizzardShaman = { "W4B2", "Torso", "ArmS", "ArmF" },
	IceDragon = { "W4B3", "Torso", "WingL", "WingR" },
}

-- Each motion uses anticipation, release and follow-through. Angles are in
-- radians in local joint space. The final death pose stays bowed.
local function track(axis, a, b, c, d)
	local keys = {}
	for _, value in { 0, a, b, c, d or 0 } do
		local i = #keys
		for j = 1, 6 do
			keys[i + j] = 0
		end
		keys[i + 3 + axis] = math.sin(value / 2)
		keys[i + 7] = math.cos(value / 2)
	end
	return keys
end

local function pose(rig, torso, left, right, head)
	return { [rig[2]] = torso, [rig[3]] = left, [rig[4]] = right, Head = head }
end

local function action(rig, ability)
	local op = ability.Ops[1].Op
	if op == "Swap" or op == "Shuffle" then
		return pose(
			rig,
			track(2, -0.34, 0.62, 0.16),
			track(3, 0.55, -0.28, 0.18),
			track(3, -0.65, 0.32, -0.25),
			track(2, 0.24, -0.4, 0.06)
		)
	elseif op == "Dive" then
		return pose(
			rig,
			track(1, -0.32, 0.61, 0.3),
			track(1, -0.6, 0.82, 0.18),
			track(1, -0.6, 0.82, 0.18),
			track(1, 0.16, -0.36, -0.12)
		)
	elseif op == "Shield" or op == "Heal" then
		return pose(
			rig,
			track(1, 0.42, -0.23, -0.07),
			track(3, -0.28, 1.08, 0.5),
			track(3, 0.28, -1.08, -0.5),
			track(1, 0.28, -0.34, -0.14)
		)
	elseif op == "Summon" then
		return pose(
			rig,
			track(2, 0.44, -0.39, -0.1),
			track(3, 0.11, 0.66, 0.33),
			track(1, -1.28, 0.56, 0.25),
			track(1, -0.36, 0.25, 0.13)
		)
	end
	return pose(
		rig,
		track(1, -0.27, 0.41, 0.17),
		track(3, 0.5, 0.21, 0.4),
		track(1, -1.18, 0.28, 0.12),
		track(1, -0.21, 0.19, -0.04)
	)
end

function Stage.For(boss, source)
	local rig = rigs[boss]
	if not rig then
		return source
	end
	local clips = {}
	local function add(suffix, seconds, joints, lead)
		local name = boss .. "_" .. suffix
		local clip = {
			Name = name,
			Duration = seconds,
			Fps = 4 / seconds,
			Frames = 5,
			Hold = true,
			Loop = false,
			Events = {},
			Joints = joints,
		}
		if lead then
			-- Keep a long charge poised until the last quarter-second. Stretching
			-- the whole clip would also slow the strike and miss the server beat.
			clip.Events = { { t = lead, name = "impact" } }
			clip.KeyTimes = { 0, lead - math.min(0.28, lead * 0.32), lead, lead + (seconds - lead) * 0.32, seconds }
		end
		clips[name] = clip
	end
	add(
		"Entrance",
		1.12,
		pose(
			rig,
			track(1, 0.41, -0.3, 0.09),
			track(3, 0.18, 0.88, 0.41),
			track(3, -0.18, -0.88, -0.41),
			track(1, 0.35, -0.4, 0.1)
		)
	)
	add(
		"Phase2",
		0.78,
		pose(
			rig,
			track(2, -0.42, 0.29, 0.11),
			track(3, 0.2, 0.86, 0.35),
			track(1, -0.89, 0.46, 0.23),
			track(2, 0.26, -0.24, 0.07)
		)
	)
	add(
		"Phase3",
		0.94,
		pose(
			rig,
			track(1, 0.37, -0.42, -0.13),
			track(3, -0.3, 1.19, 0.74),
			track(3, 0.3, -1.19, -0.74),
			track(1, 0.38, -0.37, -0.15)
		)
	)
	add(
		"Stagger",
		0.55,
		pose(
			rig,
			track(1, -0.35, 0.28, 0.07),
			track(3, 0.38, 0.13, -0.09),
			track(3, -0.38, -0.13, 0.09),
			track(1, -0.37, 0.3, 0.08)
		)
	)
	add(
		"Death",
		1.06,
		pose(
			rig,
			track(1, -0.25, 0.15, 0.62, 0.82),
			track(3, 0.44, 0.15, -0.09, -0.12),
			track(3, -0.44, -0.15, 0.09, 0.12),
			track(1, -0.28, 0.32, 0.49, 0.42)
		)
	)
	for id in Art.Looks[rig[1]].marks do
		local def = Lib.Abilities[id]
		local authored = source and source.Clips[boss .. "_" .. id]
		add(id, def.ClipSeconds, if authored then authored.Joints else action(rig, def), def.CastAt)
	end
	return { Boss = boss, Clips = clips }
end

return Stage
