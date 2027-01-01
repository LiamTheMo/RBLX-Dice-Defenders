-- The Trade menu: first the players of this server (ask one), then the table: both offers on top, the own cards below, READY at the bottom.
-- Trade.new(parent, { hud, toast, fly, open = () -> () }) -> SimpleMenu plus :Ask(player). The server owns the table (Services/TradeService):
-- this draws what the Trade remote sends. Closing the window while a table is open cancels the trade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Chrome = require(script.Parent.Parent.Bag.Chrome)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local TradeLogic = require(script.Parent.TradeLogic)
local UiKit = require(script.Parent.Parent.UiKit)
local UiSounds = require(script.Parent.Parent.UiSounds)
local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))
local NameTagLogic = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NameTagLogic"))
local TradeRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TradeRules"))
local UnlockDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UnlockDefs"))

local make = UiKit.make
local rgb = Color3.fromRGB
local W, H = 1060, 580
local CELL, GAP = 112, 14
local OFFER_W, OFFER_H = (W - 16) / 2, 196
local CARDS_Y, CARDS_H = OFFER_H + 14, 268
local FOOT_Y = CARDS_Y + CARDS_H + 14
local ROW_H, ROW_GAP = 84, 10
local GREEN, SOFT, WARN, WHITE = rgb(110, 240, 80), rgb(196, 206, 232), rgb(255, 150, 70), rgb(255, 255, 255)
local MOOD = { Go = GREEN, Warn = WARN, Plain = SOFT }
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local Trade = {}

local function levelOf(player: Player): number
	return player:GetAttribute(NameTagLogic.LEVEL_ATTRIBUTE) or 1
end

function Trade.new(parent, deps)
	local toast = deps.toast
	local view: any = nil -- the server's table, nil = the player list
	local due: number? = nil -- os.clock the countdown ends
	local faces: { [number]: string } = {} -- headshots by user id
	local ui: any = {}
	local menu

	local function send(action: string, arg: any)
		task.spawn(function()
			local ok, code = NetClient.Request("TradeAction", action, arg)
			local text = if ok then nil else TradeLogic.Text(code)
			if text then
				toast(text)
			end
		end)
	end

	local function text(at, name: string, size: number, x: number, y: number, w: number, props, stroke: number?)
		props = props or {}
		props.Name, props.TextSize, props.Text = name, size, props.Text or ""
		props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, size * 1.3)
		props.ZIndex = props.ZIndex or ui.Z + 4
		return Parts.text(at, props, stroke or 2)
	end

	local function button(at, name: string, label: string, style: string, x: number, y: number, w: number, h: number)
		local b = Parts.button(
			at,
			{ Name = name, Style = style, Label = label, TextSize = 30, Size = UDim2.fromOffset(w, h) }
		)
		b.Position = UDim2.fromOffset(x, y)
		b.ZIndex, b.Label.ZIndex = ui.Z + 4, ui.Z + 5
		return b
	end

	local function scroller(at, name: string, x: number, y: number, w: number, h: number)
		local s = make("ScrollingFrame", {
			Name = name,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			CanvasSize = UDim2.fromOffset(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ZIndex = ui.Z + 2,
		}, at)
		Chrome.scrollBar(s)
		return s
	end

	-- One card (TradeRules.Split) at (x, y); press = what a click does (nil: only shown).
	local function card(at, token: string, count: number, x: number, y: number, i: number, press: (() -> ())?)
		local id, number = TradeRules.Split(token)
		local cell = RewardCell.Build(
			at,
			{ Kind = "Item", Id = id, Text = if number then "#" .. number elseif count > 1 then "x" .. count else "" },
			x,
			y,
			CELL,
			ui.Z + 2,
			i,
			true
		)
		if press then
			local hit = make("TextButton", {
				Name = "Hit",
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = ui.Z + 9,
			}, cell)
			Parts.interact(hit)
			hit.Activated:Connect(press)
		end
	end

	local function offer(root, key: string, title: string, x: number)
		local panel = Chrome.panel(root, {
			Name = key,
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.fromOffset(OFFER_W, OFFER_H),
			ZIndex = ui.Z + 1,
		})
		local o = { Panel = panel, Rim = panel.UIStroke.Color }
		o.Title = text(panel, "Title", 28, 18, 8, OFFER_W - 170, { Text = title, TextXAlignment = LEFT }, 3)
		o.State = text(panel, "State", 24, OFFER_W - 158, 11, 140, { TextXAlignment = RIGHT }, 3)
		local x0 = (OFFER_W - TradeRules.Slots * CELL - (TradeRules.Slots - 1) * GAP) / 2
		for i = 1, TradeRules.Slots do
			local hole = Chrome.field(panel, {
				Name = "Slot" .. i,
				Position = UDim2.fromOffset(x0 + (i - 1) * (CELL + GAP), 62),
				Size = UDim2.fromOffset(CELL, CELL),
				ZIndex = ui.Z + 1,
			})
			hole.BackgroundTransparency = 0.35
		end
		o.Cells = make("Frame", {
			Name = "Cells",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(x0, 62),
			Size = UDim2.fromOffset(OFFER_W - 2 * x0, CELL),
			ZIndex = ui.Z + 2,
		}, panel)
		return o
	end

	local function buildTable(root)
		ui.Mine = offer(root, "Mine", "Your offer", 0)
		ui.Theirs = offer(root, "Theirs", "", OFFER_W + 16)
		ui.Theirs.Title.AutoLocalize = false -- a player's name
		local own = Chrome.panel(root, {
			Name = "Cards",
			Position = UDim2.fromOffset(0, CARDS_Y),
			Size = UDim2.fromOffset(W, CARDS_H),
			ZIndex = ui.Z + 1,
		})
		text(own, "Title", 28, 18, 8, 300, { Text = "Your cards", TextXAlignment = LEFT }, 3)
		text(own, "Hint", 20, W - 618, 14, 600, {
			Text = "Press a card to offer it, press it above to take it back",
			TextColor3 = SOFT,
			TextXAlignment = RIGHT,
		})
		ui.Cards = scroller(own, "Grid", 10, 50, W - 20, CARDS_H - 60)
		ui.None = text(own, "None", 26, 60, 116, W - 120, {
			Text = "You have no cards left to trade. Shiny cards of Mythic, Secret and Exclusive dice can be traded.",
			TextColor3 = SOFT,
			TextWrapped = true,
		})
		ui.None.Size = UDim2.fromOffset(W - 120, 72)
		ui.Cancel = button(root, "Cancel", "CANCEL", "Red", 0, FOOT_Y, 210, 72)
		ui.Ready = button(root, "Ready", "READY", "Green", W - 270, FOOT_Y, 270, 72)
		ui.Status = text(root, "Status", 30, 226, FOOT_Y + 16, W - 270 - 242, nil, 3)
		ui.Status.AutoLocalize = false
		ui.Cancel.Activated:Connect(function()
			menu:Close()
		end)
		ui.Ready.Activated:Connect(function()
			if view and not view.Closing then
				if view.Ready then
					send("Wait", false)
				else
					send("Ready", view.Rev)
				end
			end
		end)
	end

	local function buildList(root)
		text(root, "Title", 34, 0, 0, W, { Text = "Who do you want to trade with?" }, 3)
		ui.Note = text(root, "Note", 22, 0, 44, W, { TextColor3 = SOFT })
		ui.Rows = scroller(root, "Players", 0, 86, W, H - 86)
		ui.Alone = text(root, "Alone", 28, 0, 260, W, { Text = "Nobody else is in this server", TextColor3 = SOFT }, 3)
	end

	-- A player's picture, now or once it has loaded.
	local function face(userId: number, image: ImageLabel)
		image.Image = faces[userId] or ""
		if faces[userId] == nil then
			task.spawn(function()
				local ok, url = pcall(
					Players.GetUserThumbnailAsync,
					Players,
					userId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size100x100
				)
				if ok then
					faces[userId] = url
					image.Image = url
				end
			end)
		end
	end

	function ui.ask(player: Player)
		task.spawn(function()
			local ok, code = NetClient.Request("TradeAction", "Ask", player.UserId)
			local said = if ok then `Asked {player.DisplayName}. Wait for their answer.` else TradeLogic.Text(code)
			if said then
				toast(said)
			end
		end)
	end

	local function renderList()
		local need = UnlockDefs.Need(NetClient.LastMeta, "UTrading")
		ui.Note.Text = if need
			then need .. " TO TRADE"
			else "Only Shiny cards of Mythic, Secret and Exclusive dice change hands. Your own dice are safe."
		local others = {}
		for _, p in Players:GetPlayers() do
			if p ~= Players.LocalPlayer then
				table.insert(others, p)
			end
		end
		local sig = need or ""
		for _, p in others do
			sig ..= `|{p.UserId}.{levelOf(p)}`
		end
		ui.Alone.Visible = #others == 0
		if sig == ui.Sig then
			return -- a Meta push while the list is open changes nothing here
		end
		ui.Sig = sig
		ui.Rows:ClearAllChildren()
		Chrome.scrollBar(ui.Rows)
		local w = (W - 34) / 2
		for i, p in others do
			local low = levelOf(p) < TradeRules.MinLevel
			local row = Chrome.panel(ui.Rows, {
				Name = p.Name,
				Position = UDim2.fromOffset(4 + (i - 1) % 2 * (w + 12), 4 + (i - 1) // 2 * (ROW_H + ROW_GAP)),
				Size = UDim2.fromOffset(w, ROW_H),
				ZIndex = ui.Z + 2,
			})
			local pic = make("ImageLabel", {
				Name = "Face",
				BackgroundColor3 = rgb(20, 18, 34),
				Position = UDim2.fromOffset(12, 10),
				Size = UDim2.fromOffset(64, 64),
				ZIndex = ui.Z + 3,
			}, row)
			make("UICorner", { CornerRadius = UDim.new(0, 12) }, pic)
			face(p.UserId, pic)
			local name = text(row, "Name", 26, 90, 12, w - 260, { Text = p.DisplayName, TextXAlignment = LEFT }, 3)
			name.AutoLocalize = false
			Parts.fit(name, w - 264, 26, 14)
			text(row, "Level", 20, 90, 48, w - 260, {
				Text = `Level {levelOf(p)}`,
				TextColor3 = if low then WARN else SOFT,
				TextXAlignment = LEFT,
			})
			local b = button(row, "Ask", "TRADE", if low or need then "Grey" else "Green", w - 162, 15, 150, 54)
			b.Activated:Connect(function()
				if need then
					toast(TradeLogic.Text("TradeLevel") :: string)
				elseif low then
					toast(TradeLogic.Text("TheirLevel") :: string)
				else
					ui.ask(p)
				end
			end)
		end
		ui.Rows.CanvasSize = UDim2.fromOffset(0, math.ceil(#others / 2) * (ROW_H + ROW_GAP) + 8)
	end

	local function paintStatus()
		local left = if due then due - os.clock() else nil
		local line, mood = TradeLogic.Status(view, left)
		if ui.Status.Text ~= line then
			ui.Status.Text, ui.Status.TextColor3 = line, MOOD[mood]
			Parts.fit(ui.Status, W - 270 - 250, if left then 44 else 30, 14)
			if left then
				UiSounds.Pop()
			end
		end
	end

	local function renderTable()
		for key, side in { Mine = view.Ready, Theirs = view.TheirReady } do
			local o = ui[key]
			o.State.Text = if side then "READY" else "CHOOSING"
			o.State.TextColor3 = if side then GREEN else SOFT
			o.Panel.UIStroke.Color = if side then GREEN else o.Rim
			o.Cells:ClearAllChildren()
			for i, id in view[key] do
				card(
					o.Cells,
					id,
					1,
					(i - 1) * (CELL + GAP),
					0,
					i,
					if key == "Mine" and not view.Closing
						then function()
							send("Take", id)
						end
						else nil
				)
			end
		end
		ui.Theirs.Title.Text = view.Name
		Parts.fit(ui.Theirs.Title, OFFER_W - 180, 28, 14)
		ui.Cards:ClearAllChildren()
		Chrome.scrollBar(ui.Cards)
		local meta = NetClient.LastMeta
		local cards = TradeLogic.Cards(meta and meta.Items, if view.Closing then nil else view.Mine, function(die)
			local d = Display.Dice[die]
			return d and d.Rarity
		end, meta and meta.CardNo)
		ui.None.Visible = #cards == 0 and #view.Mine == 0
		local cols = 8
		for i, c in cards do
			card(
				ui.Cards,
				c.Card,
				c.Left,
				12 + (i - 1) % cols * (CELL + GAP),
				10 + (i - 1) // cols * (CELL + GAP),
				i,
				function()
					if view and not view.Closing then
						send("Add", c.Card)
					end
				end
			)
		end
		ui.Cards.CanvasSize = UDim2.fromOffset(0, math.ceil(#cards / cols) * (CELL + GAP) + 16)
		Parts.setButton(ui.Ready, {
			Style = if view.Ready then "Grey" else "Green",
			Label = if view.Ready then "NOT READY" else "READY",
			Enabled = not view.Closing and #view.Mine + #view.Theirs > 0,
		})
		Parts.setButton(ui.Cancel, { Style = "Red", Label = "CANCEL", Enabled = not view.Closing })
		paintStatus()
	end

	local function build(root, Z)
		ui.Z = Z
		for _, name in { "Table", "List" } do
			ui[name] = make("Frame", {
				Name = name,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = Z,
			}, root)
		end
		buildTable(ui.Table)
		buildList(ui.List)
		return function()
			ui.Render()
		end
	end

	menu = SimpleMenu.new(
		parent,
		{ hud = deps.hud, name = "Trade", title = "TRADING", W = W, H = H, build = build, Up = 6 }
	)
	menu.Shell:OnClose(function()
		if view and not view.Closing then
			view = nil
			send("Cancel", false)
		end
	end)

	function ui.Render() -- on open and on every Meta (SimpleMenu), and when the server sends the table
		ui.Table.Visible, ui.List.Visible = view ~= nil, view == nil
		if view then
			renderTable()
		else
			renderList()
		end
		menu.Shell:Fit()
	end
	local function refresh()
		if menu:IsOpen() then
			ui.Render()
		end
	end
	for _, conn in
		{
			NetClient.Trade:Connect(function(p)
				if p.Kind == "Table" then
					view, due = p, if p.Left then os.clock() + p.Left else nil
					if menu:IsOpen() then
						refresh()
					elseif not p.Closing then
						deps.open()
					end
				elseif p.Kind == "End" then
					local mine = view ~= nil or p.Code == "Done" -- a table this player closed says nothing more
					view, due = nil, nil
					local got = {}
					for _, token in p.Got or {} do
						table.insert(got, { Kind = "Item", Id = TradeRules.Split(token), Amount = 1 })
					end
					if mine then
						menu:Close()
						toast(TradeLogic.Text(p.Code) :: string)
					end
					if #got > 0 then
						deps.fly(got)
					end
				end
			end),
			RunService.Heartbeat:Connect(function()
				if view and due and menu:IsOpen() then
					paintStatus()
				end
			end),
			Players.PlayerAdded:Connect(refresh),
			Players.PlayerRemoving:Connect(function()
				task.defer(refresh)
			end),
		}
	do
		table.insert(menu._conns, conn)
	end

	function menu:Ask(player: Player)
		ui.ask(player)
	end

	return menu
end

return Trade
