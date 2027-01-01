-- Draws the tense moments of a match (rules in TenseLogic): red screen edges, a pulsing call and the lit pair while an enemy is close to the
-- base, CLOSE CALL! when it is beaten back, in Co-op the call to merge together and the DUO MERGE! hit, and the five pips and the
-- blast of a Merge Streak (Balance.MergeStreak; Assets/UI/mockups/streak). Reads State; sends nothing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BoardView = require(script.Parent.BoardView)
local DuoMergeFx = require(script.Parent.Effects.DuoMergeFx)
local EnemyView = require(script.Parent.EnemyView)
local Feel = require(script.Parent.Effects.Feel)
local GameFeedbackAudio = require(script.Parent.Effects.GameFeedbackAudio)
local HudLogic = require(script.Parent.HudLogic)
local MatchClock = require(script.Parent.MatchClock)
local NetClient = require(script.Parent.NetClient)
local OnboardingSteps = require(script.Parent.OnboardingSteps)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local SharedSprites = require(script.Parent.SharedSprites)
local StreakFx = require(script.Parent.Effects.StreakFx)
local TenseLogic = require(script.Parent.TenseLogic)
local UiKit = require(script.Parent.UiKit)

local RED, GOLD, GREEN = Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 214, 64), Color3.fromRGB(130, 255, 120)
local VIOLET, PINK = Color3.fromRGB(154, 77, 255), Color3.fromRGB(255, 79, 195)
local INK = Color3.fromRGB(14, 16, 30)
local ICON = SharedSprites.Moment
local TONES = { -- { text, outline, emblem }
	Danger = { UiKit.WHITE, Color3.fromRGB(196, 18, 32), ICON.Danger },
	Duo = { GOLD, INK, ICON.Duo },
}
local PULSE = { 1, 0.65 } -- seconds between two red pulses, by danger level
local MATE_SECONDS = 8 -- a Duo Merge call never outlives this, even if no new State comes
local TIP_AT, TIP_FOR = 6, 5 -- the Co-op tip: seconds into the match, seconds on screen

local TenseMoments = {}

function TenseMoments.Start()
	local gui = UiKit.make("ScreenGui", {
		Name = "TenseMoments",
		ResetOnSpawn = false,
		DisplayOrder = 11, -- above the Hud (7) and the red edges (FeelFx, 10)
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- An emblem and a line of text beside it, centred together.
	local function line(name: string, y: number, size: number)
		local row = UiKit.make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			Visible = false,
		}, gui)
		UiKit.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, size * 0.2),
		}, row)
		local icon = UiKit.make("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size * 1.7, size * 1.7),
		}, row)
		local label = UiKit.make("TextLabel", {
			Name = "Text",
			LayoutOrder = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, size),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			TextSize = size,
			Text = "",
		}, row)
		UiKit.make("UIStroke", { Color = INK, Thickness = 4 }, label)
		return row, label, icon, UiKit.make("UIScale", {}, row)
	end
	local call, callText, callIcon, callScale = line("Call", 0.24, 40)
	local big, bigText, bigIcon, bigScale = line("Big", 0.36, 80)

	local function scale(): number
		local screen = UiKit.screenSize(gui)
		return math.min(HudLogic.scale(screen.X, screen.Y), 1.5)
	end
	-- A big word in the middle of the screen that pops in and fades out.
	local bigToken = 0
	local function shout(text: string, color: Color3, icon: string)
		bigToken += 1
		local token, s = bigToken, scale()
		bigText.Text, bigText.TextColor3, bigIcon.Image, big.Visible = text, color, icon, true
		if SettingsLogic.get("reducedMotion") then
			bigScale.Scale = s
		else
			bigScale.Scale = s * 0.4
			TweenService:Create(bigScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = s }):Play()
		end
		task.delay(1.3, function()
			if token == bigToken then
				big.Visible = false
			end
		end)
	end

	-- The Merge Streak: five pips in an arc above the board, the time left as a bar below them. Shown from the second quick merge on.
	local PIPS, STEP, PIP = 5, 44, 28
	local meter = UiKit.make("Frame", {
		Name = "Streak",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(PIPS * STEP, 70),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	local meterScale = UiKit.make("UIScale", {}, meter)
	local function round(o, parent: Instance)
		o.BorderSizePixel = 0
		local frame = UiKit.make("Frame", o, parent)
		UiKit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, frame)
		return frame
	end
	local pips = {}
	for i = 1, PIPS do
		local off = i - (PIPS + 1) / 2
		local pip = round({
			Name = "Pip" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((i - 0.5) * STEP, 18 + 3 * off * off),
			Size = UDim2.fromOffset(PIP, PIP),
			ZIndex = 2,
		}, meter)
		UiKit.make("UIStroke", { Thickness = 3 }, pip)
		pips[i] = pip
	end
	local track = round({
		Name = "Time",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 50),
		Size = UDim2.new(1, -40, 0, 8),
		BackgroundColor3 = INK,
	}, meter)
	local left = round({ Name = "Left", BackgroundColor3 = PINK, Size = UDim2.fromScale(1, 1) }, track)
	local lit, streakEnds, streakFor, blasts = 0, 0, 1, nil :: number?
	local function paintPips(n: number)
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= n then VIOLET else INK
			pip.UIStroke.Color = if i <= n then UiKit.WHITE else Color3.fromRGB(70, 72, 96)
		end
	end
	local function onScreen(at: Vector3): UDim2
		local p = workspace.CurrentCamera:WorldToViewportPoint(at)
		return UDim2.fromOffset(p.X, p.Y)
	end
	-- A short streak of light from the merged die to the pip it lights.
	local function spark(cell: number, n: number)
		if SettingsLogic.get("reducedMotion") then
			return
		end
		local from, s = onScreen(BoardView.Spot(cell)), meterScale.Scale
		local pip = pips[n]
		local to = meter.Position
			+ UDim2.fromOffset(
				(pip.Position.X.Offset - PIPS * STEP / 2) * s,
				(pip.Position.Y.Offset - meter.Size.Y.Offset / 2) * s
			)
		for i = 0, 5 do
			local dot = round({
				Name = "Spark",
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = if i == 0 then UiKit.WHITE else PINK,
				BackgroundTransparency = i * 0.14,
				Position = from,
				Size = UDim2.fromOffset((16 - 2 * i) * s, (16 - 2 * i) * s),
			}, gui)
			local info = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, i * 0.018)
			TweenService:Create(dot, info, { Position = to }):Play()
			task.delay(0.26 + i * 0.018, dot.Destroy, dot)
		end
		pip.Size = UDim2.fromOffset(PIP * 1.6, PIP * 1.6)
		TweenService:Create(pip, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(PIP, PIP) })
			:Play()
	end
	local function onStreak(view: any)
		if not view then
			lit, blasts = 0, 0
			return
		end
		if blasts and view.Blasts > blasts then
			lit, streakEnds = PIPS, os.clock() + 0.35 -- all five for a moment, then the throw takes them
			streakFor = 0.35
			task.delay(streakFor, shout, "MERGE STREAK!", PINK, SharedSprites.Ability.Merge) -- when the pips have left its place
			local board = BoardView.Spot(8)
			local at = EnemyView.FrontSpot() or board - Vector3.zAxis * 24
			local still = SettingsLogic.get("reducedMotion") == true
			if still then
				GameFeedbackAudio.PlayUntil("MergeStreak", 1.324) -- no flight: from the hit on
			else
				GameFeedbackAudio.Play("MergeStreak", "sfxVolume")
			end
			task.delay(StreakFx.Play(board, at, still), function()
				Feel.Shake(0.5)
				Feel.Vignette(PINK, 0.4, 60, 120, 500)
				if not SettingsLogic.get("reducedMotion") then
					EnemyView.Toss()
				end
			end)
			paintPips(lit)
		elseif view.N ~= lit and not (view.N == 0 and os.clock() < streakEnds) then
			local more = view.N > lit
			lit = view.N
			paintPips(lit)
			if more and lit >= 2 and view.Cell then
				spark(view.Cell, lit)
			end
		end
		blasts = view.Blasts
		if view.N > 0 then
			streakFor = view.Window / MatchClock.Mult()
			streakEnds = os.clock() + view.Left / MatchClock.Mult()
		end
	end
	local function drawStreak()
		local now = os.clock()
		meter.Visible = lit >= 2 and now < streakEnds
		if meter.Visible then
			meterScale.Scale = scale()
			meter.Position = onScreen(BoardView.Spot(3) + Vector3.new(0, 6, -5))
			left.Size = UDim2.fromScale(math.clamp((streakEnds - now) / streakFor, 0, 1), 1)
		end
	end

	local state = {}
	local input = { Now = 0, Front = 0, Lives = 0 }
	local duos: number?, mateUntil, playingAt = nil, 0, nil
	local pulseAt = 0

	NetClient.State:Connect(function(snap)
		local playing = type(snap) == "table" and snap.Phase == "Playing" and not snap.Watching
		if not playing then
			duos, playingAt, mateUntil = nil, nil, 0
			lit, blasts = 0, nil
			return
		end
		playingAt = playingAt or os.clock()
		input.Lives = snap.Lives or 0
		input.Calm = snap.RunKind == "Story"
		input.Pair = OnboardingSteps.HasPair(snap)
		input.Ult = OnboardingSteps.Castable(snap)
		onStreak(snap.Streak)
		local duo = snap.Duo
		if not duo then
			return
		end
		if not duo.Mate then
			mateUntil = 0
		elseif mateUntil == 0 then
			mateUntil = os.clock() + MATE_SECONDS
			GameFeedbackAudio.Play("DuoReady", "sfxVolume")
		end
		if duos and duo.N > duos then
			shout("DUO MERGE!", GOLD, ICON.Duo)
			Feel.Vignette(GOLD, 0.45, 60, 150, 700)
			local a, b = BoardView.DuoSpots(duo.Cells)
			DuoMergeFx.Play(a, b, SettingsLogic.get("reducedMotion"))
			Feel.Shake(0.45)
			GameFeedbackAudio.Play("DuoMerge", "sfxVolume")
		end
		duos = duo.N
	end)

	RunService.Heartbeat:Connect(function()
		drawStreak()
		local snap = NetClient.Last
		if not playingAt or not snap or snap.Phase ~= "Playing" then
			if state.since or call.Visible then
				table.clear(state)
				call.Visible = false
				BoardView.SetGuide(false, "Tense")
			end
			return
		end
		local now = os.clock()
		input.Now = now
		input.Front = EnemyView.Front(if snap.Mode == "Duel" then snap.Seat else nil)
		input.Mate = now < mateUntil
		local view = TenseLogic.Step(state, input)
		if view.Event == "Close" then
			shout("CLOSE CALL!", GREEN, ICON.CloseCall)
			GameFeedbackAudio.Play("CloseCall", "sfxVolume")
		elseif view.Event == "Danger" then
			pulseAt = 0
			GameFeedbackAudio.Play("DangerAlert", "sfxVolume")
		end
		if view.Level > 0 and now >= pulseAt then
			local every = PULSE[view.Level]
			pulseAt = now + every
			Feel.Vignette(RED, 0.25 + 0.2 * view.Level, 120, 80, every * 700)
		end
		local text, tone = view.Text, view.Tone
		local age = now - playingAt
		if not text and duos == 0 and age >= TIP_AT and age < TIP_AT + TIP_FOR then
			text, tone = "MERGE TOGETHER FOR A DUO MERGE!", "Duo"
		end
		call.Visible = text ~= nil
		if text then
			callText.Text, callText.TextColor3, callText.UIStroke.Color = text, TONES[tone][1], TONES[tone][2]
			callIcon.Image = TONES[tone][3]
			local beat = if SettingsLogic.get("reducedMotion") then 0 else math.abs(math.sin(now * 5)) * 0.08
			callScale.Scale = scale() * (1 + beat)
		end
		BoardView.SetGuide(view.Guide, "Tense")
	end)
end

return TenseMoments
