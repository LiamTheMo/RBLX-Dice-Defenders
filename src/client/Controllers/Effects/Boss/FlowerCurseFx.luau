-- Flower Curse (W4B1, kit PatchworkCalamity): cut-gem lotus petals, green crosses, needles and violet thread, roots and antlers. Props: tools/dice_props/FLO.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local PINK, VIOLET, LEAF = hex("FF62C4"), hex("A53CF0"), hex("B4DE28")
local K = require(script.Parent.BossFxKit)(
	"FlowerCurseFx",
	{ pale = hex("FFE0F6"), main = PINK, deep = hex("6E1E96"), rock = hex("4A4250") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local BLOOM_BITS = { { 0, hex("FFF0FA") }, { 0.4, PINK }, { 1, hex("8A1E8C") } }
local LIFE_BITS = { { 0, hex("FBFFD8") }, { 0.4, LEAF }, { 1, hex("2E7A3A") } }

local function handOf(rig, side, k)
	return RigJoint.Position(rig, "Fist_" .. side) or floor(rig.model:GetPivot().Position) + up * 5 * k
end

local function cellAt(info, cell)
	return floor(Layout.CellPosition(cell, info.Seat, info.Arena))
end

local function petals(pos, count, radius, high, k)
	K.fling(pos, { "FloPetal", "FloShard", "FloLeaf" }, count, radius, high, k, nil, 1.6)
end

-- 1. Cursed Mend: he drinks from the ground, the lotus opens round him and the life goes into everyone near -------------------------------------------

local function mendWindup(info, _, rig, seconds)
	return scene(seconds + 0.05, function(s)
		local k, swirl = K.tall(rig), s:prop("FloSwirl")
		local leaves, buds = s:orbit("FloLeaf", 7), s:orbit("FloPetal", 6)
		s:emit({ K.motes(LIFE_BITS, 24, 1.1) }, floor(info.Position) + up * 0.6)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			local pull = snap(u) -- everything green in the ground runs to his fists
			swirl(CFrame.new(pos + up * 0.4), { s = (1.9 - 1.1 * pull) * k, yaw = 5 * turn }, u * 5)
			leaves(
				CFrame.new(pos + up * (0.8 + 0.5 * math.sin(turn * 5))),
				(13 - 9 * pull) * k,
				2 * turn,
				{ s = 0.9 * k, lean = 1.3 },
				u * 6
			)
			buds(
				CFrame.new(pos + up * (1 + 6 * u) * k),
				(10 - 5 * pull) * k,
				-2.4 * turn,
				{ s = 0.9 * k, lean = 0.8 },
				u * 6
			)
		end
	end)
end

local function mendCast(info, rig)
	local data, k, pos = info.Info or {}, K.tall(rig), floor(info.Position)
	K.feel("Shake", 0.25)
	prop(
		K.view(pos),
		"FloLotus",
		keys({
			{ 0, { s = 0.3, sy = 0.4, yaw = -0.6 } },
			{ 0.22, { s = 1.05, sy = 1.1, yaw = 0 }, "out" },
			{ 0.75, { s = 1 } },
			{ 1, { s = 1.12, sy = 0.05, y = -0.4 }, "in" },
		}, 0.03, 0.9),
		1.7,
		{ k = 1.05 * k }
	)
	scene(1.5, function(s) -- three crosses climb round him
		local crosses, swirl = { s:prop("FloCross"), s:prop("FloCross"), s:prop("FloCross") }, s:prop("FloSwirl")
		return function(t, u)
			for i, put in crosses do
				local grown = back(math.clamp((t - 0.08 * i) / 0.35, 0, 1))
				local side = ({ -6.2, 6.4, -3.4 })[i]
				put(K.view(pos + Vector3.new(side, ({ 6.5, 8, 2.5 })[i] + 4 * u, if i == 3 then 5 else 1.5) * k), {
					s = ({ 1.05, 0.95, 1.3 })[i] * k * math.max(grown, 0.01),
					roll = 0.12 * math.sin(t * 4 + i),
					yaw = 0.5 * math.sin(t * 2.5 + i),
				}, (1 - u) * 5)
			end
			swirl(CFrame.new(pos + up * (0.5 + 7 * u) * k), { s = (1.05 + 0.3 * u) * k, yaw = -6 * t }, (1 - u) * 4)
		end
	end)
	K.wave(pos, "RingThick", LEAF, 30 * k, 0.6)
	K.wave(pos, "RingThin", PINK, 38 * k, 0.75, 0.08)
	petals(pos + up * 2, 12, 11, 12, 1.1 * k)
	K.play({ K.embers(22, 22, 1.2, LIFE_BITS), K.glow(LEAF, 18) }, pos + up * 5 * k)
	for _, also in data.Also or { data } do
		if also.Op == "Heal" then
			for i, e in K.near(info.Seat, pos, also.Radius or 16) do
				if e.kind ~= "Boss" and i <= 10 then
					K.wear(e, 1.1, "FloCross", {
						k = 0.55,
						y = 3.6,
						bits = if i <= 5 then { K.motes(LIFE_BITS, 7, 0.7, 1) } else nil,
						pose = function(t)
							return { y = 2.2 * snap(t), yaw = 2.5 * t, s = back(math.min(t / 0.25, 1)) }
						end,
					})
				end
			end
		end
	end
end

-- 2. Domain Barrier: a shell of petals is closed over him and lotus buds shut on the five best dice until the talisman breaks ----------------------------

local function domainWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, dome, swirl, petal = K.tall(rig), s:prop("FloDome"), s:prop("FloSwirl"), s:orbit("FloShard", 10)
		s:emit({ K.motes(BLOOM_BITS, 20, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			local rise = snap((u - 0.5) / 0.4)
			petal(
				CFrame.new(pos + up * (1.5 + 3 * u) * k),
				(11 - 2 * u) * k,
				turn * (1 + 2 * u),
				{ s = 0.95 * k, lean = 0.5 },
				math.min(u * 6, (1.05 - rise) * 5)
			)
			dome(
				K.view(pos),
				{ s = (0.8 + 0.1 * rise) * k, sy = math.max(rise, 0.02), y = -5 * (1 - rise) * k },
				if u > 0.48 then 1 else 0
			)
			swirl(CFrame.new(pos + up * 0.4), { s = (0.8 + 0.9 * u) * k, yaw = -4 * turn }, u * 5)
		end
	end)
end

local function domainCast(info, rig)
	local data, k, pos = info.Info or {}, K.tall(rig), floor(info.Position)
	K.feel("Play", "SlamHeavy", 0.8)
	prop( -- the shell holds for a breath, then its cells let go
		K.view(pos),
		"FloDome",
		keys({
			{ 0, { s = 0.9 } },
			{ 0.12, { s = 0.97 }, "out" },
			{ 0.7, { s = 0.9 } },
			{ 1, { s = 1.15, sy = 0.04 }, "in" },
		}, 0, 0.86),
		1.35,
		{ k = k }
	)
	K.crater(pos, 17 * k, 5, VIOLET, 1.4)
	K.wave(pos, "RingThick", VIOLET, 34 * k, 0.6)
	K.play({ K.embers(28, 32, 1.4, BLOOM_BITS), K.glow(VIOLET, 22) }, pos + up * 5 * k)
	after(1.05 / Clock.Mult(), function()
		petals(pos + up * 7 * k, 12, 14, 10, 1.1 * k)
	end)
	local from, FLIGHT = pos + up * 11 * k, 0.42
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.09 * (i - 1)
		scene(wait + FLIGHT, function(s) -- a petal from the top of the shell to every die
			local put, tail = s:prop("FloShard"), s:prop("FloPetal")
			return function(t)
				for j, one in { put, tail } do
					local u = math.clamp((t - wait - 0.05 * (j - 1)) / FLIGHT, 0, 1)
					one(
						CFrame.new(from:Lerp(target + up * 2, u) + up * 16 * u * (1 - u)),
						{ yaw = t * 11 + j, lean = t * 8, s = 1.35 },
						if u > 0 and u < 1 then 1 else 0
					)
				end
			end
		end)
		K.hold(K.view(target), "FloBud", data.Seconds or 12, {
			k = 0.74,
			delay = wait + FLIGHT - 0.02,
			cell = cell,
			id = data.ObjectId,
			every = 2.6,
			motion = function(u)
				return {
					sy = 1 + 0.04 * math.sin(tau * u),
					sx = 1 - 0.03 * math.sin(tau * u),
					sz = 1 - 0.03 * math.sin(tau * u),
				}
			end,
		})
		after((wait + FLIGHT) / Clock.Mult(), function()
			K.feel("Shake", 0.12)
			K.wave(target, "RingThin", PINK, 13, 0.4)
			petals(target + up, 5, 8, 12, 0.75)
			K.play({ K.embers(12, 18, 1, BLOOM_BITS), K.dust(3, 3) }, target + up * 2)
		end)
	end
end

-- 3. Stitch Swap: he draws a thread through the air; needles drop on two dice at a time and the thread pulls them across ---------------------------------

local function between(a, b) -- frame and length factor of a ten-stud thread from a to b
	local way = b - a
	return CFrame.lookAt(a, a + (if way.Magnitude > 0.05 then way else Vector3.zAxis)),
		math.max(way.Magnitude, 0.5) / 10
end

local function stitchWindup(info, _, rig, seconds)
	return scene(seconds + 0.12, function(s)
		local k, line = K.tall(rig), s:prop("FloThread")
		local needles = { s:prop("FloNeedle"), s:prop("FloNeedle") }
		s:emit({ K.motes(BLOOM_BITS, 12, 0.9) }, floor(info.Position) + up * 5)
		return function(t, u)
			local a, b = handOf(rig, "L", k) + Vector3.zAxis * 0.9 * k, handOf(rig, "R", k) + Vector3.zAxis * 0.9 * k
			local at, long = between(a, b)
			line(at, { s = 1.1 * k, sz = long / (1.1 * k), roll = if still() then 0 else 0.5 * math.sin(t * 6) }, u * 6)
			for i, put in needles do
				put(
					K.view(if i == 1 then a else b),
					{ s = 0.62 * k * back(math.min(t / 0.3, 1)), roll = (3 - 2 * i) * (0.7 + 0.5 * u), y = -1.5 * k },
					u * 6
				)
			end
		end
	end)
end

local function stitchCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	K.feel("Shake", 0.22)
	K.wave(floor(info.Position), "RingThin", VIOLET, 24 * k, 0.45)
	K.play({ K.embers(16, 22, 1.1, BLOOM_BITS), K.glow(PINK, 14) }, (handOf(rig, "L", k) + handOf(rig, "R", k)) / 2)
	for _, also in data.Also or { data } do
		local cells = also.Cells or {}
		if also.Op == "Swap" then
			for i = 1, #cells - 1, 2 do
				local a, b, wait = cellAt(info, cells[i]), cellAt(info, cells[i + 1]), 0.09 * (i - 1)
				local TIME = 1.35
				scene(wait + TIME, function(s)
					local lines = { s:prop("FloThread"), s:prop("FloThread") }
					local needles, frames =
						{ s:prop("FloNeedle"), s:prop("FloNeedle") }, { s:prop("FloSeam"), s:prop("FloSeam") }
					return function(t)
						local v = math.clamp((t - wait) / TIME, 0, 1)
						local fall, tight = snap(v / 0.16), math.clamp((v - 0.45) / 0.35, 0, 1)
						local gone = math.min((1 - v) * 7, 1)
						for n, at in { a, b } do
							local high = if n == 1 then a else b
							needles[n](
								K.view(
									high + up * (K.DIE_TOP - 0.6 + 15 * (1 - fall) + 5 * math.max(0, v - 0.82) / 0.18)
								),
								{ s = 0.78, roll = (2 * n - 3) * (0.3 + 0.25 * tight) },
								if v > 0 then gone else 0
							)
							frames[n](
								CFrame.new(at),
								{ s = 0.98 * back(math.clamp((v - 0.12) / 0.2, 0, 1)), yaw = 0 },
								if v > 0.12 then gone else 0
							)
							local eye, over = high + up * (K.DIE_TOP + 3), (if n == 1 then b else a) + up * 1.5
							local reach = snap((v - 0.16) / 0.25)
							local frame, long = between(eye, eye:Lerp(over, math.max(reach, 0.05)))
							lines[n](frame, {
								s = 1.15,
								sz = long / 1.15,
								sy = 1 - 0.85 * tight,
								roll = 0.1 * math.sin(t * 42) * tight,
							}, if v > 0.16 then gone else 0)
						end
					end
				end)
				for n, at in { a, b } do
					after((wait + 0.22 * n * 0.9) / Clock.Mult(), function()
						K.fling(at + up * K.DIE_TOP, "FloPetal", 3, 6, 9, 0.55)
						K.play({ K.embers(8, 16, 0.9, BLOOM_BITS) }, at + up * K.DIE_TOP)
					end)
				end
			end
		elseif also.Op == "Shuffle" then
			for i, cell in cells do -- a needle nails the pip that is lost
				local target = cellAt(info, cell)
				prop(
					K.view(target + up * (K.DIE_TOP - 0.8)),
					"FloNeedle",
					keys({
						{ 0, { y = 16 } },
						{ 0.16, { y = 0 }, "in" },
						{ 0.8, { y = 0, roll = 0.08 } },
						{ 1, { y = 0.6, s = 0.3 }, "in" },
					}, 0.02, 0.86),
					1.2,
					{ k = 1, delay = 0.35 + 0.1 * i }
				)
				after((0.55 + 0.1 * i) / Clock.Mult(), function()
					K.feel("Shake", 0.14)
					K.wave(target, "RingThin", PINK, 12, 0.35)
					petals(target + up * K.DIE_TOP, 5, 8, 12, 0.7)
					K.play({ K.embers(12, 18, 1, BLOOM_BITS) }, target + up * K.DIE_TOP)
				end)
			end
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Leaves and petals drift round him; from the second phase the antlers stay out behind him, at the third the great flower stands open.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BLOOM_BITS, 4 + 2 * phase, 0.8) }, Vector3.zero, host)
		local leaves, pinks, swirl = s:orbit("FloLeaf", 3 + phase), s:orbit("FloPetal", 3 + phase), s:prop("FloSwirl")
		local antlers = if phase >= 2 then s:prop("FloBranches") else nil
		local flower = if phase >= 3 then s:prop("FloFan") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position) -- not e.part: the step slides the model
			host.CFrame = CFrame.new(pos + up * 2)
			leaves(
				CFrame.new(pos + up * (4.6 + 0.4 * math.sin(time * 1.4)) * k) * CFrame.Angles(0.2, 0, 0.12),
				7.6 * k,
				time * 0.7,
				{ s = 0.85 * k, lean = 1, roll = time * 0.8, y = 0.5 * math.sin(time * 2) },
				t * 3
			)
			pinks(
				CFrame.new(pos + up * (3.4 + 0.4 * math.sin(time * 1.8)) * k) * CFrame.Angles(-0.18, 0, 0.1),
				7 * k,
				-time * 0.9,
				{ s = 0.85 * k, lean = 0.9, roll = time, y = 0.6 * math.sin(time * 1.7) },
				t * 3
			)
			swirl(
				CFrame.new(pos + up * (2.4 + 0.5 * math.sin(time)) * k)
					* CFrame.Angles(0.1 * math.sin(time), 0, 0.1 * math.cos(time)),
				{ s = 1.02 * k, yaw = -1.6 * time },
				t * 2
			)
			local grown = math.max(back(math.min(t / 0.6, 1)), 0.01)
			if antlers then
				antlers(
					K.view(pos - Vector3.zAxis * 2.2 * k),
					{ s = 0.62 * k * grown, roll = 0.02 * math.sin(time * 1.3), y = 1.5 * k },
					1
				)
			end
			if flower then
				flower(
					K.view(pos - Vector3.zAxis * 4 * k),
					{ s = (0.72 + 0.015 * math.sin(time * 2)) * k * grown },
					0.92
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.dust(8, 6) }, pos)
	scene(2.5, function(s) -- roots break the floor, he climbs out between them, the flower opens at his back
		local roots, flower = s:prop("FloRoots"), s:prop("FloFan")
		return function(t)
			local out, bloom, away =
				back(math.clamp((t - 0.04) / 0.4, 0, 1)),
				back(math.clamp((t - 0.85) / 0.35, 0, 1)),
				snap((t - 2) / 0.45)
			roots(K.view(pos), { s = 0.98 * k, y = -9 * (1 - out) * k - 9 * away * k }, 1)
			flower(
				K.view(pos - Vector3.zAxis * 3.8 * k),
				{ s = 0.92 * k * math.max(bloom, 0.02), sy = 1 - 0.95 * away },
				if t > 0.85 then 1 - away else 0
			)
		end
	end, true)
	after(0.1, function()
		K.crater(pos, 19 * k, 7, VIOLET, 2)
		K.fling(pos + up, { "FloSlab", "FloSlab", "FloBark" }, 12, 13, 15, 1.1 * k)
		K.feel("Shake", 0.3)
	end)
	after(0.56, function()
		K.feel("Play", "SlamHeavy", 0.8)
		K.wave(pos, "RingThick", PINK, 32 * k, 0.55)
		K.play({ K.embers(20, 26, 1.2, BLOOM_BITS), K.dust(9, 7) }, pos + up * 2)
	end)
	after(1.05, function()
		K.feel("Shake", 0.28)
		petals(pos + up * 7 * k, 18, 15, 10, 1.1 * k)
		K.wave(pos, "RingThin", PINK, 40 * k, 0.7)
		K.play({ K.glow(PINK, 24, 0.6), K.embers(18, 24, 1.2, BLOOM_BITS) }, pos + up * 7)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "SlamHeavy", 0.7)
	scene(1.6, function(s) -- antlers and flower burst out of him
		local antlers, flower, lotus = s:prop("FloBranches"), s:prop("FloFan"), s:prop("FloLotus")
		return function(t, u)
			local open, shown = back(math.min(t / 0.35, 1)), math.min((1 - u) * 5, 1)
			antlers(
				K.view(pos - Vector3.zAxis * 2.4 * k),
				{ s = (0.7 + 0.06 * phase) * k * math.max(open, 0.02), y = 1.5 * k },
				shown
			)
			flower(
				K.view(pos - Vector3.zAxis * 4.2 * k),
				{ s = (0.86 + 0.05 * phase) * k * math.max(back(math.clamp((t - 0.1) / 0.4, 0, 1)), 0.02) },
				shown
			)
			lotus(K.view(pos), { s = 1.05 * k * math.max(open, 0.02), sy = 0.6 }, shown)
		end
	end, true)
	petals(pos + up * 6 * k, 18, 17, 14, 1.15 * k)
	K.crater(pos, 17 * k, 5, VIOLET, 1.5)
	K.wave(pos, "RingThick", PINK, 34 * k, 0.6)
	K.play({ K.embers(32, 34, 1.4, BLOOM_BITS), K.glow(PINK, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(PINK, 16, 0.6), K.embers(16, 22, 1.1, BLOOM_BITS) }, pos + up * 7)
	scene(1.75, function(s) -- the flower at his back opens once more and closes over him
		local flower, lotus = s:prop("FloFan"), s:prop("FloLotus")
		return function(t)
			local open, shut = back(math.min(t / 0.45, 1)), snap((t - 1) / 0.36)
			local last = math.clamp((t - 1.4) / 0.35, 0, 1)
			flower(
				K.view(pos - Vector3.zAxis * 3.8 * k),
				{ s = 0.95 * k * math.max(open, 0.02), sx = 1 - 0.75 * shut, lean = -0.25 * shut },
				(1 - last) * 3
			)
			lotus(
				K.view(pos),
				{ s = k * math.max(open, 0.02), sx = 1 - 0.45 * shut, sz = 1 - 0.45 * shut, sy = 1 + 0.7 * shut },
				(1 - last) * 3
			)
		end
	end, true)
	after(1.36, function()
		K.feel("Play", "SlamHeavy")
		K.crater(pos, 19 * k, 6, VIOLET, 1.9)
		petals(pos + up * 4 * k, 24, 19, 18, 1.2 * k)
		K.fling(pos + up * 3, { "FloBark", "FloSlab" }, 10, 15, 16, 1.2 * k, nil, 1.5)
		K.wave(pos, "RingThick", PINK, 36 * k, 0.6)
		K.wave(pos, "RingThin", LEAF, 46 * k, 0.75, 0.08)
		K.play({ K.embers(38, 36, 1.5, BLOOM_BITS), K.dust(10, 8), K.glow(PINK, 28, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = { CursedMend = mendWindup, DomainBarrier = domainWindup, StitchSwap = stitchWindup },
	Cast = { CursedMend = mendCast, DomainBarrier = domainCast, StitchSwap = stitchCast },
	Top = { BarrierTalisman = 10.5 },
	Looks = {
		BarrierTalisman = K.stand("FloTalisman", {
			k = 0.82,
			every = 3.4,
			motion = hover({}, { rock = 0.035 }),
			more = function(s, foot)
				s:emit({ K.motes(BLOOM_BITS, 7, 0.9) }, foot + up * 2)
				local swirl = s:prop("FloSwirl")
				return function(t, pulse)
					swirl(CFrame.new(foot + up * 0.5), { s = 0.62 * pulse, yaw = if still() then 0 else -2 * t }, t * 3)
				end
			end,
		}),
	},
	Shards = { BarrierTalisman = { "FloBark", WHITE, 0.9 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.48, [3] = 1 },
	Phase = phaseUp,
	Death = death,
})
