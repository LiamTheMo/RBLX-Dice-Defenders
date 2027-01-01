-- Rainbow Demon (W2B3, kit LotusOracle): ice fans with gold ribs, ice and rose lotus flowers, icicles, the moon mirror. Props: tools/dice_props/LOT.py.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local ICE, ROSE, GOLD = hex("8FDCF8"), hex("FF7AC8"), hex("FFC850")
local K = require(script.Parent.BossFxKit)(
	"LotusOracleFx",
	{ pale = hex("F0FBFF"), main = ICE, deep = hex("2C6C9C"), rock = hex("8DB6D8") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local ICE_BITS = { { 0, hex("FFFFFF") }, { 0.4, ICE }, { 1, hex("2D8CFF") } }
local ROSE_BITS = { { 0, hex("FFEAF6") }, { 0.4, ROSE }, { 1, hex("B02A78") } }
local REFLECT_SECONDS = 3 -- LotusOracleAbilities WinterMirror.Reflect.Seconds: the state record carries only the cells

local function chestOf(rig)
	return RigJoint.Position(rig, "Chest") or floor(rig.model:GetPivot().Position) + up * 7
end

local function handOf(rig, side, k)
	local pos = floor(rig.model:GetPivot().Position)
	return RigJoint.Position(rig, "Hand_" .. side) or pos + up * 6 * k
end

local function cellAt(info, cell, arena)
	return floor(Layout.CellPosition(cell, info.Seat, arena or info.Arena))
end

-- Petals that drift out of a point and sink slowly, turning.
local function petals(pos, count, reach, rise, seconds)
	if still() then
		return
	end
	scene(seconds, function(s)
		local puts = {}
		for i = 1, if K.low() then math.ceil(count / 2) else count do
			puts[i] = s:prop(if i % 4 == 0 then "LotShard" else "LotPetal")
		end
		return function(t, u)
			local out = snap(u * 1.6)
			for i, put in puts do
				local a = i * 2.4 + t * 0.7
				local r = reach * out * (0.55 + 0.15 * (i % 4))
				local y = rise * math.sin(math.min(u * 2.2, 1) * math.pi / 2) * (0.6 + 0.2 * (i % 3))
					- 9 * math.max(0, u - 0.4) ^ 2 * rise / 6
				put(
					CFrame.new(pos + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)),
					{ yaw = t * 2.4 + i, lean = 0.9 * math.sin(t * 3 + i), roll = i + t, s = 0.62 + 0.2 * (i % 3) },
					(1 - u) * 4
				)
			end
		end
	end)
end

-- 1. Frost Fans: two ice fans open in his hands and cut a stream of frost down a whole column --------------------------------------------------

local function fansWindup(info, _, rig, seconds)
	return scene(seconds + 0.55, function(s)
		local k, puts = K.tall(rig), { L = s:prop("LotFan"), R = s:prop("LotFan") }
		s:emit({ K.motes(ICE_BITS, 22, 1) }, floor(info.Position) + up * 3)
		return function(t, u)
			local open = back(math.clamp((u - 0.12) / 0.4, 0, 1))
			local swing = snap((t - seconds + 0.12) / 0.3)
			for side, put in puts do
				local way = if side == "R" then 1 else -1 -- they follow his hands and lean out as he sweeps
				local hand = handOf(rig, side, k)
				put(K.view(hand + Vector3.zAxis * 0.8), {
					s = 0.72 * k * math.max(open, 0.01),
					sx = 0.12 + 0.88 * open,
					roll = way * (0.25 + 1.05 * swing),
					lean = -0.35,
				}, math.min(u * 6, 1))
			end
		end
	end)
end

local function fansCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.feel("Shake", 0.3)
	K.play({ K.embers(22, 30, 1.2, ICE_BITS), K.glow(ICE, 16) }, chestOf(rig))
	for _, side in { 1, -1 } do -- the two strokes leave his hands
		prop(
			K.view(pos + up * 5.5 * k) * CFrame.Angles(0, 0, side * 0.35),
			"LotSweep",
			keys({
				{ 0, { yaw = side * 1.4, s = 0.4 } },
				{ 0.35, { yaw = 0, s = 0.75 }, "out" },
				{ 1, { yaw = -side * 0.5, s = 0.95, y = -2 }, "line" },
			}, 0.05, 0.4),
			0.6,
			{ k = k, delay = if side < 0 then 0.06 else 0 }
		)
	end
	for _, also in K.each("FrostFans", data) do
		local cells = also.Cells or {}
		if also.Op == "Slash" and #cells > 0 then
			local first, last = cellAt(info, cells[1]), cellAt(info, cells[#cells])
			local way = if #cells > 1 then (last - first).Unit else Vector3.zAxis
			local seconds, RUN = also.Seconds or 4, 0.5
			for wave = 1, 2 do -- the frost stream, then its echo
				scene(RUN + 0.3 + 0.12 * wave, function(s)
					local stream, shards = s:prop("LotSweep"), s:orbit("LotShard", 5)
					return function(t)
						local u = math.clamp((t - 0.12 * wave) / RUN, 0, 1)
						local at = (first - way * 9):Lerp(last + way * 7, u) + up * (3.4 - 0.8 * wave)
						local shown = math.min((t - 0.12 * wave) * 12, (RUN + 0.25 + 0.12 * wave - t) * 6)
						stream(
							CFrame.lookAt(at, at + way),
							{ s = 0.62 - 0.1 * wave, roll = 0.16 * math.sin(t * 20) },
							shown
						)
						shards(CFrame.new(at - way * 2), 3.4, t * 7, { s = 0.9, lean = -1.2 }, shown)
					end
				end)
			end
			for i, cell in cells do
				local target, wait = cellAt(info, cell), 0.16 + RUN * i / (#cells + 1)
				K.hold(
					CFrame.new(target) * CFrame.Angles(0, 0.6 * i, 0),
					"LotGarden",
					seconds,
					{ k = 0.72, delay = wait, cell = cell }
				)
				after(wait / Clock.Mult(), function()
					K.fling(target + up, "LotShard", 5, 10, 14, 0.8)
					K.wave(target, "RingThin", ICE, 12, 0.35)
					K.play({ K.embers(10, 20, 1.1, ICE_BITS), K.dust(3, 3) }, target + up * 2)
				end)
			end
		end
	end
end

-- 2. Frozen Lotus: the flower he lifts flies apart into three, and each closes its ice round a die ------------------------------------------------

local function lotusWindup(info, _, rig, seconds)
	return scene(seconds + 0.15, function(s)
		local k, flower, ring = K.tall(rig), s:prop("LotFlower"), s:orbit("LotPetal", 7)
		s:emit({ K.motes(ROSE_BITS, 14, 0.9) }, floor(info.Position) + up * 4)
		return function(t, u)
			local at = (handOf(rig, "L", k) + handOf(rig, "R", k)) / 2 + up * 0.9 * k + Vector3.zAxis
			local grown = snap(u * 1.2)
			flower(
				K.view(at),
				{ s = (0.15 + 0.85 * grown) * k, sy = 1.5 - 0.5 * grown, yaw = if still() then 0 else t * 1.4 },
				t * 6
			)
			ring(
				CFrame.new(at + up * 0.5) * CFrame.Angles(0.3, 0, 0.15),
				(6 - 2.4 * u) * k,
				if still() then 0 else 2.6 * t,
				{ s = 0.7 * k, lean = 0.9 },
				t * 3
			)
		end
	end)
end

local function lotusCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local from, FLIGHT = handOf(rig, "R", k) + up, 0.4
	K.play({ K.embers(16, 22, 1.1, ROSE_BITS), K.glow(ROSE, 13) }, from)
	petals(from, 10, 8, 3, 1.3)
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.07 * (i - 1)
		scene(FLIGHT + wait, function(s)
			local put = s:prop("LotFlower")
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				local at = from:Lerp(target + up * 1.5, u) + up * 22 * u * (1 - u)
				put(
					K.view(at),
					{ yaw = t * 9, lean = 0.5 * math.sin(t * 9), s = 0.9 + 0.3 * u },
					if u > 0 then 1 else 0
				)
			end
		end)
		K.hold(K.view(target), "LotLotus", data.Seconds or 8, {
			k = 0.76,
			delay = FLIGHT + wait - 0.03,
			cell = cell,
			id = data.ObjectId,
			every = 2.4,
			motion = function(u)
				return {
					sy = 1 + 0.05 * math.sin(tau * u),
					sx = 1 - 0.025 * math.sin(tau * u),
					sz = 1 - 0.025 * math.sin(tau * u),
				}
			end,
		})
		after((FLIGHT + wait) / Clock.Mult(), function()
			K.feel("Shake", 0.12)
			K.wave(target, "RingThin", ROSE, 13, 0.45)
			K.fling(target + up, { "LotShard", "LotPetal" }, 6, 9, 13, 0.75)
			K.play({ K.embers(12, 18, 1, ICE_BITS), K.glow(ICE, 10) }, target + up * 2)
		end)
	end
end

-- 3. Rime Needles: a crown of icicles hangs over him, then over two dice; unbroken, it falls on them -------------------------------------------------

local marks = {} -- [cell] = scene of the needles hanging over it

local function needlesWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, crown, inner = K.tall(rig), s:orbit("LotNeedle", 7), s:prop("LotNeedle")
		s:emit({ K.motes(ICE_BITS, 24, 1) }, floor(info.Position) + up * 9)
		return function(t, u)
			local pos = floor(info.Position)
			local plunge = snap((u - 0.88) / 0.12)
			crown(
				CFrame.new(pos + up * (12.5 + 2 * snap(u) - 6 * plunge) * k),
				(5.4 - 0.8 * u) * k,
				if still() then 0 else t * 1.8,
				{ s = 0.62 * k * back(math.min(t / 0.45, 1)), lean = -0.12 },
				(1 - plunge) * 6
			)
			inner(
				K.view(pos + up * (13.5 + 2 * snap(u) - 6 * plunge) * k),
				{ s = 0.95 * k * math.max(back(math.clamp((u - 0.25) / 0.35, 0, 1)), 0.01), yaw = t },
				(1 - plunge) * 6
			)
		end
	end)
end

local function needlesCast(info, rig)
	local data = info.Info or {}
	K.feel("Shake", 0.25)
	K.play({ K.embers(18, 24, 1.2, ICE_BITS), K.dust(6, 5) }, floor(info.Position) + up * 2)
	K.wave(floor(info.Position), "RingThick", ICE, 24 * K.tall(rig), 0.45)
	for i, cell in data.Cells or {} do
		local target, seconds = cellAt(info, cell), data.Seconds or 7
		local hang = scene(seconds, function(s)
			local put, sigil = s:orbit("LotNeedle", 5), s:sprite("DiamondSigil", ICE)
			return function(t)
				local grown = math.clamp((t - 0.1 * i) / 0.35, 0, 1)
				local near = math.clamp(t / seconds, 0, 1) -- they sink towards the die while the time runs out
				put(
					CFrame.new(target + up * (K.DIE_TOP + 7.5 - 2.5 * near)),
					2.5,
					if still() then 0 else t * (0.8 + 1.6 * near),
					{ s = 0.5 * math.max(back(grown), 0.01), y = 8 * (1 - grown) },
					grown * 4
				)
				sigil(CFrame.new(target + up * 0.06), 7.5 + 0.5 * math.sin(t * 5), 0.55 + 0.4 * near)
			end
		end)
		if hang then
			hang.cell = cell
			marks[cell] = hang
			K.bind(data.ObjectId, hang)
		end
		after(0.1 * i + 0.2, function()
			K.play({ K.embers(10, 14, 0.9, ICE_BITS) }, target + up * (K.DIE_TOP + 7))
		end)
	end
end

local function needlesFall(record, arena)
	for _, cell in record.Info.Cells or {} do
		local target = cellAt(record.Info, cell, arena)
		if marks[cell] then
			marks[cell]:finish(0.05)
			marks[cell] = nil
		end
		for i = 0, 4 do
			local a = tau * i / 5
			local aside = if i == 0 then Vector3.zero else Vector3.new(math.cos(a), 0, math.sin(a)) * 1.5
			prop(
				CFrame.new(target + aside + up * (K.DIE_TOP - 1.2)),
				"LotNeedle",
				keys({
					{ 0, { y = 18, s = if i == 0 then 1.1 else 0.7 } },
					{ 0.17, { y = 0 }, "in" },
					{ 0.75, { y = 0 } },
					{ 1, { y = -1.5, s = 0.4 }, "in" },
				}, 0.02, 0.8),
				1.1,
				{ delay = 0.04 * i }
			)
		end
		after(0.2 / Clock.Mult(), function()
			K.feel("Play", "SlamLight")
			K.crater(target, 11, 4, ICE, 1.3)
			K.fling(target + up * K.DIE_TOP, "LotShard", 10, 12, 16, 0.85)
			K.wave(target, "RingThick", ICE, 15, 0.4)
			K.play({ K.embers(22, 26, 1.2, ICE_BITS), K.glow(ICE, 13) }, target + up * K.DIE_TOP)
		end)
	end
end

-- 4. Winter Mirror: a glass between two moons floats before him; a blow it throws back freezes a die behind an icicle ----------------------------------

local shields = {} -- [boss id] = scene

local function mirrorWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, moons, shards = K.tall(rig), { s:prop("LotMoon"), s:prop("LotMoon") }, s:orbit("LotShard", 8)
		return function(t, u)
			local at = K.stance(rig, floor(info.Position)) * CFrame.new(0, 6 * k, -4.6 * k)
			for i, put in moons do -- the two moons come together to make the frame
				local side = if i == 1 then 1 else -1
				put(
					at * CFrame.Angles(0, 0, side * math.pi / 2),
					{ x = -(6.5 - 5 * snap(u)) * k, s = 0.95 * k, roll = (1 - snap(u)) * 2 },
					t * 5
				)
			end
			shards(
				at * CFrame.Angles(math.pi / 2, 0, 0),
				(7 - 5.5 * u) * k,
				if still() then 0 else t * 4,
				{ s = 0.8 * k },
				t * 4
			)
		end
	end)
end

local function mirrorCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local seconds = data.Seconds or 6
	K.feel("Play", "SlamLight")
	K.wave(floor(info.Position), "RingThick", GOLD, 24 * k, 0.5)
	K.play({ K.embers(20, 22, 1.1, ICE_BITS), K.glow(ICE, 16, 0.5) }, chestOf(rig))
	local guard = scene(seconds, function(s)
		local glass, moons, hit = s:prop("LotShield"), s:orbit("LotShard", 6), -1
		s.struck = false
		return function(t)
			if s.struck then
				s.struck, hit = false, t
			end
			if not rig.model.Parent then
				return s:finish(0.1)
			end
			local jolt = math.max(0, 1 - (t - hit) / 0.25)
			local at = K.stance(rig, floor(rig.model:GetPivot().Position)) * CFrame.new(0, 6 * k, -(4.8 - jolt) * k)
			local shown = math.min(1, (seconds - t) * 5)
			glass(at, {
				s = 0.95 * k * (1 + 0.2 * jolt) * (1 + 0.35 * math.max(0, 1 - t / 0.2)),
				y = if still() then 0 else 0.2 * math.sin(t * 2),
				yaw = 0.1 * math.sin(t * 1.3),
				roll = 0.1 * jolt * math.sin(t * 60),
			}, shown)
			moons(
				at * CFrame.Angles(math.pi / 2, 0, 0),
				5.4 * k,
				if still() then 0 else t * 0.8,
				{ s = 0.75 * k },
				shown
			)
		end
	end)
	if guard then
		shields[info.Id] = guard
		K.bind(data.ObjectId, guard)
	end
end

local function reflect(record, arena)
	local s, e = shields[record.Id], K.enemy(record.Id)
	if s then
		s.struck = true
	end
	local from = if e then e.part.Position + up * 4 else nil
	if from then
		K.play({ K.embers(14, 22, 1, ICE_BITS), K.glow(GOLD, 12) }, from)
	end
	for _, cell in record.Info.Cells or {} do
		local target = cellAt(record.Info, cell, arena)
		local start = from or target + up * 20
		scene(0.32, function(flight)
			local needle = flight:prop("LotNeedle")
			return function(_, u)
				local at = start:Lerp(target + up * 2, u ^ 1.5) + up * 9 * u * (1 - u)
				needle(CFrame.lookAt(at, at + (target - start).Unit) * CFrame.Angles(-math.pi / 2, 0, 0), { s = 0.7 }) -- the point leads
			end
		end)
		K.hold(
			CFrame.new(target) * CFrame.Angles(0, 0.5, 0),
			"LotGarden",
			REFLECT_SECONDS,
			{ k = 0.72, delay = 0.28, cell = cell }
		)
		after(0.3 / Clock.Mult(), function()
			K.feel("Shake", 0.2)
			K.wave(target, "RingThin", ICE, 11, 0.35)
			K.fling(target + up, "LotShard", 6, 9, 13, 0.75)
			K.play({ K.embers(12, 18, 1, ICE_BITS) }, target + up * K.DIE_TOP)
		end)
	end
end

-- 5. Pale Garden: he rises over a great lotus that opens petal by petal; unbroken, five dice fall asleep under flowers of their own ------------------------

local function gardenWindup(info, _, rig, seconds)
	return scene(seconds + 0.5, function(s)
		local k, bloom, ring, flowers =
			K.tall(rig), s:prop("LotBloom"), s:orbit("LotPetal", 10), s:orbit("LotFlower", 5)
		s:emit({ K.motes(ROSE_BITS, 14, 1.1), K.motes(ICE_BITS, 12, 1) }, floor(info.Position) + up)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			local grown = snap(u * 1.15)
			bloom(K.view(pos), { s = (0.35 + 0.95 * grown) * k, sy = 1.35 - 0.55 * grown, yaw = turn * 0.35 }, t * 4)
			flowers(
				CFrame.new(pos + up * 0.3),
				(5 + 5 * grown) * k,
				-turn * 0.6,
				{ s = (0.3 + 0.55 * grown) * k },
				(u - 0.15) * 5
			)
			ring(
				CFrame.new(pos + up * (4 + 5 * u + 0.6 * math.sin(turn * 2)) * k) * CFrame.Angles(0.16, 0, 0.1),
				(8.5 - 2 * u) * k,
				turn * (1 + 1.6 * u),
				{ s = 0.8 * k, lean = 0.8 },
				t * 3
			)
		end
	end)
end

local function gardenCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.feel("Play", "Roar")
	K.wave(pos, "RingThick", ROSE, 34 * k, 0.6)
	K.wave(pos, "RingThin", ICE, 44 * k, 0.75, 0.1)
	K.play({ K.embers(26, 30, 1.3, ROSE_BITS), K.embers(18, 26, 1.2, ICE_BITS), K.glow(ROSE, 22, 0.6) }, pos + up * 4)
	petals(pos + up * 4, 18, 18, 6, 1.9)
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.12 + 0.09 * i
		scene(wait + 0.32, function(s)
			local put = s:prop("LotFlower")
			return function(t)
				local u = math.clamp((t - wait) / 0.32, 0, 1)
				put(
					K.view((pos + up * 5):Lerp(target + up * K.DIE_TOP, u) + up * 20 * u * (1 - u)),
					{ yaw = t * 8, s = 0.9 },
					if u > 0 then 1 else 0
				)
			end
		end)
		K.hold(K.view(target + up * K.DIE_TOP), "LotFlower", data.Seconds or 5, {
			k = 0.86,
			delay = wait + 0.3,
			cell = cell,
			every = 3,
			motion = hover({}, { turn = 0.25, rock = 0.04 }),
		})
		K.hold(
			CFrame.new(target) * CFrame.Angles(0, i * 0.8, 0),
			"LotGarden",
			data.Seconds or 5,
			{ k = 0.72, delay = wait + 0.34, cell = cell }
		)
		after((wait + 0.32) / Clock.Mult(), function()
			K.wave(target, "RingThin", ROSE, 12, 0.4)
			K.play({ K.embers(10, 16, 1, ROSE_BITS) }, target + up * K.DIE_TOP)
		end)
	end
end

-- Standing look, entrance, phases, death --------------------------------------------------------------------------------------------------------------

-- Petals and small lotus flowers drift round him; from the second phase his fans hang beside him, at the third a halo of ice behind.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(ROSE_BITS, 3 + 2 * phase, 0.8) }, Vector3.zero, host)
		local ring, flowers = s:orbit("LotPetal", 4 + 2 * phase), s:orbit("LotFlower", 2)
		local fans = if phase >= 2 then { s:prop("LotFan"), s:prop("LotFan") } else {}
		local halo = if phase == 3 then s:prop("LotHalo") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up * 2)
			ring(
				CFrame.new(pos + up * (4.5 + 0.4 * math.sin(time * 1.4)) * k) * CFrame.Angles(0.24, 0, 0.12),
				6.6 * k,
				time * 0.8,
				{ s = 0.72 * k, lean = 0.9, y = 0.5 * math.sin(time * 2) },
				t * 3
			)
			flowers(
				CFrame.new(pos + up * (7.4 + 0.3 * math.sin(time)) * k) * CFrame.Angles(-0.18, 0, 0.1),
				6.4 * k,
				-time * 0.55,
				{ s = 0.62 * k, yaw = time },
				t * 3
			)
			for i, put in fans do
				local side = if i == 1 then 1 else -1
				put(
					K.view(pos + Vector3.new(side * 6.8, 8.4 + 0.4 * math.sin(time * 1.7 + i * 2), -1) * k),
					{ s = 0.42 * k * back(math.min(t / 0.5, 1)), roll = -side * (0.5 + 0.1 * math.sin(time * 1.3 + i)) },
					t * 3
				)
			end
			if halo then
				halo(
					K.view(pos + (up * 7.6 - Vector3.zAxis * 2.6) * k),
					{ s = (0.72 + 0.02 * math.sin(time * 2)) * k * back(math.min(t / 0.6, 1)) },
					t * 3
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(3, function(s) -- the great lotus opens under him while he comes down
		local put = s:prop("LotThrone")
		return function(t)
			local open = back(math.min(t / 0.7, 1))
			local fold = snap((t - 2.3) / 0.7)
			put(
				K.view(pos),
				{ s = (0.45 + 0.5 * open - 0.25 * fold) * k, sy = 1.5 - 0.5 * open, y = -9 * fold * k },
				math.min(t * 8, 1)
			)
		end
	end, true)
	petals(pos + up * 10, 14, 11, 4, 2.2)
	after(0.58, function()
		K.feel("Play", "SlamLight")
		K.wave(pos, "RingThick", ICE, 28 * k, 0.6)
		K.wave(pos, "RingThin", ROSE, 38 * k, 0.7, 0.08)
		K.fling(pos + up, { "LotShard", "LotPetal" }, 12, 13, 15, 0.95)
		K.play({ K.embers(28, 26, 1.2, ICE_BITS), K.glow(ROSE, 20, 0.6), K.dust(9, 7) }, pos + up * 2)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.feel("Play", "PhaseChange")
	scene(1.6, function(s) -- a halo of ice opens behind him between two moons, a lotus under his feet
		local halo, bloom, moons = s:prop("LotHalo"), s:prop("LotBloom"), { s:prop("LotMoon"), s:prop("LotMoon") }
		return function(t, u)
			local open, shown = back(math.min(t / 0.4, 1)), (1 - u) * 5
			local at = K.view(pos + (up * 6.5 - Vector3.zAxis * 3.2) * k)
			halo(at, { s = (1.05 + 0.1 * phase) * k * math.max(open, 0.01) }, shown)
			bloom(K.view(pos - up * 0.6), { s = 1.2 * k * math.max(open, 0.01), sy = 0.8, yaw = t * 0.6 }, shown)
			for i, put in moons do
				put(
					at * CFrame.Angles(0, if i == 1 then 0 else math.pi, 0),
					{ x = -(3 + 6 * open) * k, y = 1.5 * k, s = 1.25 * k * math.max(open, 0.01) },
					shown
				)
			end
		end
	end, true)
	K.fling(pos + up * 6, { "LotShard", "LotPetal" }, 16, 16, 17, 1)
	K.wave(pos, "RingThick", ROSE, 32 * k, 0.6)
	K.play({ K.embers(26, 32, 1.3, ICE_BITS), K.embers(14, 26, 1.2, ROSE_BITS), K.glow(ICE, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k, chest = floor(e.part.Position), K.tall(e.rig), chestOf(e.rig)
	K.feel("Play", "BossDeath")
	K.play({ K.glow(ROSE, 16, 0.6), K.embers(18, 22, 1.1, ICE_BITS) }, chest)
	petals(chest, 14, 9, 5, 2.4)
	after(1.38, function() -- his ice breaks and everything turns to petals
		K.feel("Play", "SlamLight")
		K.fling(pos + up * 3, "LotShard", 16, 16, 19, 1.5 * k, nil, 1.5)
		petals(pos + up * 2, 22, 15, 8, 2.6)
		K.crater(pos, 18, 4, ICE, 1.8)
		K.wave(pos, "RingThick", ICE, 32 * k, 0.6)
		K.play(
			{ K.embers(28, 32, 1.4, ICE_BITS), K.embers(20, 26, 1.3, ROSE_BITS), K.dust(9, 7), K.glow(ROSE, 24, 0.7) },
			pos + up * 3
		)
	end)
end

return K.Module({
	Windup = {
		FrostFans = fansWindup,
		FrozenLotus = lotusWindup,
		RimeNeedles = needlesWindup,
		WinterMirror = mirrorWindup,
		PaleGarden = gardenWindup,
	},
	Cast = {
		FrostFans = fansCast,
		FrozenLotus = lotusCast,
		RimeNeedles = needlesCast,
		WinterMirror = mirrorCast,
		PaleGarden = gardenCast,
	},
	Fade = { FrostFans = 0.4, PaleGarden = 0.4 },
	State = function(record, arena)
		local op = record.Info.Op
		if record.Ability == "RimeNeedles" and op == "strike" then
			needlesFall(record, arena)
		elseif record.Ability == "WinterMirror" then
			if op == "reflect" then
				reflect(record, arena)
			elseif op == "ward_end" and shields[record.Id] then
				shields[record.Id]:finish(0.25)
				shields[record.Id] = nil
			end
		end
	end,
	Top = { LotusBud = 2.8, NeedleCore = 3.2, IceMirror = 9, GardenHeart = 4 },
	Looks = {
		LotusBud = K.stand("LotBud", {
			k = 0.66,
			every = 1.8,
			motion = function(u)
				return { sy = 1 + 0.06 * math.sin(tau * u), sx = 1 - 0.03 * math.sin(tau * u) }
			end,
		}),
		NeedleCore = K.stand("LotSpire", { k = 0.68, every = 5, motion = hover({}, { laps = 1 }) }),
		IceMirror = K.stand("LotMirror", { k = 0.95, every = 3, motion = hover({}, { turn = 0.12 }) }),
		GardenHeart = K.stand("LotBloom", {
			k = 1.05,
			every = 1.1,
			motion = function(u)
				return { s = 1 + 0.05 * math.max(0, math.sin(tau * u)), sy = 1.25 }
			end,
			more = function(s, foot)
				s:emit({ K.motes(ROSE_BITS, 9, 1) }, foot + up * 2)
				return function() end
			end,
		}),
	},
	Shards = {
		LotusBud = { "LotPetal", WHITE, 1 },
		NeedleCore = { "LotShard", WHITE, 0.95 },
		IceMirror = { "LotShard", WHITE, 1.4 },
		GardenHeart = { "LotPetal", WHITE, 1.4 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.44, [3] = 0.7 },
	Phase = phaseUp,
	Death = death,
})
