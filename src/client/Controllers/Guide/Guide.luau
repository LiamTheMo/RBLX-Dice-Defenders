-- Guidebook: the new-player steps (the Tutorial stages) as a list on the left, progress + the rewards on the right.
-- Guide.new(parent, { hud = LobbyHud }) -> SimpleMenu (:Open :Close :Toggle :IsOpen :Destroy).
-- Reads NetClient.LastMeta.Tutorial = { Stage, GiftGems, GiftGold, AgainGems, AgainGold, ... } (nil once the guide is done).
-- Visual only: the steps pay out through the existing flows (Quests, the bonus chest); nothing is claimed here.

local NetClient = require(script.Parent.Parent.NetClient)
local Parts = require(script.Parent.Parent.Bag.Parts)
local RewardCell = require(script.Parent.Parent.RewardCell)
local SimpleMenu = require(script.Parent.Parent.SimpleMenu)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local W, H = 940, 540
local LEFT_W, GAP = 572, 16
local PANEL = Color3.fromRGB(24, 24, 28)
local ROW = Color3.fromRGB(31, 31, 35)
local RIM = Color3.fromRGB(58, 58, 66)
local GOLD = Color3.fromRGB(255, 191, 51)
local GREEN = Color3.fromRGB(62, 232, 30)
local SOFT = Color3.fromRGB(190, 190, 196)
local BLUE = Color3.fromRGB(58, 150, 255)

-- Stage = the Tutorial stage that step is waiting on (Rules/Tutorial.luau ORDER).
local STEPS = {
	{ Stage = "Roll", Title = "Roll Your Dice", Desc = "Roll your starter dice at the Roll station." },
	{ Stage = "Run", Title = "Your First Run", Desc = "Summon and merge dice to hold the line." },
	{ Stage = "Quest", Title = "Claim a Quest", Desc = "Claim First Steps in the Quests menu.", Reward = "Gift" },
	{ Stage = "Spend", Title = "Spend Your Gems", Desc = "Roll a new die with your gems." },
	{ Stage = "Bag", Title = "Open the Bag", Desc = "Look at your equipped dice in the Bag." },
	{ Stage = "Upgrade", Title = "Upgrade a Die", Desc = "Level one of your dice up." },
	{
		Stage = "Again",
		Title = "Reach the Bonus Wave",
		Desc = "Play a Solo run and reach the goal wave.",
		Reward = "Again",
	},
}
local INDEX = {}
for i, s in STEPS do
	INDEX[s.Stage] = i
end

local function panel(parent, x, y, w, h, z, fill, rim)
	local f = make("Frame", {
		BackgroundColor3 = fill or PANEL,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = z,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, f)
	make("UIStroke", { Color = rim or RIM, Thickness = 2 }, f)
	return f
end

local function label(parent, o)
	o.ZIndex = o.ZIndex or parent.ZIndex + 1
	local stroke = o.Stroke or 2
	o.Stroke = nil
	return Parts.text(parent, o, stroke)
end

-- The step the player is on (1..#STEPS); #STEPS + 1 = every step done.
local function currentStep(): (number, any)
	local meta = NetClient.LastMeta
	local tut = meta and meta.Tutorial
	if type(tut) ~= "table" then
		return #STEPS + 1, nil
	end
	return INDEX[tut.Stage] or 1, tut
end

local function build(root, Z)
	local left = panel(root, 0, 0, LEFT_W, H, Z + 1)
	local nextUp = panel(left, 12, 12, LEFT_W - 24, 64, Z + 2, Color3.fromRGB(14, 18, 30), BLUE)
	label(nextUp, {
		Text = "\u{2605}",
		TextSize = 44,
		TextColor3 = GOLD,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.fromOffset(48, 56),
	})
	local nextHead = label(nextUp, {
		TextSize = 22,
		TextColor3 = BLUE,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(66, 6),
		Size = UDim2.new(1, -80, 0, 28),
	})
	local nextDesc = label(nextUp, {
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(66, 34),
		Size = UDim2.new(1, -80, 0, 24),
	})
	local list = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 88),
		Size = UDim2.new(1, -24, 1, -100),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = Z + 2,
	}, left)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	make(
		"UIPadding",
		{ PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4) },
		list
	)

	local rx = LEFT_W + GAP
	local rw = W - rx
	local right = panel(root, rx, 0, rw, H, Z + 1)
	label(right, {
		Text = "\u{2605}",
		TextSize = 120,
		TextColor3 = GOLD,
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 130),
		Stroke = 4,
	})
	label(right, {
		Text = "Guidebook",
		TextSize = 34,
		Position = UDim2.fromOffset(0, 148),
		Size = UDim2.new(1, 0, 0, 40),
		Stroke = 3,
	})
	local prog = panel(right, 14, 200, rw - 28, 96, Z + 2, Color3.fromRGB(16, 16, 19))
	local progLabel = label(prog, {
		TextSize = 24,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(0.6, 0, 0, 30),
	})
	local progCount = label(prog, {
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(0.5, -14, 0, 30),
	})
	local track = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(8, 8, 10),
		Position = UDim2.fromOffset(14, 44),
		Size = UDim2.new(1, -28, 0, 22),
		ZIndex = Z + 3,
	}, prog)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local fill = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 190, 20),
		Size = UDim2.fromScale(0, 1),
		ZIndex = Z + 4,
	}, track)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	for i = 1, #STEPS - 1 do -- segment ticks
		make("Frame", {
			BackgroundColor3 = Color3.fromRGB(8, 8, 10),
			BorderSizePixel = 0,
			Position = UDim2.new(i / #STEPS, -1, 0, 0),
			Size = UDim2.new(0, 2, 1, 0),
			ZIndex = Z + 5,
		}, track)
	end
	local progNote = label(prog, {
		TextSize = 15,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(14, 70),
		Size = UDim2.new(1, -28, 0, 20),
	})
	local rewHolder = panel(right, 14, 308, rw - 28, 124, Z + 2, Color3.fromRGB(16, 16, 19))
	label(rewHolder, {
		Text = "Rewards",
		TextSize = 18,
		TextColor3 = GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -28, 0, 24),
	})
	local cells = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 3 }, rewHolder)
	local status = Parts.button(right, {
		Name = "Status",
		Style = "Grey",
		Label = "In Progress",
		TextSize = 28,
		Size = UDim2.fromOffset(rw - 28, 56),
	})
	status.Position, status.ZIndex = UDim2.fromOffset(14, H - 70), Z + 3
	status.Interactable = false

	local function render()
		local cur, tut = currentStep()
		-- next-up banner
		local step = STEPS[cur]
		nextUp.Visible = true
		if step then
			nextHead.Text = `NEXT UP  <font color="#FFFFFF">{step.Title}</font>`
			nextDesc.Text = step.Desc
		else
			nextHead.Text = `<font color="#FFFFFF">All steps done!</font>`
			nextDesc.Text = "You know the basics. Good luck out there."
		end
		-- rows
		for _, c in list:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i, s in STEPS do
			local done, now = i < cur, i == cur
			local row = make("Frame", {
				BackgroundColor3 = ROW,
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 72),
				ZIndex = Z + 3,
			}, list)
			make("UICorner", { CornerRadius = UDim.new(0, 10) }, row)
			make(
				"UIStroke",
				{ Color = if now then BLUE elseif done then GREEN else RIM, Thickness = if now then 3 else 2 },
				row
			)
			local num = make("Frame", {
				BackgroundColor3 = if done then GREEN else Color3.fromRGB(14, 14, 17),
				Position = UDim2.fromOffset(12, 18),
				Size = UDim2.fromOffset(36, 36),
				ZIndex = Z + 4,
			}, row)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, num)
			label(num, {
				Text = if done then "\u{2713}" else tostring(i),
				TextSize = 22,
				TextColor3 = if done then Color3.fromRGB(20, 60, 12) else Color3.new(1, 1, 1),
				Size = UDim2.fromScale(1, 1),
				Stroke = if done then 0 else 2,
			})
			local dim = if now or done then 0 else 0.45
			local t = label(row, {
				Text = s.Title,
				TextSize = 24,
				TextColor3 = GOLD,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(62, 8),
				Size = UDim2.new(1, -200, 0, 32),
			})
			t.TextTransparency = dim
			local d = label(row, {
				Text = s.Desc,
				TextSize = 16,
				TextColor3 = SOFT,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(62, 40),
				Size = UDim2.new(1, -200, 0, 24),
			})
			d.TextTransparency = dim
			local pill = label(row, {
				Text = if done then "Done" elseif now then "Next Up" else "Locked",
				TextSize = 20,
				TextColor3 = if done then GREEN elseif now then BLUE else SOFT,
				Position = UDim2.new(1, -120, 0, 20),
				Size = UDim2.fromOffset(108, 32),
			})
			pill.TextTransparency = dim
		end
		-- progress
		local nDone = math.min(cur - 1, #STEPS)
		progLabel.Text = `Progress <font color="#FFBF33">{math.floor(nDone / #STEPS * 100 + 0.5)}%</font>`
		progCount.Text = `{nDone} / {#STEPS}`
		fill.Size = UDim2.fromScale(nDone / #STEPS, 1)
		fill.Visible = nDone > 0
		progNote.Text = if nDone >= #STEPS then "Every step complete" else `{#STEPS - nDone} more steps to go`
		-- rewards still to earn: the amounts the guide hands out (known while it runs)
		for _, c in cells:GetChildren() do
			c:Destroy()
		end
		local gems, gold = 0, 0
		if tut then
			if cur <= INDEX.Quest then
				gems += tut.GiftGems or 0
				gold += tut.GiftGold or 0
			end
			gems += tut.AgainGems or 0
			gold += tut.AgainGold or 0
		end
		local chips = {}
		if gems > 0 then
			table.insert(chips, { Kind = "Gem", Text = "+" .. gems })
		end
		if gold > 0 then
			table.insert(chips, { Kind = "Coin", Text = "+" .. gold })
		end
		local side, cgap = 72, 16
		for i, chip in chips do
			RewardCell.Build(cells, chip, 20 + (i - 1) * (side + cgap), 38, side, Z + 3, i, true)
		end
		rewHolder.Visible = #chips > 0
		Parts.setButton(status, {
			Style = if nDone >= #STEPS then "Green" else "Grey",
			Label = if nDone >= #STEPS then "Complete" else "In Progress",
			Enabled = nDone >= #STEPS,
		})
	end
	return render
end

local Guide = {}

function Guide.new(parent, deps)
	return SimpleMenu.new(parent, { hud = deps.hud, name = "Guide", title = "GUIDEBOOK", W = W, H = H, build = build })
end

return Guide
