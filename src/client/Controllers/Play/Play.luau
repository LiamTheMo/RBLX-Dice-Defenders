-- Play menu controller: one Shell (title, close X) hosting the Play View. Opening lands on the game-mode select page; a card opens
-- that mode's page (STORY, 1v1, CHALLENGES, RAIDS, RANGER, ODYSSEY) and its BACK button returns; the X closes the whole menu.
-- Play.new(parent, { hud = LobbyHud, toast = (string) -> (), openCoop = () -> () }) -> :Open(mode?) :OpenCoop() :Close() :Toggle(mode?) :IsOpen() :Destroy()
-- mode = a PlayLogic.MODES id ("Story" | "Duel" | "Challenges" | "Raids" | "Ranger" | "Odyssey"), "Coop" (Toggle only) or its page number; nil = the select page.
-- CO-OP opens CoopPopup (the party, matchmaking, invites and ready-up live there).
-- Renders from PlayLogic with NetClient.Last, LastCatalog and LastMeta on open, whenever the phase, best wave or clear state
-- changes and on every Catalog / Meta push; START sends the guarded Start request, one at a time. CLAIM sends ClaimQuest for
-- that milestone, once per id until the next Meta (the server re-checks it and re-pushes Meta).

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UnlockDefs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UnlockDefs"))
local NetClient = require(script.Parent.Parent.NetClient)
local CoopLogic = require(script.Parent.CoopLogic)
local CoopPopup = require(script.Parent.CoopPopup)
local PlayLogic = require(script.Parent.PlayLogic)
local RatingLogic = require(script.Parent.Parent.RatingLogic)
local Shell = require(script.Parent.Parent.Bag.Shell)
local View = require(script.Parent.View)

local ACTION = "PlayClose"

local Play = {}
Play.__index = Play

function Play.new(parent, deps)
	local self = setmetatable({}, Play)
	local hud = deps.hud
	local conns = {}
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Play",
		free = true,
		banner = { text = "PLAY" },
		window = { W = 1200 }, -- five columns of modes
	})
	local view = View.new(shell.Slots.Content)
	local selectedWorldOf = function(): number
		return 1
	end -- set to the world card's reader below
	local coopWorld: number? = nil -- the challenge's map while the pair plays one (nil = the Story pick)
	local coop = CoopPopup.new(shell, {
		toast = deps.toast,
		world = function()
			return coopWorld or selectedWorldOf()
		end,
	})
	local settling = 0
	local function settleRoad() -- the window scales and lays out while it opens or changes page: keep centring until it settles
		settling += 1
		local mine = settling
		local touched = false -- the player took over: stop fighting their scroll
		local conn = UserInputService.InputChanged:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseWheel
				or input.UserInputType == Enum.UserInputType.Touch
			then
				touched = true
			end
		end)
		task.spawn(function()
			for _ = 1, 45 do
				if mine ~= settling or touched then
					break
				end
				view:CenterRoad()
				task.wait()
			end
			conn:Disconnect()
		end)
	end
	view:OnMode(function(page) -- a mode card
		view:SetPage(page)
		settleRoad()
	end)
	view:OnBack(function()
		view:SetPage(0)
	end)

	local busy = false
	local alive = true
	local LocalPlayer = game:GetService("Players").LocalPlayer
	local function stageKey(snap): string -- re-render when a stage is cleared or gets a star
		local marks = {}
		for w = 1, 1 + #PlayLogic.LOCKED_WORLDS do
			for s = 1, PlayLogic.STAGE_COUNT do
				local id = `W{w}S{s}`
				local stars = snap.StageStars and snap.StageStars[id]
				table.insert(marks, stars or (if snap.StagesCleared and snap.StagesCleared[id] then "c" else "-"))
			end
		end
		return table.concat(marks)
	end
	local function viewKey(snap)
		return snap
			and `{snap.Phase}|{stageKey(snap)}|{snap.BestWave}|{snap.BestWave2}|{snap.TrialCleared}|{snap.CanSolo}|{CoopLogic.key(
				snap
			)}|{snap.CanQueue}|{snap.QueueState}|{snap.QueueSince}|{RatingLogic.progress(snap.Rating).Text}|{snap.Rating and snap.Rating.Streak}|{snap.Rating and snap.Rating.Rank}`
	end
	local pending = {} -- milestone ids with a ClaimQuest in flight, held until the next Meta after a success

	local stageSel: { [number]: number? } = {} -- world -> the stage picked (nil = Infinite mode)
	local selected = PlayLogic.WORLD.Id -- a locked world can be selected to preview its rewards; it cannot be started
	local function selectedWorld(): number -- 2 = Frost Peaks; every other card shows Dice Kingdom's rules
		for _, w in PlayLogic.LOCKED_WORLDS do
			if w.Id == selected and w.World then
				return w.World
			end
		end
		return 1
	end
	selectedWorldOf = selectedWorld
	local function previewOnly(): boolean -- a locked world or a locked stage: its rewards can be read, nothing can be started
		for _, w in PlayLogic.worlds(NetClient.Last) do
			if w.Id == selected and w.Locked then
				return true
			end
		end
		local world = selectedWorld()
		local want = stageSel[world] or PlayLogic.defaultStage(NetClient.Last, world)
		for _, row in PlayLogic.stageRows(NetClient.LastCatalog, NetClient.Last, world, want) do
			if (row.Stage or 0) == want then
				return row.Open == false
			end
		end
		return false
	end
	local function chooseWorld() -- tells the server which world the next Solo / Co-op run uses (it checks the unlock)
		return NetClient.Request(
			"SetWorld",
			selectedWorld(),
			stageSel[selectedWorld()] or PlayLogic.defaultStage(NetClient.Last, selectedWorld())
		)
	end
	local raidIndex: { [number]: number } = {} -- [page 4 or 6] = its picked raid stage (nil = the first)
	local rangerWorld: number? = nil -- the Ranger page's map (nil = the first open one)
	local shown -- the State fields the last render drew
	local function render()
		local snap = NetClient.Last
		shown = viewKey(snap)
		local catalog = NetClient.LastCatalog
		view:SetWorlds(PlayLogic.worlds(snap))
		view:SetSelected(selected)
		local world = selectedWorld()
		local list = PlayLogic.stageRows(catalog, snap, world, stageSel[world])
		view:SetMilestones(list)
		view:SetRepeat(PlayLogic.repeatTiles(catalog, selectedWorld()))
		view:SetStartState(
			if previewOnly() or (snap and snap.CanSolo == false) then "Disabled" else PlayLogic.startState(snap, busy)
		)
		local need = UnlockDefs.Need(NetClient.LastMeta, "UCoop")
		view:SetCoopState(
			if need == nil and not previewOnly() and CoopLogic.canOpen(snap) then "Ready" else "Disabled",
			need
		)
		local rating = (snap and snap.Rating) or (NetClient.LastMeta and NetClient.LastMeta.Rating)
		view:SetDuel(RatingLogic.queueButton(snap, busy, workspace:GetServerTimeNow()), rating)
		local dr = rating and tonumber(rating.DR) or 0
		view:SetRoad(PlayLogic.rankRoad(catalog, NetClient.LastMeta, dr, pending))
		view:SetChallenges(PlayLogic.challenges(NetClient.LastMeta, os.time(), snap))
		view:SetRanger(PlayLogic.ranger(NetClient.LastMeta, snap, rangerWorld))
		view:SetRaid(PlayLogic.raid(NetClient.LastMeta, snap, raidIndex[4]), 4)
		view:SetRaid(PlayLogic.raid(NetClient.LastMeta, snap, raidIndex[6], "Odyssey"), 6)
		view:SetModes(
			PlayLogic.modes(snap, NetClient.LastMeta, os.time(), LocalPlayer.UserId, RatingLogic.rating(rating))
		)
	end

	view:OnSelect(function(id)
		selected = id
		render()
	end)
	view:OnLocked(function(id) -- no popup: the card just opens its reward preview, and the gate is told above SOLO
		selected = id -- the card still opens its reward preview (SOLO and CO-OP stay off)
		render()
	end)
	view:OnDuelBlocked(function(note)
		deps.toast(note)
	end)
	local function claim(row)
		if row.Id == "INFINITE" or row.Stage then -- a stage row picks the run: no claim to send
			stageSel[selectedWorld()] = row.Stage or 0
			render()
			return
		end
		local id = PlayLogic.claimTarget(row, pending)
		if not id then
			return
		end
		pending[id] = true -- set before the yield: a double tap sends once
		render()
		task.spawn(function()
			local ok = NetClient.Request("ClaimQuest", id) -- a rejection toast comes from Lobby; the Meta push shows the claim
			if not ok then
				pending[id] = nil
			end
			if shell:IsOpen() then
				render()
			end
		end)
	end
	-- The DR leaderboard: the server publishes the top 100 as JSON and sets this player's own DRRank attribute.
	local function pushBoard(value: StringValue)
		local ok, rows = pcall(HttpService.JSONDecode, HttpService, value.Value)
		view:SetBoard(if ok and type(rows) == "table" then rows else {}, LocalPlayer:GetAttribute("DRRank"))
	end
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("Leaderboards", 30)
		local value = folder and folder:WaitForChild("DR", 30)
		if not value or not alive then
			return
		end
		pushBoard(value)
		table.insert(
			conns,
			value.Changed:Connect(function()
				pushBoard(value)
			end)
		)
		table.insert(
			conns,
			LocalPlayer:GetAttributeChangedSignal("DRRank"):Connect(function()
				pushBoard(value)
			end)
		)
	end)
	view:OnClaim(claim)
	view:OnChallenge(function(kind, index) -- the server picks the modifier and checks everything
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = NetClient.Request("StartChallenge", kind, index) -- a rejection toast comes from Lobby
			busy = false
			if ok then
				shell:Close() -- the match is starting
			end
		end)
	end)
	view:OnRanger(function(world, level) -- the server checks the unlock, the feature and the run
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = NetClient.Request("StartRanger", world, level) -- a rejection toast comes from Lobby
			busy = false
			if ok then
				shell:Close() -- the match is starting
			end
		end)
	end)
	view:OnRangerWorld(function(world)
		rangerWorld = world
		render()
	end)
	view:OnRaidPick(function(index)
		raidIndex[view:GetPage()] = index
		render()
	end)
	view:OnRaid(function(index) -- the server checks the stage
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = NetClient.Request("StartRaid", index) -- a rejection toast comes from Lobby
			busy = false
			if ok then
				shell:Close() -- the match is starting
			end
		end)
	end)
	view:OnRankClaim(claim) -- the trophy road claims through the same router
	view:OnStart(function()
		if busy or previewOnly() then
			return
		end
		busy = true
		render()
		task.spawn(function()
			local picked = chooseWorld()
			local ok = picked and NetClient.Request("Start") -- a rejection toast comes from Lobby
			busy = false
			if ok then
				shell:Close() -- the match is starting
			elseif shell:IsOpen() then
				render()
			end
		end)
	end)
	view:OnCoop(function()
		if previewOnly() then
			return
		end
		coopWorld = nil
		task.spawn(chooseWorld) -- the pair's run uses this pick
		coop:Open()
	end)
	view:OnChallengeCoop(function(kind, index, world) -- also a raid (kind "Raid")
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = NetClient.Request("SetChallenge", kind, index) -- the pair's run uses this pick; a rejection toast comes from Lobby
			busy = false
			if ok and shell:IsOpen() then
				coopWorld = world
				coop:Open()
			end
		end)
	end)
	view:OnDuel(function(on)
		if busy then
			return
		end
		busy = true
		render()
		task.spawn(function()
			NetClient.Request("QueueDuel", on) -- a rejection toast comes from Lobby
			busy = false
			if shell:IsOpen() then
				render()
			end
		end)
	end)
	-- Live search timer: 1 Hz, rewrites the button text only (the view is not rebuilt).
	task.spawn(function()
		while alive do
			task.wait(1)
			local snap = NetClient.Last
			if alive and shell:IsOpen() and snap and snap.QueueState == "Searching" then
				view:SetDuelLabel(RatingLogic.queueButton(snap, false, workspace:GetServerTimeNow()).Label)
			end
			if alive and shell:IsOpen() and view:GetPage() == 3 then
				local data = PlayLogic.challenges(NetClient.LastMeta, os.time(), snap)
				if data then
					view:SetChallengeClock(data.Clocks)
				end
			end
		end
	end)
	local teamSize = #CoopLogic.members(NetClient.Last)
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			local rows = CoopLogic.members(snap)
			if CoopLogic.formed(teamSize, snap) and rows[1].UserId == LocalPlayer.UserId and not coop:IsOpen() then
				deps.openCoop() -- your invite from the player list was accepted
			end
			teamSize = #rows
			if not shell:IsOpen() then
				return
			end
			if snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close()
			else
				local key = viewKey(snap)
				if key ~= shown then
					render()
				end
			end
		end)
	)

	table.insert(
		conns,
		NetClient.Meta:Connect(function()
			table.clear(pending)
			if shell:IsOpen() then
				render()
			end
		end)
	)
	table.insert(
		conns,
		NetClient.Catalog:Connect(function()
			if shell:IsOpen() then
				render()
			end
		end)
	)

	shell:OnClose(function()
		coop:Hide()
		ContextActionService:UnbindAction(ACTION)
		view:SetScroll(0)
		hud:SetBagMode(false)
	end)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)

	self.Shell, self.View, self._conns, self._coop = shell, view, conns, coop
	self._kill = function()
		alive = false
	end
	self._open = function(page: number?)
		if shell:IsOpen() then
			return
		end
		coopWorld = nil
		view:SetPage(page or 0)
		render()
		shell:Open()
		settleRoad()
		hud:SetBagMode(true, "Play")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				if coop:IsOpen() then
					coop:Hide()
				elseif view:GetPage() ~= 0 then
					view:SetPage(0) -- B steps back to the mode select first
				else
					shell:Close()
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Play:Open(mode: (string | number)?)
	self._open(PlayLogic.modePage(mode))
end

-- Opens the Play window with the Co-op popup on top (an accepted invite).
function Play:OpenCoop()
	self._open(1) -- co-op starts from the STORY page
	self._coop:Open()
end

function Play:Close()
	self.Shell:Close()
end

function Play:Toggle(mode: (string | number)?)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	elseif mode == "Coop" then
		self:OpenCoop()
	else
		self._open(PlayLogic.modePage(mode))
	end
end

function Play:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Play:Destroy()
	self._kill()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close() -- unbinds ButtonB and restores the HUD
	end
	self._coop:Destroy()
	self.View:Destroy()
	self.Shell:Destroy()
end

return Play
