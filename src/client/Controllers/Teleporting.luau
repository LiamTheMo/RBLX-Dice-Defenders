-- The screen every server move shows (Co-op / Solo / Duel servers): Roblox displays this ScreenGui from the moment a
-- teleport starts until the next server has loaded, so a transfer reads as a planned step, not a freeze.
-- It is static on purpose: scripts do not run while a teleport gui is up.

local TeleportService = game:GetService("TeleportService")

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
		Text = "Setting up your match. Stay on this screen!",
		TextColor3 = Color3.fromRGB(190, 185, 225),
	}, bg, 24)
	TeleportService:SetTeleportGui(gui)
end

return Teleporting
