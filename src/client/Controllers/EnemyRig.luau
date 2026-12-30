-- Rigged enemy models (ReplicatedStorage.EnemyModels.<Kind>: an anchored Root + Motor6D per body group,
-- built in Studio from the Blender models). Walk cycles come from each enemy's animation reference:
-- Grunt 0.80s bounce, Runner 0.48s run, Brute 1.20s armoured walk. Phase follows distance walked, so feet
-- never slide and a faster wave plays the cycle faster. Client-only presentation.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossWalk = require(script.Parent.BossWalk)
local BossClips = require(script.Parent.BossClips)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Display = require(Shared:WaitForChild("Display"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local EnemyAssets = require(Shared:WaitForChild("EnemyAssets"))

local EnemyRig = {}

local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local CF, ANG = CFrame.new, CFrame.Angles

-- studs of path per cycle = the server speed x the reference cycle seconds
local STRIDE = { Grunt = 6 * 0.8, Runner = 9 * 0.48, Brute = (16 / 3) * 1.2 }

-- Each clip: (p: 0..1 phase, k: amplitude) -> root height, root pitch, { motorName = Transform }.
local CLIPS = {}

function CLIPS.Grunt(p, k)
	local hop = sin(pi * p) ^ 0.75 -- 0 at contact, 1 airborne (frame 12)
	local squash = 1 - hop -- compression is deepest at contact
	return 0.4 * hop * k,
		rad(-4) * k * hop,
		{
			Helmet = CF(0, -0.14 * squash * k, 0) * ANG(rad(3) * k * sin(2 * pi * p), 0, 0),
			Plume = ANG(rad(14) * k * sin(2 * pi * p - 0.9), 0, rad(4) * k * sin(2 * pi * p)),
			Sword = ANG(rad(-9) * k * sin(2 * pi * p - 0.5), 0, 0),
			Shield = CF(0, -0.08 * squash * k, 0),
			Eyes = CF(0, -0.05 * squash * k, 0),
		}
end

function CLIPS.Runner(p, k)
	local s = sin(2 * pi * p)
	local step = 0.5 - 0.5 * cos(4 * pi * p) -- two footfalls per cycle
	return 0.12 * step * k,
		rad(-9) * k, -- forward lean
		{
			LegL = ANG(rad(40) * k * s, 0, 0),
			LegR = ANG(rad(-40) * k * s, 0, 0),
			Dagger = ANG(rad(-32) * k * s, 0, 0),
			Cap = CF(0, 0.05 * k * sin(4 * pi * p - 0.6), 0) * ANG(rad(2) * k * s, 0, 0),
			ScarfWrap = ANG(rad(4) * k * sin(4 * pi * p), 0, 0),
			ScarfTails = ANG(rad(10) * k * sin(4 * pi * p - 1.0), rad(12) * k * sin(2 * pi * p - 0.5), 0),
		}
end

function CLIPS.Brute(p, k)
	local s = sin(2 * pi * p)
	local step = 0.5 - 0.5 * cos(4 * pi * p)
	return 0.1 * step * k,
		rad(-3) * k,
		{
			LegL = ANG(rad(22) * k * s, 0, 0),
			LegR = ANG(rad(-22) * k * s, 0, 0),
			ArmR = ANG(rad(-9) * k * s, 0, 0), -- sword arm swings against the near leg
			ArmL = ANG(rad(4) * k * s, 0, 0),
			Helmet = CF(0, -0.05 * k * (1 - step), 0) * ANG(rad(4) * k * sin(4 * pi * p - 0.7), 0, 0),
			Plume = ANG(rad(9) * k * sin(2 * pi * p - 1.0), 0, rad(3) * k * s),
		}
end

-- Boss variants (template name = variant) play the baked walk: root stays on the ground, the bob is in the Hips pose.
for variant in BossWalk.Modules do
	CLIPS[variant] = function(p, k)
		return 0, 0, if k == 0 then {} else BossWalk.Pose(variant, p)
	end
end

-- Template name for a record: a boss uses its Variant when that rig exists, else the plain Kind (generic behaviour).
-- World 2 (Layout.World, set by BoardView for the run): Grunt/Runner/Brute use the Frost Peaks rigs; World 1 is unchanged.
local function key(kind: string, variant: string?): string
	if kind == "Boss" then
		return if BossWalk.Has(variant) then variant :: string else kind
	end
	return if Layout.World() == 2 and Display.W2Kinds[kind] then Display.W2Kinds[kind] else kind
end

local store: Instance?

local function template(name: string, clip: string): Model?
	if store == nil then
		store = ReplicatedStorage:FindFirstChild("EnemyModels")
	end
	local m = store and store:FindFirstChild(name)
	return if m and m:IsA("Model") and CLIPS[clip] then m else nil
end

-- The model of a look (Worlds.Looks) to clone, or nil while it is not here.
function EnemyRig.Model(look: string): Model?
	local name = Worlds.Looks[look].Model
	return template(name, name)
end

-- Template and clip for a record. `look` (the server's Worlds variant id) names its own model (Worlds.Looks[look].Model); while
-- that template is not built yet (or has no Height) the current model of the kind / boss is used, so rendering never breaks.
local function resolve(kind: string, variant: string?, look: string?): (string, string, boolean)
	local clip = key(kind, variant)
	local info = if look then Worlds.Looks[look] else nil
	if info and info.Model ~= clip then
		local own = if BossWalk.Has(info.Model) then info.Model else clip -- a model with its own baked walk plays it
		local m = template(info.Model, own)
		if m and m:GetAttribute("Height") then
			return info.Model, own, true
		end
	end
	return clip, clip, false
end

-- True while a boss's own uploaded model (EnemyAssets) is not in EnemyModels yet (the server loads them async at start): EnemyView
-- waits for it instead of spawning the legacy variant model (the red/gold GoblinKing) that resolve() falls back to.
function EnemyRig.Pending(kind: string, look: string?): boolean
	local info = if kind == "Boss" and look then Worlds.Looks[look] else nil
	if info == nil or EnemyAssets.Models[info.Model] == nil then
		return false
	end
	local m = template(info.Model, info.Model)
	return not (m and m:GetAttribute("Height"))
end

local preloaded: number? = nil

-- Download a world's enemy meshes and textures when its run starts, so the first enemy of a kind never walks out untextured.
function EnemyRig.Preload(world: number)
	local info, models = Worlds.Info[world], ReplicatedStorage:FindFirstChild("EnemyModels")
	if info == nil or models == nil or preloaded == world then
		return
	end
	preloaded = world
	local list = {}
	for _, look in info.ById do
		table.insert(list, models:FindFirstChild(look.Model)) -- a missing one adds nothing
	end
	task.spawn(function()
		local content = game:GetService("ContentProvider")
		pcall(content.PreloadAsync, content, list)
	end)
end

-- Loaded variants use the configured role height, including models with their own baked walk.
function EnemyRig.IsOwn(kind: string, variant: string?, look: string?): boolean
	local _, _, own = resolve(kind, variant, look)
	return own
end

-- Height of the model in studs, or nil when this kind has no rig (the caller keeps its cube).
function EnemyRig.Height(kind: string, variant: string?, look: string?): number?
	local name, clip = resolve(kind, variant, look)
	local t = template(name, clip)
	return t and t:GetAttribute("Height")
end

-- Clones the rig under `parent`. Returns the handle EnemyRig.Step takes, or nil.
-- `arena` (record.Arena or PlayerCount) picks the boss stride.
function EnemyRig.New(kind: string, parent: Instance, variant: string?, arena: (number | string)?, look: string?)
	local name, clip = resolve(kind, variant, look)
	local t = template(name, clip)
	if t == nil then
		return nil
	end
	local model = t:Clone()
	local motors = {} -- Motor6D only (callers read .Part1)
	local bones = {} -- skinned Bones the walk / a clip drives (no Part1)
	local twins = {} -- a second skinned MeshPart (King Ant wings) repeats bone names: driven with the first one of that name
	local baked = BossWalk.Data[clip]
	local driven = BossClips.Joints(clip) -- bones a BossClipData clip drives even where the walk does not move them
	for _, d in model:GetDescendants() do
		-- a skinned model has Bones: only the ones the walk moves
		if d:IsA("Motor6D") then
			motors[d.Name] = d
		elseif d:IsA("Bone") and baked and (baked.Joints[d.Name] or driven[d.Name]) then
			if bones[d.Name] then
				table.insert(twins, d)
			else
				bones[d.Name] = d
			end
		end
	end
	model.Parent = parent
	return {
		model = model,
		motors = motors,
		bones = bones,
		twins = twins,
		clip = CLIPS[clip],
		stride = if BossWalk.Has(clip) then BossWalk.Stride(clip, arena) else STRIDE[kind], -- baked data: bosses and World 2
		dir = -Vector3.zAxis,
	}
end

local function drive(set, poses, override)
	for name, joint in set do
		local pose = poses[name] or CFrame.identity
		local clip = if override then override.poses[name] else nil
		joint.Transform = if clip then pose:Lerp(clip, override.weight) else pose
	end
end

-- override (a boss ability clip): { poses = { [joint] = CFrame }, weight = 0..1 } blended over the walk pose, or nil.
-- ground: feet position; ahead: a point further along the route (nil at the end, keeps the last heading).
function EnemyRig.Step(
	rig,
	distance: number,
	ground: Vector3,
	ahead: Vector3?,
	still: boolean,
	override: { poses: { [string]: CFrame }, weight: number }?
)
	if ahead then
		local d = Vector3.new(ahead.X - ground.X, 0, ahead.Z - ground.Z)
		if d.Magnitude > 1e-3 then
			rig.dir = d.Unit
		end
	end
	local p = if still then 0.25 else (distance / rig.stride) % 1
	local y, pitch, poses = rig.clip(p, if still then 0 else 1)
	-- front of the model is -Z, so look along the heading
	rig.model:PivotTo(CFrame.lookAt(ground, ground + rig.dir) * CF(0, y, 0) * ANG(pitch, 0, 0))
	drive(rig.motors, poses, override)
	drive(rig.bones, poses, override)
	for _, bone in rig.twins do
		local pose = poses[bone.Name] or CFrame.identity
		local clip = if override then override.poses[bone.Name] else nil
		bone.Transform = if clip then pose:Lerp(clip, override.weight) else pose
	end
end

return EnemyRig
