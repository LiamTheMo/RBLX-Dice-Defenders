-- The Index menu (lobby HUD "Index"): every die and every enemy as a cell; pressing one shows what it is, what it can do and where it
-- comes from. What is listed and every text is IndexLogic's; this file only draws it.
-- Index.new(parent, { hud = LobbyHud }) -> a SimpleMenu

local RunService = game:GetService("RunService")

local AbilityRows = require(script.Parent.Parent.AbilityRows)
local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local BossPortraitSprites = require(script.Parent.Parent.BossPortraitSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local IndexLogic = require(script.Parent.IndexLogic)
local LazyFill = require(script.Parent.Parent.LazyFill)
local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Showcase = require(script.Parent.Parent.Dice.Showcase)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)
local NumberFormat = require(game:GetService("ReplicatedStorage").Shared.NumberFormat)
local PipAbilities = require(game:GetService("ReplicatedStorage").Shared.PipAbilities)

local make = UiKit.make
local W, H = 1068, 590
local LIST_W, BAR_H = 690, 66 -- the left side; the detail panel fills the rest
local COLS, CELL, GAP, HEAD = 6, 104, 9, 40 -- cells and a group's heading
local SIDE_X, SIDE_W, STAGE_H = 704, 364, 214
local WHITE, BLACK, DARK = Color3.new(1, 1, 1), Color3.new(0, 0, 0), Color3.fromRGB(16, 14, 26)
local GOLD, GREY, SOFT = Color3.fromRGB(249, 199, 53), Color3.fromRGB(70, 70, 82), Color3.fromRGB(190, 190, 206)
local GREEN = Color3.fromRGB(86, 214, 70)
local LEFT = Enum.TextXAlignment.Left
local TABS = { "Dice", "Enemies" }
local ROLE_TEXT = {
	Grunt = "Walks the road in groups.",
	Runner = "Half the health, but much faster.",
	Brute = "Big and tough. Do not let it in.",
}

local Index = {}

local function text(at, name: string, str: string, size: number, x: number, y: number, w: number, props: any?)
	local p = props or {}
	p.Name, p.Text, p.TextSize = name, str, size
	p.Position, p.Size = UDim2.fromOffset(x, y), p.Size or UDim2.fromOffset(w, math.ceil(size * 1.3))
	return Parts.text(at, p, if size >= 26 then 3 else 2)
end

local function corner(at, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, at)
end

local function image(at, name: string, id: string, x: number, y: number, size: number, z: number)
	return make("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Image = id,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
	}, at)
end

local function build(root, Z: number, shell)
	local tab, picked, drawn, shownKey = "Dice", {}, nil, nil
	local cells, fill = {}, nil -- [row id] = { ring }, the running LazyFill
	local render

	-- the bar: two tabs and how much is found
	local bar = Chrome.panel(root, { Name = "Bar", Size = UDim2.fromOffset(LIST_W, BAR_H), ZIndex = Z })
	local tabs = {}
	for i, name in TABS do
		local b = make("TextButton", {
			Name = name,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = WHITE,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(10 + (i - 0.5) * 178 + (i - 1) * 8, BAR_H / 2),
			Size = UDim2.fromOffset(178, BAR_H - 20),
			ZIndex = Z + 1,
		}, bar)
		corner(b, 12)
		local tone = make("UIGradient", { Rotation = 90 }, b)
		local rim = Chrome.stroke(b, GREY, 2)
		text(b, "Label", name, 28, 0, 4, 178)
		Parts.interact(b)
		b.Activated:Connect(function()
			tab = name
			render()
		end)
		tabs[name] = function(on: boolean)
			local c = if on then GOLD else GREY
			tone.Color = ColorSequence.new(c, c:Lerp(BLACK, 0.3))
			rim.Color = c:Lerp(WHITE, 0.35)
		end
	end
	local count = text(bar, "Count", "", 22, 392, 6, 284)
	local track, trackFill = Chrome.track(bar, {
		Name = "Track",
		Position = UDim2.fromOffset(392, 38),
		Size = UDim2.fromOffset(284, 16),
		ZIndex = Z + 1,
	}, GREEN)

	local list = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, BAR_H + 8),
		Size = UDim2.fromOffset(LIST_W, H - BAR_H - 8),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z,
	}, root)
	Chrome.scrollBar(list)

	-- the detail panel
	local side = Chrome.panel(root, {
		Name = "Detail",
		Position = UDim2.fromOffset(SIDE_X, 0),
		Size = UDim2.fromOffset(SIDE_W, H),
		ZIndex = Z,
	})
	local stage = make("Frame", {
		Name = "Stage",
		BackgroundColor3 = WHITE,
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(SIDE_W - 12, STAGE_H),
		ZIndex = Z + 1,
	}, side)
	corner(stage, 12)
	local stageTone = make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, stage)
	local shine = make("ImageLabel", {
		Name = "Shine",
		BackgroundTransparency = 1,
		Image = BagSprites.CardShine.Image,
		ImageTransparency = 0.3,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z + 2,
	}, stage)
	corner(shine, 12)
	local view = make("ViewportFrame", {
		Name = "Die",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Ambient = Color3.fromRGB(176, 170, 200),
		LightColor = Color3.fromRGB(255, 246, 236),
		LightDirection = Vector3.new(-0.5, -1, -0.9),
		ZIndex = Z + 3,
	}, stage)
	local camera = make("Camera", { FieldOfView = 12 }, view)
	camera.CFrame = CFrame.new(0, 0, STAGE_H / 200 / math.tan(math.rad(6)))
	view.CurrentCamera = camera
	local die = Showcase.new(make("WorldModel", {}, view), CFrame.new(0, 0.04, 0), 1.02, 0)
	local portrait = image(stage, "Portrait", "", (SIDE_W - 12 - 184) / 2, 14, 184, Z + 3)
	local name = text(side, "Name", "", 36, 12, STAGE_H - 24, SIDE_W - 24, { ZIndex = Z + 6 })
	local pill = make("Frame", {
		Name = "Pill",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromOffset(SIDE_W / 2, STAGE_H + 24),
		Size = UDim2.fromOffset(0, 30),
		ZIndex = Z + 5,
	}, side)
	local facts = make("Frame", {
		Name = "Facts",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, STAGE_H + 62),
		Size = UDim2.fromOffset(SIDE_W - 24, 58),
		ZIndex = Z + 1,
	}, side)
	local rows = make("ScrollingFrame", {
		Name = "Abilities",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, STAGE_H + 128),
		Size = UDim2.fromOffset(SIDE_W - 24, H - STAGE_H - 128 - 58),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 1,
	}, side)
	Chrome.scrollBar(rows)
	local foot = Chrome.strip(side, {
		Name = "Foot",
		Position = UDim2.fromOffset(12, H - 50),
		Size = UDim2.fromOffset(SIDE_W - 24, 40),
		ZIndex = Z + 1,
	})
	local footText = text(foot, "Text", "", 20, 8, 7, SIDE_W - 40)

	local function fact(i: number, icon: string, label: string, value: string)
		local w = (SIDE_W - 24 - 16) / 3
		local box = Chrome.strip(facts, {
			Name = label,
			Position = UDim2.fromOffset((i - 1) * (w + 8), 0),
			Size = UDim2.fromOffset(w, 58),
			ZIndex = Z + 1,
		})
		image(box, "Icon", icon, 5, 14, 30, Z + 2)
		text(box, "Label", label, 15, 38, 6, w - 42, { TextColor3 = SOFT, TextXAlignment = LEFT })
		local v = text(box, "Value", value, 22, 38, 25, w - 42, { TextXAlignment = LEFT })
		Parts.fit(v, w - 42, 22, 14)
	end

	-- one line of a boss or an enemy: its name in gold over what it does
	local function line(y: number, head: string?, body: string): number
		local w = SIDE_W - 24 - 14
		local box = Chrome.strip(rows, {
			Name = head or "Line",
			Position = UDim2.fromOffset(2, y + 2),
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromOffset(w, 0),
			ZIndex = Z + 1,
		})
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 8),
		}, box)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, box)
		if head then
			Parts.text(box, {
				Name = "Head",
				Text = head,
				TextSize = 20,
				TextColor3 = GOLD,
				TextXAlignment = LEFT,
				Size = UDim2.new(1, 0, 0, 25),
				LayoutOrder = 1,
			}, 2)
		end
		Parts.text(box, {
			Name = "Body",
			Text = body,
			TextSize = 17,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextXAlignment = LEFT,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 20),
			LayoutOrder = 2,
		}, 1.5)
		return y + box.AbsoluteSize.Y / math.max(0.01, root.AbsoluteSize.X / W) + 7
	end

	local function detail(row)
		local key = tab
			.. row.Id
			.. tostring(row.Found)
			.. tostring(row.Copies)
			.. tostring(row.Level)
			.. tostring(row.Number)
		if key == shownKey then
			return
		end
		shownKey = key
		facts:ClearAllChildren()
		rows:ClearAllChildren()
		pill:ClearAllChildren()
		rows.CanvasPosition = Vector2.zero
		local isDie = tab == "Dice"
		local role = IndexLogic.Role[row.Role]
		local rarity = if isDie then row.Rarity else role.Rarity
		local colour = Parts.RarityColor[rarity]
		stageTone.Color = ColorSequence.new(colour:Lerp(BLACK, 0.25), colour:Lerp(DARK, 0.7))
		name.Text = if row.Hidden then "???" else row.Name
		Parts.fit(name, SIDE_W - 24, 36, 20)
		Parts.Pill(pill, rarity, if isDie then rarity else role.Name, { TextSize = 19, H = 30 })
		view.Visible, portrait.Visible = isDie and not row.Hidden, not isDie or row.Hidden
		local y = 0
		if isDie then
			die.set(if row.Hidden then nil else row.Id)
			if row.Hidden then
				portrait.Image, portrait.ImageColor3 = BagSprites.RandomDieSecret.Image, Color3.fromRGB(24, 6, 12)
			end
			local hide = row.Hidden
			fact(1, Sprites.Stat.Damage, "Damage", if hide then "?" else NumberFormat.Compact(row.Damage))
			fact(2, Sprites.Stat.Speed, "Speed", if hide then "?" else NumberFormat.Compact(row.Speed) .. "s")
			fact(3, Sprites.Stat.Target, "Targets", if hide then "?" else row.Target)
			if hide then
				y = line(0, nil, "A Secret die. Find it to see what it can do.")
			else
				y = AbilityRows.draw(
					rows,
					PipAbilities.rows(row.Id) or {},
					{ Width = SIDE_W - 24 - 12, Size = 17, Z = Z + 2 }
				)
			end
			footText.Text = if row.Found
				then `Level {row.Level or 1}, {NumberFormat.Commas(row.Copies)} spare {if row.Copies == 1
					then "copy"
					else "copies"}`
				else IndexLogic.source(row.Id, NetClient.LastCatalog, NetClient.LastMeta)
			if row.Number then
				footText.Text = `{row.Number}. {footText.Text}`
			end
			footText.TextColor3 = if row.Found then WHITE else GOLD
		else
			die.set(nil)
			portrait.Image, portrait.ImageColor3 = BossPortraitSprites[row.Model].Image, WHITE
			fact(1, Sprites.Hud.HeartFull, "Health", role.Health)
			fact(2, Sprites.Stat.Speed, "Speed", role.Speed)
			fact(3, Sprites.Stat.Damage, "If it gets in", `-{role.Hearts}`)
			for _, a in IndexLogic.abilities(row.World, row.Look) do
				y = line(y, a.Name, a.Text)
			end
			if y == 0 then
				y = line(0, nil, ROLE_TEXT[row.Role] or "Fights with its bare strength.")
			end
			footText.Text, footText.TextColor3 = `Found in {row.Place}`, WHITE
		end
		Parts.fit(footText, SIDE_W - 40, 20, 14)
		rows.CanvasSize = UDim2.fromOffset(0, y)
	end

	local function pick(row)
		local before = cells[picked[tab] and picked[tab].Id]
		if before then
			before(false)
		end
		picked[tab] = row
		if cells[row.Id] then
			cells[row.Id](true)
		end
		detail(row)
	end

	local function cell(item)
		local row, isDie = item.Row, item.Row.Rarity ~= nil
		local colour = Parts.RarityColor[row.Rarity or IndexLogic.Role[row.Role].Rarity]
		local known = not isDie or row.Found
		local face = make("TextButton", {
			Name = row.Id,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = WHITE,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(item.X + CELL / 2, item.Y + CELL / 2),
			Size = UDim2.fromOffset(CELL, CELL),
			ZIndex = Z + 1,
		}, list)
		corner(face, 14)
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(
				colour:Lerp(BLACK, if known then 0.38 else 0.72),
				colour:Lerp(BLACK, if known then 0.7 else 0.86)
			),
		}, face)
		local rim = make("UIStroke", {
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, face)
		local art = if row.Hidden
			then BagSprites.RandomDieSecret.Image
			elseif isDie then Sprites.Dice[Sprites.DieArt[row.Id] or ""] or ""
			else BossPortraitSprites[row.Model].Image
		local icon = image(face, "Icon", art, 15, 5, CELL - 30, Z + 2)
		if not known then
			icon.ImageColor3 = Color3.fromRGB(12, 10, 18)
		end
		local label = text(face, "Name", if row.Hidden then "???" else row.Name, 17, 4, CELL - 27, CELL - 8, {
			TextColor3 = if known then WHITE else SOFT,
			ZIndex = Z + 3,
		})
		Parts.fit(label, CELL - 10, 17, 11)
		Parts.interact(face)
		face.Activated:Connect(function()
			pick(row)
		end)
		local function select(on: boolean)
			rim.Color = if on then WHITE elseif known then colour else colour:Lerp(BLACK, 0.5)
			rim.Thickness = if on then 5 else 3
		end
		cells[row.Id] = select
		select(picked[tab] ~= nil and picked[tab].Id == row.Id)
	end

	local function place(rowsOf: { any }, y: number, items: { any }): number
		for i, row in rowsOf do
			table.insert(items, {
				Row = row,
				X = 6 + (i - 1) % COLS * (CELL + GAP),
				Y = y + (i - 1) // COLS * (CELL + GAP),
			})
		end
		return y + math.ceil(#rowsOf / COLS) * (CELL + GAP)
	end

	function render()
		for name_, paint in tabs do
			paint(name_ == tab)
		end
		local items, y, key = {}, 6, tab
		local heads = {}
		track.Visible = tab == "Dice"
		if tab == "Dice" then
			local dice, found = IndexLogic.dice(NetClient.LastCatalog, NetClient.LastMeta)
			y = place(dice, y, items)
			for _, row in dice do
				key ..= if row.Found then row.Id else "-"
			end
			count.Text = `Found {found} / {#dice}`
			count.Position = UDim2.fromOffset(392, 6)
			trackFill.Size = UDim2.fromScale(found / math.max(1, #dice), 1)
		else
			local access = NetClient.Last and NetClient.Last.FeatureAccess
			local groups = IndexLogic.enemies(function(model)
				return BossPortraitSprites[model] ~= nil
			end, access ~= nil and access.EventUruk == true)
			local total = 0
			for _, g in groups do
				table.insert(heads, { Text = g.Name, Y = y })
				y = place(g.Rows, y + HEAD, items) + 6
				total += #g.Rows
			end
			count.Text = `{total} enemies`
			count.Position = UDim2.fromOffset(392, 18)
		end
		if key ~= drawn then
			local sameTab = drawn ~= nil and string.sub(drawn, 1, #tab) == tab
			drawn = key
			if fill then
				fill:Cancel()
			end
			list:ClearAllChildren()
			table.clear(cells)
			list.CanvasSize = UDim2.fromOffset(0, y)
			if not sameTab then
				list.CanvasPosition = Vector2.zero
			end
			for _, h in heads do
				text(
					list,
					"Head",
					h.Text,
					26,
					8,
					h.Y,
					LIST_W - 20,
					{ TextColor3 = GOLD, TextXAlignment = LEFT, ZIndex = Z + 2 }
				)
			end
			fill = LazyFill.run(list, items, cell, { sync = 5 * COLS })
		end
		local chosen = picked[tab] and picked[tab].Id
		local row = items[1] and items[1].Row
		for _, item in items do -- the same die again, with its new numbers
			if item.Row.Id == chosen then
				row = item.Row
			end
		end
		if row then
			pick(row)
		end
	end

	local turning = RunService.RenderStepped:Connect(function()
		if shell:IsOpen() and view.Visible then
			die.pose(os.clock())
		end
	end)
	root.Destroying:Connect(function()
		turning:Disconnect()
	end)
	shell:OnClose(function()
		die.props(false)
	end)
	return function()
		die.props(true)
		render()
	end
end

function Index.new(parent, deps)
	return SimpleMenu.new(parent, { hud = deps.hud, name = "Index", title = "Index", W = W, H = H, build = build })
end

return Index
