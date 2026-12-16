-- Evolve menu (the Evolver NPC's prompt / ring opens it). First screen: a grid of the owned Legendary / Mythic / Secret dice, each
-- with its star track and a state chip (green tick = ready, material = short on materials, padlock = below the top level, gold star
-- = fully evolved), ready ones first. A tap opens the Evolve panel (Evolve/EvolvePopup) for that die; its X or a tap outside returns here.
-- Evolve.new(parent, { hud = LobbyHud, toast = (string) -> (), fly = ((groups) -> ())? }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Reads NetClient.LastMeta / LastCatalog; the server decides everything (EvolveDie), the new stage and materials come back through Meta.
-- While Balance.Evolution.Enabled is false the whole menu works and the panel's button says "Coming soon".

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Parts = require(script.Parent.Parent.Bag.Parts)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Shell = require(script.Parent.Parent.Bag.Shell)
local NetClient = require(script.Parent.Parent.NetClient)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Shared = require(script.Parent.Parent.SharedSprites)
local UiKit = require(script.Parent.Parent.UiKit)
local EvolveLogic = require(script.Parent.EvolveLogic)
local EvolvePopup = require(script.Parent.EvolvePopup)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))

local make = UiKit.make
local ACTION = "EvolveClose"
local W, H = 700, 520 -- the window; the content slot is the window minus the 44 / 84 px frame
local CW, CH = W - 44, H - 84
local CELL, GAP, COLS, TRACK = 96, 14, 5, 28 -- square die cells, the star track under each
local GOLD = Color3.fromRGB(255, 200, 40)
local CHIPS = { -- the picker's state chips, in sort order
	{ Key = "Ready", Color = Color3.fromRGB(60, 190, 80) },
	{ Key = "NeedMaterials", Color = Color3.fromRGB(70, 110, 220) },
	{ Key = "NeedLevel", Color = Color3.fromRGB(200, 140, 30) },
	{ Key = "Maxed", Color = Color3.fromRGB(150, 70, 255) },
}

-- The chip's icon on a coloured disc: tick, the missing material, padlock, gold star.
local function chipIcon(parent: GuiObject, key: string, matId: string?, z: number, size: number)
	if key == "Maxed" then
		Parts.text(parent, {
			Name = "Icon",
			Text = "\u{2605}",
			TextSize = math.floor(size * 0.8),
			TextColor3 = GOLD,
			Size = UDim2.fromScale(1, 1),
			ZIndex = z,
		}, 2)
		return
	end
	local art = if key == "Ready"
		then Shared.Tick
		elseif key == "NeedLevel" then Shared.Padlock
		else RewardCell.Art({ Kind = "Item", Id = matId })
	local img = make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.68, 0.68),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = z,
	}, parent)
	Parts.image(img, art)
end

local Evolve = {}
Evolve.__index = Evolve

function Evolve.new(parent, deps)
	local self = setmetatable({}, Evolve)
	local hud, toast, fly = deps.hud, deps.toast, deps.fly
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Evolve",
		free = true,
		window = { W = W, H = H },
		banner = { text = "EVOLVE" },
	})
	local slot = shell.Slots.Content
	local conns = {}
	local root = make("Frame", {
		Name = "Evolve",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CW, CH),
		ZIndex = 22,
	}, slot)
	make("UIScale", {}, root)
	local popup = EvolvePopup.new(shell.Window, 75)
	local soon = false -- the server answered ComingSoon: the panel says so even if the catalogue said otherwise
	local selected: string? = nil

	-- count row: one chip per state with how many dice are in it
	local counts = make(
		"Frame",
		{ Name = "Counts", BackgroundTransparency = 1, Size = UDim2.fromOffset(CW, 44), ZIndex = 23 },
		root
	)
	local countText = {}
	local chipW = 118
	local cx0 = math.floor((CW - #CHIPS * chipW) / 2)
	for i, c in CHIPS do
		local box = make("Frame", {
			Name = c.Key,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(cx0 + (i - 1) * chipW, 4),
			Size = UDim2.fromOffset(chipW - 8, 36),
			ZIndex = 23,
		}, counts)
		local disc = make(
			"Frame",
			{ Name = "Disc", BackgroundColor3 = c.Color, Size = UDim2.fromOffset(36, 36), ZIndex = 24 },
			box
		)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
		chipIcon(disc, c.Key, "", 25, 36)
		countText[c.Key] = Parts.text(box, {
			Name = "Count",
			Text = "0",
			TextSize = 28,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(44, 0),
			Size = UDim2.fromOffset(chipW - 8 - 44, 36),
			ZIndex = 24,
		}, 2)
	end

	local frame = Chrome.panel(
		root,
		{ Name = "GridFrame", Position = UDim2.fromOffset(0, 52), Size = UDim2.fromOffset(CW, CH - 52), ZIndex = 23 }
	)
	local gridW = CELL * COLS + GAP * (COLS - 1)
	local grid = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(math.floor((CW - gridW) / 2) - 8, 6),
		Size = UDim2.fromOffset(gridW + 16, CH - 52 - 12),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 24,
	}, frame)
	Chrome.scrollBar(grid)
	local empty = make(
		"Frame",
		{ Name = "Empty", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 24 },
		frame
	)
	Parts.text(empty, {
		Name = "Star",
		Text = "\u{2605}",
		TextSize = 110,
		TextColor3 = GOLD,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 40),
		Size = UDim2.fromOffset(160, 130),
		ZIndex = 25,
	}, 3)
	Parts.text(empty, {
		Name = "Hint",
		Text = "Legendary and higher dice evolve here",
		TextSize = 28,
		TextWrapped = true,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 190),
		Size = UDim2.fromOffset(CW - 80, 80),
		ZIndex = 25,
	}, 2)

	-- data -> EvolveLogic inputs
	local function inputs()
		local meta, catalog = NetClient.LastMeta, NetClient.LastCatalog
		local DL = catalog and catalog.DieLevel
		local items = {}
		for _, it in meta and meta.Items or {} do
			items[it.Id] = it.Quantity
		end
		local entries = {}
		for _, die in meta and meta.Dice or {} do
			local info = Display.Dice[die.Id]
			if info then
				local cap = if type(DL) == "table"
					then (if type(DL.MaxBy) == "table" and DL.MaxBy[info.Rarity] then DL.MaxBy[info.Rarity] else DL.Max)
					else nil
				table.insert(
					entries,
					{
						Id = die.Id,
						Name = info.Name,
						Rarity = info.Rarity,
						Level = die.Level,
						LevelMax = cap,
						Evo = die.Evo,
					}
				)
			end
		end
		return entries, { Items = items, Evolution = catalog and catalog.Evolution, Soon = soon }
	end
	local function ctxFor(id: string)
		local mats = {}
		for _, c in NetClient.LastCatalog and NetClient.LastCatalog.Items or {} do
			if c.Kind == "Material" then
				mats[c.Id] = c
			end
		end
		local info = Display.Dice[id]
		return { Id = id, Name = info and info.Name or id, Materials = mats }
	end
	local function stateFor(id: string)
		local entries, common = inputs()
		for _, e in entries do
			if e.Id == id then
				return EvolveLogic.state({
					Id = e.Id,
					Rarity = e.Rarity,
					Level = e.Level,
					LevelMax = e.LevelMax or common.LevelMax,
					Evo = e.Evo,
					Items = common.Items,
					Evolution = common.Evolution,
					Soon = common.Soon,
				})
			end
		end
		return nil
	end

	local function refresh()
		local entries, common = inputs()
		local list = EvolveLogic.list(entries, common)
		for key, label in countText do
			label.Text = tostring(list.Counts[key])
		end
		for _, c in grid:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		empty.Visible, grid.Visible = list.Empty, not list.Empty
		local rowH = CELL + TRACK + GAP
		grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list.Rows / COLS) * rowH + 8)
		for i, row in list.Rows do
			local holder = make("Frame", {
				Name = "Die_" .. row.Id,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(8 + ((i - 1) % COLS) * (CELL + GAP), 4 + math.floor((i - 1) / COLS) * rowH),
				Size = UDim2.fromOffset(CELL, CELL + TRACK),
				ZIndex = 25,
			}, grid)
			RewardCell.Build(holder, { Kind = "Die", Id = row.Id, Text = "", Label = row.Name }, 0, 0, CELL, 25, i)
			local flags = EvolveLogic.stars(row.Stage, row.Max)
			local star = {}
			for k, on in flags do
				star[k] = ('<font color="%s">\u{2605}</font>'):format(if on then "#FFC828" else "#5F5F69")
			end
			Parts.text(holder, {
				Name = "Stars",
				Text = table.concat(star, " "),
				RichText = true,
				TextSize = 24,
				Position = UDim2.fromOffset(0, CELL + 2),
				Size = UDim2.fromOffset(CELL, TRACK - 4),
				ZIndex = 30,
			}, 2).TextTruncate =
				Enum.TextTruncate.None
			local color = CHIPS[1].Color
			for _, c in CHIPS do
				if c.Key == row.Chip then
					color = c.Color
				end
			end
			local disc = make("Frame", {
				Name = "Chip",
				BackgroundColor3 = color,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromOffset(CELL + 4, -4),
				Size = UDim2.fromOffset(34, 34),
				ZIndex = 36,
			}, holder)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
			make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 }, disc)
			chipIcon(disc, row.Chip, row.MatId, 37, 34)
			local hit = make("TextButton", {
				Name = "Hit",
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 40,
			}, holder)
			hit.Activated:Connect(function()
				selected = row.Id
				local st = stateFor(row.Id)
				if st then
					popup:Open(st, ctxFor(row.Id))
				end
			end)
		end
		if popup:IsOpen() and selected then -- a Meta refresh under the panel: stars, counts and button follow
			local st = stateFor(selected)
			if st and (st.Show or st.State == "Maxed") then
				popup:Set(st, ctxFor(selected))
			else
				popup:Hide()
			end
		end
	end

	popup:OnConfirm(function()
		local id = selected
		if id == nil then
			return
		end
		task.spawn(function()
			local ok, code = NetClient.Request("EvolveDie", id)
			if ok then
				popup:Celebrate()
				if fly then
					fly({ { Kind = "Die", Id = id, Scatter = true } })
				end
			elseif code ~= "Throttled" then -- the HUD already says "Too fast, try again"
				if code == "ComingSoon" then
					soon = true
					local st = stateFor(id)
					if st and popup:IsOpen() then
						popup:Set(st, ctxFor(id))
					end
				end
				toast(EvolveLogic.REPLIES[code] or "Something went wrong")
			end
		end)
	end)
	popup:OnHint(toast)
	popup:OnMaterial(function(ids) -- where the material drops: both worlds pay, so name both
		local names = {}
		for _, mid in ids do
			for _, c in NetClient.LastCatalog and NetClient.LastCatalog.Items or {} do
				if c.Id == mid then
					table.insert(names, c.Name)
				end
			end
		end
		toast(if #names > 0 then table.concat(names, " or ") .. ": Story stages" else "Dropped by Story stages")
	end)

	table.insert(
		conns,
		NetClient.Meta:Connect(function()
			if shell:IsOpen() then
				refresh()
			end
		end)
	)
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if shell:IsOpen() and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close() -- a match started
			end
		end)
	)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)
	shell:OnClose(function()
		popup:Hide()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)
	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		selected = nil
		refresh()
		shell:Open()
		hud:SetBagMode(true, "Evolve")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				if popup:IsOpen() then
					popup:Hide()
				else
					shell:Close()
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Evolve:Open()
	self._open()
end

function Evolve:Close()
	self.Shell:Close()
end

function Evolve:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Evolve:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Evolve:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	end
end

return Evolve
