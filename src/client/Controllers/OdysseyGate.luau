-- The gate on the Odyssey island (workspace.Lobby_v3.Odyssey, built by Assets/Models/Lobby/v4/odyssey): its doors stay shut and chained, with
-- COMING SOON over them, until the snapshot says this player may enter (FeatureAccess.EventUruk); then the gold and jade portal turns in the
-- arch instead. Display only: walking up opens the Play menu either way (Lobby.watchZones) and the server checks every start.
local NetClient = require(script.Parent.NetClient)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make

local OdysseyGate = {}

local function label(parent: Instance, text: string, y: number, h: number): TextLabel
	local l = make("TextLabel", {
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		Position = UDim2.fromScale(0, y),
		Size = UDim2.fromScale(1, h),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextScaled = true,
	}, parent)
	make("UIStroke", { Color = Color3.fromRGB(10, 18, 44), Thickness = 6 }, l)
	return l
end

function OdysseyGate.Start()
	task.spawn(function()
		local lobby = workspace:WaitForChild("Lobby_v3", 60)
		local island = lobby and lobby:WaitForChild("Odyssey", 30)
		local doors = island and island:WaitForChild("Doors", 30)
		local portal = island and island:WaitForChild("Open", 30)
		local sign = island and island:WaitForChild("Sign", 30)
		if not (doors and portal and sign) then
			return
		end
		local gui = make("SurfaceGui", {
			Face = Enum.NormalId.Front,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 20, -- TextScaled stops at 100 px: 5 studs here
			LightInfluence = 0,
		}, sign)
		local name = label(gui, "ODYSSEY", 0, 0.62)
		make("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 70)),
				ColorSequenceKeypoint.new(0.46, Color3.fromRGB(255, 232, 160)),
				ColorSequenceKeypoint.new(0.54, Color3.fromRGB(200, 255, 236)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 236, 186)),
			}),
		}, name)
		local soon = label(gui, "COMING SOON", 0.62, 0.38)
		local shown: boolean?
		local function show(snap)
			local access = snap and snap.FeatureAccess
			local open = access ~= nil and access.EventUruk == true
			if open ~= shown then
				shown = open
				doors.Parent = if open then nil else island
				portal.Parent = if open then island else nil
				soon.Visible = not open
			end
		end
		show(NetClient.Last)
		NetClient.State:Connect(show)
	end)
end

return OdysseyGate
