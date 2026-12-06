-- Quest Log, QUESTS tab: sections (STORY / DAILY / WEEKLY) of quest rows in one ScrollingFrame with a code-drawn scrollbar.
-- Quests.new(grid) -> :SetRows(rows) :SetResetText(daily, weekly) :SetSelected(id) :OnSelect(cb(id, row))
-- :SetScroll(n) :SetVisible(b) :Destroy(). Visual only; rows come from QuestLogic.questRows (already filtered, claimed ones dropped).
-- Design px; `grid` is the list panel's interior. Row layout keys on the width: full (>= 560) or narrow (phones: two lines, stacked rewards).
-- Name paths: QuestsTab.QuestScroll.Head_<Section> / Row_<Id> (.Progress), QuestsTab.ScrollTrack.

local UiKit = require(script.Parent.Parent.Parent.UiKit)
local HudSprites = require(script.Parent.Parent.Parent.Sprites)
local QuestLogic = require(script.Parent.Parent.QuestLogic)
local Kit = require(script.Parent.Parent.Kit)
local BagSprites = require(script.Parent.Parent.Parent.Bag.BagSprites)

local make = UiKit.make
local WHITE = Color3.new(1, 1, 1)

local PAD_L, PAD_R, PAD_T, PAD_B = 8, 20, 6, 6 -- right = scrollbar gutter
local GEM_COL, COIN_COL = 104, 128 -- fixed reward column widths (icon, gap, widest amount): the bar column never moves
local ROW_H, GAP, HEAD_H, SEC_GAP = 50, 5, 40, 12
local SECTIONS = {
	{ Id = "Story", Title = "STORY", Icon = "IconQuestScroll", Reset = false },
	{ Id = "Daily", Title = "DAILY", Icon = "QuestCalendar", Reset = true },
	{ Id = "Weekly", Title = "WEEKLY", Icon = "QuestCalendarWeek", Reset = true, Mark = "7" },
}

local function icon(parent, ref, props)
	props.BackgroundTransparency = 1
	props.ZIndex = props.ZIndex or parent.ZIndex + 1
	local i = make("ImageLabel", props, parent)
	Kit.setIcon(i, ref)
	return i
end

local Quests = {}

function Quests.new(parent)
	local api, conns = {}, {}
	local rows, selected, onSelect = {}, nil, nil
	local resetText = { Daily = nil, Weekly = nil }
	local setOns, heads = {}, {} -- setOns[id](bool); heads[sectionId] = timer
	local narrow = false

	local root = make("Frame", {
		Name = "QuestsTab",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = parent.ZIndex,
	}, parent)
	local scroll = make("ScrollingFrame", {
		Name = "QuestScroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 0, -- the code-drawn bar below replaces the native one; wheel, touch and drag still scroll
		ScrollBarImageTransparency = 1, -- a 0-thickness bar still draws a 1 px hairline
		ZIndex = root.ZIndex + 1,
	}, root)
	local pad = make("UIPadding", {
		PaddingLeft = UDim.new(0, PAD_L),
		PaddingRight = UDim.new(0, PAD_R),
		PaddingTop = UDim.new(0, PAD_T),
		PaddingBottom = UDim.new(0, PAD_B),
	}, scroll)
	make("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	local sbar = Kit.scrollbar(root, scroll, scroll.ZIndex + 2)

	local function buildHeader(sec, order: number, first: boolean, cw: number)
		local f = make("Frame", {
			Name = "Head_" .. sec.Id,
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Size = UDim2.fromOffset(cw, HEAD_H + (if first then 0 else SEC_GAP - GAP)),
			ZIndex = scroll.ZIndex + 1,
		}, scroll)
		local topPad = if first then 0 else SEC_GAP - GAP
		local strip = f -- plain header (mockup): title, large calendar icon, clock + "Resets in"
		local isz = if narrow then 36 else 44
		local ic = icon(f, sec.Icon, {
			Name = "Icon",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(if narrow then 4 else 8, topPad + HEAD_H / 2),
			Size = UDim2.fromOffset(isz, isz),
			ZIndex = strip.ZIndex + 1,
		})
		if sec.Mark then -- the weekly calendar's page number (live text, the art is a blank page)
			make("TextLabel", {
				Name = "Mark",
				BackgroundTransparency = 1,
				Font = Enum.Font.FredokaOne,
				Text = sec.Mark,
				TextSize = math.floor(isz * 0.42),
				TextColor3 = Color3.fromRGB(215, 40, 52),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.64),
				Size = UDim2.fromScale(0.6, 0.4),
				ZIndex = ic.ZIndex + 1,
			}, ic)
		end
		local timerW = if narrow then 150 else 226
		local textL = (if narrow then 4 else 8) + isz + 8
		local timer
		if sec.Reset then
			timer = Kit.timer(f, {
				Name = "Reset",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromOffset(cw - 6, topPad + HEAD_H / 2),
				Size = UDim2.fromOffset(timerW, if narrow then 26 else 32),
				ZIndex = strip.ZIndex + 1,
			})
			heads[sec.Id] = timer
			if resetText[sec.Id] then
				timer:Set("Resets in:", resetText[sec.Id])
			end
		end
		local avail = cw - textL - (if sec.Reset then timerW + 12 else 8)
		local title = Kit.text(f, {
			Name = "Title",
			Text = sec.Title,
			TextSize = if narrow then 19 else 25,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, topPad + HEAD_H / 2),
			Size = UDim2.fromOffset(math.max(20, avail), HEAD_H),
			ZIndex = strip.ZIndex + 1,
		}, 2)
		Kit.fit(title, avail, title.TextSize, 12)
	end

	local function buildRow(row, order: number, cw: number)
		local rowH = math.max(if narrow then (if row.Tablet then 66 else 56) else ROW_H, Kit.minHit)
		local btn, setOn = Kit.card(scroll, {
			Name = "Row_" .. row.Id,
			LayoutOrder = order,
			Size = UDim2.fromOffset(cw, rowH),
		}, { Radius = 10 })
		setOns[row.Id] = setOn
		setOn(row.Id == selected)
		btn.Activated:Connect(function()
			if onSelect then
				onSelect(row.Id, row)
			end
		end)
		local z = btn.ZIndex + 1
		local cy = rowH / 2
		local complete = row.Goal > 0 and row.Progress >= row.Goal

		-- Right to left: gem, coin, bar; the left column keeps the rest. No claim tag: claiming is the detail panel / CLAIM ALL.
		local right = cw - 18
		local gold = "+" .. QuestLogic.short(row.Gold or 0)
		local gems = if row.Gems then "+" .. QuestLogic.short(row.Gems) else nil
		local tablet = if row.Tablet then BagSprites["Mat" .. row.Tablet.Id] else nil -- the guaranteed tablet; nil: no art, no chip
		local tabletText = if tablet then "+" .. row.Tablet.Amount else nil

		local barLeft, barW
		local textL = if narrow then 46 else 66
		local nameR
		if not narrow then
			-- Fixed columns (gems, then coin, then the bar): every quest's bar and reward icons sit in the same spot.
			local function reward(ref, text: string, color: Color3, left: number)
				local tw = math.ceil(Kit.measure(text, 22)) + 2
				icon(btn, ref, {
					Name = "RewardIcon",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromOffset(left, cy),
					Size = UDim2.fromOffset(26, 26),
					ZIndex = z,
				})
				Kit.text(btn, {
					Name = "RewardText",
					Text = text,
					TextSize = 22,
					TextColor3 = color,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.None,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromOffset(left + 30, cy),
					Size = UDim2.fromOffset(tw, 28),
					ZIndex = z,
				}, 2)
			end
			local gemLeft = right - GEM_COL
			local coinLeft = gemLeft - 14 - COIN_COL
			if gems then
				reward(HudSprites.Gem, gems, WHITE, gemLeft)
			end
			reward(HudSprites.Coin, gold, Kit.CoinText, coinLeft)
			local tabLeft = coinLeft - 10 - 64
			if tablet then
				reward(tablet, tabletText, WHITE, tabLeft)
			end
			barW = if tablet then 110 else 150
			barLeft = (if tablet then tabLeft else coinLeft) - 14 - barW
			nameR = barLeft - 12
			local bar = Kit.bar(btn, {
				Name = "Progress",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(barLeft, cy),
				Size = UDim2.fromOffset(barW, 22),
				ZIndex = z,
			}, if complete then Kit.Green else Kit.Yellow, 17)
			bar:Set(
				QuestLogic.percent(row.Progress, row.Goal),
				QuestLogic.progressText(row.Progress, row.Goal),
				if complete then Kit.Green else Kit.Yellow
			)
		else
			-- phone: reward stack (coin over gem) right of the bar; the bar sits under the name
			local lines = { { HudSprites.Coin, gold, Kit.CoinText } }
			if gems then
				table.insert(lines, { HudSprites.Gem, gems, Color3.new(1, 1, 1) })
			end
			if tablet then
				table.insert(lines, { tablet, tabletText, Color3.new(1, 1, 1) })
			end
			local widest = math.ceil(Kit.measure("+10,000", 15)) + 2 -- fixed, so the bar is the same width on every row
			local left = right - (18 + 3 + widest)
			for i, l in lines do
				local y = cy + (if #lines == 1 then 0 else (i - (#lines + 1) / 2) * 20)
				icon(btn, l[1], {
					Name = "RewardIcon",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromOffset(left, y),
					Size = UDim2.fromOffset(18, 18),
					ZIndex = z,
				})
				Kit.text(btn, {
					Name = "RewardText",
					Text = l[2],
					TextSize = 15,
					TextColor3 = l[3],
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.None,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromOffset(left + 21, y),
					Size = UDim2.fromOffset(widest, 20),
					ZIndex = z,
				}, 2)
			end
			nameR = left - 8
			barLeft, barW = textL, math.max(40, nameR - textL)
			local bar = Kit.bar(btn, {
				Name = "Progress",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(barLeft, cy + 13),
				Size = UDim2.fromOffset(barW, 16),
				ZIndex = z,
			}, if complete then Kit.Green else Kit.Yellow, 13)
			bar:Set(
				QuestLogic.percent(row.Progress, row.Goal),
				QuestLogic.progressText(row.Progress, row.Goal),
				if complete then Kit.Green else Kit.Yellow
			)
		end

		-- Left column: icon, name (+ desc).
		local isz = if narrow then 34 else 44
		icon(btn, row.Icon, {
			Name = "Icon",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(if narrow then 8 else 14, cy),
			Size = UDim2.fromOffset(isz, isz),
			ZIndex = z,
		})
		local colW = math.max(40, nameR - textL)
		local name = Kit.text(btn, {
			Name = "Name",
			Text = row.Name,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, if narrow then cy - 11 else 15),
			Size = UDim2.fromOffset(colW, 22),
			ZIndex = z,
		}, 2)
		Kit.fit(name, colW, 14, 9)
		if not narrow then
			local desc = Kit.text(btn, {
				Name = "Desc",
				Text = row.Desc,
				TextSize = 11,
				TextColor3 = Kit.Soft,
				TextXAlignment = Enum.TextXAlignment.Left,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(textL + 1, 37),
				Size = UDim2.fromOffset(colW, 16),
				ZIndex = z,
			}, 1)
			Kit.fit(desc, colW, 11, 8)
		end
	end

	-- Rebuilds every section and row (counts are tiny); the scroll offset is the controller's to keep.
	local function rebuild()
		for _, c in scroll:GetChildren() do
			if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
				c:Destroy()
			end
		end
		table.clear(setOns)
		table.clear(heads)
		local W, H = parent.Size.X.Offset, parent.Size.Y.Offset
		if W <= 0 then
			return
		end
		narrow = W < PAD_L + 30 + 560 -- the width the old 30 px gutter implied
		-- The scrollbar gutter is only kept when the list overflows; otherwise the right gap matches the left.
		local need = PAD_T + PAD_B + 3 * HEAD_H + 2 * SEC_GAP + (#rows + 2) * GAP
		for _, r in rows do
			need += math.max(if narrow then (if r.Tablet then 66 else 56) else ROW_H, Kit.minHit)
		end
		local gutter = if need > H then 20 else PAD_L
		pad.PaddingRight = UDim.new(0, gutter)
		local cw = W - PAD_L - gutter
		sbar.Layout(H - 14, 6, 7, 7)
		local order, shown = 0, 0
		for _, sec in SECTIONS do
			local list = {}
			for _, row in rows do
				if row.Section == sec.Id then
					table.insert(list, row)
				end
			end
			order += 1 -- the header stays even with nothing left to claim, so the reset timer is always visible
			buildHeader(sec, order, shown == 0, cw)
			shown += 1
			for _, row in list do
				order += 1
				buildRow(row, order, cw)
			end
		end
	end
	-- Rebuild only the shown tab, and once: the grid is shared, so every tab switch resizes it for all three tabs.
	local dirty, queued = false, false
	local function flush()
		if dirty and root.Visible then
			dirty = false
			rebuild()
		end
	end
	table.insert(
		conns,
		parent:GetPropertyChangedSignal("Size"):Connect(function()
			dirty = true
			if root.Visible and not queued then
				queued = true
				task.defer(function() -- a SetRows right after the resize already rebuilt: then nothing is left to do
					queued = false
					flush()
				end)
			end
		end)
	)

	function api:SetRows(list)
		rows = list or {}
		dirty = true
		flush()
	end
	function api:SetResetText(daily: string?, weekly: string?)
		resetText.Daily, resetText.Weekly = daily, weekly
		for id, timer in heads do
			if resetText[id] and resetText[id] ~= "" then
				timer.Frame.Visible = true
				timer:Set("Resets in:", resetText[id])
			else
				timer.Frame.Visible = false
			end
		end
	end
	function api:SetSelected(id: string?)
		selected = id
		for rid, setOn in setOns do
			setOn(rid == id)
		end
	end
	function api:OnSelect(cb)
		onSelect = cb
	end
	function api:SetScroll(n: number)
		scroll.CanvasPosition = Vector2.new(0, n)
	end
	function api:SetVisible(on: boolean)
		root.Visible = on
		flush() -- a tab hidden through a resize or new data catches up here, once
	end
	function api:Destroy()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		root:Destroy()
	end
	return api
end

return Quests
