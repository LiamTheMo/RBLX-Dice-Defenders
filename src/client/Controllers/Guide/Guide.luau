-- Guidebook: feature-teaching steps as a list on the left, progress + the rewards still to earn on the right.
-- Guide.new(parent, { hud = LobbyHud }) -> SimpleMenu (:Open :Close :Toggle :IsOpen :Destroy).
-- The steps are quests with Section "Guide" (Meta.Quests, QuestLogic.guideRows); each CLAIM sends the usual ClaimQuest.

local NetClient = require(script.Parent.Parent.NetClient)
local BagSprites = require(script.Parent.Parent.Bag.BagSprites)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local QuestLogic = require(script.Parent.Parent.QuestLog.QuestLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local Sprites = require(script.Parent.Parent.Sprites)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local W, H = 1060, 580
local LEFT_W, GAP = 700, 16
local PANEL = Color3.fromRGB(29, 28, 30) -- the Quests menu panel fill
local ROW = Color3.fromRGB(36, 35, 38)
local RIM = Chrome.PanelRim
local GOLD = Color3.fromRGB(255, 191, 51)
local SOFT = Color3.fromRGB(190, 190, 196)
local BLUE = Color3.fromRGB(58, 150, 255)

-- The shared inner panel (same fill, radius and 3 px rim as the other menus); `rim` recolours the outline.
-- The lobby buttons' hues (LobbyHud CELL_HUE): the grey menu icons are coloured as on the button, hue:Lerp(white, 0.3).
local function menu(name: string, hue: Color3)
	return { Art = Sprites.HudIcon[name], Tint = hue:Lerp(Color3.new(1, 1, 1), 0.3) }
end
local STEP_ICON = { -- Art: a menu button icon (Tint) or a ready-coloured item / currency picture
	G2 = menu("Daily", Color3.fromRGB(170, 110, 255)),
	S1 = menu("Roll", Color3.fromRGB(120, 235, 120)),
	G11 = menu("Bag", Color3.fromRGB(255, 200, 60)),
	G3 = menu("Play", Color3.fromRGB(255, 110, 110)),
	G18 = { Art = Sprites.Quest.Merge },
	G19 = menu("Play", Color3.fromRGB(255, 110, 110)),
	G5 = { Art = BagSprites.MatTabletEpic },
	G6 = menu("Bag", Color3.fromRGB(255, 200, 60)),
	G8 = { Art = Sprites.TraitCrystal },
	G9 = menu("Quests", Color3.fromRGB(255, 170, 70)),
	G10 = menu("Codes", Color3.fromRGB(70, 200, 255)),
	G12 = menu("Play", Color3.fromRGB(255, 110, 110)), -- Guidebook II
	G13 = menu("Bag", Color3.fromRGB(255, 200, 60)),
	G14 = menu("Bag", Color3.fromRGB(255, 200, 60)),
	G15 = menu("Play", Color3.fromRGB(255, 110, 110)),
	G16 = menu("Bag", Color3.fromRGB(255, 200, 60)),
	G17 = menu("Quests", Color3.fromRGB(255, 170, 70)),
	Guide = menu("Guide", Color3.fromRGB(255, 205, 70)), -- the right panel's crest
}

local function panel(parent, x, y, w, h, z, fill, rim)
	local f = Chrome.panel(parent, {
		BackgroundColor3 = fill or PANEL,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = z,
		Radius = 14,
		Rim = 3,
	})
	if rim then
		f:FindFirstChildOfClass("UIStroke").Color = rim
	end
	return f
end

local function label(parent, o)
	o.ZIndex = o.ZIndex or parent.ZIndex + 1
	local stroke = o.Stroke or 2
	o.Stroke = nil
	return Parts.text(parent, o, stroke)
end

-- Draws step `id`'s picture (its menu icon in the button's colour, or its item / currency art) on an ImageLabel.
local function setStepIcon(icon: ImageLabel, id: string)
	local art = STEP_ICON[id] or { Art = Sprites.HudIcon.Guide }
	if type(art.Art) == "string" then
		icon.Image = art.Art
	else
		Parts.image(icon, art.Art)
	end
	icon.ImageColor3 = art.Tint or Color3.new(1, 1, 1)
end

local function build(root, Z, onShow)
	local left = panel(root, 0, 0, LEFT_W, H, Z + 1)
	local render, tab -- tab = the chapter shown (1 or 2); chapter II stays locked until every chapter I step is claimed
	local tabBtn = {}
	for c = 1, 2 do
		local b = Parts.button(left, {
			Name = "Chapter" .. c,
			Style = "Grey",
			Label = if c == 1 then "CHAPTER I" else "CHAPTER II",
			TextSize = 22,
			Size = UDim2.fromOffset((LEFT_W - 36) // 2, 38),
		})
		b.Position, b.ZIndex = UDim2.fromOffset(12 + (c - 1) * ((LEFT_W - 36) // 2 + 12), 10), Z + 3
		b.Label.ZIndex = Z + 4
		b.Activated:Connect(function()
			if b:GetAttribute("Enabled") ~= false and tab ~= c then
				tab = c
				render()
			end
		end)
		tabBtn[c] = b
	end
	local nextUp = panel(left, 12, 56, LEFT_W - 24, 64, Z + 2, Color3.fromRGB(14, 18, 30), BLUE)
	local nextIcon = make("ImageLabel", { -- the current step's picture
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.fromOffset(52, 52),
		ZIndex = Z + 4,
	}, nextUp)
	local nextStroke = nextUp:FindFirstChildOfClass("UIStroke")
	local nextHead = label(nextUp, {
		TextSize = 22,
		TextColor3 = BLUE,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(66, 6),
		Size = UDim2.new(1, -80, 0, 28),
	})
	local nextDesc = label(nextUp, {
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(66, 34),
		Size = UDim2.new(1, -80, 0, 24),
	})
	local list = make("ScrollingFrame", {
		Name = "GuideList",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 132),
		Size = UDim2.new(1, -24, 1, -144),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 2,
	}, left)
	Chrome.scrollBar(list)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 5),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
	}, list)

	local rx = LEFT_W + GAP
	local rw = W - rx
	local right = panel(root, rx, 0, rw, H, Z + 1)
	local crest = make("ImageLabel", { -- the Guide button's icon in its lobby colour
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(130, 130),
		ZIndex = right.ZIndex + 1,
	}, right)
	setStepIcon(crest, "Guide")
	local bookTitle = label(right, {
		Text = "Guidebook",
		TextSize = 34,
		Position = UDim2.fromOffset(0, 148),
		Size = UDim2.new(1, 0, 0, 40),
		Stroke = 3,
	})
	local prog = panel(right, 14, 200, rw - 28, 96, Z + 2, Color3.fromRGB(16, 16, 19))
	local progLabel = label(prog, {
		TextSize = 24,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(0.6, 0, 0, 30),
	})
	local progCount = label(prog, {
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(0.5, -14, 0, 30),
	})
	local _, fill = Chrome.track( -- the Quests menus' bar: dark track, glossy amber fill, darker outline
		prog,
		{ Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 22), ZIndex = Z + 3 },
		Color3.fromRGB(255, 190, 20)
	)
	local progNote = label(prog, {
		TextSize = 15,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(14, 70),
		Size = UDim2.new(1, -28, 0, 20),
	})
	local rewHolder = panel(right, 14, 308, rw - 28, 124, Z + 2, Color3.fromRGB(16, 16, 19))
	rewHolder:SetAttribute("GuideTarget", "GuideRewards")
	label(rewHolder, {
		Text = "Rewards",
		TextSize = 18,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -28, 0, 24),
	})
	local pending = {} -- ClaimQuest ids in flight
	local cells = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 3 }, rewHolder)
	local status = Parts.button(right, {
		Name = "Status",
		Style = "Grey",
		Label = "In Progress",
		TextSize = 28,
		Size = UDim2.fromOffset(rw - 28, 56),
	})
	status.Position, status.ZIndex = UDim2.fromOffset(14, H - 70), Z + 3
	status.Interactable = false
	local finalRow -- the completion reward's quest row (QuestLogic.guideFinal)
	local finalHit = make("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Position = status.Position,
		Size = status.Size,
		ZIndex = Z + 5,
	}, right)
	finalHit.Activated:Connect(function()
		if finalRow and QuestLogic.claimState(finalRow) == "Claim" and not pending[finalRow.Id] then
			local id = finalRow.Id
			pending[id] = true
			task.spawn(function()
				NetClient.Request("ClaimQuest", id)
				pending[id] = nil
			end)
		end
	end)

	local lastChapter = nil
	local rowCache = {} -- [quest id] = { Sig, Row }
	local cellsSig = nil
	local ROW_H, ROW_W = 122, LEFT_W - 24 - 12 - 5
	local ROW_SCALE = 1.2 -- every row is drawn this much bigger (rewards included)
	local DW = math.floor(ROW_W / ROW_SCALE) -- the design width of a row
	function render()
		local meta = NetClient.LastMeta
		local current = QuestLogic.guideChapter(meta and meta.Quests) -- II once every chapter I step is claimed
		if tab == nil or tab > current or current ~= lastChapter then -- a chapter just unlocked: the book turns to it
			tab = current
		end
		lastChapter = current
		local chapter = tab -- the chapter the list, progress panel and final reward follow
		for c, b in tabBtn do
			Parts.setButton(b, {
				Style = if c == chapter then "Blue" else "Grey",
				Label = if c == 2 and current < 2
					then "CHAPTER II  LOCKED"
					else if c == 1 then "CHAPTER I" else "CHAPTER II",
				Enabled = c <= current,
			})
		end
		local rows = {}
		for _, q in QuestLogic.guideRows(meta and meta.Quests) do
			if q.Chapter == chapter then
				table.insert(rows, q)
			end
		end
		local indexIn, countIn = {}, {} -- a step's number inside its own chapter, and the chapter's step count
		for i, q in rows do
			countIn[q.Chapter] = (countIn[q.Chapter] or 0) + 1
			indexIn[i] = countIn[q.Chapter]
		end
		bookTitle.Text = if chapter >= 2 then "Guidebook II" else "Guidebook"
		local total = #rows
		local cur = total + 1 -- the first step not yet claimed (a claimable one counts)
		for i, q in rows do
			if not q.Claimed and not q.Soon then -- a SOON step is skipped
				cur = i
				break
			end
		end
		local step = rows[cur]
		nextUp.Visible = true
		local stepReady = step ~= nil and QuestLogic.claimState(step) == "Claim" and not step.Locked
		local bookReward = QuestLogic.guideFinal(meta and meta.Quests, chapter)
		local bookReady = step == nil and bookReward ~= nil and QuestLogic.claimState(bookReward) == "Claim"
		nextUp.BackgroundColor3 = if stepReady or bookReady
			then Color3.fromRGB(40, 28, 10)
			else Color3.fromRGB(14, 18, 30)
		nextStroke.Color = if stepReady or bookReady then GOLD else BLUE
		nextHead.TextColor3 = if stepReady or bookReady then GOLD else BLUE
		setStepIcon(nextIcon, if step then step.Id else "Guide") -- the book itself once every step is done
		if step then
			if stepReady then
				nextHead.Text = `READY!  <font color="#FFFFFF">Claim {step.Name}</font>`
				nextDesc.Text = "Press CLAIM! on its card for the reward."
			else
				nextHead.Text = `NEXT UP  <font color="#FFFFFF">{step.Name}</font>`
				nextDesc.Text = step.Desc
			end
		elseif bookReady then
			nextHead.Text = `READY!  <font color="#FFFFFF">Claim the chapter reward</font>`
			nextDesc.Text = "Press CLAIM on the right."
		else
			nextHead.Text = `<font color="#FFFFFF">All steps done!</font>`
			nextDesc.Text = "You know the basics. Good luck out there."
		end
		local keep = {} -- rows whose signature is unchanged stay as they are; the others are rebuilt
		for _, q in rows do
			keep[q.Id] = true
		end
		for id, c in rowCache do
			if not keep[id] then
				c.Row:Destroy()
				rowCache[id] = nil
			end
		end
		local function rewardsFor(q)
			local chips = {}
			if q.Gold > 0 then
				table.insert(chips, { Kind = "Coin", Text = tostring(q.Gold), Label = "Gold" })
			end
			if q.Gems then
				table.insert(chips, { Kind = "Gem", Text = tostring(q.Gems), Label = "Gems" })
			end
			if q.TraitCrystals then
				table.insert(chips, { Kind = "TraitCrystal", Text = tostring(q.TraitCrystals) })
			end
			if q.RandomDie then
				table.insert(chips, { Kind = "RandomDie", Id = q.RandomDie, Text = "1", Label = q.RandomDie })
			end
			for _, item in q.Items or {} do
				table.insert(chips, { Kind = "Item", Id = item.Id, Text = tostring(item.Amount) })
			end
			return chips
		end
		for i, q in rows do
			local done, now = q.Claimed, i == cur
			local complete = q.Progress >= q.Goal -- finished, even while locked
			local state = QuestLogic.claimState(q)
			local ready = state == "Claim" and not q.Locked and not q.Soon -- complete and unlocked: gold "READY!" look
			local rsig = table.concat({
				indexIn[i],
				countIn[q.Chapter],
				tostring(now),
				q.Name,
				q.Desc,
				q.Progress,
				q.Goal,
				tostring(q.Locked),
				tostring(q.Soon),
				state,
				tostring(done),
				q.Gold,
				tostring(q.Gems),
				tostring(q.TraitCrystals),
				tostring(q.RandomDie),
			}, "/")
			local old = rowCache[q.Id]
			if old and old.Sig == rsig and old.Row.Parent then
				continue
			end
			if old then
				old.Row:Destroy()
			end
			local row = make("Frame", {
				BackgroundColor3 = if ready
					then Color3.fromRGB(40, 28, 10)
					elseif now then Color3.fromRGB(14, 24, 40)
					else ROW,
				LayoutOrder = if done then 1000 + i else i, -- claimed steps sink to the bottom, in order
				Size = UDim2.new(1, 0, 0, math.floor(ROW_H * ROW_SCALE)),
				ZIndex = Z + 3,
			}, list)
			rowCache[q.Id] = { Sig = rsig, Row = row }
			make("UICorner", { CornerRadius = UDim.new(0, 14) }, row)
			make("UIStroke", { Color = if ready then GOLD elseif now then BLUE else RIM, Thickness = 3 }, row)
			if onShow and not done and not complete and not q.Soon then -- tap the card: its on-screen walkthrough plays (CLAIM sits above this)
				local show = make("TextButton", {
					Name = "Show",
					BackgroundTransparency = 1,
					Text = "",
					Size = UDim2.fromScale(1, 1),
					ZIndex = Z + 3,
				}, row)
				if now then
					show:SetAttribute("GuideTarget", "GuideNow") -- the Tour's last stop: the current step's card
				end
				show.Activated:Connect(function()
					onShow(q.Id)
				end)
			end
			local body = make("Frame", { -- the row's contents are laid out at 112 px high and scaled up as one
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(DW, ROW_H),
				ZIndex = Z + 3,
			}, row)
			make("UIScale", { Scale = ROW_SCALE }, body)
			-- icon panel with the step number badge and a rowStatus pill under the glyph
			local ip = make("Frame", {
				BackgroundColor3 = if ready then Color3.fromRGB(78, 54, 14) else Color3.fromRGB(34, 32, 30),
				Position = UDim2.fromOffset(12, 12),
				Size = UDim2.fromOffset(88, 88),
				ZIndex = Z + 4,
			}, body)
			make("UICorner", { CornerRadius = UDim.new(0, 10) }, ip)
			make("UIStroke", { Color = if ready then GOLD else RIM, Thickness = 2 }, ip)
			local icon = make("ImageLabel", { -- the step's own picture
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(58, 58),
				ZIndex = Z + 5,
			}, ip)
			setStepIcon(icon, q.Id)
			if done then -- claimed: the Dice menu's tick over the picture
				local tick = make("ImageLabel", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(78, 68),
					ZIndex = Z + 7,
				}, ip)
				Parts.image(tick, BagSprites.EquippedCheck) -- green; the row veil darkens it with the rest
			end
			local num = make("Frame", {
				BackgroundColor3 = if ready
					then GOLD
					elseif done or complete then Color3.fromRGB(46, 168, 40)
					else Color3.fromRGB(14, 14, 17),
				Position = UDim2.fromOffset(-6, -6),
				Size = UDim2.fromOffset(36, 36),
				ZIndex = Z + 6,
			}, ip)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, num)
			make("UIStroke", {
				Color = if ready
					then Color3.fromRGB(92, 56, 8)
					elseif done or complete then Color3.fromRGB(18, 66, 16)
					else RIM,
				Thickness = 2,
			}, num)
			label(num, { Text = tostring(indexIn[i]), TextSize = 21, Size = UDim2.fromScale(1, 1) })

			if ready or (now and not done) then
				local tag = make("Frame", {
					BackgroundColor3 = if ready then GOLD else Color3.fromRGB(58, 160, 255),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, 0, 1, -13),
					Size = UDim2.fromOffset(74, 22),
					ZIndex = Z + 6,
				}, ip)
				make("UICorner", { CornerRadius = UDim.new(1, 0) }, tag)
				make("UIStroke", { Color = Color3.fromRGB(10, 20, 40), Thickness = 2 }, tag)
				label(tag, {
					Text = if ready then "READY!" else "NEXT UP",
					TextSize = 14,
					TextColor3 = if ready then Color3.fromRGB(58, 30, 8) else Color3.fromRGB(10, 24, 50),
					Size = UDim2.fromScale(1, 1),
					Stroke = 0,
				})
			end
			-- text column
			local function txt(o)
				return label(body, o)
			end
			txt({
				Text = `STEP {indexIn[i]} OF {countIn[q.Chapter]}`,
				TextSize = 16,
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(114, 10),
				Size = UDim2.fromOffset(260, 20),
			})
			txt({
				Text = q.Name,
				TextSize = 28,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(114, 28),
				Size = UDim2.fromOffset(300, 34),
				Stroke = 3,
			})
			txt({
				Text = q.Desc,
				TextSize = 15,
				TextColor3 = SOFT,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(114, 68), -- under the reward cells, left of the claim button
				Size = UDim2.fromOffset(290, 20),
			})
			-- progress bar (the Quests menus' look) with the count inside it
			local frac = math.clamp(q.Progress / math.max(1, q.Goal), 0, 1)
			local barCol = if ready or complete then Color3.fromRGB(70, 210, 50) else Color3.fromRGB(255, 190, 20)
			local _, rowFill = Chrome.track(body, {
				Position = UDim2.fromOffset(114, 94),
				Size = UDim2.fromOffset(190, 12),
				ZIndex = Z + 4,
			}, barCol)
			rowFill.Size = UDim2.fromScale(frac, 1)
			rowFill.Visible = frac > 0
			txt({
				Text = `{math.min(q.Progress, q.Goal)}/{q.Goal}`,
				TextColor3 = if ready or complete then Color3.fromRGB(80, 230, 60) else Color3.new(1, 1, 1),
				TextSize = 18,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(312, 87),
				Size = UDim2.fromOffset(80, 26),
			})
			-- rewards (top right) and the rowStatus button (bottom right)
			local chips = rewardsFor(q)
			local side, cgap = 60, 12
			for k, chip in chips do
				local holder = make("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(DW - 12 - k * (side + cgap) + cgap, 8),
					Size = UDim2.fromOffset(side, side),
					ZIndex = Z + 4,
				}, body)
				RewardCell.Build(holder, chip, 0, 0, side, Z + 4, k, true)
			end
			-- the Quests menu's claim button: green CLAIM when ready, grey while in progress / locked / claimed
			local claimable = state == "Claim" and not q.Locked and not q.Soon
			local hit = make("TextButton", {
				BackgroundTransparency = 1,
				Text = "",
				Position = UDim2.fromOffset(DW - 12 - 124, 84),
				Size = UDim2.fromOffset(124, 30),
				ZIndex = Z + 6,
			}, body)
			local visual = Parts.button(hit, {
				Name = "Claim",
				Style = if claimable then "Green" else "Grey",
				Label = if done
					then "CLAIMED"
					elseif q.Soon then "SOON"
					elseif q.Locked then "LOCKED"
					elseif claimable then "CLAIM!"
					else "IN PROGRESS",
				TextSize = 18,
				Size = UDim2.fromScale(1, 1),
			})
			visual.ZIndex = Z + 5
			visual.Interactable = false -- the hit button above takes the tap
			visual.Selectable = false
			Parts.setButton(visual, {
				Style = if claimable then "Green" else "Grey",
				Label = if done
					then "CLAIMED"
					elseif q.Soon then "SOON"
					elseif q.Locked then "LOCKED"
					elseif claimable then "CLAIM!"
					else "IN PROGRESS",
				Enabled = claimable,
			})
			if done then
				visual.Label.Text = "Claimed!"
				visual.Label.TextColor3 = Color3.fromRGB(80, 230, 60)
			end
			UiKit.wire(hit, function(st)
				visual:SetAttribute("DebugState", if st == "Normal" then nil else st)
			end)
			hit.Visible = true
			hit.Active = claimable
			if now and claimable then -- the current step is already done (Daily claimed before the Tour): the Tour ends on its CLAIM!
				hit:SetAttribute("GuideTarget", "GuideNow")
				hit:SetAttribute("GuideNowClaim", true)
			end
			hit.Activated:Connect(function()
				if not claimable or pending[q.Id] then
					return
				end
				pending[q.Id] = true
				task.spawn(function()
					NetClient.Request("ClaimQuest", q.Id)
					pending[q.Id] = nil
				end)
			end)
			if q.Locked or done then -- greyed out until the steps before it are claimed, and once taken
				local veil = make("Frame", {
					BackgroundColor3 = Color3.new(0, 0, 0),
					BackgroundTransparency = 0.55,
					BorderSizePixel = 0,
					Size = UDim2.fromScale(1, 1),
					ZIndex = Z + 8,
				}, row)
				make("UICorner", { CornerRadius = UDim.new(0, 14) }, veil)
			end
		end
		-- progress
		local nDone, chapterTotal = 0, countIn[chapter] or 0
		for _, q in rows do
			if q.Chapter == chapter and (q.Claimed or q.Soon) then -- the final reward counts a waiting step, as the server does
				nDone += 1
			end
		end
		local pct = if chapterTotal > 0 then nDone / chapterTotal else 0
		progLabel.Text = `Progress <font color="#FFBF33">{math.floor(pct * 100 + 0.5)}%</font>`
		progCount.Text = `{nDone} / {chapterTotal}`
		fill.Size = UDim2.fromScale(pct, 1)
		fill.Visible = nDone > 0
		progNote.Text = if nDone >= chapterTotal
			then "Every step complete"
			else `{chapterTotal - nDone} more step{if chapterTotal - nDone == 1 then "" else "s"} to go`
		finalRow = QuestLogic.guideFinal(meta and meta.Quests, chapter) -- the reward for finishing the whole Guidebook
		local chips = if finalRow then rewardsFor(finalRow) else {}
		local csig = ""
		for _, chip in chips do
			csig ..= table.concat({ chip.Kind, tostring(chip.Id), chip.Text, tostring(chip.Label) }, ":") .. ";"
		end
		local rebuildCells = csig ~= cellsSig
		if rebuildCells then
			cellsSig = csig
			for _, c in cells:GetChildren() do
				c:Destroy()
			end
		end
		local avail, cgap = rewHolder.Size.X.Offset - 40, 14 -- 20 px of padding either side; the cells shrink to fit, centred
		local side = math.clamp(math.floor((avail - (#chips - 1) * cgap) / math.max(1, #chips)), 40, 72)
		local x0 = math.floor((rewHolder.Size.X.Offset - (#chips * side + (#chips - 1) * cgap)) / 2)
		for i, chip in if rebuildCells then chips else {} do
			RewardCell.Build(cells, chip, x0 + (i - 1) * (side + cgap), 38, side, Z + 3, i, true)
		end
		rewHolder.Visible = #chips > 0
		local state = if finalRow then QuestLogic.claimState(finalRow) else "Progress"
		Parts.setButton(status, {
			Style = if state == "Claim" then "Green" else "Grey",
			Label = if state == "Claim" then "CLAIM" elseif state == "Claimed" then "Claimed" else "In Progress",
			Enabled = state == "Claim",
		})
		finalHit.Visible = state == "Claim"
	end
	return render
end

local Guide = {}

function Guide.new(parent, deps)
	return SimpleMenu.new(parent, {
		hud = deps.hud,
		name = "Guide",
		title = "GUIDEBOOK",
		W = W,
		H = H,
		build = function(root, Z)
			return build(root, Z, deps.onShow)
		end,
		Up = 14,
	})
end

return Guide
