--!strict
-- Held-weapon pose player (route 2 of Assets/Models/Weapons/_research/KNOWLEDGE.md). Every R6 character whose server-set
-- attribute WeaponId names a weapon (own and other players') holds it: the baked idle clip writes Motor6D.Transform on
-- RootJoint / Neck / Right Shoulder / Left Shoulder (and the weapon's own WeaponGrip) in RunService.PreSimulation, after the
-- Animator, so the stock Animate legs keep walking. A click or a tap on the world (not on a GUI, not on a die in a run) swings:
-- the attack clip is blended over the idle hold, never mid-swing, at most once per Weapons.Cooldown. The own swing is sent to
-- the server (remote WeaponSwing), which validates the cooldown and bumps the character attribute WeaponSwing; other clients
-- play the swing when they see that counter change. R15 characters only hold the weapon (no custom clips).
-- Nothing runs per frame while no tracked character holds a weapon: the PreSimulation connection exists only then, and the
-- input connections only while the local character is tracked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Weapons = require(ReplicatedStorage.Shared.Weapons)
local WeaponPlayer = require(ReplicatedStorage.Shared.WeaponPlayer)
local WeaponSounds = require(ReplicatedStorage.Shared.WeaponSounds)
local MatchClock = require(script.Parent.MatchClock)
local BoardView = require(script.Parent.BoardView)
local NetClient = require(script.Parent.NetClient)
local SettingsLogic = require(script.Parent.Settings.SettingsLogic)

local WeaponController = {}

-- The 2x room speed only applies while a match is running: in the lobby a swing runs at normal speed.
local function speedMult(): number
	local snap = NetClient.Last
	return if snap and snap.Phase == "Playing" then MatchClock.Mult() else 1
end

local ATTR = "WeaponId"
local SWING = "WeaponSwing"
local HELD = "HeldWeapon"
local HIT = "WeaponHit" -- server counter: a swing connected (bat_hit plays when it changes)
local GRIP = "Grip" -- the clip channel that drives the weapon's own Motor6D "WeaponGrip"

type Track = {
	character: Model,
	humanoid: Humanoid,
	id: string,
	fps: number,
	cooldown: number,
	idle: WeaponPlayer.Clip,
	attack: WeaponPlayer.Clip,
	attackSeconds: number,
	motors: { [string]: Motor6D },
	grip: Motor6D?,
	since: number?, -- when the idle hold began (nil while the weapon model is missing)
	swingAt: number?,
	swingMult: number, -- room speed when the current swing started (the whole swing plays at it)
	lastStart: number?,
	seen: number, -- last WeaponSwing counter value played
	hitSeen: number, -- last WeaponHit counter value played
	swingSound: Sound?, -- cached positional sounds on the character root, made with the track
	hitSound: Sound?,
	own: boolean,
	died: RBXScriptConnection,
}

local tracks: { [Model]: Track } = {}
local watchers: { [Model]: { RBXScriptConnection } } = {}
local clipCache: { [string]: { idle: WeaponPlayer.Clip, attack: WeaponPlayer.Clip }? | false } = {}
local stepConn: RBXScriptConnection? = nil
local inputConns: { RBXScriptConnection } = {}
local ownCount = 0
local pressed: { [InputObject]: { pos: Vector3, at: number, skip: boolean } } = {}

local function clipsOf(id: string)
	local hit = clipCache[id]
	if hit == nil then
		hit = false
		local data = Weapons.ById[id]
		local folder = ReplicatedStorage.Shared:FindFirstChild("WeaponAnims")
		local module = if folder then folder:FindFirstChild(id .. "_Anim") else nil
		if data and module and module:IsA("ModuleScript") then
			local ok, raw = pcall(require, module)
			if ok then
				local idle, attack = WeaponPlayer.Resolve(raw, data.IdleClip, data.AttackClip)
				if idle and attack then
					hit = { idle = idle, attack = attack }
				end
			end
		end
		clipCache[id] = hit
	end
	return if hit then hit else nil
end

local function cf(...: number): CFrame
	local px, py, pz, qx, qy, qz, qw = ...
	return CFrame.new(px, py, pz, qx, qy, qz, qw)
end

local function step()
	local now = os.clock()
	for character, track in tracks do
		local held = character:FindFirstChild(HELD)
		if held == nil then
			track.since = nil -- the model is not built (or was removed): hold nothing, fade in when it appears
			continue
		end
		local since = track.since or now
		track.since = since
		local fade = WeaponPlayer.FadeIn(now - since)
		local grip = track.grip
		if grip == nil or grip.Parent == nil then
			grip = held:FindFirstChild("WeaponGrip", true) :: Motor6D?
			track.grip = grip
		end
		local aw: number? = nil
		local swingAt = track.swingAt
		if swingAt then
			aw = WeaponPlayer.Weight(track.attackSeconds, (now - swingAt) * track.swingMult)
			if aw == nil then
				track.swingAt = nil
			end
		end
		local idleFrame = (now - since) * track.fps
		for name, data in track.idle.Joints do
			local motor = if name == GRIP then grip else track.motors[name]
			if motor then
				local pose = cf(WeaponPlayer.Sample(data, track.idle.Frames, true, idleFrame))
				local attackData = if aw and swingAt then track.attack.Joints[name] else nil
				if attackData and aw and swingAt then
					local frame = (now - swingAt) * track.fps * track.swingMult
					pose = pose:Lerp(cf(WeaponPlayer.Sample(attackData, track.attack.Frames, false, frame)), aw)
				end
				motor.Transform = if fade >= 1 then pose else motor.Transform:Lerp(pose, fade)
			end
		end
	end
end

type Cue = { Id: number, Volume: number, RollOffMaxDistance: number }

local function makeSound(root: Instance, name: string, cue: Cue): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. cue.Id
	sound.RollOffMinDistance = 60 -- the run camera hangs ~46 studs above: inside this the sound is not attenuated
	sound.RollOffMaxDistance = cue.RollOffMaxDistance
	sound.Parent = root
	return sound
end

local function playSound(sound: Sound?, cue: Cue)
	local volume = SettingsLogic.get("masterVolume") * SettingsLogic.get("sfxVolume") / 10000
	if sound and sound.Parent and volume > 0 then
		sound.Volume = cue.Volume * volume
		sound.PlaybackSpeed = WeaponSounds.Pitch(math.random())
		sound.TimePosition = 0
		sound:Play()
	end
end

local function startSwing(track: Track, now: number)
	local mult = speedMult()
	track.swingAt = now
	track.swingMult = mult
	track.lastStart = now
	-- the whoosh is timed to the sweep, not the click: delayed by WeaponSounds.SwingDelay (the sound is checked again when it fires)
	local sound = track.swingSound
	task.delay(WeaponPlayer.ScaledSeconds(WeaponSounds.SwingDelay, mult), playSound, sound, WeaponSounds.Swing)
end

local function trySwing()
	local character = Players.LocalPlayer.Character
	local track = if character then tracks[character] else nil
	if track == nil or track.humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	local mult = speedMult()
	if
		not WeaponPlayer.CanSwing(
			now,
			track.lastStart,
			WeaponPlayer.ScaledSeconds(track.cooldown, mult),
			WeaponPlayer.ScaledSeconds(track.attackSeconds, mult)
		)
	then
		return
	end
	startSwing(track, now)
	task.spawn(NetClient.Request, "WeaponSwing")
end

local function onBegan(input: InputObject, processed: boolean)
	local kind = input.UserInputType
	if processed or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) then
		return
	end
	local press = { pos = input.Position, at = os.clock(), skip = false, held = false }
	pressed[input] = press
	task.defer(function() -- after BoardView's own handler of this event has run
		if pressed[input] ~= press then
			return
		end
		press.skip = BoardView.IsDragging() -- the press picked up a die: not a swing
		if kind == Enum.UserInputType.MouseButton1 and not press.skip then
			trySwing()
			press.held = true -- holding the button keeps swinging (heldStep)
		end
	end)
end

-- A touch swings when it ends as a tap, so camera drags and thumbstick touches do not.
local function onEnded(input: InputObject)
	local press = pressed[input]
	pressed[input] = nil
	if press and input.UserInputType == Enum.UserInputType.Touch and not press.skip and not press.held then
		local d = input.Position - press.pos
		if WeaponPlayer.IsTap(d.X, d.Y, os.clock() - press.at) then
			trySwing()
		end
	end
end

-- Holding the mouse button, or a finger that stays put, swings again each time the cooldown allows.
local HOLD_DELAY = 0.25 -- seconds before a held touch counts as a hold, not a tap
local HOLD_SLOP = 12 -- pixels a held finger may drift
local function heldStep()
	for input, press in pressed do
		if press.skip then
			continue
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if press.held then
				trySwing()
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			if (input.Position - press.pos).Magnitude > HOLD_SLOP then
				press.skip = true -- a drag: the camera, not a swing
			elseif os.clock() - press.at >= HOLD_DELAY then
				press.held = true
				trySwing()
			end
		end
	end
end

local function connectInput()
	table.insert(inputConns, RunService.Heartbeat:Connect(heldStep))
	table.insert(inputConns, UserInputService.InputBegan:Connect(onBegan))
	table.insert(inputConns, UserInputService.InputEnded:Connect(onEnded))
end

local function untrack(character: Model)
	local track = tracks[character]
	if track == nil then
		return
	end
	tracks[character] = nil
	track.died:Disconnect()
	if track.swingSound then
		track.swingSound:Destroy()
	end
	if track.hitSound then
		track.hitSound:Destroy()
	end
	for _, motor in track.motors do
		motor.Transform = CFrame.identity -- the Animator rewrites the keyed joints next frame; the rest return to rest
	end
	if track.grip then
		track.grip.Transform = CFrame.identity
	end
	if track.own then
		ownCount -= 1
		if ownCount <= 0 then
			ownCount = 0
			for _, conn in inputConns do
				conn:Disconnect()
			end
			table.clear(inputConns)
			table.clear(pressed)
		end
	end
	if next(tracks) == nil and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function refresh(character: Model)
	local id = character:GetAttribute(ATTR)
	local data = if type(id) == "string" then Weapons.ById[id] else nil
	local old = tracks[character]
	if old and old.id == id then
		return
	end
	untrack(character)
	if data == nil or watchers[character] == nil then
		return
	end
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid == nil or not humanoid:IsA("Humanoid") or humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		return -- R15 holds the weapon without custom clips
	end
	character:WaitForChild("Torso", 10)
	local clips = clipsOf(id :: string)
	if clips == nil or watchers[character] == nil or character:GetAttribute(ATTR) ~= id or tracks[character] then
		return
	end
	local motors: { [string]: Motor6D } = {}
	for name in clips.idle.Joints do
		local motor = if name == GRIP then nil else character:FindFirstChild(name, true)
		if motor and motor:IsA("Motor6D") then
			motors[name] = motor
		end
	end
	local player = Players:GetPlayerFromCharacter(character)
	local own = player == Players.LocalPlayer
	local counter = character:GetAttribute(SWING)
	local hitCounter = character:GetAttribute(HIT)
	local root = character:FindFirstChild("HumanoidRootPart")
	tracks[character] = {
		character = character,
		humanoid = humanoid,
		id = id :: string,
		fps = data.Fps,
		cooldown = data.Cooldown,
		idle = clips.idle,
		attack = clips.attack,
		attackSeconds = WeaponPlayer.Seconds(clips.attack, data.Fps),
		motors = motors,
		grip = nil,
		since = nil,
		swingAt = nil,
		swingMult = 1,
		lastStart = nil,
		seen = if type(counter) == "number" then counter else 0,
		hitSeen = if type(hitCounter) == "number" then hitCounter else 0,
		swingSound = if root then makeSound(root, "WeaponSwingSound", WeaponSounds.Swing) else nil,
		hitSound = if root then makeSound(root, "WeaponHitSound", WeaponSounds.Hit) else nil,
		own = own,
		died = humanoid.Died:Connect(function()
			untrack(character)
		end),
	}
	if own then
		ownCount += 1
		if ownCount == 1 then
			connectInput()
		end
	end
	if stepConn == nil then
		stepConn = RunService.PreSimulation:Connect(step)
	end
end

local function onRemoteSwing(character: Model)
	local track = tracks[character]
	local counter = character:GetAttribute(SWING)
	if track == nil or type(counter) ~= "number" or counter == track.seen then
		return
	end
	track.seen = counter
	local now = os.clock()
	if
		not track.own
		and WeaponPlayer.CanSwing(
			now,
			track.lastStart,
			0,
			WeaponPlayer.ScaledSeconds(track.attackSeconds, speedMult())
		)
	then
		startSwing(track, now) -- the owner already played its own swing locally
	end
end

local function onRemoteHit(character: Model)
	local track = tracks[character]
	local counter = character:GetAttribute(HIT)
	if track == nil or not WeaponSounds.Changed(track.hitSeen, counter) then
		return
	end
	track.hitSeen = counter
	playSound(track.hitSound, WeaponSounds.Hit)
end

local function unbind(character: Model)
	local conns = watchers[character]
	watchers[character] = nil
	untrack(character)
	if conns then
		for _, conn in conns do
			conn:Disconnect()
		end
	end
end

local function bind(character: Model)
	if watchers[character] then
		return
	end
	watchers[character] = {
		character:GetAttributeChangedSignal(ATTR):Connect(function()
			task.spawn(refresh, character)
		end),
		character:GetAttributeChangedSignal(SWING):Connect(function()
			onRemoteSwing(character)
		end),
		character:GetAttributeChangedSignal(HIT):Connect(function()
			onRemoteHit(character)
		end),
		character.Destroying:Connect(function()
			unbind(character)
		end),
	}
	task.spawn(refresh, character)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(bind)
	if player.Character then
		bind(player.Character)
	end
end

function WeaponController.Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then
			unbind(player.Character)
		end
	end)
end

return WeaponController
