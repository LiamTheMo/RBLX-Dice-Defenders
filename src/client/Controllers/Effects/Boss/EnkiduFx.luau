-- Enkiru (RB12, raids "Walls of Uruk" and "The Black Flood", kit Enkidu): the clay wanderer behind die S10: two fists, one for a row and one for a column, a herd
-- that tramples dice and runs with his people, a hill that wakes and covers everybody on the roads. Props: tools/dice_props/CLW.py, the animals
-- from S10.py (the die's own); the picture they follow: Assets/Models/Dice/_overhaul_v3/uruk/RB12_Enkidu.png.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local CLAY, SAND, LEAF, GOLD = hex("C9694A"), hex("F3D2AC"), hex("9BE04A"), hex("FFC24A")
local K = require(script.Parent.BossFxKit)(
	"EnkiduFx",
	{ pale = SAND, main = LEAF, deep = hex("4A7A32"), rock = hex("B0593C") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2
local COLS = 5

local BITS = { { 0, hex("EFFFC0") }, { 0.4, LEAF }, { 1, hex("3C6828") } }
local DUST = { { 0, SAND }, { 0.5, CLAY }, { 1, hex("5A3524") } }
local SCRAPS = "ClwRock"

local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", SAND, 14 * k, 0.35)
	K.fling(target + up, SCRAPS, 7, 11, 14, 0.62 * k)
	K.prop(K.view(target), "EnkBurst", Motion.pop(K.DIE_TOP, 1.5 * k, { at = 0.2 }), 0.45)
	K.play({ K.embers(12, 22, 1, DUST), K.dust(6, 4) }, target + up * 2)
end

-- The land answers him: a ring of light with grass and daisies runs out from his feet. step(position, k, u, time, shown)
local function soil(s)
	local ring = s:prop("ClwRing")
	return function(pos, k, u, time, shown)
		ring(
			CFrame.new(pos + up * 0.1),
			{
				s = (0.6 + 0.5 * snap(u)) * k,
				sy = snap(u * 1.6) * (1 + 0.08 * math.sin(time * 4)),
				yaw = time * (0.2 + 0.8 * u),
			},
			u * 5 * (shown or 1)
		)
	end
end

-- A bound of an animal: height and pitch at `beat` (bounds run so far).
local function gallop(beat)
	local q = beat % 1
	return math.sin(math.pi * q), 0.28 * math.cos(math.pi * q)
end

-- 1. Twin Fists, his cut: one fist of clay goes down a row, the other down a column ----------------------------------------------------------------

local function fistsWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, put = K.tall(rig), soil(s)
		local left, right, stones = s:prop("ClwFistL"), s:prop("ClwFistR"), s:orbit(SCRAPS, 6)
		s:emit({ K.motes(DUST, 20, 1.1) }, floor(info.Position) + up * 4)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			put(pos, k, u, time)
			local high = (3 + 11 * snap(u * 1.3)) * k -- two more fists climb out of the ground beside his own
			for i, fist in { left, right } do
				local side = if i == 1 then -1 else 1
				fist(
					CFrame.new(pos + Vector3.new(side * (8.4 - 1.5 * u) * k, high, 0))
						* CFrame.Angles(-math.pi / 2, 0, 0),
					{ s = 0.8 * k * math.max(back(math.min(u * 2, 1)), 0.01), roll = side * 0.2 * math.sin(time * 9) },
					u * 5
				)
			end
			stones(
				CFrame.new(pos + up * (1.5 + 4 * u) * k),
				(9 - 2 * u) * k,
				time * 2.2,
				{ s = 0.7 * k, yaw = time * 3 },
				u * 4
			)
		end
	end)
end

-- What holds a die back: his ring closes round it.
local function hold(foot, seconds, wait, cell, i)
	K.held(seconds, wait, cell, nil, function(s)
		local ring = s:prop("ClwRing")
		return function(t, grown, left)
			local time = if still() then 0 else t
			ring(
				CFrame.new(foot + up * 0.1),
				{
					s = 0.38 * math.max(back(grown) * left, 0.01),
					sy = 0.5 + 0.03 * math.sin(time * 3),
					yaw = i + time * 0.5,
				},
				grown * 4 * left
			)
		end
	end)
end

local function punch(info, cells, key, seconds, wait)
	K.later(wait, function()
		K.sweep(info, cells, 0.4, function(s)
			local fist, trail = s:prop(key), s:ribbon("SoftGlow", GOLD)
			return function(at, t, shown)
				local lift = K.DIE_TOP + 0.9
				fist(at * CFrame.new(0, lift, 0), { s = 0.86, roll = 0.12 * math.sin(t * 30) }, shown)
				trail((at * CFrame.new(0, lift, 14)).Position, (at * CFrame.new(0, lift, 3)).Position, 0, 1, 8, shown)
			end
		end, function(foot, at, cell, i)
			hold(foot, seconds, at, cell, i)
			K.later(at, function()
				strike(foot, 1.1)
				K.crater(foot, 12, 3, CLAY, 1.1)
			end)
		end)
	end)
end

local function fistsCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	K.crater(pos, 30 * k, 10, CLAY, 1.7)
	K.wave(pos, "RingThick", SAND, 40 * k, 0.5)
	K.play({ K.embers(30, 32, 1.3, DUST), K.dust(10, 8) }, pos + up * 3)
	punch(info, data.Cells or {}, "ClwFistR", data.Seconds or 4, 0)
	for _, also in data.Also or {} do
		if also.Op == "Slash" then
			punch(info, also.Cells or {}, "ClwFistL", also.Seconds or data.Seconds or 4, 0.18)
		end
	end
end

-- 2. Wild Herd: the clay under his hands gets up and runs: over dice, which stand in their dust, and with everybody who comes down his roads ----------------------------

local function herdWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, put, herd = K.tall(rig), soil(s), {}
		for i = 1, 5 do
			herd[i] = s:prop(if i == 1 then "EnkBull" else "EnkGazelle")
		end
		s:emit({ K.motes(BITS, 22, 1.1) }, floor(info.Position) + up * 3)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			put(pos, k, u, time)
			for i, beast in herd do -- they climb out of the ground one by one and circle him, faster and faster
				local own = math.clamp(u * 2.2 - 0.22 * i, 0, 1)
				local a = i / 5 * tau + time * (0.8 + 2.4 * u)
				local at = pos + Vector3.new(math.sin(a), 0, math.cos(a)) * 9.5 * k
				local hop, pitch = gallop(time * 2.6 + i * 0.37)
				beast(CFrame.lookAt(at, at + Vector3.new(math.cos(a), 0, -math.sin(a))), {
					s = 0.85 * k * math.max(snap(own), 0.01),
					y = (1.5 * hop * own - 3 * (1 - own)) * k,
					lean = pitch * own,
				}, own * 4)
			end
		end
	end)
end

-- One animal: from him to the near end of a column, over its dice and out the other side.
local function stampede(info, from, col, key, size, wait)
	local rows = { K.cell(info, col), K.cell(info, col + COLS), K.cell(info, col + 2 * COLS) }
	if (rows[3] - from).Magnitude < (rows[1] - from).Magnitude then
		rows[1], rows[3] = rows[3], rows[1]
	end
	local way = (rows[3] - rows[1]).Unit
	local top = up * (K.DIE_TOP - 0.6)
	local path = { from, rows[1] - way * 3 + top, rows[3] + way * 2 + top, rows[3] + way * 18 }
	local reach = { 0 }
	for i = 2, #path do
		reach[i] = reach[i - 1] + (path[i] - path[i - 1]).Magnitude
	end
	local SPEED = 42
	local function where(d)
		for i = 2, #path do
			if d <= reach[i] or i == #path then
				return path[i - 1]:Lerp(
					path[i],
					math.clamp((d - reach[i - 1]) / math.max(reach[i] - reach[i - 1], 0.1), 0, 1)
				)
			end
		end
		return path[1]
	end
	local seconds = reach[#reach] / SPEED
	scene(wait + seconds, function(s)
		local beast, trail = s:prop(key), s:ribbon("SoftGlow", GOLD)
		return function(t)
			local d = math.max(t - wait, 0) * SPEED
			local at, ahead = where(d), where(d + 3)
			local flat = Vector3.new(ahead.X - at.X, 0, ahead.Z - at.Z)
			local hop, pitch = gallop(d / 9)
			local seen = if t < wait then 0 else math.min((t - wait) * 9, (wait + seconds - t) * 6)
			beast(
				if flat.Magnitude > 0.05 then CFrame.lookAt(at, at + flat) else CFrame.new(at),
				{ s = size, y = 1.7 * hop, lean = pitch },
				seen
			)
			trail(where(math.max(d - 9, 0)) + up, at + up, 0, 0.8, 6, seen * 0.9)
		end
	end)
	for _, foot in rows do -- the dust stands up where the hooves came down
		K.later(wait + (reach[2] + (foot - rows[1]).Magnitude) / SPEED, function()
			K.play({ K.dust(4, 3), K.embers(6, 14, 0.8, DUST) }, foot + up * K.DIE_TOP)
		end)
	end
	return wait + reach[2] / SPEED
end

local function herdCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	K.wave(pos, "RingThick", LEAF, 38 * k, 0.5)
	K.wave(pos, "RingThin", SAND, 48 * k, 0.65, 0.06)
	K.play({ K.embers(28, 32, 1.2, BITS), K.glow(LEAF, 20, 0.5), K.dust(9, 7) }, pos + up * 4)
	K.feel("Shake", 0.2)
	local there = {} -- column -> seconds until its animal gets to the first die
	for i, cell in data.Cells or {} do
		local col = (cell - 1) % COLS + 1
		if not there[col] then
			local bull = next(there) == nil
			there[col] = stampede(
				info,
				pos,
				col,
				if bull then "EnkBull" else "EnkGazelle",
				if bull then 1.3 else 1.1,
				0.07 * (i - 1)
			)
		end
		hold(K.cell(info, cell), data.Seconds or 6, there[col], cell, i)
	end
	for _, also in data.Also or {} do
		if also.Op == "Haste" then
			for i, e in K.near(info.Seat, pos, also.Radius or 60) do -- a gazelle runs at everybody's heels
				K.wear(e, also.Seconds or 6, "EnkGazelle", {
					k = 0.42,
					back = 2.6,
					bits = if i <= 6 then { K.motes(DUST, 6, 0.8, 0.9) } else nil,
					pose = function(t)
						local hop, pitch = gallop(t * 3.2 + i * 0.3)
						return { y = 0.9 * hop, lean = pitch }
					end,
				})
			end
		end
	end
end

-- 3. Waking Mountain: he lifts the land by its shoulders; a hill with horns sits up behind him, and while it stands clay covers everybody on the roads ----------------------

-- Behind him, away from the board; on the near road it sits beside him, or it would stand between the camera and the dice.
local function hillSpot(info, pos, k)
	local out = pos - K.cell(info, 8)
	out = Vector3.new(out.X, 0, out.Z)
	out = if out.Magnitude < 1 then -Vector3.zAxis else out.Unit
	if out.Z > 0.5 then
		out = Vector3.xAxis * (if out.X < 0 then -1 else 1)
	end
	return pos + out * 9 * k
end

local function hillWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, put, hill, stones = K.tall(rig), soil(s), s:prop("ClwHill"), s:orbit(SCRAPS, 7)
		s:emit({ K.motes(DUST, 26, 1.2) }, floor(info.Position) + up * 2)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			put(pos, k, u, time)
			local spot = hillSpot(info, pos, k)
			hill( -- only its brow and the horns so far
				K.view(spot + up * (-18 + 7.5 * snap(u)) * k + Vector3.xAxis * 0.3 * math.sin(time * 40) * u),
				{ s = 0.95 * k },
				u * 6
			)
			stones(
				CFrame.new(spot + up * (0.5 + 6 * u ^ 2) * k),
				9 * k,
				time * 1.4,
				{ s = 1 * k, yaw = time * 2 },
				u * 4
			)
		end
	end)
end

local function hillCast(info, rig)
	local data = info.Info or {}
	local pos, k, seconds = floor(info.Position), K.tall(rig), data.Seconds or 9
	local spot = hillSpot(info, pos, k)
	K.crater(spot, 34 * k, 12, CLAY, 1.8)
	K.wave(pos, "RingThick", LEAF, 44 * k, 0.6)
	K.wave(pos, "RingThin", SAND, 54 * k, 0.75, 0.08)
	K.play({ K.embers(36, 36, 1.5, DUST), K.glow(LEAF, 26, 0.6), K.dust(12, 10) }, spot + up * 6)
	K.held(seconds, 0, nil, data.ObjectId, function(s)
		local hill, stones = s:prop("ClwHill"), s:orbit(SCRAPS, 6)
		return function(t, grown, left)
			local time = if still() then 0 else t
			local breath = math.sin(time * 1.6)
			hill(
				K.view(spot + up * (-10.5 * (1 - back(grown)) - 18 * (1 - left) + 0.15 * breath) * k),
				{ s = 0.95 * k, sy = 1 + 0.02 * breath, lean = 0.05 * snap(grown) + 0.015 * breath },
				left * 5
			)
			stones(
				CFrame.new(spot + up * (6 + 0.8 * breath) * k),
				13.5 * k,
				time * 0.4,
				{ s = 1.1 * k, yaw = time },
				grown * 4 * left
			)
		end
	end)
	for i, e in K.near(info.Seat, pos, 60) do
		K.bind(
			data.ObjectId,
			K.ride(e, seconds, function(s)
				local coat, ring = s:prop("ClwRocks"), s:orbit(SCRAPS, 4)
				return function(t, u, at)
					local time, seen = if still() then 0 else t, math.min(t * 5, (1 - u) * 8)
					local foot = floor(at)
					coat(CFrame.new(foot + up * 0.15), { s = 0.24 * snap(t / 0.3) }, seen)
					ring(CFrame.new(foot + up * 2.6), 2.5, time * 2 + i, { s = 0.6, yaw = time }, seen)
				end
			end)
		)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- A ring of light with grass and daisies lies round him; stones float over it from the second phase on, two giant horns stand beside him in the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring = s:prop("ClwRing")
		local stones = if phase >= 2 then s:orbit(SCRAPS, 2 + 2 * phase) else nil
		local left, right =
			if phase >= 3 then s:prop("ClwHornL") else nil, if phase >= 3 then s:prop("ClwHornR") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(
				CFrame.new(pos + up * 0.1),
				{ s = 0.95 * k * grown, sy = 1 + 0.06 * math.sin(time * 2), yaw = time * 0.15 },
				1
			)
			if stones then
				stones(
					CFrame.new(pos + up * (if phase >= 3 then 13.5 else 9 + math.sin(time * 1.3)) * k),
					(if phase >= 3 then 7 else 8.5) * k,
					time * 0.5,
					{ s = 1.15 * k * grown, y = 0.8 * math.sin(time * 1.7), yaw = time, roll = time * 0.6 },
					t * 3
				)
			end
			if left and right then
				for side, horn in { [1] = left, [-1] = right } do
					horn(
						K.view(pos + Vector3.new(-side * 9.5, -6 * (1 - math.min(grown, 1)), -1.5) * k),
						{ s = 0.72 * k * grown, roll = side * 0.03 * math.sin(time * 2) },
						1
					)
				end
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(
		2.2,
		function(s) -- slabs of clay break up round the fist that comes out of the ground; behind him his animals run by
			local rocks, ring, herd =
				s:prop("ClwRocks"), s:prop("ClwRing"), { s:prop("EnkGazelle"), s:prop("EnkGazelle") }
			return function(t)
				local gone = math.clamp((t - 1.75) / 0.45, 0, 1)
				local out = back(math.clamp((t - 0.12) / 0.3, 0, 1))
				rocks(
					CFrame.new(pos + up * (-3.5 * (1 - out) - 5 * gone ^ 2) * k),
					{ s = (0.55 + 0.4 * out + 0.12 * snap((t - 1.3) / 0.2)) * k, sy = 1 + 0.25 * snap((t - 1.3) / 0.2) },
					t * 9
				)
				ring(
					CFrame.new(pos + up * 0.1),
					{ s = 0.95 * k * snap((t - 1.3) / 0.3), sy = snap((t - 1.4) / 0.3) },
					(t - 1.28) * 9
				)
				for i, beast in herd do
					local u = math.clamp((t - 0.35 - 0.22 * i) / 1.1, 0, 1)
					local hop, pitch = gallop(t * 2.4 + i * 0.4)
					local at = pos + Vector3.new(-20 + 40 * u, 0, -8 - 2.5 * i) * k
					beast(
						CFrame.lookAt(at, at + Vector3.xAxis),
						{ s = 1 * k, y = 1.6 * hop * k, lean = pitch },
						math.min(u, 1 - u) * 8
					)
				end
			end
		end,
		true
	)
	after(0.16, function() -- the fist
		K.crater(pos, 18 * k, 7, CLAY, 1.6)
		K.fling(pos + up, SCRAPS, 12, 12, 18, 0.9 * k)
		K.play({ K.embers(20, 26, 1.2, DUST), K.dust(9, 6) }, pos + up * 2)
		K.feel("Shake", 0.25)
	end)
	after(1.32, function()
		K.crater(pos, 32 * k, 12, CLAY, 1.9)
		K.fling(pos + up, SCRAPS, 16, 18, 17, 1 * k)
		K.wave(pos, "RingThick", LEAF, 46 * k, 0.6)
		K.wave(pos, "RingThin", SAND, 58 * k, 0.75, 0.08)
		K.play({ K.embers(38, 38, 1.5, BITS), K.glow(LEAF, 28, 0.6), K.dust(12, 9) }, pos + up * 3)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(
		1.6,
		function(s) -- he drives the land apart: grass turned to light runs out; at the third two giant horns ram up beside him
			local shock, second = s:prop("ClwShock"), s:prop("ClwShock")
			local rocks = if phase >= 3 then s:prop("ClwRocks") else nil
			return function(t, u)
				shock(
					CFrame.new(pos + up * 0.12),
					{ s = (0.35 + 0.95 * snap(t / 0.55)) * k, sy = 1.6 - u, yaw = 0.35 * snap(t / 0.6) },
					(1 - u) * 3
				)
				second(
					CFrame.new(pos + up * 0.12),
					{ s = (0.25 + 0.6 * snap((t - 0.15) / 0.5)) * k, sy = 1.4, yaw = 0.5 - 0.3 * t },
					(t - 0.14) * 8 * (1 - u)
				)
				if rocks then
					rocks(
						CFrame.new(pos + up * (-3 * (1 - back(math.min(t / 0.3, 1))) - 4 * u ^ 3) * k),
						{ s = 1.35 * k, yaw = 0.3 },
						(1 - u) * 5
					)
				end
			end
		end,
		true
	)
	K.crater(pos, 26 * k, 9, CLAY, 1.6)
	K.fling(pos + up * 5, SCRAPS, 16, 18, 17, 0.95 * k)
	K.wave(pos, "RingThick", LEAF, 42 * k, 0.6)
	K.play({ K.embers(36, 38, 1.4, BITS), K.glow(LEAF, 28, 0.6), K.dust(8, 7) }, pos + up * 5)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(LEAF, 18, 0.6), K.embers(16, 24, 1.1, BITS) }, pos + up * 7)
	after(1.08, function()
		K.crater(pos, 18 * k, 5, CLAY, 1.5)
		K.play({ K.dust(8, 6) }, pos + up)
	end)
	scene(2.9, function(s) -- clay again: the land grows over him, a green mound with one flower
		local mound = s:prop("ClwMound")
		return function(t)
			local over = back(math.clamp((t - 1.05) / 0.6, 0, 1))
			mound(
				CFrame.new(pos + up * (-6 * (1 - over)) * k),
				{ s = 1.3 * k, sy = 0.75 + 0.35 * snap((t - 1.5) / 0.5), yaw = math.pi + 0.05 * math.sin(t * 3) },
				(t - 1.02) * 6 * math.min((2.9 - t) * 3, 1)
			)
		end
	end, true)
	after(1.66, function()
		K.wave(pos, "RingThick", LEAF, 42 * k, 0.6)
		K.wave(pos, "RingThin", SAND, 52 * k, 0.75, 0.08)
		K.fling(pos + up * 2, SCRAPS, 12, 14, 15, 0.8 * k, nil, 1.3)
		K.play({ K.embers(38, 34, 1.5, BITS), K.glow(LEAF, 26, 0.8), K.dust(12, 9) }, pos + up * 3)
	end)
end

return K.Module({
	Windup = { TwinFists = fistsWindup, WildHerd = herdWindup, WakingMountain = hillWindup },
	Cast = { TwinFists = fistsCast, WildHerd = herdCast, WakingMountain = hillCast },
	Fade = { TwinFists = 0.06, WildHerd = 0.1, WakingMountain = 0.06 },
	Top = { WakingMountain = 9.5 },
	Looks = {
		WakingMountain = K.stand("ClwHill", { -- its young: the same hill, small enough to break
			k = 0.42,
			every = 2,
			motion = function(u)
				return { sy = 1 + 0.04 * math.sin(tau * u), yaw = 0.12 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 12, 1) }, foot + up * 4)
				local ring = s:prop("ClwRing")
				return function(t, pulse)
					ring(CFrame.new(foot + up * 0.1), { s = 0.8 * pulse, yaw = if still() then 0 else 0.4 * t }, t * 3)
				end
			end,
		}),
	},
	Shards = {
		WakingMountain = { SCRAPS, WHITE, 1 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.64, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
