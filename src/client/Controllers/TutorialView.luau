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

-- find(name) -> GuiObject?: RollTile, PlayTile, QuestsTile, QuestClaim, RollMax, SoloButton, SummonButton, Roll1, BagRow, BagStats, MergePair (resolved by Lobby).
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
	-- The little die sits on the card's left edge, a bit taller than the card.
	local cardDie = UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = TutorialSprites.Die.Image,
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 6,
	}, card)
	local cardText = Parts.text(card, { Name = "Text", Size = UDim2.fromScale(1, 1), TextSize = 28 })

	-- The finish screen: shown once when the Again stage ends (the goal wave of the second run): the instruction card's skin in the middle of the
	-- screen, "You're ready!", a teaser line and the confetti on its right. A tap anywhere closes it, or it closes itself after DONE_SECONDS.
	local done = UiKit.make("ScreenGui", {
		Name = "TutorialDone",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local doneHit = UiKit.make("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
	}, done)
	local doneCard = Chrome.panel(doneHit, {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(
			math.min(Parts.measure("Come back daily for rewards. 1v1 unlocks at level 3!", 20) + 150, 640),
			96
		),
		Radius = 14,
		Active = true,
		ZIndex = 2,
	})
	UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = TutorialSprites.Die.Image,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 34, 0.5, 0),
		Size = UDim2.fromOffset(62, 62),
		ZIndex = 6,
	}, doneCard)
	Parts.text(doneCard, {
		Name = "Text",
		Position = UDim2.fromOffset(34, 6),
		Size = UDim2.new(1, -34 - 54, 0, 46),
		TextSize = 34,
		Text = "You're ready!",
	})
	Parts.text(doneCard, {
		Name = "Teaser",
		Position = UDim2.fromOffset(34, 52),
		Size = UDim2.new(1, -34 - 54, 0, 38),
		TextSize = 20,
		Text = "Come back daily for rewards. 1v1 unlocks at level 3!",
	})
	UiKit.make("ImageLabel", {
		BackgroundTransparency = 1,
		Image = TutorialSprites.Confetti.Image,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -38, 0.5, 0),
		Size = UDim2.fromOffset(60, 60),
		ZIndex = 6,
	}, doneCard)
	local DONE_SECONDS = 4
	done:GetPropertyChangedSignal("Enabled"):Connect(function()
		if done.Enabled then
			task.delay(DONE_SECONDS, function()
				done.Enabled = false
			end)
		end
	end)
	doneHit.Activated:Connect(function()
		done.Enabled = false
	end)
	local lastStage -- the stage shown last frame: leaving "Again" for no tutorial at all is the finish
	local busy = false
	local statsTimer = false -- the Bag step's stats are on show and counting down
	local render
	local function request(name)
		if busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = NetClient.Request("TutorialAction", name, "")
			busy = false
			if not ok then
				toast("That tutorial action is unavailable right now.")
			end
		end)
	end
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
		lastStage = nil -- skipping is not finishing: no congratulations
		request("Skip")
	end)
	-- The instruction sits a fifth up from the bottom; when that covers the target or its arrow it moves a fifth down from the top.
	local function placeCard(avoid: { number }?)
		local W, H = layer.AbsoluteSize.X, layer.AbsoluteSize.Y
		local cw, ch = card.Size.X.Offset, card.Size.Y.Offset
		local phone = H < UiKit.PHONE_H
		local skipW = if phone then skipBtn.AbsoluteSize.X + 6 else 0
		local cx = W / 2
		local function hits(top: number): boolean
			return avoid ~= nil
				and cx + cw / 2 > avoid[1]
				and cx - cw / 2 < avoid[3]
				and top + ch > avoid[2]
				and top < avoid[4]
		end
		local low = if phone then 0.74 else 0.8 -- phones: clear of the gold / gems row above the deck bar
		local bottomTop = H * low - ch
		local topAt = H * 0.2
		if hits(bottomTop) and not hits(topAt) then
			card.AnchorPoint, card.Position = Vector2.new(0.5, 0), UDim2.new(0, cx, 0.2, 0)
		else
			if avoid and hits(bottomTop) and phone then -- a tall target (a details panel): keep to the side of it, never over it
				if avoid[1] >= cw + skipW + 12 then
					cx = (avoid[1] - skipW) / 2
				elseif W - avoid[3] >= cw + skipW + 12 then
					cx = avoid[3] + (W - avoid[3] - skipW) / 2
				end
			end
			card.AnchorPoint, card.Position = Vector2.new(0.5, 1), UDim2.new(0, cx, low, 0)
		end
		local cardBottom = (if card.AnchorPoint.Y == 1 then H * low else H * 0.2 + ch)
		if phone then -- phones: a small SKIP beside the card, not a second row under it
			local sh = skipBtn.AbsoluteSize.Y
			skipBtn.AnchorPoint = Vector2.new(0, 0)
			skipBtn.Position = UDim2.fromOffset(
				math.min(cx + cw / 2 + 6, W - skipBtn.AbsoluteSize.X - 6),
				cardBottom - ch + (ch - sh) / 2
			)
		else
			skipBtn.AnchorPoint = Vector2.new(0.5, 0)
			skipBtn.Position = UDim2.fromOffset(W / 2, cardBottom + 8)
		end
	end
	local steps, plain -- what this frame shows: { {target, words} } or an instruction-only line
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
		gui.Enabled = target ~= nil or words ~= nil
		if not gui.Enabled then
			return
		end
		local phone = layer.AbsoluteSize.Y < UiKit.PHONE_H
		local W, H = layer.AbsoluteSize.X, layer.AbsoluteSize.Y
		card.Visible = words ~= nil
		skipBtn.Visible = card.Visible
		local textSize = if phone then 17 else 28
		local dieW = if phone then 30 else 52
		if words and (cardText.Text ~= words or cardText.TextSize ~= textSize) then
			cardText.Text = words
			-- measured at the size it is drawn at, and never wider than the screen
			card.Size = UDim2.fromOffset(
				math.min(Parts.measure(words, textSize) + 56 + dieW, W - 24 - (if phone then 162 else 0)),
				if phone then 34 else 56
			)
		end
		cardText.Position, cardText.Size = UDim2.fromOffset(dieW / 2, 0), UDim2.new(1, -dieW / 2, 1, 0)
		cardDie.Size = UDim2.fromOffset(dieW + 10, dieW + 10)
		cardDie.Position = UDim2.new(0, dieW / 2 + 6, 0.5, 0)
		cardText.TextSize = textSize
		skipBtn.Size = if phone then UDim2.fromOffset(150, 30) else UDim2.fromOffset(210, 44)
		skipBtn.Label.TextSize = if phone then 16 else 22
		ring.Visible, arrow.Visible = target ~= nil, target ~= nil
		hand.Visible = false
		for _, d in dims do
			d.Visible = target ~= nil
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
				local at, size = target.Rects[i].Position, target.Rects[i].Size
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
					return r.Position + r.Size / 2 -- DieRect is centred on the die's body (viewport px = this gui's px, as MpFlight uses them)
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
			p, s = target.Position, target.Size
		else
			-- always the full screen (a safe-area gui would leave the notch strips unblacked); Abs positions share one screen space
			gui.IgnoreGuiInset, gui.ScreenInsets = true, Enum.ScreenInsets.None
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
		if typeof(target) == "table" and target.NoArrow then
			arrow.Visible = false -- the ring alone: an arrow would sit on top of what is being shown
		end
	end)

	-- The lobby steps of each stage, most urgent first: the first one whose button is on screen is shown (see the render loop).
	-- { button, words, "any"? }: "any" is a tap-anywhere screen with no blackout.
	local REVEAL = { "RollReveal", "Tap anywhere to continue", "any" }
	local CONTINUE = { "ResultsContinue", "Nice! Here's your loot. Tap Continue." }
	local LOBBY = {
		Roll = {
			REVEAL,
			{ "RollMax", "Roll for your dice!" },
			{ "RollTile", "Open the Roll menu." },
		},
		Run = {
			REVEAL, -- the last roll's result first
			{ "SoloButton", "Select Solo." },
			{ "PlayTile", "Open the Play menu." },
		},
		Quest = {
			CONTINUE,
			REVEAL,
			{ "QuestClaim", "Claim your reward!" },
			{ "QuestsTile", "Open the Quests menu." },
		},
		Spend = {
			REVEAL,
			{ "Roll1", "Spend your Gems on another roll!" },
			{ "RollTile", "Open the Roll menu." },
		},
		Bag = {
			REVEAL, -- the spending roll's result first
			{ "BagStats", "These are your die's stats!" },
			{ "BagRow", "Here are your equipped dice. Tap one!" },
			{ "BagTile", "Open your Bag." },
		},
		Upgrade = {
			{ "UpgradeBtn", "Tap UPGRADE to make this die stronger!" },
			{ "BagRow", "Tap a die to upgrade it." },
			{ "BagTile", "Open your Bag." },
		},
		Again = {
			REVEAL,
			CONTINUE,
			{ "SoloButton", "Try again with your new dice!" },
			{ "PlayTile", "Try again with your new dice!" },
		},
	}
	local WELCOME_S = 2 -- the opening line, before any spotlight
	local CALLOUT_AT, CALLOUT_S = 6, 3 -- the lives line: this long after the first wave starts, for this long
	local welcomeAt, waveAt -- when the welcome began / when the first wave of the guided run was first seen
	local function renderIn(seconds: number)
		task.delay(seconds + 0.05, function()
			if gui.Parent then
				render()
			end
		end)
	end

	function render()
		local meta, snap = NetClient.LastMeta, NetClient.Last
		local tutorial = meta and meta.Tutorial
		local phase = snap and snap.Phase
		steps, plain = nil, nil
		if phase ~= "Playing" then
			waveAt = nil
		end
		if not tutorial then
			done.Enabled = done.Enabled or lastStage == "Again" -- the goal wave of the second run ended the guide
			lastStage = nil
			return
		end
		lastStage = tutorial.Stage
		if phase == "Lobby" or phase == "Ended" then
			if tutorial.Stage == "Roll" and tutorial.Rolls == 0 then
				welcomeAt = welcomeAt or os.clock()
				local left = welcomeAt + WELCOME_S - os.clock()
				if left > 0 then
					steps = { { false, "Welcome! Let's get your first dice." } }
					renderIn(left)
					return
				end
			end
			if tutorial.Stage == "Bag" and find("BagStats") and not statsTimer then
				statsTimer = true -- the stats are on show: a few seconds to read them, then on to the upgrade
				task.delay(3, function()
					statsTimer = false
					local now = NetClient.LastMeta and NetClient.LastMeta.Tutorial
					if now and now.Stage == "Bag" then
						request("Looked")
					end
				end)
			end
			steps = LOBBY[tutorial.Stage]
		elseif phase == "Playing" then
			if tutorial.Stage == "Run" and snap.TutorialRun == true then
				-- the guided run (Match.Guide): the first wave is held until the dice are summoned and the first merge is done
				local made, goal = snap.Summons or 0, tutorial.Summons
				if made < goal then
					steps = { { "SummonButton", `Tap SUMMON to fill your board! {made}/{goal}` } }
				elseif (snap.Merges or 0) < 1 then
					steps = { { "MergePair", "Merge two matching dice. Every merge buffs ALL your dice!" } }
				else
					plain = `Clear Wave {math.clamp(snap.Wave or 0, 1, tutorial.EndWave)}/{tutorial.EndWave}`
					if (snap.Wave or 0) >= 1 then -- a few seconds into the first wave: the hearts, once
						waveAt = waveAt or os.clock()
						local age = os.clock() - waveAt
						if age < CALLOUT_AT then
							renderIn(CALLOUT_AT - age)
						elseif age < CALLOUT_AT + CALLOUT_S then
							steps, plain = { { "Hearts", "Don't let enemies through!" } }, nil
							renderIn(CALLOUT_AT + CALLOUT_S - age)
						end
					end
				end
			elseif tutorial.Stage == "Again" and snap.Mode ~= "Duel" then
				local goal = tutorial.AgainWave
				plain = `Reach wave {goal} for a bonus chest! ({math.min(snap.WavesCompleted or 0, goal)}/{goal})`
			end
		end
	end
	return render, gui
end

return TutorialView
