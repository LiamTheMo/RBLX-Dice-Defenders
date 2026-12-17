-- Quest Log controller: one Shell (title, close; Mastery / Achievements are COMING SOON), the shared Toolbar and Detail, and the Quests page: category tabs
-- (All / Daily / Weekly / Dice / Event) over a search field + quest card list (left, ~40%) and the detail panel (right, ~58%).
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
local GAP_PCT = 0.02 -- list 40% | gap 2% | detail 58% of the content width

local PLACEHOLDERS = { "Search", "Search", "Search" } -- tab order: QUESTS, MASTERY, ACHIEVEMENTS
local OPTIONS = {
	{ Id = "All", Label = "All Quests" },
	{ Id = "Daily", Label = "Daily" },
	{ Id = "Weekly", Label = "Weekly" },
	{ Id = "Dice", Label = "Dice" },
	{ Id = "Event", Label = "Event" },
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
local ACTION_LABEL = { Claim = "Claim", Claimed = "Claimed", Progress = "Incomplete" } -- Progress: a disabled CLAIM

-- Detail models carry ClaimId, the ClaimQuest id their button sends (nil: nothing to claim).
local function questModel(row, busy, claimAll)
	local state = QuestLogic.claimState(row)
	return {
		Kind = "Quest",
		Title = "QUEST DETAILS",
		Name = row.Name,
		Icon = row.Icon,
		ClaimId = row.Id, -- a Dice row's id maps to its ClaimIds in claim()
		Body = { Desc = row.Desc, Progress = row.Progress, Goal = row.Goal, Gold = row.Gold, Gems = row.Gems },
		Action = { Label = ACTION_LABEL[state], State = state, Enabled = state == "Claim" and not busy },
		Section = row.Section,
		ClaimAllCount = claimAll,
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
		free = true, -- one content box: the tabs, search, list panel and detail panel are laid out here
	})
	local content = shell.Slots.Content
	local function slotFrame(name: string, par: Instance, z: number)
		return UiKit.make("Frame", { Name = name, BackgroundTransparency = 1, ZIndex = z }, par)
	end
	local body = slotFrame("Body", content, content.ZIndex)
	body.Size = UDim2.fromScale(1, 1)
	local toolbarSlot = slotFrame("Toolbar", body, content.ZIndex + 5)
	local listPanel = Chrome.panel(
		body,
		{ Name = "ListPanel", BackgroundColor3 = Kit.PanelFill, Radius = 14, Rim = 3, ZIndex = content.ZIndex + 1 }
	)
	local grid = slotFrame("Grid", body, content.ZIndex + 3)
	local detailPanel = Chrome.panel(
		body,
		{ Name = "Detail", BackgroundColor3 = Kit.DetailFill, Radius = 14, Rim = 3, ZIndex = content.ZIndex + 1 }
	)
	local detailSlot = slotFrame("Slot", detailPanel, content.ZIndex + 3)
	local toolbar = Toolbar.new(toolbarSlot)
	local tabHost = slotFrame("Tabs", body, content.ZIndex + 5)
	local quests = Quests.new(grid, tabHost)
	local achievements = Achievements.new(grid)
	local mastery = Mastery.new(grid)
	local detail = Detail.new(detailSlot, detailPanel)
	local soon = Parts.comingSoon(content, content.ZIndex + 8)
	local scaleObj = shell.Scaled:FindFirstChildOfClass("UIScale")
	local claimable = 0 -- unclaimed-but-complete quests in the list; Claim All (n) sends them all

	-- Rounded search field above the card list.
	local searchField = Chrome.field(body, { Name = "Search", Radius = 14, ZIndex = content.ZIndex + 6 })
	local magnifier = Kit.magnifier(
		searchField,
		{ Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(14, 20), ZIndex = searchField.ZIndex + 1 }
	)
	local searchInput = UiKit.make("TextBox", {
		Name = "Input",
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		Font = Enum.Font.FredokaOne,
		TextSize = 22,
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(160, 160, 168),
		PlaceholderText = "Search quests...",
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(48, 0),
		Size = UDim2.new(1, -58, 1, 0),
		ZIndex = searchField.ZIndex + 2,
	}, searchField)

	local LIFT = 14 -- the body starts this far above the content slot: the window's top padding was empty space
	body.Position, body.Size = UDim2.fromOffset(0, -LIFT), UDim2.new(1, 0, 1, LIFT)
	-- Content 836 x 676: tab row on top (full width), then search + list on the left, the detail panel on the right.
	local function layout()
		local W, H = content.Size.X.Offset, content.Size.Y.Offset + LIFT
		if W <= 0 or H <= 0 then
			return
		end
		Kit.minHit = if shell.Shrunk then 44 else math.ceil(44 / math.max(0.1, scaleObj and scaleObj.Scale or 1))
		local tabH, tabY = math.max(46, Kit.minHit), 4
		tabHost.Position, tabHost.Size = UDim2.fromOffset(0, tabY), UDim2.fromOffset(W, tabH)
		local top = tabY + tabH + 10
		local leftW = math.floor(W * 0.4)
		local gap = math.floor(W * GAP_PCT)
		local detailW = W - leftW - gap
		local fieldH = math.max(42, Kit.minHit)
		searchField.Position, searchField.Size = UDim2.fromOffset(0, top), UDim2.fromOffset(leftW, fieldH)
		magnifier.Position = UDim2.fromOffset(14, fieldH / 2)
		toolbarSlot.Visible = false
		local listTop = top + fieldH + 8
		listPanel.Position = UDim2.fromOffset(0, listTop)
		listPanel.Size = UDim2.fromOffset(leftW, H - listTop - 4)
		grid.Position = UDim2.fromOffset(3, listTop + 3)
		grid.Size = UDim2.fromOffset(leftW - 6, H - listTop - 4 - 6)
		detailPanel.Position = UDim2.fromOffset(leftW + gap, top)
		detailPanel.Size = UDim2.fromOffset(detailW, H - top - 4)
		detailSlot.Size = UDim2.fromOffset(detailW, H - top - 4)
	end
	table.insert(conns, content:GetPropertyChangedSignal("Size"):Connect(layout))
	if scaleObj then
		table.insert(conns, scaleObj:GetPropertyChangedSignal("Scale"):Connect(layout))
	end
	layout()

	local rows, selected = {}, nil
	local achItems, achSelected = {}, nil
	local masterySelected = nil
	local query, mode = "", "All"
	local pending = {} -- ids with a ClaimQuest in flight, held until the next Meta after a success
	local claimIds = {} -- Dice row id -> the ClaimQuest ids of its finished quests
	local timerToken = 0

	local hooks
	local function refreshTimers()
		local meta = NetClient.LastMeta
		local now = workspace:GetServerTimeNow()
		local dailyAt = if meta and type(meta.DailyResetAt) == "number"
			then meta.DailyResetAt
			else (now // DAY + 1) * DAY
		local weeklyAt = meta and meta.WeeklyResetAt
		local d = QuestLogic.resetText(dailyAt - now)
		local w = if type(weeklyAt) == "number" then QuestLogic.resetText(weeklyAt - now) else nil
		quests:SetResetText(d, w)
		detail:SetResetText(d, w)
	end

	local function render()
		local meta = NetClient.LastMeta
		local all = QuestLogic.questRows(meta and meta.Quests)
		for _, row in QuestLogic.diceRows(meta and meta.DiceQuests) do
			table.insert(all, row)
		end
		claimIds = {}
		local open = {}
		for _, row in all do
			claimIds[row.Id] = row.ClaimIds
			if not row.Claimed or row.Section == "Dice" then -- a claimed quest leaves the list; a die keeps its card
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
		layout()
		quests:SetRows(rows, open)
		refreshTimers()
		local pick
		for _, row in rows do
			if row.Id == selected then
				pick = row
			end
		end
		if not pick then -- the detail panel starts on the first row of the shown tab
			for _, row in rows do
				if quests:ShowsRow(row) then
					pick = row
					break
				end
			end
		end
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
		render()
	end

	-- One ClaimQuest per finished quest of the row (a quest row is its own id; a Dice row sends each finished quest, throttled).
	local function sendClaims(id: string): boolean
		for k, qid in claimIds[id] or { id } do
			if k > 1 then
				task.wait(0.15)
			end
			if not NetClient.Request("ClaimQuest", qid) then
				return false
			end
		end
		return true
	end

	-- Sends ClaimQuest(id) once (`ok` = the button is live); the busy button shows until the reply, or the next Meta after a success.
	local function claim(id: string?, ok: boolean)
		if not id or not ok or pending[id] then
			return
		end
		pending[id] = true
		renderTab() -- re-show the detail with the busy button
		task.spawn(function()
			local sent = sendClaims(id) -- rejection toast comes from Lobby; Meta shows the result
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
				if not sendClaims(id) then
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
			detail:Show(questModel(row, pending[id], claimable))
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
	quests:OnSection(function()
		selected = nil
		quests:SetScroll(0)
		render()
	end)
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
	table.insert(
		conns,
		searchInput:GetPropertyChangedSignal("Text"):Connect(function()
			hooks.OnSearch(searchInput.Text)
		end)
	)
	detail:OnClaimAll(claimAll)
	quests:OnClaim(function(id)
		claim(id, true)
	end)
	achievements:SetEmptyText("No achievements found")
	mastery:SetEmptyText("No dice found")

	local function showTab()
		local tab = 1
		toolbar:SetPlaceholder(PLACEHOLDERS[tab] or "Search...")
		local default = if tab == 3 then "ProgressDesc" elseif tab == 2 then "LevelDesc" else "All"
		query, mode = "", default
		achSelected, masterySelected = nil, nil
		toolbar:SetQuery("")
		searchInput.Text = ""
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
				if token == timerToken then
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
		showTab()
		task.defer(function() -- the window's size lands a frame after Open: build again once it is known
			if shell:IsOpen() then
				layout()
				renderTab()
			end
		end)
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
