-- Leaderboard menu (the Leaderboard NPC): pays the closed season's Top Waves placement once. Ties share a rank on the server.
-- BoardRewards.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- The client holds no rules: the server (LeaderboardService ClaimBoardRewards) pays from the placement it computed on join
-- (player attributes BoardRankWave / BoardRankWave2, 0 = unplaced). TIERS are display copies of Rules/Leaderboard.Tiers.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Bag = require(script.Parent.Parent.Bag.Parts)
local NetClient = require(script.Parent.Parent.NetClient)
local Shell = require(script.Parent.Parent.Bag.Shell)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ACTION = "BoardRewardsClose"
local W, H = 700, 520
local TIERS = {
	{ "TOP 1", "20,000 gems, 30,000 gold, 100 crystals, 3 Legendary tablets" },
	{ "TOP 2", "15,000 gems, 22,000 gold, 50 crystals, 2 Legendary tablets" },
	{ "TOP 3", "10,000 gems, 15,000 gold, 25 crystals, 1 Legendary tablet" },
	{ "TOP 4-10", "5,000 gems, 8,000 gold, 10 crystals, 3 Epic tablets" },
	{ "TOP 11-50", "2,500 gems, 4,000 gold, 5 crystals, 1 Epic tablet" },
	{ "TOP 51-100", "1,000 gems, 1,500 gold, 3 crystals, 2 Rare tablets" },
}
local BOARDS = { { "BoardRankWave", "Dice Kingdom" }, { "BoardRankWave2", "Frost Peaks" } }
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
	Bag.text(root, {
		Name = "Heading",
		Text = "LAST SEASON'S REWARDS",
		TextSize = 34,
		TextColor3 = Color3.fromRGB(255, 214, 80),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 4),
		Size = UDim2.fromOffset(CW - 20, 44),
		ZIndex = 24,
	}, 4)
	for i, tier in TIERS do
		local y = 56 + (i - 1) * 40
		Bag.text(root, {
			Text = tier[1],
			TextSize = 20,
			TextColor3 = Color3.fromRGB(255, 232, 140),
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(16, y),
			Size = UDim2.fromOffset(120, 34),
			ZIndex = 24,
		}, 2)
		Bag.text(root, {
			Text = tier[2],
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(140, y),
			Size = UDim2.fromOffset(CW - 156, 34),
			ZIndex = 24,
		}, 2)
	end
	Bag.text(root, {
		Text = "Players on the same wave share a rank.",
		TextSize = 16,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 298),
		Size = UDim2.fromOffset(CW - 40, 22),
		ZIndex = 24,
	}, 1)
	local mine = Bag.text(root, {
		Name = "Mine",
		Text = "",
		TextSize = 22,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 326),
		Size = UDim2.fromOffset(CW - 40, 28),
		ZIndex = 24,
	}, 2)
	local status = Bag.text(root, {
		Name = "Status",
		Text = "",
		TextSize = 20,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 356),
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
	button.Position = UDim2.fromOffset(CW / 2, 384)
	button.ZIndex = 24

	local player = Players.LocalPlayer
	local waiting = false
	local function claimed(): boolean
		local meta = NetClient.LastMeta
		return meta ~= nil and meta.BoardClaimed == true
	end
	local function refresh()
		local parts = {}
		for _, board in BOARDS do
			local rank = player:GetAttribute(board[1])
			table.insert(
				parts,
				board[2] .. ": " .. if rank == nil then "..." elseif rank == 0 then "unplaced" else "#" .. rank
			)
		end
		mine.Text = table.concat(parts, "     ")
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
	table.insert(
		conns,
		NetClient.State:Connect(function(snap)
			if shell:IsOpen() and snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
				shell:Close() -- a match started
			end
		end)
	)
	table.insert(
		conns,
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end)
	)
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
