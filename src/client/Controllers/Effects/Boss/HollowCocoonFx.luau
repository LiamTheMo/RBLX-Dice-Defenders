-- Hollow Cocoon Colossus (W4B3, kit GroveTitan): roots, mossy bark, saplings, the white and pink lotus, gold light. Props: tools/dice_props/GRO.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local LEAF, GOLD, ROSE = hex("B4DE28"), hex("FFD24A"), hex("FF9CC0")
local K = require(script.Parent.BossFxKit)(
	"HollowCocoonFx",
	{ pale = hex("F6FFD0"), main = LEAF, deep = hex("3E6A1E"), rock = hex("6E5A48") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back = Motion.keys, Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local LIFE_BITS = { { 0, hex("FFFBE0") }, { 0.4, GOLD }, { 1, hex("7AA81E") } }
local ROSE_BITS = { { 0, WHITE }, { 0.4, ROSE }, { 1, hex("B8406E") } }

local function cellAt(info, cell)
	return floor(Layout.CellPosition(cell, info.Seat, info.Arena))
end

local function scatter(pos, count, radius, high, k)
	K.fling(pos, { "GroLeaf", "GroPetal", "GroLeaf", "GroBead" }, count, radius, high, k, nil, 1.6)
end

local function between(a, b) -- frame and length factor of a ten-stud root from a to b
	local way = b - a
	return CFrame.lookAt(a, a + (if way.Magnitude > 0.05 then way else Vector3.zAxis)),
		math.max(way.Magnitude, 0.5) / 10
end

-- 1. Root Bind: it heaves at the ground until roots run under the board and close over four dice ------------------------------------------------------

local function bindWindup(info, _, rig, seconds)
	return scene(seconds + 0.25, function(s)
		local k, humps = K.tall(rig), {}
		for i = 1, 5 do
			humps[i] = s:prop("GroTendril")
		end
		local leaves = s:orbit("GroLeaf", 6)
		s:emit({ K.motes(LIFE_BITS, 16, 1), K.dust(2, 4) }, floor(info.Position) + up * 0.5)
		return function(t, u)
			local at, turn = K.stance(rig, floor(info.Position)), if still() then 0 else t
			local out = math.clamp((t - seconds) / 0.25, 0, 1)
			for i, put in humps do -- they swell out of the floor round its claws
				local grown = snap((u - 0.3 - 0.05 * i) / 0.45)
				put(
					at * CFrame.new(0, -0.6 * k, -1.5 * k) * CFrame.Angles(0, (i - 3) * 0.55, 0),
					{ s = 0.95 * k, sz = math.max(grown, 0.03), sy = 1 + 0.5 * u + 0.18 * math.sin(turn * 26 + i) * u },
					if grown > 0 then 1 - out else 0
				)
			end
			leaves(
				CFrame.new(at.Position + up * (1 + 3 * u) * k),
				(11 - 3 * u) * k,
				2 * turn,
				{ s = 0.95 * k, lean = 1, roll = turn },
				u * 4
			)
		end
	end)
end

local function bindCast(info, rig)
	local data, k, pos = info.Info or {}, K.tall(rig), floor(info.Position)
	K.feel("Play", "SlamHeavy", 0.8)
	K.crater(pos, 17 * k, 6, LEAF, 1.6)
	K.wave(pos, "RingThick", LEAF, 30 * k, 0.5)
	K.fling(pos + up, { "GroRock", "GroLeaf" }, 12, 12, 14, 1.1 * k)
	K.play({ K.embers(18, 24, 1.2, LIFE_BITS), K.dust(9, 7) }, pos + up)
	local seconds, RUN = data.Seconds or 9, 0.42
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.07 * (i - 1)
		scene(wait + RUN + 0.75, function(s) -- a root races over the floor to the die
			local root = s:prop("GroTendril")
			local frame, long = between(pos + up * 0.2, target + up * 0.2)
			return function(t)
				local u, away = snap((t - wait) / RUN), snap((t - wait - RUN - 0.25) / 0.5)
				root(
					frame,
					{ s = 1.15, sz = long / 1.15 * math.max(u, 0.02), y = -2.4 * away, sy = 1.3 },
					if t > wait then 1 else 0
				)
			end
		end)
		K.hold(K.view(target) * CFrame.Angles(0, 0.25 * (i % 3 - 1), 0), "GroRoots", seconds, {
			k = 0.72,
			delay = wait + RUN - 0.04,
			cell = cell,
			id = data.ObjectId,
			every = 2.4,
			motion = function(u) -- they squeeze
				return {
					sx = 1 - 0.03 * math.sin(tau * u),
					sz = 1 - 0.03 * math.sin(tau * u),
					sy = 1 + 0.02 * math.sin(tau * u),
				}
			end,
		})
		after((wait + RUN) / Clock.Mult(), function()
			K.feel("Shake", 0.15)
			K.wave(target, "RingThin", LEAF, 13, 0.4)
			K.fling(target + up, { "GroRock", "GroLeaf" }, 6, 8, 12, 0.7)
			K.play({ K.embers(10, 16, 1, LIFE_BITS), K.dust(4, 4) }, target + up)
		end)
	end
end

-- 2. Saplings: one beat of the wings sows the road and three young trees shoot up where its brood comes out -------------------------------------------

local function sowWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, breeze = K.tall(rig), s:prop("GroBreeze")
		local seeds, leaves = s:orbit("GroBead", 9), s:orbit("GroLeaf", 6)
		s:emit({ K.motes(LIFE_BITS, 16, 0.9) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			seeds(
				CFrame.new(pos + up * (3 + 7 * u) * k) * CFrame.Angles(0.15, 0, 0.1),
				(9 - 2 * u) * k,
				2.2 * turn + 2 * turn * turn,
				{ s = 1.5 * k, y = 0.6 * math.sin(turn * 6) },
				u * 6
			)
			leaves(CFrame.new(pos + up * (2 + 5 * u) * k), (8 + u) * k, -2.4 * turn, { s = 1 * k, lean = 0.9 }, u * 5)
			breeze(CFrame.new(pos + up * (2 + 6 * u) * k), { s = (1.4 - 0.2 * u) * k, yaw = 6 * turn }, u * 4)
		end
	end)
end

local function sowCast(info, rig)
	local k, pos = K.tall(rig), floor(info.Position)
	local stance = K.stance(rig, pos)
	K.feel("Play", "SlamLight")
	K.wave(pos, "RingThin", LEAF, 34 * k, 0.55)
	scatter(pos + up * 6 * k, 14, 16, 8, 1.1 * k)
	K.play({ K.embers(20, 28, 1.2, LIFE_BITS), K.dust(6, 7) }, pos + up * 4)
	for i, spot in { { -5.5, -6 }, { 5.5, -6.5 }, { 0, -10 } } do
		local target, wait = floor((stance * CFrame.new(spot[1] * k, 0, spot[2] * k)).Position), 0.1 * (i - 1)
		scene(wait + 0.34, function(s) -- the seed arcs down first
			local put = s:prop("GroBead")
			return function(t)
				local u = math.clamp((t - wait) / 0.34, 0, 1)
				put(
					CFrame.new((pos + up * 9 * k):Lerp(target, u) + up * 14 * u * (1 - u)),
					{ s = 2.2 },
					if u > 0 then 1 else 0
				)
			end
		end)
		prop(
			K.view(target) * CFrame.Angles(0, 0.7 * i, 0),
			"GroSapling",
			keys({
				{ 0, { s = 0.12, sy = 0.2 } },
				{ 0.12, { s = 1, sy = 1.28 }, "out" },
				{ 0.2, { s = 1, sy = 0.94 } },
				{ 0.28, { s = 1 } },
				{ 0.8, { s = 1, roll = 0.05 } },
				{ 1, { s = 0.7, y = -6 }, "in" },
			}, 0.01, 0.93),
			2.6,
			{ k = 1.05 * k, delay = wait + 0.32 }
		)
		after((wait + 0.34) / Clock.Mult(), function()
			K.feel("Shake", 0.12)
			K.wave(target, "RingThin", GOLD, 13 * k, 0.4)
			K.fling(target + up, { "GroRock", "GroLeaf", "GroBead" }, 7, 7, 13, 0.8 * k)
			K.play({ K.embers(10, 18, 1, LIFE_BITS), K.dust(4, 4) }, target + up)
		end)
	end
end

-- 3. Bark Armor: mossy bark stands up out of the floor, shuts round it, and stays on it and on its brood ----------------------------------------------

local function barkWindup(info, _, rig, seconds)
	return scene(seconds + 0.05, function(s)
		local k, shell, husks = K.tall(rig), s:prop("GroShell"), s:orbit("GroHusk", 6)
		s:emit({ K.motes(LIFE_BITS, 14, 1), K.dust(2, 4) }, floor(info.Position) + up * 0.5)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			local rise = snap((u - 0.3) / 0.6)
			shell(
				K.view(
					pos + Vector3.new(if still() then 0 else 0.12 * math.sin(t * 45) * rise, -10.5 * (1 - rise) * k, 0)
				),
				{ s = 1.0 * k, sx = 1.35 - 0.3 * u, sz = 1.35 - 0.3 * u },
				if u > 0.28 then 1 else 0
			)
			husks(
				CFrame.new(pos + up * (1 + 5 * u) * k),
				(12 - 4 * u) * k,
				1.8 * turn,
				{ s = 0.95 * k, lean = 0.4 },
				u * 6
			)
		end
	end)
end

local function barkCast(info, rig)
	local data, k, pos = info.Info or {}, K.tall(rig), floor(info.Position)
	K.feel("Play", "SlamHeavy", 0.8)
	prop( -- shut, a knock, then it opens like a calyx and sinks
		K.view(pos),
		"GroShell",
		keys({
			{ 0, { sx = 1.05, sz = 1.05 } },
			{ 0.06, { sx = 0.84, sz = 0.84, sy = 1.12 }, "in" },
			{ 0.14, { sx = 0.92, sz = 0.92, sy = 1 }, "out" },
			{ 0.66, { sx = 0.94, sz = 0.94 } },
			{ 0.8, { sx = 1.25, sz = 1.25, sy = 0.85 } },
			{ 1, { sx = 1.3, sz = 1.3, y = -11 }, "in" },
		}, 0, 0.97),
		2.4,
		{ k = 1.0 * k }
	)
	K.crater(pos, 16 * k, 5, LEAF, 1.5)
	K.wave(pos, "RingThick", GOLD, 30 * k, 0.55)
	K.fling(pos + up * 2, { "GroRock", "GroLeaf" }, 12, 12, 14, 1.05 * k)
	K.play({ K.embers(20, 24, 1.2, LIFE_BITS), K.dust(8, 7), K.glow(GOLD, 18) }, pos + up * 3)
	for _, also in data.Also or { data } do
		if also.Op == "ShieldAura" then
			for i, e in K.near(info.Seat, pos, also.Radius or 14) do
				if e.kind ~= "Boss" and i <= 10 then -- every one of its brood puts a piece on
					K.wear(e, 2.6, "GroHusk", {
						k = 0.85,
						y = 2.2,
						back = -1.8,
						bits = if i <= 5 then { K.motes(LIFE_BITS, 5, 0.6, 1) } else nil,
						pose = function(t)
							return { y = 2.6 * (1 - snap(t / 0.3)), roll = 0.1 * math.sin(t * 5) }
						end,
					})
				end
			end
		end
	end
end

-- 4. Bloom: the great lotus breathes under it for three seconds and opens; the light heals everything near --------------------------------------------

local function bloomWindup(info, _, rig, seconds)
	return scene(seconds + 0.02, function(s)
		local k, flower, breeze = K.tall(rig), s:prop("GroBloom"), s:prop("GroBreeze")
		local beads, petals = s:orbit("GroBead", 10), s:orbit("GroPetal", 6)
		s:emit({ K.motes(LIFE_BITS, 24, 1.2) }, floor(info.Position) + up)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			local breath = 0.05 * math.sin(tau * u * 3)
			local tight = snap((u - 0.86) / 0.14) -- it draws itself together before it opens
			local wide = (0.34 + 0.3 * u + breath) * (1 - 0.35 * tight)
			flower(
				CFrame.new(pos) * CFrame.Angles(0, 0.8 * u, 0),
				{ s = k, sx = wide, sz = wide, sy = (0.5 + 1.1 * u - breath + 0.5 * tight) },
				u * 8
			)
			local pull = turn * 0.8 % 1
			beads(
				CFrame.new(pos + up * (8 - 6 * pull) * k),
				(13 * (1 - pull) + 2) * k,
				1.5 * turn,
				{ s = 1.6 * k },
				math.min(pull * 6, (1 - pull) * 5)
			)
			petals(
				CFrame.new(pos + up * (3 + 0.6 * math.sin(turn * 2)) * k),
				(10.5 - 2 * u) * k,
				-1.4 * turn,
				{ s = 1 * k, lean = 0.9, roll = turn },
				u * 6
			)
			breeze(CFrame.new(pos + up * (1 + 5 * u) * k), { s = (1.6 - 0.5 * u) * k, yaw = 3 * turn }, u * 4)
		end
	end)
end

local function bloomCast(info, rig)
	local data, k, pos = info.Info or {}, K.tall(rig), floor(info.Position)
	K.feel("Play", "SlamHeavy")
	prop(
		CFrame.new(pos) * CFrame.Angles(0, 0.8, 0),
		"GroBloom",
		keys({
			{ 0, { sx = 0.4, sz = 0.4, sy = 1.9 } },
			{ 0.14, { sx = 1.12, sz = 1.12, sy = 1 }, "out" },
			{ 0.24, { sx = 1, sz = 1, sy = 1.05 } },
			{ 0.76, { sy = 1 } },
			{ 1, { sx = 1.1, sz = 1.1, sy = 0.05, y = -0.3 }, "in" },
		}, 0, 0.94),
		2.2,
		{ k = 1.02 * k }
	)
	K.wave(pos, "RingThick", GOLD, 42 * k, 0.65)
	K.wave(pos, "RingThin", ROSE, 52 * k, 0.85, 0.1)
	scatter(pos + up * 3, 20, 18, 15, 1.2 * k)
	K.play({ K.embers(38, 32, 1.6, LIFE_BITS), K.embers(18, 24, 1.3, ROSE_BITS), K.glow(GOLD, 28, 0.8) }, pos + up * 4)
	scene(1.5, function(s) -- a crown of light climbs off the flower
		local beads, breeze = s:orbit("GroBead", 10), s:prop("GroBreeze")
		return function(t, u)
			beads(CFrame.new(pos + up * (2 + 12 * snap(u)) * k), (9 + 2 * u) * k, 3 * t, { s = 1.7 * k }, (1 - u) * 4)
			breeze(CFrame.new(pos + up * (1 + 9 * snap(u)) * k), { s = 1.3 * k, yaw = -6 * t }, (1 - u) * 4)
		end
	end)
	for _, also in data.Also or { data } do
		if also.Op == "Heal" then
			for i, e in K.near(info.Seat, pos, also.Radius or 20) do
				if e.kind ~= "Boss" and i <= 10 then
					K.wear(e, 1.4, "GroBloom", {
						k = 0.2,
						bits = if i <= 5 then { K.motes(LIFE_BITS, 8, 0.7, 1) } else nil,
						pose = function(t)
							return { s = back(math.min(t / 0.35, 1)), yaw = 1.5 * t }
						end,
					})
				end
			end
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Leaves and drops of light drift round it; bark hangs about it from the second phase, the tree in flower stands behind it at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(LIFE_BITS, 4 + 2 * phase, 0.8) }, Vector3.zero, host)
		local leaves, beads, breeze = s:orbit("GroLeaf", 4 + phase), s:orbit("GroBead", 4 + phase), s:prop("GroBreeze")
		local husks = if phase >= 2 then s:orbit("GroHusk", 4) else nil
		local tree = if phase >= 3 then s:prop("GroTree") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position) -- not e.part: the step slides the model
			host.CFrame = CFrame.new(pos + up * 2)
			leaves(
				CFrame.new(pos + up * (4 + 0.4 * math.sin(time * 1.4)) * k) * CFrame.Angles(0.16, 0, 0.1),
				8.4 * k,
				time * 0.65,
				{ s = 0.95 * k, lean = 1.1, roll = time * 0.7, y = 0.5 * math.sin(time * 2) },
				t * 3
			)
			beads(
				CFrame.new(pos + up * (6 + 0.5 * math.sin(time * 1.1)) * k) * CFrame.Angles(-0.18, 0, 0.12),
				7.6 * k,
				-time * 0.85,
				{ s = 1.2 * k, y = 0.6 * math.sin(time * 1.9) },
				t * 3
			)
			breeze(
				CFrame.new(pos + up * (3 + 0.6 * math.sin(time)) * k)
					* CFrame.Angles(0.1 * math.sin(time), 0, 0.1 * math.cos(time)),
				{ s = 1.12 * k, yaw = -1.4 * time },
				t * 2
			)
			if husks then
				husks(
					CFrame.new(pos + up * (2.4 + 0.3 * math.sin(time * 1.6)) * k),
					9 * k,
					time * 0.35,
					{ s = 0.85 * k, lean = 0.12 },
					t * 3
				)
			end
			if tree then
				tree(
					K.view(pos - Vector3.zAxis * 4.4 * k),
					{ s = 0.72 * k * math.max(back(math.min(t / 0.6, 1)), 0.01), roll = 0.015 * math.sin(time * 1.2) },
					1
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	after(0.34, function()
		K.feel("Play", "SlamHeavy")
		K.crater(pos, 20 * k, 7, GOLD, 2)
		K.wave(pos, "RingThick", GOLD, 34 * k, 0.55)
		K.fling(pos + up, { "GroRock", "GroRock", "GroLeaf" }, 16, 15, 18, 1.3 * k, nil, 1.5)
		K.play({ K.embers(22, 26, 1.3, LIFE_BITS), K.dust(11, 8), K.glow(GOLD, 20, 0.6) }, pos + up)
		scene(2.05, function(s) -- roots rear out of the broken floor in a ring
			local ring = s:prop("GroArcs")
			return function(t)
				local out, away = back(math.min(t / 0.4, 1)), snap((t - 1.6) / 0.42)
				ring(K.view(pos), { s = 0.92 * k, y = (-10.5 * (1 - out) - 11 * away) * k }, 1)
			end
		end, true)
	end)
	after(1.1, function()
		K.feel("Shake", 0.3)
		scatter(pos + up * 6 * k, 18, 16, 9, 1.1 * k)
		K.wave(pos, "RingThin", LEAF, 42 * k, 0.7)
		K.play({ K.embers(20, 26, 1.2, LIFE_BITS), K.glow(LEAF, 22, 0.6) }, pos + up * 7)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "SlamHeavy", 0.8)
	scene(1.65, function(s) -- a tree in flower bursts out of its back
		local tree, breeze = s:prop("GroTree"), s:prop("GroBreeze")
		return function(t, u)
			local open, shown = back(math.min(t / 0.42, 1)), math.min((1 - u) * 5, 1)
			tree(
				K.view(pos - Vector3.zAxis * 4 * k),
				{ s = (0.78 + 0.05 * phase) * k * math.max(open, 0.02), sy = 1.25 - 0.25 * open },
				shown
			)
			breeze(CFrame.new(pos + up * (1 + 7 * snap(u)) * k), { s = (1 + 0.8 * snap(u)) * k, yaw = -6 * t }, shown)
		end
	end, true)
	scatter(pos + up * 8 * k, 20, 18, 13, 1.2 * k)
	K.crater(pos, 17 * k, 6, LEAF, 1.6)
	K.wave(pos, "RingThick", ROSE, 36 * k, 0.6)
	K.play({ K.embers(28, 32, 1.4, LIFE_BITS), K.embers(16, 28, 1.3, ROSE_BITS), K.glow(GOLD, 24, 0.6) }, pos + up * 7)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(LEAF, 16, 0.6), K.embers(16, 22, 1.1, LIFE_BITS) }, pos + up * 6)
	scene(1.42, function(s) -- the bark comes up to hold it one last time and cracks
		local shell = s:prop("GroShell")
		return function(t)
			local rise = back(math.clamp((t - 0.4) / 0.4, 0, 1))
			shell(
				K.view(
					pos + Vector3.new(0.14 * math.sin(t * 46) * math.clamp(t - 0.7, 0, 1), -10.5 * (1 - rise), 0) * k
				),
				{ s = 1.02 * k, sx = 1.08, sz = 1.08 },
				if t > 0.4 then (1.42 - t) * 12 else 0
			)
		end
	end, true)
	after(1.36, function()
		K.feel("Play", "SlamHeavy")
		K.crater(pos, 20 * k, 7, GOLD, 2)
		K.fling(pos + up * 4, "GroHusk", 11, 16, 13, 1.6 * k, nil, 1.8)
		scatter(pos + up * 4 * k, 24, 20, 18, 1.25 * k)
		K.wave(pos, "RingThick", GOLD, 38 * k, 0.6)
		K.wave(pos, "RingThin", ROSE, 48 * k, 0.75, 0.08)
		K.play({ K.embers(36, 34, 1.6, LIFE_BITS), K.dust(11, 8), K.glow(GOLD, 28, 0.8) }, pos + up * 4)
	end)
end

return K.Module({
	Windup = { RootBind = bindWindup, Saplings = sowWindup, BarkArmor = barkWindup, Bloom = bloomWindup },
	Cast = { RootBind = bindCast, Saplings = sowCast, BarkArmor = barkCast, Bloom = bloomCast },
	Ahead = 5,
	Top = { Root = 7, FlowerBud = 10.5 },
	Looks = {
		Root = K.stand("GroBead", { -- the heart of the roots, glowing on top of the die it holds
			k = 3.2,
			every = 1.6,
			motion = function(u)
				return { y = 2.6, s = 1 + 0.08 * math.sin(tau * u), yaw = tau * u }
			end,
			more = function(s, foot)
				s:emit({ K.motes(LIFE_BITS, 10, 0.9) }, foot + up * 2)
				local leaves = s:orbit("GroLeaf", 5)
				return function(t, pulse)
					leaves(
						CFrame.new(foot + up * 1.8),
						2.5,
						if still() then 0 else t * 0.6,
						{ s = 0.85 * pulse, lean = -0.75 },
						t * 4
					)
				end
			end,
		}),
		FlowerBud = K.stand("GroBud", {
			k = 0.95,
			every = 2,
			motion = function(u)
				return {
					sy = 1 + 0.03 * math.sin(tau * u),
					sx = 1 - 0.02 * math.sin(tau * u),
					sz = 1 - 0.02 * math.sin(tau * u),
				}
			end,
			more = function(s, foot)
				s:emit({ K.motes(ROSE_BITS, 9, 0.9) }, foot + up * 6)
				local beads = s:orbit("GroBead", 5)
				return function(t, pulse)
					local time = if still() then 0 else t
					beads(
						CFrame.new(foot + up * (6.6 + 0.5 * math.sin(time * 2))),
						4.2 * pulse,
						time * 1.4,
						{ s = 1.2 },
						t * 4
					)
				end
			end,
		}),
	},
	Shards = {
		Root = { "GroHusk", WHITE, 0.6 },
		FlowerBud = { "GroPetal", WHITE, 1 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.48, [3] = 0.94 },
	Phase = phaseUp,
	Death = death,
})
