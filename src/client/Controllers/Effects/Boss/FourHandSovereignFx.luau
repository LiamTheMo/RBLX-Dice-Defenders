-- Four-Hand Sovereign (W4B2, kit EmberColossus): basalt with lava in its seams, two stone fists beside him, volcanoes, the frozen rune. Props: tools/dice_props/VOL.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local FIRE, GOLD, FROST = hex("FF7A1E"), hex("FFC43A"), hex("62C8FF")
local K = require(script.Parent.BossFxKit)(
	"FourHandSovereignFx",
	{ pale = hex("FFE9B0"), main = FIRE, deep = hex("8A2006"), rock = hex("4A4048") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back = Motion.keys, Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, hex("FFF2B8") }, { 0.35, GOLD }, { 0.7, FIRE }, { 1, hex("7A1C06") } }
local COLD_BITS = { { 0, WHITE }, { 0.4, FROST }, { 1, hex("1E5AB4") } }

local function cellAt(info, cell)
	return floor(Layout.CellPosition(cell, info.Seat, info.Arena))
end

local function rubble(pos, count, radius, high, k)
	K.fling(pos, { "VolRock", "VolCinder" }, count, radius, high, k, nil, 1.5)
end

local function flicker(u) -- a flame's own life: it licks up and leans
	return {
		sy = 1 + 0.12 * math.sin(tau * u) + 0.06 * math.sin(tau * 2 * u),
		sx = 1 - 0.06 * math.sin(tau * u),
		roll = 0.07 * math.sin(tau * u + 1),
	}
end

-- 1. Magma Vent: he strikes the floor and a small volcano opens behind each of three dice --------------------------------------------------------

local VENT, TALL = 0.74, 1.4 -- size of a vent behind a die, and how far it is stretched upwards

local function ventWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, streak, cinders = K.tall(rig), s:prop("VolStreak"), s:orbit("VolCinder", 8)
		local fists = { s:prop("VolFist"), s:prop("VolFist") }
		s:emit({ K.motes(BITS, 22, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			local fall = snap((u - 0.88) / 0.12)
			for i, put in fists do -- his two stone fists rise with the staff and come down with it
				local side = 2 * i - 3
				put(K.view(pos + Vector3.new(side * (7.2 - 1.2 * u), 7 + 6 * snap(u * 1.2) - 11 * fall, 3) * k), {
					s = 1.05 * k * back(math.min(t / 0.3, 1)),
					roll = side * 0.25 + 0.05 * math.sin(turn * 40) * u,
					lean = 0.5 * fall,
				}, 1)
			end
			streak(CFrame.new(pos + up * (0.8 + 2.5 * u) * k), { s = (1.5 - 0.5 * u) * k, yaw = 5 * turn }, u * 4)
			cinders(CFrame.new(pos + up * (2 + 5 * u) * k), (10 - 4 * u) * k, 2.6 * turn, { s = 0.9 * k }, u * 5)
		end
	end)
end

local function ventCast(info, rig)
	local data, k, pos = info.Info or {}, K.tall(rig), floor(info.Position)
	K.feel("Play", "SlamHeavy", 0.8)
	K.crater(pos, 17 * k, 7, FIRE, 1.7)
	K.wave(pos, "RingThick", FIRE, 30 * k, 0.5)
	rubble(pos + up, 12, 12, 14, 1.1 * k)
	K.play({ K.embers(26, 30, 1.3, BITS), K.dust(9, 7), K.glow(FIRE, 16) }, pos + up)
	local seconds = data.Seconds or 10
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.14 + 0.13 * i
		local at = K.view(target)
		K.hold(at, "VolVent", seconds, {
			k = VENT,
			delay = wait,
			cell = cell,
			id = data.ObjectId,
			every = 0.9,
			motion = function(u)
				return { sy = TALL + 0.035 * math.sin(tau * u), sx = 1 + 0.02 * math.sin(tau * u) }
			end,
		})
		K.hold(
			at * CFrame.new(0, 3.8 * VENT * TALL, 2.9 * VENT),
			"VolFire",
			seconds,
			{ k = 0.66, delay = wait + 0.16, cell = cell, id = data.ObjectId, every = 0.7, motion = flicker }
		)
		after(wait / Clock.Mult(), function()
			K.feel("Shake", 0.16)
			K.wave(target, "RingThin", FIRE, 14, 0.4)
			rubble(target + up * 3, 7, 8, 16, 0.8)
			K.play({ K.embers(18, 28, 1.2, BITS), K.dust(4, 4) }, target + up * 5)
		end)
	end
end

-- 2. Molten Stride: he runs down the road and every step stays burning in the floor ------------------------------------------------------------

local function strideWindup(info, _, rig, seconds)
	return scene(seconds + 0.05, function(s)
		local k, streaks = K.tall(rig), { s:prop("VolStreak"), s:prop("VolStreak") }
		local feet = { s:prop("VolFoot"), s:prop("VolFoot") }
		s:emit({ K.motes(BITS, 26, 1) }, floor(info.Position) + up * 0.5)
		return function(t, u)
			local at, turn = K.stance(rig, floor(info.Position)), if still() then 0 else t
			for i, put in feet do -- the floor melts under both feet
				put(at * CFrame.new((2 * i - 3) * 2.1 * k, 0.05, 0), { s = 0.55 * k * snap((u - 0.25 * i) / 0.4) }, 1)
			end
			for i, put in streaks do
				put(
					at * CFrame.new(0, (1 + 3.4 * i * u) * k, 0),
					{ s = (1.3 - 0.35 * u - 0.12 * i) * k, yaw = (3 - 2 * i) * (4 * turn + 5 * turn * turn) },
					u * 3
				)
			end
		end
	end)
end

local function strideCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	if not (data.From and data.Distance) then
		return
	end
	local function road(u)
		return floor(Layout.PositionAt(data.From + (data.Distance - data.From) * u, info.Seat, info.Arena))
	end
	local STEPS, LAND = if K.low() then 4 else 6, 0.35
	for i = 1, STEPS do
		local u = i / STEPS
		local at, before = road(u), road(math.max(u - 0.08, 0))
		local way = if (at - before).Magnitude > 0.05 then CFrame.lookAt(at, at + (at - before)) else K.stance(rig, at)
		local step = way * CFrame.new((if i % 2 == 0 then 1.7 else -1.7) * k, 0.05, 0)
		prop(
			step,
			"VolFoot",
			keys({
				{ 0, { s = 0.2 } },
				{ 0.06, { s = 1.12 }, "out" },
				{ 0.12, { s = 1 } },
				{ 0.8, { s = 1 } },
				{ 1, { s = 0.9, sy = 0.1, y = -0.4 }, "in" },
			}, 0.01, 0.9),
			3,
			{ k = 0.72 * k, delay = LAND * u }
		)
		after(LAND * u, function()
			K.feel("Shake", 0.14)
			K.fling(step.Position + up * 0.5, { "VolRock", "VolCinder" }, 4, 6, 11, 0.7 * k)
			K.play({ K.embers(10, 20, 1, BITS), K.dust(3, 4) }, step.Position + up)
		end)
	end
	scene(LAND + 0.3, function(s) -- fire torn off him as he goes
		local tails = s:stream("VolCinder", 9)
		return function(t)
			local u = math.min(t / LAND, 1)
			tails(
				road(math.max(u - 0.55, 0)) + up * 5 * k,
				road(u) + up * 5 * k,
				2,
				t * 3,
				1.5 * k,
				(LAND + 0.3 - t) * 6
			)
		end
	end)
	after(LAND, function()
		local to = road(1)
		K.feel("Play", "SlamLight")
		K.crater(to, 15 * k, 6, FIRE, 1.4)
		K.wave(to, "RingThick", FIRE, 28 * k, 0.5)
		rubble(to + up, 9, 12, 14, 0.95 * k)
		K.play({ K.embers(22, 28, 1.2, BITS), K.dust(8, 7), K.glow(FIRE, 15) }, to + up)
	end)
end

-- 3. Eruption: the great volcano climbs out of the floor behind him for four seconds, then throws its rock on four dice ------------------------------

local BEHIND = 10.5

local function eruptionWindup(info, _, rig, seconds)
	return scene(seconds + 1.5, function(s)
		local k, mount, plume = K.tall(rig), s:prop("VolMount"), s:prop("VolPlume")
		local rocks, streak = s:orbit("VolRock", 8), s:prop("VolStreak")
		local pos = floor(info.Position)
		s:emit({ K.motes(BITS, 22, 1.1), K.dust(3, 6) }, pos - Vector3.zAxis * (BEHIND - 6) * k)
		return function(t)
			local u, turn = math.min(t / seconds, 1), if still() then 0 else t
			local base = pos - Vector3.zAxis * BEHIND * k
			local rise = 0.82 * u + 0.05 * snap(math.sin(tau * u * 3)) + 0.13 * snap((u - 0.85) / 0.15) -- it comes in heaves
			local sink = snap((t - seconds - 0.95) / 0.5)
			local shake = if turn == 0 or t > seconds then 0 else 0.16 * u * math.sin(turn * 47)
			local high = -13.5 * (1 - math.clamp(rise, 0, 1)) - 14 * sink
			mount(K.view(base + Vector3.new(shake, high * k, 0)), { s = k }, 1)
			local lit = math.clamp((u - 0.45) / 0.55, 0, 1)
			local thrown = if t > seconds then 0.55 * (1 - snap((t - seconds) / 0.9)) else 0
			plume(K.view(base + up * (high + 11.2) * k), {
				s = (0.25 + 0.45 * lit + 0.6 * thrown) * k,
				sy = 1 + 0.16 * math.sin(turn * 11) + thrown,
				roll = 0.07 * math.sin(turn * 7),
			}, if lit > 0 then math.min(lit * 6, 1 - sink) else 0)
			rocks(
				CFrame.new(pos + up * (0.8 + 8 * u) * k),
				(11 - 2.5 * u) * k,
				turn * (0.4 + 1.2 * u),
				{ s = 1 * k, pitch = turn * 2, y = 0.7 * math.sin(turn * 5) },
				if t > seconds then 0 else u * 6
			)
			streak(
				CFrame.new(pos + up * (0.6 + 5 * u) * k),
				{ s = (1.45 - 0.35 * u) * k, yaw = 3 * turn + 3 * turn * u },
				if t > seconds then 0 else u * 4
			)
		end
	end)
end

local function eruptionCast(info, rig)
	local data, k, pos = info.Info or {}, K.tall(rig), floor(info.Position)
	local mouth = pos - Vector3.zAxis * BEHIND * k + up * 13 * k
	K.feel("Play", "SlamHeavy", 1.15)
	K.wave(pos, "RingThick", FIRE, 44 * k, 0.6)
	K.wave(mouth, "RingThin", GOLD, 34 * k, 0.6, 0.05)
	rubble(mouth, 16, 20, 20, 1.3 * k)
	K.play({ K.embers(40, 46, 1.6, BITS), K.glow(GOLD, 30, 0.7), K.dust(10, 10) }, mouth)
	for i, cell in data.Cells or {} do
		local target, wait, FLIGHT = cellAt(info, cell), 0.12 * (i - 1), 0.62
		scene(wait + FLIGHT, function(s)
			local put = s:prop("VolMeteor")
			local function path(u)
				return mouth:Lerp(target + up * (K.DIE_TOP - 0.5), u) + up * 46 * u * (1 - u)
			end
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				local at = path(u)
				put(CFrame.lookAt(at, path(u + 0.02)), { s = 1.35, roll = t * 6 }, if u > 0 then 1 else 0)
			end
		end)
		after((wait + FLIGHT) / Clock.Mult(), function()
			K.feel("Play", "SlamLight")
			K.crater(target, 14, 6, FIRE, 1.7)
			K.wave(target, "RingThick", FIRE, 18, 0.45)
			rubble(target + up * K.DIE_TOP, 9, 11, 16, 0.9)
			prop(
				CFrame.new(target),
				"VolBurst",
				keys({
					{ 0, { s = 0.2 } },
					{ 0.16, { s = 1 }, "out" },
					{ 0.6, { s = 0.95 } },
					{ 1, { s = 0.7, sy = 0.1 }, "in" },
				}, 0, 0.85),
				0.8,
				{ k = 0.72 }
			)
			K.play({ K.embers(24, 30, 1.3, BITS), K.glow(FIRE, 15), K.dust(5, 5) }, target + up * K.DIE_TOP)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Two stone fists follow him: the other pair of hands. Streaks of fire join them, and the gold sun stands behind him at the third phase.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 5 + 3 * phase, 0.8) }, Vector3.zero, host)
		local fists, streak, cinders =
			{ s:prop("VolFist"), s:prop("VolFist") }, s:prop("VolStreak"), s:orbit("VolCinder", 2 + 2 * phase)
		local sun = if phase >= 3 then s:prop("VolSun") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position) -- not e.part: the step slides the model
			local at = K.stance(rig, pos)
			host.CFrame = CFrame.new(pos + up * 1.5)
			for i, put in fists do
				local side = 2 * i - 3
				put(at * CFrame.new(side * 7.6 * k, (6.6 + 0.6 * math.sin(time * 1.9 + i * 1.7)) * k, -1.5 * k), {
					s = (0.85 + 0.08 * phase) * k * back(math.min(t / 0.5, 1)),
					roll = side * -0.12,
					lean = 0.08 * math.sin(time * 1.9 + i),
				}, 1)
			end
			streak(
				CFrame.new(pos + up * (3 + 0.4 * math.sin(time * 1.5)) * k)
					* CFrame.Angles(0.12 * math.sin(time), 0, 0.12 * math.cos(time)),
				{ s = (0.95 + 0.06 * phase) * k, yaw = -time * (1.2 + 0.5 * phase) },
				t * 2
			)
			cinders(
				CFrame.new(pos + up * (4.4 + 0.5 * math.sin(time)) * k) * CFrame.Angles(0.2, 0, -0.14),
				7.4 * k,
				time,
				{ s = 0.75 * k, y = 0.8 * math.sin(time * 2.4) },
				t * 3
			)
			if sun then
				sun(
					K.view(pos + (up * 7.6 - Vector3.zAxis * 3.4) * k),
					{ s = 0.66 * k * back(math.min(t / 0.6, 1)), roll = time * 0.35 },
					0.95
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	after(0.3, function()
		K.feel("Play", "SlamHeavy")
		K.crater(pos, 20 * k, 8, FIRE, 2)
		K.wave(pos, "RingThick", FIRE, 34 * k, 0.55)
		rubble(pos + up, 14, 14, 16, 1.2 * k)
		K.play({ K.embers(30, 32, 1.4, BITS), K.dust(11, 8), K.glow(GOLD, 20, 0.6) }, pos + up)
		prop(
			CFrame.new(pos),
			"VolBurst",
			keys({
				{ 0, { s = 0.15 } },
				{ 0.14, { s = 1.1 }, "out" },
				{ 0.65, { s = 1 } },
				{ 1, { s = 0.8, sy = 0.05 }, "in" },
			}, 0, 0.88),
			1.3,
			{ k = 1.05 * k }
		)
		scene(2, function(s) -- columns shoot up in a ring where he came down
			local ring = s:prop("VolPillars")
			return function(t)
				local out, away = back(math.min(t / 0.32, 1)), snap((t - 1.55) / 0.42)
				ring(K.view(pos), { s = 0.95 * k, y = (-11.5 * (1 - out) - 12 * away) * k }, 1)
			end
		end, true)
	end)
	after(1.12, function()
		K.feel("Shake", 0.3)
		K.wave(pos, "RingThin", GOLD, 40 * k, 0.7)
		K.play({ K.embers(24, 30, 1.3, BITS), K.glow(FIRE, 22, 0.6) }, pos + up * 9)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "SlamHeavy", 0.8)
	scene(1.6, function(s) -- the sun opens behind him, the floor flares under him
		local sun, floorfire = s:prop("VolSun"), s:prop("VolBurst")
		return function(t, u)
			local open, shown = back(math.min(t / 0.4, 1)), math.min((1 - u) * 5, 1)
			sun(
				K.view(pos + (up * 7.6 - Vector3.zAxis * 3.6) * k),
				{ s = (0.72 + 0.07 * phase) * k * math.max(open, 0.02), roll = -1.6 * snap(u) },
				shown
			)
			floorfire(CFrame.new(pos), { s = 1.15 * k * math.max(open, 0.02), yaw = 0.4 * u, sy = 1 - 0.6 * u }, shown)
		end
	end, true)
	rubble(pos + up * 4, 14, 16, 16, 1.1 * k)
	K.crater(pos, 18 * k, 7, FIRE, 1.6)
	K.wave(pos, "RingThick", GOLD, 36 * k, 0.6)
	K.play({ K.embers(36, 36, 1.5, BITS), K.glow(GOLD, 24, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(FIRE, 16, 0.6), K.embers(18, 24, 1.1, BITS) }, pos + up * 7)
	scene(1.42, function(s) -- his stone hands lose their fire and fall beside him
		local fists = { s:prop("VolFist"), s:prop("VolFist") }
		return function(t)
			for i, put in fists do
				local side, fall = 2 * i - 3, math.clamp((t - 0.45 - 0.2 * i) / 0.4, 0, 1)
				put(
					K.view(pos + Vector3.new(side * (7.6 + fall), 7.4 - 5.8 * fall * fall, 2 * fall) * k),
					{ s = 0.95 * k, roll = side * 1.3 * fall + 0.09 * math.sin(t * 46) * (1 - fall), lean = 0.7 * fall },
					(1.42 - t) * 9
				)
			end
		end
	end, true)
	after(1.3, function()
		K.feel("Play", "SlamHeavy")
		K.crater(pos, 20 * k, 8, FIRE, 2)
		K.fling(pos + up * 4, { "VolRock", "VolRock", "VolCinder" }, 28, 19, 18, 1.35 * k, nil, 1.7)
		K.wave(pos, "RingThick", FIRE, 38 * k, 0.6)
		K.wave(pos, "RingThin", GOLD, 48 * k, 0.75, 0.08)
		K.play({ K.embers(40, 38, 1.6, BITS), K.dust(12, 9), K.glow(FIRE, 28, 0.8) }, pos + up * 4)
	end)
end

return K.Module({
	Windup = { MagmaVent = ventWindup, MoltenStride = strideWindup, Eruption = eruptionWindup },
	Cast = { MagmaVent = ventCast, MoltenStride = strideCast, Eruption = eruptionCast },
	Fade = { Eruption = 0.5 },
	Top = { Vent = 8.5, CoolingRune = 9 },
	Looks = {
		Vent = K.stand("VolWreath", {
			k = 0.86,
			every = 0.8,
			motion = function(u)
				local p = flicker(u)
				p.y = -K.DIE_TOP
				return p
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 12, 1) }, foot + up * 3)
				local fire = s:prop("VolFire")
				return function(t, pulse) -- the vent to break burns highest
					local p = flicker(if still() then 0 else t * 1.6)
					p.s = 0.98 * pulse
					fire(K.view(foot + up * (4 * VENT * TALL - K.DIE_TOP) - Vector3.zAxis * 2.9 * VENT), p, t * 4)
				end
			end,
		}),
		CoolingRune = K.stand("VolRune", {
			k = 0.95,
			every = 2.6,
			motion = function(u)
				return { sy = 1 + 0.015 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(COLD_BITS, 10, 0.9) }, foot + up * 5)
				local ring = s:sprite("RingThin", FROST)
				return function(t, pulse)
					local v = if still() then 0.4 else t * 0.7 % 1
					ring(CFrame.new(foot + up * 0.3), (5 + 8 * v) * pulse, 0.8 * (1 - v))
				end
			end,
		}),
	},
	Shards = {
		Vent = { "VolRock", WHITE, 0.9 },
		CoolingRune = { "VolRock", FROST, 0.9 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.48, [3] = 1 },
	Phase = phaseUp,
	Death = death,
})
