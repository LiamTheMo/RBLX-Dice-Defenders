--!nonstrict
-- Dice VFX lab (Studio only, never shipped: tools\ is not in default.project.json). Plays any schema-2 die beat at the
-- game camera with slow-mo, scrubbing, layer solo / mute and the Full / Low / Reduced tiers. Drive it from execute_luau:
--
--   local m = Instance.new("ModuleScript"); m.Source = <this file's text>; m.Parent = game.ServerStorage
--   local Lab = require(m)
--   Lab.play("R01", "hit.normal")         -- die id, beat name (idle fire flight summon merge hit.normal|heavy|boss
--                                          --   ability[1] status.start|loop|stop), optional opts
--   Lab.setSpeed(0.25); Lab.setQuality("Low"); Lab.solo("hit_flash"); Lab.mute("hit_sparks", true)
--   Lab.setTime(120)                       -- pause + render ms 120 of mesh / beam / trail / clip layers (deterministic)
--   Lab.info()                             -- plain table: die, beat, tMs, durMs, quality, speed, paused, done, counters
--   Lab.stop()
--
-- Works in Play (client) and in Edit mode with the Rojo-synced client modules. execute_luau has its own module cache:
-- require the game modules through this lab (they resolve from StarterPlayerScripts.Client), do not copy them.
-- Particles cannot be scrubbed: emitters replay live at the lab speed (timeline, windows and ParticleEmitter.TimeScale
-- are scaled by the speed); setTime renders only the non-emitter layers. decal / light / badge / screen layers have no
-- builder yet and are listed in info().skipped.
-- Capture (video_capture, W-017): play, then poll info().done; for frame-exact stills pause with setTime(ms) per frame.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function clientRoot()
	local player = Players.LocalPlayer
	local scripts = player and player:FindFirstChild("PlayerScripts")
	local client = scripts and scripts:FindFirstChild("Client")
	return client or game:GetService("StarterPlayer").StarterPlayerScripts.Client
end

local Effects = clientRoot().Controllers.Effects
local Dice = require(Effects.Dice)
local Layers = require(Effects.Dice.Layers)
local Loop = require(Effects.Dice.Loop)
local Quality = require(Effects.Dice.Quality)
local Logic = require(Effects.Dice.DiceVfxLogic)
local Player = require(Effects.Dice.FxAnimPlayer)
local Fx = require(Effects.FxLib)

local Lab = { clips = {} } -- clips[clipKey] = dense clip (FxAnimLogic.Clip) for beats that name one

local S = {
	speed = 1,
	solo = nil,
	muted = {},
	quality = nil,
	run = nil, -- current run
}

local function cleanup()
	local r = S.run
	if r == nil then
		return
	end
	S.run = nil
	if r.conn then
		r.conn:Disconnect()
	end
	if r.cancel then
		r.cancel()
	end
	for _, s in r.simple do
		if s.rt then
			s.rt.release()
			s.rt = nil
		end
	end
	for _, h in r.clipHandles do
		h.Stop()
	end
end

local function filtered(beat)
	local layers = {}
	for _, l in beat.layers do
		if (S.solo == nil or l.id == S.solo) and not S.muted[l.id] then
			table.insert(layers, l)
		end
	end
	return { dur_ms = beat.dur_ms, clip = beat.clip, loop = beat.loop, layers = layers }
end

local function emitterSpeed(speed)
	for _, d in workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.TimeScale = speed
		end
	end
end

function Lab.setQuality(q) -- "Full" | "Low" | "Reduced" | nil (= device)
	S.quality = q
	Quality.override = q
end

function Lab.setSpeed(x)
	S.speed = math.clamp(x, 0.05, 4)
	Player.timeScale = S.speed
	emitterSpeed(S.speed)
end

function Lab.solo(id) -- layer id or nil; applies to the next play
	S.solo = id
end

function Lab.mute(id, on)
	S.muted[id] = if on == false then nil else true
end

function Lab.clearMutes()
	S.muted = {}
	S.solo = nil
end

local function findBeat(profile, name)
	for _, e in Logic.beatList(profile) do
		if e.name == name then
			return e.beat
		end
	end
	return nil
end

-- opts: cf (CFrame emission frame, default 26 studs ahead of the camera, 4 studs down), dieSize (default 4),
-- reducedMotion, from / to (Vector3 for beams), part (trail host), enemy, statusMs.
function Lab.play(dieId, beatName, opts)
	cleanup()
	opts = opts or {}
	local profile = Dice.profiles[dieId]
	assert(profile and profile.schema == 2, dieId .. " has no schema-2 profile")
	local full = findBeat(profile, beatName)
	assert(full, dieId .. " has no beat " .. beatName)
	local beat = filtered(full)
	local reduced = opts.reducedMotion == true
	local q, red = Quality.current(reduced)
	local cam = workspace.CurrentCamera
	local cf = opts.cf or (cam.CFrame * CFrame.new(0, -4, -26))
	local ctx = {
		cf = cf,
		groundCf = opts.groundCf,
		dieSize = opts.dieSize or 4,
		parent = workspace,
		reducedMotion = red,
		from = opts.from,
		to = opts.to,
		part = opts.part,
		enemy = opts.enemy,
		statusMs = opts.statusMs,
	}
	local k = ctx.dieSize / Layers.EDGE
	local phase, skipped = Logic.toPhase(beat, q, red)

	local run = {
		die = dieId,
		beat = beatName,
		q = q,
		t = 0,
		dur = beat.dur_ms,
		paused = false,
		simple = {},
		clipHandles = {},
		skipped = skipped,
		cancel = nil,
		done = false,
	}
	S.run = run

	-- clip-driven mesh layers go to the player, the rest to the builders / emitters
	local clip = beat.clip and Lab.clips[beat.clip]
	local tracks = {}
	for _, l in beat.layers do
		if clip and l.kind == "mesh" and l.clip_track and clip.Tracks[l.clip_track] and phase.layers[l.id] then
			tracks[l.clip_track] = {
				mesh = l.mesh,
				size = Vector3.new(l.size_studs[1], l.size_studs[2], l.size_studs[3]),
				color = Color3.fromHex(l.colors[1]),
			}
			phase.layers[l.id] = nil
			for i = #phase.timeline, 1, -1 do
				if phase.timeline[i].layer == l.id then
					table.remove(phase.timeline, i)
				end
			end
		end
	end
	if next(tracks) then
		local h = Player.Play(clip, cf, tracks, { dieScale = k, paused = true })
		if h then
			table.insert(run.clipHandles, h)
		end
	end

	-- emitters: one live Loop.run with times stretched by 1/speed (see header)
	local emitterPhase = { layers = {}, timeline = {} }
	for _, entry in phase.timeline do
		local layer = phase.layers[entry.layer]
		if layer.kind == "emitter" then
			local copy = table.clone(layer)
			if copy.window then
				copy.window = { copy.window[1] / S.speed, copy.window[2] / S.speed }
			end
			emitterPhase.layers[entry.layer] = copy
			table.insert(emitterPhase.timeline, { t = entry.t / S.speed, layer = entry.layer })
		else
			table.insert(
				run.simple,
				{ step = { t = entry.t, name = entry.layer, layer = layer }, rt = nil, started = false, done = false }
			)
		end
	end
	if #emitterPhase.timeline > 0 then
		run.cancel = Loop.run(emitterPhase, ctx, Layers.Host())
		task.defer(emitterSpeed, S.speed)
	end

	local function render(ms)
		local all = true
		for _, s in run.simple do
			if not s.done then
				if not s.started and ms >= s.step.t then
					s.started = true
					s.rt = Layers.build(s.step.layer, ctx, k, red)
					s.done = s.rt == nil
				end
				if s.rt and s.rt.step(ms - s.step.t) then
					s.rt.release()
					s.rt = nil
					s.done = true
				end
			end
			all = all and s.done
		end
		return all
	end
	run.render = render
	run.ctx, run.k, run.red = ctx, k, red

	run.conn = RunService.Heartbeat:Connect(function(dt)
		if run.paused then
			return
		end
		run.t += dt * 1000 * S.speed
		local simpleDone = render(run.t)
		for _, h in run.clipHandles do
			if not h.Done() then
				h.Seek(run.t / 1000)
			end
		end
		if run.t >= run.dur and simpleDone then
			run.done = true
		end
	end)
	return Lab.info()
end

-- Pause and render the non-emitter layers at beat time `ms` (rebuilds them from scratch: deterministic, any order).
function Lab.setTime(ms)
	local run = S.run
	assert(run, "play something first")
	run.paused = true
	run.t = ms
	for _, s in run.simple do
		if s.rt then
			s.rt.release()
		end
		s.rt, s.started, s.done = nil, false, false
	end
	run.render(ms)
	for _, h in run.clipHandles do
		h.Seek(ms / 1000)
	end
	return Lab.info()
end

function Lab.pause(on)
	if S.run then
		S.run.paused = on ~= false
	end
end

function Lab.stop()
	cleanup()
	Fx.Clear()
	Player.Clear()
end

function Lab.info()
	local r = S.run
	local stats = Fx.EmitterStats()
	return {
		die = r and r.die,
		beat = r and r.beat,
		tMs = r and r.t or 0,
		durMs = r and r.dur or 0,
		quality = r and r.q or S.quality or "device",
		speed = S.speed,
		paused = r and r.paused or false,
		done = r == nil or r.done,
		skipped = r and r.skipped or 0,
		solo = S.solo,
		emitters = { live = stats.live, total = stats.total, max = stats.max },
		fxLive = Fx.Live(),
		clips = r and #r.clipHandles or 0,
	}
end

return Lab
