local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Chrome = require(script.Parent.Bag.Chrome)
local NetClient = require(script.Parent.NetClient)
local Parts = require(script.Parent.Bag.Parts)
local TutorialSprites = require(script.Parent.TutorialSprites)
local UiKit = require(script.Parent.UiKit)

-- Guided tutorial: the whole screen is blacked out except the one button to press, with a bouncing arrow and a
-- short instruction. It lives in its own ScreenGui above the lobby (6) and the match Hud (7).
local TutorialView = {}

local SUMMONS = 4 -- dice the player must summon in the run
local PAD = 6
local OVER = 400 -- the blackout reaches past the screen edges, over the top bar inset
local GOLD = Color3.fromRGB(255, 214, 64)
local BROWN = Color3.fromRGB(58, 30, 23)

local function onScreen(obj: GuiObject): boolean
	if obj.AbsoluteSize.X <= 0 then
		return false
	end
	local o: Instance? = obj
	while o and not o:IsA("LayerCollector") do
		if o:IsA("GuiObject") and not o.Visible then
			return false
		end
		o = o.Parent
	end
	return o ~= nil and (not o:IsA("ScreenGui") or o.Enabled)
end

-- find(name) -> GuiObject?: RollTile, PlayTile, QuestsTile, QuestClaim, RollMax, SoloButton, SummonButton (resolved by Lobby).
function TutorialView.new(find, toast)
	local gui = UiKit.make("ScreenGui", {
		Name = "TutorialSpotlight",
		ResetOnSpawn = false,
		DisplayOrder = 9,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None, -- the blackout covers Roblox's top bar too
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local layer = UiKit.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)

	local dims = {}
	for i = 1, 4 do
		dims[i] = UiKit.make("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			Active = true, -- swallows taps outside the hole
		}, layer)
	end
	local ring = UiKit.make("Frame", { BackgroundTransparency = 1 }, layer)
	UiKit.make("UICorner", { CornerRadius = UDim.new(0, 14) }, ring)
	UiKit.make("UIStroke", { Color = GOLD, Thickness = 3 }, ring)
	local ring2 = UiKit.make("Frame", { BackgroundTransparency = 1 }, layer) -- the second die of the merge step
	UiKit.make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring2)
	UiKit.make("UIStroke", { Color = GOLD, Thickness = 3 }, ring2)
	-- The merge step's finger: presses on one die, drags to the other, lifts (art: TutorialSprites).
	local hand = UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = TutorialSprites.Finger.Image,
		ZIndex = 6,
		Visible = false,
	}, layer)
	local function setHand(sprite, width: number)
		hand.Image = sprite.Image
		hand.AnchorPoint = sprite.Tip
		hand.Size = UDim2.fromOffset(width, width * sprite.Size.Y / sprite.Size.X)
	end
	local arrow = UiKit.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextColor3 = GOLD,
		Size = UDim2.fromOffset(48, 48),
	}, layer)
	UiKit.make("UIStroke", { Color = BROWN, Thickness = 2 }, arrow)

	-- Same skin as the menus: Chrome panel, Parts text and the Green / Purple pill buttons.
	local card = Chrome.panel(layer, {
		Name = "Instruction",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.8), -- a fifth of the screen up from the bottom
		Size = UDim2.fromOffset(300, 56),
		Radius = 14,
		ZIndex = 4,
	})
	local cardText = Parts.text(card, { Name = "Text", Size = UDim2.fromScale(1, 1), TextSize = 28 })

	-- Choice cards: the first-join "Tutorial? Yes / No", and at wave 5 "Continue Tutorial? / Continue Game?".
	local choice = Chrome.panel(layer, {
		Name = "Choice",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(420, 170),
		Radius = 18,
		Visible = false,
		ZIndex = 5,
	})
	local title = Parts.text(
		choice,
		{ Name = "Title", Position = UDim2.fromOffset(12, 14), Size = UDim2.new(1, -24, 0, 50), TextSize = 36 },
		3
	)

	local busy = false
	local render
	local function request(name)
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok, code = NetClient.Request("TutorialAction", name, "")
			busy = false
			if not ok then
				toast(
					if code == "ContinueCoop"
						then "Your shared co-op run can keep going."
						else "That tutorial action is unavailable right now."
				)
			end
		end)
	end
	local endBtn = Parts.button(choice, { Name = "ContinueTutorial", Style = "Green", Label = "Yes", TextSize = 28 })
	local goBtn = Parts.button(choice, { Name = "ContinueGame", Style = "Purple", Label = "No", TextSize = 28 })
	endBtn.Activated:Connect(function()
		request("End")
	end)
	goBtn.Activated:Connect(function()
		request("Continue")
	end)
	-- Under the instruction at every step: the server hands over the missing starter dice and ends the tutorial.
	local skipBtn = Parts.button(layer, {
		Name = "SkipTutorial",
		Style = "Grey",
		Label = "SKIP TUTORIAL",
		TextSize = 22,
		Size = UDim2.fromOffset(210, 44),
	})
	skipBtn.AnchorPoint, skipBtn.ZIndex, skipBtn.Visible = Vector2.new(0.5, 0), 5, false
	skipBtn.Label.ZIndex = 6
	skipBtn.Activated:Connect(function()
		request("Skip")
	end)
	local solo = false -- a lone button (co-op wave 5) is centred
	local function layoutChoice(phone: boolean)
		local bw, bh = if phone then 150 else 184, if phone then 46 else 60
		choice.Size = UDim2.fromOffset(if phone then 340 else 420, if phone then 128 else 170)
		title.TextSize = if phone then 26 else 36
		for _, b in { endBtn, goBtn } do
			b.Size = UDim2.fromOffset(bw, bh)
			Parts.setButton(b, { Label = b.Label.Text })
			b.AnchorPoint = Vector2.new(0.5, 1)
		end
		local y = UDim2.new(0, 0, 1, if phone then -14 else -18)
		endBtn.Position = UDim2.new(0.27, 0, y.Y.Scale, y.Y.Offset)
		goBtn.Position = UDim2.new(if solo then 0.5 else 0.73, 0, y.Y.Scale, y.Y.Offset)
	end
	local function setLabels(yes: string, no: string, noStyle: string)
		Parts.setButton(endBtn, { Label = yes })
		Parts.setButton(goBtn, { Label = no, Style = noStyle })
	end

	local lastPhone
	-- The instruction sits a fifth up from the bottom; when that covers the target or its arrow it moves a fifth down from the top.
	local function placeCard(avoid: { number }?)
		local W, H = layer.AbsoluteSize.X, layer.AbsoluteSize.Y
		local cw, ch = card.Size.X.Offset, card.Size.Y.Offset
		local function hits(top: number): boolean
			return avoid ~= nil
				and W / 2 + cw / 2 > avoid[1]
				and W / 2 - cw / 2 < avoid[3]
				and top + ch > avoid[2]
				and top < avoid[4]
		end
		local bottomTop = H * 0.8 - ch
		if hits(bottomTop) and not hits(H * 0.2) then
			card.AnchorPoint, card.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.2)
		else
			card.AnchorPoint, card.Position = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.8)
		end
		local cardBottom = (if card.AnchorPoint.Y == 1 then H * 0.8 else H * 0.2 + ch)
		skipBtn.Position = UDim2.fromOffset(W / 2, cardBottom + 8)
	end
	local steps, plain, choosing -- what this frame shows: { {target, words} }, an instruction-only line, or the choice
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not gui.Parent then
			conn:Disconnect()
			return
		end
		local target, words = nil, plain
		if steps then
			for _, step in steps do
				local t = if step[1] then find(step[1]) else nil
				if step[1] == false then -- words only, nothing to point at
					words = step[2]
					break
				elseif t and (typeof(t) == "table" or onScreen(t)) then
					words = step[2]
					target = if step[3] == "any" then nil else t -- "any": a tap-anywhere screen, no blackout
					break
				end
			end
			if words == nil then
				target = nil -- the button is not on screen (a cutscene): show nothing, block nothing
			end
		end
		gui.Enabled = target ~= nil or words ~= nil or choosing == true
		if not gui.Enabled then
			return
		end
		local phone = layer.AbsoluteSize.Y < UiKit.PHONE_H
		local W, H = layer.AbsoluteSize.X, layer.AbsoluteSize.Y
		card.Visible = words ~= nil and not choosing
		skipBtn.Visible = card.Visible
		if words and cardText.Text ~= words then
			cardText.Text = words
			card.Size = UDim2.fromOffset(Parts.measure(words, 28) + 56, if phone then 40 else 56)
		end
		cardText.TextSize = if phone then 20 else 28
		if choosing and phone ~= lastPhone then
			lastPhone = phone
			layoutChoice(phone)
		end
		choice.Visible = choosing == true
		ring.Visible, arrow.Visible = target ~= nil, target ~= nil
		hand.Visible = false
		for _, d in dims do
			d.Visible = target ~= nil or choosing == true
		end
		if choosing then
			dims[1].Position, dims[1].Size = UDim2.fromOffset(-OVER, -OVER), UDim2.new(1, 2 * OVER, 1, 2 * OVER)
			for i = 2, 4 do
				dims[i].Visible = false
			end
			return
		end
		if not target then
			placeCard(nil)
			return
		end
		ring2.Visible = false
		if typeof(target) == "table" and target.Rects then -- world dice: two rings, no blackout, nothing else dimmed
			gui.IgnoreGuiInset, gui.ScreenInsets = true, Enum.ScreenInsets.None
			local lo, hi = Vector2.new(1e5, 1e5), Vector2.new(-1e5, -1e5)
			for i, r in { ring, ring2 } do
				local at, size = target.Rects[i].Position - layer.AbsolutePosition, target.Rects[i].Size
				r.Visible = true
				r.Position, r.Size =
					UDim2.fromOffset(at.X - PAD, at.Y - PAD), UDim2.fromOffset(size.X + 2 * PAD, size.Y + 2 * PAD)
				lo, hi = lo:Min(at), hi:Max(at + size)
			end
			ring.Visible, arrow.Visible = not target.Models, false
			ring2.Visible = ring2.Visible and not target.Models -- Models: the dice are outlined in the world instead
			for _, d in dims do
				d.Visible = false
			end
			if target.Models then -- loop: press on die 1, drag to die 2, lift, rest
				local function centre(i: number): Vector2
					local r = target.Rects[i]
					return r.Position + r.Size / 2 - layer.AbsolutePosition
				end
				local a, b = centre(1), centre(2)
				local t = os.clock() % 2.4
				local at, pressed, fade = a, false, 1
				if t < 0.4 then -- the finger arrives over die 1
					fade = t / 0.4
				elseif t < 0.6 then -- touch down
					pressed = true
				elseif t < 1.6 then -- drag
					local k = (t - 0.6) / 1.0
					k = k * k * (3 - 2 * k)
					at, pressed = a:Lerp(b, k), true
				elseif t < 1.9 then -- lift
					at, fade = b, 1 - (t - 1.6) / 0.3
				else
					fade = 0
				end
				setHand(if pressed then TutorialSprites.FingerPress else TutorialSprites.Finger, 96)
				hand.Position = UDim2.fromOffset(at.X, at.Y)
				hand.ImageTransparency = 1 - fade
				hand.Visible = fade > 0
			end
			placeCard({ lo.X - 90, lo.Y - 90, hi.X + 90, hi.Y + 90 })
			return
		end
		local p, s
		if typeof(target) == "table" then -- a world spot in viewport px
			gui.IgnoreGuiInset, gui.ScreenInsets = true, Enum.ScreenInsets.None
			p, s = target.Position - layer.AbsolutePosition, target.Size
		else
			local src = target:FindFirstAncestorOfClass("ScreenGui")
			if src then -- same coordinate space as the target's own gui
				gui.IgnoreGuiInset, gui.ScreenInsets = src.IgnoreGuiInset, src.ScreenInsets
			end
			p, s = target.AbsolutePosition - layer.AbsolutePosition, target.AbsoluteSize
		end
		local x0, y0 = math.floor(p.X - PAD), math.floor(p.Y - PAD)
		local x1, y1 = math.ceil(p.X + s.X + PAD), math.ceil(p.Y + s.Y + PAD)
		dims[1].Position, dims[1].Size = UDim2.fromOffset(-OVER, -OVER), UDim2.new(1, 2 * OVER, 0, y0 + OVER)
		dims[2].Position, dims[2].Size = UDim2.fromOffset(-OVER, y1), UDim2.new(1, 2 * OVER, 1, OVER - y1)
		dims[3].Position, dims[3].Size = UDim2.fromOffset(-OVER, y0), UDim2.fromOffset(x0 + OVER, y1 - y0)
		dims[4].Position, dims[4].Size = UDim2.fromOffset(x1, y0), UDim2.new(1, OVER - x1, 0, y1 - y0)
		ring.Position, ring.Size = UDim2.fromOffset(x0, y0), UDim2.fromOffset(x1 - x0, y1 - y0)
		placeCard({ x0 - 90, y0 - 90, x1 + 90, y1 + 90 }) -- the arrow's room counts as part of the target

		local bob = math.sin(os.clock() * 7) * 8
		local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
		arrow.TextSize = if phone then 30 else 46
		if cx < W * 0.18 then -- a tile on the left edge: arrow beside it, pointing left, bouncing left and right
			arrow.Text, arrow.AnchorPoint = "◀", Vector2.new(0, 0.5)
			arrow.Position = UDim2.fromOffset(x1 + 4 + bob, cy)
		elseif cy > H / 2 then -- low on screen: arrow above, pointing down, bouncing up and down
			arrow.Text, arrow.AnchorPoint = "▼", Vector2.new(0.5, 1)
			arrow.Position = UDim2.fromOffset(cx, y0 - 4 - bob)
		else
			arrow.Text, arrow.AnchorPoint = "▲", Vector2.new(0.5, 0)
			arrow.Position = UDim2.fromOffset(cx, y1 + 4 + bob)
		end
	end)

	function render()
		local meta, snap = NetClient.LastMeta, NetClient.Last
		local tutorial = meta and meta.Tutorial
		local phase = snap and snap.Phase
		steps, plain, choosing = nil, nil, false
		if not tutorial then
			return
		end
		local stage = tutorial.Stage
		if phase == "Lobby" or phase == "Ended" then
			if stage == "Roll" then
				steps = {
					{ "RollReveal", "Tap anywhere to continue", "any" },
					{ "RollMax", `Roll for dice {tutorial.Rolls}/{tutorial.RollCount}` },
					{ "RollTile", "Open the Roll menu." },
				}
			elseif stage == "Play" then
				steps = {
					{ "RollReveal", "Tap anywhere to continue", "any" },
					{ "ResultsContinue", "Tap Continue" },
					{ "SoloButton", "Select Solo" },
					{ "PlayTile", "Open the Play menu." },
				}
			elseif stage == "Gift" then
				steps = {
					{ "ResultsContinue", "Tap Continue" },
					{ "QuestClaim", "Claim your reward" },
					{ "QuestsTile", "Open the Quests menu." },
				}
			end
		elseif phase == "Playing" then
			if stage == "Play" then
				local made = snap.Summons or 0
				if made < SUMMONS then
					steps = { { "SummonButton", `Summon dice {made}/{SUMMONS}` } }
				else
					local clear =
						`Clear wave {math.min(snap.WavesCompleted or 0, tutorial.TargetWave)}/{tutorial.TargetWave}`
					if (snap.Merges or 0) < 1 and snap.PlayerCount == 1 then
						steps = { { "MergePair", "Drag to merge two matching die" }, { false, clear } }
					else
						plain = clear
					end
				end
			elseif stage == "Choose" then
				choosing = true
				title.Text = `Wave {tutorial.TargetWave} cleared!`
				setLabels("Continue Tutorial", "Continue Game", "Purple")
				local coop = snap.PlayerCount == 2 -- an End would end the shared run: only Continue is offered
				solo = coop
				endBtn.Visible, goBtn.Visible = not coop, true
				lastPhone = nil
			end
		end
	end
	return render, gui
end

return TutorialView
