-- Builds the held weapon on every player's character: loads the uploaded weapon models once (Shared.WeaponAssets),
-- and on CharacterAdded and on every profile change clones the equipped one, welds it to the right arm with a Motor6D at
-- the grip (Shared.Weapons), and sets the character attribute WeaponId (replicates; the client controller plays the clips
-- from it). The model is massless, non-colliding and non-queryable. The old model is destroyed on re-equip and on death;
-- a respawn is a new character, so it simply rebuilds. A weapon whose asset id is 0 (not uploaded yet) sets the attribute
-- but holds no model.
local InsertService = game:GetService("InsertService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage.Shared.WeaponAssets)
local Weapons = require(ReplicatedStorage.Shared.Weapons)
local Net = require(script.Parent.Parent.Infrastructure.Net)
local ProfileService = require(script.Parent.ProfileService)
local WeaponPlayer = require(ReplicatedStorage.Shared.WeaponPlayer)
local Inventory = require(script.Parent.Parent.Config.Inventory)
local MatchService = require(script.Parent.MatchService)

local WeaponService = {}

local ATTR = "WeaponId"
local HELD = "HeldWeapon"
local R15_GRIP_Y = -0.1 -- tune: R15 grips at the hand, not at the arm's bottom edge (untested)
local LOAD_TRIES = 5
local HIT_LEAD = 0.3 -- seconds the hit check runs ahead of the clip's hit frame (tune with the hit sound's lateness)

local templates: { [string]: Model } = {}
local lastSwing: { [Player]: number } = {} -- os.clock() of each player's last accepted swing

local function paint(model: Model, id: string)
	local colours = Assets.Colors[id]
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local hex = colours and colours[(part.Name:gsub("%.%d+$", ""))]
			if hex then
				part.Color = Color3.fromHex(hex)
			end
			part.Material = Enum.Material.SmoothPlastic
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Massless = true
		end
	end
end

local function equippedId(player: Player): string
	local profile = ProfileService.Get(player)
	local id = profile and profile.Weapons and profile.Weapons.Equipped
	return if type(id) == "string" and Weapons.ById[id] then id else ""
end

local function clear(character: Model)
	local old = character:FindFirstChild(HELD)
	if old then
		old:Destroy()
	end
	character:SetAttribute(ATTR, nil)
end

-- Builds (or removes) the held model so the character matches the equipped id. Yields only for the arm wait.
local function refresh(player: Player)
	local character = player.Character
	if not character or not character.Parent then
		return
	end
	local id = equippedId(player)
	if id == "" then
		clear(character)
		return
	end
	local held = character:FindFirstChild(HELD)
	local template = templates[id]
	if character:GetAttribute(ATTR) == id and (template == nil or held ~= nil) then
		return -- already right (or nothing to build yet; the template load refreshes everyone)
	end
	clear(character)
	character:SetAttribute(ATTR, id)
	if template == nil then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Health <= 0 then
		return
	end
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local arm = character:WaitForChild(if r15 then "RightHand" else "Right Arm", 5) -- the limbs can arrive a moment after the humanoid on join
	if arm == nil or not arm:IsA("BasePart") or character.Parent == nil or character:FindFirstChild(HELD) then
		return
	end

	local data = Weapons.ById[id]
	local model = template:Clone()
	model.Name = HELD
	if data.Scale ~= 1 then
		model:ScaleTo(data.Scale)
	end
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if root == nil then
		model:Destroy()
		return
	end
	local grip = root.CFrame:ToObjectSpace(model:GetPivot()) -- the model origin (= the Grip) in the root's space
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= root then
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = root, part
			weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
		end
	end
	local pos, rot = data.GripPos, data.GripRotDeg
	local motor = Instance.new("Motor6D")
	motor.Name = "WeaponGrip"
	motor.Part0, motor.Part1 = arm, root
	motor.C0 = CFrame.new(pos[1], if r15 then R15_GRIP_Y else pos[2], pos[3])
		* CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
	-- RollDeg turns the weapon about its own blade axis; it lives on C1 so the animated wrist flex (Transform) keeps its axis
	motor.C1 = grip * CFrame.Angles(0, math.rad(-(data.RollDeg or 0)), 0)
	motor.Parent = root
	model:PivotTo(arm.CFrame * motor.C0) -- avoid a one-frame pop before the motor solves
	model.Parent = character

	humanoid.Died:Once(function()
		model:Destroy()
		character:SetAttribute(ATTR, nil)
	end)
end

-- WeaponSwing remote: a held weapon was swung. Checks the cooldown, then bumps the character attribute WeaponSwing, which the
-- other clients watch to play the swing. The hit lands HitFrame / Fps s later (hitAt): one check at that moment, from where the
-- character then stands, in the swinger's own match only (see Assets/Models/Weapons/WEAPON_SERVER_CONTRACT.md).
local function hitAt(player: Player, character: Model, id: string)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if player.Character ~= character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	local effects = Inventory.Weapons[id] and Inventory.Weapons[id].Effects
	if effects and equippedId(player) == id then
		local hit = MatchService.WeaponHit(player, Weapons.ById[id], effects, root.Position, root.CFrame.LookVector)
		if hit and hit.Enemies + hit.Portals + hit.Pillars + hit.Locks + hit.Objects > 0 then
			character:SetAttribute("WeaponHit", ((character:GetAttribute("WeaponHit") :: number?) or 0) + 1) -- clients play the hit sound
		end
	end
end

local function handleSwing(player: Player): (boolean, string?)
	local id = equippedId(player)
	if id == "" then
		return false, "NoWeapon"
	end
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or humanoid == nil or humanoid.Health <= 0 then
		return false, "NotAlive"
	end
	local now = os.clock()
	local mult = MatchService.RoomMult(player) -- a 2x room swings 2x as fast: the client cooldown is Cooldown / mult
	local cooldown = WeaponPlayer.ScaledSeconds(Weapons.ById[id].Cooldown, mult)
	if not WeaponPlayer.ServerAccepts(now, lastSwing[player], cooldown) then
		return false, "Cooldown"
	end
	lastSwing[player] = now
	character:SetAttribute("WeaponSwing", ((character:GetAttribute("WeaponSwing") :: number?) or 0) + 1)
	local data = Weapons.ById[id]
	-- HIT_LEAD: the check (and so the damage and the hit sound) fires a little before the visual contact, so it reads on time
	-- once the replication delay to the client is added.
	local hitSeconds = math.max(0, data.HitFrame / data.Fps - HIT_LEAD)
	task.delay(WeaponPlayer.ScaledSeconds(hitSeconds, mult), hitAt, player, character, id)
	return true, nil
end

local function loadTemplate(id: string, assetId: number)
	for attempt = 1, LOAD_TRIES do
		local ok, container = pcall(InsertService.LoadAsset, InsertService, assetId)
		if ok then
			local model = container:FindFirstChildOfClass("Model")
			if model then
				model.Parent = nil
				paint(model, id)
				templates[id] = model
				container:Destroy()
				for _, player in Players:GetPlayers() do
					task.spawn(refresh, player)
				end
				return
			end
			container:Destroy()
		end
		task.wait(attempt * 2)
	end
	warn(("[WeaponService] cannot load %s (asset %d)"):format(id, assetId))
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		-- the body parts and the profile may not exist yet: wait for the humanoid, then build
		if character:WaitForChild("Humanoid", 10) and player.Character == character then
			refresh(player)
		end
	end)
	if player.Character then
		task.spawn(refresh, player)
	end
end

function WeaponService.Init()
	for id, assetId in Assets.Models do
		if assetId ~= 0 and Weapons.ById[id] then
			task.spawn(loadTemplate, id, assetId)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		lastSwing[player] = nil
	end)
	Net.Handle("WeaponSwing", handleSwing)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	-- an equip (MarkChanged) or a profile finishing its load re-checks that player's character
	ProfileService.Changed:Connect(refresh)
	ProfileService.LoadStateChanged:Connect(refresh)
end

return WeaponService
