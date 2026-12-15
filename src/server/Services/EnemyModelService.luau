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

local function loadOne(folder: Folder, name: string, assetId: number, texture: number)
	for attempt = 1, TRIES do
		local ok, container = pcall(InsertService.LoadAsset, InsertService, assetId)
		if ok then
			local model = EnemyModelService.Build(container, name, texture)
			container:Destroy()
			if model then
				model.Parent = folder
				return
			end
		end
		task.wait(attempt * 2)
	end
	warn(("[EnemyModelService] cannot load %s (asset %d): the old model stays in use"):format(name, assetId))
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
			task.spawn(loadOne, folder, name, entry.AssetId, entry.Texture)
		end
	end
end

return EnemyModelService
