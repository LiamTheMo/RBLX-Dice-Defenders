-- LOBBY ONLY: each player's first equipped dice (server attribute LobbyDice, Services/LobbyDiceService) float small behind
-- them with the die's real model, its idle effects, and its trait and name above. Layout / smoothing / LOD live in
-- Shared/LobbyFollowerLogic (headless-tested). One Heartbeat serves every player; dice are built when the equipped list or
-- the character changes, never per frame, and torn down on match start, character reset, player leave or the setting off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Display = require(ReplicatedStorage.Shared.Display)
local Logic = require(ReplicatedStorage.Shared.LobbyFollowerLogic)
local DiceVisuals = require(script.Parent.Dice.Visuals)
local DiceBodyAnim = require(script.Parent.Effects.Dice.DiceBodyAnim)
local Effects = require(script.Parent.Effects.Dice)
local Quality = require(script.Parent.Effects.Dice.Quality)
local FxCore = require(script.Parent.Effects.FxCore)
local IdleRegistry = require(script.Parent.Effects.Dice.IdleRegistry)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local RarityCell = require(script.Parent.RarityCell)
local TraitVisual = require(script.Parent.TraitVisual)
local TraitDefs = require(ReplicatedStorage.Shared.TraitDefs)

-- Same rarity colours as the bag cells (Bag/Parts.RarityColor), copied so the lobby does not load that large module.
local RARITY_COLOR = {
	Common = Color3.fromRGB(170, 170, 185),
	Uncommon = Color3.fromRGB(90, 205, 125),
	Rare = Color3.fromRGB(80, 150, 255),
	Epic = Color3.fromRGB(170, 100, 240),
	Legendary = Color3.fromRGB(249, 199, 53),
	Mythic = Color3.fromRGB(247, 142, 236),
	Secret = Color3.fromRGB(255, 111, 111),
}

local LobbyFollowers = {}

local LOD_SECONDS = 0.25
local HYSTERESIS = 10 -- studs: an existing set is dropped only this far beyond FULL_RANGE
local localPlayer = Players.LocalPlayer

type Die = {
	id: string,
	model: Model,
	anchor: BasePart,
	pos: Vector3,
	phase: number,
	key: string,
	fxBase: BasePart, -- the idle effects' anchor: follows pos and the player's yaw, never spins with the die
}
type State = { value: string, hrp: BasePart?, dice: { Die }, lod: string }

local states: { [Player]: State } = {}
local folder: Folder
local iconGui: { [string]: BillboardGui } = {} -- template per die id (cloned per die)
local lodAt = 0
-- One persistent idle per follower die (IdleRegistry): built once when the die is near, anchored on its fxBase so the particles
-- travel with the die, removed the moment the die is destroyed / goes out of range / the quality changes.
local idles = IdleRegistry.new(os.clock)

local function iconTemplate(id: string): BillboardGui
	local g = iconGui[id]
	if g then
		return g
	end
	g = Instance.new("BillboardGui")
	g.Name = "FollowerName"
	g.Size = UDim2.fromScale(2.4, 0.5) -- studs
	g.StudsOffsetWorldSpace = Vector3.new(0, Logic.ICON_RISE, 0)
	g.AlwaysOnTop = false
	g.LightInfluence = 0
	g.MaxDistance = 50
	g.ResetOnSpawn = false
	local info = Display.Dice[id]
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = if info then info.Name else id
	label.TextColor3 = Color3.new(1, 1, 1) -- the gradient below paints it
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	label.Parent = g
	Instance.new("UIGradient").Parent = label -- animated per clone: see animateName
	iconGui[id] = g
	return g
end

-- Clones do not share the template's animation: register each clone's gradient on the shared rarity clock.
local function animateName(gui: BillboardGui, id: string)
	local info = Display.Dice[id]
	local base = RARITY_COLOR[if info then info.Rarity else ""] or RARITY_COLOR.Common
	local pal = RarityCell.palette(base).Rim -- same moving diagonal stripes as the dice cells' rim
	local label = gui:FindFirstChildOfClass("TextLabel")
	local gradient = label and label:FindFirstChildOfClass("UIGradient")
	if gradient then
		RarityCell.animateGradient(gradient, pal[1], pal[2])
	end
end

-- The die's trait (icon and name in its rarity's colours) right above the die's name.
local function traitTag(parent: BasePart, traitId: string?)
	local trait = TraitDefs.ById[traitId or ""]
	if not trait then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = "FollowerTrait"
	g.Size = UDim2.fromScale(2.4, 0.42) -- studs
	g.StudsOffsetWorldSpace = Vector3.new(0, Logic.ICON_RISE + 0.46, 0)
	g.AlwaysOnTop = false
	g.LightInfluence = 0
	g.MaxDistance = 50
	g.ResetOnSpawn = false
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0.02, 0)
	row.Parent = g
	local icon = TraitVisual.Create(g, UDim2.new(), UDim2.fromScale(1, 1), 1)
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	TraitVisual.Set(icon, trait.Id)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.LayoutOrder = 1
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromScale(0, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = trait.Name
	label.TextColor3 = Color3.new(1, 1, 1) -- the gradient paints it
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	label.Parent = g
	TraitVisual.Gradient(label, trait.Rarity)
	g.Parent = parent
end

local function stopFx(d: Die, reason: string)
	idles.Remove(d.key, reason)
end

local function destroyDice(st: State)
	for _, d in st.dice do
		stopFx(d, "destroy") -- before the parts go: the emitters leave their anchor first
		Effects.Forget(d.key)
		DiceBodyAnim.Detach(d.anchor)
		d.model:Destroy()
		d.fxBase:Destroy()
	end
	table.clear(st.dice)
end

local function drop(player: Player)
	local st = states[player]
	if st then
		destroyDice(st)
		states[player] = nil
	end
end

local function build(player: Player, st: State, start: Vector3)
	local ids, traits = Logic.parse(st.value)
	for i, id in ids do
		local info = Display.Dice[id]
		if info then -- unknown ids (stale attribute) are skipped
			local model = Instance.new("Model")
			model.Name = id
			local anchor = Instance.new("Part")
			anchor.Name = "Anchor"
			anchor.Size = Vector3.one * Logic.DIE_SIZE
			anchor.Transparency = 1
			anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow =
				true, false, false, false, false
			anchor.CFrame = CFrame.new(start)
			anchor.Parent = model
			model.PrimaryPart = anchor
			model.DescendantAdded:Connect(function(part) -- uploaded meshes arrive async: keep them still and inert
				if part:IsA("BasePart") then
					part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
						true, false, false, false, false
				end
			end)
			model.Parent = folder
			local nameGui = iconTemplate(id):Clone()
			nameGui.Parent = anchor
			animateName(nameGui, id)
			traitTag(anchor, traits[id])
			DiceVisuals.Apply(anchor, id, 1, info.Color)
			local fxBase = Instance.new("Part")
			fxBase.Name = "IdleAnchor"
			fxBase.Size = Vector3.one * 0.2
			fxBase.Transparency = 1
			fxBase.Anchored, fxBase.CanCollide, fxBase.CanQuery, fxBase.CanTouch, fxBase.CastShadow =
				true, false, false, false, false
			fxBase.CFrame = CFrame.new(start)
			fxBase.Parent = folder
			table.insert(st.dice, {
				id = id,
				model = model,
				anchor = anchor,
				pos = start,
				phase = math.random() * 6.28,
				key = `lf:{player.UserId}:{i}`,
				fxBase = fxBase,
			})
		end
	end
end

local function startFx(d: Die, reduced: boolean, qkey: string)
	idles.Create(d.key, `{d.id}|{qkey}`, function()
		local base = d.fxBase
		local _, cancel = Effects.Play(d.id, "idle", {
			cf = base.CFrame,
			dieSize = Logic.DIE_SIZE,
			anchor = base,
			follow = function()
				return if base.Parent then base.CFrame else nil
			end,
			parent = workspace,
			dieKey = d.key,
			context = "lobby", -- ground light pools keep their full size here (IdleRegistry.poolScale)
			reducedMotion = reduced,
		})
		return cancel
	end, d.fxBase)
end

local function lobbyOn(): boolean
	return SettingsLogic.get("lobbyDice") ~= "Off" and localPlayer:GetAttribute("InMatch") ~= true
end

local function step(dt: number)
	local now = os.clock()
	local on = lobbyOn() and not FxCore.switchedOff("FxNoLobbyDice")
	for player, st in states do
		if not on or player.Parent == nil then
			drop(player)
		end
	end
	if not on then
		return
	end
	local camera = workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else Vector3.zero
	local reduced = SettingsLogic.get("reducedMotion") == true
	local qkey = Quality.current(reduced) .. (if reduced then "r" else "")
	idles.Step(now)
	local live: { Player } = {}
	local entries = {}
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		local value = player:GetAttribute(Logic.ATTRIBUTE) -- traits included: a reroll rebuilds too
		local st = states[player]
		local equipped = (st ~= nil and st.value == value) or #Logic.parse(value) > 0 -- a state exists only for a valid list
		if
			hrp
			and hrp:IsA("BasePart")
			and hum
			and hum.Health > 0
			and equipped
			and player:GetAttribute("InMatch") ~= true
			and (player == localPlayer or SettingsLogic.get("lobbyDice") == "All")
		then
			if st and (st.value ~= value or st.hrp ~= hrp) then
				drop(player) -- new equip list, respawn or character reset: rebuild
				st = nil
			end
			local dist = (hrp.Position - camPos).Magnitude
			if st then
				dist -= HYSTERESIS
			end
			table.insert(live, player)
			table.insert(entries, { dist = dist, isLocal = player == localPlayer })
			if st == nil then
				st = { value = value, hrp = hrp, dice = {}, lod = "off" }
				states[player] = st
			end
		else
			drop(player)
		end
	end
	if now - lodAt >= LOD_SECONDS then
		lodAt = now
		local q = Quality.current()
		local lods = Logic.lod(entries, q == "Low")
		for i, player in live do
			local st = states[player] :: State
			st.lod = lods[i]
			if st.lod == "off" then
				destroyDice(st) -- out of range: rebuilt when back inside
			end
		end
	end
	for _, player in live do
		local st = states[player] :: State
		local hrp = st.hrp :: BasePart
		if st.lod ~= "off" then
			if #st.dice == 0 then
				build(player, st, hrp.Position)
			end
			local look = hrp.CFrame.LookVector
			local yaw = Logic.yawOf(look.X, look.Z)
			local offsets = Logic.slotOffsets(#st.dice)
			local rp = hrp.Position
			for i, d in st.dice do
				local tx, ty, tz = Logic.worldTarget(rp.X, rp.Y, rp.Z, yaw, offsets[i])
				local bob = if reduced then 0 else math.sin(now * 2 + d.phase) * 0.12
				local target = Vector3.new(tx, ty + bob, tz)
				if (target - d.pos).Magnitude > Logic.SNAP_DISTANCE then
					d.pos = target
				else
					d.pos = d.pos:Lerp(target, Logic.alpha(dt, i))
				end
				local spin = if reduced then yaw else now * 0.9 + d.phase
				d.model:PivotTo(CFrame.new(d.pos) * CFrame.Angles(0, spin, 0))
				-- the props' front (+Z) looks backwards, to whoever walks or films behind the player
				d.fxBase.CFrame = CFrame.new(d.pos) * CFrame.Angles(0, yaw, 0)
				if st.lod == "full" then
					startFx(d, reduced, qkey) -- idempotent: builds once, swaps only when the quality changes
				else
					stopFx(d, "lod")
				end
			end
		end
	end
end

function LobbyFollowers.Start()
	folder = Instance.new("Folder")
	folder.Name = "LobbyFollowers"
	folder.Parent = workspace
	Players.PlayerRemoving:Connect(drop)
	RunService.Heartbeat:Connect(step)
end

return LobbyFollowers
