--!strict
-- Plays the floating ornament `<Id>_orn` of a board die (data: OrnamentData). No dependency on DiceWiring: Visuals attaches
-- (Attach / Detach), the dice attack and ability effects call Recoil / Cast / SetGlow.
-- One shared Heartbeat for every ornament (connected only while one is alive), distance + behind-camera culling, pooled
-- models (<= POOL_MAX per die type), no per-ornament connections: an entry whose anchor left the world is reaped by the loop.
-- The pose / envelope math is pure (numbers only) so it is headless-testable.

local OrnamentData = require(script.Parent.OrnamentData)

local OrnamentPlayer = {}

local POOL_MAX = 3
local LOD_NEAR = 70 -- beyond: a third of the update rate
local LOD_FAR = 160 -- beyond: frozen

-- ---- pure math ---------------------------------------------------------------------------------------------------

export type Pose = { x: number, y: number, z: number, pitch: number, yaw: number, roll: number } -- offsets in studs, angles in degrees

-- Hover pose at time t (seconds) for an entry with a random phase in 0..1. `motion` comes from OrnamentData.motion.
function OrnamentPlayer.pose(spec: OrnamentData.Spec, motion: { [string]: any }, t: number, phase: number): Pose
	local tau = 2 * math.pi
	local o, tilt = spec.offset, spec.tilt
	local x, y, z = o.x, o.y, o.z
	if motion.bob > 0 then
		y += motion.bob * math.sin(tau * (t / spec.bob.period + phase))
	end
	if motion.orbit > 0 and spec.orbit then
		local a = tau * (t / spec.orbit.period + phase)
		x += motion.orbit * math.cos(a)
		z += motion.orbit * math.sin(a)
	end
	local roll = if tilt then tilt.z else 0
	if motion.swayDeg > 0 and spec.sway then
		roll += motion.swayDeg * math.sin(tau * (t / spec.sway.period + phase))
	end
	local yaw = (if tilt then tilt.y else 0) + motion.spin * t
	return { x = x, y = y, z = z, pitch = if tilt then tilt.x else 0, yaw = yaw % 360, roll = roll }
end

-- u in 0..1 since the event. Recoil: a quick dip that settles (0 at both ends); cast: a smooth rise and fall.
function OrnamentPlayer.recoilEnv(u: number): number
	if u <= 0 or u >= 1 then
		return 0
	end
	return math.sin(math.pi * u) * (1 - u)
end

function OrnamentPlayer.castEnv(u: number): number
	if u <= 0 or u >= 1 then
		return 0
	end
	return math.sin(math.pi * u)
end

-- Update interval in seconds by distance to the camera (nil = skip this frame entirely).
function OrnamentPlayer.interval(rate: number, distance: number): number?
	if rate <= 0 or distance > LOD_FAR then
		return nil
	end
	return (if distance > LOD_NEAR then 3 else 1) / rate
end

-- ---- runtime -------------------------------------------------------------------------------------------------------

type Entry = {
	anchor: BasePart,
	typeId: string,
	spec: OrnamentData.Spec,
	model: Model,
	phase: number,
	glowParts: { { part: BasePart, base: Color3 } },
	motion: { [string]: any },
	next: number,
	recoilAt: number?,
	castAt: number?,
	castTier: number,
	glow: number, -- manual level 0..1
	shown: number, -- last applied glow
}

local entries: { [BasePart]: Entry } = {}
local pool: { [string]: { Model } } = {}
local live = 0
local conn: RBXScriptConnection? = nil
local quality, reduced = "Full", false

local function now(): number
	return os.clock()
end

local function applyGlow(e: Entry, level: number)
	if math.abs(level - e.shown) < 0.01 then
		return
	end
	e.shown = level
	for _, g in e.glowParts do
		g.part.Color = g.base:Lerp(Color3.new(1, 1, 1), level * 0.6)
	end
end

local function place(e: Entry, t: number)
	local spec = e.spec
	local k = e.anchor.Size.X / (OrnamentData.DIE_HALF * 2)
	local p = OrnamentPlayer.pose(spec, e.motion, t, e.phase)
	local lift, pitch, glow = 0, 0, e.glow
	local kicks = spec.kicks
	if e.motion.kicks and kicks then
		if e.recoilAt and kicks.recoil then
			local u = (t - e.recoilAt) / (kicks.recoil.ms / 1000)
			if u >= 1 then
				e.recoilAt = nil
			end
			local env = OrnamentPlayer.recoilEnv(u)
			lift -= kicks.recoil.lift * env
			pitch += kicks.recoil.pitch * env
		end
		if e.castAt and kicks.cast then
			local u = (t - e.castAt) / (kicks.cast.ms / 1000)
			if u >= 1 then
				e.castAt = nil
			end
			local env = OrnamentPlayer.castEnv(u)
			lift += kicks.cast.lift * env * (1 + 0.15 * (e.castTier - 1))
			glow = math.max(glow, kicks.cast.glow * env)
		end
	end
	applyGlow(e, glow)
	local rel = CFrame.new(p.x * k, (p.y + lift) * k, p.z * k)
		* CFrame.Angles(0, math.rad(p.yaw), 0)
		* CFrame.Angles(math.rad(p.pitch + pitch), 0, math.rad(p.roll))
	e.model:PivotTo(e.anchor.CFrame * rel)
end

local function release(e: Entry)
	entries[e.anchor] = nil
	live -= 1
	applyGlow(e, 0)
	for _, g in e.glowParts do
		g.part.Color = g.base
	end
	local list = pool[e.typeId]
	if not list then
		list = {}
		pool[e.typeId] = list
	end
	if #list < POOL_MAX then
		e.model.Parent = nil
		table.insert(list, e.model)
	else
		e.model:Destroy()
	end
	if live == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function step()
	local cam = workspace.CurrentCamera
	local t = now()
	local camPos = if cam then cam.CFrame.Position else nil
	local look = if cam then cam.CFrame.LookVector else nil
	for anchor, e in entries do
		if not anchor:IsDescendantOf(game) then
			release(e) -- die removed / merged / destroyed
		elseif anchor:IsDescendantOf(workspace) then
			local kicking = e.recoilAt ~= nil or e.castAt ~= nil
			local due = t >= e.next
			if kicking or due or math.abs(e.glow - e.shown) >= 0.01 then
				local interval = 1 / 60
				if camPos and look then
					local delta = anchor.Position - camPos
					if delta:Dot(look) < 0 and not kicking then
						interval = nil -- behind the camera
					elseif not kicking then
						interval = OrnamentPlayer.interval(e.motion.rate, delta.Magnitude)
					end
				end
				if interval then
					place(e, t)
					e.next = t + interval
				elseif e.motion.rate <= 0 then
					place(e, t) -- frozen pose still follows glow changes
					e.next = math.huge
				end
			end
		end
	end
end

local function connect()
	if not conn then
		conn = game:GetService("RunService").Heartbeat:Connect(step)
	end
end

-- Asset lookup (replaceable in specs).
function OrnamentPlayer._lookup(name: string): Model?
	local folder = game:GetService("ReplicatedStorage"):FindFirstChild("DiceModels")
	local template = folder and folder:FindFirstChild(name)
	return if template and template:IsA("Model") then template else nil
end

local function takeModel(spec: OrnamentData.Spec, typeId: string): Model?
	local list = pool[typeId]
	if list and #list > 0 then
		return table.remove(list) :: Model
	end
	local template = OrnamentPlayer._lookup(spec.model)
	if not template then
		return nil
	end
	local model = template:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow, d.Massless =
				true, false, false, false, false, true
		end
	end
	return model
end

-- Attach (or refresh) the ornament of `anchor` (the board die's anchor part). False when the die has no entry or its
-- asset is not loaded yet: callers may ignore that. Safe to call again on pip change / evolution (it replaces).
function OrnamentPlayer.Attach(anchor: BasePart, typeId: string): boolean
	local old = entries[anchor]
	if old then
		release(old)
	end
	local spec = OrnamentData.get(typeId)
	if not spec or live >= OrnamentData.MAX_LIVE then
		return false
	end
	local model = takeModel(spec, typeId)
	if not model then
		return false
	end
	local k = anchor.Size.X / (OrnamentData.DIE_HALF * 2)
	local ext = model:GetExtentsSize()
	local longest = math.max(ext.X, ext.Y, ext.Z)
	if longest > 0 then
		model:ScaleTo(model:GetScale() * spec.size * k / longest)
	end
	local glowParts = {}
	local wanted = {}
	for _, name in spec.glow do
		wanted[name] = true
	end
	for _, d in model:GetDescendants() do
		-- imported part names carry the node prefix ("Mauler_orn_OrnGlow"): match the listed name or the OrnGlow suffix
		if d:IsA("BasePart") and (wanted[d.Name] or (#spec.glow > 0 and d.Name:match("OrnGlow%d*$"))) then
			table.insert(glowParts, { part = d, base = d.Color })
		end
	end
	local e: Entry = {
		anchor = anchor,
		typeId = typeId,
		spec = spec,
		model = model,
		phase = math.random(),
		glowParts = glowParts,
		motion = OrnamentData.motion(spec, quality, reduced),
		next = 0,
		recoilAt = nil,
		castAt = nil,
		castTier = 1,
		glow = 0,
		shown = 0,
	}
	entries[anchor] = e
	live += 1
	model.Parent = anchor
	place(e, now())
	connect()
	return true
end

function OrnamentPlayer.Detach(anchor: BasePart)
	local e = entries[anchor]
	if e then
		release(e)
	end
end

-- Hooks for the dice attack / ability effects (no-ops for a die without an ornament).
function OrnamentPlayer.Recoil(anchor: BasePart)
	local e = entries[anchor]
	if e then
		e.recoilAt = now()
		e.next = 0
	end
end

function OrnamentPlayer.Cast(anchor: BasePart, tier: number?)
	local e = entries[anchor]
	if e then
		e.castAt, e.castTier, e.next = now(), math.clamp(tier or 1, 1, 7), 0
	end
end

function OrnamentPlayer.SetGlow(anchor: BasePart, level: number)
	local e = entries[anchor]
	if e then
		e.glow = math.clamp(level, 0, 1)
	end
end

-- Quality tier and reduced-motion flag (Quality.of); applies to live ornaments too.
function OrnamentPlayer.SetQuality(q: string, isReduced: boolean?)
	quality, reduced = q, isReduced == true
	for _, e in entries do
		e.motion = OrnamentData.motion(e.spec, quality, reduced)
		e.next = 0
	end
end

function OrnamentPlayer.Has(anchor: BasePart): boolean
	return entries[anchor] ~= nil
end

function OrnamentPlayer.Count(): number
	return live
end

function OrnamentPlayer.PoolCount(typeId: string): number
	return if pool[typeId] then #pool[typeId] else 0
end

-- Round / place teardown: release every ornament and destroy the pooled models.
function OrnamentPlayer.Clear()
	for _, e in entries do
		release(e)
	end
	for _, list in pool do
		for _, m in list do
			m:Destroy()
		end
	end
	table.clear(pool)
end

return OrnamentPlayer
