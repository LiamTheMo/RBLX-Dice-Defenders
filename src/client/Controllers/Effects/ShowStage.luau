-- A private black stage, above the world, for the short menu shows (rare trait reveals, die evolutions). Client-only.
--   ShowStage.Play(name, seconds, build, opts?) -> played   yields until the show is over; never errors, always puts everything back
--       build(stage) -> step(t, dt)     builds the set while the screen goes black; step runs every frame, t = seconds from the start
--       opts = { black = 0.55, skipAfter = seconds?, score = key?, origin = CFrame? }   score starts at the first frame of the blackout
--         skipTo = seconds?, onSkip = fn?   a tap before skipTo jumps there instead of ending the show
--         scene = key?   paired effects track with the same scene clock as the score
--         clock = fn(t, dt) -> t?, seconds   for a show whose length is not known yet: may hold t, change its length, or end it at once (nil)
--         quiet = 0.12   seconds in which the sound fades at the end
--         enter = fn?, leave = fn?   run under the black, when the stage takes the camera and when it gives it back (own lighting)
--   stage.reduced, .folder (3D), .gui (2D, over it), .origin (CFrame, the middle of the set; the camera looks down -Z)
--   stage.at(time, fn)                       runs once at that time
--   stage.score(key)                         gives the show its one score late, when it is known what it shows: it joins at the current time
--   stage.sound(key)                         plays a variable layer owned by this show
--   stage.camera(from, to, fov, roll?)       studs from the origin
--   stage.shake(studs)                       a jolt that dies away (nothing with reduced motion)
--   stage.card(texture, colour, white?) -> card(pos, w, h, turn, alpha)      a glowing picture that always faces the camera
--   stage.emitter(texture, props, pos?, wide?) -> ParticleEmitter (starts disabled: :Emit(n) or .Enabled = true); wide = studs, or the size of the box it fills
--   stage.flash(colour, alpha, seconds)      a full-screen flash (nothing with reduced motion)
--   stage.text(props) -> TextLabel           house font, scaled to its box
--   stage.die(id, size, light) -> { model, anchor, idle(pos) }   a die as on the board; idle starts its own effect there
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local FovOffset = require(script.Parent.FovOffset)
local FxCore = require(script.Parent.FxCore)
local Feedback = require(script.Parent.GameFeedbackAudio)
local DiceVisuals = require(script.Parent.Parent.Dice.Visuals)
local DiceBodyAnim = require(script.Parent.Dice.DiceBodyAnim)
local DiceFx = require(script.Parent.Dice)
local RollMusicDuck = require(script.Parent.Parent.Roll.Cutscene.RollMusicDuck)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)
local UiKit = require(script.Parent.Parent.UiKit)

local make = UiKit.make
local TEX = FxCore.EMITTER_TEXTURES
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local ORIGIN = CFrame.new(0, 800, 0) -- out of sight of the lobby
local FADE_IN, FADE_OUT, BACK = 0.15, 0.25, 0.3 -- to black, to black at the end, back to the menu
local SKY = 160 -- studs from the camera to the black sheet

local ShowStage = {}
local playing = false

-- Fetch the pictures of a show before its first run (they would pop in late).
function ShowStage.Warm(textures: { string })
	task.spawn(function()
		local urls = {}
		for i, key in textures do
			urls[i] = TEX["FxTex_" .. key]
		end
		ContentProvider:PreloadAsync(urls)
	end)
end

local function run(name, seconds, build, opts, undo)
	local ORIGIN = opts.origin or ORIGIN
	Feedback.PrepareShow(opts.score, opts.scene)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local reduced = SettingsLogic.get("reducedMotion") == true
	local gui = make("ScreenGui", {
		Name = name,
		DisplayOrder = 1000,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui)
	table.insert(undo, function()
		gui:Destroy()
	end)
	local black = make("TextButton", { -- also sinks every tap while the show runs
		Name = "Black",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 100,
	}, gui)
	black:SetAttribute("CustomClickSound", true)
	black:SetAttribute("SilentHover", true)
	local folder = make("Folder", { Name = name }, workspace)
	table.insert(undo, function()
		folder:Destroy()
	end)
	local sheet = make("Part", {
		Name = "Dark",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = BLACK,
		Size = Vector3.new(700, 700, 1),
		CFrame = ORIGIN * CFrame.new(0, 0, -SKY),
	}, folder)
	local host = make("Part", {
		Name = "Host",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one,
		CFrame = ORIGIN,
	}, folder)

	local ended = false
	local function stop()
		ended = true
	end
	for _, signal in { GuiService.MenuOpened, player.CharacterAdded } do
		local c = signal:Connect(stop)
		table.insert(undo, function()
			c:Disconnect()
		end)
	end

	local stage = { reduced = reduced, folder = folder, gui = gui, origin = ORIGIN }
	local score, scene = opts.score, opts.scene
	local quiet = opts.quiet or 0.12 -- seconds in which the sound fades at the end
	local function stopAudio()
		score, scene = nil, nil
		Feedback.StopShow(stage)
	end
	local function syncTracks(t)
		-- Retry only the missing stem on cold loads. Both run at natural pitch.
		if score and Feedback.PlayShow(stage, score, t) then
			score = nil
		end
		if scene and Feedback.PlayShow(stage, scene, t) then
			scene = nil
		end
	end
	table.insert(undo, stopAudio)
	function stage.score(key: string)
		score = key
	end
	function stage.sound(key: string)
		Feedback.PlayShow(stage, key)
	end
	local events, nextEvent, jolt, view = {}, 1, 0, { Vector3.new(0, 0, 16), Vector3.zero, 50, 0 }
	function stage.at(time: number, fn)
		local i = #events
		while i >= nextEvent and events[i][1] > time do
			i -= 1
		end
		table.insert(events, i + 1, { time, fn }) -- in order, also while the show runs
	end
	function stage.camera(from: Vector3, to: Vector3, fov: number, roll: number?)
		view = { from, to, fov, roll or 0 }
	end
	function stage.shake(studs: number)
		jolt = if reduced then 0 else math.max(jolt, studs)
	end
	function stage.card(texture: string, colour: Color3, white: number?)
		local a, b = make("Attachment", {}, host), make("Attachment", {}, host)
		local beam = make("Beam", {
			Attachment0 = a,
			Attachment1 = b,
			Texture = TEX["FxTex_" .. texture] or texture,
			TextureMode = Enum.TextureMode.Stretch,
			TextureSpeed = 0,
			FaceCamera = true,
			LightEmission = 1,
			LightInfluence = 0,
			Segments = 8, -- fewer shows a crease where the card is seen at an angle
			Transparency = NumberSequence.new(1),
			Color = ColorSequence.new(colour:Lerp(WHITE, white or 0)),
		}, host)
		local ready = TEX["FxTex_" .. texture] ~= nil -- Warm fetched those
		if not ready then
			task.spawn(function()
				ContentProvider:PreloadAsync({ beam }) -- an icon not fetched yet would draw as a white square
				ready = true
			end)
		end
		return function(pos: Vector3, w: number, h: number, turn: number, alpha: number)
			beam.Enabled = ready and alpha > 0.004 and w > 0 and h > 0
			if beam.Enabled then
				local arm = Vector3.new(math.sin(turn), math.cos(turn), 0) * h / 2
				a.Position, b.Position = pos + arm, pos - arm
				beam.Width0, beam.Width1 = w, w
				beam.Transparency = NumberSequence.new(1 - math.min(alpha, 1))
			end
		end,
			beam
	end
	function stage.emitter(texture: string, props, pos: Vector3?, wide: (number | Vector3)?)
		local e = make(
			"ParticleEmitter",
			{ Texture = TEX["FxTex_" .. texture], LightEmission = 1, LightInfluence = 0, Enabled = false }
		)
		for k, v in props do
			e[k] = v
		end
		e.Parent = if wide
			then make("Part", { -- emits all along a bar this wide, not from one point
				Name = "Bar",
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				Transparency = 1,
				Size = if type(wide) == "number" then Vector3.new(wide, 0.2, 4) else wide,
				CFrame = ORIGIN * CFrame.new(pos or Vector3.zero),
			}, folder)
			else make("Attachment", { Position = pos or Vector3.zero }, host)
		return e
	end
	function stage.flash(colour: Color3, alpha: number, time: number)
		if reduced then
			return
		end
		local f = make("Frame", {
			Name = "Flash",
			BackgroundColor3 = colour,
			BackgroundTransparency = 1 - alpha,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 50,
		}, gui)
		TweenService:Create(f, TweenInfo.new(time, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end
	function stage.text(props)
		local label = make("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Font = Enum.Font.FredokaOne,
			TextColor3 = WHITE,
			TextScaled = true,
			ZIndex = 20,
		}, gui)
		for k, v in props do
			label[k] = v
		end
		make("UIStroke", { Thickness = 3, Color = BLACK, LineJoinMode = Enum.LineJoinMode.Round }, label)
		return label
	end

	function stage.die(id: string, size: number, light: Color3)
		local model = make("Model", { Name = "Die" }, folder)
		local anchor = make("Part", {
			Name = "Anchor",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
			Size = Vector3.one * size,
			CFrame = ORIGIN,
		}, model)
		model.PrimaryPart = anchor
		model.DescendantAdded:Connect(function(p)
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			end
		end)
		DiceVisuals.Apply(anchor, id, 1, light)
		local stopIdle = nil
		anchor.Destroying:Once(function()
			if stopIdle then
				pcall(stopIdle, "destroy")
				pcall(DiceFx.Forget, name)
			end
			pcall(DiceBodyAnim.Detach, anchor)
		end)
		return {
			model = model,
			anchor = anchor,
			idle = function(pos: Vector3)
				if reduced then
					return
				end
				local ok, _, cancel = pcall(DiceFx.Play, id, "idle", {
					cf = ORIGIN * CFrame.new(pos),
					dieSize = size,
					anchor = anchor,
					follow = function()
						return if anchor.Parent then CFrame.new(anchor.Position) else nil
					end,
					parent = folder,
					dieKey = name,
					context = "lobby",
					reducedMotion = false,
				})
				stopIdle = if ok then cancel else nil
			end,
		}
	end

	local step = build(stage)

	-- The menu and the camera change hands under the black, both ways.
	local cam, air = workspace.CurrentCamera, Lighting:FindFirstChildOfClass("Atmosphere")
	local onStage, giveBack = false, nil
	local function takeOver()
		onStage = true
		local saved = { cam.CameraType, cam.CameraSubject, cam.CFrame, FovOffset.Base(cam), air and air.Density }
		local hidden, core = {}, {}
		for _, g in playerGui:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and g ~= gui then
				table.insert(hidden, g)
				g.Enabled = false
			end
		end
		for _, kind in Enum.CoreGuiType:GetEnumItems() do
			if kind ~= Enum.CoreGuiType.All and StarterGui:GetCoreGuiEnabled(kind) then
				table.insert(core, kind)
				StarterGui:SetCoreGuiEnabled(kind, false)
			end
		end
		cam.CameraType = Enum.CameraType.Scriptable
		local pointer = UserInputService.MouseIconEnabled
		UserInputService.MouseIconEnabled = false
		if air then
			air.Density = 0 -- haze would grey the black sheet
		end
		if opts.enter then
			opts.enter()
		end
		function giveBack()
			giveBack, onStage = nil, false
			if opts.leave then
				opts.leave()
			end
			UserInputService.MouseIconEnabled = pointer
			for _, g in hidden do
				g.Enabled = true
			end
			for _, kind in core do
				StarterGui:SetCoreGuiEnabled(kind, true)
			end
			if air then
				air.Density = saved[5]
			end
			local char = player.Character
			cam.CameraType = saved[1]
			cam.CameraSubject = if saved[2] and saved[2].Parent
				then saved[2]
				else char and char:FindFirstChildOfClass("Humanoid")
			cam.CFrame, cam.FieldOfView = saved[3], saved[4]
		end
	end
	table.insert(undo, function()
		if giveBack then
			giveBack()
		end
	end)

	local blackUntil = opts.black or 0.55
	local t, clock = 0, 0
	-- Ramp down the current shot before seeking. Run the seek and its
	-- picture on the same render step. Never replay an imminent reveal.
	local skipAt, destination
	local skipFade = 0.085
	black.Activated:Connect(function()
		if skipAt or not opts.skipAfter or t < opts.skipAfter or t >= seconds - FADE_OUT then
			return
		end
		if opts.skipTo and t < opts.skipTo then
			if opts.skipTo - t < skipFade then
				return
			end
			destination = opts.skipTo
		else
			destination = seconds - FADE_OUT
		end
		skipAt = t
	end)
	-- The first RenderStepped delta includes work done before the score
	-- started, including cold model construction. Count only time on stage.
	local previous = os.clock()
	while not ended and t < seconds + BACK do
		-- On a cold load, enter at the current picture instead of replaying the intro.
		if t < seconds then
			syncTracks(t)
		end
		RunService.RenderStepped:Wait()
		if ended then
			break
		end
		local now = os.clock()
		local dt = now - previous
		previous = now
		clock += dt
		if opts.clock then
			t, seconds = opts.clock(t, dt)
			if t == nil then
				break
			end
		else
			t += dt
		end
		if skipAt and t >= skipAt + skipFade then
			stopAudio()
			t, skipAt = destination, nil
			while events[nextEvent] and events[nextEvent][1] < t do
				nextEvent += 1
			end
			if opts.onSkip then
				opts.onSkip()
			end
			if destination == opts.skipTo then
				score, scene = opts.score, opts.scene
				syncTracks(t)
			end
		elseif skipAt then
			Feedback.SetShowGain(stage, 0.5 + 0.5 * math.cos(math.pi * (t - skipAt) / skipFade))
		elseif t >= seconds - quiet and t < seconds then
			Feedback.SetShowGain(stage, (seconds - t) / quiet)
		end
		if t >= FADE_IN and not onStage and t < seconds then
			takeOver()
		elseif t >= seconds and onStage and giveBack then
			stopAudio()
			giveBack()
			folder:Destroy()
		end
		black.BackgroundTransparency = if t < FADE_IN
			then 1 - t / FADE_IN
			elseif t < blackUntil then 0
			elseif t < seconds - FADE_OUT then 1
			elseif t < seconds then (seconds - t) / FADE_OUT
			else math.min((t - seconds) / BACK, 1)
		if onStage then
			while events[nextEvent] and t >= events[nextEvent][1] do
				nextEvent += 1
				events[nextEvent - 1][2]()
			end
			step(t, dt)
			local off = Vector3.new(math.sin(clock * 71), math.sin(clock * 83 + 1), 0) * jolt
			jolt *= math.exp(-7 * dt)
			cam.CFrame = ORIGIN * CFrame.lookAt(view[1] + off, view[2] + off * 0.4) * CFrame.Angles(0, 0, view[4])
			cam.FieldOfView = view[3]
			cam.Focus = ORIGIN -- the engine only draws near the Focus, and the lobby camera keeps it on the character: the set stayed black on some devices
			sheet.CFrame = cam.CFrame * CFrame.new(0, 0, -SKY)
		end
	end
end

function ShowStage.Play(name: string, seconds: number, build, opts): boolean
	if playing then
		return false
	end
	playing = true
	local undo = {}
	RollMusicDuck.Duck(opts ~= nil and opts.scene ~= nil)
	local ok, err = pcall(run, name, seconds, build, opts or {}, undo)
	for i = #undo, 1, -1 do
		pcall(undo[i])
	end
	RollMusicDuck.Restore()
	playing = false
	if not ok then
		warn(`[{name}] {err}`)
	end
	return ok
end

return ShowStage
