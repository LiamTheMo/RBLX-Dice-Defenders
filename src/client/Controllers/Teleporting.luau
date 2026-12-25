-- The screen every server move shows (Co-op / Solo / Duel servers): Roblox displays this ScreenGui from the moment a
-- teleport starts until the next server has loaded, so a transfer reads as a planned step, not a freeze.
-- It is static on purpose: scripts do not run while a teleport gui is up.

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local NetClient = require(script.Parent.NetClient)
local UiKit = require(script.Parent.UiKit)

local Teleporting = {}

function Teleporting.Start()
	local gui = UiKit.make("ScreenGui", {
		Name = "TeleportingGui",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 1000,
	})
	local bg = UiKit.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(27, 22, 54),
		BorderSizePixel = 0,
	}, gui)
	UiKit.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(52, 44, 96), Color3.fromRGB(27, 22, 54)),
	}, bg)
	UiKit.label({
		Position = UDim2.fromScale(0.5, 0.44),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.12),
		Text = "MOVING TO A NEW SERVER",
	}, bg, 44)
	UiKit.label({
		Position = UDim2.fromScale(0.5, 0.56),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.06),
		Text = "This takes a few seconds. Stay on this screen!",
		TextColor3 = Color3.fromRGB(190, 185, 225),
	}, bg, 24)
	TeleportService:SetTeleportGui(gui)
	-- The server announces a move before its slow reserve + teleport calls: show the screen now, not after the jump.
	-- A failed teleport never replaces the screen, so it hides itself again after a while.
	local early = gui:Clone() -- the teleport gui itself must stay as is for Roblox; this copy is the early one
	early.Enabled = false
	early.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local token = 0
	NetClient.Teleporting:Connect(function()
		token += 1
		local mine = token
		early.Enabled = true
		task.delay(25, function()
			if token == mine then
				early.Enabled = false
			end
		end)
	end)
end

return Teleporting
