-- Revamp refund claim menu (docs/REVAMP_REFUND.md): opens on join while Meta.Refund is pending. Gem and Gold cells, the per-rarity
-- breakdown in the same cell, one CLAIM button. Copied from Community: Shell window, RewardCell chips, ClaimRefund request.
-- Refund.new(parent, { hud = LobbyHud, toast = (string) -> () }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- The client holds no rules: the server (RefundService, ClaimRefund) pays what it stored once; a repeat claim pays nothing.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local Bag = require(script.Parent.Parent.Bag.Parts)
local NetClient = require(script.Parent.Parent.NetClient)
local RefundLogic = require(script.Parent.RefundLogic)
local RewardCell = require(script.Parent.Parent.RewardCell)
local Shell = require(script.Parent.Parent.Bag.Shell)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local ACTION = "RefundClose"
local W, H = 700, 520
local SIDE, GAP = 96, 12 -- every cell is this one square size (six rarities fit the 656 px slot)
local REPLY = {
	AlreadyClaimed = "Already claimed",
	NoRefund = "Nothing to claim",
	Overflow = "Can't claim that right now",
	NotLoaded = "Still loading, try again in a moment.",
}

local Refund = {}
Refund.__index = Refund

function Refund.new(parent, deps)
	local self = setmetatable({}, Refund)
	local hud, toast = deps.hud, deps.toast
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = "Refund",
		free = true,
		window = { W = W, H = H },
		banner = { text = "REFUND" },
	})
	local conns = {}
	local CW = W - 44
	local root = make("Frame", {
		Name = "Refund",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CW, H - 84),
		ZIndex = 22,
	}, shell.Slots.Content)
	make("UIScale", {}, root)
	local cells =
		make("Frame", { Name = "Cells", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 22 }, root)
	local button = Bag.button(root, {
		Name = "Claim",
		Style = "Green",
		Label = "CLAIM",
		TextSize = 34,
		Size = UDim2.fromOffset(260, 64),
	})
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.fromOffset(CW / 2, 330)
	button.ZIndex = 24

	local waiting = false
	local function pending()
		local meta = NetClient.LastMeta
		return RefundLogic.chips(if meta then meta.Refund else nil)
	end
	local function draw()
		cells:ClearAllChildren()
		local chips = pending()
		if chips == nil then
			return false
		end
		local function row(list, top, z)
			local x0 = RefundLogic.rowStart(#list, SIDE, GAP, CW)
			for i, chip in list do
				RewardCell.Build(cells, chip, x0 + (i - 1) * (SIDE + GAP), top, SIDE, z, i, true)
			end
		end
		row(chips.Totals, 24, 23)
		row(chips.Rarities, 24 + SIDE + 36, 23)
		return true
	end
	local function refresh()
		local has = draw()
		Bag.setButton(button, {
			Style = if has then "Green" else "Grey",
			Label = if has then "CLAIM" else "CLAIMED",
			Enabled = has and not waiting,
		})
		if not has and shell:IsOpen() and not waiting then
			shell:Close() -- the claim landed
		end
	end
	table.insert(
		conns,
		button.Activated:Connect(function()
			if waiting or pending() == nil then
				return
			end
			waiting = true
			refresh()
			task.spawn(function()
				local ok, code = NetClient.Request("ClaimRefund")
				waiting = false
				if ok then
					toast("Refund claimed!")
				elseif code ~= "Throttled" then
					toast(REPLY[code] or "Something went wrong, try again.")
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
		refresh()
		shell:Open()
		hud:SetBagMode(true, "Refund")
		ContextActionService:BindActionAtPriority(ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function Refund:Open()
	self._open()
end

function Refund:Close()
	self.Shell:Close()
end

function Refund:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function Refund:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function Refund:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.Shell:IsOpen() then
		self.Shell:Close()
	end
end

return Refund
