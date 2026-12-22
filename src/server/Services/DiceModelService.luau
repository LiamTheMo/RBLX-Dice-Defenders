-- Loads every uploaded die model (Shared.DiceAssets) into ReplicatedStorage.DiceModels so clients clone real MeshParts
-- instead of building editable meshes (their memory budget cannot hold all dice). Models are named "<typeId>_<tier>".
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage.Shared.DiceAssets)
local BodyTextures = require(ReplicatedStorage.Shared.DiceBodyTextures)
local DiceOverhaul = require(ReplicatedStorage.Shared.DiceOverhaul)

local DiceModelService = {}

local NEON_SUFFIX = {
	Gem = true,
	Eye = true,
	EyeL = true,
	EyeR = true,
	Drip = true,
	DripHi = true,
	Marks = true,
	Pips = true,
	Stars = true,
	Core = true,
	Glow = true,
	OrnGlow = true, -- ornament glow parts: Neon on Epic+ only (the Common/Rare exclusion below keeps them dull)
}
local BATCH = 12

-- Only these body meshes have the verified top-plate UVs. Tiers 2, 3 and 6
-- each have two pip layouts. Keep authored textures on future replacement meshes.
local ENGRAVABLE = {
	["rbxassetid://96363373297153"] = true,
	["rbxassetid://106590271871325"] = true,
	["rbxassetid://126243289955733"] = true,
	["rbxassetid://99166772286452"] = true,
	["rbxassetid://109275402866200"] = true,
	["rbxassetid://115300553892163"] = true,
	["rbxassetid://130765173968401"] = true,
	["rbxassetid://125585327019712"] = true,
	["rbxassetid://137875366338733"] = true,
	["rbxassetid://105329537422225"] = true,
}

-- Roblox imports glb colour-only materials as grey and tints textured parts with it: restore every colour-only part
-- from the generated table (keyed by the part-name suffix: Snake, Trim, Gem, ...) and make textured parts white.
-- Neon rule: glow suffixes are Neon on Epic and above; Common/Rare pips do not glow, so neither do their glow parts.
function DiceModelService.IsNeon(typeId: string, suffix: string?): boolean
	local first = typeId:sub(1, 1)
	return first ~= "C" and first ~= "R" and suffix ~= nil and NEON_SUFFIX[suffix] == true
end

function DiceModelService.Paint(model: Model, typeId: string, colours: { [string]: string }?)
	local engraving = if model.Name:match("_orn$") then nil else BodyTextures[typeId]
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			local partName = part.Name:match("_(%a+)$")
			if
				engraving
				and partName == "Body"
				and ENGRAVABLE[part.MeshId]
				and not part:FindFirstChildOfClass("SurfaceAppearance")
			then
				-- The texture contains the original base colour, so paint it white below.
				part.TextureID = "rbxassetid://" .. engraving
			end
			local hex = colours and part.TextureID == "" and colours[partName]
			part.Color = if hex and hex ~= "" then Color3.fromHex(hex) else Color3.new(1, 1, 1)
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			local suffix = part.Name:gsub("%.%d+$", ""):match("(%a+)%d*$")
			part.Material = if DiceModelService.IsNeon(typeId, suffix)
				then Enum.Material.Neon
				else Enum.Material.SmoothPlastic
		end
	end
end

-- name: "<typeId>_<tier>" or "<typeId>_orn" (the overhaul's floating ornament); colours: part suffix -> hex
local function loadOne(folder: Folder, typeId: string, name: string, colours: { [string]: string }?, assetId: number)
	local attempt = 0
	while true do -- a die must never stay modelless: keep retrying with a capped back-off
		attempt += 1
		local ok, container = pcall(InsertService.LoadAsset, InsertService, assetId)
		if ok then
			local model = container:FindFirstChildOfClass("Model")
			if model then
				model.Name = name
				DiceModelService.Paint(model, typeId, colours)
				model.Parent = folder
				container:Destroy()
				return
			end
			container:Destroy()
		end
		if attempt == 4 then
			warn(("[DiceModelService] still cannot load %s (asset %d)"):format(name, assetId))
		end
		task.wait(math.min(attempt * 2, 30))
	end
end

function DiceModelService.Init()
	local folder = Instance.new("Folder")
	folder.Name = "DiceModels"
	folder.Parent = ReplicatedStorage

	local jobs = {}
	for typeId, legacy in Assets.Models do
		local ids = DiceOverhaul.Models(typeId) or legacy -- overhaul dice: v3 models, else the old ones (flag in DiceOverhaul)
		local colours = DiceOverhaul.Colors(typeId) or Assets.Colors[typeId]
		for tier, assetId in ids do
			table.insert(jobs, { typeId, tier, assetId, typeId .. "_" .. tier, colours and colours[tier] })
		end
		local orn, ornColours = DiceOverhaul.Orn(typeId)
		if orn then
			table.insert(jobs, { typeId, 8, orn, typeId .. "_orn", ornColours })
		end
	end
	table.sort(jobs, function(a, b)
		return if a[2] ~= b[2] then a[2] < b[2] else a[1] < b[1] -- low tiers first: they are what a fresh match shows
	end)
	task.spawn(function()
		for first = 1, #jobs, BATCH do
			local pending = 0
			for i = first, math.min(first + BATCH - 1, #jobs) do
				pending += 1
				task.spawn(function()
					loadOne(folder, jobs[i][1], jobs[i][4], jobs[i][5], jobs[i][3])
					pending -= 1
				end)
			end
			while pending > 0 do
				task.wait()
			end
		end
		folder:SetAttribute("Ready", true)
	end)
end

return DiceModelService
