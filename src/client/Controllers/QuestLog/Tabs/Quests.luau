-- Quest Log, QUESTS tab: a row of category tabs (All / Daily / Weekly / Dice / Event) over a ScrollingFrame of quest cards with a
-- code-drawn scrollbar. Tab -> data: All = every open quest, the others show their own Section (Dice = one card per die).
-- Quests.new(grid, tabHost) -> :SetRows(rows, all?) :SetResetText(daily, weekly) :SetSelected(id) :OnSelect(cb(id, row))
-- :OnSection(cb(tabId)) :OnClaim(cb(id)) :ShowsRow(row) :GetSection() :SetScroll(n) :SetVisible(b) :Destroy().
-- Visual only; `rows` come from QuestLogic.questRows (already filtered by the search, claimed ones dropped); `all` (unsearched)
-- feeds the red claimable badge on each tab. Design px; `grid` is the list panel's interior.
-- Name paths: QuestsTab.QuestScroll.Row_<Id> (.Claim .Progress), Tabs.Tab_<Id> (.Badge), QuestsTab.ScrollTrack.

local UiKit = require(script.Parent.Parent.Parent.UiKit)
local QuestLogic = require(script.Parent.Parent.QuestLogic)
local Kit = require(script.Parent.Parent.Kit)
local Chrome = require(script.Parent.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Parent.Bag.Parts)
local HudSprites = require(script.Parent.Parent.Parent.Sprites)
local LazyFill = require(script.Parent.Parent.Parent.LazyFill)

local make = UiKit.make

local PAD_L, PAD_T, PAD_B = 8, 6, 6
local GAP, TAB_GAP = 8, 8
local ROW_H = 130 -- quest card height
local CLAIM_W, CLAIM_H, TIMER_W = 88, 30, 96
local GREEN_RIM = Color3.fromRGB(62, 200, 70)
local GREEN_FILL = Color3.fromRGB(25, 38, 28)
local CAT_COL = {
	Dice = Color3.fromRGB(190, 135, 255),
	Event = Color3.fromRGB(255, 120, 160),
	Daily = Color3.fromRGB(90, 200, 255),
	Weekly = Color3.fromRGB(255, 170, 60),
}
-- Sections = the data sections a tab shows (nil: all of them); Empty = the message of a tab with nothing in it.
local TABS = {
	{ Id = "All", Title = "All" },
	{ Id = "Daily", Title = "Daily", Sections = { Daily = true } },
	{ Id = "Weekly", Title = "Weekly", Sections = { Weekly = true } },
	{ Id = "Dice", Title = "Dice", Sections = { Dice = true }, Empty = "No dice quests match" },
	{ Id = "Event", Title = "Event", Sections = { Event = true }, Empty = "No event right now" },
}

local function tabShows(tab, row): boolean
	return tab.Sections == nil or tab.Sections[row.Section] == true
end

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
	local rows, allRows, selected, onSelect, onSection, onClaim = {}, {}, nil, nil, nil, nil
	local tabId = "All"
	local resetText = { Daily = nil, Weekly = nil }
	local setOns, timers = {}, {} -- setOns[id](bool); timers = { { Section, Timer } } of the cards shown
	local sig, fill = nil, nil -- sig: layout signature of the last build; fill: the LazyFill still building cards
	local live, refs = {}, {} -- live[id] = latest row data; refs[id] = { Count, Bar } of the built cards (patched in place)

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

	local function currentTab()
		for _, t in TABS do
			if t.Id == tabId then
				return t
			end
		end
		return TABS[1]
	end

	-- Category tabs over both panels: the chosen one a gold slab, the others dark, a red badge on those holding a claimable quest.
	local function buildTabs(cw: number)
		for _, c in tabBar:GetChildren() do
			c:Destroy()
		end
		local tabH = tabHost.Size.Y.Offset
		local tabW = math.floor((cw - (#TABS - 1) * TAB_GAP) / #TABS)
		local counts = {}
		for _, t in TABS do
			counts[t.Id] = 0
			for _, row in allRows do
				if tabShows(t, row) and QuestLogic.claimState(row) == "Claim" then
					counts[t.Id] += 1
				end
			end
		end
		tabBar.Size = UDim2.fromOffset(cw, tabH)
		for i, tab in TABS do
			local on = tab.Id == tabId
			local btn = make("TextButton", {
				Name = "Tab_" .. tab.Id,
				AutoButtonColor = false,
				Text = "",
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Position = UDim2.fromOffset((i - 1) * (tabW + TAB_GAP), 0),
				Size = UDim2.fromOffset(tabW, tabH),
				ZIndex = tabBar.ZIndex + 1,
			}, tabBar)
			if counts[tabId] == 0 and counts[tab.Id] > 0 then
				btn:SetAttribute("GuideTarget", "GuideQuestDone") -- the Guidebook points at a tab holding a finished quest
			end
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
			local label = Kit.text(btn, {
				Name = "Label",
				Text = tab.Title,
				TextSize = 20,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(tabW - 36, tabH),
				ZIndex = btn.ZIndex + 1,
			}, 2)
			Kit.fit(label, tabW - 36, 20, 12)
			if counts[tab.Id] > 0 then
				local d = math.max(24, math.floor(tabH * 0.5))
				local badge = make("Frame", {
					Name = "Badge",
					BackgroundColor3 = Color3.fromRGB(226, 52, 52),
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(tabW - 14, 6),
					Size = UDim2.fromOffset(d, d),
					ZIndex = btn.ZIndex + 3,
				}, btn)
				make("UICorner", { CornerRadius = UDim.new(0, 999) }, badge)
				Chrome.stroke(badge, Color3.fromRGB(255, 255, 255), 2)
				Kit.text(badge, {
					Name = "Count",
					Text = if counts[tab.Id] > 9 then "9+" else tostring(counts[tab.Id]),
					TextSize = 12,
					Size = UDim2.fromScale(1, 1),
					TextTruncate = Enum.TextTruncate.None,
					ZIndex = badge.ZIndex + 1,
				}, 1)
			end
			btn.Activated:Connect(function()
				if tabId ~= tab.Id then
					tabId = tab.Id
					if onSection then
						onSection(tab.Id)
					end
				end
			end)
		end
	end

	-- icon + amount pill, hugging its text; returns the pill (w, h known to the caller through `pillWidth`)
	local function pillWidth(text: string): number
		return 8 + 20 + 4 + Kit.measure(text, 14) + 10
	end
	local function rewardPill(btn, ref, text: string, right: number, cy: number, z: number)
		local w = pillWidth(text)
		local pill = Chrome.panel(btn, {
			Name = "Reward",
			BackgroundColor3 = Kit.ChipFill,
			NoGradient = true,
			Radius = 999,
			Rim = 2,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromOffset(right, cy),
			Size = UDim2.fromOffset(w, 26),
			ZIndex = z,
		})
		icon(pill, ref, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(8, 13),
			Size = UDim2.fromOffset(20, 20),
			ZIndex = z + 1,
		})
		Kit.text(pill, {
			Name = "Amount",
			Text = text,
			TextSize = 14,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(32, 13),
			Size = UDim2.new(1, -38, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.None,
			ZIndex = z + 1,
		}, 1)
		return w
	end

	local function buildRow(row, order: number, cw: number)
		row = live[row.Id] or row
		local ready = QuestLogic.claimState(row) == "Claim"
		local btn, setOn = Kit.card(scroll, {
			Name = "Row_" .. row.Id,
			LayoutOrder = order,
			Size = UDim2.fromOffset(cw, ROW_H),
		}, {
			Radius = 12,
			Rim = 3,
			Fill = if ready then GREEN_FILL elseif row.Unowned then Color3.fromRGB(26, 26, 29) else nil,
			RimColor = if ready then GREEN_RIM else Color3.fromRGB(72, 72, 80),
			SelColor = if ready then Color3.fromRGB(120, 255, 120) else nil,
		})
		local z = btn.ZIndex + 1
		if ready then
			btn:SetAttribute("GuideTarget", "GuideQuestDone") -- the Guidebook walkthrough outlines a finished quest first
			btn:SetAttribute("GuideQuestRow", true) -- a row, never a tab (the Dice quest step)
		end
		setOns[row.Id] = setOn
		setOn(row.Id == selected)
		btn.Activated:Connect(function()
			if onSelect then
				onSelect(row.Id, live[row.Id] or row)
			end
		end)

		local textL, textR = 14, 14
		local colW = cw - textL - textR
		-- faint art behind the text, right side
		icon(btn, row.Icon, {
			Name = "Art",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cw - 56, ROW_H / 2),
			Size = UDim2.fromOffset(92, 92),
			ImageTransparency = if row.Unowned then 0.97 elseif row.Section == "Dice" then 0.6 else 0.88,
			ZIndex = z,
		})

		-- line 1: category text + reset timer on the left, reward pills on the right (Story has no timer)
		local right = cw - textR
		local rewardsW = 0
		if row.Gems then
			rewardsW += rewardPill(btn, HudSprites.Gem, QuestLogic.short(row.Gems), right, 20, z + 1) + 6
			right -= pillWidth(QuestLogic.short(row.Gems)) + 6
		end
		if row.Gold > 0 then
			rewardsW += rewardPill(btn, HudSprites.Coin, QuestLogic.short(row.Gold), right, 20, z + 1) + 6
		end
		local hasTimer = row.Section == "Daily" or row.Section == "Weekly"
		local kindText = if row.Chest then row.Section .. " Chest" else row.Section .. " Quest"
		local avail = colW - rewardsW - 6
		if hasTimer and Kit.measure(kindText, 13) + 6 + TIMER_W > avail then
			kindText = row.Section -- phones / long amounts: drop the word "Quest"
		end
		if hasTimer and Kit.measure(kindText, 13) + 6 + TIMER_W > avail then
			hasTimer = false -- still no room: the timer lives in the detail panel
		end
		local kind = Kit.text(btn, {
			Name = "Kind",
			Text = kindText,
			TextSize = 13,
			TextColor3 = CAT_COL[row.Section] or Kit.Soft,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, 20),
			Size = UDim2.fromOffset(Kit.measure(kindText, 13) + 8, 24),
			TextTruncate = Enum.TextTruncate.None,
			ZIndex = z + 1,
		}, 1)
		if hasTimer then
			local timer = Kit.timer(btn, {
				Name = "Reset",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromOffset(textL + kind.Size.X.Offset + 6, 20),
				Size = UDim2.fromOffset(TIMER_W, 24),
				ZIndex = z + 1,
			})
			timer.Frame.BackgroundTransparency, timer.Frame.BackgroundColor3 = 0, Kit.PanelFill
			make("UICorner", { CornerRadius = UDim.new(0, 999) }, timer.Frame)
			table.insert(timers, { Section = row.Section, Timer = timer })
			local v = resetText[row.Section]
			timer.Frame.Visible = v ~= nil and v ~= ""
			if v then
				timer:Set("", v)
			end
		end

		-- line 2: the big title; line 3: one subtitle
		local name = Kit.text(btn, {
			Name = "Name",
			Text = row.Name,
			TextSize = 22,
			TextColor3 = if row.Unowned then Kit.Soft else Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, 54),
			Size = UDim2.fromOffset(colW, 32),
			ZIndex = z + 1,
		}, 2)
		Kit.fit(name, colW, 22, 12)
		local sub = Kit.text(btn, {
			Name = "Desc",
			Text = if ready then (if row.Section == "Dice" then "Quest rewards ready to claim!" else "Rewards ready to claim!") else Kit.goldNums(row.Desc),
			RichText = not ready,
			TextSize = 14,
			TextColor3 = if ready then Kit.Green else Kit.Soft,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, 82),
			Size = UDim2.fromOffset(colW, 22),
			ZIndex = z + 1,
		}, 1)
		sub.TextSize = Kit.fitSize(if ready then sub.Text else row.Desc, colW, 14, 10)

		-- line 4: segmented bar, then the small Claim button (finished) or the "n / goal" count
		local ref = {}
		local barY = ROW_H - 27 -- the Claim button is centred here: 12 px clear of the card's bottom rim, 18 of its right rim
		local rightW
		if ready then
			local h = CLAIM_H
			rightW = CLAIM_W
			local claim = Parts.button(btn, {
				Name = "Claim",
				Style = "Green",
				Label = "Claim",
				TextSize = 20,
				Size = UDim2.fromOffset(CLAIM_W, h),
			})
			claim.AnchorPoint, claim.Position = Vector2.new(1, 0.5), UDim2.fromOffset(cw - textR - 4, barY)
			claim.ZIndex = z + 2
			claim.Label.ZIndex = claim.ZIndex + 1
			claim.Activated:Connect(function()
				if onClaim then
					onClaim(row.Id)
				end
			end)
		else
			local text = QuestLogic.progressText(row.Progress, row.Goal)
			rightW = Kit.measure("000 / 000", 15) -- one width so every bar starts and ends alike
			ref.Count = Kit.text(btn, {
				Name = "Progress",
				Text = text,
				TextSize = 15,
				TextXAlignment = Enum.TextXAlignment.Right,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromOffset(cw - textR, barY),
				Size = UDim2.fromOffset(rightW, 28),
				TextTruncate = Enum.TextTruncate.None,
				ZIndex = z + 1,
			}, 1)
			ref.Count.TextSize = Kit.fitSize(text, rightW, 15, 10)
		end
		local segs = if row.Goal <= 12 then math.max(1, row.Goal) else 10
		local bar = Kit.segBar(btn, {
			Name = "Bar",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(textL, barY),
			Size = UDim2.fromOffset(colW - rightW - 12, 14),
			ZIndex = z + 1,
		}, segs)
		bar:Set(QuestLogic.percent(row.Progress, row.Goal), ready)
		ref.Bar = bar
		refs[row.Id] = ref
	end

	-- Rebuilds the tabs and the shown tab's cards (counts are tiny); the scroll offset is the controller's to keep.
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
		local tab = currentTab()
		local list = {}
		for _, row in rows do
			if tabShows(tab, row) then
				table.insert(list, row)
			end
		end
		-- The scrollbar gutter is only kept when the list overflows; otherwise the right gap matches the left.
		local need = PAD_T + PAD_B + #list * (ROW_H + GAP)
		local gutter = if need > H then 20 else PAD_L
		pad.PaddingRight = UDim.new(0, gutter)
		local cw = W - PAD_L - gutter
		-- Same structure as the last build (only progress moved): patch the bars and counts; same everything: nothing to do.
		local parts = { W, H, tabId, gutter, tabHost.Size.X.Offset, tabHost.Size.Y.Offset, Kit.minHit }
		for _, t in TABS do
			local n = 0
			for _, row in allRows do
				if tabShows(t, row) and QuestLogic.claimState(row) == "Claim" then
					n += 1
				end
			end
			table.insert(parts, n)
		end
		table.clear(live)
		for _, row in list do
			live[row.Id] = row
			table.insert(
				parts,
				table.concat({
					row.Id,
					row.Name,
					row.Desc,
					row.Icon,
					row.Section,
					tostring(row.Unowned),
					row.Goal,
					row.Gold,
					row.Gems or 0,
					QuestLogic.claimState(row),
				}, ":")
			)
		end
		local newSig = table.concat(parts, "|")
		if newSig == sig then
			for id, ref in refs do
				local row = live[id]
				ref.Bar:Set(QuestLogic.percent(row.Progress, row.Goal), QuestLogic.claimState(row) == "Claim")
				if ref.Count then
					ref.Count.Text = QuestLogic.progressText(row.Progress, row.Goal)
				end
			end
			return
		end
		sig = newSig
		clearList()
		buildTabs(tabHost.Size.X.Offset)
		sbar.Layout(H - 14, 6, 7, 7)
		fill = LazyFill.run(scroll, list, function(row, i)
			buildRow(row, i, cw)
		end, {
			sync = math.ceil(H / (ROW_H + GAP)) + 1,
			placeholder = function(_, i)
				return make("Frame", {
					Name = "Pending",
					BackgroundTransparency = 1,
					LayoutOrder = i,
					Size = UDim2.fromOffset(cw, ROW_H),
				})
			end,
		})
		if #list == 0 then
			Kit.text(scroll, {
				Name = "Empty",
				Text = tab.Empty or "No quests here",
				TextSize = 22,
				TextColor3 = Kit.Soft,
				TextWrapped = true,
				Size = UDim2.fromOffset(cw, 160),
				ZIndex = scroll.ZIndex + 1,
			}, 2)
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

	function api:SetRows(list, all)
		rows = list or {}
		allRows = all or rows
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
		return tabId
	end
	function api:ShowsRow(row): boolean
		return tabShows(currentTab(), row)
	end
	function api:OnSection(cb)
		onSection = cb
	end
	function api:OnSelect(cb)
		onSelect = cb
	end
	function api:OnClaim(cb)
		onClaim = cb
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
