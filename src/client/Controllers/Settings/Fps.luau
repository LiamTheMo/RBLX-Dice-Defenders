-- Show FPS & Ping overlay: a small label in its own ScreenGui, refreshed twice a second.
-- The Heartbeat connection exists only while shown. Fps.new(playerGui) -> :SetVisible(on) :Destroy()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fps = {}
Fps.__index = Fps

function Fps.new(playerGui: Instance)
	local self = setmetatable({}, Fps)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ShowFps", false, 20 -- above the HUD (7) and menus (6)
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Text = 1, "-- FPS"
	gui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets -- in Roblox's own top bar, right of its buttons: under it the text ran over the HUD
	label.Position, label.Size = UDim2.fromOffset(6, 0), UDim2.new(0, 60, 1, 0)
	label.Font, label.TextSize, label.TextXAlignment = Enum.Font.FredokaOne, 14, Enum.TextXAlignment.Left
	label.TextColor3, label.TextStrokeTransparency = Color3.new(1, 1, 1), 0.4
	label.Parent = gui
	gui.Parent = playerGui
	self._gui, self._label = gui, label
	return self
end

function Fps:SetVisible(on: boolean)
	if on == (self._conn ~= nil) then
		return
	end
	self._gui.Enabled = on
	if not on then
		self._conn:Disconnect()
		self._conn = nil
		return
	end
	local frames, elapsed = 0, 0
	self._conn = RunService.Heartbeat:Connect(function(dt)
		frames += 1
		elapsed += dt
		if elapsed >= 0.5 then
			self._label.Text = string.format(
				"%d FPS\n%d ms",
				math.round(frames / elapsed),
				math.round(Players.LocalPlayer:GetNetworkPing() * 1000)
			)
			frames, elapsed = 0, 0
		end
	end)
end

function Fps:Destroy()
	self:SetVisible(false)
	self._gui:Destroy()
end

return Fps
