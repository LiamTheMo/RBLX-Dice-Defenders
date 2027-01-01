-- Tap to hit: press a boss, or anything with a "Tap n/m" counter (what bosses leave behind, dice they lock), and the character dashes
-- over and punches it. Holding keeps punching. The server decides every hit (Match.Tap); the character attribute Punch replays the punch
-- of the other players in the same match.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Layout = require(ReplicatedStorage.Shared.Layout)
local TapConfig = require(ReplicatedStorage.Shared.TapConfig)
local BoardView = require(script.Parent.BoardView)
local DamageText = require(script.Parent.Effects.DamageText)
local EnemyView = require(script.Parent.EnemyView)
local Feedback = require(script.Parent.Effects.GameFeedbackAudio)
local RaidAudio = require(script.Parent.Effects.RaidAudio)
local FlashStepController = require(script.Parent.FlashStepController)
local Fx = require(script.Parent.Effects.FxLib)
local HitCounter = require(script.Parent.Effects.HitCounter)
local MatchClock = require(script.Parent.MatchClock)
local NetClient = require(script.Parent.NetClient)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)
local TapLogic = require(script.Parent.TapLogic)

local TapController = {}

local FASTEST = 0.1 -- real seconds between punches at most (NetClient sends no faster)
local STAND_OFF = 4 -- studs left between the body and what it hits
local DASH_FROM, WALK_FROM = 9, 2.5 -- studs to go: further is a dash, nearer a few steps, less only turns
local PUNCH = 0.26 -- seconds of the arm swing
local player = Players.LocalPlayer

type Target = { kind: string, id: number, position: Vector3, radius: number, damage: number? }

local lastTap, lastPunch = 0, 0
local queued: Target? = nil -- a click that came a moment too early: it lands as soon as it may
local presses: { [InputObject]: { at: number, from: Vector3, die: boolean, target: Target? } } = {}
local punches: { [Model]: { at: number, left: boolean } } = {}

local function targets(): { Target }
	local list: { Target } = {}
	local last = NetClient.Last
	if last == nil or last.Phase ~= "Playing" or last.Watching then
		return list
	end
	local arena, seat = last.Mode or last.PlayerCount, last.Seat or 1
	local own = if arena == "Duel" then math.sign(Layout.CellPosition(8, seat, arena).X - Layout.ORIGIN.X) else nil
	local function add(target: Target)
		if own == nil or math.sign(target.position.X - Layout.ORIGIN.X) == own then -- 1v1: only the own lane
			table.insert(list, target)
		end
	end
	EnemyView.EachBoss(function(e)
		local center, tall = e.part.Position, e.size * 1.2 * (e.base or 1)
		if e.rig then
			local frame, box = e.rig.model:GetBoundingBox()
			center, tall = frame.Position, math.clamp(box.Y, tall, tall * 1.8) -- his whole body, not every spark around it
		end
		add({
			kind = "Boss",
			id = e.id,
			position = center,
			radius = tall * 0.5,
			damage = e.maxHp * (if e.standsSince then TapConfig.RaidPct else TapConfig.BossPct),
		})
	end)
	HitCounter.Each(function(key, position)
		local kind, id = TapLogic.Parse(key, #(last.Board or {}))
		if kind and id then
			add({ kind = kind, id = id, position = position - Vector3.yAxis * 1.7, radius = 3 }) -- the counter floats over the thing
		end
	end)
	return list
end

local function pick(at: Vector3): Target?
	local camera = workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	local spots = {}
	local all = targets()
	local perStud = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView / 2)))
	for i, target in all do
		local p, seen = camera:WorldToViewportPoint(target.position)
		spots[i] = if seen then { X = p.X, Y = p.Y, R = target.radius * perStud / p.Z } else false
	end
	local i = TapLogic.Pick(spots, at.X + inset.X, at.Y + inset.Y)
	return if i then all[i] else nil
end

local function burst(position: Vector3)
	if SettingsLogic.get("reducedMotion") then
		return
	end
	local low = Fx.Tier(false) == "Low"
	for _, spec in
		{
			{
				n = 1,
				Texture = "FxTex_StarBurst",
				Size = { { 0, 1.5 }, { 0.4, 5 }, { 1, 5.5 } },
				Lifetime = 0.18,
				Rotation = { 0, 360 },
			},
			{
				n = if low then 5 else 10,
				Texture = "FxTex_Star4",
				Size = { { 0, 0.9 }, { 1, 0 } },
				Lifetime = { 0.2, 0.4 },
				Speed = { 12, 24 },
				SpreadAngle = 180,
				Drag = 4,
			},
		} :: { any }
	do
		local n = spec.n
		spec.n = nil
		spec.Color = { { 0, Color3.fromRGB(255, 250, 225) }, { 1, Color3.fromRGB(255, 190, 70) } }
		spec.Transparency = { { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }
		spec.LightEmission, spec.ZOffset = 0.6, 2
		local h = Fx.Emitter(CFrame.new(position), spec)
		if h then
			Fx.Emit(h, n)
			task.delay(0.5, Fx.ReleaseEmitter, h)
		end
	end
end

-- The arm swing, over the animator's pose (R6 arms turn about Z, R15 about X).
local function pose()
	for character, punch in punches do
		local t = (os.clock() - punch.at) / PUNCH
		if t > 1 or character.Parent == nil then
			punches[character] = nil
			continue
		end
		local reach = TapLogic.Swing(t)
		local side = if punch.left then -1 else 1
		local arm = character:FindFirstChild(if punch.left then "Left Shoulder" else "Right Shoulder", true)
		if arm and arm:IsA("Motor6D") then
			arm.Transform = arm.Transform:Lerp(
				CFrame.Angles(0, 0, side * math.pi / 2) * CFrame.new(-side * 0.5 * reach, 0, 0),
				reach
			)
			local body = character:FindFirstChild("RootJoint", true)
			if body and body:IsA("Motor6D") then
				body.Transform *= CFrame.Angles(0, 0, side * 0.45 * reach)
			end
		else
			arm = character:FindFirstChild(if punch.left then "LeftShoulder" else "RightShoulder", true)
			if arm and arm:IsA("Motor6D") then
				arm.Transform = arm.Transform:Lerp(CFrame.Angles(math.pi / 2, 0, 0), reach)
			end
		end
	end
end

local function swing(character: Model)
	punches[character] = { at = os.clock(), left = math.random() < 0.5 }
	Feedback.Play("PunchSwing", "sfxVolume")
end

local function contact()
	lastPunch = (lastPunch + 1) % 10
	Feedback.Play(if lastPunch == 0 then "PunchBig" else "PunchHit", "sfxVolume")
end

-- Gets the body beside the target and turned to it. Returns the seconds until it is there.
local function approach(position: Vector3): number
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) or humanoid.Health <= 0 then
		return 0
	end
	local last = NetClient.Last
	local bounds = Layout.BoundsFor(last and (last.Mode or last.PlayerCount))
	local x, z = TapLogic.Stand(root.Position, position, STAND_OFF, bounds, Layout.ORIGIN)
	local goal = Vector3.new(x, root.Position.Y, z)
	local way = (goal - root.Position).Magnitude
	if way > DASH_FROM and FlashStepController.DashTo(goal) then
		return 0.18
	end
	local look = Vector3.new(position.X, root.Position.Y, position.Z)
	if (look - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, look)
	end
	if way > WALK_FROM then
		humanoid:MoveTo(goal)
	end
	return 0
end

local function hit(target: Target)
	lastTap, queued = os.clock(), nil
	task.spawn(NetClient.Request, "Tap", target.kind, target.id)
	local wait = approach(target.position)
	task.delay(wait, function()
		local character = player.Character
		if character then
			swing(character)
		end
	end)
	-- TapLogic.Swing reaches full extension a quarter of the way through.
	task.delay(wait + PUNCH * 0.25, function()
		contact()
		burst(target.position)
		if target.damage then
			DamageText.Add(-target.id, target.position, target.damage, true) -- its own number, not summed into the dice's
		end
	end)
end

local function ready(): boolean
	return os.clock() - lastTap >= math.max(FASTEST, TapConfig.Cooldown / math.max(MatchClock.Mult(), 1))
end

local function tap(target: Target)
	if ready() then
		hit(target)
	else
		queued = target
	end
end

local function onBegan(input: InputObject, processed: boolean)
	local kind = input.UserInputType
	if processed or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) then
		return
	end
	local press = { at = os.clock(), from = input.Position, die = false, target = pick(input.Position) }
	if press.target == nil then
		return
	end
	presses[input] = press
	task.defer(function() -- after BoardView's own handler of this press
		press.die = BoardView.IsDragging() -- it also picked up a die: a tap only if it is let go where it began
		if not press.die and press.target then
			tap(press.target)
		end
	end)
end

local function onEnded(input: InputObject)
	local press = presses[input]
	presses[input] = nil
	if press and press.die and press.target and TapLogic.IsTap(press.from, input.Position, os.clock() - press.at) then
		tap(press.target)
	end
end

-- The queued click, else a held press: it punches as fast as the server allows, following the target.
local function held()
	if queued and ready() then
		hit(queued)
	end
	if next(presses) == nil or not ready() then
		return
	end
	for _, press in presses do
		local target = press.target
		if press.die or target == nil then
			continue
		end
		for _, now in targets() do
			if now.kind == target.kind and now.id == target.id then
				press.target = now
				hit(now)
				return
			end
		end
	end
end

local function watch(other: Player)
	local function bind(character: Model)
		character:GetAttributeChangedSignal("Punch"):Connect(function()
			if not TapLogic.SameMatch(player:GetAttribute("MatchPlot"), other:GetAttribute("MatchPlot")) then
				return -- his sound has no place in the world: it would be as loud in the lobby
			end
			swing(character)
			task.delay(PUNCH * 0.25, contact)
		end)
	end
	other.CharacterAdded:Connect(bind)
	if other.Character then
		bind(other.Character)
	end
end

function TapController.Start()
	NetClient.Enemies:Connect(function(batch)
		for _, record in batch.A or {} do
			RaidAudio.Event(record)
			if record.Ability == "Break" or (record.Info and record.Info.Broke) then
				EnemyView.EachBoss(function(e)
					if e.id == record.Id then
						burst(e.part.Position)
					end
				end)
			end
		end
	end)
	if not TapConfig.On then
		return
	end
	UserInputService.InputBegan:Connect(onBegan)
	UserInputService.InputEnded:Connect(onEnded)
	RunService.Heartbeat:Connect(held)
	RunService.PreSimulation:Connect(pose)
	Players.PlayerAdded:Connect(watch)
	for _, other in Players:GetPlayers() do
		if other ~= player then -- the own punch already played
			watch(other)
		end
	end
end

return TapController
