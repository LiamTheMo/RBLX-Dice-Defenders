-- A lobby menu on the shared Shell window with one fixed-size content box (the Trait menu's pattern, for menus without tabs).
-- SimpleMenu.new(parent, { hud, name, title, W, H, build = (root: Frame, Z: number, shell) -> (() -> ()), Up: number?, window: {W, H}? }) -> :Open() :Close() :Toggle() :IsOpen() :Destroy()
-- build draws into `root` (W x H design px, scaled to fit the window) and returns a render() that repaints it from NetClient;
-- render runs on open and on every Meta / State change while open. A match starting or the Roblox menu opening closes the menu.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local NetClient = require(script.Parent.NetClient)
local Shell = require(script.Parent.Bag.Shell)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local Z = 22 -- the shell's Content slot

local SimpleMenu = {}
SimpleMenu.__index = SimpleMenu

function SimpleMenu.new(parent, deps)
	local self = setmetatable({}, SimpleMenu)
	local hud, W, H = deps.hud, deps.W, deps.H
	local action = deps.name .. "Close"
	local shell = Shell.new(parent, {
		fit = function()
			return hud:GetBagInsets()
		end,
		name = deps.name,
		free = true,
		window = deps.window, -- a smaller window than the shared one
		banner = { text = deps.title },
	})
	local slot = shell.Slots.Content
	local root = make("Frame", {
		Name = deps.name .. "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		ZIndex = Z,
	}, slot)
	local scale = make("UIScale", {}, root)
	local render = deps.build(root, Z, shell)
	local function fit()
		local s = slot.Size
		scale.Scale = math.min(s.X.Offset / W, s.Y.Offset / H)
		root.Position = UDim2.new(0.5, 0, 0.5, -(deps.Up or 0) * scale.Scale) -- Up: design px the content sits above centre
	end
	fit()
	local conns = {
		slot:GetPropertyChangedSignal("Size"):Connect(fit),
		NetClient.Meta:Connect(function()
			if shell:IsOpen() then
				render()
			end
		end),
		NetClient.State:Connect(function(snap)
			if shell:IsOpen() then
				if snap.Phase ~= "Lobby" and snap.Phase ~= "Ended" then
					shell:Close() -- a match started
				else
					render()
				end
			end
		end),
		GuiService.MenuOpened:Connect(function()
			shell:Close()
		end),
	}
	shell:OnClose(function()
		ContextActionService:UnbindAction(action)
		hud:SetBagMode(false)
	end)
	self.Shell, self._conns = shell, conns
	self._open = function()
		if shell:IsOpen() then
			return
		end
		render()
		shell:Open()
		hud:SetBagMode(true, deps.name)
		ContextActionService:BindActionAtPriority(action, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				shell:Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	end
	return self
end

function SimpleMenu:Open()
	self._open()
end

function SimpleMenu:Close()
	self.Shell:Close()
end

function SimpleMenu:Toggle()
	if self.Shell:IsOpen() then
		self.Shell:Close()
	else
		self._open()
	end
end

function SimpleMenu:IsOpen(): boolean
	return self.Shell:IsOpen()
end

function SimpleMenu:Destroy()
	for _, c in self._conns do
		c:Disconnect()
	end
	self.Shell:Destroy()
end

return SimpleMenu
