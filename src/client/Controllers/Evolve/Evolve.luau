-- Evolve menu (the Evolver NPC's prompt / ring opens it, mockup Assets/UI/evolve menu/mockup.png): your die on the left of the forge's star ring, what it
-- becomes on the right (bigger, golden glow, the next star), what it gains on a plate under them, the wide EVOLVE button with its Gold price, and the
-- materials in the column (icon, name, where it drops, have / need). CHANGE DIE or the die itself opens the picker (Dice/DicePicker)
-- with every owned die that can evolve; a pick or its X returns here.
-- Evolve.new(parent, { hud = LobbyHud, toast = (string) -> (), fly = ((groups) -> ())? }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- Reads NetClient.LastMeta / LastCatalog; the server decides everything (EvolveDie), the new stage and materials come back through Meta.
-- While Balance.Evolution.Enabled is false the whole menu works and the button says "COMING SOON".

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Parts = require(script.Parent.Parent.Bag.Parts)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Shell = require(script.Parent.Parent.Bag.Shell)
local NetClient = require(script.Parent.Parent.NetClient)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Scene = require(script.Parent.Parent.Scene)
local SceneSprites = require(script.Parent.Parent.SceneSprites)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local Shared = require(script.Parent.Parent.SharedSprites)
local Showcase = require(script.Parent.Parent.Dice.Showcase)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)
local EvolveLogic = require(script.Parent.EvolveLogic)
local EvolveShow = require(script.Parent.EvolveShow)
local DicePicker = require(script.Parent.Parent.Dice.DicePicker)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local NumberFormat = require(ReplicatedStorage.Shared.NumberFormat)
local PipText = require(ReplicatedStorage.Shared.PipText)

local make = UiKit.make
local ACTION = "EvolveClose"
local NOW, NEXT = { X = 150, Y = 186, Edge = 108 }, { X = 480, Y = 172, Edge = 146 } -- where the two dice float
local NAME_Y, STAR_Y, STAGE_Y = 302, 332, 358
local PLATE = { Y = 380, H = 100 } -- what it gains
local ROW_H = 78 -- one material of the column
local GOLD = Color3.fromRGB(255, 200, 40)
local RED = Color3.fromRGB(255, 96, 96)
local GREEN = Color3.fromRGB(120, 230, 110)
local SOFT = Color3.fromRGB(190, 190, 196)
local BUTTON = { -- the Evolve button's label per state (the server decides; this only says why it is off)
	Ready = "\u{2605} EVOLVE",
	NeedMaterials = "NEED MATERIALS",
	ComingSoon = "COMING SOON",
	Maxed = "MAXED",
}

-- "\u{2605}\u{2605}" as rich text: earned stars gold, the rest grey.
local function starText(flags: { boolean }): string
	local parts = {}
	for i, on in flags do
		parts[i] = ('<font color="%s">\u{2605}</font>'):format(if on then "#FFC828" else "#5F5F69")
	end
	return table.concat(parts, " ")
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
		banner = { text = "EVOLVE" },
	})
	local conns = {}
	local scene = setmetatable({}, Scene)
	local main = scene:Build(shell.Slots.Content, "EvolveRoot", SceneSprites.Evolve.Image)
	local Z = scene._z
	local soon = false -- the server answered ComingSoon: the button says so even if the catalogue said otherwise
	local selected: string? = nil
	local rowsNow = {} -- the picker's rows (EvolveLogic.list) of the last refresh

	-- data -> EvolveLogic inputs
	local function inputs()
		local meta, catalog = NetClient.LastMeta, NetClient.LastCatalog
		local items = {}
		for _, it in meta and meta.Items or {} do
			items[it.Id] = it.Quantity
		end
		items.Gold = meta and meta.Gold -- the recipe's Gold and Raid Tokens lines read the wallet
		items.RaidTokens = meta and meta.RaidTokens
		local entries = {}
		for _, die in meta and meta.Dice or {} do
			local info = Display.Dice[die.Id]
			if info then
				table.insert(entries, {
					Id = die.Id,
					Name = info.Name,
					Rarity = info.Rarity,
					Level = die.Level,
					Evo = die.Evo,
				})
			end
		end
		return entries, { Items = items, Evolution = catalog and catalog.Evolution, Soon = soon }
	end
	local function stateFor(id: string)
		local entries, common = inputs()
		for _, e in entries do
			if e.Id == id then
				return EvolveLogic.state({
					Id = e.Id,
					Rarity = e.Rarity,
					Evo = e.Evo,
					Items = common.Items,
					Evolution = common.Evolution,
					Soon = common.Soon,
				})
			end
		end
		return nil
	end

	----------------------------------------------------------------------------------------------- main screen
	local world = scene:Viewport()
	local sides = {} -- 1 = the die now, 2 = what it becomes
	for i, at in { NOW, NEXT } do
		local blank = scene:Text(main, "Blank", 110, at.X - 80, at.Y, 160, { Text = "?", TextColor3 = SOFT }, 4)
		sides[i] = {
			Glow = scene:Glow(main, at),
			Die = Showcase.new(world, Scene.Spot(at), at.Edge / 100, i * 1.7),
			Blank = blank,
			Name = scene:Text(main, "DieName" .. i, 29, at.X - 145, NAME_Y, 290, { Text = "" }, 3),
			Stars = scene:Text(main, "Stars" .. i, 28, at.X - 100, STAR_Y, 200, { Text = "", RichText = true }),
		}
	end
	local now, next = sides[1], sides[2]
	next.Glow.ImageColor3, next.Glow.ImageTransparency = GOLD, 0.1
	local halo = make("ImageLabel", { -- a second, wider light behind what it becomes, breathing
		Name = "Halo",
		BackgroundTransparency = 1,
		Image = next.Glow.Image,
		ImageColor3 = GOLD,
		ImageTransparency = 0.15,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(NEXT.X, NEXT.Y),
		ZIndex = Z + 2,
	}, main)
	local stageText = scene:Text(main, "StageLabel", 20, NEXT.X - 145, STAGE_Y, 290, { Text = "", TextColor3 = GREEN })
	local arrow = make("ImageLabel", {
		Name = "Arrow",
		BackgroundTransparency = 1,
		Image = Shared.MenuArrowRight.Image,
		ImageColor3 = GOLD,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(92, 80),
		ZIndex = Z + 5,
	}, main)
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function()
			if not shell:IsOpen() then
				return
			end
			local t = os.clock()
			arrow.Position = UDim2.fromOffset(300 + math.sin(t * 4) * 5, NEXT.Y + 8)
			if SettingsLogic.get("reducedMotion") ~= true then
				now.Die.pose(t)
				next.Die.pose(t)
				local edge = NEXT.Edge * (3.3 + 0.3 * math.sin(t * 2))
				halo.Size = UDim2.fromOffset(edge, edge)
			end
		end)
	)
	halo.Size = UDim2.fromOffset(NEXT.Edge * 3, NEXT.Edge * 3)

	-- the die itself opens the picker as well (a big touch target)
	local pickHit = make("TextButton", {
		Name = "Pick",
		Text = "",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(NOW.X, NOW.Y + 10),
		Size = UDim2.fromOffset(210, 210),
		ZIndex = Z + 10,
	}, main)
	local changeBtn = scene:Corner("ChangeDie", 0, 156, "CHANGE DIE")

	-- what it gains
	local plate = Chrome.panel(main, {
		Name = "Gains",
		Position = UDim2.fromOffset(0, PLATE.Y),
		Size = UDim2.fromOffset(Scene.STAGE.W, PLATE.H),
		BackgroundColor3 = Color3.fromRGB(20, 12, 30),
		ZIndex = Z + 5,
		Radius = 14,
		Rim = 2,
	})
	plate.BackgroundTransparency = 0.12
	plate:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(214, 150, 40)
	scene:Text(plate, "Title", 21, 16, 18, 300, {
		Text = "What it gains",
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local NEWS_W = Scene.STAGE.W - 28
	local news = make("ScrollingFrame", {
		Name = "News",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.fromOffset(NEWS_W, PLATE.H - 40),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 6,
	}, plate)
	Chrome.scrollBar(news, 5)

	local evolve = scene:Button({ Name = "Evolve", At = { 0, Scene.STAGE.W }, Look = Scene.LOOK.Green })
	local evolveBtn = evolve.Button
	evolveBtn:SetAttribute("GuideTarget", "GuideEvolve")

	-- the materials
	local column = scene:Column("Materials")
	scene:Text(column, "Title", 28, 18, 28, 220, { Text = "Materials", TextXAlignment = Enum.TextXAlignment.Left }, 3)
	local missingLabel = scene:Text(column, "Missing", 20, Scene.COLUMN.W - 176, 29, 160, {
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local rows = make("Frame", {
		Name = "Rows",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 1, -54),
		ZIndex = Z + 1,
	}, column)

	local function renderCards(row, st)
		local maxed = st ~= nil and st.State == "Maxed"
		local on = row ~= nil and st ~= nil
		for i, side in sides do
			side.Die.set(if on then row.Id else nil)
			side.Glow.Visible, side.Blank.Visible = on, not on
			side.Name.Text = if on
				then row.Name
				elseif i == 2 then ""
				elseif #rowsNow == 0 then "Own a Legendary die first"
				else "Pick a die"
			Parts.fit(side.Name, 280, 29, 16)
			side.Stars.Text = if on then starText(EvolveLogic.stars(st.Stage, st.Max, i == 2 and not maxed)) else ""
		end
		if on then
			now.Glow.ImageColor3 = Parts.RarityColor[row.Rarity]
		end
		halo.Visible = on
		arrow.ImageColor3 = if on and not maxed then GOLD else Color3.fromRGB(96, 96, 108)
		stageText.Text = if not on
			then ""
			elseif maxed then "Fully evolved"
			else ("Evolution %d of %d"):format(st.Next, st.Max)
		changeBtn.Label.Text = if on then "CHANGE DIE" else "PICK A DIE"
	end

	local function renderColumn(row, st)
		rows:ClearAllChildren()
		local maxed = st ~= nil and st.State == "Maxed"
		local catalog = {}
		for _, c in NetClient.LastCatalog and NetClient.LastCatalog.Items or {} do
			catalog[c.Id] = c
		end
		local gold, missing, y = nil, 0, 0
		for _, r in EvolveLogic.requirements(st) do
			if r.Id == "Gold" then
				gold = r -- its price stands on the button
				continue
			end
			local token = r.Id == "RaidTokens"
			local item = catalog[r.Id]
			missing += if r.Enough then 0 else 1
			scene:Line(rows, y)
			local mid = y + ROW_H / 2
			local tone = Parts.RarityColor[item and item.Rarity or ""] or Color3.new(1, 1, 1)
			local art = make("ImageLabel", {
				Name = r.Id,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(44, mid),
				Size = UDim2.fromOffset(58, 58),
				ZIndex = Z + 3,
			}, rows)
			Parts.image(art, RewardCell.Art({ Kind = if token then "RaidToken" else "Item", Id = r.Id }))
			art.ScaleType = Enum.ScaleType.Fit
			local have = scene:Text(rows, "Have", 22, Scene.COLUMN.W - 136, mid, 122, {
				Text = `{NumberFormat.Compact(r.Have)} / {r.Need}`,
				TextColor3 = if r.Enough then GREEN else RED,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			Parts.fit(have, 122, 22, 14)
			local name = scene:Text(rows, "Name", 22, 84, mid - 11, 172, {
				Text = if token then "Raid Tokens" else item and item.Name or r.Id,
				TextColor3 = tone:Lerp(Color3.new(1, 1, 1), 0.45),
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			Parts.fit(name, 168, 22, 13)
			scene:Text(rows, "From", 17, 84, mid + 14, 172, {
				Text = if token then "Raids" else EvolveLogic.source(item and item.Description),
				TextColor3 = Color3.fromRGB(214, 204, 238),
				TextXAlignment = Enum.TextXAlignment.Left,
			}, 2)
			y += ROW_H
		end
		if y == 0 then
			local note = scene:Text(rows, "Note", 22, 20, 150, Scene.COLUMN.W - 40, {
				Text = if maxed
					then "This die is fully evolved"
					elseif row then "Nothing to pay yet"
					elseif #rowsNow == 0 then "Legendary dice and better can evolve"
					else "Pick a die to see what it needs",
				TextColor3 = SOFT,
			})
			note.TextWrapped, note.Size = true, UDim2.fromOffset(Scene.COLUMN.W - 40, 80)
		end
		missingLabel.Text = if y == 0 then "" elseif missing > 0 then `{missing} missing` else "Ready"
		missingLabel.TextColor3 = if missing > 0 then RED else GREEN

		-- what it gains
		news:ClearAllChildren()
		local lines
		if row and st and st.Next then
			lines = EvolveLogic.whatsNew(row.Id, st.Next)
			if #lines == 0 then
				lines = { ("Evolution %d"):format(st.Next) }
			end
		elseif maxed then
			lines = { "It has every evolution there is" }
		else
			lines = { "Pick a die to see what it gains" }
		end
		local top = 0
		for i, text in lines do
			local w = NEWS_W - 40
			local h = math.ceil(TextService:GetTextSize(text, 18, Enum.Font.FredokaOne, Vector2.new(w - 6, 1e4)).Y) + 5
			local label = Parts.text(news, {
				Name = "Line" .. i,
				RichText = true,
				Text = PipText.rich(text), -- its values in green, as on the ability lines
				TextSize = 18,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Position = UDim2.fromOffset(26, top),
				Size = UDim2.fromOffset(w, h),
				ZIndex = Z + 7,
			}, 2)
			label.TextTruncate = Enum.TextTruncate.None
			Parts.text(news, {
				Name = "Star" .. i,
				Text = "\u{2605}",
				TextSize = 18,
				TextColor3 = GOLD,
				Position = UDim2.fromOffset(0, top),
				Size = UDim2.fromOffset(22, 20),
				ZIndex = Z + 7,
			}, 2)
			top += h
		end
		news.CanvasSize = UDim2.fromOffset(0, top)
		news.CanvasPosition = Vector2.zero

		-- the button
		local state = if st then st.State else "NotEligible"
		local ready = state == "Ready"
		evolveBtn:SetAttribute("Enabled", ready)
		evolveBtn:SetAttribute("GuideReady", ready)
		scene:Paint(
			evolve,
			ready,
			BUTTON[state] or BUTTON.Ready,
			if gold then NumberFormat.Compact(gold.Need) else "",
			if gold then Sprites.Coin else nil
		)
		evolve.Price.TextColor3 = if gold and not gold.Enough then RED else Color3.new(1, 1, 1)
	end

	----------------------------------------------------------------------------------------------- picker
	local refresh
	local picker = DicePicker.new(shell, {
		name = "EvolvePicker",
		picture = SceneSprites.Evolve.Image,
		empty = "Get a Legendary die to unlock evolutions",
		filters = {
			{
				Text = "Ready",
				Color = GREEN,
				None = "Nothing is ready yet. Collect more materials!",
				Test = function(row)
					return row.Lit
				end,
			},
		},
		pick = function(id)
			selected = id
			refresh()
		end,
	})

	-- The picker's cards: every die that can evolve with its stars.
	local function pickerRows(list)
		local out, deck = {}, NetClient.LastMeta and NetClient.LastMeta.Deck or {}
		for _, row in list do
			local note = if row.State == "Ready"
				then ' <font color="#8CF46E">READY</font>'
				elseif row.State == "Maxed" then ' <font color="#FFC828">MAX</font>'
				else ""
			table.insert(out, {
				Id = row.Id,
				Level = row.Level,
				Lit = row.State == "Ready",
				Equipped = table.find(deck, row.Id) ~= nil,
				Foot = starText(EvolveLogic.stars(row.Stage, row.Max)) .. note,
			})
		end
		return out
	end

	function refresh()
		local entries, common = inputs()
		local list = EvolveLogic.list(entries, common)
		rowsNow = list.Rows
		selected = EvolveLogic.defaultSelection(list.Rows, selected)
		picker:Show(pickerRows(list.Rows), selected)
		local row
		for _, r in list.Rows do
			if r.Id == selected then
				row = r
			end
		end
		local st = if row then stateFor(row.Id) else nil
		renderCards(row, st)
		renderColumn(row, st)
	end

	local function openPicker()
		picker:Open()
	end
	pickHit.Activated:Connect(openPicker)
	changeBtn.Activated:Connect(openPicker)

	local busy = false -- from the press to the end of the show
	evolveBtn.Activated:Connect(function()
		local id = selected
		local st = if id then stateFor(id) else nil
		if st == nil or st.State ~= "Ready" then -- disabled still fires: say what is missing
			toast(if st then EvolveLogic.HINT[st.State] or "Not available" else "Choose a die first")
			return
		end
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok, code = NetClient.Request("EvolveDie", id)
			if ok then
				EvolveShow.Play({
					Id = id,
					Stage = st.Next,
					Max = st.Max,
					Lines = st.Cost.Lines,
					News = EvolveLogic.whatsNew(id, st.Next),
				})
				if fly then
					fly({ { Kind = "Die", Id = id, Scatter = true } })
				end
			elseif code ~= "Throttled" then -- the HUD already says "Too fast, try again"
				if code == "ComingSoon" then
					soon = true
					refresh()
				end
				toast(EvolveLogic.REPLIES[code] or "Something went wrong")
			end
			busy = false
		end)
	end)

	table.insert(
		conns,
		NetClient.Meta:Connect(function()
			if shell:IsOpen() then
				refresh()
			end
		end)
	)
	shell:AutoClose(conns)
	shell:OnClose(function()
		now.Die.props(false)
		next.Die.props(false)
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)
	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		selected = nil
		shell:Open()
		refresh()
		now.Die.props(true)
		next.Die.props(true)
		hud:SetBagMode(true, "Evolve")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close() -- the picker binds its own B while it is open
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
