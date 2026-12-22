-- Loads every uploaded enemy model (Shared.EnemyAssets) into ReplicatedStorage.EnemyModels so clients clone ready templates.
-- A template is a Model holding the skinned MeshPart (Bones + SurfaceAppearance as the importer made them), pivot at the
-- feet (the Blender origin), a Height attribute, anchored and non-colliding. A failed load only means the old model keeps
-- being used (EnemyRig falls back while the template is missing), so a load never blocks anything.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage.Shared.EnemyAssets)

local EnemyModelService = {}

local TRIES = 4

-- container: what InsertService:LoadAsset returned; texture: the colour-map Image id. Returns the finished template Model, or nil when it has no MeshPart.
function EnemyModelService.Build(container: Instance, name: string, texture: number): Model?
	local mesh: MeshPart? = nil
	for _, d in container:GetDescendants() do
		if d:IsA("MeshPart") then
			mesh = d
			break
		end
	end
	if mesh == nil then
		return nil
	end
	for _, d in mesh:GetChildren() do
		-- AnimationController: the importer's own host, unused (Bone.Transform is driven by EnemyRig); SurfaceAppearance: Studio uploads
		-- a PBR TexturePack for it and that fails here, the plain TextureID below shows everywhere
		if d:IsA("AnimationController") or d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	mesh.TextureID = "rbxassetid://" .. texture
	local model = Instance.new("Model")
	model.Name = name
	mesh.Name = "Body"
	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CanTouch = false
	mesh.CanQuery = false
	mesh.CastShadow = false
	mesh.Massless = true
	mesh.Color = Color3.new(1, 1, 1)
	mesh.Material = Enum.Material.SmoothPlastic
	mesh.Parent = model
	-- no PrimaryPart: the importer's MeshPart pivot is turned 90 degrees (Blender Z-up); the model pivot is the Blender origin,
	-- centred over the feet on the ground, with the front on -Z like every other enemy template
	model.PrimaryPart = nil -- parenting a part makes it the PrimaryPart: the pivot would be the importer's turned MeshPart pivot
	model.WorldPivot = CFrame.new(0, 0, 0)
	model:SetAttribute("Height", mesh.Size.Y)
	return model
end

-- A second skinned MeshPart on the same bones (wings, a neon glow): EnemyRig drives the bones of both by name.
-- It keeps the CFrame it loaded with (same Blender origin and armature as the body, so the two import in the same frame).
function EnemyModelService.AddPart(model: Model, container: Instance, props: { [string]: any }): boolean
	local part = container:FindFirstChildWhichIsA("MeshPart", true)
	if part == nil then
		return false
	end
	for _, d in part:GetChildren() do
		if d:IsA("AnimationController") or d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.Material = Enum.Material.SmoothPlastic
	for name, value in props do
		(part :: any)[name] = value
	end
	part.Parent = model
	model.PrimaryPart = nil
	return true
end

-- Every extra part of an entry: { asset id, properties }.
local function extras(entry: Assets.Entry): { { any } }
	local list: { { any } } = {}
	local wings, glow = entry.Wings, entry.Glow
	if wings then
		table.insert(list, {
			wings.AssetId,
			{
				Name = "Wings",
				TextureID = "rbxassetid://" .. wings.Texture,
				Color = Color3.fromRGB(235, 225, 255),
				Transparency = wings.Transparency,
			},
		})
	end
	if glow then
		table.insert(
			list,
			{ glow.AssetId, { Name = "Glow", TextureID = "", Color = glow.Color, Material = Enum.Material.Neon } }
		)
	end
	return list
end

local function loadOne(folder: Folder, name: string, entry: Assets.Entry)
	for attempt = 1, TRIES do
		local ok, container = pcall(InsertService.LoadAsset, InsertService, entry.AssetId)
		if ok then
			local model = EnemyModelService.Build(container, name, entry.Texture)
			container:Destroy()
			for _, extra in extras(entry) do
				local loaded, c = pcall(InsertService.LoadAsset, InsertService, extra[1])
				local added = loaded and model ~= nil and EnemyModelService.AddPart(model, c, extra[2])
				if loaded then
					c:Destroy()
				end
				if model and not added then
					model:Destroy()
					model = nil -- retry: an enemy without its wings or glow is not a finished template
				end
			end
			if model then
				model.Parent = folder
				return
			end
		end
		task.wait(attempt * 2)
	end
	warn(("[EnemyModelService] cannot load %s (asset %d): the old model stays in use"):format(name, entry.AssetId))
end

function EnemyModelService.Init()
	local folder = ReplicatedStorage:FindFirstChild("EnemyModels")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "EnemyModels"
		folder.Parent = ReplicatedStorage
	end
	for name, entry in Assets.Models do
		if folder:FindFirstChild(name) == nil then -- a template built by hand in the place wins
			task.spawn(loadOne, folder, name, entry)
		end
	end
end

return EnemyModelService
