-- Hex Emperor (RB1, the raid boss, kit HexEmperor): crimson cuts, hexagon seals and hanging blades, a bow of fire, the shrine of bone. Props: tools/dice_props/HEX.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local BLOOD, EMBER = hex("E0243C"), hex("FF9A3A")
local K = require(script.Parent.BossFxKit)(
	"HexEmperorFx",
	{ pale = hex("FFD9CF"), main = BLOOD, deep = hex("4A0A18"), rock = hex("40333C") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local keys, back = Motion.keys, Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, hex("FFD9CF") }, { 0.4, BLOOD }, { 1, hex("5A0C1E") } }
local FIRE = { { 0, hex("FFF0B8") }, { 0.4, EMBER }, { 1, hex("C2302A") } }
local SCRAPS = { "HexShard", "HexScrap", "HexDiamond" }

-- Where something of his lands on a die.
local function strike(target, k, hot)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", if hot then EMBER else BLOOD, 14 * k, 0.35)
	K.fling(target + up, if hot then { "HexSpark", "HexScrap" } else SCRAPS, 7, 10, 14, 0.75 * k)
	K.play({ K.embers(14, 22, 1, if hot then FIRE else BITS), K.dust(4, 3) }, target + up * 2)
end

-- 1. Severing Line: two flicks of the fingers; one cut runs along a row, the next down a column ----------------------------------------------------------

local SECOND = 0.14 -- the second flick of the clip

local function lineWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, cuts = K.tall(rig), { s:prop("HexCrescent"), s:prop("HexCrescent") }
		local blades, bits = s:orbit("HexSickle", 4), s:orbit("HexDiamond", 6)
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 3)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			for i, put in cuts do -- crossed behind his back
				local grown = snap((u - 0.1 - 0.12 * i) / 0.45)
				put(
					K.view(pos + (up * 8 - Vector3.zAxis * 2.4) * k)
						* CFrame.Angles(0, 0, (0.72 + 0.12 * u) * (3 - 2 * i))
						* CFrame.Angles(0, math.pi / 2, 0),
					{ s = 1.15 * k * math.max(grown, 0.01), sz = 0.8 + 0.4 * u },
					u * 5
				)
			end
			blades(
				CFrame.new(pos + up * 6.4 * k) * CFrame.Angles(0.2, 0, 0.12),
				(8 - 2 * u) * k,
				2 * time + 4 * time * time,
				{ s = 0.62 * k },
				u * 4
			)
			bits(
				CFrame.new(pos + up * (1 + 5 * u) * k),
				(7.4 - 2 * u) * k,
				-2 * time,
				{ s = 0.9 * k, yaw = time * 4 },
				u * 4
			)
		end
	end)
end

local function lineCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local stance = K.stance(rig, floor(info.Position))
	local cut, n = {}, 0
	for _, also in K.each("SeveringLine", data) do
		if also.Op == "Slash" and also.Cells and #also.Cells > 0 then
			local wait, side = SECOND * n, 1 - 2 * n
			n += 1
			scene(wait + 0.34, function(s) -- the flick itself leaves his hand
				local put = s:prop("HexCrescent")
				return function(t)
					local u = math.clamp((t - wait) / 0.34, 0, 1)
					put(
						stance
							* CFrame.new(side * 1.5 * k, 6.5 * k, (-3 - 16 * u) * k)
							* CFrame.Angles(0, 0, side * 0.9),
						{ s = (0.8 + 0.6 * u) * k },
						if t < wait then 0 else (1 - u) * 4
					)
				end
			end, true)
			K.later(wait, function()
				K.play({ K.embers(14, 26, 1, BITS), K.glow(BLOOD, 13) }, K.hand(rig, "R"))
				K.sweep(info, also.Cells, 0.42, function(s)
					local blade, tail = s:prop("HexCrescent"), s:orbit("HexSpark", 5)
					local gleam = s:prop("HexCrescent")
					return function(at, t, shown)
						blade(at * CFrame.new(0, 4.4, 0), { s = 0.86, sx = 1.6 }, shown)
						gleam(at * CFrame.new(0, 4.4, 3.2), { s = 0.7 }, 0.45 * shown)
						tail(
							at * CFrame.new(0, 1.4, 3) * CFrame.Angles(math.pi / 2, 0, 0),
							1.6,
							t * 13,
							{ s = 0.9 },
							shown
						)
					end
				end, function(target, delay, cell, i)
					if not cut[cell] then -- the die where the two cross carries one gash
						cut[cell] = true
						K.hold(K.view(target), "HexGash", also.Seconds or 5, {
							k = 0.74,
							delay = delay,
							cell = cell,
							every = 1.5,
							motion = function(u)
								return { sy = 1 + 0.05 * math.sin(tau * u + i) }
							end,
						})
					end
					K.later(delay, function()
						strike(target, 1)
					end)
				end)
			end)
		end
	end
end

-- 2. Weighing Cut: a seal opens under the condemned dice and two blades hang over each until the verdict -----------------------------------------------------

local function weighWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, seal, swords = K.tall(rig), s:prop("HexSeal"), { s:prop("HexSword"), s:prop("HexSword") }
		local bits = s:orbit("HexDiamond", 6)
		s:emit({ K.motes(BITS, 16, 0.9) }, floor(info.Position) + up * 8)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			local grown, drop = back(math.clamp(u / 0.4, 0, 1)), snap((u - 0.9) / 0.1)
			seal(
				K.view(pos + (up * 12.8 - Vector3.zAxis * 2) * k) * CFrame.Angles(math.pi / 2, 0, 0),
				{ s = 1.35 * k * math.max(grown, 0.01), yaw = time * 1.4, sy = 2 },
				u * 5
			)
			for i, put in swords do -- the two pans of his scale: one rises while the other sinks
				local side = 2 * i - 3
				local sway = 1.6 * math.sin(time * 5) * (1 - drop)
				put(
					K.view(pos + (Vector3.xAxis * side * 7.6 + up * (5.4 + sway * side - 5 * drop)) * k),
					{ s = 0.66 * k, sy = math.max(snap((u - 0.15) / 0.4), 0.02), yaw = 0.2 * side },
					(u - 0.1) * 6
				)
			end
			bits(
				CFrame.new(pos + up * 7 * k) * CFrame.Angles(0.2, 0, 0.1),
				(8 - 2 * u) * k,
				2.4 * time,
				{ s = 0.85 * k, yaw = time * 3 },
				u * 4
			)
		end
	end)
end

local function weighCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local seconds = data.Seconds or data.Delay or 6
	K.wave(floor(info.Position), "RingThick", BLOOD, 26 * k, 0.45)
	K.play({ K.embers(20, 26, 1.2, BITS), K.glow(BLOOD, 16) }, K.hand(rig, "R"))
	for i, cell in data.Cells or {} do
		local target, wait = K.cell(info, cell), 0.09 * (i - 1)
		K.held(seconds, wait, cell, data.ObjectId, function(s)
			local seal, blades = s:prop("HexSeal"), { s:prop("HexSword"), s:prop("HexSword") }
			return function(t, grown, left)
				local time, near = if still() then 0 else t, math.min(t / seconds, 1)
				seal(CFrame.new(target), { s = 0.98 * back(grown) * math.max(left, 0.01), yaw = time * 0.5 }, grown * 3)
				for n, put in blades do -- they sink a little with every breath
					local side = 2 * n - 3
					put(
						K.view(
							target
								+ Vector3.new(
									side * 1.9,
									K.DIE_TOP
										+ 7
										- 4.4 * near
										+ 14 * (1 - snap(t / 0.3))
										+ 0.3 * side * math.sin(time * 2.4),
									0
								)
						),
						{ s = 0.5, roll = 0.1 * side, yaw = 0.5 * side },
						if t > 0 then left else 0
					)
				end
			end
		end)
		K.later(wait + 0.1, function()
			strike(target, 0.8)
		end)
	end
end

local function weighDue(record, arena)
	if record.Ability ~= "WeighingCut" or record.Info.Op ~= "strike" then
		return
	end
	for _, cell in record.Info.Cells or {} do
		local target = K.cell(record.Info, cell, arena)
		K.release(cell, 0.05)
		for side = -1, 1, 2 do
			K.prop(
				K.view(target + Vector3.xAxis * side * 1.9),
				"HexSword",
				keys({
					{ 0, { s = 0.5, y = K.DIE_TOP + 2.6, roll = 0.1 * side } },
					{ 0.12, { y = 0.4 }, "in" },
					{ 0.65, { y = 0.4 } },
					{ 1, { y = -7 }, "in" },
				}, 0.01, 0.92),
				0.95
			)
		end
		K.prop(
			K.view(target),
			"HexGash",
			keys({
				{ 0, { s = 0.2 } },
				{ 0.14, { s = 0.2 } },
				{ 0.24, { s = 0.86 }, "back" },
				{ 0.7, { s = 0.8 } },
				{ 1, { s = 0.7, y = -4 }, "in" },
			}, 0.02, 0.92),
			1.1
		)
		K.later(0.11, function()
			K.crater(target, 13, 4, BLOOD, 1.2)
			strike(target, 1.2)
			K.play({ K.glow(BLOOD, 14) }, target + up * K.DIE_TOP)
		end)
	end
end

-- 3. Cinder Arrow: he draws a bow of fire for three seconds, the arrow brighter with every one, and looses it at the middle of the board --------------------------

local function bowAt(info, rig, k)
	local aim = K.cell(info, 8) + up * 3
	local grip = K.hand(rig, "L")
	return CFrame.lookAt(grip, aim) * CFrame.new(0, 0, -0.6 * k), aim
end

local function arrowWindup(info, _, rig, seconds)
	return scene(seconds + 0.45, function(s)
		local k, bow, arrow = K.tall(rig), s:prop("HexBow"), s:prop("HexArrow")
		local strings = { s:ribbon("SoftGlow", hex("FFE3A0")), s:ribbon("SoftGlow", hex("FFE3A0")) }
		local fire, sparks, ring = s:orbit("HexFlame", 8), s:orbit("HexSpark", 8), s:prop("HexRing")
		s:emit({ K.motes(FIRE, 28, 1.1) }, floor(info.Position) + up)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local pos, loose = floor(info.Position), math.clamp((t - seconds) / 0.45, 0, 1)
			local frame = bowAt(info, rig, k)
			local grown = back(math.clamp((u - 0.05) / 0.25, 0, 1)) * (1 - loose ^ 2)
			local size = 0.82 * k * math.max(grown, 0.02)
			bow(frame, { s = size, sy = 1 - 0.1 * u + 0.12 * loose, sz = 1 + 0.12 * u }, u * 8)
			local pull = math.clamp((u - 0.2) / 0.6, 0, 1)
			local nock = (frame * CFrame.new(0, 0, (4.6 + 3 * pull * (if loose > 0 then 0 else 1)) * k)).Position
			arrow(CFrame.lookAt(nock, nock + frame.LookVector), {
				s = 0.86 * k * snap((u - 0.18) / 0.3),
				sx = 1 + 0.12 * math.sin(time * 30) * u,
				sy = 1 + 0.12 * math.sin(time * 30) * u,
			}, if loose > 0 then 0 else (u - 0.18) * 6)
			for i, put in strings do
				local tip = (frame * CFrame.new(0, (3 - 2 * i) * 6.6 * size, 4.4 * size)).Position
				put(tip, nock, 0, 0.5, 0.5, (u - 0.15) * 5 * (1 - loose))
			end
			fire(
				CFrame.new(pos),
				(8 - 1.5 * u) * k,
				-0.6 * time,
				{ s = (0.6 + 0.75 * u) * k, sy = 1 + 0.2 * math.sin(time * 13) },
				u * 4 * (1 - loose)
			)
			ring(
				K.view(pos + (up * 7.5 - Vector3.zAxis * 3) * k),
				{ s = (0.5 + 0.35 * snap(u * 1.5)) * k, roll = time * (0.8 + 2 * u) },
				(u - 0.3) * 4 * (1 - loose)
			)
			local fall = time * 1.1 % 1 -- sparks are drawn into its point
			sparks(
				frame * CFrame.new(0, 0, -5 * k) * CFrame.Angles(math.pi / 2, 0, 0),
				6 * (1 - fall) * k,
				time * 3,
				{ s = 0.9 * k },
				math.sin(math.pi * fall) * 2 * u * (1 - loose)
			)
		end
	end)
end

local function arrowCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local cells, middle = data.Cells or {}, Vector3.zero
	if #cells == 0 then
		return
	end
	for _, cell in cells do
		middle += K.cell(info, cell) / #cells
	end
	local frame, FLIGHT = bowAt(info, rig, k), 0.2
	local from = frame.Position
	K.feel("Play", "SlamHeavy")
	K.play({ K.embers(22, 34, 1.3, FIRE), K.glow(EMBER, 20) }, from)
	K.wave(floor(info.Position), "RingThick", EMBER, 28 * k, 0.4)
	scene(FLIGHT, function(s)
		local arrow, trail = s:prop("HexArrow"), s:ribbon("SoftGlow", EMBER)
		return function(_, u)
			local at = from:Lerp(middle + up * 2, u)
			arrow(CFrame.lookAt(at, middle + up), { s = 1.05 * k, z = 5 * k }, 1)
			trail(from:Lerp(at, 0.3), at, 0, 0.4, 5 * k, 1)
		end
	end)
	K.later(FLIGHT, function()
		K.feel("Shake", 0.4)
		K.crater(middle, 30, 7, EMBER, 1.6)
		K.wave(middle, "RingThick", EMBER, 44, 0.5)
		K.wave(middle, "RingThin", BLOOD, 56, 0.7, 0.08)
		K.fling(middle + up * 2, { "HexSpark", "HexFlame", "HexScrap" }, 20, 20, 18, 1)
		K.play({ K.embers(38, 38, 1.5, FIRE), K.glow(EMBER, 32, 0.7), K.dust(10, 7) }, middle + up * 3)
		scene(0.9, function(s) -- a wheel of fire opens over the board
			local ring, tongues = s:prop("HexRing"), s:orbit("HexFlame", 9)
			return function(_, u)
				ring(
					CFrame.new(middle + up * 1.4) * CFrame.Angles(math.pi / 2, 0, 0),
					{ s = 0.4 + 1.5 * snap(u), roll = 3 * u },
					(1 - u) * 3
				)
				tongues(CFrame.new(middle), 3 + 13 * snap(u), u, { s = 2.1 * (1 - u), sy = 1.3 }, 1)
			end
		end)
	end)
	for i, cell in cells do
		local target, wait = K.cell(info, cell), FLIGHT + 0.08 * i
		K.held(data.Seconds or 6, wait, cell, nil, function(s) -- the die burns
			local blast, tongues = s:prop("HexBlast"), s:orbit("HexFlame", 4)
			return function(t, grown, left)
				local time, size = if still() then 0 else t, back(grown) * math.max(left, 0.01)
				blast(K.view(target), { s = 0.9 * size, sy = 1 + 0.12 * math.sin(time * 11 + i) }, grown * 4)
				tongues(
					CFrame.new(target),
					3.5,
					time * 0.7,
					{ s = 0.6 * size, sy = 1 + 0.25 * math.sin(time * 14 + i) },
					grown * 4
				)
			end
		end)
		K.later(wait, function()
			strike(target, 1.1, true)
		end)
	end
end

-- 4. Bone Shrine: his seal spreads, the shrine stands, and cuts rain on four dice for as long as it does -------------------------------------------------------

local function shrineWindup(info, _, rig, seconds)
	return scene(seconds + 0.35, function(s)
		local k, seal, shrine = K.tall(rig), s:prop("HexFloor"), s:prop("HexShrine")
		local bones, bits = s:orbit("HexBone", 7), s:orbit("HexDiamond", 8)
		s:emit({ K.motes(BITS, 24, 1.1) }, floor(info.Position) + up)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.35, 0, 1)
			seal(
				CFrame.new(pos),
				{ s = (0.35 + 1.1 * snap(u * 1.4)) * k, yaw = 0.8 * snap(u) },
				math.min(u * 6, (1 - gone) * 3)
			)
			local risen = snap((u - 0.2) / 0.6)
			shrine( -- the shade of it stands up behind him
				K.view(pos + (up * (-15 + 15 * risen) - Vector3.zAxis * 7) * k),
				{ s = 1.05 * k, roll = 0.012 * math.sin(time * 40) * (1 - risen) },
				math.min((u - 0.15) * 8, (1 - gone) * 4)
			)
			bones(
				CFrame.new(pos + up * (0.8 + 7 * u * u) * k),
				(9 - 2 * u) * k,
				-time,
				{ s = 0.9 * k, lean = time * 3 },
				u * 4 * (1 - gone)
			)
			bits(
				CFrame.new(pos + up * (6 + 0.5 * math.sin(time * 3)) * k),
				(8.4 - 1.5 * u) * k,
				1.8 * time,
				{ s = 0.9 * k, yaw = time * 3 },
				u * 4 * (1 - gone)
			)
		end
	end)
end

local function shrineCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos, seconds = floor(info.Position), data.Seconds or 10
	K.crater(pos, 18 * k, 5, BLOOD, 1.5)
	K.wave(pos, "RingThick", BLOOD, 44 * k, 0.6)
	K.wave(pos, "RingThin", hex("FFD9CF"), 58 * k, 0.8, 0.1)
	K.fling(pos + up * 2, { "HexBone", "HexScrap", "HexDiamond" }, 16, 17, 16, 1.05 * k)
	K.play({ K.embers(32, 34, 1.4, BITS), K.glow(BLOOD, 26, 0.6), K.dust(9, 7) }, pos + up * 5)
	for i, cell in data.Cells or {} do
		local target, wait = K.cell(info, cell), 0.12 * i
		K.held(seconds, wait, cell, data.ObjectId, function(s)
			local gash, seal = s:prop("HexGash"), s:prop("HexSeal")
			local cuts = { s:prop("HexSickle"), s:prop("HexSickle") }
			return function(t, grown, left)
				local time, size = if still() then 0 else t, back(grown) * math.max(left, 0.01)
				gash(K.view(target), { s = 0.72 * size, sy = 1 + 0.05 * math.sin(time * 5 + i) }, grown * 4)
				seal(CFrame.new(target + up * 0.05), { s = 1.02 * size, yaw = -time * 0.4 }, grown * 4)
				for n, put in cuts do -- one cut after the other goes through the die
					local beat = (time * 0.75 + n * 0.5 + i * 0.23) % 1
					local fall = math.min(beat / 0.35, 1)
					put(
						K.view(target + Vector3.new((3 - 2 * n) * (5 - 10 * fall), K.DIE_TOP + 7 - 9 * fall, 2)),
						{ s = 0.85, roll = (3 - 2 * n) * 0.8, yaw = if n == 2 then math.pi else 0 },
						if still() then 0 else math.min(beat * 12, (0.42 - beat) * 10) * grown * left
					)
				end
			end
		end)
		K.later(wait, function()
			strike(target, 1.1)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- His seal lies under him, sickles and black diamonds circle him; fire joins at the second phase, four arms of shadow stand behind him at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local seal, blades, bits = s:prop("HexFloor"), s:orbit("HexSickle", 2 + phase), s:orbit("HexDiamond", 3 + phase)
		local fire = if phase >= 2 then s:orbit("HexFlame", 3 + phase) else nil
		local arms = if phase == 3 then s:prop("HexArms") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = back(math.min(t / 0.5, 1))
			seal(CFrame.new(pos - up * 0.1), { s = 0.78 * k * grown, sy = 0.7, yaw = time * 0.25 }, 1)
			blades(
				CFrame.new(pos + up * (6.6 + 0.4 * math.sin(time * 1.3)) * k) * CFrame.Angles(0.2, 0, 0.14),
				7.4 * k,
				time * 0.8,
				{ s = 0.5 * k, roll = 0.4 * math.sin(time * 1.1) },
				t * 3
			)
			bits(
				CFrame.new(pos + up * (3.4 + 0.5 * math.sin(time * 1.7)) * k),
				7.2 * k,
				-time * 0.6,
				{ s = 0.85 * k, yaw = time * 2, y = 0.7 * math.sin(time * 2.1) },
				t * 3
			)
			if fire then
				fire(CFrame.new(pos), 6.8 * k, time * 0.35, { s = 0.66 * k, sy = 1 + 0.2 * math.sin(time * 10) }, t * 3)
			end
			if arms then
				arms(
					K.view(pos + (up * 8.4 - Vector3.zAxis * 1.6) * k),
					{ s = 0.72 * k * grown, roll = 0.03 * math.sin(time * 1.5), sy = 1 + 0.05 * math.sin(time * 2) },
					1
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.3, function(s) -- his throne is already there; he only stands up from it
		local throne, seal = s:prop("HexThrone"), s:prop("HexFloor")
		return function(t)
			local risen, gone = snap(t / 0.4), snap((t - 1.6) / 0.65)
			throne(
				K.view(pos + (up * (-19 + 19 * risen - 20 * gone) - Vector3.zAxis * 3) * k),
				{ s = 0.98 * k, roll = 0.012 * math.sin(t * 50) * (1 - risen) },
				1
			)
			seal(
				CFrame.new(pos),
				{ s = 1.25 * k * back(math.clamp((t - 0.2) / 0.4, 0, 1)), yaw = 0.5 * t },
				math.min(t * 5, (2.3 - t) * 4)
			)
		end
	end, true)
	after(0.35, function()
		K.crater(pos, 20 * k, 6, BLOOD, 1.8)
		K.fling(pos + up, { "HexBone", "HexScrap" }, 14, 15, 14, k)
		K.play({ K.dust(10, 7) }, pos + up)
	end)
	after(1.45, function()
		K.wave(pos, "RingThick", BLOOD, 34 * k, 0.55)
		K.wave(pos, "RingThin", hex("FFD9CF"), 44 * k, 0.7, 0.08)
		K.play({ K.embers(28, 30, 1.3, BITS), K.glow(BLOOD, 22, 0.6) }, pos + up * 5)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s) -- a wheel of fire and four arms of shadow
		local ring, arms, fire = s:prop("HexRing"), s:prop("HexArms"), s:orbit("HexFlame", 9)
		return function(t, u)
			local open = back(math.min(t / 0.35, 1))
			ring(
				K.view(pos + (up * 8 - Vector3.zAxis * 3) * k),
				{ s = (0.86 + 0.08 * phase) * k * math.max(open, 0.01), roll = 3 * t },
				(1 - u) * 5
			)
			arms(
				K.view(pos + (up * 8.4 - Vector3.zAxis * 1.4) * k),
				{ s = (0.8 + 0.08 * phase) * k, sx = math.max(open, 0.04), sy = 1 + 0.08 * math.sin(t * 9) },
				(1 - u) * 5
			)
			fire(
				CFrame.new(pos),
				(4 + 8 * snap(u * 1.5)) * k,
				t,
				{ s = 1.5 * k * (1 - u), sy = 1.2 + 0.2 * math.sin(t * 15) },
				1
			)
		end
	end, true)
	K.crater(pos, 18 * k, 5, BLOOD, 1.5)
	K.fling(pos + up * 5, { "HexShard", "HexDiamond", "HexSpark" }, 20, 17, 17, k)
	K.wave(pos, "RingThick", EMBER, 38 * k, 0.6)
	K.play({ K.embers(34, 36, 1.4, FIRE), K.glow(EMBER, 24, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(BLOOD, 16, 0.6), K.embers(16, 22, 1.1, BITS) }, pos + up * 7)
	scene(1.9, function(s) -- he comes apart upwards, like burnt paper
		local groups = { s:orbit("HexShard", 7), s:orbit("HexScrap", 7), s:orbit("HexDiamond", 6) }
		local seal = s:prop("HexFloor")
		return function(t, u)
			seal(CFrame.new(pos), { s = (0.8 + 0.5 * u) * k, yaw = t }, (1 - u) * 3)
			for i, put in groups do
				local rise = (u * 1.7 + i * 0.27) % 1
				put(
					CFrame.new(pos + up * (1 + 17 * rise) * k),
					(1.6 + 4.6 * rise) * k,
					t * (2 + 0.6 * i),
					{ s = 1.05 * k, lean = t * (3 + i), yaw = t * 2 },
					math.sin(math.pi * rise) * 2 * math.min(t * 3, (1 - u) * 4)
				)
			end
		end
	end, true)
	after(1.15, function()
		K.crater(pos, 19 * k, 6, BLOOD, 1.8)
		K.fling(pos + up * 6, { "HexShard", "HexScrap", "HexDiamond" }, 28, 16, 22, 1.1 * k, nil, 1.6)
		K.wave(pos, "RingThick", BLOOD, 38 * k, 0.6)
		K.wave(pos, "RingThin", hex("FFD9CF"), 48 * k, 0.75, 0.08)
		K.play({ K.embers(40, 38, 1.5, BITS), K.dust(10, 8), K.glow(BLOOD, 28, 0.8) }, pos + up * 5)
	end)
end

return K.Module({
	Windup = {
		SeveringLine = lineWindup,
		WeighingCut = weighWindup,
		CinderArrow = arrowWindup,
		BoneShrine = shrineWindup,
	},
	Cast = { SeveringLine = lineCast, WeighingCut = weighCast, CinderArrow = arrowCast, BoneShrine = shrineCast },
	Fade = { CinderArrow = 0.45, BoneShrine = 0.35 },
	State = weighDue,
	Top = { HexSeal = 5.2, CinderCore = 5.6, BoneShrine = 7 },
	Looks = {
		HexSeal = K.stand("HexStone", {
			k = 0.68,
			every = 2.2,
			motion = function(u)
				return { y = 0.2 + 0.15 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				local bits = s:orbit("HexDiamond", 4)
				return function(t, pulse)
					local time = if still() then 0 else t
					bits(
						CFrame.new(foot + up * (3 + 0.3 * math.sin(time * 2))),
						3.2 * pulse,
						time * 1.4,
						{ s = 0.7, yaw = time * 2 },
						t * 3
					)
				end
			end,
		}),
		CinderCore = K.stand("HexBrazier", {
			k = 0.92,
			every = 0.7,
			motion = function(u)
				return { sy = 1 + 0.03 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(FIRE, 14, 1) }, foot + up * 5)
				local fire = s:orbit("HexFlame", 4)
				return function(t, pulse)
					local time = if still() then 0 else t
					fire(
						CFrame.new(foot + up * 4.4),
						1.6,
						time,
						{ s = 0.75 * pulse, sy = 1.1 + 0.25 * math.sin(time * 12) },
						t * 3
					)
				end
			end,
		}),
		BoneShrine = K.stand("HexShrine", {
			k = 0.62,
			every = 3,
			motion = function(u)
				return { sy = 1 + 0.012 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 12, 1) }, foot + up * 2)
				local seal, blades = s:prop("HexFloor"), s:orbit("HexSickle", 3)
				return function(t, pulse)
					local time = if still() then 0 else t
					seal(CFrame.new(foot), { s = 0.72 * pulse, sy = 0.6, yaw = time * 0.3 }, t * 3)
					blades(CFrame.new(foot + up * (6 + 0.5 * math.sin(time * 1.4))), 6, -time, { s = 0.5 }, t * 3)
				end
			end,
		}),
	},
	Shards = {
		HexSeal = { "HexShard", WHITE, 0.9 },
		CinderCore = { "HexSpark", WHITE, 1.1 },
		BoneShrine = { "HexBone", WHITE, 1.3 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.62, [3] = 0.74 },
	Phase = phaseUp,
	Death = death,
})
