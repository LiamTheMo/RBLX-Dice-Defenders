--!strict
-- Game feel for boss abilities (docs/GAME_FEEL_BOSS_PLAYBOOK.md): trauma camera shake, FOV punch, hit stop and slow-mo on a
-- shared pausable effect clock, full-screen flash / vignette, pooled tween-only debris, cracks and dust. Client presentation
-- only: nothing here reads or changes server state, and a freeze or slow-mo is bounded (FeelLogic caps) and drains on real
-- time, so it can never stall gameplay. Every call is a no-op where the settings forbid it (screenShake, reducedMotion), so
-- abilities never check settings themselves. Pure rules (caps, decay, gates, limiter, layout) live in FeelLogic (specced).
-- One RenderStepped binding (after the game camera) is created on first use and kept; Feel.Clear() resets everything.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FeelLogic = require(script.Parent.FeelLogic)
local FxCore = require(script.Parent.FxCore)
local SettingsLogic = require(script.Parent.Parent.Settings.SettingsLogic)

local Feel = {}

Feel.Clock = FeelLogic.NewClock() -- shared effect clock; read-only for callers (use Now / Rate)

local STEP_NAME = "FeelStep"
local FLASH_GUI_ORDER = 10 -- above the HUD (7) and first-run hints (9), under level-up (12) and loading (900)
local DEBRIS_COLOR = Color3.fromRGB(118, 100, 86)

type Flash = { color: Color3, alpha: number, age: number, inS: number, holdS: number, outS: number }
type Block = { part: Part, born: number, slot: FeelLogic.Slot, base: Vector3, size: number, pop: number, hold: number }
type Crack = { part: Part, born: number, life: number }

local trauma, decay, freq, shakeDir, roll = 0, FeelLogic.DECAY, FeelLogic.FREQ, nil :: Vector3?, false
local punch: { delta: number, age: number, dur: number }? = nil
local flash: Flash? = nil
local vignette: Flash? = nil
local blocks: { Block } = {}
local cracks: { Crack } = {}
local freeBlocks: { Part } = {}
local freeCracks: { Part } = {}
local limiter = FeelLogic.NewLimiter()
local bound = false
local folder: Folder? = nil
local gui: ScreenGui? = nil
local flashFrame: Frame? = nil
local vignetteFrames: { Frame } = {}
local baseCf: CFrame? = nil
local lastCf: CFrame? = nil
local baseFov: number? = nil
local lastFov: number? = nil
local lastReal = os.clock() -- real time the loop last unbound
local realNow = 0 -- accumulated real (unscaled) dt, for the flash limiter

local function gate(): FeelLogic.Gate
	return FeelLogic.Gate(
		SettingsLogic.get("screenShake") == true,
		SettingsLogic.get("reducedMotion") == true,
		SettingsLogic.get("reduceFlashes") == true
	)
end

local function isPhone(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.MouseEnabled
end

local function fxFolder(): Folder
	local f = folder
	if f == nil or f.Parent == nil then
		f = Instance.new("Folder")
		f.Name = "FeelFx"
		f.Parent = workspace
		folder = f
		table.clear(freeBlocks) -- the old pool died with its folder
		table.clear(freeCracks)
		table.clear(blocks)
		table.clear(cracks)
	end
	return f :: Folder
end

-- Overlay -------------------------------------------------------------------------------------------------------

local function overlay(): ScreenGui?
	local g = gui
	if g and g.Parent then
		return g
	end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg == nil then
		return nil
	end
	g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.IgnoreGuiInset, g.DisplayOrder = "FeelFx", false, true, FLASH_GUI_ORDER
	local f = Instance.new("Frame")
	f.Name, f.Size, f.BackgroundTransparency, f.BorderSizePixel, f.Visible = "Flash", UDim2.fromScale(1, 1), 1, 0, false
	f.Parent = g
	flashFrame = f
	-- vignette = four edge strips fading inward (no image asset needed)
	table.clear(vignetteFrames)
	for _, edge in
		{
			{ UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0), 90 },
			{ UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.7), 270 },
			{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 },
			{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 },
		}
	do
		local v = Instance.new("Frame")
		v.Name, v.Size, v.Position, v.BorderSizePixel = "Edge", edge[1], edge[2], 0
		v.BackgroundTransparency, v.Visible = 1, false
		local grad = Instance.new("UIGradient")
		grad.Rotation = edge[3]
		grad.Transparency = NumberSequence.new(0, 1) -- opaque at the screen edge, clear inward
		grad.Parent = v
		v.Parent = g
		table.insert(vignetteFrames, v)
	end
	g.Parent = pg
	gui = g
	return g
end

local function flashAlphaNow(f: Flash): number
	if f.age < f.inS then
		return f.alpha * (f.age / math.max(f.inS, 1e-4))
	elseif f.age < f.inS + f.holdS then
		return f.alpha
	end
	local u = (f.age - f.inS - f.holdS) / math.max(f.outS, 1e-4)
	return f.alpha * (1 - u) * (1 - u) -- Quad Out fade
end

local function flashDone(f: Flash): boolean
	return f.age >= f.inS + f.holdS + f.outS
end

local function paintFlash()
	local f = flash
	local frame = flashFrame
	if frame then
		frame.Visible = f ~= nil
		if f then
			frame.BackgroundColor3 = f.color
			frame.BackgroundTransparency = 1 - flashAlphaNow(f)
		end
	end
	local v = vignette
	for _, edge in vignetteFrames do
		edge.Visible = v ~= nil
		if v then
			edge.BackgroundColor3 = v.color
			edge.BackgroundTransparency = 1 - flashAlphaNow(v)
		end
	end
end

-- Camera ---------------------------------------------------------------------------------------------------------

local function sameCf(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 1e-3 and a.LookVector:Dot(b.LookVector) > 0.99999
end

-- Apply the shake offset / FOV punch on top of whatever the game camera set this frame, without ever accumulating:
-- the base is re-read whenever the camera differs from what we wrote last frame.
local function applyCamera(cam: Camera, offset: CFrame?, fovDelta: number?)
	if offset then
		if lastCf == nil or baseCf == nil or not sameCf(cam.CFrame, lastCf) then
			baseCf = cam.CFrame
		end
		cam.CFrame = (baseCf :: CFrame) * offset
		lastCf = cam.CFrame
	elseif lastCf and baseCf then
		if sameCf(cam.CFrame, lastCf) then
			cam.CFrame = baseCf -- shake ended: hand the camera back exactly
		end
		lastCf, baseCf = nil, nil
	end
	if fovDelta then
		if lastFov == nil or baseFov == nil or math.abs(cam.FieldOfView - lastFov) > 1e-3 then
			baseFov = cam.FieldOfView
		end
		cam.FieldOfView = math.clamp((baseFov :: number) + fovDelta, 5, 120)
		lastFov = cam.FieldOfView
	elseif lastFov and baseFov then
		if math.abs(cam.FieldOfView - lastFov) <= 1e-3 then
			cam.FieldOfView = baseFov
		end
		lastFov, baseFov = nil, nil
	end
end

-- Debris / cracks -----------------------------------------------------------------------------------------------

local function newPart(): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Slate
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

local function parkBlock(b: Block)
	b.part.Parent = nil
	table.insert(freeBlocks, b.part)
end

local function parkCrack(c: Crack)
	c.part.Parent = nil
	table.insert(freeCracks, c.part)
end

local function placeBlock(b: Block, h: number)
	local up = b.size * 0.5 + (-b.size + b.size * 1.5 * h * b.pop)
	local s = b.slot
	b.part.CFrame = CFrame.new(b.base + Vector3.new(0, up, 0))
		* CFrame.Angles(math.rad(s.Yaw * 0.5), s.Angle, math.rad(s.Yaw))
end

-- Loop ---------------------------------------------------------------------------------------------------------

local function idle(): boolean
	return trauma <= 0
		and punch == nil
		and flash == nil
		and vignette == nil
		and #blocks == 0
		and #cracks == 0
		and Feel.Clock.Freeze <= 0
		and Feel.Clock.Slow <= 0
end

local function step(dt: number)
	realNow += dt
	local eff = FeelLogic.Step(Feel.Clock, dt)
	local now = Feel.Clock.Now

	-- camera: trauma shake + FOV punch
	local cam = workspace.CurrentCamera
	local g = gate()
	if trauma > 0 then
		trauma = FeelLogic.DecayTrauma(trauma, decay, eff)
	end
	local offset: CFrame? = nil
	if trauma > 0 and g.Shake and cam then
		local x, y, z, r = FeelLogic.Offset(
			trauma,
			now,
			freq,
			FeelLogic.AMP * g.ShakeScale,
			if roll then FeelLogic.ROLL else 0,
			shakeDir
		)
		offset = CFrame.new(x, y, z) * CFrame.Angles(0, 0, r)
	end
	local p = punch
	local fovDelta: number? = nil
	if p then
		p.age += eff
		if p.age >= p.dur then
			punch = nil
		elseif g.Punch then
			fovDelta = FeelLogic.PunchValue(p.delta, p.age / p.dur)
		end
	end
	if cam then
		applyCamera(cam, offset, fovDelta)
	end

	-- flashes run on real time (a hit stop must not hold a white screen)
	if flash or vignette then
		if flash then
			flash.age += dt
			if flashDone(flash) then
				flash = nil
			end
		end
		if vignette then
			vignette.age += dt
			if flashDone(vignette) then
				vignette = nil
			end
		end
		paintFlash()
	end

	-- debris and cracks on the effect clock (they freeze with hit stop)
	for i = #blocks, 1, -1 do
		local b = blocks[i]
		local h, alive = FeelLogic.DebrisHeight(now - b.born, b.slot.Delay, FeelLogic.POP_S, b.hold, FeelLogic.SINK_S)
		if alive then
			placeBlock(b, h)
		else
			parkBlock(b)
			table.remove(blocks, i)
		end
	end
	for i = #cracks, 1, -1 do
		local c = cracks[i]
		local u = (now - c.born) / c.life
		if u >= 1 then
			parkCrack(c)
			table.remove(cracks, i)
		else
			c.part.Transparency = if u < 0.08 then 1 - u / 0.08 * 0.35 else 0.65 + 0.35 * math.max(0, (u - 0.5) / 0.5)
		end
	end

	if idle() then
		RunService:UnbindFromRenderStep(STEP_NAME)
		bound, lastReal = false, os.clock()
		if cam then
			applyCamera(cam, nil, nil)
		end
	end
end

local function ensureBound()
	if bound then
		return
	end
	bound = true
	Feel.Clock.Now += os.clock() - lastReal -- the unbound stretch ran at real speed
	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
end

-- Public API ---------------------------------------------------------------------------------------------------

-- Seconds on the effect clock (frozen during hit stop, scaled during slow-mo). While nothing is active the loop is
-- unbound and the clock runs at real speed from the moment it unbound.
function Feel.Now(): number
	return if bound then Feel.Clock.Now else Feel.Clock.Now + (os.clock() - lastReal)
end

-- Speed of the effect clock: 1, the slow-mo scale, or 0 while frozen.
function Feel.Rate(): number
	return FeelLogic.Rate(Feel.Clock)
end

-- trauma 0..1 added (capped at 1); offset magnitude = trauma^2.
function Feel.Shake(traumaAdd: number, opts: { Decay: number?, Freq: number?, Dir: Vector3?, Roll: boolean? }?)
	local g = gate()
	if not g.Shake or type(traumaAdd) ~= "number" or traumaAdd ~= traumaAdd then
		return
	end
	trauma = FeelLogic.AddTrauma(trauma, traumaAdd)
	local o = opts or {}
	decay, freq, shakeDir, roll = o.Decay or FeelLogic.DECAY, o.Freq or FeelLogic.FREQ, o.Dir, o.Roll == true
	ensureBound()
end

-- Visual-only freeze of the effect clock, in 60 fps frames (capped at 300 ms).
function Feel.HitStop(frames: number)
	if not gate().HitStop or type(frames) ~= "number" or frames ~= frames then
		return
	end
	FeelLogic.Freeze(Feel.Clock, frames * FeelLogic.FRAME)
	ensureBound()
end

-- FOV punch: fovDelta degrees at once (negative zooms in), eased back over `ms` with Back Out.
function Feel.Punch(fovDelta: number, ms: number)
	if not gate().Punch or type(fovDelta) ~= "number" or type(ms) ~= "number" or ms <= 0 then
		return
	end
	local p = punch
	if p and math.abs(FeelLogic.PunchValue(p.delta, p.age / p.dur)) > math.abs(fovDelta) then
		return -- a bigger punch is still running
	end
	punch = { delta = fovDelta, age = 0, dur = math.min(ms, 2000) / 1000 }
	ensureBound()
end

-- Presentation-only time scale for the effect clock (and everything that follows Feel.Now / Feel.Rate); never the server.
function Feel.Slowmo(scale: number, ms: number)
	if not gate().Slowmo or type(scale) ~= "number" or type(ms) ~= "number" then
		return
	end
	FeelLogic.Slowmo(Feel.Clock, scale, ms / 1000)
	ensureBound()
end

local function startFlash(color: Color3, alpha: number, inMs: number, holdMs: number, outMs: number): Flash?
	if FxCore.switchedOff("FxNoFeel") then
		return nil
	end
	local g = gate()
	local a = FeelLogic.FlashAlpha(alpha, g)
	if a <= 0 or not FeelLogic.Allow(limiter, realNow) then
		return nil
	end
	if overlay() == nil then
		return nil
	end
	ensureBound()
	return {
		color = color,
		alpha = a,
		age = 0,
		inS = inMs / 1000,
		holdS = holdMs / 1000,
		outS = math.max(outMs, 1) / 1000,
	}
end

-- Full-screen colour flash: alpha now, Quad Out fade over `ms`. At most 3 per second game-wide; alpha <= 0.2 in reduced motion.
function Feel.Flash(color: Color3, alpha: number, ms: number)
	local f = startFlash(color, alpha, 0, 0, ms)
	if f then
		flash = f
		paintFlash()
	end
end

-- Screen-edge vignette: fades in, holds, fades out (counts against the same flash rate cap).
function Feel.Vignette(color: Color3, alpha: number, inMs: number, holdMs: number, outMs: number)
	local f = startFlash(color, alpha, inMs, holdMs, outMs)
	if f then
		vignette = f
		paintFlash()
	end
end

-- A ring (or two) of block parts popping out of the ground at worldCFrame's position: Back Out pop, hold, sink. Tween
-- only, pooled; at most 12 on desktop / 6 on phones, none in reduced motion.
function Feel.Debris(
	worldCFrame: CFrame,
	opts: {
		Count: number,
		Radius: number,
		Rings: number?,
		Height: number?,
		Color: Color3,
		Size: number?,
		Material: Enum.Material?,
		Pop: number?,
	}
)
	local g = gate()
	local reduced = not g.Debris
	local f = fxFolder()
	local free = FeelLogic.DebrisCap(isPhone()) - #blocks
	local n = FeelLogic.DebrisCount(opts.Count, isPhone(), reduced, free)
	if n <= 0 then
		return
	end
	local size = opts.Size or 1.2
	local base = worldCFrame.Position
	ensureBound()
	local born = Feel.Clock.Now
	for i, slot in FeelLogic.Layout(n, opts.Radius, opts.Rings) do
		local part = table.remove(freeBlocks) or newPart()
		local s = size * (0.8 + 0.1 * (i % 5))
		part.Size = Vector3.new(s, s * 0.9, s)
		part.Color = opts.Color
		part.Material = opts.Material or Enum.Material.Slate
		part.Transparency = 0
		local b: Block = {
			part = part,
			born = born,
			slot = slot,
			base = base + Vector3.new(math.cos(slot.Angle) * slot.Radius, 0, math.sin(slot.Angle) * slot.Radius),
			size = s,
			pop = if type(opts.Pop) == "number" then opts.Pop else 1,
			hold = 0.8 * (opts.Height or 1),
		}
		placeBlock(b, 0)
		part.Parent = f
		table.insert(blocks, b)
	end
end

-- Flat dark crack wedges radiating from worldCFrame's position, fading over `ms`. Static (kept in reduced motion).
function Feel.Crack(worldCFrame: CFrame, size: number, ms: number)
	local f = fxFolder()
	local n = math.min(FeelLogic.CrackCap(isPhone()) - #cracks, FeelLogic.CrackCap(isPhone()))
	if n <= 0 then
		return
	end
	ensureBound()
	local base = worldCFrame.Position + Vector3.new(0, 0.06, 0)
	local born = Feel.Clock.Now
	for i = 1, n do
		local part = table.remove(freeCracks) or newPart()
		local len = size * (0.55 + 0.15 * (i % 4))
		local angle = math.pi * 2 * (i - 1) / n + 0.4 * (i % 3)
		part.Size = Vector3.new(0.22, 0.04, len)
		part.Color = Color3.fromRGB(20, 16, 14)
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 1
		part.CFrame = CFrame.new(base) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -len * 0.5)
		part.Parent = f
		table.insert(cracks, { part = part, born = born, life = math.max(ms, 100) / 1000 })
	end
end

-- Burst of smoke ringing out from the ground point (pooled ParticleEmitter layer; halved on phones, via EmitterLayers).
function Feel.DustRing(worldCFrame: CFrame, radius: number, ms: number)
	local EmitterLayers = require(script.Parent.EmitterLayers)
	local life = math.clamp(ms / 1000, 0.3, 2)
	EmitterLayers.Play({
		{
			texture = "smoke",
			color = Color3.fromRGB(150, 135, 120),
			size = { { 0, radius * 0.12 }, { 1, radius * 0.4 } },
			transparency = { { 0, 0.4 }, { 1, 1 } },
			lifetime = { life * 0.6, life },
			speed = { radius * 1.5, radius * 2.5 },
			drag = 3,
			burst = 24,
			shape = "Disc",
			shapeStyle = "Surface",
			shapeInOut = "Outward",
			spread = 0,
			lightEmission = 0,
		},
	}, CFrame.new(worldCFrame.Position + Vector3.new(0, 0.2, 0)), SettingsLogic.get("reducedMotion") == true, 1)
end

-- Presets --------------------------------------------------------------------------------------------------------

local FLASH_COLOR: { [string]: Color3 } = {
	ParryFreeze = Color3.fromRGB(190, 225, 255),
	BossDeath = Color3.fromRGB(255, 240, 220),
}

Feel.Preset = FeelLogic.Presets -- { SlamLight, SlamHeavy, PhaseChange, ParryFreeze, RushImpact, MeteorImpact, BossDeath, Roar } recipe data

-- Play a named recipe at a world point (default: no ground effects) scaled by `scale` (trauma, radii, counts; default 1).
-- `color` tints debris and dust (default: dusty stone). Unknown names are ignored.
function Feel.Play(name: string, worldCFrame: CFrame?, scale: number?, color: Color3?)
	local r = FeelLogic.Presets[name]
	if r == nil or FxCore.switchedOff("FxNoFeel") then
		return
	end
	local k = math.clamp(scale or 1, 0.1, 3)
	local white = FLASH_COLOR[name] or Color3.new(1, 1, 1)
	Feel.Shake(math.min(r.trauma * k, 1), { Decay = r.decay, Freq = r.freq, Roll = r.roll })
	if r.hit then
		Feel.HitStop(r.hit)
	end
	if r.punch then
		Feel.Punch(r.punch[1] * math.min(k, 1.5), r.punch[2])
	end
	if r.flash then
		Feel.Flash(white, r.flash[1], r.flash[2])
	end
	if r.vignette then
		Feel.Vignette(white, r.vignette[1], r.vignette[2], r.vignette[3], r.vignette[4])
	end
	if r.slowmo then
		Feel.Slowmo(r.slowmo[1], r.slowmo[2])
	end
	if worldCFrame then
		if r.dust then
			Feel.DustRing(worldCFrame, r.dust * k, 1100)
		end
		if r.debris then
			Feel.Debris(worldCFrame, {
				Count = math.max(1, math.floor(r.debris.Count * math.min(k, 1))),
				Radius = r.debris.Radius * k,
				Rings = r.debris.Rings,
				Color = color or DEBRIS_COLOR,
				Size = 1.2 * math.min(k, 1.5),
			})
		end
		if r.crack then
			Feel.Crack(worldCFrame, r.crack[1] * k, r.crack[2])
		end
	end
end

-- Drop every running effect (match end, character reset); the pools stay for reuse.
function Feel.Clear()
	trauma, punch, flash, vignette = 0, nil, nil, nil
	for i = #blocks, 1, -1 do
		parkBlock(blocks[i])
		blocks[i] = nil
	end
	for i = #cracks, 1, -1 do
		parkCrack(cracks[i])
		cracks[i] = nil
	end
	Feel.Clock.Freeze, Feel.Clock.Slow, Feel.Clock.Scale = 0, 0, 1
	paintFlash()
	local cam = workspace.CurrentCamera
	if cam then
		applyCamera(cam, nil, nil)
	end
	if bound then
		RunService:UnbindFromRenderStep(STEP_NAME)
		bound, lastReal = false, os.clock()
	end
end

return Feel
