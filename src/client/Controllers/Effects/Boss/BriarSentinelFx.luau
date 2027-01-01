-- Briar Sentinel (W4B2, kit BriarSentinel): roots, thorn balls, buds that drink from dice, the lotus on his arm. Props: tools/dice_props/BRI.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local GOLD, ROSE = hex("FFD27A"), hex("E8486E")
local K = require(script.Parent.BossFxKit)(
	"BriarSentinelFx",
	{ pale = hex("FFF0C8"), main = GOLD, deep = hex("A0203F"), rock = hex("4A3A40") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local keys, back = Motion.keys, Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, hex("FFF6DA") }, { 0.4, GOLD }, { 1, hex("C2334D") } }
local LEAVES = { "BriPetal", "BriThorn", "BriPetal" }

-- Where a root or a thorn goes in.
local function strike(target, k)
	K.feel("Shake", 0.14)
	K.crater(target, 11 * k, 3, GOLD, 1)
	K.wave(target, "RingThin", GOLD, 13 * k, 0.35)
	K.fling(target + up, LEAVES, 7, 9, 13, 0.75 * k)
	K.play({ K.embers(12, 18, 1, BITS), K.dust(4, 3) }, target + up * 2)
end

-- A frame whose up looks from one point at another (the lotus opens upwards).
local function facing(from, to)
	return CFrame.lookAt(from, to) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- 1. Root Lash: his root arm goes into the floor; roots run under it, break out in leaps and coil round three dice ----------------------------------------

local function lashWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, roots, bits = K.tall(rig), s:orbit("BriSurge", 6), s:orbit("BriThorn", 6)
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local risen = back(math.clamp((u - 0.1) / 0.55, 0, 1))
			roots(
				CFrame.new(pos + up * (-5 + 5 * risen) * k),
				(8.5 - 2.2 * u) * k,
				0.5 + 0.25 * time,
				{ s = 0.95 * k, sy = 1 + 0.25 * u + 0.05 * math.sin(time * 16) },
				u * 6
			)
			bits(
				CFrame.new(pos + up * (2 + 6 * u) * k),
				(7.5 - 2.5 * u) * k,
				-3 * time - 2 * time * time,
				{ s = k, lean = 1.2 },
				u * 4
			)
		end
	end)
end

local function lashCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local hand = floor(K.hand(rig, "L"))
	K.crater(hand, 16 * k, 5, GOLD, 1.3)
	K.wave(hand, "RingThick", ROSE, 24 * k, 0.45)
	K.fling(hand + up, LEAVES, 10, 12, 14, 0.9 * k)
	K.play({ K.embers(18, 26, 1.1, BITS), K.dust(7, 5) }, hand + up)
	local seconds, LEAP, HOPS = data.Seconds or 8, 0.13, 3
	for i, cell in data.Cells or {} do
		local target, wait = K.cell(info, cell), 0.06 * (i - 1)
		local gap = target - hand
		scene(
			wait + LEAP * (HOPS - 1) + 0.75,
			function(s) -- the root leaps out of the floor and dives back in, nearer each time
				local leaps, way = {}, CFrame.lookAt(hand, target)
				for hop = 1, HOPS do
					leaps[hop] = s:prop("BriSurge")
				end
				local motion = keys({
					{ 0, { y = -5, s = 0.8, sz = gap.Magnitude / HOPS / 7.4 } },
					{ 0.25, { y = 0 }, "out" },
					{ 0.6, { y = -0.4 }, "line" },
					{ 1, { y = -5.5 }, "in" },
				}, 0.04, 0.95)
				return function(t)
					for hop, put in leaps do
						local u = (t - wait - LEAP * (hop - 1)) / 0.75
						put(
							way + gap * ((hop - 0.5) / HOPS),
							motion(math.clamp(u, 0, 1)),
							if u > 0 and u < 1 then 1 else 0
						)
					end
				end
			end
		)
		local lands = wait + LEAP * HOPS
		K.held(seconds, lands, cell, data.ObjectId, function(s)
			local coil, leaf = s:prop("BriCoil"), s:orbit("BriThorn", 4)
			return function(t, grown, left)
				local time = if still() then 0 else t
				local tight = 1 + 0.025 * math.sin(time * 3 + i)
				coil(
					K.view(target + up * (-7 * (1 - snap(t / 0.28)) - 8 * (1 - left))),
					{ s = 0.84 * tight, yaw = 1.3 * (1 - snap(t / 0.4)) },
					if t > 0 then 1 else 0
				)
				leaf(
					CFrame.new(target + up * (5.2 + 0.4 * math.sin(time * 2))),
					3.1,
					time * 0.8,
					{ s = 0.7, lean = 0.6 },
					grown * left
				)
			end
		end)
		K.later(lands + 0.1, function()
			strike(target, 0.95)
		end)
	end
end

-- 2. Thorn Orbs: he lifts three balls of thorns out of the ground, lets them hang and turns his palms over: a whole column is pelted ------------------------

local function orbWindup(info, _, rig, seconds)
	return scene(seconds + 0.04, function(s)
		local k, orbs = K.tall(rig), { s:prop("BriOrb"), s:prop("BriOrb"), s:prop("BriOrb") }
		local chips = s:orbit("BriStub", 6)
		s:emit({ K.motes(BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			for i, put in orbs do
				local lift = snap((u - 0.16 - 0.05 * i) / 0.6)
				local side = i - 2
				put(
					CFrame.new(
						pos
							+ Vector3.new(
									side * 6.2,
									-3 + (15.5 - math.abs(side) * 2.6) * lift + 0.3 * math.sin(time * 5 + i),
									0.5
								)
								* k
					),
					{ s = (0.55 + 0.35 * lift) * k, yaw = time * 2 + i, lean = time * 1.4 },
					(u - 0.1) * 8
				)
			end
			chips(
				CFrame.new(pos + up * (0.4 + 5 * u * u) * k),
				(8 - 2 * u) * k,
				time,
				{ s = 0.9 * k, roll = time * 3 },
				u * 4
			)
		end
	end)
end

local function orbCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	local from, FLIGHT = pos + up * 13 * k, 0.4
	K.wave(pos, "RingThick", GOLD, 26 * k, 0.45)
	K.play({ K.embers(20, 26, 1.2, BITS), K.glow(GOLD, 16) }, from)
	for _, also in K.each("ThornOrbs", data) do
		local cells = also.Cells or {}
		if also.Op == "Slash" then
			for i, cell in cells do
				local target, wait = K.cell(info, cell), 0.11 * (i - 1)
				local start = from + Vector3.xAxis * ((i - 1) % 3 - 1) * 6 * k
				scene(wait + FLIGHT, function(s)
					local orb, tail = s:prop("BriOrb"), s:orbit("BriThorn", 4)
					return function(t)
						local u = math.clamp((t - wait) / FLIGHT, 0, 1)
						local at = start:Lerp(target + up * (K.DIE_TOP + 1.2), u * u) + up * 12 * u * (1 - u)
						orb(
							CFrame.new(at),
							{ s = 0.9 * k * (1 - 0.35 * u), lean = t * 13, yaw = i },
							if u > 0 then 1 else 0
						)
						tail(CFrame.new(at + up * 2.5), 2, t * 14, { s = 0.9, lean = 1 }, if u > 0 then 1 else 0)
					end
				end)
				K.hold(
					CFrame.new(target + up * (K.DIE_TOP + 0.9)),
					"BriOrb",
					also.Seconds or 5,
					{ -- it stays stuck in the die
						k = 0.6,
						delay = wait + FLIGHT - 0.12,
						cell = cell,
						every = 1.6,
						motion = function(u)
							return { s = 1 + 0.05 * math.sin(tau * u), yaw = i, lean = 0.5 * i }
						end,
					}
				)
				K.hold(K.view(target), "BriFlash", also.Seconds or 5, { k = 0.62, delay = wait + FLIGHT, cell = cell })
				K.later(wait + FLIGHT, function()
					strike(target, 1.05)
				end)
			end
		elseif also.Op == "Swap" then
			for i = 1, #cells - 1, 2 do -- roots carry two dice past each other
				local a, b, wait = K.cell(info, cells[i]), K.cell(info, cells[i + 1]), 0.25
				scene(wait + 0.9, function(s)
					local there, home = s:stream("BriPetal", 6), s:stream("BriThorn", 6)
					return function(t)
						local shown = math.min((t - wait) * 8, (wait + 0.9 - t) * 5)
						there(a + up * 3, b + up * 3, 5, t * 2, 1.1, shown)
						home(b + up * 3, a + up * 3, 2, t * 2, 1.1, shown)
					end
				end)
				for _, at in { a, b } do
					K.prop(
						K.view(at),
						"BriCoil",
						keys({
							{ 0, { y = -7, s = 0.8 } },
							{ 0.3, { y = 0 } },
							{ 0.65, { yaw = 1.2 }, "inout" },
							{ 1, { y = -7.5, yaw = 2 }, "in" },
						}, 0.05, 0.95),
						0.95,
						{ delay = wait - 0.1 }
					)
				end
			end
		end
	end
end

-- 3. Leech Buds: he sows seeds out of his lotus; a bud stands up over each marked die and drinks from it until it is full ------------------------------------

local function budWindup(info, _, rig, seconds)
	return scene(seconds + 0.05, function(s)
		local k, bloom, seeds = K.tall(rig), s:prop("BriLotus"), s:orbit("BriDrip", 5)
		s:emit({ K.motes(BITS, 16, 0.9) }, floor(info.Position) + up * 8)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local hand = K.hand(rig, "R")
			bloom(
				K.view(pos + up * 0.4),
				{ s = 1.7 * k * back(math.clamp(u / 0.5, 0, 1)), yaw = 0.5 * time, sy = 0.45 + 0.2 * u },
				u * 5
			)
			seeds(
				CFrame.new(hand + up * 0.6 * k) * CFrame.Angles(0.3, 0, 0.2),
				(3.4 - 1.7 * u) * k,
				time * (3 + 4 * u),
				{ s = 0.95 * k },
				(u - 0.15) * 5
			)
		end
	end)
end

local function budCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local from, FLIGHT = K.hand(rig, "R"), 0.46
	local seconds = data.Seconds or data.Delay or 7
	K.play({ K.embers(16, 24, 1, BITS), K.glow(GOLD, 13) }, from)
	K.wave(floor(info.Position), "RingThin", ROSE, 24 * k, 0.45)
	for i, cell in data.Cells or {} do
		local target, wait = K.cell(info, cell), 0.1 * (i - 1)
		scene(wait + FLIGHT, function(s)
			local seed, tail = s:prop("BriDrip"), s:orbit("BriPetal", 4)
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				local at = from:Lerp(target + up * K.DIE_TOP, u) + up * 26 * u * (1 - u)
				seed(CFrame.new(at), { s = 2.2, lean = t * 11 }, if u > 0 then 1 else 0)
				tail(CFrame.new(at) * CFrame.Angles(t * 5, 0, 0), 1.6, t * 12, { s = 0.55 }, if u > 0 then 1 else 0)
			end
		end)
		K.held(seconds, wait + FLIGHT, cell, data.ObjectId, function(s)
			local bud, drips = s:prop("BriBud"), s:orbit("BriDrip", 4)
			return function(t, _, left)
				local time, grown = if still() then 0 else t, back(math.clamp(t / 0.45, 0, 1))
				local sip, full = math.sin(time * 4.5), math.min(t / seconds, 1) -- it swells while it drinks
				bud(K.view(target), {
					s = 0.86,
					sy = math.max(grown * left, 0.02) * (1 + 0.035 * sip),
					sx = (1 + 0.16 * full) * (1 - 0.03 * sip),
					sz = (1 + 0.16 * full) * (1 - 0.03 * sip),
				}, if t > 0 then 1 else 0)
				local fall = time * 0.8 % 1
				drips(
					CFrame.new(target + up * (K.DIE_TOP + 2.2 * fall)),
					1.5,
					time * 0.7,
					{ s = 0.8 },
					math.sin(math.pi * fall) * 2 * left
				)
			end
		end)
		K.later(wait + FLIGHT, function()
			strike(target, 0.9)
		end)
	end
end

local function budDue(record, arena)
	if record.Ability ~= "LeechBuds" or record.Info.Op ~= "strike" then
		return
	end
	for _, cell in record.Info.Cells or {} do
		local target = K.cell(record.Info, cell, arena)
		K.release(cell, 0.08)
		K.prop( -- the full bud bursts open over the die
			CFrame.new(target + up * (K.DIE_TOP + 1.5)),
			"BriLotus",
			keys({
				{ 0, { s = 0.2, yaw = 0 } },
				{ 0.22, { s = 0.95, yaw = 0.7 }, "back" },
				{ 0.7, { s = 1, yaw = 1 }, "line" },
				{ 1, { s = 0.3, y = 3, yaw = 2 }, "in" },
			}, 0.04, 0.85),
			1
		)
		strike(target, 1.15)
		K.fling(target + up * 6, { "BriPetal", "BriDrip" }, 12, 11, 10, 0.9)
		K.play({ K.glow(ROSE, 13) }, target + up * K.DIE_TOP)
	end
end

-- 4. Lotus Cannon: the lotus on his root arm opens and drinks light for three seconds, then its beam walks from die to die ------------------------------------

local function muzzle(info, rig, k)
	local aim = K.cell(info, 8) + up * 4 -- the middle of the board
	local hand = K.hand(rig, "L")
	local way = (aim - hand).Unit
	return hand + way * 2.2 * k, aim
end

local function cannonWindup(info, _, rig, seconds)
	return scene(seconds + 0.75, function(s)
		local k, bloom, inner = K.tall(rig), s:prop("BriLotus"), s:prop("BriFlash")
		local petals, bits, wreath = s:orbit("BriPetal", 9), s:orbit("BriDrip", 8), s:prop("BriWreath")
		s:emit({ K.motes(BITS, 26, 1.1) }, floor(info.Position) + up)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local fired = math.clamp((t - seconds) / 0.75, 0, 1)
			local at, aim = muzzle(info, rig, k)
			local frame = facing(at, aim)
			local open = back(math.clamp((u - 0.08) / 0.4, 0, 1)) * (1 - fired ^ 3)
			local size = (0.5 + 0.55 * u + 0.03 * math.sin(time * 34) * u) * k * math.max(open, 0.02)
			bloom(frame, { s = size, yaw = time * (0.6 + 3 * u) }, u * 8)
			inner(
				frame * CFrame.new(0, 1.2 * size, 0),
				{ s = 0.42 * size, yaw = -time * 6 },
				(u - 0.55) * 4 * (1 - fired)
			)
			local pull = time * 0.9 % 1 -- light falls into the flower
			bits(
				frame * CFrame.new(0, (9 * (1 - pull) + 1) * k, 0),
				(7 * (1 - pull) + 0.6) * k,
				3 * time,
				{ s = 0.9 * k, lean = 1.2 },
				math.sin(math.pi * pull) * 2 * (1 - fired)
			)
			petals(
				frame * CFrame.new(0, 0.6 * k, 0),
				(6.4 - 2 * u) * k,
				-2 * time,
				{ s = 0.9 * k, lean = 0.9 },
				u * 4 * (1 - fired)
			)
			wreath(CFrame.new(floor(info.Position)), { s = (0.8 + 0.4 * u) * k, yaw = 0.4 * time }, u * 4 * (1 - fired))
		end
	end)
end

local function cannonCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos, targets = floor(info.Position), {}
	for _, also in K.each("LotusCannon", data) do
		if also.Op == "Silence" then
			for i, cell in also.Cells or {} do
				targets[i] = { K.cell(info, cell), cell, also.Seconds or 5 }
			end
		elseif also.Op == "ShieldAura" then -- briars close round whoever stands near him
			for i, e in K.near(info.Seat, pos, also.Radius or 16) do
				K.wear(e, 2.6, "BriWreath", {
					k = 0.3,
					y = 0.6,
					bits = if i <= 5 then { K.motes(BITS, 6, 0.7, 1) } else nil,
					pose = function(t)
						return { yaw = t * 3, y = 1.4 * snap(t / 0.5) }
					end,
				})
			end
		end
	end
	K.wave(pos, "RingThick", GOLD, 34 * k, 0.5)
	K.feel("Play", "SlamHeavy")
	if #targets == 0 then
		return
	end
	local STEP = 0.13
	scene(STEP * #targets + 0.2, function(s)
		local beam, core = s:prop("BriBeam"), s:prop("BriBeam")
		return function(t)
			local from = muzzle(info, rig, k)
			local n = math.clamp(t / STEP + 0.5, 1, #targets)
			local i = math.min(math.floor(n), #targets - 1)
			local to = if #targets == 1 then targets[1][1] else targets[i][1]:Lerp(targets[i + 1][1], snap((n - i) * 2))
			to += up * K.DIE_TOP
			local length = (to - from).Magnitude / 10
			local shown = math.min(t * 20, (STEP * #targets + 0.2 - t) * 8)
			local frame = CFrame.lookAt(from, to)
			beam(frame, { sx = 1.5 + 0.2 * math.sin(t * 60), sy = 1.5, sz = length, roll = t * 8 }, shown)
			core(frame, { sx = 0.8, sy = 0.8, sz = length, roll = -t * 11 }, shown)
		end
	end)
	for i, entry in targets do
		local target, cell, seconds = entry[1], entry[2], entry[3]
		local wait = math.max(STEP * (i - 0.5), 0.02)
		K.hold(CFrame.new(target + up * K.DIE_TOP), "BriLotus", seconds, { -- the die is shut in a flower of light
			k = 0.7,
			delay = wait + 0.05,
			cell = cell,
			every = 5,
			motion = function(u)
				return { yaw = tau * u, s = 1 + 0.04 * math.sin(tau * u * 3) }
			end,
		})
		K.prop(
			K.view(target),
			"BriFlash",
			keys({
				{ 0, { s = 0.2 } },
				{ 0.15, { s = 1.15 }, "back" },
				{ 0.6, { s = 1.05 }, "line" },
				{ 1, { s = 0.7, y = -3 }, "in" },
			}, 0.04, 0.7),
			0.9,
			{ delay = wait }
		)
		K.hold(K.view(target), "BriCoil", seconds, { k = 0.72, delay = wait + 0.1, cell = cell })
		K.later(wait, function()
			strike(target, 1.15)
			K.play({ K.glow(GOLD, 15) }, target + up * K.DIE_TOP)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- A wreath of roots and lotuses turns at his feet, petals drift round him; thorn balls join at the second phase, the tree stands behind him at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local wreath, petals = s:prop("BriWreath"), s:orbit("BriPetal", 4 + phase)
		local orbs = if phase >= 2 then s:orbit("BriOrb", phase) else nil
		local tree = if phase == 3 then s:prop("BriTree") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = back(math.min(t / 0.6, 1))
			wreath(CFrame.new(pos), { s = 0.95 * k * grown, yaw = time * 0.3 }, 1)
			petals(
				CFrame.new(pos + up * (6.6 + 0.8 * math.sin(time * 0.9)) * k) * CFrame.Angles(0.24, 0, 0.12),
				7.4 * k,
				time * 0.55,
				{ s = 0.75 * k, lean = time, y = 0.9 * math.sin(time * 1.9) },
				t * 3
			)
			if orbs then
				orbs(
					CFrame.new(pos + up * (4.6 + 0.4 * math.sin(time * 1.6)) * k),
					8 * k,
					-time * 0.5,
					{ s = 0.3 * k * grown, lean = time * 1.4 },
					1
				)
			end
			if tree then
				tree(
					K.view(pos - Vector3.zAxis * 3 * k),
					{ s = 0.6 * k * grown, roll = 0.015 * math.sin(time * 1.3) },
					1
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.2, function(s) -- a giant lotus opens and he stands up out of it
		local crown, wreath = s:prop("BriCrown"), s:prop("BriWreath")
		return function(t)
			local bud, open = snap(t / 0.4), back(math.clamp((t - 0.55) / 0.4, 0, 1))
			local gone = snap((t - 1.6) / 0.55)
			crown(K.view(pos - up * 13 * gone * k), {
				s = 0.98 * k,
				sx = (0.32 + 0.68 * open) * bud + 0.02,
				sz = (0.32 + 0.68 * open) * bud + 0.02,
				sy = 1.1 * bud + 0.02,
			}, (2.15 - t) * 8)
			wreath(CFrame.new(pos), { s = (0.5 + 0.8 * open) * k, yaw = t }, math.min(t * 4, (2.2 - t) * 4))
		end
	end, true)
	after(0.8, function()
		K.fling(pos + up * 8, LEAVES, 18, 14, 13, k)
		K.play({ K.embers(24, 28, 1.2, BITS), K.glow(GOLD, 22, 0.6) }, pos + up * 7)
	end)
	after(1.45, function()
		K.crater(pos, 17 * k, 6, GOLD, 1.5)
		K.wave(pos, "RingThick", ROSE, 32 * k, 0.55)
		K.play({ K.dust(9, 7) }, pos + up)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s) -- a tree shoots up behind him and flowers
		local tree, roots = s:prop("BriTree"), s:orbit("BriSurge", 6)
		return function(t, u)
			local grown = back(math.min(t / 0.38, 1))
			tree(
				K.view(pos - Vector3.zAxis * 2.6 * k),
				{ s = (0.72 + 0.08 * phase) * k, sy = math.max(grown, 0.02), sx = 0.5 + 0.5 * grown },
				(1 - u) * 5
			)
			roots(
				CFrame.new(pos + up * (-5 + 5 * snap(t / 0.25) - 6 * u * u) * k),
				(6.5 + 3 * snap(u * 2)) * k,
				0.3,
				{ s = 1.05 * k },
				(1 - u) * 5
			)
		end
	end, true)
	K.crater(pos, 18 * k, 5, GOLD, 1.5)
	K.fling(pos + up * 7, LEAVES, 20, 16, 15, 1.05 * k)
	K.wave(pos, "RingThick", GOLD, 36 * k, 0.6)
	K.play({ K.embers(32, 32, 1.4, BITS), K.glow(GOLD, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(GOLD, 14, 0.6), K.embers(14, 18, 1, BITS) }, pos + up * 7)
	K.fling(pos + up * 8, { "BriChip", "BriPetal" }, 10, 7, 6, 0.9 * k, nil, 1.1)
	after(1.05, function()
		K.crater(pos, 17 * k, 4, GOLD, 1.8)
		K.fling(pos + up * 5, { "BriChip", "BriStub", "BriPetal", "BriPetal" }, 28, 14, 15, 1.05 * k, nil, 1.6)
		K.wave(pos, "RingThick", GOLD, 34 * k, 0.6)
		K.play({ K.embers(32, 30, 1.4, BITS), K.glow(GOLD, 24, 0.8), K.dust(10, 8) }, pos + up * 4)
		scene(2.6, function(s) -- pale wood, and one green shoot
			local shoot, chips, petals = s:prop("BriSprout"), s:orbit("BriChip", 6), s:orbit("BriPetal", 6)
			return function(t, u)
				shoot(
					K.view(pos),
					{ s = 1.5 * k * back(math.clamp((t - 0.35) / 0.5, 0, 1)) },
					math.min((t - 0.3) * 6, (1 - u) * 5)
				)
				chips(CFrame.new(pos + up * 0.6), 4.4 * k, 0.4, { s = 0.9 * k, yaw = 1 }, (1 - u) * 5)
				petals(
					CFrame.new(pos + up * (7 - 6 * u) * k),
					(3 + 3 * u) * k,
					t * 1.4,
					{ s = 0.8 * k, lean = t * 2 },
					(1 - u) * 4
				)
			end
		end, true)
	end)
end

return K.Module({
	Windup = { RootLash = lashWindup, ThornOrbs = orbWindup, LeechBuds = budWindup, LotusCannon = cannonWindup },
	Cast = { RootLash = lashCast, ThornOrbs = orbCast, LeechBuds = budCast, LotusCannon = cannonCast },
	Fade = { LotusCannon = 0.75 },
	State = budDue,
	Ahead = 6, -- the server's spot is inside a boss this size
	Top = { RootKnot = 5.8, LeechBud = 5.2, SunLotus = 5 },
	Looks = {
		RootKnot = K.stand("BriKnot", {
			k = 0.7,
			every = 1.6,
			motion = function(u)
				return { sy = 1 + 0.03 * math.sin(tau * u), sx = 1 - 0.02 * math.sin(tau * u) }
			end,
		}),
		LeechBud = K.stand("BriLeech", {
			k = 0.95,
			every = 1.4,
			motion = function(u)
				return {
					sy = 1 + 0.05 * math.sin(tau * u),
					sx = 1 - 0.04 * math.sin(tau * u),
					sz = 1 - 0.04 * math.sin(tau * u),
				}
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 9, 0.9) }, foot + up * 4)
				local drips = s:orbit("BriDrip", 4)
				return function(t)
					local rise = (if still() then 0.5 else t * 0.7) % 1
					drips(CFrame.new(foot + up * (1 + 5 * rise)), 2.6, t, { s = 1 }, math.sin(math.pi * rise) * 2)
				end
			end,
		}),
		SunLotus = K.stand("BriLotus", {
			k = 0.95,
			every = 4,
			motion = function(u)
				return { yaw = tau * u, y = 2.2 + 0.25 * math.sin(tau * u * 2) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 12, 1) }, foot + up * 2)
				local roots, petals = s:orbit("BriSurge", 4), s:orbit("BriPetal", 5)
				return function(t, pulse)
					local time = if still() then 0 else t
					roots(CFrame.new(foot + up * (-4 + 3.6 * snap(t / 0.4))), 2.4, 0.4, { s = 0.62 * pulse }, 1)
					petals(
						CFrame.new(foot + up * (5 + 0.4 * math.sin(time * 2))),
						4,
						-time,
						{ s = 0.7, lean = 0.8 },
						t * 3
					)
				end
			end,
		}),
	},
	Shards = {
		RootKnot = { "BriStub", WHITE, 0.8 },
		LeechBud = { "BriPetal", WHITE, 1 },
		SunLotus = { "BriPetal", WHITE, 1.1 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.56, [3] = 0.8 },
	Phase = phaseUp,
	Death = death,
})
