-- Draws the tense moments of a match (rules in TenseLogic): red screen edges, a pulsing call and the lit pair while an enemy is close to the
-- base, CLOSE CALL! when it is beaten back, and in Co-op the call to merge together and the DUO MERGE! hit. Reads State; sends nothing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BoardView = require(script.Parent.BoardView)
local DuoMergeFx = require(script.Parent.Effects.DuoMergeFx)
local EnemyView = require(script.Parent.EnemyView)
local Feel = require(script.Parent.Effects.Feel)
local GameFeedbackAudio = require(script.Parent.Effects.GameFeedbackAudio)
local HudLogic = require(script.Parent.HudLogic)
local NetClient = require(script.Parent.NetClient)
local OnboardingSteps = require(script.Parent.OnboardingSteps)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local SharedSprites = require(script.Parent.SharedSprites)
local TenseLogic = require(script.Parent.TenseLogic)
local UiKit = require(script.Parent.UiKit)

local RED, GOLD, GREEN = Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 214, 64), Color3.fromRGB(130, 255, 120)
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

	local state = {}
	local input = { Now = 0, Front = 0, Lives = 0 }
	local duos: number?, mateUntil, playingAt = nil, 0, nil
	local pulseAt = 0

	NetClient.State:Connect(function(snap)
		local playing = type(snap) == "table" and snap.Phase == "Playing"
		if not playing then
			duos, playingAt, mateUntil = nil, nil, 0
			return
		end
		playingAt = playingAt or os.clock()
		input.Lives = snap.Lives or 0
		input.Pair = OnboardingSteps.HasPair(snap)
		input.Ult = OnboardingSteps.Castable(snap)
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
