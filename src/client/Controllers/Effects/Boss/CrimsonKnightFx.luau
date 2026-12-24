-- Crimson Knight (W1B3): crimson crescents, gold-hilted swords, a winged shield, black spikes, a wax oath seal. Props: tools/dice_props/CRI.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local RED, GOLD, ROCK = hex("FF2A48"), hex("FFB62E"), hex("3A1420")
local K = require(script.Parent.BossFxKit)(
	"CrimsonKnightFx",
	{ pale = hex("FFC4C4"), main = RED, deep = hex("7A0A1E"), rock = ROCK }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local RED_BITS = { { 0, hex("FFD0C8") }, { 0.4, RED }, { 1, hex("7A0A1E") } }
local GOLD_BITS = { { 0, hex("FFF6D0") }, { 0.4, GOLD }, { 1, hex("9A4A0C") } }
local REFLECT_SECONDS = 4 -- BossAbilityLib ParryStance.Reflect.Seconds: the state record carries only the cells

local function chestOf(rig)
	return RigJoint.Position(rig, "Chest") or floor(rig.model:GetPivot().Position) + up * 7
end

local function cellAt(info, cell, arena)
	return floor(Layout.CellPosition(cell, info.Seat, arena or info.Arena))
end

local function cracked(target, seconds, o)
	o.k, o.motion = 0.62, hover({ yaw = o.cell * 1.3 }, {})
	return K.hold(CFrame.new(target), "CriCrack", seconds, o)
end

-- Swords spread like a hand behind him: put(foot frame, first radius, spread in rad, size, visibility).
local function fan(s, count)
	local puts = {}
	for i = 1, count do
		puts[i] = s:prop("CriBlade")
	end
	return function(at, radius, spread, size, shown)
		for i, put in puts do
			local a = if count > 1 then (i - 1) / (count - 1) * 2 - 1 else 0
			put(at * CFrame.Angles(0, 0, a * spread), { y = radius, s = size * (1 - 0.18 * math.abs(a)) }, shown)
		end
	end
end

-- 1. Blade Rush: splinters rush to the drawn sword, then one great crescent is cut across a whole row of dice ------------------------------

local function rushWindup(info, _, rig, seconds)
	return scene(seconds + 0.4, function(s)
		local k, shards = K.tall(rig), s:orbit("CriShard", 8)
		s:emit({ K.motes(RED_BITS, 26, 1.1, 0.9) }, floor(info.Position) + up)
		return function(t, u)
			shards(
				CFrame.new(floor(info.Position) + up * (4.5 + 2 * u) * k) * CFrame.Angles(0.35, 0, 0.2),
				(11 - 7 * u ^ 2) * k,
				if still() then 0 else 2.5 * t + 5 * t * t,
				{ s = (0.6 + 0.35 * u) * k, lean = -0.5 },
				t * 5
			)
		end
	end)
end

local CUT = keys({
	{ 0, { yaw = 1.5, s = 0.55, y = 3 } },
	{ 0.24, { yaw = 0, s = 1, y = 0 }, "out" },
	{ 0.5, { yaw = -0.12, s = 1.05 }, "line" },
	{ 1, { yaw = -0.3, s = 1.1, y = -2.5 }, "in" },
}, 0.06, 0.6)

local function rushCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	K.feel("Play", "RushImpact")
	local pos = floor(info.Position)
	if data.From and data.Distance then -- the lunge tears the route open
		local STEPS = 4
		for i = 0, STEPS do
			after(0.04 * i, function()
				local at =
					floor(Layout.PositionAt(data.From + (data.Distance - data.From) * i / STEPS, info.Seat, info.Arena))
				K.crater(at, 9, 3, RED, 1.4)
				K.play({ K.embers(8, 18, 1.1) }, at + up)
			end)
		end
		pos = floor(Layout.PositionAt(data.Distance, info.Seat, info.Arena))
	end
	prop(CFrame.new(pos + up * 4.5 * k) * CFrame.Angles(0, math.pi, 0), "CriSlash", CUT, 0.7, { k = 0.75 * k })
	for _, also in data.Also or { data } do
		local cells = if also.Op == "Slash" then also.Cells or {} else {}
		if #cells > 0 then
			local middle, seconds = Vector3.zero, also.Seconds or 4
			for _, cell in cells do
				middle += cellAt(info, cell) / #cells
			end
			prop(K.view(middle + up * 5.4) * CFrame.Angles(-0.62, 0, 0), "CriSlash", CUT, 1.25, { k = 1.32 })
			K.play({ K.glow(RED, 24, 0.45), K.embers(24, 34, 1.4) }, middle + up * 4)
			for i, cell in cells do -- the ground opens die by die behind the blade
				local target = cellAt(info, cell)
				cracked(target, seconds, { delay = 0.09 + 0.05 * i, cell = cell })
				after((0.09 + 0.05 * i) / Clock.Mult(), function()
					K.fling(target + up, { "CriGem", "FxShared_RockChipA" }, 4, 9, 14, 0.8)
					K.play({ K.dust(3, 3), K.embers(6, 14, 0.9) }, target + up)
				end)
			end
		end
	end
end

-- 2. Shadow Ranks: a black-armoured knight tears out of the floor behind his shield -------------------------------------------------------

local function rankSpot(info, rig)
	return (K.stance(rig, floor(info.Position)) * CFrame.new(0, 0, -9.5)).Position
end

local function ranksWindup(info, _, rig, seconds)
	return scene(seconds + 0.4, function(s)
		local k, spot = K.tall(rig), rankSpot(info, rig)
		local crack, rocks, blade = s:sprite("W2GroundCrack", RED), s:prop("CriGrave"), s:prop("CriBlade")
		s:emit({ K.motes(RED_BITS, 18, 1.1) }, spot)
		return function(t, u)
			crack(CFrame.new(spot + up * 0.06), 17 * snap(u), u * 1.4)
			rocks(CFrame.new(spot), { y = -2.4 * (1 - snap(u)), s = 0.62 * k })
			local lift = back(math.min(t / 0.4, 1)) -- the sword he commands with, above his own
			blade(
				K.view(floor(info.Position) + up * (13.5 + 1.5 * lift) * k),
				{ s = 0.55 * k * lift, yaw = if still() then 0 else t * 2.5 }
			)
		end
	end)
end

local function ranksCast(info, rig)
	local k, at = K.tall(rig), rankSpot(info, rig)
	K.feel("Play", "SlamHeavy")
	K.crater(at, 18, 9, RED, 2.2)
	K.play({ K.dust(9, 9), K.embers(26, 26, 1.3), K.glow(RED, 18, 0.5) }, at + up * 2)
	prop(
		K.view(at),
		"CriRank",
		keys({
			{ 0, { y = -12, s = 1 } },
			{ 0.13, { y = 0.6 }, "back" },
			{ 0.2, { y = 0 } },
			{ 0.8, { y = -0.3 }, "line" },
			{ 1, { y = -13 }, "in" },
		}, 0.02, 0.98),
		3,
		{ k = 0.92 * k }
	)
end

-- 3. Parry Stance: a sword stands in the floor and a winged shield floats before him; every parried blow throws a blade back at a die ----------

local shields = {} -- [boss id] = scene

local function parryWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, shards, shield = K.tall(rig), s:orbit("CriShard", 6), s:prop("CriShield")
		return function(t, u)
			local at = K.stance(rig, floor(info.Position)) * CFrame.new(0, 5.6 * k, -4.4 * k)
			shards(
				at * CFrame.Angles(math.pi / 2, 0, 0),
				(8 - 6 * u) * k,
				if still() then 0 else t * 4,
				{ s = 0.6 * k },
				t * 5
			)
			shield(at, { s = 0.95 * k * snap((u - 0.55) / 0.45), yaw = 3 * (1 - snap(u)) }, (u - 0.55) * 4)
		end
	end)
end

local function parryCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos, seconds = floor(info.Position), data.Seconds or 6
	K.feel("Play", "SlamLight")
	K.wave(pos, "RingThick", GOLD, 24 * k, 0.5)
	K.play({ K.embers(20, 24, 1.2, GOLD_BITS), K.glow(GOLD, 16, 0.5) }, chestOf(rig))
	local guard = scene(seconds, function(s)
		local shield, hit = s:prop("CriShield"), -1
		s.struck = false
		return function(t)
			if s.struck then
				s.struck, hit = false, t
			end
			local model = rig.model
			if not model.Parent then
				return s:finish(0.1)
			end
			local jolt = math.max(0, 1 - (t - hit) / 0.25)
			local at = K.stance(rig, floor(model:GetPivot().Position)) * CFrame.new(0, 5.6 * k, -(4.4 - 0.9 * jolt) * k)
			shield(at, {
				s = 0.95 * k * (1 + 0.22 * jolt) * (1 + 0.35 * math.max(0, 1 - t / 0.2)),
				y = if still() then 0 else 0.18 * math.sin(t * 2.4),
				roll = 0.12 * jolt * math.sin(t * 60),
			}, math.min(1, (seconds - t) * 5))
		end
	end)
	if guard then
		shields[info.Id] = guard
		K.bind(data.ObjectId, guard)
	end
end

local function reflect(record, arena)
	local s = shields[record.Id]
	local e = K.enemy(record.Id)
	if s then
		s.struck = true
	end
	local from = if e then e.part.Position + up * 4 else nil
	if from then
		K.play({ K.embers(16, 24, 1.1, GOLD_BITS), K.glow(GOLD, 13) }, from)
	end
	for _, cell in record.Info.Cells or {} do
		local target = cellAt(record.Info, cell, arena)
		from = from or target + up * 20
		scene(0.32, function(flight)
			local blade = flight:prop("CriBlade")
			return function(_, u)
				local at = from:Lerp(target + up * 2, u ^ 1.5) + up * 9 * u * (1 - u)
				local way = (target - from).Unit
				blade(CFrame.lookAt(at, at + way) * CFrame.Angles(-math.pi / 2, 0, 0), { s = 0.5 }) -- the point leads
			end
		end)
		after(0.3 / Clock.Mult(), function()
			K.feel("Shake", 0.2)
			K.hold(CFrame.new(target + up * (K.DIE_TOP - 1.2)), "CriBlade", REFLECT_SECONDS, {
				k = 0.46,
				cell = cell,
				every = 3,
				motion = hover({ roll = 0.2 }, { rock = 0.03 }),
			})
			cracked(target, REFLECT_SECONDS, { cell = cell })
			K.wave(target, "RingThin", RED, 10, 0.35)
			K.play({ K.embers(12, 18, 1) }, target + up * K.DIE_TOP)
		end)
	end
end

-- 4. Vow Mark: an oath sword is thrown at the strongest die and seals it with wax and chains; unbroken, the sword of the oath falls ----------

local function vowWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, blade, gems = K.tall(rig), s:prop("CriBlade"), s:orbit("CriGem", 5)
		return function(t, u)
			local at = floor(info.Position) + up * (13 + 2.2 * snap(t / 0.4)) * k
			blade(K.view(at), {
				s = 0.7 * k * back(math.min(t / 0.35, 1)),
				yaw = if still() then 0 else 7 * u * u,
				lean = -1.25 * snap((u - 0.7) / 0.3),
			})
			gems(CFrame.new(at + up * 3 * k), (5 - 3 * u) * k, if still() then 0 else t * 4, { s = 0.7 * k }, t * 4)
		end
	end)
end

local function vowCast(info, rig)
	local data = info.Info or {}
	local from = floor(info.Position) + up * 15 * K.tall(rig)
	for _, cell in data.Cells or {} do
		local target = cellAt(info, cell)
		scene(0.24, function(flight)
			local blade = flight:prop("CriBlade")
			return function(_, u)
				local at = from:Lerp(target + up * K.DIE_TOP, u ^ 1.6)
				blade(CFrame.lookAt(at, target) * CFrame.Angles(-math.pi / 2, 0, 0), { s = 0.6 })
			end
		end)
		after(0.22 / Clock.Mult(), function()
			K.feel("Shake", 0.25)
			K.wave(target + up * K.DIE_TOP, "RingThin", GOLD, 12, 0.4)
			K.play({ K.embers(16, 20, 1.1), K.glow(RED, 11), K.dust(3, 3) }, target + up * K.DIE_TOP)
		end)
	end
end

local function vowStrikes(record, arena)
	for _, cell in record.Info.Cells or {} do
		local target = cellAt(record.Info, cell, arena)
		prop(
			K.view(target + up * (K.DIE_TOP - 1.4)),
			"CriBlade",
			keys(
				{ { 0, { y = 22, s = 1.15 } }, { 0.16, { y = 0 }, "in" }, { 0.75, { y = 0 } }, { 1, { y = 1 } } },
				0.02,
				0.8
			),
			1.1
		)
		after(0.17 / Clock.Mult(), function()
			K.feel("Play", "SlamLight")
			K.crater(target, 11, 5, RED, 1.3)
			K.fling(target + up * K.DIE_TOP, "CriGem", 10, 12, 17, 0.9)
			K.wave(target, "RingThick", RED, 14, 0.4)
			K.play({ K.embers(24, 28, 1.3), K.glow(RED, 14) }, target + up * K.DIE_TOP)
		end)
	end
end

-- 5. Crimson Fury: a crown of blade flames bursts out of the floor round him; every ally runs with splinters of it ----------------------------

local function furyWindup(info, _, rig, seconds)
	return scene(seconds + 0.2, function(s)
		local k, crown, shards = K.tall(rig), s:prop("CriFury"), s:orbit("CriShard", 6)
		s:emit({ K.motes(RED_BITS, 30, 1.3) }, floor(info.Position) + up)
		return function(t, u)
			local pos = floor(info.Position)
			local shiver = if still() then 0 else 0.03 * math.sin(t * 50) * u
			crown(K.view(pos), { s = (1.05 - 0.45 * u) * k, sy = 0.12 + 0.2 * u + shiver }, t * 4)
			shards(
				CFrame.new(pos + up * (1 + 8 * u) * k),
				(8 - 2 * u) * k,
				if still() then 0 else -t * 3,
				{ s = 0.7 * k, lean = 0.3 },
				t * 4
			)
		end
	end)
end

local function hasten(e, seconds)
	K.ride(e, seconds, function(s)
		local shards, host = s:orbit("CriShard", 3), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(RED_BITS, 8, 0.8, 1) }, Vector3.zero, host)
		return function(t, u, at)
			host.CFrame = CFrame.new(at)
			local on = math.min(snap(t / 0.25), (1 - u) * 8)
			shards(
				CFrame.new(at) * CFrame.Angles(0.25, 0, 0),
				2.7,
				if still() then 0 else t * 5,
				{ s = 0.42 * math.max(on, 0.05), lean = 0.5 },
				on
			)
		end
	end)
end

local function furyCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.feel("Play", "Roar")
	prop(
		K.view(pos),
		"CriFury",
		keys({
			{ 0, { s = 0.7, sy = 0.3 } },
			{ 0.09, { s = 1.08, sy = 1.25 }, "out" },
			{ 0.2, { s = 1.05, sy = 1 } },
			{ 0.75, { sy = 0.92 }, "line" },
			{ 1, { s = 1.3, sy = 0.05 }, "in" },
		}, 0.02, 0.85),
		2.4,
		{ k = 0.95 * k }
	)
	scene(1.6, function(s) -- the great splinters thrown up round him
		local shards = s:orbit("CriShard", 6)
		return function(t, u)
			shards(
				CFrame.new(pos + up * (5 + 8 * snap(t / 0.6)) * k),
				(6 + 5 * snap(t / 0.5)) * k,
				if still() then 0 else t * 1.6,
				{ s = 1.35 * k * back(math.min(t / 0.3, 1)), lean = -0.3, roll = 0.3 },
				(1 - u) * 4
			)
		end
	end)
	K.crater(pos, 20, 8, RED, 2)
	K.wave(pos, "RingThick", RED, 30 * k, 0.55)
	K.play({ K.embers(30, 34, 1.4), K.glow(RED, 22, 0.5), K.dust(8, 7) }, pos + up * 4)
	for i, e in K.lane(info.Seat, if K.low() then 5 else 10) do
		after(0.04 * i, function()
			hasten(e, data.Seconds or 6)
		end)
	end
end

-- Standing look, entrance, phases, death --------------------------------------------------------------------------------------------------

-- Three swords hang over his head like a crown, more with every phase; small gems drift round them.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(RED_BITS, 3 + 3 * phase, 0.9) }, Vector3.zero, host)
		local swords, gems = fan(s, 1 + 2 * phase), s:orbit("CriGem", 3 + phase)
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up * 2)
			local at = K.view(pos + (Vector3.zAxis * -2.6 + up * (8.6 + 0.3 * math.sin(time * 1.6))) * k)
			swords(
				at,
				(5 + 0.25 * math.sin(time * 1.6 + 1)) * k,
				0.55 + 0.17 * phase,
				0.42 * k * back(math.min(t / 0.5, 1)),
				t * 3
			)
			gems(
				CFrame.new(pos + up * 11 * k) * CFrame.Angles(0.2, 0, 0),
				6.2 * k,
				time * 0.7,
				{ s = 0.5 * k, y = 0.5 * math.sin(time * 2) },
				t * 3
			)
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	for i = 1, 6 do -- his swords fall first and stick in a ring
		local a = tau * (i + 0.5) / 6
		local at = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * 9 * k
		K.hold(K.view(at - up * 1.6), "CriBlade", 3.4, {
			k = 0.78 * k,
			drop = 26,
			delay = 0.08 * i,
			every = 4,
			motion = hover({ roll = 0.16 * math.cos(a) }, {}),
		})
		after(0.08 * i + 0.3, function()
			K.play({ K.dust(4, 3), K.embers(7, 14, 0.9) }, at + up)
		end)
	end
	after(0.75, function() -- then he lands
		K.feel("Play", "SlamHeavy")
		prop(
			CFrame.new(pos),
			"CriGrave",
			keys({
				{ 0, { y = -2.5, s = 0.8 } },
				{ 0.1, { y = 0, s = 1 }, "back" },
				{ 0.8, { y = 0 } },
				{ 1, { y = -3 }, "in" },
			}, 0.02, 0.98),
			2.9,
			{ k = 0.95 * k, real = true }
		)
		K.crater(pos, 22, 8, RED, 2.6)
		K.wave(pos, "RingThick", RED, 26 * k, 0.5)
		K.play({ K.embers(28, 30, 1.3), K.glow(RED, 20, 0.6), K.dust(9, 9) }, pos + up * 2)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "PhaseChange")
	scene(1.7, function(s) -- seven great swords open behind him
		local swords = fan(s, if phase == 3 then 9 else 7)
		return function(t, u)
			local open = back(math.min(t / 0.45, 1))
			swords(
				K.view(pos + (Vector3.zAxis * -3 + up * 0.5) * k),
				(5 + 1.2 * snap(t / 0.45)) * k,
				1.25 * open,
				(1.05 + 0.1 * phase) * k * math.max(open, 0.05),
				(1 - u) * 5
			)
		end
	end, true)
	K.crater(pos, 20, 7, RED, 1.6)
	K.fling(pos + up * 6, "CriGem", 14, 16, 17, 1, nil, 1.2)
	K.wave(pos, "RingThick", RED, 30 * k, 0.6)
	K.play({ K.embers(28, 32, 1.4), K.glow(RED, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	local chest = chestOf(e.rig)
	K.feel("Play", "BossDeath")
	K.play({ K.glow(RED, 16, 0.7), K.embers(22, 22, 1.2) }, chest)
	after(0.5, function() -- the armour comes apart and falls round him
		for i, piece in { "CriHelm", "CriPauldron", "CriPauldron", "CriGreave", "CriGreave", "CriShard" } do
			local a = tau * i / 6 + 0.4
			local x, z = math.cos(a) * (5 + i % 3), math.sin(a) * 4
			local rest = if piece == "CriHelm" then 1.4 else 0.5
			prop(
				K.view(pos + Vector3.new(0, 0, 1)),
				piece,
				keys({
					{ 0, { x = 0, y = 7, z = 0, s = 1, roll = 0, lean = 0 } },
					{
						0.18,
						{ x = x * 0.55, y = 11, z = z * 0.55, roll = 2.4 * (if x > 0 then 1 else -1), lean = 1.2 },
					},
					{ 0.42, { x = x, y = rest, z = z, roll = 6.1 * (if x > 0 then 1 else -1), lean = 0.2 }, "in" },
					{ 0.5, { y = rest + 0.8, x = x * 1.08 } },
					{ 0.58, { y = rest, x = x * 1.14 }, "in" },
					{ 1, { y = rest - 0.1 }, "line" },
				}, 0.02, 0.8),
				2.6,
				{ k = 0.95 * k, real = true }
			)
		end
		K.fling(chest, "CriGem", 18, 17, 18, 1.1, nil, 1.6)
		K.crater(pos, 18, 6, RED, 2)
		K.wave(pos, "RingThick", RED, 28 * k, 0.6)
		K.play({ K.embers(34, 34, 1.5), K.dust(9, 8), K.glow(RED, 24, 0.6) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = {
		BladeRush = rushWindup,
		ShadowRanks = ranksWindup,
		ParryStance = parryWindup,
		VowMark = vowWindup,
		CrimsonFury = furyWindup,
	},
	Cast = {
		BladeRush = rushCast,
		ShadowRanks = ranksCast,
		ParryStance = parryCast,
		VowMark = vowCast,
		CrimsonFury = furyCast,
	},
	Fade = { ShadowRanks = 0.3 },
	State = function(record, arena)
		local op = record.Info.Op
		if record.Ability == "VowMark" and op == "strike" then
			vowStrikes(record, arena)
		elseif record.Ability == "ParryStance" then
			if op == "reflect" then
				reflect(record, arena)
			elseif op == "ward_end" and shields[record.Id] then
				shields[record.Id]:finish(0.25)
				shields[record.Id] = nil
			end
		end
	end,
	Top = { ParrySword = 7, OathSeal = 2.6 },
	Looks = {
		ParrySword = K.stand("CriGuard", {
			k = 0.95,
			more = function(s, foot)
				s:emit({ K.motes(GOLD_BITS, 6, 1) }, foot + up * 2)
				return function() end
			end,
		}),
		OathSeal = K.stand("CriSeal", {
			k = 0.86,
			every = 1.4,
			motion = function(u)
				return { sy = 1 + 0.05 * math.sin(tau * u) }
			end,
		}),
	},
	Shards = {
		ParrySword = { "CriGem", hex("FFC850"), 1.1 },
		OathSeal = { "CriGem", WHITE, 1 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.25, [3] = 0.25 },
	Phase = phaseUp,
	Death = death,
})
