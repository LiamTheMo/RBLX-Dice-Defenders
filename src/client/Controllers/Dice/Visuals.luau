local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(script.Parent.CommonModelData)
local Rare = require(script.Parent.RareModelData)
local Epic = require(script.Parent.EpicModelData)
local Legendary = require(script.Parent.LegendaryModelData)
local Mythic = require(script.Parent.MythicModelData)
local Secret = require(script.Parent.SecretModelData)
local NewCommon = require(script.Parent.NewCommonModelData)
local NewRare = require(script.Parent.NewRareModelData)
local NewEpic = require(script.Parent.NewEpicModelData)
local Assets = require(ReplicatedStorage.Shared.DiceAssets)
local DiceOverhaul = require(ReplicatedStorage.Shared.DiceOverhaul)
local OrnamentData = require(script.Parent.Parent.Effects.Dice.OrnamentData)
local OrnamentPlayer = require(script.Parent.Parent.Effects.Dice.OrnamentPlayer)
local DiceBodyAnim = require(script.Parent.Parent.Effects.Dice.DiceBodyAnim)
local Quality = require(script.Parent.Parent.Effects.Dice.Quality)
local NetClient = require(script.Parent.Parent.NetClient)
local ShinySprites = require(script.Parent.ShinySprites)

local Visuals = {}

-- Dice are the uploaded models DiceModelService loads into ReplicatedStorage.DiceModels ("<typeId>_<tier>"); the
-- ModelData modules only supply the variant model's name; a die with no model yet is invisible (no flat fallback).
local DICE_SIZE = 4 -- the die is a 4-stud cube (owner 2026-11-26): studs per side on the board
local LM_STYLES = { Legendary, Mythic, Secret, NewCommon, NewRare, NewEpic } -- ND dice share the epic-layout tables
local MODEL_WAIT = 60 -- seconds one wait for a model may take (Warm then waits again)

-- A cloned model's mesh and top texture arrive asynchronously, so a die that swaps in the moment its model exists shows
-- a bare body first and the design a beat later. Every model is preloaded once and swaps in only when it is ready.
local ready = {} -- model -> true once its meshes and textures are in memory
local warmed = {} -- typeId -> true
local meshParts: { [Instance]: { MeshPart } } = setmetatable({}, { __mode = "k" }) :: any -- template model -> its MeshParts, in GetDescendants order

function Visuals.Warm(typeId: string)
	if warmed[typeId] then
		return
	end
	warmed[typeId] = true
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("DiceModels", MODEL_WAIT)
		if not folder then
			return
		end
		for tier = 1, 7 do
			task.spawn(function()
				local model
				repeat -- a model that comes late must still show: without `ready` its die stays invisible
					model = folder:WaitForChild(typeId .. "_" .. tier, MODEL_WAIT)
				until model
				-- shortcut: a failed fetch still marks the model ready, so a bad asset never hides its die
				pcall(ContentProvider.PreloadAsync, ContentProvider, { model })
				ready[model] = true
			end)
		end
	end)
end

-- Shiny (profile.Dice[id].Shiny): the same die with a rainbow frame and sparkles. Only a look.
local SHINY_OVER = 1.004 -- the rainbow frame sits a hair outside the ornaments drawn on the normal one
local shinyFrame: (MeshPart | false)? = nil -- false = it could not be loaded: the die keeps its own frame

-- Does the local player's own die wear it? Menus and shows draw the player's own dice.
function Visuals.IsShiny(typeId: string): boolean
	local meta = NetClient.LastMeta
	for _, die in meta and meta.Dice or {} do
		if die.Id == typeId then
			return die.Shiny == true
		end
	end
	return false
end

local frameAsked = false
local function warmFrame()
	if frameAsked then
		return
	end
	frameAsked = true
	task.spawn(function()
		local ok, part = pcall(function()
			return AssetService:CreateMeshPartAsync(Content.fromUri(`rbxassetid://{ShinySprites.Frame}`))
		end)
		if ok then
			part.TextureID = ShinySprites.Rainbow.Image
			part.Material = Enum.Material.SmoothPlastic
			part.Reflectance = 0.05
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
			pcall(ContentProvider.PreloadAsync, ContentProvider, { part })
		end
		shinyFrame = if ok then part else false
	end)
end

local function sparkle(body: BasePart, scale: number)
	local quality, reduced = Quality.current()
	if quality == "Low" or reduced then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "ShinySparkle"
	e.Texture = ShinySprites.Sparkle.Image
	e.Color = ColorSequence.new(Color3.fromRGB(255, 240, 190))
	e.LightEmission, e.Brightness = 0.6, 2
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 1.9 * scale),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Lifetime = NumberRange.new(0.6, 1)
	e.Rate = 3
	e.Speed = NumberRange.new(0)
	e.Rotation = NumberRange.new(-12, 12)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.ZOffset = 1.5 * scale
	e.LockedToPart = true
	e.Parent = body
end

function Visuals.Size(_typeId: string): number
	return DICE_SIZE
end

-- Epic and the L/M/S dice share the "epic" fallback look and style table.
local function epicStyle(typeId: string)
	local style = Epic.Styles[typeId]
	if style then
		return style
	end
	for _, module in LM_STYLES do
		if module.Styles[typeId] then
			return module.Styles[typeId]
		end
	end
	return nil
end

local function findModel(typeId: string, tier: number): Model?
	local folder = ReplicatedStorage:FindFirstChild("DiceModels")
	return folder and folder:FindFirstChild(typeId .. "_" .. tier) :: Model?
end

-- Clones every MeshPart of the uploaded model onto the anchor, scaled from the model's authored edge to the anchor.
local function applyModel(anchor: BasePart, target: Instance, model: Model, typeId: string, shiny: boolean)
	local edge = Assets.EdgeById[typeId] or Assets.Edge[typeId:sub(1, 1)]
	local scale = anchor.Size.X / edge
	-- The template offsets are full-size even if the die arrives mid-animation.
	local owner = anchor:FindFirstAncestorOfClass("Model")
	local ownerScale = if owner then owner:GetScale() else 1
	if owner and ownerScale ~= 1 then
		owner:ScaleTo(1)
	end
	local meshes = meshParts[model]
	if meshes == nil then
		meshes = {}
		for _, part in model:GetDescendants() do
			if part:IsA("MeshPart") then
				table.insert(meshes, part)
			end
		end
		meshParts[model] = meshes
	end
	for _, part in meshes do
		local rainbow = shiny and shinyFrame and part.Name:match("_%d+_Trim$") ~= nil
		local mesh = (if rainbow then shinyFrame :: MeshPart else part):Clone()
		mesh.Name = part.Name
		mesh.Size = part.Size * scale * (if rainbow then SHINY_OVER else 1)
		mesh.CFrame = anchor.CFrame * CFrame.new(part.Position * scale)
		mesh.Parent = target
		if shiny and part.Name:match("_Body$") then
			sparkle(mesh, scale)
		end
	end
	if owner and ownerScale ~= 1 then
		owner:ScaleTo(ownerScale)
	end
	anchor.Transparency = 1
end

-- Overhaul dice (DiceOverhaul.Active) hover their floating ornament over the die: attach now, or when the asset arrives.
local ornQuality, ornReduced = nil :: string?, nil :: boolean?
local function attachOrnament(anchor: BasePart, typeId: string, visuals: Instance)
	if not DiceOverhaul.Active(typeId) or not DiceOverhaul.Charm[typeId] or OrnamentData.get(typeId) == nil then
		return
	end
	local q, reduced = Quality.current()
	if q ~= ornQuality or reduced ~= ornReduced then
		ornQuality, ornReduced = q, reduced
		OrnamentPlayer.SetQuality(q, reduced) -- phone Low / reduced motion
	end
	if OrnamentPlayer.Attach(anchor, typeId) then
		return
	end
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("DiceModels", MODEL_WAIT)
		if folder and folder:WaitForChild(typeId .. "_orn", MODEL_WAIT) and visuals.Parent == anchor then
			OrnamentPlayer.Attach(anchor, typeId)
		end
	end)
end

-- `shiny`: whether this die wears the look; nil = as the local player's own one does.
function Visuals.Apply(anchor: BasePart, typeId: string, tier: number, _color: Color3, shiny: boolean?)
	local wears = if shiny == nil then Visuals.IsShiny(typeId) else shiny
	local old = anchor:FindFirstChild("Visuals")
	if old then
		old:Destroy()
	end
	local visuals = Instance.new("Folder")
	visuals.Name = "Visuals"
	visuals.Parent = anchor
	DiceBodyAnim.Attach(anchor, typeId) -- idle / fire / cast of the die body (overhaul dice only)
	local epic = epicStyle(typeId)
	local style = epic or Rare.Styles[typeId] or Data.Styles[typeId]
	local target: Instance = visuals
	if style and style.Name then
		local variant = Instance.new("Model")
		variant.Name = string.format("%s_%02d", style.Name, tier)
		variant.WorldPivot = anchor.CFrame
		variant.Parent = visuals
		target = variant
	end
	Visuals.Warm(typeId)
	if wears then
		warmFrame()
	end
	-- Only the uploaded models are ever drawn: until this die's model is in memory the die stays invisible.
	anchor.Transparency = 1
	local model = findModel(typeId, tier)
	if model and ready[model] and (not wears or shinyFrame ~= nil) then
		applyModel(anchor, target, model, typeId, wears)
		attachOrnament(anchor, typeId, visuals)
		return
	end
	task.spawn(function()
		local arrived = model
		while visuals.Parent == anchor and not (arrived and ready[arrived] and (not wears or shinyFrame ~= nil)) do
			task.wait(0.05)
			arrived = findModel(typeId, tier)
		end
		if visuals.Parent == anchor then
			applyModel(anchor, target, arrived :: Model, typeId, wears)
			attachOrnament(anchor, typeId, visuals)
		end
	end)
end

return Visuals
