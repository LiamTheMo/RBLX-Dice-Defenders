-- Leaderboard menu (the Leaderboard NPC): pays the closed season's Top Waves placement once. Ties share a rank on the server.
-- BoardRewards.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- The client holds no rules: the server (LeaderboardService ClaimBoardRewards) pays from the placement it computed on join
-- (player attributes BoardRankWave / 2 / 3 / 4, 0 = unplaced). TIERS are display copies of Rules/Leaderboard.Tiers.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NumberFormat = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NumberFormat"))
local Bag = require(script.Parent.Parent.Bag.Parts)
local NetClient = require(script.Parent.Parent.NetClient)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Shell = require(script.Parent.Parent.Bag.Shell)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ACTION = "BoardRewardsClose"
local W, H = 700, 520
local TIERS =
	{ -- { pill label, Last rank, gems, gold, crystals, shard id, shards }: display copies of Rules/Leaderboard.Tiers
		{ "TOP 1", 1, 100000, 150000, 250, "TabletMythic", 3 },
		{ "TOP 2", 2, 50000, 75000, 100, "TabletMythic", 2 },
		{ "TOP 3", 3, 25000, 50000, 50, "TabletMythic", 1 },
		{ "4-10", 10, 12500, 25000, 25, "TabletLegendary", 3 },
		{ "11-50", 50, 6000, 12000, 12, "TabletLegendary", 1 },
		{ "51-100", 100, 2500, 5000, 6, "TabletEpic", 2 },
	}
local PILL_W, PILL_GAP, CELL, CELL_GAP = 100, 10, 118, 26
-- { player attribute, name, the first season that board ran in }: the last two have nothing to pay until season 2 has ended
local BOARDS = {
	{ "BoardRankWave", "Rift Dungeon", 1 },
	{ "BoardRankWave2", "Infinite Rooms", 1 },
	{ "BoardRankWave3", "Spiral Town", 2 },
	{ "BoardRankWave4", "Cursed School", 2 },
}
local REPLY = {
	NoPlacement = "You did not place in the top 100 last season.",
	NotReady = "Still checking the boards, try again in a moment.",
	AlreadyClaimed = "You already claimed these rewards!",
	NotLoaded = "Still loading, try again in a moment.",
}

local BoardRewards = {}
BoardRewards.__index = BoardRewards

function BoardRewards.new(parent, deps)
	local self = setmetatable({}, BoardRewards)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "BoardRewards",
		free = true,
		window = { W = W, H = H },
		banner = { text = "TOP WAVES" },
	})
	local slot = shell.Slots.Content
	local conns = {}
	local CW = W - 44
	local root = make("Frame", {
		Name = "BoardRewards",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CW, H - 84),
		ZIndex = 22,
	}, slot)
	make("UIScale", {}, root)
	local pills = {}
	for i, tier in TIERS do
		local pill = Bag.button(root, {
			Name = "Tier" .. i,
			Style = "TabOff",
			Label = tier[1],
			TextSize = 20,
			Size = UDim2.fromOffset(PILL_W, 40),
		})
		pill.Position =
			UDim2.fromOffset((CW - (#TIERS * PILL_W + (#TIERS - 1) * PILL_GAP)) / 2 + (i - 1) * (PILL_W + PILL_GAP), 0)
		pill.ZIndex = 24
		pills[i] = pill
	end
	local heading = Bag.text(root, {
		Name = "Heading",
		Text = "",
		TextSize = 30,
		TextColor3 = Color3.fromRGB(255, 214, 80),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 54),
		Size = UDim2.fromOffset(CW - 20, 40),
		ZIndex = 24,
	}, 3)
	local cells = make("Frame", {
		Name = "Cells",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(CW, 160),
		Position = UDim2.fromOffset(0, 108),
		ZIndex = 23,
	}, root)
	local function pick(i: number)
		local tier = TIERS[i]
		heading.Text = tier[1] .. " REWARDS"
		for k, pill in pills do
			Bag.setButton(pill, { Style = if k == i then "TabOn" else "TabOff" })
		end
		cells:ClearAllChildren()
		local chips = {
			{ Kind = "Gem", Text = NumberFormat.Commas(tier[3]) },
			{ Kind = "Coin", Text = NumberFormat.Commas(tier[4]) },
			{ Kind = "TraitCrystal", Text = tostring(tier[5]) },
			{ Kind = "Item", Id = tier[6], Text = tostring(tier[7]) },
		}
		local x0 = (CW - (#chips * CELL + (#chips - 1) * CELL_GAP)) / 2
		for k, chip in chips do
			RewardCell.Build(cells, chip, x0 + (k - 1) * (CELL + CELL_GAP), 16, CELL, 23, k, true)
		end
	end
	for i, pill in pills do
		table.insert(
			conns,
			pill.Activated:Connect(function()
				pick(i)
			end)
		)
	end
	Bag.text(root, {
		Text = "Players on the same wave share a rank.",
		TextSize = 16,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 262),
		Size = UDim2.fromOffset(CW - 40, 22),
		ZIndex = 24,
	}, 1)
	local mine = Bag.text(root, {
		Name = "Mine",
		Text = "",
		TextSize = 18, -- two maps on each line
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 288),
		Size = UDim2.fromOffset(CW - 40, 48),
		ZIndex = 24,
	}, 2)
	local status = Bag.text(root, {
		Name = "Status",
		Text = "",
		TextSize = 20,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 338),
		Size = UDim2.fromOffset(CW - 40, 26),
		ZIndex = 24,
	}, 2)
	local button = Bag.button(root, {
		Name = "Claim",
		Style = "Green",
		Label = "CLAIM",
		TextSize = 34,
		Size = UDim2.fromOffset(260, 56),
	})
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.fromOffset(CW / 2, 370)
	button.ZIndex = 24

	local player = Players.LocalPlayer
	local waiting = false
	local function claimed(): boolean
		local meta = NetClient.LastMeta
		return meta ~= nil and meta.BoardClaimed == true
	end
	local function refresh()
		local parts = {}
		local folder = ReplicatedStorage:FindFirstChild("Leaderboards")
		local closed = (folder and folder:GetAttribute("Season") or 2) - 1 -- the season being paid
		for _, board in BOARDS do
			if closed < board[3] then
				continue
			end
			local rank = player:GetAttribute(board[1])
			table.insert(
				parts,
				board[2] .. ": " .. if rank == nil then "..." elseif rank == 0 then "unplaced" else "#" .. rank
			)
		end
		local lines = {}
		for i = 1, #parts, 2 do
			table.insert(lines, table.concat(parts, "     ", i, math.min(i + 1, #parts)))
		end
		mine.Text = table.concat(lines, "\n")
		local done = claimed()
		Bag.setButton(button, {
			Style = if done then "Grey" else "Green",
			Label = if done then "CLAIMED" else "CLAIM",
			Enabled = not done and not waiting,
		})
	end
	table.insert(
		conns,
		button.Activated:Connect(function()
			if waiting or claimed() then
				return
			end
			waiting = true
			refresh()
			task.spawn(function()
				local ok, code = NetClient.Request("ClaimBoardRewards")
				waiting = false
				if ok then
					status.Text = ""
					toast("Rewards claimed!")
				elseif code ~= "Throttled" then
					status.Text = REPLY[code] or "Something went wrong, try again."
				end
				refresh()
			end)
		end)
	)
	for _, board in BOARDS do
		table.insert(conns, player:GetAttributeChangedSignal(board[1]):Connect(refresh))
	end
	table.insert(conns, NetClient.Meta:Connect(refresh))
	shell:AutoClose(conns)
	shell:OnClose(function()
		ContextActionService:UnbindAction(ACTION)
		hud:SetBagMode(false)
	end)
	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		status.Text = ""
		refresh()
		local best = math.huge -- start on the tier the player placed in
		for _, board in BOARDS do
			local rank = player:GetAttribute(board[1])
			if rank and rank >= 1 then
				best = math.min(best, rank)
			end
		end
		pick(1)
		for k, tier in TIERS do
			if best <= tier[2] then
				pick(k)
				break
			end
		end
		shell:Open()
		hud:SetBagMode(true, "BoardRewards")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function BoardRewards:Open()
	self._open()
end

function BoardRewards:Close()
	self.Shell:Close()
end

function BoardRewards:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function BoardRewards:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function BoardRewards:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	end
end

return BoardRewards
