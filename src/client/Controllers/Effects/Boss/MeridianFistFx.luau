-- Fist Demon (W2B2): cyan ghost fists, pink and cyan compass needles on dark stone, faultline shards. Props: tools/dice_props/FIS.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local CYAN, PINK = hex("40E4F5"), hex("FF3D66")
local K = require(script.Parent.BossFxKit)(
	"MeridianFistFx",
	{ pale = hex("DFFBFF"), main = CYAN, deep = hex("0B5A78"), rock = hex("2A3A66") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local CYAN_BITS = { { 0, hex("E6FDFF") }, { 0.4, CYAN }, { 1, hex("0B5A78") } }
local PINK_BITS = { { 0, hex("FFD5DE") }, { 0.4, PINK }, { 1, hex("7A0A2E") } }
local DRUM = { 0.5, 0.95, 1.33, 1.65, 1.92, 2.15, 2.35, 2.52 } -- his fists on the ground (tools/enemies/anim/DrumbeatFiend.py)

local function cellAt(info, cell)
	return floor(Layout.CellPosition(cell, info.Seat, info.Arena))
end

local function chestOf(rig)
	return RigJoint.Position(rig, "Chest") or floor(rig.model:GetPivot().Position) + up * 7
end

-- 1. Meridian Compass: a compass is stamped into the ground under him and one closes round each of three dice ---------------------------------

local function compassWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, wheel, needles = K.tall(rig), s:prop("FisWheel"), s:orbit("FisNeedle", 8)
		s:emit({ K.motes(CYAN_BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			-- the wheel stands behind him, then tips over and lies down under the stamp
			local tip = snap((u - 0.8) / 0.2)
			wheel(
				K.view(pos + (up * (7 - 6.7 * tip) - Vector3.zAxis * 3 * (1 - tip)) * k)
					* CFrame.Angles(math.pi / 2 * tip, 0, 0),
				{ s = 0.95 * k * back(math.min(t / 0.45, 1)), roll = turn * 1.3 * (1 - tip) },
				t * 4
			)
			needles(
				CFrame.new(pos + up * (1 + 2 * u)),
				(10 - 4 * u) * k,
				-turn * 2,
				{ s = 0.9 * k, yaw = math.pi },
				t * 3
			)
		end
	end)
end

local function compassCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	K.feel("Play", "SlamLight")
	prop(
		CFrame.new(pos + up * 0.3),
		"FisWheel",
		keys({
			{ 0, { lean = math.pi / 2, s = 0.95 } },
			{ 0.3, { s = 1.7, roll = 0.6 }, "out" },
			{ 1, { s = 2, roll = 0.9, y = -0.6 }, "line" },
		}, 0.01, 0.45),
		0.8,
		{ k = k }
	)
	K.crater(pos, 18, 7, CYAN, 1.4)
	K.wave(pos, "RingThick", PINK, 30 * k, 0.5)
	K.play({ K.embers(22, 26, 1.2), K.glow(CYAN, 16), K.dust(8, 7) }, pos + up * 2)
	for i, cell in data.Cells or {} do
		local target = cellAt(info, cell)
		scene(0.34 + 0.06 * i, function(s) -- a needle shows the way
			local put = s:prop("FisNeedle")
			return function(t)
				local u = math.clamp((t - 0.06 * i) / 0.32, 0, 1)
				local at = pos:Lerp(target, u) + up * (1.5 + 6 * u * (1 - u))
				put(
					CFrame.lookAt(at, target + up * (1.5 - 8 * (u - 0.5))),
					{ s = 1.7, roll = t * 14 },
					if u > 0 then 1 else 0
				)
			end
		end)
		K.hold(CFrame.new(target), "FisCompass", data.Seconds or 7, {
			k = 0.84,
			delay = 0.3 + 0.06 * i,
			cell = cell,
			id = data.ObjectId,
			every = 6,
			motion = hover({}, { laps = if i % 2 == 0 then 1 else -1 }),
		})
		after((0.32 + 0.06 * i) / Clock.Mult(), function()
			K.wave(target, "RingThin", CYAN, 13, 0.4)
			K.fling(target + up, "FisChip", 5, 9, 12, 0.9)
			K.play({ K.embers(10, 16, 1), K.dust(3, 3) }, target + up)
		end)
	end
end

-- 2. Pulse Step: every drum beat sends chevrons and rings outwards; unbroken, all of the lane runs in his rhythm -----------------------------

local function beatRing(pos, k, n)
	local pink = n % 2 == 0
	K.wave(pos, "RingThick", if pink then PINK else CYAN, (14 + 1.6 * n) * k, 0.45)
	K.play({ K.embers(5 + n, 14 + n, 1, if pink then PINK_BITS else CYAN_BITS), K.dust(4, 3) }, pos + up)
	K.feel("Shake", 0.08 + 0.02 * n)
	for i = 1, if K.low() then 3 else 6 do
		prop(
			CFrame.new(pos) * CFrame.Angles(0, tau * (i + n * 0.5) / 6, 0),
			if pink then "FisChevron" else "FisChevronB",
			keys({
				{ 0, { z = -3.5, s = 0.5 } },
				{ 0.6, { z = -9 - 0.4 * n, s = 0.95 }, "out" },
				{ 1, { z = -10.5 - 0.4 * n, y = -0.6 } },
			}, 0.05, 0.5),
			0.55,
			{ k = k }
		)
	end
end

local function pulseWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, orbs, chips, beat = K.tall(rig), s:orbit("FisOrb", 6), s:orbit("FisChip", 8), 0
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else 1.2 * t + 0.9 * t * t
			if not s.fade and DRUM[beat + 1] and t >= DRUM[beat + 1] * seconds / 3 then
				beat += 1
				beatRing(pos, k, beat)
			end
			local kick = if beat > 0 then math.max(0, 1 - (t - DRUM[beat] * seconds / 3) / 0.2) else 0
			orbs(
				CFrame.new(pos + up * (1.5 + 2.2 * kick) * k),
				(8.5 - 2 * u) * k,
				turn,
				{ s = (0.9 + 0.35 * kick) * k },
				t * 3
			)
			chips(
				CFrame.new(pos + up * (4 + 5 * u + 1.2 * kick) * k),
				(6.5 + kick) * k,
				-turn * 1.2,
				{ s = 0.9 * k },
				t * 3
			)
		end
	end)
end

local function hasten(e, seconds)
	K.ride(e, seconds, function(s)
		local a, b, host = s:prop("FisChevron"), s:prop("FisChevronB"), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(PINK_BITS, 7, 0.8, 1) }, Vector3.zero, host)
		local last, way = nil, Vector3.zAxis
		return function(t, u, at)
			if last then
				local step = Vector3.new(at.X - last.X, 0, at.Z - last.Z)
				way = if step.Magnitude > 0.01 then step.Unit else way
			end
			last = at
			host.CFrame = CFrame.new(at)
			local foot, on = floor(at), math.min(snap(t / 0.25), (1 - u) * 8)
			local run = if still() then 0.3 else (t * 2.6) % 1
			for i, put in { a, b } do -- they run in under its feet from behind
				local v = (run + 0.5 * (i - 1)) % 1
				put(
					CFrame.lookAt(foot, foot + way) * CFrame.new(0, 0.05, 5.4 - 4 * v),
					{ s = 0.55 + 0.25 * v },
					on * math.min(1, 5 * v, 4 * (1 - v))
				)
			end
		end
	end)
end

local function pulseCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.feel("Play", "RushImpact")
	K.crater(pos, 18, 8, PINK, 1.4)
	for i, color in { CYAN, PINK, CYAN } do
		K.wave(pos, "RingThick", color, (22 + 10 * i) * k, 0.5, 0.09 * (i - 1))
	end
	K.play({ K.embers(24, 32, 1.3), K.embers(14, 26, 1.2, PINK_BITS), K.glow(PINK, 20), K.dust(8, 7) }, pos + up * 3)
	local at = K.stance(rig, pos)
	for i = 1, 5 do -- the trail he bursts out of
		prop(
			at * CFrame.new(0, 0.1, 1.5 + 3.1 * i),
			if i % 2 == 0 then "FisChevron" else "FisChevronB",
			keys({
				{ 0, { z = 5, s = 0.8 } },
				{ 0.25, { z = 0, s = 1.5 }, "out" },
				{ 1, { z = -1.2, s = 1.6, y = -0.4 }, "line" },
			}, 0.05, 0.6),
			0.9,
			{ k = k, delay = 0.03 * (5 - i) }
		)
	end
	for i, e in K.lane(info.Seat, if K.low() then 5 else 10) do
		after(0.04 * i, function()
			hasten(e, data.Seconds or 5)
		end)
	end
end

-- 3. Sky Hammer: giant ghost fists fall on the three best dice and leave them in a crater of splinters ------------------------------------------

local function hammerWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, fist, sigil = K.tall(rig), s:prop("FisHammer"), s:sprite("RingThick", CYAN)
		s:emit({ K.motes(CYAN_BITS, 22, 1.1) }, floor(info.Position) + up)
		return function(t, u)
			local pos = floor(info.Position)
			local grown = back(math.clamp(u / 0.5, 0, 1))
			fist(K.view(pos + up * (15 + 3 * snap(u) - 2 * snap((u - 0.9) / 0.1)) * k - Vector3.zAxis * 2), {
				s = 1.05 * k * math.max(grown, 0.01),
				yaw = if still() then 0 else 0.25 * math.sin(t * 5),
				roll = 0.05 * math.sin(t * 40) * u,
			}, u * 5)
			sigil(CFrame.new(pos + up * 0.05), (22 - 8 * u) * k, u)
		end
	end)
end

local function hammerCast(info)
	local data = info.Info or {}
	K.feel("Play", "SlamLight")
	K.crater(floor(info.Position), 16, 6, CYAN, 1.2)
	K.play({ K.embers(16, 24, 1.2), K.dust(7, 6) }, floor(info.Position) + up)
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.12 + 0.11 * i
		prop(
			K.view(target + up * (K.DIE_TOP + 2.5)),
			"FisHammer",
			keys({
				{ 0, { y = 34, s = 1.15, sy = 1.15 } },
				{ 0.2, { y = 0, sy = 1 }, "in" },
				{ 0.25, { sy = 0.78 } },
				{ 0.34, { sy = 1 }, "back" },
				{ 0.7, { y = 0.1 } },
				{ 1, { y = 7, s = 0.5 }, "in" },
			}, 0.02, 0.85),
			0.85,
			{ delay = wait }
		)
		K.hold(
			CFrame.new(target) * CFrame.Angles(0, i * 1.1, 0),
			"FisImpact",
			data.Seconds or 4,
			{ k = 0.84, delay = wait + 0.16, cell = cell }
		)
		after((wait + 0.17) / Clock.Mult(), function()
			K.feel("Play", if i == 1 then "SlamHeavy" else "SlamLight")
			K.crater(target, 13, 5, CYAN, 1.2)
			K.wave(target, "RingThick", CYAN, 17, 0.4)
			K.fling(target + up, { "FisSlab", "FisChip" }, 7, 11, 14, 0.75)
			K.play({ K.embers(16, 26, 1.2), K.glow(CYAN, 14), K.dust(5, 5) }, target + up * 2)
		end)
	end
end

-- 4. Faultline Kick: the kick splits the ground, the crack runs under both dice of a pair and throws them across --------------------------------

local function faultWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, spikes, crack = K.tall(rig), s:orbit("FisNeedle", 6), s:sprite("W2GroundCrack", PINK)
		s:emit({ K.motes(PINK_BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos = floor(info.Position)
			crack(CFrame.new(pos + up * 0.05), 13 * k * snap(u), u)
			spikes(
				CFrame.new(pos + up * (0.8 + 4 * snap(u))),
				(9 - 4.5 * u * u) * k,
				if still() then 0 else 4 * t * t,
				{ s = 1.1 * k, yaw = math.pi, lean = 0.5 },
				t * 4
			)
		end
	end)
end

-- Slabs and shards break up one after the other from a to b.
local function faultline(a, b, k, delay, seconds)
	local span = b - a
	local count = math.clamp(math.round(span.Magnitude / (5.4 * k)), 1, if K.low() then 3 else 7)
	for i = 1, count do
		prop(
			CFrame.lookAt(a, b)
				* CFrame.new(0, 0, -span.Magnitude * (i - 0.5) / count)
				* CFrame.Angles(0, if i % 2 == 0 then math.pi else 0, 0),
			"FisFault",
			keys({
				{ 0, { y = -4, s = 0.9 } },
				{ 0.12, { y = 0.5, s = 1 }, "back" },
				{ 0.18, { y = 0 } },
				{ 0.75, { y = 0 } },
				{ 1, { y = -4.5 }, "in" },
			}, 0.02, 0.98),
			seconds,
			{ k = k, delay = delay + 0.035 * i }
		)
	end
end

local function faultCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos, cells = floor(info.Position), data.Cells or {}
	K.feel("Play", "SlamHeavy")
	K.play({ K.embers(22, 30, 1.3, PINK_BITS), K.glow(PINK, 16), K.dust(9, 8) }, pos + up * 2)
	K.wave(pos, "RingThick", PINK, 26 * k, 0.45)
	if cells[1] then
		local first = cellAt(info, cells[1])
		faultline(pos + (first - pos).Unit * 4 * k, first, 0.9, 0, 1.3)
	end
	for i = 1, #cells - 1, 2 do
		local a, b, wait = cellAt(info, cells[i]), cellAt(info, cells[i + 1]), 0.18 + 0.08 * i
		faultline(a, b, 0.62, wait, 1.4)
		for half = 0, 1 do -- a chevron carries each die half a turn round the middle
			prop(
				CFrame.lookAt((a + b) / 2 + up * 0.6, b + up * 0.6) * CFrame.Angles(0, math.pi * half, 0),
				if half == 0 then "FisChevron" else "FisChevronB",
				function(u)
					local turn = math.pi * u * u * (3 - 2 * u)
					local r = (b - a).Magnitude / 2
					return {
						x = r * math.sin(turn),
						z = r * math.cos(turn),
						yaw = turn - math.pi / 2,
						s = 0.9 * math.min(1, 8 * u + 0.2),
						a = math.min(1, 5 * (1 - u)),
					}
				end,
				0.6,
				{ delay = wait }
			)
		end
		for _, at in { a, b } do
			after((wait + 0.5) / Clock.Mult(), function()
				K.feel("Shake", 0.2)
				K.fling(at + up, { "FisSlab", "FisNeedle" }, 6, 10, 13, 0.7)
				K.play({ K.embers(12, 20, 1.1, PINK_BITS), K.dust(4, 4) }, at + up)
			end)
		end
	end
end

-- Standing look, entrance, phases, death --------------------------------------------------------------------------------------------------

-- Ghost fists circle him, one or two more with every phase, and small pink beads between them.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(if phase == 3 then PINK_BITS else CYAN_BITS, 3 + 3 * phase, 0.9) }, Vector3.zero, host)
		local fists, beads = {}, s:orbit("FisOrb", 2 + phase)
		for i = 1, 1 + phase do
			fists[i] = s:prop("FisGhost")
		end
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up * 2)
			for i, put in fists do -- upright ellipse round him, knuckles to the viewer, each jabs in turn
				local a = time * 0.7 + tau * i / #fists
				local jab = math.max(0, math.sin(time * 2.2 + tau * i / #fists)) ^ 6
				put(
					K.view(pos + Vector3.new(math.cos(a) * 7.4, 7 + math.sin(a) * 4.4, 1 + 1.6 * jab) * k),
					{ s = 0.78 * k * back(math.min(t / 0.5, 1)) * (1 + 0.12 * jab), roll = 0.2 * math.cos(a) },
					t * 3
				)
			end
			beads(
				CFrame.new(pos + up * 6.5 * k) * CFrame.Angles(0.3, 0, 0.25),
				6 * k,
				-time * 0.9,
				{ s = 0.5 * k },
				t * 3
			)
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	after(0.26, function() -- his fist hits the floor and a ring of basalt jumps up round him
		K.feel("Play", "SlamHeavy")
		for i = 1, 8 do
			local a = tau * (i + 0.5) / 8
			local front = math.max(0, math.sin(a)) -- low towards the viewer
			prop(
				CFrame.new(pos + Vector3.new(math.cos(a), 0, math.sin(a)) * 9 * k)
					* CFrame.Angles(0, -a + math.pi / 2, 0),
				"FisPillar",
				keys({
					{ 0, { y = -5.5, s = 1 } },
					{ 0.12, { y = 1.2 - 2.6 * front }, "out" },
					{ 0.2, { y = 0.2 - 2.6 * front }, "inout" },
					{ 0.75, { y = 0.2 - 2.6 * front } },
					{ 1, { y = -6 }, "in" },
				}, 0.01, 0.99),
				2.4,
				{ k = (0.95 + 0.2 * (i % 2)) * k, real = true, delay = 0.02 * (i % 4) }
			)
		end
		K.crater(pos, 24, 9, CYAN, 2.4)
		K.wave(pos, "RingThick", CYAN, 30 * k, 0.5)
		K.play({ K.embers(28, 30, 1.3), K.glow(PINK, 20, 0.6), K.dust(10, 9) }, pos + up * 2)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "PhaseChange")
	scene(1.6, function(s) -- the great compass opens behind him, a ghost fist at every corner
		local wheel, fists =
			s:prop("FisWheel"), { s:prop("FisGhost"), s:prop("FisGhost"), s:prop("FisGhost"), s:prop("FisGhost") }
		return function(t, u)
			local open, shown = back(math.min(t / 0.4, 1)), (1 - u) * 5
			local at = K.view(pos + (up * 7.5 - Vector3.zAxis * 3.5) * k)
			wheel(at, {
				s = (1.05 + 0.1 * phase) * k * math.max(open, 0.01),
				roll = (if still() then 0 else 1) * (1.4 * t + 2 * (1 - open)),
			}, shown)
			for i, put in fists do
				local a = tau * (i - 0.5) / 4
				put(at, {
					x = math.cos(a) * 9.5 * open * k,
					y = math.sin(a) * 7 * open * k,
					z = -1.5,
					s = 1.35 * k * math.max(open, 0.01),
				}, shown)
			end
		end
	end, true)
	K.crater(pos, 20, 8, CYAN, 1.5)
	K.fling(pos + up * 6, { "FisOrb", "FisChip" }, 14, 16, 17, 0.9)
	K.wave(pos, "RingThick", PINK, 32 * k, 0.6)
	K.play({ K.embers(28, 32, 1.4), K.glow(CYAN, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k, chest = floor(e.part.Position), K.tall(e.rig), chestOf(e.rig)
	K.feel("Play", "BossDeath")
	K.play({ K.glow(PINK, 16, 0.6), K.embers(20, 22, 1.2) }, chest)
	K.fling(chest, { "FisOrb", "FisChip" }, 10, 13, 16, 0.8)
	after(1.32, function()
		K.feel("Play", "SlamHeavy")
		K.fling(pos + up * 4, { "FisSlab", "FisNeedle" }, 14, 15, 19, 1.3 * k, nil, 1.6)
		K.fling(pos + up * 3, { "FisOrb", "FisChip" }, 14, 19, 18, 1, nil, 1.4)
		K.crater(pos, 20, 6, CYAN, 1.8)
		K.wave(pos, "RingThick", CYAN, 32 * k, 0.6)
		K.play(
			{ K.embers(30, 34, 1.5), K.embers(18, 28, 1.3, PINK_BITS), K.dust(10, 9), K.glow(PINK, 24, 0.6) },
			pos + up * 3
		)
	end)
end

return K.Module({
	Windup = {
		MeridianCompass = compassWindup,
		PulseStep = pulseWindup,
		SkyHammer = hammerWindup,
		FaultlineKick = faultWindup,
	},
	Cast = { MeridianCompass = compassCast, PulseStep = pulseCast, SkyHammer = hammerCast, FaultlineKick = faultCast },
	Fade = { MeridianCompass = 0.06, PulseStep = 0.25 },
	Top = { MeridianSeal = 3.4, PulseCore = 6.4 },
	Looks = {
		MeridianSeal = K.stand(
			"FisDial",
			{ k = 0.62, every = 3, motion = hover({ y = 2.7 }, { bob = 0.2, turn = 0.3 }) }
		),
		PulseCore = K.stand("FisCore", {
			k = 0.95,
			every = 0.55,
			motion = function(u) -- it beats like his drum
				return { s = 1 + 0.06 * (1 - u) ^ 3 }
			end,
			more = function(s, foot)
				s:emit({ K.motes(PINK_BITS, 8, 1) }, foot + up)
				return function() end
			end,
		}),
	},
	Shards = { MeridianSeal = { "FisSlab", WHITE, 0.8 }, PulseCore = { "FisChip", WHITE, 1.3 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.42, [3] = 0.72 },
	Phase = phaseUp,
	Death = death,
})
