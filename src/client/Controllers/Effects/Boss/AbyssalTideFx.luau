-- Abyssal Tide (W4B1, kit AbyssalTide): breakers, a ring of standing water full of sharks, the pearl clam, his own shore. Props: tools/dice_props/TID.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local SEA, FOAM, CORAL = hex("35C9CC"), hex("E4FFF8"), hex("FF8E7A")
local K = require(script.Parent.BossFxKit)(
	"AbyssalTideFx",
	{ pale = FOAM, main = SEA, deep = hex("0C4A6B"), rock = hex("5A7480") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back, hover = Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, FOAM }, { 0.4, SEA }, { 1, hex("146A92") } }
local SPLASH = { "TidDrop", "TidFoam", "TidBubble" }

-- Where water comes down.
local function splash(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", FOAM, 13 * k, 0.4)
	K.fling(target + up, SPLASH, 8, 9, 15, 0.75 * k)
	K.play({ K.embers(12, 20, 1, BITS), K.dust(4, 2) }, target + up * 2)
end

-- The two halves of a clam round one hinge: put(frame, size, how far it gapes, visibility).
local function clam(s)
	local lid, dish = s:prop("TidLid"), s:prop("TidDish")
	return function(cf, size, gape, shown)
		lid(cf, { s = size, lean = gape }, shown)
		dish(cf, { s = size, lean = -0.25 * gape }, shown)
	end
end

-- 1. Tidal Surge: the sea stands up behind him and he throws it down a whole row --------------------------------------------------------------------

local function surgeWindup(info, _, rig, seconds)
	return scene(seconds + 0.12, function(s)
		local k, wave = K.tall(rig), s:prop("TidWave")
		local rings, foam = { s:prop("TidSwirl"), s:prop("TidSwirl") }, s:orbit("TidFoam", 7)
		s:emit({ K.motes(BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local grown = snap(u * 1.15)
			wave(
				K.view(pos + (up * (-7 + 7 * grown) + Vector3.zAxis * (-5 + 3 * snap((u - 0.86) / 0.14))) * k),
				{ s = (0.8 + 0.45 * grown) * k, sx = 1.25, lean = -0.12 + 0.05 * math.sin(time * 9) },
				u * 5
			)
			for i, put in rings do
				put(
					CFrame.new(pos + up * (1.4 + 3 * (i - 1) * u) * k) * CFrame.Angles(0.14 * (3 - 2 * i), 0, 0.1),
					{ s = (0.95 + 0.25 * i - 0.2 * u) * k, yaw = -time * (3 + 4 * u) - i },
					u * 4
				)
			end
			foam(
				CFrame.new(pos + up * (1 + 6 * u * u) * k),
				(8.5 - 2.5 * u) * k,
				-2.5 * time,
				{ s = 0.9 * k, lean = time * 3 },
				t * 4
			)
		end
	end)
end

local function surgeCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	local stance = K.stance(rig, pos)
	K.wave(pos, "RingThick", SEA, 26 * k, 0.45)
	K.play({ K.embers(20, 28, 1.2, BITS), K.glow(SEA, 15) }, K.hand(rig, "R"))
	K.fling(pos + up * 5, SPLASH, 12, 14, 14, 0.9 * k)
	scene(0.7, function(s) -- the breaker goes over him and out along the road
		local wave = s:prop("TidWave")
		return function(_, u)
			wave(
				stance * CFrame.new(0, -5 * u * u * k, (3 - 14 * snap(u * 1.6)) * k),
				{ s = (1.15 - 0.3 * u) * k, sy = 1 - 0.45 * u },
				(1 - u) * 3
			)
		end
	end)
	for _, also in K.each("TidalSurge", data) do
		if also.Op == "Slash" then
			K.sweep(info, also.Cells or {}, 0.62, function(s)
				local wave, foam, drops = s:prop("TidWave"), s:orbit("TidFoam", 5), s:orbit("TidDrop", 6)
				return function(at, t, shown)
					wave(at, { s = 0.72, sy = 1 + 0.06 * math.sin(t * 24), roll = 0.03 * math.sin(t * 31) }, shown)
					foam(at * CFrame.new(0, 0.9, 4), 3.4, t * 7, { s = 0.9, lean = t * 6 }, shown)
					drops(at * CFrame.new(0, 7.2, -1), 2.6, -t * 9, { s = 0.7, lean = 1.2 }, shown)
				end
			end, function(target, wait, cell, i)
				K.hold(K.view(target), "TidSpout", also.Seconds or 5, {
					k = 0.86,
					delay = wait,
					cell = cell,
					every = 1.8 + 0.1 * i,
					motion = function(u)
						local a = math.sin(tau * u)
						return {
							sy = 1 + 0.07 * a,
							sx = 1 - 0.03 * a,
							sz = 1 - 0.03 * a,
							yaw = 0.05 * math.cos(tau * u),
						}
					end,
				})
				K.later(wait, function()
					splash(target, 1)
				end)
			end)
		elseif also.Op == "Haste" then -- the undertow carries whoever runs near him
			for i, e in K.near(info.Seat, pos, also.Radius or 18) do
				K.wear(e, also.Seconds or 4, "TidSwirl", {
					k = 0.42,
					y = 0.8,
					bits = if i <= 6 then { K.motes(BITS, 6, 0.7, 0.9) } else nil,
					pose = function(t)
						return { yaw = -t * 8, roll = 0.12 * math.sin(t * 4) }
					end,
				})
			end
		end
	end
end

-- 2. Shoal Storm: he draws a ring of standing water in the air; sharks leap out of it and become runners ------------------------------------------------

local function portalAt(pos, k)
	return K.view(pos + (up * 11 - Vector3.zAxis * 3.4) * k)
end

local function shoalWindup(info, _, rig, seconds)
	return scene(seconds + 0.55, function(s)
		local k, ring, bits = K.tall(rig), s:prop("TidPortal"), s:orbit("TidBubble", 8)
		local sharks = { s:prop("TidShark"), s:prop("TidShark") }
		s:emit({ K.motes(BITS, 22, 1) }, floor(info.Position) + up * 9)
		return function(t)
			local at, u = portalAt(floor(info.Position), k), math.min(t / seconds, 1)
			local shut = math.clamp((t - seconds - 0.2) / 0.35, 0, 1)
			local time = if still() then 0 else t
			local open = back(math.clamp((u - 0.12) / 0.5, 0, 1)) * (1 - shut ^ 2)
			ring(at, { s = 0.98 * k * math.max(open, 0.01), roll = -time * (1.5 + 3 * u) }, u * 6)
			bits(
				at * CFrame.Angles(math.pi / 2, 0, 0),
				(6.6 + 0.6 * math.sin(time * 5)) * k * open,
				1.8 * time,
				{ s = 0.95 * k },
				open * 2
			)
			for i, put in sharks do -- fins show inside before they come
				local a = 2.6 * time + math.pi * i
				put(
					at
						* CFrame.new(3 * math.cos(a) * k, 3 * math.sin(a) * k, 0.4 * k)
						* CFrame.Angles(0, 0, a)
						* CFrame.Angles(-math.pi / 2, 0, 0),
					{ s = 0.42 * k },
					if u < 1 then (u - 0.5) * 6 else 0
				)
			end
		end
	end)
end

local function shoalCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	local mouth = portalAt(pos, k).Position
	K.feel("Shake", 0.2)
	K.play({ K.embers(26, 30, 1.3, BITS), K.glow(SEA, 20) }, mouth)
	K.fling(mouth, SPLASH, 14, 13, 8, 0.9 * k)
	local from = data.Distance or 0
	for i = 1, math.clamp(data.Count or 3, 1, 4) do
		local to = floor(Layout.PositionAt(from + 3 + 4.2 * i, info.Seat, info.Arena))
		local wait, FLIGHT, side = 0.16 * (i - 1), 0.55, (i % 3 - 1) * 5
		scene(wait + FLIGHT, function(s)
			local shark = s:prop("TidShark")
			local function at(u)
				return mouth:Lerp(to + up, u) + up * 15 * u * (1 - u) + Vector3.xAxis * side * math.sin(math.pi * u)
			end
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				shark(
					CFrame.lookAt(at(u), at(u + 0.05)),
					{ s = 0.95 * k, yaw = 0.18 * math.sin(t * 26) },
					if t > wait then 1 else 0
				)
			end
		end)
		K.later(wait + FLIGHT, function()
			splash(to, 1.2)
			K.prop(
				CFrame.new(to),
				"TidPuddle",
				Motion.keys({ { 0, { s = 0.2 } }, { 0.2, { s = 0.9 }, "back" }, { 1, { s = 1 }, "line" } }, 0.05, 0.6),
				1.5
			)
		end)
	end
end

-- 3. Pearl Shell: a great clam gapes over his head and shuts; one shuts on each die, the first carries the pearl ----------------------------------------

local function clamWindup(info, _, rig, seconds)
	return scene(seconds + 0.12, function(s)
		local k, shell, pearl = K.tall(rig), clam(s), s:prop("TidPearl")
		local bits = s:orbit("TidBubble", 7)
		s:emit({ K.motes(BITS, 16, 0.9) }, floor(info.Position) + up * 8)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local grown = back(math.clamp(u / 0.45, 0, 1))
			local at = K.view(pos + (up * (12.6 + 0.4 * math.sin(time * 4)) + Vector3.zAxis * 0.5) * k)
			local gape = 0.95 * snap((u - 0.2) / 0.5) * (1 - snap((u - 0.93) / 0.07)) + 0.06
			shell(at * CFrame.new(0, 0, 3 * k), 0.95 * k * math.max(grown, 0.01), gape, u * 6)
			pearl(at * CFrame.new(0, 0.9 * k, 0), { s = 0.95 * k * snap(u * 1.6), yaw = time * 3 }, u * 4)
			bits(
				at * CFrame.Angles(0.3, 0, 0.1),
				(5.4 - 1.6 * u) * k,
				2.2 * time,
				{ s = 0.9 * k, y = 0.8 * math.sin(time * 3) },
				t * 4
			)
		end
	end)
end

local function clamCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local from, FLIGHT = floor(info.Position) + up * 13 * k, 0.32
	local seconds = data.Seconds or 9
	K.wave(floor(info.Position), "RingThin", CORAL, 24 * k, 0.45)
	K.play({ K.embers(18, 24, 1.1, BITS), K.glow(CORAL, 16) }, from)
	for i, cell in data.Cells or {} do
		local target, wait = K.cell(info, cell), 0.09 * (i - 1)
		K.held(seconds, wait, cell, data.ObjectId, function(s)
			local shell = clam(s)
			return function(t, _, left)
				local u = math.min(t / FLIGHT, 1)
				local bite = snap((t - FLIGHT) / 0.12)
				local chew = if still() then 0 else 0.05 * math.max(0, math.sin(t * 2.4 + i)) ^ 4
				local at = from:Lerp(target + up * 2.1, u) + up * 9 * u * (1 - u)
				shell(
					K.view(at) * CFrame.new(0, 0, 2.7),
					(0.3 + 0.52 * u) * math.max(left, 0.02),
					0.95 * (1 - bite) + 0.1 + chew,
					if t > 0 then 1 else 0
				)
			end
		end)
		K.later(wait + FLIGHT + 0.08, function()
			splash(target, 0.95)
		end)
	end
end

-- 4. Drowned Shore: his own island comes up round him out of a whirlpool; then the sea runs out over the board --------------------------------------------

local function shoreWindup(info, _, rig, seconds)
	return scene(seconds + 0.5, function(s)
		local k, isle, pool = K.tall(rig), s:prop("TidIsland"), s:prop("TidPool")
		local rings, drops = { s:prop("TidSwirl"), s:prop("TidSwirl") }, s:orbit("TidDrop", 9)
		s:emit({ K.motes(BITS, 26, 1.1) }, floor(info.Position) + up)
		return function(t)
			local u = math.min(t / seconds, 1)
			local pos, time = floor(info.Position), if still() then 0 else t
			local risen = snap((u - 0.12) / 0.6)
			pool(
				CFrame.new(pos),
				{ s = (0.4 + 0.75 * snap(u * 2)) * k, sy = 0.8, yaw = -time * 2.4 },
				math.min(u * 8, (0.62 - u) * 6)
			)
			isle(
				K.view(pos + up * (-7.5 + 7.4 * risen) * k),
				{ s = 0.74 * k * (0.7 + 0.3 * risen), yaw = 0.06 * math.sin(time) },
				(u - 0.1) * 8
			)
			for i, put in rings do
				put(
					CFrame.new(pos + up * (3 + 4 * (i - 1) + 0.4 * math.sin(time * 3 + i)) * k)
						* CFrame.Angles(0.2 * (3 - 2 * i), 0, 0.15),
					{ s = (1.25 - 0.25 * i + 0.15 * u) * k, yaw = -time * (2 + 5 * u) },
					(u - 0.3) * 4
				)
			end
			drops(
				CFrame.new(pos + up * (1 + 11 * (time * 0.7 % 1)) * k),
				7 * k,
				time,
				{ s = 0.9 * k },
				math.sin(math.pi * (time * 0.7 % 1)) * u * 2
			)
		end
	end)
end

local function shoreCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos, FLIGHT = floor(info.Position), 0.42
	K.wave(pos, "RingThick", SEA, 46 * k, 0.6)
	K.wave(pos, "RingThin", FOAM, 60 * k, 0.8, 0.1)
	K.crater(pos, 18 * k, 5, SEA, 1.4)
	K.fling(pos + up * 2, SPLASH, 18, 19, 17, 1.05 * k)
	K.play({ K.embers(34, 36, 1.4, BITS), K.glow(SEA, 26, 0.6), K.dust(9, 7) }, pos + up * 5)
	scene(0.85, function(s) -- four breakers run out from him
		local waves = s:orbit("TidWave", 6)
		return function(_, u)
			waves(
				CFrame.new(pos - up * 4 * u * u * k),
				(4 + 13 * snap(u)) * k,
				0.4,
				{ s = (0.75 - 0.2 * u) * k, sy = 1 - 0.4 * u },
				(1 - u) * 3
			)
		end
	end)
	for _, also in K.each("DrownedShore", data) do
		if also.Op == "Slow" then
			for i, cell in also.Cells or {} do
				local target, wait = K.cell(info, cell), 0.07 * (i - 1)
				scene(wait + FLIGHT, function(s)
					local ball, tail = s:prop("TidBubble"), s:orbit("TidDrop", 4)
					return function(t)
						local u = math.clamp((t - wait) / FLIGHT, 0, 1)
						local at = (pos + up * 6 * k):Lerp(target + up * 3, u) + up * 22 * u * (1 - u)
						ball(CFrame.new(at), { s = 2.6, yaw = t * 9 }, if u > 0 then 1 else 0)
						tail(
							CFrame.new(at) * CFrame.Angles(t * 6, 0, 0),
							1.9,
							t * 12,
							{ s = 0.7 },
							if u > 0 then 1 else 0
						)
					end
				end)
				K.held(also.Seconds or 6, wait + FLIGHT, cell, nil, function(s) -- the die stands under water
					local pool, ring, bits = s:prop("TidPuddle"), s:prop("TidSwirl"), s:orbit("TidBubble", 4)
					return function(t, grown, left)
						local time, size = if still() then 0 else t, back(grown) * math.max(left, 0.01)
						pool(CFrame.new(target), { s = 0.92 * size, yaw = i }, grown * 4)
						ring(
							CFrame.new(target + up * (2.2 + 0.5 * math.sin(time * 1.6))) * CFrame.Angles(0.16, 0, 0.1),
							{ s = 0.5 * size, yaw = -time * 1.6 },
							grown
						)
						bits(
							CFrame.new(target + up * (1 + 5 * (time * 0.35 % 1))),
							2.7,
							time + i,
							{ s = 0.8 },
							math.sin(math.pi * (time * 0.35 % 1)) * 2 * left
						)
					end
				end)
				K.later(wait + FLIGHT, function()
					splash(target, 1)
				end)
			end
		elseif also.Op == "Heal" then
			for i, e in K.near(info.Seat, pos, also.Radius or 60) do
				K.wear(e, 1.6, "TidBubble", {
					k = 4.2,
					y = 2,
					bits = if i <= 6 then { K.motes(BITS, 8, 0.7, 1) } else nil,
					pose = function(t)
						return { sy = 1 + 0.08 * math.sin(t * 9), a = 0.4 }
					end,
				})
			end
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Two bands of water turn round him with bubbles, coral follows at his feet; a third band joins at the second phase, the crystal crown at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local rings = {}
		for i = 1, math.min(phase + 1, 3) do
			rings[i] = s:prop("TidSwirl")
		end
		local bubbles, reef = s:orbit("TidBubble", 3 + phase), s:orbit("TidCoral", 1 + phase)
		local crown = if phase == 3 then s:prop("TidCrown") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			for i, put in rings do
				put(
					CFrame.new(pos + up * (0.7 + 2.9 * (i - 1) + 0.3 * math.sin(time * 1.4 + i)) * k)
						* CFrame.Angles(0.16 * (3 - 2 * i), 0, 0.12 * (i - 1.5)),
					{ s = (1.12 - 0.08 * i) * k, yaw = -time * (1 + 0.35 * i) },
					t * 3
				)
			end
			bubbles(
				CFrame.new(pos + up * (6.4 + 0.6 * math.sin(time)) * k) * CFrame.Angles(0.2, 0, 0.1),
				7 * k,
				time * 0.6,
				{ s = 0.95 * k, y = math.sin(time * 2) },
				t * 3
			)
			reef(CFrame.new(pos), 6.6 * k, time * 0.22, { s = 0.62 * k * back(math.min(t / 0.5, 1)) }, 1)
			if crown then
				crown(
					K.view(pos - Vector3.zAxis * 2.4 * k),
					{ s = 0.6 * k * back(math.min(t / 0.6, 1)), sy = 1 + 0.02 * math.sin(time * 2) },
					1
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.1, function(s) -- he comes up out of a whirlpool
		local pool, rings = s:prop("TidPool"), { s:prop("TidSwirl"), s:prop("TidSwirl"), s:prop("TidSwirl") }
		return function(t)
			local open, shut = back(math.min(t / 0.35, 1)), snap((t - 1.4) / 0.6)
			pool(CFrame.new(pos), { s = 1.15 * k * math.max(open * (1 - shut), 0.02), yaw = -t * 4 }, 1)
			for i, put in rings do
				local rise = math.clamp((t - 0.12 * i) / 0.9, 0, 1)
				put(
					CFrame.new(pos + up * (1 + 11 * rise) * k),
					{ s = (1.3 - 0.5 * rise) * k, yaw = -t * 7 - i },
					math.sin(math.pi * rise) * 2
				)
			end
		end
	end, true)
	after(0.8, function()
		K.crater(pos, 17 * k, 5, SEA, 1.5)
		K.wave(pos, "RingThick", SEA, 32 * k, 0.55)
		K.fling(pos + up, SPLASH, 16, 14, 18, 1.05 * k)
		K.play({ K.embers(28, 30, 1.3, BITS), K.glow(SEA, 20, 0.6), K.dust(9, 6) }, pos + up * 3)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s) -- the sea freezes into a crown behind him for a breath
		local crown, waves = s:prop("TidCrown"), s:orbit("TidWave", 5)
		return function(t, u)
			local grown = back(math.min(t / 0.32, 1))
			crown(
				K.view(pos - Vector3.zAxis * 1.5 * k),
				{ s = (0.78 + 0.08 * phase) * k, sy = math.max(grown, 0.02) },
				(1 - u) * 5
			)
			waves(CFrame.new(pos - up * 5 * u * k), (5 + 9 * snap(u * 1.4)) * k, 0.6, { s = 0.7 * k }, (1 - u) * 2.4)
		end
	end, true)
	K.crater(pos, 17 * k, 4, SEA, 1.5)
	K.fling(pos + up * 4, SPLASH, 18, 16, 18, 1.05 * k)
	K.wave(pos, "RingThick", SEA, 36 * k, 0.6)
	K.play({ K.embers(32, 34, 1.4, BITS), K.glow(SEA, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(SEA, 16, 0.6), K.embers(16, 20, 1.1, BITS) }, pos + up * 6)
	scene(1.2, function(s) -- the water he is made of runs out of him
		local rings = { s:prop("TidSwirl"), s:prop("TidSwirl") }
		return function(t, u)
			for i, put in rings do
				put(
					CFrame.new(pos + up * (9 - 8 * u - 2 * i * (1 - u)) * k),
					{ s = (0.7 + 0.9 * u) * k, yaw = -t * 8 },
					math.min(t * 6, (1 - u) * 5)
				)
			end
		end
	end, true)
	after(1.05, function()
		K.fling(pos + up * 5, { "TidFoam", "TidDrop", "TidBubble", "TidPearl" }, 26, 16, 17, 1.1 * k, nil, 1.6)
		K.wave(pos, "RingThick", SEA, 36 * k, 0.6)
		K.wave(pos, "RingThin", FOAM, 46 * k, 0.75, 0.08)
		K.play({ K.embers(36, 34, 1.5, BITS), K.glow(SEA, 26, 0.8), K.dust(9, 6) }, pos + up * 4)
		scene(2.4, function(s) -- a puddle and what the tide left in it
			local pool, reef, foam = s:prop("TidPuddle"), s:orbit("TidCoral", 3), s:orbit("TidFoam", 6)
			return function(t, u)
				local size = back(math.min(t / 0.35, 1)) * k
				pool(K.view(pos), { s = 1.7 * size }, (1 - u) * 4)
				reef(CFrame.new(pos), 5 * k, 0.5, { s = 0.5 * size }, (1 - u) * 4)
				foam(CFrame.new(pos + up * 0.5), 5.6 * k, 0.2 * t, { s = size }, (1 - u) * 4)
			end
		end, true)
	end)
end

return K.Module({
	Windup = { TidalSurge = surgeWindup, ShoalStorm = shoalWindup, PearlShell = clamWindup, DrownedShore = shoreWindup },
	Cast = { TidalSurge = surgeCast, ShoalStorm = shoalCast, PearlShell = clamCast, DrownedShore = shoreCast },
	Fade = { ShoalStorm = 0.5, DrownedShore = 0.45 },
	Ahead = 6, -- the server's spot is inside a boss this size
	Top = { GiantClam = 5.6, TideIdol = 6.4 },
	Looks = {
		GiantClam = function(s) -- a small clam on the first die that holds the pearl
			local shell, pearl = clam(s), s:prop("TidPearl")
			return function(t, pulse)
				local time, grown = if still() then 0 else t, back(math.clamp((t - 0.35) / 0.35, 0, 1))
				local at = K.view(s.foot + up * 1.1)
				shell(
					at * CFrame.new(0, 0, 2),
					math.max(0.62 * grown, 0.01) * pulse,
					0.62 + 0.14 * math.sin(time * 2.2),
					grown * 4
				)
				pearl(
					at * CFrame.new(0, 1.1 + 0.2 * math.sin(time * 2.2), 0),
					{ s = 0.95 * math.max(grown, 0.01) * pulse, yaw = time },
					grown * 4
				)
			end
		end,
		TideIdol = K.stand("TidIdol", {
			k = 0.95,
			every = 2.4,
			motion = hover({}, { bob = 0.12, rock = 0.03 }),
			more = function(s, foot)
				s:emit({ K.motes(BITS, 10, 0.9) }, foot + up)
				local ring, reef = s:prop("TidSwirl"), s:orbit("TidCoral", 3)
				return function(t, pulse)
					local time = if still() then 0 else t
					ring(
						CFrame.new(foot + up * (1.2 + 0.4 * math.sin(time * 2))),
						{ s = 0.75 * pulse, yaw = -time * 3 },
						t * 3
					)
					reef(CFrame.new(foot), 4.4, 0.6, { s = 0.5 }, t * 3)
				end
			end,
		}),
	},
	Shards = {
		GiantClam = { "TidCoral", WHITE, 0.45 },
		TideIdol = { "TidFoam", WHITE, 1.1 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.62, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
