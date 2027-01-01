-- Client-only world (ground, path, cell pads) and the dice on the board, plus tap
-- to merge. Pure presentation: the server validates every Merge. The arena is only
-- in the workspace while a run is playing; between runs players walk the lobby map.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Display = require(ReplicatedStorage.Shared.Display)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Worlds = require(ReplicatedStorage.Shared.Worlds)
local NetClient = require(script.Parent.NetClient)
local DiceVisuals = require(script.Parent.Dice.Visuals)
local SewnBadge = require(script.Parent.Dice.SewnBadge)
local EnemyRig = require(script.Parent.EnemyRig)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local PerformanceMode = require(script.Parent.PerformanceMode)
local RaidRide = require(script.Parent.RaidRide)
local PortalFx = require(script.Parent.Effects.PortalFx)
local SchoolAudio = require(script.Parent.Effects.SchoolAudio)
local BondFx = require(script.Parent.Effects.BondFx)
local LockFx = require(script.Parent.Effects.LockFx)
local PropShow = require(script.Parent.Effects.PropShow)
local PropMotion = require(script.Parent.Effects.Dice.PropMotion)
local BurnFx = require(script.Parent.Effects.BurnFx)
local CullingFx = require(script.Parent.Effects.CullingFx)
local RaidFx = require(script.Parent.Effects.RaidFx)
local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local LegendaryFx = require(script.Parent.Effects.NewDice.LegendaryFx)
local CommonsFx = require(script.Parent.Effects.NewDice.CommonsFx)
local RareFx = require(script.Parent.Effects.NewDice.RareFx)
local MythicSecretFx = require(script.Parent.Effects.NewDice.MythicSecretFx)
local DiceWiring = require(script.Parent.Effects.DiceWiring)

local BoardView = {}

local WARM_BATCH = 4 -- dice whose models are warmed per frame at start
local CELLS = Layout.COLS * Layout.ROWS
local SELECT_COLOR = Color3.fromRGB(255, 220, 60)
local PARTNER_COLOR = Color3.fromRGB(80, 220, 230)
local DANGER_COLOR = Color3.fromRGB(255, 40, 60) -- a die on a cell the raid boss is about to cut
local PARTNER_OUTLINE = Color3.new(1, 1, 1) -- distinct from every type colour
local LIFT = 0.8
local MIN_DIE_SCALE = 0.001
local SHRINK_TIME = 0.1
local EXPAND_TIME = 0.25
local SWING_TIME = 0.75 -- the war wagon's board turns round

-- Portal palette is keyed by ROLE. Route start = spawn (enemies enter), route end = exit (R9). To swap which
-- end gets which palette, swap these two constants.
local START_ROLE = "spawn"
local END_ROLE = "exit"
-- Route points are at Layout.Y (0.8 above the route top). The rim leans 65 deg: its lowest point is ~1.7 below
-- the portal centre, so a centre 1.25 above that height keeps it ~0.35 above the strip.
local PORTAL_LIFT = 1.25

local pads = {} -- cell -> the pad's glow quad (Neon, transparent until selected)
local portals = {} -- live PortalFx handles of the current arena
local dice = {} -- cell -> { model, part, pad, highlight, lifted, key }
local allyDice = {}
local seat, arenaKey = 1, "Solo" -- arenaKey: "Solo" | "Coop" | "Duel" (Layout.ArenaOf)
local worldId = 1 -- which world's map set the arena clones (snapshot.World)
local animations = {} -- die -> current transition
local board = {} -- latest Board from State
local playing = false
local selected: number? = nil
local dragging: { from: number, input: InputObject, key: string }? = nil -- key: the die in the hand (type + pips)
local canMove = false -- the raid boss fight: a die may be dropped on an empty cell (snapshot.CanMove)
local canSwap = false -- The Culling: dropped on a die it cannot merge with, the two change places (snapshot.CanSwap)
local arriving: { [number]: string } = {} -- cell -> the die (type + pips) I just sent there, so it lands without a summon effect
local danger: { [number]: boolean } = {} -- cells of my board under a red mark
local swings: { [number]: { at: number, dice: any, pads: { { model: Model, home: CFrame } } } } = {} -- seat -> its board is turning
local turns: { [number]: number } = {} -- seat -> how often its board has turned
local guiding = false -- a merge hint is up (first match, danger, Duo Merge): its two dice are lit
local guides = {} -- who wants it: { [name] = true }
local diceFolder: Folder
local root: Folder, arena: Folder
local rayParams = RaycastParams.new()

local function makePart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function world(): Folder
	local folder = workspace:FindFirstChild("ClientWorld")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "ClientWorld"
		folder.Parent = workspace
	end
	return folder
end

local function buildWorld()
	if arena then
		for _, collection in { dice, allyDice } do
			for _, die in collection do
				die.model:Destroy()
			end
			table.clear(collection)
		end
		table.clear(animations)
		table.clear(pads)
		for _, portal in portals do
			portal.destroy() -- return pooled meshes before the arena (and their parent) is destroyed
		end
		table.clear(portals)
		table.clear(swings)
		table.clear(turns)
		LockFx.Clear()
		BurnFx.Clear()
		RaidFx.Clear()
		RaidRide.Clear()
		arena:Destroy()
	end
	root = world()
	arena = Instance.new("Folder") -- parented by render() only while playing
	arena.Name = "Arena"

	-- ReplicatedStorage.Maps holds the map for each world and mode.
	local maps = ReplicatedStorage:WaitForChild("Maps", 10)
	local source = maps
	for _, name in Layout.MapPath(arenaKey, worldId) do
		source = source and source:FindFirstChild(name)
	end
	if source == nil then
		warn(
			"BoardView: ReplicatedStorage.Maps is missing the map "
				.. table.concat(Layout.MapPath(arenaKey, worldId), ".")
		)
	end
	local map = if source then source:Clone() else Instance.new("Model")
	map.Name = "Map"
	if source then
		map:PivotTo(map:GetPivot() + Vector3.new(Layout.MapShift(arenaKey, worldId), 0, 0))
	end
	PerformanceMode.Watch(map)
	map.Parent = arena
	RaidRide.Bind(
		map,
		arena,
		source and source.Parent and source.Parent:FindFirstChild(arenaKey .. "Stops"),
		arenaKey,
		seat,
		worldId
	)
	if source and (worldId <= 3 or worldId >= 7) then
		SchoolAudio.BindWorld(map, worldId)
	elseif source and worldId == 4 then
		SchoolAudio.Bind(map)
	elseif source and worldId == 5 then
		SchoolAudio.BindShibuya(map)
	elseif source and worldId == 6 then
		SchoolAudio.BindCulling(map)
		CullingFx.Bind(map)
	end
	-- The arena's own sea (a clone of the lobby's, so the match never shows the lobby water): scroll its textures
	-- exactly like Lobby_v3.Effects.Water does. Tweens die with the cloned textures when the arena is destroyed.
	local sea = map:FindFirstChild("Water")
	for name, scroll in { Vfx_WaterTexture = { 24, -1 }, Vfx_WaterCaustics = { 16, 1 } } do
		local tex = sea and sea:FindFirstChild(name)
		if tex then
			TweenService:Create(
				tex,
				TweenInfo.new(scroll[1], Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
				{ OffsetStudsU = scroll[2] * tex.StudsPerTileU }
			):Play()
		end
	end

	-- Portals sit on the ends of the route and face the board camera (coop camera when two players share the arena, this seat's camera in a duel).
	local portalsFolder = Instance.new("Folder")
	portalsFolder.Name = "Portals"
	portalsFolder.Parent = arena
	local cameraPos = Layout.CameraFor(arenaKey, seat, Worlds.LayoutOf(worldId)).Position
	local function addPortal(point: Vector3, role)
		table.insert(
			portals,
			PortalFx.Spawn(portalsFolder, point + Vector3.yAxis * PORTAL_LIFT, cameraPos, role, function()
				return SettingsLogic.get("reducedMotion") == true
			end)
		)
	end
	-- Turning scenery (portal swirls, drifting spirals): each is 3-fold symmetric, so a repeating 120 degree turn never jumps.
	if SettingsLogic.get("reducedMotion") ~= true then
		for _, part in map:GetDescendants() do
			if part:IsA("BasePart") and part:GetAttribute("Spin") then
				TweenService:Create(
					part,
					TweenInfo.new(part:GetAttribute("Spin"), Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
					{ CFrame = part.CFrame * CFrame.Angles(0, 0, math.rad(120)) }
				):Play()
			end
		end
	end
	-- A map with its own entrance and exit effects sets OwnPortals.
	if map:GetAttribute("OwnPortals") ~= true then
		for lane = 1, if arenaKey == "Solo" then 1 else 2 do
			local points = Layout.Path(lane, arenaKey)
			addPortal(points[1], START_ROLE)
			if lane == 1 or arenaKey == "Duel" then
				addPortal(points[#points], END_ROLE)
			end
		end
	end

	-- This seat's pads: tap targets (Cell attribute) and a glow quad for the selection state.
	local padsRoot = map:FindFirstChild("Pads")
	local rayTargets = {}
	for i = 1, CELLS do
		local model = padsRoot and padsRoot:FindFirstChild(string.format("Pad_%03d", i + (seat - 1) * CELLS))
		local glow = model and model:FindFirstChild("Pad_GlowActive")
		if model then
			for _, name in { "Pad_Base", "Pad_Ring", "Pad_Inset" } do
				local piece = model:FindFirstChild(name)
				if piece then
					piece:SetAttribute("Cell", i)
				end
			end
			table.insert(rayTargets, model)
		end
		pads[i] = glow
	end
	diceFolder = Instance.new("Folder")
	diceFolder.Name = "Dice"
	diceFolder.Parent = arena
	table.insert(rayTargets, diceFolder)
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = rayTargets
end

local function positionDie(die)
	local height = die.part.Size.Y / 2 + (if die.lifted then LIFT else 0)
	die.model:PivotTo(die.pad * CFrame.new(0, height, 0) + (die.sway or Vector3.zero))
end

local function scaleDie(die, scale: number)
	die.model:ScaleTo(scale)
	positionDie(die)
end

local function applyDie(die, entry)
	die.model:ScaleTo(1)
	die.part.Size = Vector3.one * DiceVisuals.Size(entry.T)
	positionDie(die)
	local style = Display.Dice[entry.T]
	DiceVisuals.Apply(die.part, entry.T, entry.P, if style then style.Color else Color3.new(1, 1, 1), entry.Sh == true)
	SewnBadge.Set(die.part, entry.Sw)
end

-- A die's identity on the board: a Patchwork is another die once something new is sewn in.
local function keyOf(entry): string
	return entry.T .. entry.P .. (if entry.Sw then table.concat(entry.Sw) else "")
end

local function hideDie(die)
	animations[die] = nil
	die.model.Parent = nil
	die.lifted = false
end

local function animateDie(die, now: number, shrinking: boolean, result)
	animations[die] = {
		start = now,
		from = die.model:GetScale(),
		shrink = if shrinking then SHRINK_TIME else 0,
		swapped = not shrinking,
		result = result,
	}
	if not shrinking then
		scaleDie(die, MIN_DIE_SCALE)
	end
end

local function stepAnimations()
	if next(animations) == nil then
		return
	end
	local now = os.clock()
	local still = SettingsLogic.get("reducedMotion")
	for die, animation in animations do
		local elapsed = if still then math.huge else now - animation.start
		if elapsed < animation.shrink then
			local t = elapsed / animation.shrink
			scaleDie(die, animation.from + (MIN_DIE_SCALE - animation.from) * t * t)
		else
			if not animation.swapped then
				if not animation.result then
					hideDie(die)
					continue
				end
				applyDie(die, animation.result)
				animation.swapped = true
			end
			local t = math.min(1, (elapsed - animation.shrink) / EXPAND_TIME)
			scaleDie(die, 1 - (1 - MIN_DIE_SCALE) * (1 - t) ^ 2)
			if t == 1 then
				animations[die] = nil
			end
		end
	end
end

local function padOf(cell: number, side: number): CFrame
	local c = Layout.CellPosition(cell, side, arenaKey)
	return CFrame.new(c.X, Layout.PadTop, c.Z) * CFrame.Angles(0, Layout.DiceYaw(arenaKey, seat), 0)
end

-- The war wagon's board of `side` has turned by half (server RaidTravel.Turn): cell i holds what 16 - i held. The dice go with it, and
-- `before`, the board as it was, is turned too, so no die counts as new. Chained dice, and those across from them, stayed.
local function swing(side: number, before: { [number]: any }, collection: { [number]: any })
	for a = 1, CELLS // 2 do
		local b = CELLS + 1 - a
		local x, y = before[a], before[b]
		if not (x and x.L) and not (y and y.L) then
			before[a], before[b] = y, x
			collection[a], collection[b] = collection[b], collection[a]
			for _, cell in { a, b } do
				local die = collection[cell]
				if die then
					die.pad = padOf(cell, side)
					if side == seat then
						die.part:SetAttribute("Cell", cell)
					end
				end
			end
		end
	end
	if SettingsLogic.get("reducedMotion") then
		for _, die in collection do
			positionDie(die)
		end
		return
	end
	local list = {}
	local folder = arena:FindFirstChild("Map") and arena.Map:FindFirstChild("Pads")
	for i = 1, CELLS do
		local model = folder and folder:FindFirstChild(string.format("Pad_%03d", i + (side - 1) * CELLS))
		if model then
			local old = swings[side]
			table.insert(list, { model = model, home = if old then old.pads[#list + 1].home else model:GetPivot() })
		end
	end
	swings[side] = { at = os.clock(), dice = collection, pads = list }
end

local function stepSwings()
	for side, turn in swings do
		local t = math.min(1, (os.clock() - turn.at) / SWING_TIME)
		local left = math.pi * (1 - t) ^ 3
		local middle = Layout.CellPosition(8, side, arenaKey)
		local spin = CFrame.Angles(0, left, 0)
		for _, pad in turn.pads do
			local arm = pad.home.Position - Vector3.new(middle.X, pad.home.Y, middle.Z)
			pad.model:PivotTo(pad.home + (spin * arm - arm))
		end
		for _, die in turn.dice do
			local arm = die.pad.Position - Vector3.new(middle.X, die.pad.Y, middle.Z)
			die.sway = if t < 1 then spin * arm - arm + Vector3.yAxis * 1.6 * math.sin(math.pi * t) else nil
			positionDie(die)
		end
		if t == 1 then
			swings[side] = nil
		end
	end
end

local function makeDie(cell: number, side: number)
	local model = Instance.new("Model")
	model.Name = "Die" .. cell
	local body = makePart(model, "Body", Vector3.one, CFrame.identity, Color3.new(1, 1, 1))
	body.CanQuery = true
	if side == seat then
		body:SetAttribute("Cell", cell)
	end
	model.PrimaryPart = body
	local highlight = Instance.new("Highlight")
	highlight.Adornee = model
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Enabled = false
	highlight.Parent = model
	return {
		model = model,
		part = body,
		pad = padOf(cell, side),
		highlight = highlight,
		lifted = false,
		key = "",
	}
end

-- A die the black water touched (server Rules/RaidPlay Flood) stands in a dark, wet skin until it is merged.
local function setTaint(die, on: boolean?)
	if on and not die.taint then
		local skin = Instance.new("Highlight")
		skin.Name, skin.Adornee = "Taint", die.model
		skin.FillColor, skin.FillTransparency = Color3.fromRGB(6, 26, 24), 0.35
		skin.OutlineColor, skin.OutlineTransparency = Color3.fromRGB(70, 214, 170), 0.1
		skin.DepthMode = Enum.HighlightDepthMode.Occluded
		skin.Parent = die.model
		die.taint = skin
	elseif not on and die.taint then
		die.taint:Destroy()
		die.taint = nil
	end
end

local function canMerge(a: number, b: number): boolean
	local x, y = board[a], board[b]
	if a == b or not x or not y or x.P ~= y.P or x.L or y.L then
		return false
	end
	local jx, jy = Display.Dice[x.T], Display.Dice[y.T]
	if (jx and jx.Joker == true) ~= (jy and jy.Joker == true) then
		return true -- a Joker copies any die of its pip, pip 7 included (Rules/Board.CheckCopy)
	end
	if (jx and jx.Sews) or (jy and jy.Sews) then
		return true -- Patchwork sews in any die of its pip, pip 7 included (Rules/Board.CheckSew)
	end
	return x.T == y.T and x.P <= 6
end

-- Whether the die of cell a may be dropped on cell b: a merge, or in a raid a step to an empty cell or a swap.
local function canDrop(a: number, b: number): boolean
	local die, other = board[a], board[b]
	if canMerge(a, b) then
		return true
	end
	return a ~= b and die ~= nil and not die.L and (if other then canSwap and not other.L else canMove)
end

-- The first two cells that merge, for the first-match hint; nil while a die is held.
local function guideCells(): (number?, number?)
	if dragging then
		return nil, nil
	end
	for a = 1, CELLS do
		for b = a + 1, CELLS do
			if canMerge(a, b) then
				return a, b
			end
		end
	end
	return nil, nil
end

local function refreshPads()
	local guideA, guideB
	if guiding then
		guideA, guideB = guideCells()
	end
	for i = 1, CELLS do
		local glow = pads[i]
		if glow then
			if selected == i or i == guideA or i == guideB then
				glow.Color, glow.Transparency = SELECT_COLOR, 0.1
			elseif
				selected and (canMerge(selected, i) or (not board[i] and canDrop(selected, i) and not danger[i]))
			then
				glow.Color, glow.Transparency = PARTNER_COLOR, 0.1
			else
				glow.Transparency = 1
			end
		end
		local die = dice[i]
		if die and board[i] then
			local isSelected = selected == i
			local isPartner = not isSelected and selected ~= nil and canMerge(selected, i)
			local isGuide = i == guideA or i == guideB
			die.highlight.Enabled = isSelected or isPartner or isGuide or danger[i] == true
			die.highlight.OutlineColor = if isSelected or isGuide
				then SELECT_COLOR
				elseif isPartner then PARTNER_OUTLINE
				else DANGER_COLOR
			if die.lifted ~= isSelected then
				die.lifted = isSelected
				positionDie(die)
			end
		end
	end
end

-- Per-world look: a map model may carry Lighting properties as attributes (Brightness, Ambient, ClockTime ...) and a
-- Sky / Atmosphere child. They apply on this client while its arena shows and the lobby's values come back after.
-- Nothing set: the map just inherits the lobby look. Client-side, so other sessions never see it.
local LOOK_CLASSES = { "Sky", "Atmosphere" }
local lookMap: Instance?
local lookSaved: { [string]: any } = {}
local lookSwapped: { Instance } = {} -- the lobby's Sky/Atmosphere, parked while the map's own are in use
local lookAdded: { Instance } = {}
local lookEffects: { [Instance]: { [string]: any } } = {} -- effect -> its lobby property values, put back after the match
-- The arena's own grade over the lobby look (*tune*): the lobby's warm sun reads peach on the pale arena stone, so the match
-- cools the sun, the haze and the tint a little. A map's own attributes / Sky / Atmosphere still win.
local ARENA_LOOK = {
	{ class = "Lighting", props = { ColorShift_Top = Color3.fromRGB(242, 240, 238) } },
	{ class = "Atmosphere", props = { Decay = Color3.fromRGB(165, 155, 150), Color = Color3.fromRGB(208, 206, 208) } },
	{ class = "ColorCorrectionEffect", props = { TintColor = Color3.fromRGB(250, 246, 242) } },
}

local function restoreLook()
	for _, inst in lookAdded do
		inst:Destroy()
	end
	for _, inst in lookSwapped do
		inst.Parent = Lighting
	end
	for prop, value in lookSaved do
		Lighting[prop] = value
	end
	-- last: a map attribute saved the already-graded value
	for inst, saved in lookEffects do
		for prop, value in saved do
			inst[prop] = value
		end
	end
	lookEffects = {}
	lookMap, lookSaved, lookSwapped, lookAdded = nil, {}, {}, {}
end

local function setLook(map: Instance?)
	if map == lookMap then
		return
	end
	restoreLook()
	if map == nil then
		return
	end
	lookMap = map
	for _, grade in ARENA_LOOK do
		local inst = if grade.class == "Lighting" then Lighting else Lighting:FindFirstChildOfClass(grade.class)
		if inst then
			lookEffects[inst] = {}
			for prop, value in grade.props do
				lookEffects[inst][prop] = inst[prop]
				inst[prop] = value
			end
		end
	end
	for prop, value in map:GetAttributes() do
		-- "Class.Property" sets a post effect / atmosphere property (restored after the match); a bare name is a Lighting property
		local class, effectProp = string.match(prop, "^(%w+)%.(%w+)$")
		local inst = if class then Lighting:FindFirstChildOfClass(class) else Lighting
		local name = effectProp or prop
		local target: any = inst
		local ok, current = pcall(function()
			return target[name]
		end)
		if inst and ok and typeof(current) == typeof(value) then
			if class then
				lookEffects[inst] = lookEffects[inst] or {}
				if lookEffects[inst][name] == nil then
					lookEffects[inst][name] = current
				end
			else
				lookSaved[name] = current
			end
			target[name] = value
		end
	end
	for _, class in LOOK_CLASSES do
		local own = map:FindFirstChildOfClass(class)
		if own then
			local old = Lighting:FindFirstChildOfClass(class)
			if old then
				old.Parent = nil
				table.insert(lookSwapped, old)
			end
			local copy = own:Clone()
			copy.Parent = Lighting
			table.insert(lookAdded, copy)
		end
	end
end

-- The one merge hook for id-keyed cues (each id belongs to one group, so no die plays two). EpicCues and LegendaryFx keep
-- their own board-snapshot merge cues: they also reset stateful rings / accents and (Legendary) wait for the shrink swap.
local function copyCard(side: number)
	return PropMotion.keys({
		{ 0.35, { y = 6, lean = 0.6, s = 1 } },
		{ 0.65, { x = side * 3.4, y = 4.2, roll = side * 0.25 } },
		{ 1, { x = side * 4, y = 3.6, s = 0.9 }, "line" },
	}, 0.02, 0.7)
end
local JOKER_COPY = { -- the Joker's card flips up and splits in two: it became the die it was dropped on
	{
		"MrgCard",
		PropMotion.keys({
			{ 0, { y = 2, lean = 0.6, yaw = -3, s = 0.4 } },
			{ 0.3, { y = 6, yaw = 0, s = 1.15 }, "back" },
			{ 0.42, { s = 0.9 }, "line" },
		}, 0.08, 0.85),
	},
	{ "MrgCard", copyCard(1) },
	{ "MrgCard", copyCard(-1) },
}

local function mergeCues(id: string, cellPosition: Vector3, reduced: boolean, key: string, pips: number)
	local size = DiceVisuals.Size(id)
	Feedback.Play(if id == "M05" then "JokerCopy" else "MergeSnap", "sfxVolume")
	if id == "M05" and not reduced then
		PropShow.Play(cellPosition, 1.2, JOKER_COPY)
	end
	local cf = CFrame.new(cellPosition + Vector3.new(0, size + Layout.PadTop - Layout.Y, 0))
	if DiceWiring.Merge(id, cf, reduced, size, key, pips) then -- the unified profile's merge replaces the old cue
		return
	end
	for _, group in { CommonsFx, RareFx, MythicSecretFx } do
		group.Merge(id, cf, reduced, size / 5)
	end
end

-- A change no merge makes: a Joker turned into another die (same pips, both stay) or Growth sprouted (+1 pip in place, no die
-- consumed). Returns the die whose merge beat plays for it, else nil.
local function transformed(previous, current, i: number): string?
	local before, entry = previous[i], current[i]
	if not before then
		return nil
	end
	local die = Display.Dice[before.T]
	if die and die.Joker and entry.T ~= before.T and entry.P == before.P then
		return before.T
	end
	if entry.T == "S07" and entry.P == before.P and entry.Sw then
		return entry.T -- a pip 7 Patchwork sewed something in
	end
	if before.T ~= "M06" or entry.P ~= before.P + 1 then
		return nil
	end
	for j = 1, CELLS do
		local other = previous[j]
		if j ~= i and other and not current[j] and other.T == before.T and other.P == before.P then
			return nil -- another Growth left the board in the same step: it was merged into this one
		end
	end
	return before.T
end

local seaTextures = {} -- [Texture|Decal] = its own Transparency, kept while the lobby sea is hidden
local seaHidden = false -- the lobby water is hidden for a map with no sea of its own
local function render(snapshot)
	local previous = board
	playing = snapshot.Phase == "Playing"
	local nextArena = Layout.ArenaOf(snapshot.Mode or snapshot.PlayerCount)
	local nextWorld = snapshot.Map or Worlds.LayoutOf(snapshot.World) -- a raid brings its own map
	Layout.SetWorld(if playing then nextWorld else 1) -- routes follow the run's world; back to 1 when the run ends
	if playing then
		EnemyRig.Preload(snapshot.World or 1)
	end
	if playing and ((snapshot.Seat or 1) ~= seat or nextArena ~= arenaKey or nextWorld ~= worldId) then
		seat, arenaKey, worldId = snapshot.Seat or 1, nextArena, nextWorld
		previous, selected, dragging = {}, nil, nil
		buildWorld()
	end
	arena.Parent = if playing then root else nil
	-- A map with no sea of its own (Frost Peaks) would show the lobby's water, which reaches under the arena: hide it while playing.
	local hideSea = playing and arena:FindFirstChild("Map") ~= nil and arena.Map:FindFirstChild("Water") == nil
	if hideSea ~= seaHidden then
		seaHidden = hideSea
		local lobby = workspace:FindFirstChild("Lobby_v3")
		local lobbySea = lobby and lobby:FindFirstChild("Water")
		for _, part in if lobbySea then lobbySea:GetDescendants() else {} do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = if hideSea then 1 else 0
			elseif part:IsA("Texture") or part:IsA("Decal") then -- the sea's ripples and foam draw on their own
				if hideSea then
					seaTextures[part] = part.Transparency
					part.Transparency = 1
				elseif seaTextures[part] then
					part.Transparency = seaTextures[part]
				end
			end
		end
	end
	setLook(if playing then arena:FindFirstChild("Map") else nil)
	local travel = playing and snapshot.Fight and snapshot.Fight.Travel
	if playing and snapshot.Stops then
		RaidRide.Open(snapshot.Stops)
	end
	RaidRide.Sync(travel)
	board = if playing then snapshot.Board or {} else {}
	local still = SettingsLogic.get("reducedMotion")
	local now = os.clock()
	local parts, moved = {}, {}
	if travel and (travel.Turns or 0) ~= (turns[seat] or 0) then
		turns[seat] = travel.Turns
		previous = table.clone(previous)
		swing(seat, previous, dice)
		for i = 1, CELLS do
			moved[i] = true
		end
	end
	local under = CELLS - math.floor((travel and travel.Water or 0) * Layout.ROWS + 1e-9) * Layout.COLS -- cells after this one are under water
	canMove, canSwap = playing and snapshot.CanMove == true, playing and snapshot.CanSwap == true
	table.clear(danger)
	for _, cut in playing and snapshot.Fight and snapshot.Fight.Cuts or {} do
		for _, cell in cut.Cells do
			danger[cell] = true
		end
	end
	for i = 1, CELLS do
		local entry = board[i]
		local before = previous[i]
		parts[i] = if entry then keyOf(entry) else "-"
		local die = dice[i]
		if entry then
			if die == nil then
				die = makeDie(i, seat)
				dice[i] = die
			end
			if die.key ~= parts[i] then
				die.key = parts[i]
				moved[i] = moved[i] or arriving[i] == parts[i]
				if moved[i] and worldId == 5 then
					Feedback.Play("DieStep", "sfxVolume")
				end
				arriving[i] = nil
				local change = not moved[i] and transformed(previous, board, i)
				local grew = before and not moved[i] and entry.P > before.P
				if change or grew then -- transform, or pips grew: a merge landed here
					mergeCues(
						change or entry.T,
						Layout.CellPosition(i, seat, arenaKey),
						still,
						seat .. ":" .. i,
						entry.P
					)
				end
				if not still and (change or grew) then
					animateDie(die, now, true, entry)
				else
					animations[die] = nil
					applyDie(die, entry)
					if not still and not before and not moved[i] then
						animateDie(die, now, false)
					end
				end
			end
			die.model.Parent = diceFolder
			setTaint(die, entry.Tn or i > under)
		elseif die and (die.key ~= "" or not playing) then
			die.key = ""
			die.highlight.Enabled = false
			die.lifted = false
			positionDie(die)
			if playing and before and not still then
				animateDie(die, now, true)
			else
				hideDie(die)
			end
		end
	end
	if dragging and (not playing or parts[dragging.from] ~= dragging.key) then
		selected, dragging = nil, nil -- the die in the hand changed; any other die may (Growth, a boss, a summon), the drop checks the new board
	end
	local ally = if playing then snapshot.PartnerBoard else nil
	local allyBefore, allyNow, allyMoved = {}, {}, {}
	if ally and travel and (travel.AllyTurns or 0) ~= (turns[3 - seat] or 0) then
		turns[3 - seat] = travel.AllyTurns
		local held = {}
		for i = 1, CELLS do
			held[i] = if ally[i] and ally[i].L then ally[i] else nil
			allyMoved[i] = true
		end
		swing(3 - seat, held, allyDice)
	end
	local allyUnder = CELLS - math.floor((travel and travel.AllyWater or 0) * Layout.ROWS + 1e-9) * Layout.COLS
	for i = 1, CELLS do
		local die = allyDice[i]
		allyBefore[i] = if die and die.mergeT then { T = die.mergeT, P = die.mergeP } else nil
		allyNow[i] = if ally then ally[i] else nil
	end
	for i = 1, CELLS do
		local entry = if ally then ally[i] else nil
		local die = allyDice[i]
		if entry then
			if not die then
				die = makeDie(i, 3 - seat)
				allyDice[i] = die
			end
			local key = keyOf(entry)
			if die.key ~= key then
				die.key = key
				local change = transformed(allyBefore, allyNow, i)
				if change or (die.mergeT == entry.T and entry.P > die.mergeP) then
					mergeCues(
						change or entry.T,
						Layout.CellPosition(i, 3 - seat, arenaKey),
						still,
						3 - seat .. ":" .. i,
						entry.P
					)
				end
				die.mergeT, die.mergeP = entry.T, entry.P
				applyDie(die, entry)
			end
			die.model.Parent = diceFolder
			setTaint(die, entry.Tn or i > allyUnder)
		elseif die then
			die.model.Parent = nil
			die.mergeT = nil
		end
	end
	local mine, theirs = {}, {}
	if playing then
		for i = 1, CELLS do
			mine[i] = if board[i] and board[i].L then true else nil
			theirs[i] = if ally and ally[i] and ally[i].L then true else nil
		end
	end
	LockFx.Sync("own", mine, function(cell)
		return Layout.CellPosition(cell, seat, arenaKey)
	end)
	LockFx.Sync("ally", theirs, function(cell)
		return Layout.CellPosition(cell, 3 - seat, arenaKey)
	end)
	if playing and worldId == 5 then
		BurnFx.Sync(snapshot, function(owner, cell)
			return Layout.CellPosition(cell, if owner == "own" then seat else 3 - seat, arenaKey)
		end)
	else
		BurnFx.Clear()
	end
	if playing and snapshot.Fight then
		CullingFx.Sync(snapshot.Fight.Score)
	end
	RaidFx.Sync(
		if playing then snapshot.Fight else nil,
		if ally then { "own", "ally" } else { "own" },
		function(owner, cell)
			return Layout.CellPosition(cell, if owner == "own" then seat else 3 - seat, arenaKey)
		end
	)
	LegendaryFx.Sync(board, seat, arenaKey, if playing then snapshot.Wave else nil, true) -- XL07..XL11 floating accents + merge cues
	LegendaryFx.Sync(ally, 3 - seat, arenaKey, nil, false)
	local fx = playing and SettingsLogic.get("projectileEffects") -- unified dice holds: accents, auras, links, timers
	DiceWiring.Board(
		seat,
		if fx then board else nil,
		{ arena = arenaKey, wave = snapshot.Wave, own = true, moved = moved }
	)
	local allyFx = if fx and SettingsLogic.get("partnerEffects") then ally else nil
	DiceWiring.Board(3 - seat, allyFx, { arena = arenaKey, moved = allyMoved })
	for owner, side in { own = seat, ally = 3 - seat } do
		BondFx.Sync(owner, if owner == "ally" then allyFx elseif fx then board else nil, function(cell)
			return Layout.CellPosition(cell, side, arenaKey)
		end, still)
	end
	refreshPads()
end

-- Drag a die onto a matching one to merge. The die follows the pointer; letting go anywhere else drops it back.

local function pointerRay(position: Vector3): Ray?
	local camera = workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	return camera:ViewportPointToRay(position.X + inset.X, position.Y + inset.Y)
end

-- The cell under the pointer; `held` is the cell whose die is in the hand, so its box is not on the board. `floor`: look past every die.
local function cellAt(position: Vector3, held: number?, floor: boolean?): number?
	local ray = pointerRay(position)
	if ray == nil then
		return nil
	end
	local standing = {}
	for i = 1, CELLS do
		standing[i] = not floor and i ~= held and board[i] ~= nil and board[i] ~= false
	end
	return Layout.CellOnRay(ray.Origin, ray.Direction, DiceVisuals.Size(""), standing, seat, arenaKey)
end

-- Merges the die of `from` into `to`, or moves / swaps it where the raid allows that. The caller checked canDrop.
local function send(from: number, to: number)
	local die, other = board[from], board[to]
	if not canMerge(from, to) then
		arriving[to] = keyOf(die)
		arriving[from] = if other then keyOf(other) else nil
	end
	task.spawn(NetClient.Request, "Merge", from, to)
end

local function endDrag(position: Vector3?)
	local drag = dragging
	if drag == nil then
		return
	end
	dragging = nil
	local to = position and cellAt(position, drag.from)
	-- let go where it was picked up: nothing moves, not even to the floor behind the die
	if position and canMove and to ~= drag.from and not (to and canMerge(drag.from, to)) then
		local under = cellAt(position, nil, true) -- the top of the die in front covers the cell behind it: take the floor under the pointer
		if not (to and canDrop(drag.from, to)) or (under and not board[under]) then
			to = under
		end
	end
	if to and canDrop(drag.from, to) then
		send(drag.from, to)
	elseif to and to ~= drag.from and board[to] and board[drag.from] then
		Feedback.Play("MergeDenied", "sfxVolume")
	end
	selected = nil -- refreshPads drops the die back on its pad
	refreshPads()
end

local function onInput(input: InputObject, processed: boolean)
	if processed or not playing or NetClient.Last.Watching then
		return
	end
	local kind = input.UserInputType
	if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
		return
	end
	local state = dragging and dragging.input.UserInputState
	if
		kind == Enum.UserInputType.Touch and (state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change)
	then
		return -- a second finger does not take the die out of the first one's hand
	end
	local cell = cellAt(input.Position)
	local entry = cell and board[cell]
	if cell and entry and not entry.L then -- a die locked by a boss cannot be dragged
		dragging = { from = cell, input = input, key = keyOf(entry) }
		selected = cell -- lifts the die and lights up the dice it can merge with
		refreshPads()
	end
end

local function onInputChanged(input: InputObject)
	local drag = dragging
	if drag == nil then
		return
	end
	if input ~= drag.input and input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return
	end
	local die = dice[drag.from]
	local ray = pointerRay(
		if input == drag.input then input.Position else UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	)
	if die and ray and ray.Direction.Y < 0 then
		local height = Layout.PadTop + die.part.Size.Y / 2 + LIFT -- the die's centre stays under the pointer
		local point = ray.Origin + ray.Direction * ((height - ray.Origin.Y) / ray.Direction.Y)
		die.model:PivotTo(CFrame.new(point) * (die.pad - die.pad.Position))
	end
end

local function onInputEnded(input: InputObject)
	local drag = dragging
	if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseButton1) then
		endDrag(
			if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch
				then input.Position
				else nil
		)
	end
end

-- World positions (just above the pads) of the merge hint's two dice.
function BoardView.GuidePair(): (Vector3?, Vector3?)
	local a, b = guideCells()
	if not a or not b then
		return nil, nil
	end
	local up = Vector3.yAxis * 2
	return Layout.CellPosition(a, seat, arenaKey) + up, Layout.CellPosition(b, seat, arenaKey) + up
end

-- One of your pads in the world.
function BoardView.Spot(cell: number): Vector3
	return Layout.CellPosition(cell, seat, arenaKey)
end

-- The pads of the two dice of a Duo Merge: `cells` = { seat 1's cell, seat 2's cell }.
function BoardView.DuoSpots(cells: { number }): (Vector3, Vector3)
	return Layout.CellPosition(cells[1], 1, arenaKey), Layout.CellPosition(cells[2], 2, arenaKey)
end

-- Lights the merge hint's two dice while any caller (`who`) has it on.
function BoardView.SetGuide(on: boolean, who: string)
	guides[who] = on or nil
	on = next(guides) ~= nil
	if on ~= guiding then
		guiding = on
		refreshPads()
	end
end

-- True while a die is being dragged (TapController: a press that picked up a die only taps if it never moves).
function BoardView.IsDragging(): boolean
	return dragging ~= nil
end

-- True while a finger holds a die: CameraController keeps the touch thumbstick from walking the character with it.
function BoardView.HeldByTouch(): boolean
	return dragging ~= nil and dragging.input.UserInputType == Enum.UserInputType.Touch
end

function BoardView.Start()
	buildWorld()
	DiceWiring.setWorld({
		dieAt = function(side: number, cell: number): BasePart?
			local die = if side == seat then dice[cell] else allyDice[cell]
			return if die and die.model.Parent then die.part else nil
		end,
		-- Where that body rests on its cell: it may be in the hand or on a turning board right now.
		restAt = function(side: number, cell: number): CFrame
			local die = if side == seat then dice[cell] else allyDice[cell]
			return die.part.CFrame.Rotation + die.pad * Vector3.new(0, die.part.Size.Y / 2, 0)
		end,
	})
	-- fetch every die model and top texture, so a die never pops in half-drawn: the owner's deck first, the rest a few
	-- per frame (Visuals.Apply also warms on demand)
	local meta = NetClient.LastMeta
	for _, typeId in if meta and type(meta.Deck) == "table" then meta.Deck else {} do
		DiceVisuals.Warm(typeId)
	end
	task.spawn(function()
		local n = 0
		for typeId in Display.Dice do
			DiceVisuals.Warm(typeId) -- no-op when already warmed
			n += 1
			if n % WARM_BATCH == 0 then
				task.wait()
			end
		end
	end)
	RunService.RenderStepped:Connect(stepAnimations)
	RunService.RenderStepped:Connect(stepSwings)
	UserInputService.InputBegan:Connect(onInput)
	UserInputService.InputChanged:Connect(onInputChanged)
	UserInputService.InputEnded:Connect(onInputEnded)
	NetClient.State:Connect(render)
	if NetClient.Last then
		render(NetClient.Last)
	end
end

return BoardView
