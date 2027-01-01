-- Scythe Demon (W2B1): faceted crimson sickles with a lime edge, thorn runners and pods, a cut crimson heart. Props: tools/dice_props/SCY.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local RED, LIME = hex("FF3350"), hex("B4E82C")
local K = require(script.Parent.BossFxKit)(
	"CrescentLordFx",
	{ pale = hex("FFC8C8"), main = RED, deep = hex("7A0A1E"), rock = hex("5C5668") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local LIME_BITS = { { 0, hex("F4FFC8") }, { 0.4, LIME }, { 1, hex("4B7A12") } }

local function chestOf(rig)
	return RigJoint.Position(rig, "Chest") or floor(rig.model:GetPivot().Position) + up * 7
end

local function cellAt(info, cell)
	return floor(Layout.CellPosition(cell, info.Seat, info.Arena))
end

-- One sickle stroke: it comes in turned back, whips through and runs out. side 1 / -1 mirrors it.
local function stroke(at, side, k, seconds, delay)
	prop(
		at * CFrame.Angles(0, if side < 0 then math.pi else 0, 0),
		"ScyBlade",
		keys({
			{ 0, { x = -5, y = 5, roll = 1.5, s = 0.6 } },
			{ 0.3, { x = 0, y = 0, roll = 0, s = 1 }, "out" },
			{ 0.55, { x = 0.6, y = -0.6, roll = -0.15 }, "line" },
			{ 1, { x = 1.8, y = -3, roll = -0.5, s = 1.06 }, "in" },
		}, 0.05, 0.6),
		seconds,
		{ k = k, delay = delay }
	)
end

-- Upright sickles circling a point: put(foot, radius, phase, size, height, visibility).
local function ring(s, key, count)
	local put = s:orbit(key, count)
	return function(foot, radius, phase, size, height, shown, lean)
		put(
			CFrame.new(foot + up * height),
			radius,
			phase,
			{ s = math.max(size, 0.01), yaw = 0.35, lean = lean or 0 },
			shown
		)
	end
end

local function pods(info, cells, seconds, delay, id)
	for i, cell in cells do
		K.hold(K.view(cellAt(info, cell)), "ScyPod", seconds, {
			k = 0.8,
			delay = delay + 0.06 * i,
			cell = cell,
			id = id,
			every = 1.5,
			motion = function(u)
				return { sy = 1 + 0.05 * math.sin(tau * u), sx = 1 - 0.02 * math.sin(tau * u) }
			end,
		})
	end
end

-- 1. Twin Reap: two great sickles cross over each of the two best dice and stay locked on them ----------------------------------------------

local function reapWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, put = K.tall(rig), { s:prop("ScyBlade"), s:prop("ScyBlade") }
		s:emit({ K.motes(LIME_BITS, 16, 1) }, floor(info.Position) + up * 2)
		return function(t, u)
			local at = K.view(floor(info.Position) + up * (9 + 2 * snap(u)) * k - Vector3.zAxis * 2.5)
			local grown = back(math.clamp((u - 0.1) / 0.35, 0, 1))
			local close = snap((u - 0.85) / 0.15)
			for i, one in put do -- they open like wings over him and snap shut with his own blades
				one(at * CFrame.Angles(0, if i == 1 then 0 else math.pi, 0), {
					x = (-6.5 + 4 * close) * k,
					roll = -0.35 - 0.12 * math.sin((if still() then 0 else t) * 3) + 1.2 * close,
					s = 0.85 * k * math.max(grown, 0.01),
				}, (u - 0.1) * 6)
			end
		end
	end)
end

local function reapCast(info, rig)
	local data = info.Info or {}
	local k, pos = K.tall(rig), floor(info.Position)
	K.feel("Play", "SlamLight")
	for _, side in { 1, -1 } do -- his own cut
		stroke(K.view(pos + up * 5.5 * k + Vector3.zAxis * 3), side, 0.95 * k, 0.6, 0)
	end
	K.play({ K.embers(18, 28, 1.3), K.dust(7, 6) }, pos + up * 2)
	for i, cell in data.Cells or {} do
		local target = cellAt(info, cell)
		local wait = 0.12 + 0.1 * i
		for _, side in { 1, -1 } do
			stroke(
				K.view(target + up * 4 + Vector3.zAxis * 1.5),
				side,
				0.8,
				0.75,
				wait + (if side < 0 then 0.09 else 0)
			)
			K.hold( -- the pair that keeps the die shut
				K.view(target + up * 2.4 + Vector3.zAxis * 2.5) * CFrame.Angles(0, if side < 0 then math.pi else 0, 0),
				"ScyFang",
				data.Seconds or 3,
				{
					k = 0.95,
					delay = wait + 0.25,
					cell = cell,
					every = 1.2,
					motion = hover({ x = -0.7, z = side * 0.35, roll = 0.5 }, { rock = 0.05 }),
				}
			)
		end
		after((wait + 0.14) / Clock.Mult(), function()
			K.feel("Shake", 0.3)
			K.crater(target, 11, 4, RED, 1.2)
			K.fling(target + up * 3, { "ScyChip", "ScyShard" }, 7, 11, 13, 0.75)
			K.play({ K.embers(16, 24, 1.2), K.glow(RED, 12) }, target + up * 4)
		end)
	end
end

-- 2. Venom Bloom: thorn runners race from his blades to three dice and close pods of thorns round them -------------------------------------

local function bloomWindup(info, _, rig, seconds)
	return scene(seconds + 0.4, function(s)
		local k, knots, spot = K.tall(rig), s:orbit("ScyBramble", 6), nil
		local crack = s:sprite("W2GroundCrack", LIME)
		s:emit({ K.motes(LIME_BITS, 24, 1.1) }, floor(info.Position) + up)
		return function(t, u)
			spot = floor(info.Position)
			crack(CFrame.new(spot + up * 0.05), 16 * k * snap(u * 1.5), u * 1.5)
			local writhe = if still() then 0 else math.sin(t * 9) * 0.07
			knots(
				CFrame.new(spot),
				(3 + 2.5 * snap(u)) * k,
				writhe,
				{ s = 0.75 * k, sz = 0.15 + 0.85 * snap(u), roll = writhe * 2 },
				u * 6
			)
		end
	end)
end

local function bloomCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	local cells, FLIGHT = data.Cells or {}, 0.42
	K.feel("Play", "Roar")
	K.play({ K.embers(22, 26, 1.2, LIME_BITS), K.glow(LIME, 15), K.dust(8, 7) }, pos + up * 2)
	K.fling(pos + up, "ScyChip", 9, 11, 15, 1)
	for i, cell in cells do
		local target = cellAt(info, cell)
		scene(FLIGHT + 0.3 + 0.06 * i, function(s) -- a chain of runners, each a little behind the last
			local puts = { s:prop("ScyBramble"), s:prop("ScyBramble"), s:prop("ScyBramble") }
			local way = CFrame.lookAt(pos, target)
			local length = (target - pos).Magnitude
			return function(t)
				for j, put in puts do
					local u = math.clamp((t - 0.06 * i) / FLIGHT - 0.16 * (j - 1), 0, 1)
					put(
						way * CFrame.new(0, 0.1, -(4 * k + (length - 5 - 4 * k) * u)),
						{ yaw = 0.12 * math.sin(t * 22 + j * 2), roll = t * 5, s = 0.8 },
						if u <= 0 or t > FLIGHT + 0.06 * i + 0.12 then 0 else 1
					)
				end
			end
		end)
		after((FLIGHT + 0.06 * i) / Clock.Mult(), function()
			K.fling(target + up, { "ScyChip", "FxShared_RockChipA" }, 6, 9, 13, 0.8)
			K.play({ K.embers(12, 18, 1, LIME_BITS), K.dust(4, 3) }, target + up * 2)
		end)
	end
	pods(info, cells, data.Seconds or 8, FLIGHT - 0.04, data.ObjectId)
end

-- 3. Reaping Guard: four sickles stand up round him and circle until the ward ends -----------------------------------------------------------

local guards = {} -- [boss id] = scene

local function guardWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, put = K.tall(rig), ring(s, "ScyFang", 6)
		return function(t, u)
			local pos = floor(info.Position)
			put(
				pos,
				(11 - 4 * snap(u)) * k,
				if still() then 0 else 3 * t + 5 * t * t,
				0.9 * k * snap(t / 0.3),
				(4 + 2 * u) * k,
				t * 5,
				-1.2 * (1 - u)
			)
		end
	end)
end

local function guardCast(info, rig)
	local k, seconds = K.tall(rig), (info.Info or {}).Seconds or 6
	local pos = floor(info.Position)
	K.feel("Play", "SlamLight")
	K.wave(pos, "RingThick", RED, 26 * k, 0.5)
	K.play({ K.embers(22, 26, 1.3), K.glow(RED, 16) }, chestOf(rig))
	local guard = scene(seconds, function(s)
		local put, host = ring(s, "ScyBlade", 4), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(LIME_BITS, 12, 1.1) }, Vector3.zero, host)
		return function(t)
			if not rig.model.Parent then
				return s:finish(0.1)
			end
			local foot = floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(foot + up)
			local lock = snap(t / 0.25)
			put(
				foot,
				(10 - 3.4 * lock) * k,
				if still() then 0.4 else t * 2.3,
				0.62 * k * math.clamp((seconds - t) * 4, 0.01, 1),
				5.4 * k,
				lock,
				0
			)
		end
	end)
	if guard then
		guards[info.Id] = guard
	end
end

-- 4. Crimson Gyre: his spin draws a storm of sickles; unbroken, it runs along a whole row and leaves cuts, and thorns close on two dice --------

local function gyreWindup(info, _, rig, seconds)
	return scene(seconds + 0.3, function(s)
		local k, big, small = K.tall(rig), ring(s, "ScyBlade", 5), ring(s, "ScyFang", 6)
		s:emit({
			K.motes(LIME_BITS, 20, 1.2),
			K.layer("ThinStreak", {
				rate = 26,
				window = { 0.5, seconds },
				color = RED,
				lifetime = { 0.35, 0.6 },
				speed = { 14, 22 },
				shape = "Sphere",
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				shapeRadius = 12,
				orientation = "VelocityParallel",
				size = { { 0, 0.4 }, { 0.4, 2.4 }, { 1, 0.3 } },
				spark = true,
			}),
		}, floor(info.Position) + up * 5)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else 1.5 * t + 5.5 * t * t / seconds
			big(
				pos,
				(10.5 - 2.5 * u) * k,
				turn,
				(0.3 + 0.55 * snap(u * 1.6)) * k,
				(4 + 2.5 * u) * k,
				t * 3,
				-0.5 + 0.35 * u
			)
			small(
				pos,
				(6 + 1.5 * math.sin(t * 2)) * k,
				-turn * 1.3,
				0.75 * k * snap((u - 0.25) * 3),
				(9.5 + 3 * u) * k,
				(u - 0.25) * 6,
				-0.8
			)
		end
	end)
end

local function gyreCast(info, rig)
	local data = info.Info or {}
	local pos, k = floor(info.Position), K.tall(rig)
	K.feel("Play", "SlamHeavy")
	K.crater(pos, 22, 9, RED, 1.8)
	K.wave(pos, "RingThick", RED, 32 * k, 0.5)
	K.play({ K.embers(30, 34, 1.4), K.glow(RED, 20, 0.5), K.dust(9, 8) }, pos + up * 3)
	for _, also in K.each("CrimsonGyre", data) do
		local cells = also.Cells or {}
		if also.Op == "Slash" and #cells > 0 then
			local first, last, STEP = cellAt(info, cells[1]), cellAt(info, cells[#cells]), 0.09
			local seconds, sweep = also.Seconds or 4, STEP * (#cells + 2)
			scene(sweep + 0.35, function(s) -- the storm: a wheel of blades that rolls along the row
				local wheel, sides = s:prop("ScyWheel"), { s:prop("ScyBlade"), s:prop("ScyBlade") }
				local way = (last - first).Unit
				return function(t)
					local u = math.clamp(t / sweep, 0, 1)
					local at = (first - way * 7):Lerp(last + way * 7, u) + up * 5
					local shown = math.min(t * 12, (sweep + 0.3 - t) * 6)
					wheel(K.view(at + Vector3.zAxis * 2), { roll = -t * 17, s = 1.25 }, shown)
					for i, put in sides do
						put(
							CFrame.new(at) * CFrame.Angles(-math.pi / 2, 0, 0),
							{ roll = -t * 15 + math.pi * i, x = -3, s = 0.75 },
							shown
						)
					end
				end
			end)
			for i, cell in cells do
				local target = cellAt(info, cell)
				K.hold(
					CFrame.new(target) * CFrame.Angles(0, 0.35 * (i % 3), 0),
					"ScyScar",
					seconds,
					{ k = 0.8, delay = STEP * (i + 1), cell = cell }
				)
				after(STEP * (i + 1) / Clock.Mult(), function()
					K.feel("Shake", 0.18)
					K.fling(target + up, { "ScyChip", "ScyShard" }, 4, 10, 14, 0.7)
					K.play({ K.embers(9, 20, 1.1), K.dust(3, 3) }, target + up * 2)
				end)
			end
		elseif also.Op == "Slow" then
			pods(info, cells, also.Seconds or 6, 0.55)
		end
	end
end

-- Standing look, entrance, phases, death --------------------------------------------------------------------------------------------------

-- Small sickles hang in the air on both sides of him, two more with every phase; lime motes rise.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host, puts = K.tall(rig), K.hidden(), {}
		table.insert(s.hosts, host)
		s:emit({ K.motes(LIME_BITS, 3 + 3 * phase, 0.9) }, Vector3.zero, host)
		for i = 1, 2 * phase do
			puts[i] = s:prop("ScyFang")
		end
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up * 2)
			for i, put in puts do
				local side, row = if i % 2 == 0 then -1 else 1, (i - 1) // 2
				local bob = 0.35 * math.sin(time * 1.8 + i * 1.3)
				put(
					K.view(pos + up * (10.5 - 3.6 * row + bob) * k)
						* CFrame.Angles(0, if side < 0 then math.pi else 0, 0),
					{
						x = -(6.4 + 0.5 * (row % 2)) * k,
						z = -side * k,
						roll = 0.55 - 0.45 * row + 0.08 * math.sin(time * 1.4 + i),
						s = 0.72 * k * back(math.min(t / 0.5, 1)),
					},
					t * 3
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	after(0.26, function() -- one great sickle comes down with him and stays in the torn floor
		K.feel("Play", "SlamHeavy")
		prop(
			K.view(pos - Vector3.zAxis * 3 * k),
			"ScyBlade",
			keys({
				{ 0, { x = 5.5, y = 22, roll = 0.9, s = 1.5 } },
				{ 0.07, { x = 5.5, y = 6.5, roll = 0.25 }, "in" },
				{ 0.1, { y = 6.1, roll = 0.3 } },
				{ 0.8, { y = 6.1 } },
				{ 1, { y = -10 }, "in" },
			}, 0.02, 0.98),
			2.6,
			{ k = k, real = true }
		)
		prop(
			CFrame.new(pos),
			"ScyGround",
			keys({
				{ 0, { y = -2.5, s = 0.8 } },
				{ 0.09, { y = 0, s = 1 }, "back" },
				{ 0.8, { y = 0 } },
				{ 1, { y = -3 }, "in" },
			}, 0.02, 0.98),
			2.6,
			{ k = 0.95 * k, real = true }
		)
		K.crater(pos, 22, 9, LIME, 2.4)
		K.wave(pos, "RingThick", RED, 28 * k, 0.5)
		K.play({ K.embers(28, 30, 1.3), K.glow(RED, 20, 0.6), K.dust(10, 9) }, pos + up * 2)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "PhaseChange")
	scene(1.6, function(s) -- wings of sickles open behind him
		local puts = {}
		for i = 1, if phase == 3 then 8 else 6 do
			puts[i] = s:prop("ScyBlade")
		end
		return function(t, u)
			for i, put in puts do
				local side, row = if i % 2 == 0 then -1 else 1, (i - 1) // 2
				local open = back(math.clamp((t - 0.05 * row) / 0.35, 0, 1))
				put(
					K.view(pos + (Vector3.zAxis * -(2.5 + row) + up * (10.5 - 2.4 * row)) * k)
						* CFrame.Angles(0, if side < 0 then math.pi else 0, 0),
					{
						x = -(3 + 3.6 * open + 1.3 * row) * k,
						roll = 0.5 - 0.42 * row + 0.9 * (1 - open),
						s = (1.25 - 0.17 * row) * k * math.max(open, 0.01),
					},
					(1 - u) * 5
				)
			end
		end
	end, true)
	K.crater(pos, 20, 8, LIME, 1.5)
	K.fling(pos + up * 6, { "ScyChip", "ScyShard" }, 14, 16, 17, 0.9)
	K.wave(pos, "RingThick", RED, 30 * k, 0.6)
	K.play({ K.embers(28, 32, 1.4), K.glow(RED, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k, chest = floor(e.part.Position), K.tall(e.rig), chestOf(e.rig)
	K.feel("Play", "BossDeath")
	K.play({ K.glow(RED, 16, 0.6), K.embers(20, 22, 1.2) }, chest)
	K.fling(chest, "ScyChip", 10, 13, 16, 1.1)
	after(1.28, function() -- he hits the floor and every blade breaks
		K.feel("Play", "SlamHeavy")
		K.fling(pos + up * 4, "ScyShard", 12, 15, 20, 1.15 * k, nil, 1.6)
		K.fling(pos + up * 3, "ScyChip", 16, 19, 18, 1.15, nil, 1.4)
		K.crater(pos, 20, 6, LIME, 1.8)
		K.wave(pos, "RingThick", RED, 30 * k, 0.6)
		K.play(
			{ K.embers(34, 34, 1.5), K.embers(16, 26, 1.2, LIME_BITS), K.dust(10, 9), K.glow(RED, 24, 0.6) },
			pos + up * 3
		)
	end)
end

return K.Module({
	Windup = { TwinReap = reapWindup, VenomBloom = bloomWindup, ReapingGuard = guardWindup, CrimsonGyre = gyreWindup },
	Cast = { TwinReap = reapCast, VenomBloom = bloomCast, ReapingGuard = guardCast, CrimsonGyre = gyreCast },
	Fade = { VenomBloom = 0.3, CrimsonGyre = 0.2 },
	State = function(record)
		if record.Ability == "ReapingGuard" and record.Info.Op == "ward_end" and guards[record.Id] then
			guards[record.Id]:finish(0.25)
			guards[record.Id] = nil
		end
	end,
	Top = { VenomSeed = 3.2, ReaperKnot = 6.6, GyreHeart = 5.8 },
	Looks = {
		VenomSeed = K.stand("ScySeed", {
			k = 0.6,
			every = 1.3,
			motion = function(u)
				return { sy = 1 + 0.07 * math.sin(tau * u), sx = 1 - 0.03 * math.sin(tau * u) }
			end,
		}),
		ReaperKnot = K.stand(
			"ScyWheel",
			{ k = 0.95, every = 2.6, motion = hover({ y = 4.4 }, { bob = 0.25, spin = -1 }) }
		),
		GyreHeart = K.stand("ScyHeart", {
			k = 0.95,
			every = 0.7,
			motion = function(u) -- a heartbeat
				return { s = 1 + 0.07 * math.max(0, math.sin(tau * u)) ^ 3 }
			end,
			more = function(s, foot)
				s:emit({ K.motes(LIME_BITS, 8, 1) }, foot + up)
				return function() end
			end,
		}),
	},
	Shards = {
		VenomSeed = { "ScyChip", WHITE, 1.1 },
		ReaperKnot = { "ScyShard", WHITE, 0.8 },
		GyreHeart = { "ScyShard", WHITE, 0.9 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.42, [3] = 0.78 },
	Phase = phaseUp,
	Death = death,
})
