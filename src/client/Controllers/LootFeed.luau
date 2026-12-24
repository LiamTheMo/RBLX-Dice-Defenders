-- Loot feed: display only. Each shard the server drops after a cleared wave (State.Loot: the newest drops; State.LootCount: all of the run)
-- slides in from the left edge of the screen as a round-ended pill (icon + quantity), stacking under the earlier ones,
-- then fades out. All state comes from NetClient snapshots; the server rolls the drops.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local NetClient = require(script.Parent.NetClient)
local BagSprites = require(script.Parent.Bag.BagSprites)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local Sprites = require(script.Parent.Sprites)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make

local DESIGN = Vector2.new(1672, 941) -- the match HUD's design size, so the feed scales with it
local PHONE_FLOOR, MAX_SCALE = 0.5, 1.5
local ORIGIN = Vector2.new(24, 372) -- top-left of the stack, left of the board and under the top bar
local PILL_W, PILL_H, GAP = 205, 46, 10
local STAGGER = 0.25 -- seconds between pills of one wave
local SLIDE_IN, HOLD, FADE_OUT = 0.45, 3.5, 0.4
local BG_ALPHA = 0.35 -- semi-transparent
local INK = Color3.fromRGB(14, 16, 30)
local TINT = { -- rim colour per shard rarity
	TabletCommon = Color3.fromRGB(200, 210, 225),
	TabletRare = Color3.fromRGB(90, 175, 255),
	TabletEpic = Color3.fromRGB(190, 110, 255),
	TabletLegendary = Color3.fromRGB(255, 195, 70),
	TabletMythic = Color3.fromRGB(255, 90, 100),
	TabletSecret = Color3.fromRGB(255, 255, 255),
	Gems = Color3.fromRGB(190, 110, 255),
	Gold = Color3.fromRGB(255, 210, 80),
	TraitCrystals = Color3.fromRGB(255, 120, 60),
	Icicle = Color3.fromRGB(90, 175, 255), -- the Rare weapon
}

local LootFeed = {}

local gui, scale, list
local shown = 0 -- drops of this run already put on screen
local order = 0 -- LayoutOrder of the next pill: newest at the bottom
local generation = 0 -- bumped on reset so queued pills of an ended run never appear
local connections = {}

local function tween(inst: Instance, time: number, goal, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	TweenService
		:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
		:Play()
end

local function addPill(id: string, count: number)
	order += 1
	local rim = TINT[id] or TINT.TabletMythic
	local art = if id == "Gems"
		then { Image = Sprites.Gem }
		elseif id == "Gold" then { Image = Sprites.Coin }
		elseif id == "TraitCrystals" then { Image = Sprites.TraitCrystal }
		elseif BagSprites["Mat" .. id] then BagSprites["Mat" .. id]
		elseif BagSprites["Weapon" .. id] then BagSprites["Weapon" .. id]
		else { Image = Sprites.Dice[Sprites.DieArt[id] or ""] or Sprites.Icon.Roll } -- a boss Mythic die
	local holder = make("Frame", { -- keeps the stack's slot while the pill inside slides
		Name = id,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(PILL_W, PILL_H),
		LayoutOrder = order,
	}, list)
	local pill = make("Frame", {
		Name = "Pill",
		BackgroundColor3 = INK,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(-PILL_W - 40, 0),
		Size = UDim2.fromOffset(PILL_W, PILL_H),
	}, holder)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill) -- fully round ends
	local stroke = make("UIStroke", { Color = rim, Thickness = 1.5, Transparency = 1 }, pill)
	local icon = make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = if art then art.Image else "",
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(PILL_H - 14, PILL_H - 14),
	}, pill)
	local qty = make("TextLabel", {
		Name = "Qty",
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "x" .. count,
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 30,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(PILL_H + 8, 0),
		Size = UDim2.new(1, -(PILL_H + 24), 1, 0),
	}, pill)
	local qtyStroke = make("UIStroke", { Color = INK, Thickness = 2, Transparency = 1 }, qty)

	tween(pill, SLIDE_IN, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
	tween(pill, SLIDE_IN, { BackgroundTransparency = BG_ALPHA })
	tween(stroke, SLIDE_IN, { Transparency = 0.2 })
	tween(icon, SLIDE_IN, { ImageTransparency = 0 })
	tween(qty, SLIDE_IN, { TextTransparency = 0 })
	tween(qtyStroke, SLIDE_IN, { Transparency = 0 })

	task.delay(SLIDE_IN + HOLD, function()
		if not holder.Parent then
			return
		end
		tween(
			pill,
			FADE_OUT,
			{ BackgroundTransparency = 1, Position = UDim2.fromOffset(-30, 0) },
			nil,
			Enum.EasingDirection.In
		)
		tween(stroke, FADE_OUT, { Transparency = 1 })
		tween(icon, FADE_OUT, { ImageTransparency = 1 })
		tween(qty, FADE_OUT, { TextTransparency = 1 })
		tween(qtyStroke, FADE_OUT, { Transparency = 1 })
		task.wait(FADE_OUT)
		if holder.Parent then
			tween(holder, 0.2, { Size = UDim2.fromOffset(PILL_W, 0) }) -- the pills below glide up
			task.wait(0.2)
			holder:Destroy()
		end
	end)
end

local function clear()
	generation += 1
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- A boss Mythic in the log starts its drop cutscene (client presentation only; lazy require so a broken cutscene never
-- takes the loot feed down).
local function startDropCutscenes(loot, from: number)
	local ok, err = pcall(function()
		local folder = script.Parent.Play.DropCutscene
		local DropCutscene = require(folder.DropCutscene)
		for _, id in require(folder.DropCutsceneLogic).DropIds(loot, from, DropCutscene.IDS) do
			DropCutscene.Start(id)
		end
	end)
	if not ok then
		warn("[LootFeed] drop cutscene: " .. tostring(err))
	end
end

local function onState(snap)
	local loot = snap.Loot
	local count = snap.LootCount or 0
	if type(loot) ~= "table" or count < shown then -- a new run (or none): start over
		if shown > 0 then
			clear()
		end
		shown = 0
		if type(loot) ~= "table" then
			return
		end
	end
	local mine = generation
	local queued = 0
	local seen = math.max(0, shown - (count - #loot)) -- loot is the end of the log: its first entry is drop count - #loot + 1
	for i = seen + 1, #loot do
		local entry = loot[i]
		task.delay(queued * STAGGER, function()
			if generation == mine and SettingsLogic.get("lootPopups") then
				addPill(entry.Id, entry.Count)
			end
		end)
		queued += 1
	end
	startDropCutscenes(loot, seen)
	shown = count
end

local function rescale()
	local screen = UiKit.screenSize(gui)
	if screen.X <= 0 or screen.Y <= 0 then
		return
	end
	local s = math.min(screen.X / DESIGN.X, screen.Y / DESIGN.Y)
	if screen.Y < UiKit.PHONE_H then
		s = math.max(s, PHONE_FLOOR)
	else
		s *= SettingsLogic.get("uiScale") / 100
	end
	scale.Scale = math.min(s, MAX_SCALE)
end

function LootFeed.Start()
	gui = make("ScreenGui", {
		Name = "LootFeed",
		ResetOnSpawn = false,
		DisplayOrder = 7,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		IgnoreGuiInset = true,
	})
	scale = make("UIScale", {}, gui)
	list = make("Frame", {
		Name = "List",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(ORIGIN.X, ORIGIN.Y),
		Size = UDim2.fromOffset(PILL_W, 400),
	}, gui)
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, GAP),
	}, list)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	rescale()
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale))
	table.insert(connections, gui:GetAttributeChangedSignal("EmulateSize"):Connect(rescale))
	table.insert(connections, NetClient.State:Connect(onState))
	local last = NetClient.Last
	if last then
		shown = last.LootCount or 0 -- joined mid-run: only drops from now on slide in
	end
end

function LootFeed.Destroy()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if gui then
		gui:Destroy()
	end
end

return LootFeed
