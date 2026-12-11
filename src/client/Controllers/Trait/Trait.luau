-- Trait Reroll menu (the Trait NPC's prompt opens it): pick one of your dice, spend Trait Crystals, get a new trait.
-- Trait.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Reads NetClient.LastMeta (Dice[].Trait, TraitCrystals); the server rolls and pays (TraitReroll), the new trait comes back
-- through Meta. The traits and their numbers are Shared/TraitDefs (display only).

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local TraitDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TraitDefs"))
local NetClient = require(script.Parent.Parent.NetClient)
local Shell = require(script.Parent.Parent.Bag.Shell)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ACTION = "TraitClose"
local Z = 22 -- the shell's Content slot
local W, H = 800, 480 -- design px of the content box, fitted to the slot under one UIScale
local CELL, GAP = 92, 14 -- the dice grid's square cells
local COLS = 4
local REPLY = {
	NoCrystals = "Not enough Trait Crystals!",
	NotOwned = "You don't own that die.",
	WrongPhase = "Finish your match first.",
	ComingSoon = "Trait rerolls are coming soon!",
}

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6 } -- the grid lists the rarest dice first

local Trait = {}
Trait.__index = Trait

local function traitLine(id: string?): (string, string, Color3)
	local t = TraitDefs.ById[id or ""]
	if not t then
		return "No Trait", "Reroll to gain a random trait!", Color3.fromRGB(190, 190, 200)
	end
	return t.Name, TraitDefs.Describe(t), Parts.RarityColor[t.Rarity] or Parts.RarityColor.Common
end

function Trait.new(parent, deps)
	local self = setmetatable({}, Trait)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Trait",
		free = true,
		window = { W = 980, H = 700 },
		banner = { text = "TRAIT REROLL" },
	})
	local slot = shell.Slots.Content
	local root = make("Frame", {
		Name = "TraitRoot",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)
	local conns = {}
	local selected: string? = nil
	local busy = false

	Parts.text(root, {
		Name = "Hint",
		Text = "Rerolling replaces your die's trait",
		TextSize = 26,
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.fromOffset(W, 34),
		ZIndex = Z + 2,
	}, 3)

	-- Left: every die you own (scrolls).
	local gridW = CELL * COLS + GAP * (COLS - 1) + 30
	local grid = make("ScrollingFrame", {
		Name = "Dice",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 50),
		Size = UDim2.fromOffset(gridW, 400),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 1,
	}, root)
	Chrome.scrollBar(grid)

	-- Right: the picked die, its trait, the cost and REROLL.
	local RX = gridW + 40
	local RW = W - RX
	local pickBox = make("Frame", {
		Name = "Pick",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(RX, 56),
		Size = UDim2.fromOffset(RW, 150),
		ZIndex = Z + 1,
	}, root)
	local traitName = Parts.text(root, {
		Name = "TraitName",
		Text = "",
		TextSize = 34,
		Position = UDim2.fromOffset(RX, 222),
		Size = UDim2.fromOffset(RW, 40),
		ZIndex = Z + 2,
	}, 3)
	local traitDesc = Parts.text(root, {
		Name = "TraitDesc",
		Text = "",
		TextSize = 24,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		Position = UDim2.fromOffset(RX, 262),
		Size = UDim2.fromOffset(RW, 60),
		ZIndex = Z + 2,
	}, 2)
	local crystalX = RX + RW / 2 - 90
	make("ImageLabel", {
		Name = "CrystalIcon",
		BackgroundTransparency = 1,
		Image = Sprites.TraitCrystal,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(crystalX, 330),
		Size = UDim2.fromOffset(48, 48),
		ZIndex = Z + 2,
	}, root)
	local cost = Parts.text(root, {
		Name = "Cost",
		Text = "",
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(crystalX + 54, 332),
		Size = UDim2.fromOffset(150, 44),
		ZIndex = Z + 2,
	}, 3)
	local button = Parts.button(root, {
		Name = "Reroll",
		Style = "Green",
		Label = "REROLL",
		TextSize = 34,
		Size = UDim2.fromOffset(RW - 20, 70),
	})
	button.Position = UDim2.fromOffset(RX + 10, 392)
	button.ZIndex = Z + 2

	-- Index: every trait with its effect and chance, over the whole menu.
	local index = make("Frame", {
		Name = "Index",
		Visible = false,
		BackgroundColor3 = Color3.fromRGB(24, 20, 36),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z + 20,
	}, root)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, index)
	make("UIStroke", { Color = Color3.fromRGB(122, 58, 215), Thickness = 3 }, index)
	Parts.text(index, {
		Text = "TRAIT CHANCES",
		TextSize = 30,
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.fromOffset(W, 40),
		ZIndex = Z + 22,
	}, 3)
	local rowH = 50
	local indexList = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.fromOffset(W, H - 52 - 64),
		CanvasSize = UDim2.fromOffset(0, #TraitDefs.List * (rowH + 4)),
		ZIndex = Z + 22,
	}, index)
	Chrome.scrollBar(indexList)
	for i, t in TraitDefs.List do
		local y = (i - 1) * (rowH + 4)
		local color = Parts.RarityColor[t.Rarity] or Parts.RarityColor.Common
		local function cell(text, x, w, align, c, size)
			local l = Parts.text(indexList, {
				Text = text,
				TextSize = size or 24,
				TextXAlignment = align,
				TextColor3 = c,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, rowH),
				ZIndex = Z + 22,
			}, 2)
			l.TextWrapped = true
			return l
		end
		cell(t.Name, 30, 150, Enum.TextXAlignment.Left, color)
		cell(t.Rarity, 180, 120, Enum.TextXAlignment.Left, color, 20)
		cell(TraitDefs.Describe(t), 300, 380, Enum.TextXAlignment.Left, Color3.new(1, 1, 1), 19)
		cell(string.format("%.2f%%", TraitDefs.Chance(t)), 690, 90, Enum.TextXAlignment.Right, Color3.new(1, 1, 1))
	end
	local back = Parts.button(index, {
		Name = "Back",
		Style = "Green",
		Label = "BACK",
		TextSize = 26,
		Size = UDim2.fromOffset(160, 46),
		ZIndex = Z + 22,
	})
	back.Position = UDim2.fromOffset(W - 180, H - 56)
	back.ZIndex = Z + 22
	back.Activated:Connect(function()
		index.Visible = false
	end)
	local indexBtn = Parts.button(
		root,
		{ Name = "IndexBtn", Style = "Blue", Label = "INDEX", TextSize = 24, Size = UDim2.fromOffset(120, 40) }
	)
	indexBtn.Position = UDim2.fromOffset(8, 2)
	indexBtn.ZIndex = Z + 3
	indexBtn.Activated:Connect(function()
		index.Visible = true
	end)

	local function dieList()
		local out = {}
		local meta = NetClient.LastMeta
		for _, d in if meta then meta.Dice else {} do
			if type(d) == "table" and Display.Dice[d.Id] then
				table.insert(out, d)
			end
		end
		table.sort(out, function(a, b)
			local ra, rb = RANK[Display.Dice[a.Id].Rarity] or 0, RANK[Display.Dice[b.Id].Rarity] or 0
			if ra ~= rb then
				return ra > rb
			end
			return a.Id < b.Id
		end)
		return out
	end

	local function entryOf(id: string?)
		for _, d in dieList() do
			if d.Id == id then
				return d
			end
		end
		return nil
	end

	local render
	local cells = {} -- die id -> { holder, cell, sig, stroke }
	local buildThread: thread? = nil
	local FIRST, BATCH = 24, 8 -- cells built at once, then cells per Heartbeat frame

	local function cancelBuild()
		if buildThread then
			task.cancel(buildThread)
			buildThread = nil
		end
	end

	-- The Dice menu's selection: a thick white rounded box just outside the cell (Parts.Grid SelRim, same offsets and corner).
	local function styleSelected(c, id)
		local want = id == selected
		if want and not c.stroke then
			local sel = make("Frame", {
				Name = "SelRim",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(-9, -9),
				Size = UDim2.fromOffset(CELL + 16, CELL + 16),
				ZIndex = Z + 7, -- over the cell, under the Hit button
			}, c.holder)
			make("UICorner", { CornerRadius = UDim.new(0, 10) }, sel)
			make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 5 }, sel)
			c.stroke = sel
		elseif not want and c.stroke then
			c.stroke:Destroy()
			c.stroke = nil
		end
	end

	local function applySelection()
		for id, c in cells do
			styleSelected(c, id)
		end
	end

	-- Builds the die's cell, or reuses it when Level/Trait are unchanged (only moves it if its slot changed).
	local function placeCell(i, d)
		local x = ((i - 1) % COLS) * (CELL + GAP) + 16
		local y = math.floor((i - 1) / COLS) * (CELL + GAP) + 16
		local sig = `{d.Level}|{d.Trait or ""}`
		local c = cells[d.Id]
		if c and c.sig ~= sig then
			c.holder:Destroy()
			c = nil
		end
		if not c then
			local t = TraitDefs.ById[d.Trait or ""]
			local holder = make("Frame", {
				Name = "Die_" .. d.Id,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(CELL, CELL),
				ZIndex = Z + 2,
			}, grid)
			local cell = RewardCell.Build(holder, {
				Kind = "Die",
				Id = d.Id,
				Text = `Lv. {d.Level}`,
				Label = if t then t.Name else nil,
			}, 0, 0, CELL, Z + 2, i)
			local hit = make("TextButton", {
				Name = "Hit",
				BackgroundTransparency = 1,
				Text = "",
				Size = UDim2.fromScale(1, 1),
				ZIndex = Z + 8,
			}, holder)
			local id = d.Id
			hit.Activated:Connect(function()
				if selected == id then
					return
				end
				selected = id
				applySelection()
				render(true)
			end)
			c = { holder = holder, cell = cell, sig = sig }
			cells[d.Id] = c
		end
		c.holder.Position = UDim2.fromOffset(x, y)
		styleSelected(c, d.Id)
	end

	local function paintGrid(list)
		cancelBuild()
		local present = {}
		for _, d in list do
			present[d.Id] = true
		end
		for id, c in cells do
			if not present[id] then
				c.holder:Destroy()
				cells[id] = nil
			end
		end
		grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / COLS) * (CELL + GAP) + 32)
		for i = 1, math.min(FIRST, #list) do
			placeCell(i, list[i])
		end
		if #list > FIRST then
			buildThread = task.spawn(function()
				local i = FIRST + 1
				while i <= #list do
					RunService.Heartbeat:Wait()
					for j = i, math.min(i + BATCH - 1, #list) do
						placeCell(j, list[j])
					end
					i += BATCH
				end
				buildThread = nil
			end)
		end
	end

	-- detailOnly: skip the grid (a selection change only restyles cells and refreshes the detail pane)
	render = function(detailOnly)
		local list = dieList()
		if selected == nil or entryOf(selected) == nil then
			selected = if list[1] then list[1].Id else nil
			detailOnly = false
		end
		if not detailOnly then
			paintGrid(list)
		end
		pickBox:ClearAllChildren()
		local d = entryOf(selected)
		if d then
			RewardCell.Build(
				pickBox,
				{ Kind = "Die", Id = d.Id, Text = `Lv. {d.Level}`, Label = Display.Dice[d.Id].Name },
				(RW - 150) / 2,
				0,
				150,
				Z + 2,
				1
			)
		end
		local name, desc, color = traitLine(d and d.Trait)
		traitName.Text, traitName.TextColor3, traitDesc.Text = name, color, desc
		local crystals = if NetClient.LastMeta then NetClient.LastMeta.TraitCrystals or 0 else 0
		cost.Text = `{crystals}/{TraitDefs.Cost}`
		cost.TextColor3 = if crystals >= TraitDefs.Cost then Color3.new(1, 1, 1) else Color3.fromRGB(255, 99, 99)
		Parts.setButton(button, {
			Style = if TraitDefs.RerollOpen then "Green" else "Grey",
			Label = if TraitDefs.RerollOpen then "REROLL" else "COMING SOON",
			Enabled = TraitDefs.RerollOpen and d ~= nil and crystals >= TraitDefs.Cost and not busy,
		})
	end

	button.Activated:Connect(function()
		if not TraitDefs.RerollOpen or busy or selected == nil or button:GetAttribute("Enabled") == false then
			return
		end
		busy = true
		render()
		local id = selected
		task.spawn(function()
			local ok, result = NetClient.Request("TraitReroll", id)
			busy = false
			if ok then
				local t = TraitDefs.ById[result or ""]
				if t then
					toast(`{Display.Dice[id].Name}: {t.Name}! {TraitDefs.Describe(t)}`)
				end
			else
				toast(REPLY[result or ""] or "Something went wrong")
			end
			render()
		end)
	end)

	local function fit()
		local s = slot.Size
		scale.Scale = math.min(s.X.Offset / W, s.Y.Offset / H)
	end
	fit()
	table.insert(conns, slot:GetPropertyChangedSignal("Size"):Connect(fit))
	table.insert(
		conns,
		NetClient.Meta:Connect(function()
			if shell:IsOpen() then
				render()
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
		cancelBuild()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)

	self.Shell, self._conns, self._cancelBuild = shell, conns, cancelBuild
	self._open = function()
		if shell:IsOpen() then
			return
		end
		index.Visible = false
		render()
		shell:Open()
		hud:SetBagMode(true, "Trait")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Trait:Open()
	self._open()
end

function Trait:Close()
	self.Shell:Close()
end

function Trait:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Trait:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Trait:Destroy()
	self._cancelBuild()
	for _, c in self._conns do
		c:Disconnect()
	end
	self.Shell:Destroy()
end

return Trait
