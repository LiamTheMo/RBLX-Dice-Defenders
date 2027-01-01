-- Void Seer (W3B3, kit VoidSeer): great hands with a spiral in the palm, echoes of him, the eye of fate, the black core. Props: tools/dice_props/VOI.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local VOID, ROSE = hex("A53CF0"), hex("F03CD8")
local K = require(script.Parent.BossFxKit)(
	"VoidSeerFx",
	{ pale = hex("F0D8FF"), main = VOID, deep = hex("4A1290"), rock = hex("4E3E6C") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, hex("F6E2FF") }, { 0.4, VOID }, { 1, hex("4A1290") } }

local function handOf(rig, side, k)
	return RigJoint.Position(rig, "Hand_" .. side) or floor(rig.model:GetPivot().Position) + up * 7 * k
end

local function cellAt(info, cell, arena)
	return floor(Layout.CellPosition(cell, info.Seat, arena or info.Arena))
end

-- Where something of the void hits a die.
local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", VOID, 14 * k, 0.35)
	K.fling(target + up, { "VoiGem", "VoiSlab" }, 6, 10, 14, 0.5)
	K.play({ K.embers(14, 22, 1.1, BITS), K.dust(4, 3) }, target + up * 2)
end

-- 1. Void Palm: a great hand forms behind his own and is driven down a whole row ----------------------------------------------------------------

local function palmWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, hand, rings = K.tall(rig), s:prop("VoiHand"), { s:prop("VoiBand"), s:prop("VoiBand") }
		local bits = s:orbit("VoiGem", 7)
		s:emit({ K.motes(BITS, 22, 1) }, floor(info.Position) + up * 4)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else t
			local grown = back(math.clamp((u - 0.15) / 0.5, 0, 1))
			local shove = snap((u - 0.88) / 0.12)
			hand(K.view(pos + (up * (8.5 - 0.6 * u) + Vector3.zAxis * (-4 + 6 * shove)) * k), {
				s = 0.8 * k * math.max(grown, 0.01),
				yaw = 0.12 * math.sin(turn * 3),
				roll = 0.06 * math.sin(turn * 41) * u,
			}, 0.85 * math.min(u * 5, 1))
			for i, put in rings do
				put(
					CFrame.new(pos + up * (3 + 4.5 * (i - 1)) * k) * CFrame.Angles(0.2 * (3 - 2 * i), 0, 0.12),
					{ s = (1.35 - 0.45 * u) * k, yaw = -turn * (4 + 5 * u) },
					u * 4
				)
			end
			bits(
				CFrame.new(pos + up * 7 * k),
				(10 - 6.5 * u * u) * k,
				2 * turn + 4 * turn * turn,
				{ s = 0.85 * k, lean = 0.9 },
				t * 4
			)
		end
	end)
end

local function palmCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	K.wave(floor(info.Position), "RingThick", VOID, 26 * k, 0.45)
	K.play({ K.embers(20, 28, 1.2, BITS), K.glow(VOID, 16) }, handOf(rig, "R", k))
	local stance = K.stance(rig, floor(info.Position))
	scene(0.75, function(s) -- the hand behind him goes where his own went
		local put = s:prop("VoiHand")
		return function(_, u)
			put(
				stance * CFrame.new(0, 2.6 * k, (3 - 13 * snap(u * 2.2)) * k),
				{ s = 0.76 * k, lean = 0.1 },
				(1 - u) * 2.5
			)
		end
	end)
	for _, also in K.each("VoidPalm", data) do
		local cells = also.Cells or {}
		if also.Op == "Slash" and #cells > 0 then
			local first, last = cellAt(info, cells[1]), cellAt(info, cells[#cells])
			local way = if #cells > 1 then (last - first).Unit else Vector3.xAxis
			local RUN = 0.5
			scene(RUN + 0.3, function(s)
				local hand, cut, bits = s:prop("VoiHand"), s:prop("VoiCut"), s:orbit("VoiGem", 6)
				return function(t)
					local u = math.min(t / RUN, 1)
					local at = (first - way * 9):Lerp(last + way * 5, u * u * (3 - 2 * u))
					local shown = math.min(t * 12, (RUN + 0.3 - t) * 5)
					hand(
						CFrame.lookAt(at + up * 1.2, at + up * 1.2 + way),
						{ s = 0.66, lean = 0.12, roll = 0.05 * math.sin(t * 50) },
						0.9 * shown
					)
					cut(CFrame.lookAt(at + up * 1, at + up + way), { z = -3, s = 0.62 }, shown)
					bits(CFrame.new(at - way * 3 + up * 4), 3.6, t * 9, { s = 0.8, lean = 1 }, shown)
				end
			end)
			for i, cell in cells do
				local target, wait = cellAt(info, cell), RUN * (i + 0.6) / (#cells + 1.2)
				K.hold(
					CFrame.new(target) * CFrame.Angles(0, math.pi + 0.3 * (i % 3 - 1), 0),
					"VoiBurst",
					also.Seconds or 5,
					{ k = 0.68, delay = wait, cell = cell }
				)
				after(wait / Clock.Mult(), function()
					strike(target, 1)
				end)
			end
		end
	end
end

-- 2. Echo Step: echoes run into him, then he is gone and leaves them standing along the road -----------------------------------------------------

local function echoWindup(info, _, rig, seconds)
	return scene(seconds + 0.05, function(s)
		local k, ghosts = K.tall(rig), { s:prop("VoiGhost"), s:prop("VoiGhost"), s:prop("VoiGhost") }
		local mark = s:prop("VoiMark")
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 2)
		return function(t, u)
			local at = K.stance(rig, floor(info.Position))
			mark(at, { s = 1.9 * k * snap(u * 1.6), yaw = if still() then 0 else t * 1.5 }, u * 4)
			for i, put in ghosts do -- one after the other, from behind and from both sides
				local come = math.clamp((u - 0.22 * (i - 1)) / 0.5, 0, 1)
				local a = ({ 0, 1.05, -1.05 })[i]
				put(
					at * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 15 * k * (1 - come ^ 2)),
					{ s = 1.1 * k },
					0.6 * math.min(come * 4, (1 - come) * 4)
				)
			end
		end
	end)
end

local function echoCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	if not (data.From and data.Distance) then
		return
	end
	local function road(u)
		return floor(Layout.PositionAt(data.From + (data.Distance - data.From) * u, info.Seat, info.Arena))
	end
	local COUNT, LAND = if K.low() then 3 else 5, 0.42
	for i = 0, COUNT - 1 do
		local u = i / COUNT
		local at, ahead = road(u), road(math.min(u + 0.06, 1))
		local way = if (ahead - at).Magnitude > 0.05 then CFrame.lookAt(at, ahead) else K.stance(rig, at)
		scene(1.25 + 0.08 * i, function(s)
			local ghost = s:prop("VoiGhost")
			return function(t)
				local held = t - LAND * u
				local gone = math.clamp((held - 0.35 - 0.1 * i) / 0.45, 0, 1)
				ghost(
					way,
					{ s = 1.15 * k, sx = 1 - 0.9 * gone, sy = 1 + 0.35 * gone },
					if held < 0 then 0 else 0.72 * (1 - gone)
				)
			end
		end, true)
		after(LAND * u, function()
			K.play({ K.embers(9, 18, 1, BITS) }, at + up * 5)
		end)
	end
	K.play({ K.glow(VOID, 15), K.dust(6, 5) }, road(0) + up * 3)
	after(LAND, function()
		local to = road(1)
		K.crater(to, 14 * k, 5, VOID, 1.2)
		K.wave(to, "RingThick", VOID, 28 * k, 0.5)
		K.fling(to + up, { "VoiSlab", "VoiGem" }, 9, 13, 15, 0.7 * k)
		K.play({ K.embers(20, 26, 1.2, BITS), K.dust(7, 6) }, to + up)
		for _, also in data.Also or {} do
			if also.Op == "Ward" then -- bands of the void turn round him and whoever is near
				local seconds = also.Seconds or 4
				local list = K.near(info.Seat, to, also.Radius or 16)
				table.insert(list, 1, K.enemy(info.Id))
				for i, e in list do
					local boss = e.kind == "Boss"
					K.wear(e, seconds, "VoiBand", {
						k = if boss then 1.35 * k else 0.5,
						y = if boss then 5.5 * k else 2,
						bits = if i <= 6 then { K.motes(BITS, if boss then 12 else 5, 0.8, 1) } else nil,
						pose = function(t)
							return { yaw = -t * 5, lean = 0.22 * math.sin(t * 2), roll = 0.22 * math.cos(t * 2) }
						end,
					})
				end
			end
		end
	end)
end

-- 3. Fate Spiral: he draws the eye out of his brow; it marks three dice and looks at the first until the hour strikes -------------------------------

local function fateWindup(info, _, rig, seconds)
	return scene(seconds + 0.08, function(s)
		local k, eye, bits = K.tall(rig), s:prop("VoiEye"), s:orbit("VoiGem", 6)
		s:emit({ K.motes(BITS, 16, 0.9) }, floor(info.Position) + up * 8)
		return function(t, u)
			local pos = floor(info.Position)
			local out = snap((u - 0.25) / 0.5)
			local at = (K.headOf(rig, pos) + up * 1.2 * k):Lerp(pos + (up * 15 + Vector3.zAxis * 1.5) * k, out)
			local open = 0.15 + 0.85 * snap((u - 0.55) / 0.25) -- the lids part
			eye(K.view(at), { s = (0.12 + 0.75 * out) * k, sy = open, roll = 0.08 * math.sin(t * 5) }, u * 6)
			bits(
				K.view(at) * CFrame.Angles(math.pi / 2, 0, 0),
				(2 + 4.6 * out) * k,
				if still() then 0 else 2 * t + 3 * t * t,
				{ s = 0.75 * k, lean = -math.pi / 2 },
				out * 4
			)
		end
	end)
end

local function fateCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local from, FLIGHT = floor(info.Position) + up * 15 * k, 0.34
	K.wave(floor(info.Position), "RingThin", ROSE, 24 * k, 0.45)
	K.play({ K.embers(20, 26, 1.2, BITS), K.glow(ROSE, 18) }, from)
	local seconds = data.Seconds or data.Delay or 6
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.08 * (i - 1)
		scene(wait + FLIGHT, function(s) -- a splinter of the look falls on each
			local put = s:prop("VoiGem")
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				local at = from:Lerp(target + up * K.DIE_TOP, u * u)
				put(
					CFrame.lookAt(at, at + (target - from).Unit) * CFrame.Angles(math.pi / 2, 0, 0),
					{ s = 1.5, sy = 1.9 },
					if u > 0 then 1 else 0
				)
			end
		end)
		K.hold(CFrame.new(target), "VoiMark", seconds, {
			k = 1.02,
			delay = wait + FLIGHT,
			cell = cell,
			id = data.ObjectId,
			every = 6,
			motion = function(u)
				return { yaw = tau * u, s = 1 + 0.03 * math.sin(tau * u * 6) }
			end,
		})
		if i > 1 then -- the first die carries the eye itself (object FateEye)
			K.hold(K.view(target + up * (K.DIE_TOP + 2.6)), "VoiGem", seconds, {
				k = 1.2,
				delay = wait + FLIGHT + 0.08,
				cell = cell,
				id = data.ObjectId,
				every = 2.4,
				motion = hover({}, { laps = 1, bob = 0.35 }),
			})
		end
		after((wait + FLIGHT) / Clock.Mult(), function()
			strike(target, 0.9)
		end)
	end
end

local function fateDue(record, arena)
	if record.Ability ~= "FateSpiral" or record.Info.Op ~= "strike" then
		return
	end
	for _, cell in record.Info.Cells or {} do
		local target = cellAt(record.Info, cell, arena)
		K.release(cell, 0.1)
		prop( -- the mark closes on the die like a jaw
			CFrame.new(target),
			"VoiBurst",
			keys({
				{ 0, { s = 0.3, y = -2 } },
				{ 0.16, { s = 0.85, y = 0 }, "out" },
				{ 0.4, { s = 0.6, sy = 1.35, yaw = 0.8 }, "in" },
				{ 0.7, { s = 0.6, yaw = 0.8 } },
				{ 1, { s = 0.4, y = -4.5, yaw = 0.8 }, "in" },
			}, 0.02, 0.92),
			0.95
		)
		K.crater(target, 12, 4, VOID, 1.2)
		strike(target, 1.1)
		K.play({ K.glow(ROSE, 13) }, target + up * K.DIE_TOP)
	end
end

-- 4. Singularity: a black core is crushed into being between his hands and thrown on the board: dice change places, three are shut in slabs ------------

local function coreWindup(info, _, rig, seconds)
	return scene(seconds + 0.02, function(s)
		local k, core = K.tall(rig), s:prop("VoiCore")
		local bands, slabs, bits = { s:prop("VoiBand"), s:prop("VoiBand") }, s:orbit("VoiSlab", 8), s:orbit("VoiGem", 8)
		local pos = floor(info.Position)
		s:emit({ K.motes(BITS, 26, 1.1) }, pos + up)
		return function(t, u)
			local at = (handOf(rig, "L", k) + handOf(rig, "R", k)) / 2
				+ (up * (0.4 + 3.4 * math.max(0, u - 0.7) / 0.3) + Vector3.zAxis * 1.2) * k
			local turn = if still() then 0 else t
			local size = (0.16 + 0.62 * snap(u * 1.1) + 0.03 * math.sin(turn * 30) * u) * k
			core(CFrame.new(at), { s = size, yaw = turn * 2, lean = turn }, t * 5)
			for i, put in bands do
				put(
					CFrame.new(at) * CFrame.Angles(0.5 * (3 - 2 * i), 0, 0.35),
					{ s = size * (0.95 + 0.3 * (i - 1)), yaw = -turn * (4 + 6 * u) * (3 - 2 * i) },
					t * 4
				)
			end
			slabs( -- the floor is dragged up towards it
				CFrame.new(pos + up * (0.6 + 7 * u * u) * k),
				(11 - 5 * u) * k,
				turn * (0.5 + 1.4 * u),
				{ s = 0.85 * k, lean = turn * 1.6, roll = turn },
				(u - 0.12) * 5
			)
			local pull = turn * 1.1 % 1
			bits(
				CFrame.new(at) * CFrame.Angles(0.3, turn, 0.2),
				(10 * (1 - pull) + 1) * k,
				turn,
				{ s = 0.8 * k * (1 - 0.6 * pull), lean = 1.5 },
				math.min(pull * 6, (1 - pull) * 6)
			)
		end
	end)
end

local function coreCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local middle, count = Vector3.zero, 0
	for _, also in K.each("Singularity", data) do
		for _, cell in also.Cells or {} do
			middle, count = middle + cellAt(info, cell), count + 1
		end
	end
	if count == 0 then
		return
	end
	middle /= count
	local from, FLIGHT = floor(info.Position) + up * 5 * k, 0.26
	scene(FLIGHT + 0.85, function(s)
		local core, shell, band = s:prop("VoiCore"), s:prop("VoiCracked"), s:prop("VoiBand")
		return function(t)
			local u = math.min(t / FLIGHT, 1)
			local at = from:Lerp(middle + up * 9, u) + up * 10 * u * (1 - u)
			core(CFrame.new(at), { s = 0.8 * k, lean = t * 9 }, if u < 1 then 1 else 0)
			local v = math.clamp((t - FLIGHT) / 0.85, 0, 1) -- it splits, hangs, folds into itself
			shell(
				CFrame.new(at),
				{ s = (1 + 0.35 * snap(v * 4)) * (1 - math.max(0, v - 0.6) / 0.42), yaw = 3 * v, lean = v },
				if u < 1 then 0 else 1
			)
			band(
				CFrame.new(at) * CFrame.Angles(0.25, 0, 0.1),
				{ s = (1.2 + 1.6 * snap(v * 2)) * (1 - 0.8 * math.max(0, v - 0.55) / 0.45), yaw = -14 * v },
				if u < 1 then 0 else (1 - v) * 5
			)
		end
	end)
	after(FLIGHT / Clock.Mult(), function()
		K.feel("Play", "SlamHeavy")
		K.wave(middle, "RingThick", VOID, 40, 0.55)
		K.wave(middle, "RingThin", ROSE, 50, 0.7, 0.08)
		K.fling(middle + up * 8, { "VoiGem", "VoiSlab" }, 14, 18, 12, 0.7)
		K.play({ K.embers(34, 34, 1.4, BITS), K.glow(VOID, 26, 0.6) }, middle + up * 8)
	end)
	for _, also in K.each("Singularity", data) do
		local cells = also.Cells or {}
		if also.Op == "Swap" then
			for i = 1, #cells - 1, 2 do
				local a, b, wait = cellAt(info, cells[i]), cellAt(info, cells[i + 1]), FLIGHT + 0.05 * i
				scene(wait + 0.8, function(s)
					local there, home = s:stream("VoiGem", 4), s:stream("VoiGem", 4)
					return function(t)
						local shown = math.min((t - wait) * 8, (wait + 0.8 - t) * 5)
						there(a + up * 3, b + up * 3, 5, t * 2, 0.9, shown)
						home(b + up * 3, a + up * 3, 2, t * 2, 0.9, shown)
					end
				end)
				for _, at in { a, b } do
					prop(
						CFrame.new(at + up * 0.5),
						"VoiBand",
						keys({
							{ 0, { s = 1.1, a = 0 } },
							{ 0.15, { s = 1, a = 1 } },
							{ 0.6, { s = 0.62, y = 2.4, yaw = -7 }, "in" },
							{ 1, { s = 0.05, y = 4.6, yaw = -13 }, "in" },
						}),
						0.8,
						{ delay = wait }
					)
				end
			end
		elseif also.Op == "Silence" then
			for i, cell in cells do
				local target, wait = cellAt(info, cell), FLIGHT + 0.14 + 0.08 * i
				K.hold(CFrame.new(target), "VoiCage", also.Seconds or 5, {
					k = 0.8,
					delay = wait,
					cell = cell,
					every = 2.2,
					motion = function(u)
						return {
							sy = 1 + 0.03 * math.sin(tau * u),
							sx = 1 - 0.02 * math.sin(tau * u),
							sz = 1 - 0.02 * math.sin(tau * u),
						}
					end,
				})
				after(wait / Clock.Mult(), function()
					strike(target, 1)
				end)
			end
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Small black worlds and splinters circle him; a band joins them at the second phase, four hands stand behind him at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local balls, gems = s:orbit("VoiBall", 2 + phase), s:orbit("VoiGem", 3 + phase)
		local band = if phase >= 2 then s:prop("VoiBand") else nil
		local hands = {}
		for i = 1, if phase == 3 then 4 else 0 do
			hands[i] = s:prop("VoiHand")
		end
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position) -- not e.part: the step slides the model
			host.CFrame = CFrame.new(pos + up * 2)
			balls(
				CFrame.new(pos + up * (7.6 + 0.3 * math.sin(time * 1.3)) * k) * CFrame.Angles(0.24, 0, 0.14),
				7 * k,
				time * 0.75,
				{ s = 0.85 * k, yaw = time, y = 0.4 * math.sin(time * 2) },
				t * 3
			)
			gems(
				CFrame.new(pos + up * (5 + 0.4 * math.sin(time * 1.7)) * k) * CFrame.Angles(-0.2, 0, 0.1),
				7.4 * k,
				-time * 0.95,
				{ s = 0.8 * k, y = 0.6 * math.sin(time * 2.3) },
				t * 3
			)
			if band then
				band(
					CFrame.new(pos + up * 1.2 * k) * CFrame.Angles(0.08 * math.sin(time), 0, 0.08 * math.cos(time)),
					{ s = 1.55 * k, yaw = -time * 1.8 },
					t * 3
				)
			end
			for i, put in hands do
				local a = ({ -1.15, -0.62, 0.62, 1.15 })[i]
				put(
					K.view(pos + (up * 7 - Vector3.zAxis * 3) * k)
						* CFrame.Angles(0, 0, a + 0.05 * math.sin(time * 1.6 + i)),
					{ y = (6.4 + 0.3 * math.sin(time * 2 + i * 1.4)) * k, s = 0.36 * k * back(math.min(t / 0.6, 1)) },
					0.8 * math.min(t * 3, 1)
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.1, function(s) -- the tear stands open until he has stepped out of it
		local rift, bits = s:prop("VoiRift"), s:orbit("VoiGem", 9)
		return function(t)
			local open, shut = back(math.min(t / 0.2, 1)), snap((t - 1.45) / 0.55)
			local at = K.view(pos - Vector3.zAxis * 3.6 * k)
			rift(at, { s = 1.12 * k, sx = math.max(open * (1 - shut), 0.03), sy = 1 + 0.15 * shut }, (2.05 - t) * 8)
			bits(
				at * CFrame.new(0, 7.5 * k, 0) * CFrame.Angles(math.pi / 2, 0, 0),
				(9.5 - 6 * shut) * k,
				1.5 * t,
				{ s = 1.05 * k, lean = -math.pi / 2 },
				math.min(t * 5, (1 - shut) * 4)
			)
		end
	end, true)
	after(0.46, function()
		K.crater(pos, 17 * k, 6, VOID, 1.7)
		K.wave(pos, "RingThick", VOID, 30 * k, 0.55)
		K.fling(pos + up, { "VoiSlab", "VoiGem" }, 13, 14, 15, 0.85 * k)
		K.play({ K.embers(26, 28, 1.3, BITS), K.glow(VOID, 20, 0.6), K.dust(9, 7) }, pos + up * 2)
	end)
	after(1.2, function()
		K.wave(pos, "RingThin", ROSE, 38 * k, 0.7)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.6, function(s) -- six great hands open behind him like a wheel
		local hands, band = {}, s:prop("VoiBand")
		for i = 1, 6 do
			hands[i] = s:prop("VoiHand")
		end
		return function(t, u)
			local shown = (1 - u) * 5
			for i, put in hands do
				local open = back(math.clamp((t - 0.03 * i) / 0.4, 0, 1))
				put(
					K.view(pos + (up * 6.5 - Vector3.zAxis * 3.6) * k) * CFrame.Angles(0, 0, (i - 3.5) * 0.52 * open),
					{ y = (3 + 4.2 * open) * k, s = (0.5 + 0.06 * phase) * k * math.max(open, 0.01) },
					0.9 * math.min(shown, 1)
				)
			end
			band(CFrame.new(pos + up * k), { s = (1 + 2 * snap(u)) * k, yaw = -8 * snap(u) }, shown)
		end
	end, true)
	K.fling(pos + up * 5, { "VoiGem", "VoiSlab" }, 16, 16, 17, 0.8 * k)
	K.crater(pos, 16 * k, 4, VOID, 1.5)
	K.wave(pos, "RingThick", VOID, 34 * k, 0.6)
	K.play({ K.embers(32, 34, 1.4, BITS), K.glow(VOID, 22, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(ROSE, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 8)
	scene(1.62, function(s) -- the void he holds cracks over him, falls in on itself and bursts
		local shell, band = s:prop("VoiCracked"), s:prop("VoiBand")
		return function(t)
			local grown, last = back(math.min(t / 0.5, 1)), math.clamp((t - 1.15) / 0.45, 0, 1)
			local at = CFrame.new(pos + (up * (12 - 4 * snap(t - 0.5)) - Vector3.zAxis) * k)
			shell(
				at,
				{ s = (0.85 * grown + 0.05 * math.sin(t * 44)) * (1 + 0.5 * last) * k, yaw = t * 2, lean = t },
				(1 - last) * 5
			)
			band(at * CFrame.Angles(0.3, 0, 0.15), { s = (1.1 * grown + 2 * last) * k, yaw = -t * 9 }, (1 - last) * 5)
		end
	end, true)
	after(1.1, function()
		K.crater(pos, 19 * k, 6, VOID, 1.9)
		K.fling(pos + up * 6, { "VoiGem", "VoiSlab", "VoiBall" }, 26, 18, 18, 0.95 * k, nil, 1.6)
		K.wave(pos, "RingThick", VOID, 36 * k, 0.6)
		K.wave(pos, "RingThin", ROSE, 46 * k, 0.75, 0.08)
		K.play({ K.embers(38, 36, 1.5, BITS), K.dust(10, 8), K.glow(VOID, 28, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = { VoidPalm = palmWindup, EchoStep = echoWindup, FateSpiral = fateWindup, Singularity = coreWindup },
	Cast = { VoidPalm = palmCast, EchoStep = echoCast, FateSpiral = fateCast, Singularity = coreCast },
	State = fateDue,
	Top = { FateEye = 5.4, VoidCore = 5.4 },
	Looks = {
		FateEye = K.stand("VoiEye", { k = 0.6, every = 3, motion = hover({ y = 3.3 }, { bob = 0.3, rock = 0.06 }) }),
		VoidCore = K.stand("VoiCore", {
			k = 0.85,
			every = 1.3,
			motion = function(u)
				return { y = 4.2, s = 1 + 0.05 * math.sin(tau * u), yaw = tau * u }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 11, 1) }, foot + up)
				local bands, slabs = { s:prop("VoiBand"), s:prop("VoiBand") }, s:orbit("VoiSlab", 5)
				return function(t, pulse)
					local time = if still() then 0 else t
					for i, put in bands do
						put(
							CFrame.new(foot + up * 4.2) * CFrame.Angles(0.55 * (3 - 2 * i), 0, 0.3),
							{ s = (0.72 + 0.16 * i) * pulse, yaw = -time * 4 * (3 - 2 * i) },
							t * 3
						)
					end
					slabs(
						CFrame.new(foot + up * (0.8 + 0.3 * math.sin(time * 2))),
						4.4,
						time * 0.8,
						{ s = 0.7, lean = 0.4 },
						t * 3
					)
				end
			end,
		}),
	},
	Shards = {
		FateEye = { "VoiGem", WHITE, 0.8 },
		VoidCore = { "VoiSlab", WHITE, 0.7 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.5, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
