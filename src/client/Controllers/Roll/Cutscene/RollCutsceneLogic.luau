--!strict
-- Pure maths behind the roll cutscene (design.md): timeline clock with the hold-until-known rule, per-rarity schedule,
-- stage / speed / colour curves, camera keyframes in frame L, push and orbit, the comet orbits around the die,
-- face lock, pip contrast, the Secret dark-sequence track.
-- No Instances and no Roblox datatypes: vectors are { x, y, z } arrays, rotations row-major 3x3 arrays { 9 numbers }.
-- The director (RollCutscene.luau) turns them into CFrames.

local Data = require(script.Parent.RollCutsceneData)

export type Vec = { number }
export type Mat = { number }
export type Schedule = {
	total: number,
	outStart: number,
	outEnd: number,
	inStart: number,
	inEnd: number,
	restoreAt: number,
	doneAt: number,
	dark: { number }?, -- Secret: the blackout in the middle { out, black, in, clear }
	reducedIntro: boolean,
}
export type Clock = { t0: number, holdAt: number, tK: number?, tauK: number? }
export type CameraCtx = { D: Vec, player: { pos: Vec, aim: Vec, fov: number }?, reduced: boolean? }

local Logic = {}

local RANK: { [string]: number } = {}
for i, name in Data.ORDER do
	RANK[name] = i
end
Logic.RANK = table.freeze(RANK)

-- Easing -----------------------------------------------------------------------------------------------------------

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
Logic.Clamp01 = clamp01

function Logic.QuadOut(u: number): number
	u = clamp01(u)
	return 1 - (1 - u) * (1 - u)
end

function Logic.SineInOut(u: number): number
	return -(math.cos(math.pi * clamp01(u)) - 1) / 2
end

function Logic.Smoothstep(u: number): number
	u = clamp01(u)
	return u * u * (3 - 2 * u)
end

function Logic.Smootherstep(u: number): number
	u = clamp01(u)
	return u * u * u * (u * (u * 6 - 15) + 10)
end

function Logic.BackOut(u: number): number
	u = clamp01(u)
	local c1 = 1.70158
	return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
Logic.Lerp = lerp

-- Vectors and rotations ------------------------------------------------------------------------------------------

local function add(a: Vec, b: Vec): Vec
	return { a[1] + b[1], a[2] + b[2], a[3] + b[3] }
end
local function sub(a: Vec, b: Vec): Vec
	return { a[1] - b[1], a[2] - b[2], a[3] - b[3] }
end
local function scale(a: Vec, k: number): Vec
	return { a[1] * k, a[2] * k, a[3] * k }
end
local function dot(a: Vec, b: Vec): number
	return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end
local function cross(a: Vec, b: Vec): Vec
	return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
end
local function len(a: Vec): number
	return math.sqrt(dot(a, a))
end
local function unit(a: Vec): Vec
	local l = len(a)
	return if l > 1e-12 then scale(a, 1 / l) else { 0, 0, 0 }
end
local function vlerp(a: Vec, b: Vec, t: number): Vec
	return { lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t) }
end
Logic.Add, Logic.Sub, Logic.Scale, Logic.Dot, Logic.Cross, Logic.Len, Logic.Unit =
	add, sub, scale, dot, cross, len, unit

local IDENTITY: Mat = table.freeze({ 1, 0, 0, 0, 1, 0, 0, 0, 1 })
Logic.IDENTITY = IDENTITY

local function mulMV(m: Mat, v: Vec): Vec
	return {
		m[1] * v[1] + m[2] * v[2] + m[3] * v[3],
		m[4] * v[1] + m[5] * v[2] + m[6] * v[3],
		m[7] * v[1] + m[8] * v[2] + m[9] * v[3],
	}
end
local function mulMM(a: Mat, b: Mat): Mat
	local r = table.create(9, 0)
	for i = 0, 2 do
		for j = 1, 3 do
			r[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[3 + j] + a[i * 3 + 3] * b[6 + j]
		end
	end
	return r
end
local function transpose(m: Mat): Mat
	return { m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9] }
end
Logic.MulMV, Logic.MulMM, Logic.Transpose = mulMV, mulMM, transpose

-- Rodrigues: rotation by angle a (rad) about axis k.
local function axisAngle(k: Vec, a: number): Mat
	k = unit(k)
	local x, y, z = k[1], k[2], k[3]
	local c, s = math.cos(a), math.sin(a)
	local t = 1 - c
	return {
		t * x * x + c,
		t * x * y - s * z,
		t * x * z + s * y,
		t * x * y + s * z,
		t * y * y + c,
		t * y * z - s * x,
		t * x * z - s * y,
		t * y * z + s * x,
		t * z * z + c,
	}
end
Logic.AxisAngle = axisAngle

-- Smallest rotation taking direction a onto direction b.
local function minRot(a: Vec, b: Vec): Mat
	a, b = unit(a), unit(b)
	local c = cross(a, b)
	local s, d = len(c), dot(a, b)
	if s < 1e-9 then
		if d > 0 then
			return IDENTITY
		end
		local p = cross(a, { 1, 0, 0 })
		if len(p) < 1e-3 then
			p = cross(a, { 0, 1, 0 })
		end
		return axisAngle(p, math.pi)
	end
	return axisAngle(c, math.atan2(s, d))
end
Logic.MinRot = minRot

-- Rarity and schedule ------------------------------------------------------------------------------------------------

-- Highest rarity among RollResult.Results (Common < ... < Secret) and the Id of the first die at that rarity.
-- Anything malformed counts as Common so a bad payload still plays the shortest cutscene.
function Logic.TopRarity(results: any): (string, string?)
	local best, bestId = "Common", nil
	if type(results) ~= "table" then
		return best, bestId
	end
	for _, r in results do
		if type(r) == "table" then
			local rank = RANK[r.Rarity]
			if rank and (rank > RANK[best] or bestId == nil and rank == RANK[best]) then
				best = r.Rarity
				bestId = if type(r.Id) == "string" then r.Id else nil
			end
		end
	end
	return best, bestId
end

-- Final stage index (surface colour) a rarity climbs to: Secret stays at Mythic pink in the world.
function Logic.FinalStage(rarity: string): number
	return math.min(RANK[rarity] or 1, 5)
end

function Logic.Schedule(rarity: string, reduced: boolean?, fade: boolean?): Schedule
	if fade then
		local r = Data.Fade.ret
		return {
			total = Data.Fade.total,
			outStart = r[1],
			outEnd = r[2],
			inStart = r[3],
			inEnd = r[4],
			restoreAt = r[2],
			doneAt = r[2],
			reducedIntro = false,
		}
	end
	local src = if reduced then Data.Reduced else Data.Rarities[rarity] or Data.Rarities.Common
	local dark = nil
	if rarity == "Secret" then
		src = if reduced then Data.Reduced.Secret else src
		dark = if reduced then src.dark else Data.SecretVoid.dark
	end
	local r = src.ret
	return {
		total = src.total,
		outStart = r[1],
		outEnd = r[2],
		inStart = r[3],
		inEnd = r[4],
		restoreAt = r[2],
		doneAt = r[2],
		dark = dark,
		reducedIntro = reduced == true,
	}
end

function Logic.Total(rarity: string, reduced: boolean?): number
	return Logic.Schedule(rarity, reduced).total
end

-- Overlay transparency (1 clear, 0 black) at tau.
function Logic.OverlayAt(s: Schedule, tau: number): number
	if s.reducedIntro then
		local fo, fi = Data.Reduced.fadeOut, Data.Reduced.fadeIn
		if tau < fo[2] then
			return 1 - clamp01((tau - fo[1]) / (fo[2] - fo[1]))
		elseif tau < fi[2] then
			return clamp01((tau - fi[1]) / (fi[2] - fi[1]))
		end
	end
	local dark = s.dark
	if dark and tau >= dark[1] and tau < dark[4] then
		return math.max(1 - (tau - dark[1]) / (dark[2] - dark[1]), (tau - dark[3]) / (dark[4] - dark[3]), 0)
	end
	if tau < s.outStart then
		return 1
	elseif tau < s.outEnd then
		return 1 - (tau - s.outStart) / (s.outEnd - s.outStart)
	elseif tau < s.inStart then
		return 0
	elseif tau < s.inEnd then
		return (tau - s.inStart) / (s.inEnd - s.inStart)
	end
	return 1
end

-- Clock: tau = min(now - t0, holdAt) until known, then tauK + (now - tK).
function Logic.Clock(c: Clock, now: number): number
	if c.tK ~= nil and c.tauK ~= nil then
		return c.tauK + (now - c.tK)
	end
	return math.clamp(now - c.t0, 0, c.holdAt)
end

-- Marks the rarity known at now; returns tauK.
function Logic.MarkKnown(c: Clock, now: number): number
	local tauK = Logic.Clock(c, now)
	c.tK, c.tauK = now, tauK
	return tauK
end

-- Absolute deadline (watchdog): tK + total - tauK + pad.
function Logic.Deadline(tK: number, tauK: number, rarity: string, reduced: boolean?, fade: boolean?): number
	return tK + Logic.Schedule(rarity, reduced, fade).total - tauK + Data.WATCHDOG_PAD
end

-- Entries { tau, ... } with a < tau <= b (start a below 0 to include tau 0).
function Logic.EventsBetween(list: { { any } }?, a: number, b: number): { { any } }
	local out = {}
	if list then
		for _, e in list do
			if e[1] > a and e[1] <= b then
				table.insert(out, e)
			end
		end
	end
	return out
end

-- Stage / speed / colour ----------------------------------------------------------------------------------------------

-- Stage of the last { tau, stage } entry at or before tau; 0 before the first.
function Logic.StageAt(list: { { any } }?, tau: number): number
	local stage = 0
	if list then
		for _, e in list do
			if e[1] <= tau then
				stage = e[2]
			end
		end
	end
	return stage
end

function Logic.Shot1End(rarity: string?): number
	local spec = rarity and Data.Rarities[rarity]
	return if spec then spec.camera[1][2] else Data.PREKNOWN_SHOT
end

-- Orbit clock multiplier at tau: one continuous exponential climb m0 -> peak by the push (rampEnd), then flat; Secret
-- keeps rising gently (x secretTail) from 2.6 to the cut. Never steps, never falls. Rarity unknown: m0.
function Logic.SpeedAt(rarity: string?, tau: number, reduced: boolean?): number
	if reduced then
		return Data.ReducedMult
	end
	local R = Data.Ramp
	local peak = rarity and R.peak[rarity]
	if peak == nil then
		return R.m0
	end
	local e = R.rampEnd[rarity :: string]
	local m = R.m0 * (peak / R.m0) ^ clamp01(tau / e)
	if rarity == "Secret" and tau > e then
		m = peak * R.secretTail ^ clamp01((tau - e) / (Data.Rarities.Secret.cut - e))
	end
	return m
end

-- Die tumble omega target (rad/s) at tau: baseRad x the orbit multiplier, faded in from 0 over shot 1.
function Logic.TumbleAt(rarity: string?, tau: number, reduced: boolean?): number
	if reduced then
		return Data.Tumble.reducedRad
	end
	return Data.Tumble.baseRad * Logic.SpeedAt(rarity, tau) * clamp01(tau / Logic.Shot1End(rarity))
end

-- Surface colour at tau: from stage, to stage (0 = the captured station colour), alpha of the 0.35 s sweep.
function Logic.ColourAt(rarity: string?, tau: number, reduced: boolean?): (number, number, number)
	if rarity == nil then
		return 0, 0, 0
	end
	if reduced then
		local c = Data.Reduced.colour
		return 0, Logic.FinalStage(rarity), Logic.SineInOut((tau - c[1]) / (c[2] - c[1]))
	end
	local list = Data.Rarities[rarity].colour
	local from, to, start = 0, 0, -math.huge
	for _, e in list do
		if e[1] <= tau then
			from, to, start = to, e[2], e[1]
		end
	end
	local crimson = Data.Rarities[rarity].crimson
	if crimson and tau >= crimson then -- Secret: pink -> black on the first heartbeat
		from, to, start = to, 6, crimson
	end
	if to == 0 then
		return 0, 0, 0
	end
	return from, to, Logic.SineInOut((tau - start) / Data.Sweep.seconds)
end

-- Raw 0..1 progress of the active sweep (for the shell / highlight / hoop), or nil when none runs.
function Logic.SweepAt(rarity: string?, tau: number, reduced: boolean?): number?
	if rarity == nil or reduced then
		return nil
	end
	for _, e in Data.Rarities[rarity].colour do
		local u = (tau - e[1]) / Data.Sweep.seconds
		if u >= 0 and u < 1 then
			return u
		end
	end
	local crimson = Data.Rarities[rarity].crimson
	if crimson then
		local u = (tau - crimson) / Data.Sweep.seconds
		if u >= 0 and u < 1 then
			return u
		end
	end
	return nil
end

-- Lifted die centre height and its smoothstep ramp k (0..1), both over shot 1.
function Logic.LiftAt(rarity: string?, tau: number, reduced: boolean?): (number, number)
	if reduced then
		return Data.LIFT, 1
	end
	local u = tau / Logic.Shot1End(rarity)
	return Data.LIFT * Logic.QuadOut(u), Logic.Smoothstep(u)
end

-- Orbit clock step and eased multiplier.
function Logic.Advance(s: number, dt: number, mult: number): number
	return s + dt * mult
end

function Logic.Approach(cur: number, target: number, dt: number): number
	return cur + (target - cur) * math.min(1, dt / Data.SPEED_EASE)
end

-- Camera -----------------------------------------------------------------------------------------------------------

local function poseDir(yawDeg: number): Vec
	local phi, yaw = math.rad(Data.Camera.phi), math.rad(yawDeg)
	return { math.sin(yaw) * math.cos(phi), math.sin(phi), math.cos(yaw) * math.cos(phi) }
end

-- Camera position and aim of a named pose around D, yaw in degrees.
function Logic.Pose(name: string, D: Vec, yawDeg: number?): (Vec, Vec)
	local p = Data.Camera.poses[name]
	local aim = add(D, { 0, p.aimY, 0 })
	return add(aim, scale(poseDir(yawDeg or 0), p.d)), aim
end

-- Push from a pose of distance d0 / aim height aimY0 to P: (dist, aimY, fov).
function Logic.PushAt(u: number, d0: number?, aimY0: number?): (number, number, number)
	u = clamp01(u)
	local c = Data.Camera
	d0 = d0 or c.poses.M.d
	local d = (d0 :: number) + (c.pushEnd - (d0 :: number)) * u * u
	return d,
		lerp(aimY0 or c.poses.M.aimY, c.poses.P.aimY, Logic.QuadOut(u)),
		c.fovScene - (c.fovScene - c.fovPush) * u * u
end

function Logic.OrbitYaw(u: number): number
	return Data.Camera.orbitYaw * math.sin(math.pi * Logic.Smootherstep(u))
end

function Logic.BlendIn(k: number): number
	return Logic.Smoothstep(k / Data.BLEND_IN)
end

-- Active camera shot at tau: (shot, u). rarity nil = the pre-known move player -> W.
local PREKNOWN = table.freeze({ table.freeze({ 0, Data.PREKNOWN_SHOT, "player", "W" }) })
function Logic.ShotAt(rarity: string?, tau: number): ({ any }, number)
	local shots = if rarity and Data.Rarities[rarity] then Data.Rarities[rarity].camera else PREKNOWN
	for _, s in shots do
		if tau < s[2] then
			return s, clamp01((tau - s[1]) / (s[2] - s[1]))
		end
	end
	return shots[#shots], 1
end

-- Camera (pos, aim, fov, kind, u) in L at tau. kind: "player" | "move" | "push" | "orbit" | "hold".
function Logic.CameraAt(rarity: string?, tau: number, ctx: CameraCtx): (Vec, Vec, number, string, number)
	local D = ctx.D
	local player = ctx.player
	local fovScene = Data.Camera.fovScene
	if ctx.reduced then
		if tau < Data.Reduced.cutToM and player then
			return player.pos, player.aim, player.fov, "player", 0
		end
		local pos, aim = Logic.Pose("M", D)
		return pos, aim, fovScene, "hold", 1
	end
	local shot, u = Logic.ShotAt(rarity, tau)
	local from, to, kind = shot[3], shot[4], shot[5]
	if kind == "push" then
		local p = Data.Camera.poses[from]
		local d, aimY, fov = Logic.PushAt(u, p.d, p.aimY)
		local aim = add(D, { 0, aimY, 0 })
		return add(aim, scale(poseDir(0), d)), aim, fov, "push", u
	elseif kind == "orbit" then
		local pos, aim = Logic.Pose(from, D, Logic.OrbitYaw(u))
		return pos, aim, fovScene, "orbit", u
	end
	local p1, a1 = Logic.Pose(to, D)
	local p0, a0, f0
	if from == "player" then
		if player == nil then
			return p1, a1, fovScene, "hold", 1
		end
		p0, a0, f0 = player.pos, player.aim, player.fov
	else
		p0, a0 = Logic.Pose(from, D)
		f0 = fovScene
	end
	if from == to then
		return p1, a1, fovScene, "hold", u
	end
	local e = if from == "player" then Logic.QuadOut(u) else Logic.SineInOut(u)
	return vlerp(p0, p1, e), vlerp(a0, a1, e), lerp(f0, fovScene, e), "move", u
end

-- Comets -------------------------------------------------------------------------------------------------------------

-- Where comet c is at orbit clock s (offset from the die centre in L, station scale 1) and its orbit plane's normal. climb
-- (0..1) tips the plane from its idle tilt to its climb tilt; spread multiplies the radius.
function Logic.CometPoint(c: any, s: number, climb: number, spread: number): (Vec, Vec)
	local a, r = math.rad(c.phase) + c.rate * s, c.r * spread
	local tilt = math.rad(lerp(c.tilt, c.climb, Logic.Smoothstep(climb)))
	local plane = mulMM(axisAngle({ 0, 1, 0 }, math.rad(c.yaw)), axisAngle({ 0, 0, 1 }, tilt))
	return mulMV(plane, { math.cos(a) * r, 0, math.sin(a) * r }), mulMV(plane, { 0, 1, 0 })
end

-- Trail lifetime so that a ribbon covers the same share of its circle at any speed (more of it as the climb builds).
function Logic.CometLife(c: any, mult: number, climb: number): number
	local A = Data.CometArc
	return math.min(math.rad(lerp(A.idle, A.climb, clamp01(climb))) / (c.rate * mult), A.maxLife)
end

-- Seconds of the rarity's climax burst.
function Logic.RadialAt(rarity: string): number
	for _, e in Data.Rarities[rarity].fx do
		if e[2] == "radial" then
			return e[1]
		end
	end
	return math.huge
end

-- Radius multiplier and opacity of the comets at tau: gathered into the die just before the burst, thrown out and gone after
-- it. Secret keeps them: they come back, close in a step with every heartbeat and fall into the die with the camera.
function Logic.CometSpread(rarity: string?, tau: number, reduced: boolean?): (number, number)
	if rarity == nil or reduced then
		return 1, 1
	end
	local C, at = Data.CometClimax, Logic.RadialAt(rarity)
	if tau < at then
		local u = clamp01((tau - at + C.gather) / C.gather)
		return lerp(1, C.core, u * u), 1
	end
	local u = Logic.QuadOut((tau - at) / C.fling)
	if rarity == "Secret" then
		local held = 1
		for _, beat in Data.Rarities.Secret.beats do
			held -= C.secretStep * Logic.Smoothstep((tau - beat) / 0.25)
		end
		local fall =
			clamp01((tau - Data.Rarities.Secret.beats[3]) / (Data.Rarities.Secret.cut - Data.Rarities.Secret.beats[3]))
		return lerp(lerp(C.core, held, u), C.core, fall * fall), 1
	end
	return lerp(C.core, C.out, u), 1 - u
end

-- Die ------------------------------------------------------------------------------------------------------------------

-- Tumble axis at orbit clock s: normalize(0.35, 1, 0.2) (turn = 0: fixed, so the spin never changes sense).
function Logic.TumbleAxis(s: number): Vec
	return mulMV(axisAngle({ 0, 1, 0 }, Data.Tumble.turn * s), unit(Data.Tumble.axis))
end

function Logic.TumbleStep(R: Mat, axis: Vec, omega: number, dt: number): Mat
	return mulMM(axisAngle(axis, omega * dt), R)
end

-- Face lock target: the die axis (column of R, either sign) most aligned with camDir turned onto camDir.
function Logic.FaceLock(R: Mat, camDir: Vec): Mat
	local d = unit(camDir)
	local best, bestDot = { R[1], R[4], R[7] }, -math.huge
	for j = 1, 3 do
		local col = { R[j], R[3 + j], R[6 + j] }
		for _, sgn in { 1, -1 } do
			local c = scale(col, sgn)
			local k = dot(c, d)
			if k > bestDot then
				best, bestDot = c, k
			end
		end
	end
	return mulMM(minRot(best, d), R)
end

function Logic.FaceLockWeight(u: number): number
	return Logic.Smoothstep(u / Data.Camera.faceLockU)
end

-- Pips ---------------------------------------------------------------------------------------------------------------

local function luminance(hex: string): number
	local h = hex:gsub("#", "")
	local sum = 0
	local weights = { 0.2126, 0.7152, 0.0722 }
	for i = 0, 2 do
		local c = (tonumber(h:sub(i * 2 + 1, i * 2 + 2), 16) or 0) / 255
		c = if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
		sum += c * weights[i + 1]
	end
	return sum
end

function Logic.Contrast(a: string, b: string): number
	local la, lb = luminance(a), luminance(b)
	if la > lb then
		la, lb = lb, la
	end
	return (lb + 0.05) / (la + 0.05)
end

-- Pip colour for a surface: dark or light, whichever has the higher WCAG contrast.
function Logic.PipColour(surface: string): string
	return if Logic.Contrast(surface, Data.PIP_DARK) >= Logic.Contrast(surface, Data.PIP_LIGHT)
		then Data.PIP_DARK
		else Data.PIP_LIGHT
end

-- The Secret void (Data.SecretVoid) -----------------------------------------------------------------------------------

local function span(tau: number, r: { number }): number
	return clamp01((tau - r[1]) / (r[2] - r[1]))
end

-- Lights out: the share of the lobby's light left, the transparency of the black sheet behind the station, and the zoom of the heartbeat 0..1.
function Logic.LightsAt(tau: number): (number, number, number)
	local V = Data.SecretVoid
	local dim, veil, kick = 1, 1, 0
	for i, beat in Data.Rarities.Secret.beats do
		local u = Logic.QuadOut((tau - beat) / 0.35)
		dim, veil = lerp(dim, V.dim[i], u), lerp(veil, V.veil[i], u)
		local k = tau - beat
		if k >= 0 then
			kick = math.max(kick, clamp01(k / 0.07) * (1 - clamp01((k - 0.07) / 0.4)) ^ 2)
		end
	end
	return dim, veil, kick
end

-- The cut of light: how far it has crossed the screen and how far the halves have parted, both 0..1.
function Logic.SlashAt(tau: number): (number, number)
	local open = span(tau, Data.SecretVoid.open)
	return Logic.QuadOut(span(tau, Data.SecretVoid.slash)), open * open * open
end

-- Camera in the void: position, aim, fov (the die is the origin).
function Logic.VoidCamera(tau: number): (Vec, Vec, number)
	local keys = Data.SecretVoid.camera
	local a, b = keys[1], keys[1]
	for i = 2, #keys do
		if tau >= keys[i - 1][1] then
			a, b = keys[i - 1], keys[i]
		end
	end
	local u = if a == b then 0 else clamp01((tau - a[1]) / (b[1] - a[1]))
	u = if a[1] >= Data.SecretVoid.shatter then Logic.QuadOut(u) else Logic.SineInOut(u) -- thrown back by the break
	local d, yaw = lerp(a[2], b[2], u), math.rad(lerp(a[3], b[3], u))
	return { math.sin(yaw) * d, lerp(a[4], b[4], u), math.cos(yaw) * d },
		{ 0, lerp(a[5], b[5], u), 0 },
		lerp(a[6], b[6], u)
end

-- Spin of the die in the void (radians): the black one drifts, the real one whirls out of the break and settles.
function Logic.VoidSpin(tau: number): number
	local age = tau - Data.SecretVoid.shatter
	return if age < 0 then 0.5 * age else 0.5 * age + 9 * (1 - math.exp(-2.6 * age))
end

-- Shard i of the broken shell, age seconds after the break: offset from the die's centre. Fast out, then it hangs in the air.
function Logic.ShardAt(i: number, age: number): Vec
	local n = Data.SecretVoid.shards
	local y = 1 - 2 * (i - 0.5) / n -- golden spiral: even over the sphere
	local ring, a = math.sqrt(1 - y * y), i * 2.39996
	local reach = 5 + (9 + 11 * ((i * 7) % n) / n) * (1 - math.exp(-4.5 * age)) + 0.8 * age
	return { math.cos(a) * ring * reach, y * reach, math.sin(a) * ring * reach }
end

return Logic
