-- Quest Log controller: one Shell (title, close, three tabs QUESTS / MASTERY / ACHIEVEMENTS), the shared Toolbar and Detail, and the three lists.
-- QuestLog.new(parent, { hud = LobbyHud, toast = (string) -> () (unused) }) -> :Open(tab?) :Close() :Toggle() :IsOpen() :SetTab(n) :Destroy()
-- Rows come from NetClient.LastMeta (quests, achievement progress, mastery) joined with NetClient.LastCatalog (achievement and
-- mastery names, goals and rewards); re-rendered on NetClient.Meta.
-- Claim: a quest row, achievement or mastery milestone the client shows as claimable sends ClaimQuest (one in flight per id);
-- the server re-checks it and the next Meta decides the Claimed state.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local NetClient = require(script.Parent.Parent.NetClient)
local UiKit = require(script.Parent.Parent.UiKit)
local Shell = require(script.Parent.Parent.Bag.Shell)
local Chrome = require(script.Parent.Parent.Bag.Chrome)
local Parts = require(script.Parent.Parent.Bag.Parts)
local Kit = require(script.Parent.Kit)
local QuestLogic = require(script.Parent.QuestLogic)
local Toolbar = require(script.Parent.Toolbar)
local Detail = require(script.Parent.Detail)
local Quests = require(script.Parent.Tabs.Quests)
local Achievements = require(script.Parent.Tabs.Achievements)
local Mastery = require(script.Parent.Tabs.Mastery)

local ACTION = "QuestLogClose"
local DAY = 86400
local SOON_TABS = { [2] = true, [3] = true } -- MASTERY and ACHIEVEMENTS show COMING SOON for now
local CLAIM_ALL_H = 30 -- design px: a slim Bag-style pill; an invisible hit box grows to >= 44 real px
local CLAIM_ALL_W = Parts.measure("CLAIM ALL", 20) + 36 -- hugs the label

local PLACEHOLDERS = { "Search", "Search", "Search" } -- tab order: QUESTS, MASTERY, ACHIEVEMENTS
local OPTIONS = {
	{ Id = "All", Label = "All Quests" },
	{ Id = "Daily", Label = "Daily" },
	{ Id = "Weekly", Label = "Weekly" },
	{ Id = "Story", Label = "Story" },
	{ Id = "Claimable", Label = "Claimable" },
}
local ACH_OPTIONS = {
	{ Id = "ProgressDesc", Label = "Progress (High → Low)" },
	{ Id = "ProgressAsc", Label = "Progress (Low → High)" },
	{ Id = "Name", Label = "Name (A → Z)" },
}
local MASTERY_OPTIONS = {
	{ Id = "LevelDesc", Label = "Level (High → Low)" },
	{ Id = "LevelAsc", Label = "Level (Low → High)" },
	{ Id = "Name", Label = "Name (A → Z)" },
}
local ACTION_LABEL = { Claim = "CLAIM", Claimed = "CLAIMED", Progress = "CLAIM" } -- Progress: a disabled CLAIM

-- Detail models carry ClaimId, the ClaimQuest id their button sends (nil: nothing to claim).
local function questModel(row, busy)
	local state = QuestLogic.claimState(row)
	return {
		Kind = "Quest",
		Title = "QUEST DETAILS",
		Name = row.Name,
		Icon = row.Icon,
		ClaimId = row.Id,
		Body = { Desc = row.Desc, Progress = row.Progress, Goal = row.Goal, Gold = row.Gold, Gems = row.Gems },
		Action = { Label = ACTION_LABEL[state], State = state, Enabled = state == "Claim" and not busy },
	}
end

local function achModel(item, busy)
	local state = QuestLogic.claimState(item)
	return {
		Kind = "Achievement",
		Title = "ACHIEVEMENT",
		Name = item.Name,
		ClaimId = item.Id,
		Body = item,
		Action = { Label = ACTION_LABEL[state], State = state, Enabled = state == "Claim" and not busy },
	}
end

local function masteryModel(row, pending)
	local id, state = QuestLogic.masteryClaim(row)
	return {
		Kind = "Mastery",
		Title = "MASTERY DETAILS",
		Name = row.Name,
		ClaimId = id,
		Body = row,
		Action = { Label = ACTION_LABEL[state], State = state, Enabled = id ~= nil and not pending[id] },
	}
end

local QuestLog = {}
QuestLog.__index = QuestLog

function QuestLog.new(parent, deps)
	local self = setmetatable({}, QuestLog)
	local hud = deps.hud
	local conns = {}
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "QuestLog",
		banner = { text = "QUESTS" },
		free = true, -- one content box: the toolbar, list panel and detail panel are laid out here (the mockup's split is not the Bag's)
	})
	local content = shell.Slots.Content
	local function slotFrame(name: string, par: Instance, z: number)
		return UiKit.make("Frame", { Name = name, BackgroundTransparency = 1, ZIndex = z }, par)
	end
	local toolbarSlot = slotFrame("Toolbar", content, content.ZIndex + 5)
	local listPanel = Chrome.panel(
		content,
		{ Name = "ListPanel", BackgroundColor3 = Kit.PanelFill, Radius = 14, Rim = 3, ZIndex = content.ZIndex + 1 }
	)
	local grid = slotFrame("Grid", content, content.ZIndex + 3)
	local detailPanel = Chrome.panel(
		content,
		{ Name = "Detail", BackgroundColor3 = Kit.DetailFill, Radius = 14, Rim = 3, ZIndex = content.ZIndex + 1 }
	)
	local detailSlot = slotFrame("Slot", detailPanel, content.ZIndex + 3)
	local toolbar = Toolbar.new(toolbarSlot)
	local quests = Quests.new(grid)
	local achievements = Achievements.new(grid)
	local mastery = Mastery.new(grid)
	local detail = Detail.new(detailSlot)
	local soon = Parts.comingSoon(content, content.ZIndex + 8)
	local scaleObj = shell.Scaled:FindFirstChildOfClass("UIScale")
	local claimable = 0 -- unclaimed-but-complete quests in the list; CLAIM ALL shows only when > 0
	local claimAllBtn = Parts.button(content, {
		Name = "ClaimAll",
		Style = "Green",
		Label = "CLAIM ALL",
		TextSize = 20,
		Size = UDim2.fromOffset(CLAIM_ALL_W, CLAIM_ALL_H),
	})
	claimAllBtn.AnchorPoint, claimAllBtn.ZIndex, claimAllBtn.Visible = Vector2.new(0.5, 0.5), content.ZIndex + 6, false
	claimAllBtn.Label.ZIndex = claimAllBtn.ZIndex + 1 -- the label was built under the old ZIndex and would sit behind the art
	claimAllBtn.Selectable = false
	local claimAllHit = UiKit.make("TextButton", { -- the slim pill is the look, this is the touch target
		Name = "Hit",
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = claimAllBtn.ZIndex + 3,
		Selectable = false,
	}, claimAllBtn)

	-- Mockup split (1068 x 507 content): toolbar 52, list panel from y 61, detail panel 302 wide. Achievements draw their cards bare.
	local function layout()
		local W, H = content.Size.X.Offset, content.Size.Y.Offset
		if W <= 0 or H <= 0 then
			return
		end
		Kit.minHit = math.ceil(44 / math.max(0.1, scaleObj and scaleObj.Scale or 1))
		local compact = content:GetAttribute("Compact") == true
		local gap = if compact then 8 else 11
		local detailW = math.clamp(math.floor(W * 0.283), 240, 304)
		local leftW = W - detailW - gap
		local tbH = math.max(52, Kit.minHit + 6)
		local tab = shell:GetTab()
		local bare = tab == 3
		local noBar = tab == 1 -- the Quests tab has no search / filter row: the list starts at the top, level with the detail panel
		local top = if noBar then 4 else tbH + (if compact then 2 else 9)
		local btnH = CLAIM_ALL_H
		local showAll = noBar and claimable > 0
		local footer = if showAll then btnH + 8 else 0 -- CLAIM ALL gets its own strip under the list, clear of the reset timers
		toolbarSlot.Visible = not noBar
		toolbarSlot.Size = UDim2.fromOffset(leftW, tbH)
		listPanel.Visible = not bare
		listPanel.Position = UDim2.fromOffset(0, top)
		listPanel.Size = UDim2.fromOffset(leftW, H - top - 4 - footer)
		grid.Position = UDim2.fromOffset(if bare then 0 else 3, top + (if bare then 0 else 3))
		grid.Size = UDim2.fromOffset(if bare then leftW else leftW - 6, H - top - 4 - footer - (if bare then 0 else 6))
		claimAllBtn.Visible = showAll
		claimAllBtn.Position = UDim2.fromOffset(leftW - 6 - CLAIM_ALL_W / 2, H - 4 - btnH / 2)
		claimAllBtn.Size = UDim2.fromOffset(CLAIM_ALL_W, btnH)
		claimAllHit.Size = UDim2.fromOffset(CLAIM_ALL_W + 8, math.max(btnH, Kit.minHit))
		detailPanel.Position = UDim2.fromOffset(leftW + gap, 4)
		detailPanel.Size = UDim2.fromOffset(detailW, H - 8)
		detailSlot.Size = UDim2.fromOffset(detailW, H - 8)
	end
	table.insert(conns, content:GetPropertyChangedSignal("Size"):Connect(layout))
	table.insert(conns, content:GetAttributeChangedSignal("Compact"):Connect(layout))
	if scaleObj then
		table.insert(conns, scaleObj:GetPropertyChangedSignal("Scale"):Connect(layout))
	end
	layout()

	local rows, selected = {}, nil
	local achItems, achSelected = {}, nil
	local masterySelected = nil
	local query, mode = "", "All"
	local pending = {} -- ids with a ClaimQuest in flight, held until the next Meta after a success
	local timerToken = 0

	local hooks
	local function refreshTimers()
		local meta = NetClient.LastMeta
		local now = workspace:GetServerTimeNow()
		local dailyAt = if meta and type(meta.DailyResetAt) == "number"
			then meta.DailyResetAt
			else (now // DAY + 1) * DAY
		local weeklyAt = meta and meta.WeeklyResetAt
		quests:SetResetText(
			QuestLogic.resetText(dailyAt - now),
			if type(weeklyAt) == "number" then QuestLogic.resetText(weeklyAt - now) else nil
		)
	end

	local function render()
		local meta = NetClient.LastMeta
		local all = QuestLogic.questRows(meta and meta.Quests)
		local open = {}
		for _, row in all do
			if not row.Claimed then -- a claimed quest leaves the list
				table.insert(open, row)
			end
		end
		rows = QuestLogic.filterQuests(open, query, mode)
		claimable = 0
		for _, row in rows do
			if QuestLogic.claimState(row) == "Claim" then
				claimable += 1
			end
		end
		layout() -- the CLAIM ALL strip comes and goes with `claimable`
		quests:SetRows(rows)
		refreshTimers()
		local pick
		for _, row in rows do
			if row.Id == selected then
				pick = row
			end
		end
		if not pick then -- the detail panel starts on the first row shown: the top Story quest
			for _, row in rows do
				if row.Section == "Story" then
					pick = row
					break
				end
			end
		end
		pick = pick or rows[1]
		if pick then
			hooks.OnSelect(pick.Id, pick)
		else
			selected = nil
			quests:SetSelected(nil)
			detail:Show(nil)
		end
	end

	local function renderAch()
		local all = QuestLogic.achievementRows(NetClient.LastCatalog, NetClient.LastMeta)
		achItems = QuestLogic.sortAchievements(QuestLogic.filterByName(all, query), mode)
		achievements:SetItems(achItems)
		local done, total = QuestLogic.achievementCount(all) -- whole list, not the filtered view
		toolbar:SetCount(if total > 0 then done .. " / " .. total else nil)
		local pick
		for _, item in achItems do
			if item.Id == achSelected then
				pick = item
			end
		end
		pick = pick or achItems[1]
		if pick then
			hooks.OnAchSelect(pick.Id, pick)
		else
			achSelected = nil
			achievements:SetSelected(nil)
			detail:Show(nil)
		end
	end

	local function renderMastery()
		local all = QuestLogic.masteryRows(NetClient.LastCatalog, NetClient.LastMeta)
		local list = QuestLogic.sortMastery(QuestLogic.filterByName(all, query), mode)
		mastery:SetRows(list)
		local pick
		for _, row in list do
			if row.Id == masterySelected then
				pick = row
			end
		end
		pick = pick or list[1]
		if pick then
			hooks.OnMasterySelect(pick.Id, pick)
		else
			masterySelected = nil
			mastery:SetSelected(nil)
			detail:Show(nil)
		end
	end

	local function renderTab()
		-- shortcut: Mastery / Achievements are covered by COMING SOON, so they are not built; drop SOON_TABS and call
		-- renderMastery() / renderAch() here again to bring them back.
		if shell:GetTab() == 1 then
			render()
		end
	end

	-- Sends ClaimQuest(id) once (`ok` = the button is live); the busy button shows until the reply, or the next Meta after a success.
	local function claim(id: string?, ok: boolean)
		if not id or not ok or pending[id] then
			return
		end
		pending[id] = true
		renderTab() -- re-show the detail with the busy button
		task.spawn(function()
			local sent = NetClient.Request("ClaimQuest", id) -- rejection toast comes from Lobby; Meta shows the result
			if not sent then
				pending[id] = nil
			end
			if shell:IsOpen() then
				renderTab()
			end
		end)
	end

	-- Sends ClaimQuest for every complete quest in the list, one after another (the server checks each, and the Meta push removes it).
	local claimingAll = false
	local function claimAll()
		if claimingAll then
			return
		end
		claimingAll = true
		local ids = {}
		for _, row in rows do
			if QuestLogic.claimState(row) == "Claim" and not pending[row.Id] then
				table.insert(ids, row.Id)
			end
		end
		task.spawn(function()
			for _, id in ids do
				pending[id] = true
				if not NetClient.Request("ClaimQuest", id) then
					pending[id] = nil
				end
				task.wait(0.15) -- NetClient throttles ClaimQuest to one per 0.1 s; back-to-back calls were dropped
			end
			claimingAll = false
			if shell:IsOpen() then
				renderTab()
			end
		end)
	end

	-- HOOKS ------------------------------------------------------------------------------------------------
	hooks = {
		OnSelect = function(id: string, row) -- default: highlight the row and show it in the detail panel
			selected = id
			quests:SetSelected(id)
			detail:Show(questModel(row, pending[id]))
		end,
		OnAchSelect = function(id: string, item) -- Achievements tab: highlight the cell and show it in the detail panel
			achSelected = id
			achievements:SetSelected(id)
			detail:Show(achModel(item, pending[id]))
		end,
		OnMasterySelect = function(id: string, row) -- Mastery tab: highlight the cell and show it in the detail panel
			masterySelected = id
			mastery:SetSelected(id)
			detail:Show(masteryModel(row, pending))
		end,
		OnSearch = function(q: string)
			query = q
			renderTab()
		end,
		OnOption = function(id: string)
			mode = id
			renderTab()
		end,
	}
	quests:OnSelect(function(id, row)
		hooks.OnSelect(id, row)
	end)
	achievements:OnSelect(function(id, item)
		hooks.OnAchSelect(id, item)
	end)
	mastery:OnSelect(function(id, row)
		hooks.OnMasterySelect(id, row)
	end)
	toolbar:OnSearch(function(q)
		hooks.OnSearch(q)
	end)
	toolbar:OnOption(function(id)
		hooks.OnOption(id)
	end)
	detail:OnAction(function(_, model)
		claim(model.ClaimId, model.Action.Enabled)
	end)
	claimAllHit.Activated:Connect(claimAll)
	achievements:SetEmptyText("No achievements found")
	mastery:SetEmptyText("No dice found")

	local function showTab()
		local tab = shell:GetTab()
		toolbar:SetPlaceholder(PLACEHOLDERS[tab] or "Search...")
		local default = if tab == 3 then "ProgressDesc" elseif tab == 2 then "LevelDesc" else "All"
		query, mode = "", default
		achSelected, masterySelected = nil, nil
		toolbar:SetQuery("")
		toolbar:SetLabel(if tab == 3 then "SORT:" elseif tab == 2 then "Sort:" else "Show:")
		toolbar:SetOptions(if tab == 1 then OPTIONS elseif tab == 3 then ACH_OPTIONS else MASTERY_OPTIONS, default)
		toolbar:SetCount(nil)
		layout() -- the Achievements tab draws no list panel
		if tab == 1 then
			selected = nil
		end
		-- Hide all, feed the new tab its rows while it is still hidden, then show it: one rebuild instead of one per resize.
		quests:SetVisible(false)
		mastery:SetVisible(false)
		achievements:SetVisible(false)
		soon.Visible = SOON_TABS[tab] == true
		if soon.Visible then
			detail:Show(nil)
			return
		end
		renderTab()
		quests:SetVisible(tab == 1)
	end

	shell:SetTabs({
		{ Id = "Quests", Label = "QUESTS" },
		{ Id = "Mastery", Label = "MASTERY" },
		{ Id = "Achievements", Label = "ACHIEVEMENTS" },
	})
	shell:OnTab(showTab)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		timerToken += 1
		selected, achSelected, masterySelected, query, mode = nil, nil, nil, "", "All"
		quests:SetScroll(0)
		achievements:SetScroll(0)
		mastery:SetScroll(0)
		hud:SetBagMode(false)
	end)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)
	table.insert(
		conns,
		shell.Bag:GetAttributeChangedSignal("DebugTab"):Connect(function()
			local n = shell.Bag:GetAttribute("DebugTab")
			if type(n) == "number" then
				shell:SetTab(n)
			end
		end)
	)

	table.insert(
		conns,
		NetClient.Meta:Connect(function()
			table.clear(pending)
			if shell:IsOpen() then
				renderTab()
			end
		end)
	)

	self._shell, self._conns = shell, conns
	self._parts = { toolbar, quests, achievements, mastery, detail }
	self._open = function(tab)
		local idx = tab or 1
		if shell:IsOpen() then
			shell:SetTab(idx)
			return
		end
		shell:Open()
		hud:SetBagMode(true, "Quests")
		timerToken += 1
		local token = timerToken
		task.spawn(function()
			while token == timerToken do
				task.wait(1)
				if token == timerToken and shell:GetTab() == 1 then
					refreshTimers()
				end
			end
		end)
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
		if shell:GetTab() == idx then
			showTab()
		else
			shell:SetTab(idx)
		end
	end
	return self
end

function QuestLog:Open(tab: number?)
	self._open(tab)
end

function QuestLog:Close()
	self._shell:Close()
end

function QuestLog:Toggle()
	if self._shell:IsOpen() then
		self._shell:Close()
	else
		self._open(1)
	end
end

function QuestLog:IsOpen(): boolean
	return self._shell:IsOpen()
end

function QuestLog:SetTab(n: number)
	self._shell:SetTab(n)
end

function QuestLog:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self._shell:IsOpen() then
		self._shell:Close() -- unbinds ButtonB and restores the HUD
	end
	for _, p in self._parts do
		p:Destroy()
	end
	self._shell:Destroy()
end

return QuestLog
