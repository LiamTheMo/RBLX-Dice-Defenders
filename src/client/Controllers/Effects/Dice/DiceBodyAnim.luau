--!strict
-- Plays the body of a board die. Baked and generated idle, fire and cast tracks move the die's
-- own MeshParts (anchor.Visuals) relative to the pad anchor: position offset, rotation, squash / stretch.
-- The floating ornament (`orn` track) is OrnamentPlayer's job and is NOT played here, so nothing is doubled.
-- Always `anchor.CFrame * offset * rest` (the rest pose is cached once, normalised by the anchor size), so the pose never
-- drifts and follows BoardView's PivotTo / ScaleTo (drag, merge shrink). One shared Heartbeat, connected only while a die is
-- attached. The pose math is pure (numbers only), headless-tested by tests/luau/dicebodyanim.spec.luau.

local FxAnimLogic = require(script.Parent.FxAnimLogic)
local BodyClips = require(script.Parent.BodyClips)

local DiceBodyAnim = {}

local DIE_EDGE = 4 -- clip positions are authored for the 4-stud die
local LOD_NEAR, LOD_FAR = 70, 160 -- beyond near: a third of the rate, beyond far: frozen
local BLEND_IN, BLEND_OUT = 0.03, 0.08 -- seconds the kick fades its weight in / out around the idle
local IDLE_DIP = 0.7 -- share of the idle a running kick takes out of the pose
local MIN_GAP = 0.5 -- a new kick may restart only after this share of the running one
local CLIP_ID = { C01 = "C01B" } -- ClipData id when it differs from the die id (C01's own clips are other parts)

-- ---- pure math ---------------------------------------------------------------------------------------------------

export type Mode = { idle: boolean, amp: number, rate: number }
export type Pose = {
	px: number,
	py: number,
	pz: number,
	qx: number,
	qy: number,
	qz: number,
	qw: number,
	sx: number,
	sy: number,
	sz: number,
}

-- Quality tier ("Full" | "Low" | "Reduced") and the reduced-motion flag: Low is a phone (smaller motion, half the rate),
-- reduced motion drops the idle and keeps small kicks.
function DiceBodyAnim.mode(quality: string, reduced: boolean): Mode
	local low = quality == "Low"
	local rate = if low then 30 else 60
	if reduced or quality == "Reduced" then
		return { idle = false, amp = 0.4, rate = rate }
	end
	return { idle = true, amp = if low then 0.7 else 1, rate = rate }
end

function DiceBodyAnim.newPose(): Pose
	return { px = 0, py = 0, pz = 0, qx = 0, qy = 0, qz = 0, qw = 1, sx = 1, sy = 1, sz = 1 }
end

-- Weight of a one-shot kick at `t` seconds of a `dur` clip: ramps in, holds, ramps out; 0 outside the clip.
function DiceBodyAnim.weight(t: number, dur: number): number
	if t <= 0 or t >= dur or dur <= 0 then
		return 0
	end
	local w = math.min(t / BLEND_IN, (dur - t) / BLEND_OUT, 1)
	return math.max(w, 0)
end

-- nlerp from the identity: amount a of rotation q (shortest arc)
local function qscale(x: number, y: number, z: number, w: number, a: number): (number, number, number, number)
	if w < 0 then
		x, y, z, w = -x, -y, -z, -w
	end
	local nx, ny, nz, nw = x * a, y * a, z * a, 1 - a + w * a
	local len = math.sqrt(nx * nx + ny * ny + nz * nz + nw * nw)
	return nx / len, ny / len, nz / len, nw / len
end

-- Idle sample weighted wi (and amplitude amp) plus a kick sample weighted wk: positions add, scales multiply (about 1),
-- rotations multiply. Either sample may be nil. Writes into `out` and returns it.
function DiceBodyAnim.compose(
	idle: FxAnimLogic.Sample?,
	kick: FxAnimLogic.Sample?,
	wi: number,
	wk: number,
	amp: number,
	out: Pose
): Pose
	local px, py, pz, sx, sy, sz = 0, 0, 0, 1, 1, 1
	local ax, ay, az, aw = 0, 0, 0, 1
	if idle and wi > 0 then
		local a = amp * wi
		px, py, pz = idle.px * a, idle.py * a, idle.pz * a
		sx, sy, sz = 1 + (idle.sx - 1) * a, 1 + (idle.sy - 1) * a, 1 + (idle.sz - 1) * a
		ax, ay, az, aw = qscale(idle.qx, idle.qy, idle.qz, idle.qw, a)
	end
	if kick and wk > 0 then
		local a = amp * wk
		px, py, pz = px + kick.px * a, py + kick.py * a, pz + kick.pz * a
		sx, sy, sz = sx * (1 + (kick.sx - 1) * a), sy * (1 + (kick.sy - 1) * a), sz * (1 + (kick.sz - 1) * a)
		local bx, by, bz, bw = qscale(kick.qx, kick.qy, kick.qz, kick.qw, a)
		ax, ay, az, aw =
			aw * bx + ax * bw + ay * bz - az * by,
			aw * by - ax * bz + ay * bw + az * bx,
			aw * bz + ax * by - ay * bx + az * bw,
			aw * bw - ax * bx - ay * by - az * bz
	end
	out.px, out.py, out.pz, out.sx, out.sy, out.sz = px, py, pz, sx, sy, sz
	out.qx, out.qy, out.qz, out.qw = ax, ay, az, aw
	return out
end

-- Full pose at time `now` for a die with a random idle `phase` (0..1): idle (when the mode allows) under an optional kick
-- {clip, t0}. Pure function of its inputs, so N cycles later it is the same pose (no drift).
function DiceBodyAnim.poseAt(
	idleClip: FxAnimLogic.Clip?,
	kickClip: FxAnimLogic.Clip?,
	kickT0: number?,
	mode: Mode,
	now: number,
	phase: number,
	out: Pose,
	scratchA: FxAnimLogic.Sample?,
	scratchB: FxAnimLogic.Sample?
): Pose
	local idle: FxAnimLogic.Sample? = nil
	if idleClip and mode.idle and idleClip.Tracks.die then
		idle = FxAnimLogic.sample(idleClip, "die", now + phase * FxAnimLogic.duration(idleClip), scratchA)
	end
	local kick: FxAnimLogic.Sample? = nil
	local wk = 0
	if kickClip and kickT0 and kickClip.Tracks.die then
		local t = now - kickT0
		local dur = FxAnimLogic.duration(kickClip)
		wk = DiceBodyAnim.weight(t, dur)
		if wk > 0 then
			kick = FxAnimLogic.sample(kickClip, "die", t, scratchB)
		end
	end
	return DiceBodyAnim.compose(idle, kick, 1 - IDLE_DIP * wk, wk, mode.amp, out)
end

-- Update interval in seconds by distance to the camera (nil = skip, frozen).
function DiceBodyAnim.interval(rate: number, distance: number): number?
	if rate <= 0 or distance > LOD_FAR then
		return nil
	end
	return (if distance > LOD_NEAR then 3 else 1) / rate
end

-- Size of a mesh whose rest rotation has anchor-space columns c (squared entries c[j] = {r1j^2, r2j^2, r3j^2}) under a
-- pose scale (sx, sy, sz) given in anchor axes.
function DiceBodyAnim.axisScale(c: { number }, sx: number, sy: number, sz: number): number
	return math.sqrt(c[1] * sx * sx + c[2] * sy * sy + c[3] * sz * sz)
end

-- ---- runtime -------------------------------------------------------------------------------------------------------

type Rest = { part: BasePart, rot: CFrame, nx: number, ny: number, nz: number, size: Vector3, cols: { { number } } }
type Entry = {
	anchor: BasePart,
	typeId: string,
	idle: FxAnimLogic.Clip?,
	fire: FxAnimLogic.Clip?,
	cast: FxAnimLogic.Clip?,
	phase: number,
	visuals: Instance?,
	rests: { Rest },
	parts: { BasePart },
	cfs: { CFrame },
	kick: FxAnimLogic.Clip?,
	kickAt: number?,
	next: number,
	dirty: boolean, -- the meshes are not at rest
	sized: boolean, -- some mesh Size differs from rest
}

local entries: { [BasePart]: Entry } = {}
local live = 0
local conn: RBXScriptConnection? = nil
local mode = DiceBodyAnim.mode("Full", false)
local modeCheck = 0
local pose = DiceBodyAnim.newPose()
local sampleA, sampleB = nil :: any, nil :: any

local function clipsOf(typeId: string): (FxAnimLogic.Clip?, FxAnimLogic.Clip?, FxAnimLogic.Clip?)
	-- M04 has a separate orb-only idle. Never use an effect clip as a body pose.
	local idle, fire, cast = BodyClips.get(typeId)
	if idle then
		return idle, fire, cast
	end
	local id = CLIP_ID[typeId] or typeId
	local dice = script.Parent
	local folder = dice:FindFirstChild("ClipData")
	local module = if folder then folder:FindFirstChild(id) else nil
	if not module or not module:IsA("ModuleScript") then
		return nil, nil, nil
	end
	local data = require(module) :: any
	return data[id .. "_idle"], data[id .. "_fire"], data[id .. "_cast"]
end

local function refreshMode(force: boolean?)
	local t = os.clock()
	if not force and t < modeCheck then
		return
	end
	modeCheck = t + 2
	local ok, q, r = pcall(function()
		local Quality = require(script.Parent.Quality) :: any
		return Quality.current()
	end)
	if ok then
		mode = DiceBodyAnim.mode(q, r)
	end
end

-- Caches the rest pose of every die mesh under anchor.Visuals (normalised by the anchor edge so a ScaleTo keeps it valid).
local function capture(e: Entry): boolean
	local folder = e.anchor:FindFirstChild("Visuals")
	if not folder then
		return false
	end
	local edge = e.anchor.Size.X
	local base = e.anchor.CFrame
	local rests, parts, cfs = {}, {}, {}
	for _, d in folder:GetDescendants() do
		if d:IsA("MeshPart") then
			local rel = base:ToObjectSpace(d.CFrame)
			local c = { rel:GetComponents() }
			local cols = {}
			for j = 1, 3 do
				cols[j] = { c[3 + j] ^ 2, c[6 + j] ^ 2, c[9 + j] ^ 2 }
			end
			local pos = rel.Position
			table.insert(rests, {
				part = d,
				rot = rel - pos,
				nx = pos.X / edge,
				ny = pos.Y / edge,
				nz = pos.Z / edge,
				size = d.Size / edge,
				cols = cols,
			})
			table.insert(parts, d)
			table.insert(cfs, d.CFrame)
		end
	end
	if #parts == 0 then
		return false
	end
	e.visuals, e.rests, e.parts, e.cfs, e.dirty, e.sized = folder, rests, parts, cfs, false, false
	return true
end

local function place(e: Entry, p: Pose?)
	local anchor = e.anchor
	local edge = anchor.Size.X
	local base = anchor.CFrame
	local rests, cfs = e.rests, e.cfs
	if p == nil then
		for i, r in rests do
			cfs[i] = base * (CFrame.new(r.nx * edge, r.ny * edge, r.nz * edge) * r.rot)
			if e.sized then
				r.part.Size = r.size * edge
			end
		end
		e.sized, e.dirty = false, false
	else
		local k = edge / DIE_EDGE
		local lift = CFrame.new(p.px * k, p.py * k, p.pz * k) * CFrame.new(0, 0, 0, p.qx, p.qy, p.qz, p.qw)
		local scaled = math.abs(p.sx - 1) + math.abs(p.sy - 1) + math.abs(p.sz - 1) > 0.0005
		for i, r in rests do
			cfs[i] = base * lift * (CFrame.new(p.sx * r.nx * edge, p.sy * r.ny * edge, p.sz * r.nz * edge) * r.rot)
			if scaled then
				local c = r.cols
				r.part.Size = Vector3.new(
					DiceBodyAnim.axisScale(c[1], p.sx, p.sy, p.sz),
					DiceBodyAnim.axisScale(c[2], p.sx, p.sy, p.sz),
					DiceBodyAnim.axisScale(c[3], p.sx, p.sy, p.sz)
				) * (r.size * edge)
			elseif e.sized then
				r.part.Size = r.size * edge
			end
		end
		e.sized, e.dirty = scaled, true
	end
	workspace:BulkMoveTo(e.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function drop(e: Entry)
	entries[e.anchor] = nil
	live -= 1
	if live == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function step()
	refreshMode()
	local cam = workspace.CurrentCamera
	local t = os.clock()
	local camPos = if cam then cam.CFrame.Position else nil
	for anchor, e in entries do
		if not anchor:IsDescendantOf(game) then
			drop(e) -- die sold / merged / pooled away: nothing to restore on a dead part
		elseif anchor:IsDescendantOf(workspace) and t >= e.next then
			if e.visuals ~= anchor:FindFirstChild("Visuals") or e.visuals == nil then
				e.rests = {}
				if not capture(e) then
					e.next = t + 0.2 -- the meshes have not arrived yet
					continue
				end
			end
			local kicking = e.kick ~= nil and e.kickAt ~= nil
			if kicking and (e.kickAt :: number) + FxAnimLogic.duration(e.kick :: any) <= t then
				e.kick, e.kickAt, kicking = nil, nil, false
			end
			if mode.idle or kicking then
				local interval: number? = 1 / mode.rate
				if camPos and not kicking then
					interval = DiceBodyAnim.interval(mode.rate, (anchor.Position - camPos).Magnitude)
				end
				if interval then
					sampleA = sampleA or FxAnimLogic.sample({ Fps = 1, Frames = 1, Tracks = { die = {} } }, "die", 0)
					sampleB = sampleB or FxAnimLogic.sample({ Fps = 1, Frames = 1, Tracks = { die = {} } }, "die", 0)
					place(e, DiceBodyAnim.poseAt(e.idle, e.kick, e.kickAt, mode, t, e.phase, pose, sampleA, sampleB))
					e.next = t + interval
				else
					e.next = t + 0.5
				end
			elseif e.dirty then
				place(e, nil) -- idle off and no kick: settle exactly on the rest pose
			else
				e.next = t + 0.25
			end
		end
	end
end

-- Attach (or refresh after a tier swap) the body animation of a board die. Called by Visuals.Apply before the meshes exist:
-- the meshes are picked up by the loop once they are under anchor.Visuals.
function DiceBodyAnim.Attach(anchor: BasePart, typeId: string)
	local DiceOverhaul = require(game:GetService("ReplicatedStorage").Shared.DiceOverhaul) :: any
	if not DiceOverhaul.Routes(typeId) then
		return
	end
	local idle, fire, cast = clipsOf(typeId)
	if idle == nil and fire == nil and cast == nil then
		return
	end
	local old = entries[anchor]
	local e: Entry = {
		anchor = anchor,
		typeId = typeId,
		idle = idle,
		fire = fire,
		cast = cast,
		phase = if old then old.phase else math.random(),
		visuals = nil,
		rests = {},
		parts = {},
		cfs = {},
		kick = nil,
		kickAt = nil,
		next = 0,
		dirty = false,
		sized = false,
	}
	entries[anchor] = e
	if not old then
		live += 1
	end
	refreshMode(true)
	if not conn then
		conn = game:GetService("RunService").Heartbeat:Connect(step)
	end
end

function DiceBodyAnim.Detach(anchor: BasePart)
	local e = entries[anchor]
	if e then
		if e.dirty and e.visuals and e.visuals.Parent then
			place(e, nil)
		end
		drop(e)
	end
end

local function kick(anchor: BasePart, clip: FxAnimLogic.Clip?, force: boolean)
	local e = entries[anchor]
	if not e or clip == nil then
		return
	end
	local now = os.clock()
	local running, at = e.kick, e.kickAt
	if not force and running and at and now - at < MIN_GAP * FxAnimLogic.duration(running) then
		return -- rapid fire: let the running kick finish instead of popping back to the start
	end
	e.kick, e.kickAt, e.next = clip, now, 0
end

-- Shot: the quick recoil squash.
function DiceBodyAnim.Fire(anchor: BasePart)
	local e = entries[anchor]
	if e then
		kick(anchor, e.fire, false)
	end
end

-- Tap / ultimate cast: rise, pulse, settle. Replaces a running recoil.
function DiceBodyAnim.Cast(anchor: BasePart)
	local e = entries[anchor]
	if e then
		kick(anchor, e.cast, true)
	end
end

-- Quality tier and the reduced-motion flag (Quality.of); applies to live dice too.
function DiceBodyAnim.SetQuality(q: string, isReduced: boolean?)
	mode = DiceBodyAnim.mode(q, isReduced == true)
	modeCheck = os.clock() + 2
	for _, e in entries do
		e.next = 0
	end
end

function DiceBodyAnim.Has(anchor: BasePart): boolean
	return entries[anchor] ~= nil
end

function DiceBodyAnim.Count(): number
	return live
end

-- Round / place teardown: put every body back on its rest pose and forget the dice.
function DiceBodyAnim.Clear()
	for _, e in entries do
		if e.dirty and e.visuals and e.visuals.Parent then
			place(e, nil)
		end
		drop(e)
	end
end

return DiceBodyAnim
