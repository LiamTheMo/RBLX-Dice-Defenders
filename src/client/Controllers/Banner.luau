-- Top-of-screen banners: admin announcements (gold rim) and gift notices (green rim). One at a time, queued, in the
-- menus' dark panel skin. Display only: the server sends the (already filtered) line, this never sends anything.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local STROKE = Color3.fromRGB(9, 14, 24)
local LOOKS = {
	Announce = { Title = "ANNOUNCEMENT", Rim = Chrome.Frame, Seconds = 7 },
	Gift = { Title = "GIFT RECEIVED", Rim = Color3.fromRGB(122, 232, 80), Seconds = 5 },
}
local SHOWN_Y, HIDDEN_Y = 64, -140 -- under the lobby toast (y 10)
local MAX_QUEUE = 6

local Banner = {}
local queue, playing, frame, title, body, rim = {}, false, nil, nil, nil, nil

local function build()
	local gui = make("ScreenGui", {
		Name = "Banner",
		ResetOnSpawn = false,
		DisplayOrder = 80,
		IgnoreGuiInset = true,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	frame = Chrome.panel(gui, {
		Name = "Frame",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, HIDDEN_Y),
		Size = UDim2.fromScale(0.9, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		Radius = 16,
		Rim = 3,
	})
	rim = frame:FindFirstChildOfClass("UIStroke")
	make("UISizeConstraint", { MaxSize = Vector2.new(560, math.huge) }, frame)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 12),
	}, frame)
	make("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
	title = make("TextLabel", {
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 20),
	}, frame)
	body = make("TextLabel", {
		LayoutOrder = 2,
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextSize = 24,
		TextColor3 = UiKit.WHITE,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
	}, frame)
	make("UIStroke", { Color = STROKE, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, body)
end

local function play()
	if playing then
		return
	end
	local item = table.remove(queue, 1)
	if not item then
		return
	end
	playing = true
	local look = LOOKS[item.Kind]
	title.Text, title.TextColor3, rim.Color = look.Title, look.Rim, look.Rim
	body.Text = item.Text
	frame.Visible = true
	local slide = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(frame, slide, { Position = UDim2.new(0.5, 0, 0, SHOWN_Y) }):Play()
	task.delay(look.Seconds, function()
		local out = TweenService:Create(
			frame,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.new(0.5, 0, 0, HIDDEN_Y) }
		)
		out.Completed:Once(function()
			frame.Visible = false
			playing = false
			play()
		end)
		out:Play()
	end)
end

local function push(kind: string, line: string)
	if #queue >= MAX_QUEUE then
		table.remove(queue, 1)
	end
	table.insert(queue, { Kind = kind, Text = line })
	play()
end

function Banner.Start()
	build()
	NetClient.Broadcast:Connect(function(line)
		push("Announce", line)
	end)
	NetClient.Gifted:Connect(function(line)
		push("Gift", line)
	end)
end

return Banner
