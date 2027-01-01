-- The AFK chamber, client side. Idle: a player untouched for Shared/AwayRewards.AfkAfter seconds in the lobby is reported to the
-- server (Services/AwayService), which moves them to a server of their own. Screen: while the player attribute Afk is true a
-- full-screen window hides the game and counts to the next payment; BACK TO LOBBY ends it. The server owns the clock and the pay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AwayRewards = require(Shared:WaitForChild("AwayRewards"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local RewardCell = require(script.Parent.RewardCell)
local UiKit = require(script.Parent.UiKit)

local make = UiKit.make
local W, H = 900, 640
local CELL, GAP = 170, 40
local IDLED_AFTER = 120 -- Player.Idled first fires this long after the last input, then every 30 seconds
local GREEN, DIM, GOLD = Color3.fromRGB(130, 235, 110), Color3.fromRGB(150, 145, 185), Color3.fromRGB(255, 214, 80)

local AfkChamber = {}

local player = Players.LocalPlayer
local gui: ScreenGui?

local function build(): ScreenGui
	local screen = make("ScreenGui", {
		Name = "AfkChamber", -- LoadingScreen.KEEP: it shows over the loading screen too
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 950,
	}, player:WaitForChild("PlayerGui"))
	local bg = make("TextButton", { -- a button, so nothing behind it takes a press
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.fromScale(1, 1),
	}, screen)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(52, 44, 96), Color3.fromRGB(16, 12, 36)),
	}, bg)
	local root = make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
	}, bg)
	local scale = make("UIScale", {}, root)
	local function fit()
		local size = bg.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.X / (W + 60), size.Y / (H + 60)), 0.3, 1.5)
	end
	bg:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local function line(name: string, str: string, y: number, h: number, size: number, colour: Color3?)
		return Parts.text(root, {
			Name = name,
			Text = str,
			TextSize = size,
			TextColor3 = colour,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(W, h),
			ZIndex = 5,
		}, 3)
	end
	line("Title", "AFK CHAMBER", 0, 76, 68, GOLD)
	line("Sub", "You earn rewards while you are away. Leave this open!", 80, 36, 27)
	line("Earned", "Earned so far", 134, 32, 24, DIM)
	local x0, amounts = (W - 2 * CELL - GAP) / 2, {}
	for i, kind in { "Gem", "Coin" } do
		local _, amount =
			RewardCell.Build(root, { Kind = kind, Text = "0" }, x0 + (i - 1) * (CELL + GAP), 180, CELL, 4, i, true)
		amounts[i] = amount
	end
	local track, fill = Chrome.track(root, {
		Name = "Bar",
		Position = UDim2.fromOffset(150, 384),
		Size = UDim2.fromOffset(W - 300, 40),
		ZIndex = 4,
	}, Color3.fromRGB(255, 190, 20))
	local count = Parts.text(track, {
		Name = "Count",
		Text = "",
		TextSize = 25,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 7,
	}, 2)
	local rate = line("Rate", "", 432, 34, 26)
	local pct = math.round(AwayRewards.AfkBonus * 100)
	local bonuses = {}
	for i, b in { { "AfkVip", "VIP" }, { "AfkPlus", "Roblox Plus" } } do
		local label = line(b[1], `{b[2]} +{pct}%`, 474, 32, 24)
		label.Position, label.Size = UDim2.fromOffset((i - 1) * W / 2, 474), UDim2.fromOffset(W / 2, 32)
		label.TextXAlignment = if i == 1 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
		label.Position += UDim2.fromOffset(if i == 1 then -24 else 24, 0)
		bonuses[b[1]] = label
	end
	local button = Parts.button(root, {
		Name = "Back",
		Style = "Green",
		Label = "BACK TO LOBBY",
		TextSize = 34,
		Size = UDim2.fromOffset(380, 78),
	})
	button.Position, button.ZIndex = UDim2.fromOffset((W - 380) / 2, 540), 5
	button.Activated:Connect(function()
		task.spawn(NetClient.Request, "Afk", false)
	end)

	task.spawn(function()
		while screen.Parent do
			local vip, plus = player:GetAttribute("AfkVip") == true, player:GetAttribute("AfkPlus") == true
			local gems, gold = AwayRewards.Afk(vip, plus)
			local left = math.clamp(
				(player:GetAttribute("AfkNext") or 0) - workspace:GetServerTimeNow(),
				0,
				AwayRewards.AfkEvery
			)
			amounts[1].Text = NumberFormat.Commas(player:GetAttribute("AfkGems") or 0)
			amounts[2].Text = NumberFormat.Commas(player:GetAttribute("AfkGold") or 0)
			fill.Size = UDim2.fromScale(math.max(1 - left / AwayRewards.AfkEvery, 0.05), 1) -- shorter than this the round end pokes out
			count.Text = string.format("Next reward in %d:%02d", left // 60, left % 60)
			rate.Text = `+{gems} Gems and +{gold} Gold every {AwayRewards.AfkEvery // 60} minutes`
			bonuses.AfkVip.TextColor3 = if vip then GREEN else DIM
			bonuses.AfkPlus.TextColor3 = if plus then GREEN else DIM
			task.wait(0.5)
		end
	end)
	return screen
end

local function render()
	local on = player:GetAttribute("Afk") == true
	if on and not gui then
		gui = build()
	elseif not on and gui then
		gui:Destroy()
		gui = nil
	end
end

function AfkChamber.Start()
	local since, last = nil, 0
	player.Idled:Connect(function()
		local now = os.clock()
		if since == nil or now - last > 60 then -- it stopped firing in between: the player was back
			since = now - IDLED_AFTER
		end
		last = now
		local phase = NetClient.Last and NetClient.Last.Phase
		if
			now - since >= AwayRewards.AfkAfter
			and (phase == "Lobby" or phase == "Ended")
			and player:GetAttribute("Afk") ~= true
		then
			task.spawn(NetClient.Request, "Afk", true)
		end
	end)
	player:GetAttributeChangedSignal("Afk"):Connect(render)
	render()
end

return AfkChamber
