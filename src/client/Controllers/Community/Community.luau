-- Community menu (the Rewards NPC): a one-time Gold, Gems and Trait Crystal gift for joining the group and liking the game.
-- Community.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- The client holds no rules: the server (RedeemService ClaimCommunity) checks the group and pays once; the amounts shown
-- here are display copies of Config/Codes "community", like the Guidebook's reward chips. Roblox has no "liked" check, so
-- the like is on the honour system.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local Bag = require(script.Parent.Parent.Bag.Parts)
local NetClient = require(script.Parent.Parent.NetClient)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Shell = require(script.Parent.Parent.Bag.Shell)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ACTION = "CommunityClose"
local W, H = 700, 520 -- the window; the content slot is the window minus the 44 / 84 px frame
local CHIPS = { -- display copies of the server's reward
	{ Kind = "Gem", Text = "1000", Label = "Gems" },
	{ Kind = "Coin", Text = "1500", Label = "Gold" },
	{ Kind = "TraitCrystal", Text = "10", Label = "Trait Crystals" },
}
local REPLY = {
	NotInGroup = "Join the group first, then press CLAIM!",
	AlreadyRedeemed = "You already claimed these rewards!",
	NotLoaded = "Still loading, try again in a moment.",
}

local Community = {}
Community.__index = Community

function Community.new(parent, deps)
	local self = setmetatable({}, Community)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Community",
		free = true,
		window = { W = W, H = H },
		banner = { text = "REWARDS" },
	})
	local slot = shell.Slots.Content
	local conns = {}
	local root = make("Frame", {
		Name = "Community",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W - 44, H - 84),
		ZIndex = 22,
	}, slot)
	make("UIScale", {}, root)
	local CW = W - 44
	Bag.text(root, {
		Name = "Heading",
		Text = "Like the game & Join the group for",
		TextSize = 30,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 8),
		Size = UDim2.fromOffset(CW - 20, 40),
		ZIndex = 24,
	}, 3)
	Bag.text(root, {
		Name = "Big",
		Text = "FREE REWARDS!",
		TextSize = 50,
		TextColor3 = Color3.fromRGB(255, 214, 80),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 48),
		Size = UDim2.fromOffset(CW - 20, 60),
		ZIndex = 24,
	}, 4)
	local side, gap = 130, 26
	local x0 = (CW - (#CHIPS * side + (#CHIPS - 1) * gap)) / 2
	for i, chip in CHIPS do
		RewardCell.Build(root, chip, x0 + (i - 1) * (side + gap), 134, side, 23, i, true)
	end
	local status = Bag.text(root, {
		Name = "Status",
		Text = "",
		TextSize = 22,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(CW / 2, 292),
		Size = UDim2.fromOffset(CW - 40, 30),
		ZIndex = 24,
	}, 2)
	local button = Bag.button(root, {
		Name = "Claim",
		Style = "Green",
		Label = "CLAIM",
		TextSize = 34,
		Size = UDim2.fromOffset(260, 64),
	})
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.fromOffset(CW / 2, 334)
	button.ZIndex = 24

	local waiting = false
	local function claimed(): boolean
		local meta = NetClient.LastMeta
		return meta ~= nil and meta.CommunityClaimed == true
	end
	local function refresh()
		local done = claimed()
		Bag.setButton(button, {
			Style = if done then "Grey" else "Green",
			Label = if done then "CLAIMED" else "CLAIM",
			Enabled = not done and not waiting,
		})
		if done then
			status.Text = "Thanks for the support!"
		elseif status.Text == "Thanks for the support!" then
			status.Text = ""
		end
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
				local ok, code = NetClient.Request("ClaimCommunity")
				waiting = false
				if ok then
					toast("Rewards claimed!")
				elseif code ~= "Throttled" then
					status.Text = REPLY[code] or "Something went wrong, try again."
				end
				refresh()
			end)
		end)
	)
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
		hud:SetBagMode(true, "Community")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Community:Open()
	self._open()
end

function Community:Close()
	self.Shell:Close()
end

function Community:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Community:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Community:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	end
end

return Community
