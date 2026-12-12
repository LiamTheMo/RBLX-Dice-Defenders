-- Quest Log, QUESTS tab: sections (STORY / DAILY / WEEKLY) of quest rows in one ScrollingFrame with a code-drawn scrollbar.
-- Quests.new(grid) -> :SetRows(rows) :SetResetText(daily, weekly) :SetSelected(id) :OnSelect(cb(id, row))
-- :SetScroll(n) :SetVisible(b) :Destroy(). Visual only; rows come from QuestLogic.questRows (already filtered, claimed ones dropped).
-- Design px; `grid` is the list panel's interior. Row layout keys on the width: full (>= 560) or narrow (phones: two lines, stacked rewards).
-- Name paths: QuestsTab.QuestScroll.Head_<Section> / Row_<Id> (.Progress), QuestsTab.ScrollTrack.

local UiKit = require(script.Parent.Parent.Parent.UiKit)
local QuestLogic = require(script.Parent.Parent.QuestLogic)
local Kit = require(script.Parent.Parent.Kit)
local Chrome = require(script.Parent.Parent.Parent.Bag.Chrome)
local LazyFill = require(script.Parent.Parent.Parent.LazyFill)

local make = UiKit.make

local PAD_L, PAD_T, PAD_B = 8, 6, 6
local GAP, TAB_H, TAB_GAP = 6, 54, 8
local PILL_W, PILL_W_NARROW = 84, 62 -- the progress pill; phones get a slimmer one so names keep their room
local STRIP = Color3.fromRGB(21, 21, 24) -- the icon strip, a shade under the row
local SECTIONS = {
	{ Id = "Story", Title = "Story", Icon = "IconQuestScroll" },
	{ Id = "Daily", Title = "Daily", Icon = "QuestCalendar" },
	{ Id = "Weekly", Title = "Weekly", Icon = "QuestCalendarWeek" },
	{ Id = "Infinity", Title = "Infinity", Icon = "IconWings", Soon = true }, -- placeholder icon until the Infinity art exists
	{ Id = "Mastery", Title = "Mastery", Icon = "IconGalaxyDie", Soon = true },
	{ Id = "Achievements", Title = "Achievements", Icon = "IconCrown", Soon = true },
}

local function icon(parent, ref, props)
	props.BackgroundTransparency = 1
	props.ZIndex = props.ZIndex or parent.ZIndex + 1
	local i = make("ImageLabel", props, parent)
	Kit.setIcon(i, ref)
	return i
end

local Quests = {}

function Quests.new(parent, tabHost)
	local api, conns = {}, {}
	local rows, selected, onSelect, onSection = {}, nil, nil, nil
	local pillSize = 15
	local section, tabsRight = "Daily", 0 -- tabsRight: px kept free at the row's right end for CLAIM ALL
	local resetText = { Daily = nil, Weekly = nil }
	local setOns, timers = {}, {} -- setOns[id](bool); timers = { { Section, Timer } } of the rows shown
	local narrow = false
	local function pillWidth(): number
		return if narrow then PILL_W_NARROW else PILL_W
	end
	local sig, fill = nil, nil -- sig: layout signature of the last build; fill: the LazyFill still building rows
	local live, refs = {}, {} -- live[id] = latest row data; refs[id] = { Pill, Kind } of the built rows (patched in place)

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
		PaddingRight = UDim.new(0, 20),
		PaddingTop = UDim.new(0, PAD_T),
		PaddingBottom = UDim.new(0, PAD_B),
	}, scroll)
	make("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	local sbar = Kit.scrollbar(root, scroll, scroll.ZIndex + 2)
	local tabBar = make("Frame", { Name = "Tabs", BackgroundTransparency = 1, ZIndex = tabHost.ZIndex + 1 }, tabHost)

	-- Category tabs (Story / Daily / Weekly) over the list; the claim-all pill sits at the right end of this row (QuestLog places it).
	local function buildTabs(cw: number)
		for _, c in tabBar:GetChildren() do
			c:Destroy()
		end
		local tabW = math.floor((cw - tabsRight - (#SECTIONS - 1) * TAB_GAP) / #SECTIONS)
		local done = {} -- sections holding a finished quest: the Guidebook points at one when the open section has none
		for _, row in rows do
			if QuestLogic.claimState(row) == "Claim" then
				done[row.Section] = true
			end
		end
		tabBar.Size = UDim2.fromOffset(cw - tabsRight, TAB_H)
		for i, sec in SECTIONS do
			local on = sec.Id == section
			local btn = make("TextButton", {
				Name = "Tab_" .. sec.Id,
				AutoButtonColor = false,
				Text = "",
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset((i - 1) * (tabW + TAB_GAP), 0),
				Size = UDim2.fromOffset(tabW, TAB_H),
				ZIndex = tabBar.ZIndex + 1,
			}, tabBar)
			if not done[section] and done[sec.Id] then
				btn:SetAttribute("GuideTarget", "GuideQuestDone")
			end
			-- reference: the chosen tab is a bright gold slab, the others dark slabs with a faint rim
			local grad = make("UIGradient", { Rotation = 90 }, btn)
			Chrome.stroke(btn, if on then Color3.fromRGB(255, 232, 150) else Color3.fromRGB(66, 66, 74), 3)
			local function paint(state: string)
				local k = if state == "Hover" then 0.1 elseif state == "Pressed" then -0.15 else 0
				local top = if on then Color3.fromRGB(255, 208, 84) else Color3.fromRGB(38, 38, 43)
				local bot = if on then Color3.fromRGB(240, 150, 24) else Color3.fromRGB(24, 24, 27)
				local function adj(c: Color3): Color3
					return if k >= 0 then c:Lerp(Color3.new(1, 1, 1), k) else c:Lerp(Color3.new(0, 0, 0), -k)
				end
				grad.Color = ColorSequence.new(adj(top), adj(bot))
			end
			paint("Normal")
			UiKit.wire(btn, paint)
			make("UICorner", { CornerRadius = UDim.new(0, 10) }, btn)
			local isz = TAB_H - 8
			local ic = icon(btn, sec.Icon, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(10, TAB_H / 2),
				Size = UDim2.fromOffset(isz, isz),
				ZIndex = btn.ZIndex + 1,
			})
			local iconOnly = tabW < 104 -- phones: the word would be cut to a letter, so the icon alone is centred
			if iconOnly then
				ic.AnchorPoint, ic.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(tabW / 2, TAB_H / 2)
			end
			local label = Kit.text(btn, {
				Name = "Label",
				Text = sec.Title,
				TextSize = 22,
				TextXAlignment = Enum.TextXAlignment.Left,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(ic.Position.X.Offset + isz + 6, TAB_H / 2),
				Size = UDim2.fromOffset(math.max(20, tabW - isz - 26), TAB_H),
				ZIndex = btn.ZIndex + 1,
			}, 2)
			Kit.fit(label, label.Size.X.Offset, 22, 10)
			label.Visible = not iconOnly
			btn.Activated:Connect(function()
				if section ~= sec.Id then
					section = sec.Id
					if onSection then
						onSection(sec.Id)
					end
				end
			end)
		end
	end

	local function buildRow(row, order: number, cw: number)
		local rowH = math.max(if narrow then 68 else 80, Kit.minHit)
		local btn, setOn = Kit.card(scroll, {
			Name = "Row_" .. row.Id,
			LayoutOrder = order,
			Size = UDim2.fromOffset(cw, rowH),
		}, { Radius = 10, Rim = 3, RimColor = Color3.fromRGB(72, 72, 80) })
		local z = btn.ZIndex + 1
		local cy = rowH / 2
		row = live[row.Id] or row
		if QuestLogic.claimState(row) == "Claim" then
			btn:SetAttribute("GuideTarget", "GuideQuestDone") -- the Guidebook walkthrough outlines a finished quest first
		end
		local complete = row.Goal > 0 and row.Progress >= row.Goal

		-- left strip: gold when selected, with the quest icon (the right half is squared off so only the card's corners round)
		local stripW = if narrow then 46 else 58
		local strip = make("Frame", {
			Name = "Strip",
			BackgroundColor3 = STRIP,
			BorderSizePixel = 0,
			Size = UDim2.new(0, stripW, 1, 0),
			ZIndex = z,
		}, btn)
		make("UICorner", { CornerRadius = UDim.new(0, 10) }, strip)
		local square = make("Frame", {
			Name = "Square",
			BackgroundColor3 = STRIP,
			BorderSizePixel = 0,
			Position = UDim2.new(1, -12, 0, 0),
			Size = UDim2.new(0, 12, 1, 0),
			ZIndex = z,
		}, strip)
		local isz = stripW - 14
		icon(btn, row.Icon, {
			Name = "Icon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(stripW / 2, cy),
			Size = UDim2.fromOffset(isz, isz),
			ZIndex = z + 1,
		})
		setOns[row.Id] = function(on: boolean)
			setOn(on)
			local c = if on then Kit.Gold else STRIP
			strip.BackgroundColor3, square.BackgroundColor3 = c, c
		end
		setOns[row.Id](row.Id == selected)
		btn.Activated:Connect(function()
			if onSelect then
				onSelect(row.Id, live[row.Id] or row)
			end
		end)

		local textL = stripW + 14
		-- progress pill, top right
		local pillW = pillWidth()
		local pillH = if narrow then 24 else 28
		-- phones: the pill sits level with the name (line 2), clear of the reset timer on line 1
		local _, pillLabel = Kit.chip(btn, QuestLogic.progressText(row.Progress, row.Goal), pillW, pillH, {
			Name = "Progress",
			Position = UDim2.fromOffset(cw - 10 - pillW, if narrow then 41 - pillH / 2 else 10),
			ZIndex = z + 1,
		})
		pillLabel.TextSize = pillSize -- one size for every row
		local colW = cw - textL - 16
		-- line 1: "<Section> Quest" and the reset timer pill (Story has none)
		local kind = Kit.text(btn, {
			Name = "Kind",
			Text = row.Section .. " Quest",
			TextSize = 13,
			TextColor3 = if complete then Kit.Green else Kit.Soft,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, 15),
			Size = UDim2.fromOffset(Kit.measure(row.Section .. " Quest", 13) + 8, 24),
			ZIndex = z + 1,
		}, 1)
		if row.Section ~= "Story" then
			local timer = Kit.timer(btn, {
				Name = "Reset",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(textL + kind.Size.X.Offset + 6, 15),
				Size = UDim2.fromOffset(66, if narrow then 22 else 26),
				ZIndex = z + 1,
			})
			timer.Frame.BackgroundTransparency, timer.Frame.BackgroundColor3 = 0, Kit.PanelFill
			make("UICorner", { CornerRadius = UDim.new(0, 999) }, timer.Frame)
			table.insert(timers, { Section = row.Section, Timer = timer })
			if resetText[row.Section] then
				timer:Set("", resetText[row.Section])
			end
		end
		refs[row.Id] = { Pill = pillLabel, Kind = kind }
		local name = Kit.text(btn, {
			Name = "Name",
			Text = row.Name,
			TextSize = 21,
			TextColor3 = Kit.Gold,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, 41),
			Size = UDim2.fromOffset(colW - pillW, 30),
			ZIndex = z + 1,
		}, 2)
		Kit.fit(name, colW - pillW, 21, 10)
		local desc = Kit.text(btn, {
			Name = "Desc",
			Text = Kit.goldNums(row.Desc),
			RichText = true,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL + 1, 65),
			Size = UDim2.fromOffset(colW, 20),
			ZIndex = z + 1,
		}, 1)
		desc.TextSize = Kit.fitSize(row.Desc, colW, 14, 8)
	end

	-- Rebuilds the tabs and the shown section's rows (counts are tiny); the scroll offset is the controller's to keep.
	local dirty, queued = false, false
	local function clearList()
		if fill then
			fill:Cancel()
			fill = nil
		end
		for _, c in scroll:GetChildren() do
			if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then
				c:Destroy()
			end
		end
		table.clear(setOns)
		table.clear(timers)
		table.clear(refs)
	end
	local function rebuild()
		local W, H = parent.Size.X.Offset, parent.Size.Y.Offset
		if W <= 0 then
			clearList()
			sig = nil
			dirty = true -- no size yet: the next resize builds it
			return
		end
		narrow = W < PAD_L + 30 + 560 -- the width the old 30 px gutter implied
		local top = 0
		local list = {}
		for _, row in rows do
			if row.Section == section then
				table.insert(list, row)
			end
		end
		pillSize = 17 -- the longest "1.18k / 15k" sets the size every row's pill shares
		for _, row in list do
			pillSize = math.min(
				pillSize,
				Kit.fitSize(QuestLogic.progressText(row.Progress, row.Goal), pillWidth() - 14, 17, 9)
			)
		end
		-- The scrollbar gutter is only kept when the list overflows; otherwise the right gap matches the left.
		local need = PAD_T + PAD_B + #list * GAP
		for _ = 1, #list do
			need += math.max(if narrow then 62 else 68, Kit.minHit)
		end
		local gutter = if need > H - top then 20 else PAD_L
		pad.PaddingRight = UDim.new(0, gutter)
		local cw = W - PAD_L - gutter
		-- Same structure as the last build (only progress text moved): patch the pills; same everything: nothing to do.
		local parts =
			{ W, H, section, gutter, tostring(narrow), pillSize, tabsRight, tabHost.Size.X.Offset, Kit.minHit }
		table.clear(live)
		for _, row in list do
			live[row.Id] = row
			table.insert(parts, table.concat({ row.Id, row.Name, row.Desc, row.Icon, row.Section, row.Goal }, ":"))
		end
		local newSig = table.concat(parts, "|")
		if newSig == sig then
			for id, ref in refs do
				local row = live[id]
				ref.Pill.Text = QuestLogic.progressText(row.Progress, row.Goal)
				ref.Kind.TextColor3 = if row.Goal > 0 and row.Progress >= row.Goal then Kit.Green else Kit.Soft
			end
			return
		end
		sig = newSig
		clearList()
		buildTabs(tabHost.Size.X.Offset)
		sbar.Layout(H - 14, 6, 7, 7)
		local rowH = math.max(if narrow then 68 else 80, Kit.minHit)
		fill = LazyFill.run(scroll, list, function(row, i)
			buildRow(row, i, cw)
		end, {
			sync = math.ceil(H / (rowH + GAP)) + 1,
			placeholder = function(_, i)
				return make("Frame", {
					Name = "Pending",
					BackgroundTransparency = 1,
					LayoutOrder = i,
					Size = UDim2.fromOffset(cw, rowH),
				})
			end,
		})
		for _, sec in SECTIONS do
			if sec.Soon and sec.Id == section then
				Kit.text(scroll, {
					Name = "Soon",
					Text = "COMING SOON",
					TextSize = 26,
					TextColor3 = Kit.Soft,
					Size = UDim2.fromOffset(cw, 160),
					ZIndex = scroll.ZIndex + 1,
				}, 2)
			end
		end
	end
	-- Rebuild only the shown tab, and once: the grid is shared, so every tab switch resizes it for all three tabs.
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
		for _, t in timers do
			local v = resetText[t.Section]
			t.Timer.Frame.Visible = v ~= nil and v ~= ""
			if v then
				t.Timer:Set("", v)
			end
		end
	end
	function api:SetSelected(id: string?)
		selected = id
		for rid, setOn in setOns do
			setOn(rid == id)
		end
	end
	function api:GetSection(): string
		return section
	end
	function api:OnSection(cb)
		onSection = cb
	end
	function api:SetTabsRight(px: number)
		tabsRight = px
	end
	function api:OnSelect(cb)
		onSelect = cb
	end
	function api:SetScroll(n: number)
		scroll.CanvasPosition = Vector2.new(0, n)
	end
	function api:SetVisible(on: boolean)
		root.Visible, tabBar.Visible = on, on
		flush() -- a tab hidden through a resize or new data catches up here, once
	end
	function api:Destroy()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		if fill then
			fill:Cancel()
		end
		tabBar:Destroy()
		root:Destroy()
	end
	return api
end

return Quests
