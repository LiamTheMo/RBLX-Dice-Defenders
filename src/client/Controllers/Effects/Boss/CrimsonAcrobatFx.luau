-- Crimson Acrobat (W3B2, kit CrimsonAcrobat): silk ribbons, hoops and a trapeze, hats, a stage with its curtain, gold stars. Props: tools/dice_props/ACR.py.
-- Her clips carry the camera feel of her own moves; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local RigJoint = require(Effects.Parent.RigJoint)
local Clock = require(Effects.Parent.MatchClock)
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local SILK, GOLD = hex("F0338C"), hex("FFC850")
local K = require(script.Parent.BossFxKit)(
	"CrimsonAcrobatFx",
	{ pale = hex("FFE4F4"), main = SILK, deep = hex("8A1244"), rock = hex("8A5470") }
)
local snap, floor, after, scene, prop, still = K.snap, K.floor, K.after, K.scene, K.prop, K.still
local keys, back, hover = Motion.keys, Motion.back, Motion.hover
local up, tau = Vector3.yAxis, math.pi * 2

local SILK_BITS = { { 0, hex("FFE4F4") }, { 0.4, SILK }, { 1, hex("8A1244") } }
local GOLD_BITS = { { 0, hex("FFF4CF") }, { 0.5, GOLD }, { 1, hex("C27A10") } }

local function handOf(rig, side, k)
	return RigJoint.Position(rig, "Hand_" .. side) or floor(rig.model:GetPivot().Position) + up * 7 * k
end

local function cellAt(info, cell)
	return floor(Layout.CellPosition(cell, info.Seat, info.Arena))
end

-- Rail and both halves of the curtain behind her; open 0..1 draws them apart: put(pos, k, open, rise, visibility).
local function curtain(s)
	local rail, halves = s:prop("AcrRail"), { s:prop("AcrDrape"), s:prop("AcrDrape") }
	return function(pos, k, open, rise, shown)
		local top = pos + (up * (13.4 * rise) - Vector3.zAxis * 4.2) * k
		rail(K.view(top), { s = 0.95 * k }, shown)
		for i, put in halves do
			local side = if i == 1 then 1 else -1 -- the second half is the first one turned round
			put(
				(if i == 1 then CFrame.new(top) else K.view(top))
					* CFrame.new(side * (if i == 1 then 1 else -1) * (0.6 + 9.2 * open) * k, -0.3 * k, 0),
				{ s = 1.02 * k, sx = 1.25 - 0.25 * open, roll = 0.02 * math.sin(open * 9) },
				shown
			)
		end
	end
end

-- Stars and shards thrown up from a point.
local function applause(pos, count, k)
	K.fling(pos, { "AcrStar", "AcrShard", "AcrCurl" }, count, 14, 17, 0.62 * k, nil, 1.3)
	K.play({ K.embers(20, 26, 1.2, SILK_BITS), K.embers(12, 22, 1, GOLD_BITS), K.glow(SILK, 15) }, pos)
end

-- 1. Crimson Pirouette: the ribbon winds up round her turns, then cuts down a whole column and swaps two dice ------------------------------------

local function pirouetteWindup(info, _, rig, seconds)
	return scene(seconds + 0.1, function(s)
		local k, silk, second = K.tall(rig), s:prop("AcrRibbon"), s:prop("AcrRibbon")
		s:emit({ K.motes(SILK_BITS, 22, 1) }, floor(info.Position) + up * 3)
		return function(t, u)
			local pos, turn = floor(info.Position), if still() then 0 else 3 * t + 9 * t * t
			local grown = snap((u - 0.15) / 0.6)
			silk(
				CFrame.new(pos),
				{ s = (0.35 + 0.8 * grown) * k, sy = 0.4 + 0.75 * grown, yaw = -turn },
				(u - 0.12) * 6
			)
			second(
				CFrame.new(pos + up * 1.5 * k),
				{ s = (0.3 + 0.55 * grown) * k, sy = 0.3 + 0.9 * grown, yaw = 2 - turn * 1.25 },
				(u - 0.35) * 6
			)
		end
	end)
end

local function pirouetteCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	prop( -- the ribbon lets go of her
		CFrame.new(pos),
		"AcrRibbon",
		keys({ { 0, { s = 1.15 } }, { 1, { s = 2.1, sy = 0.4, yaw = -3.5 }, "out" } }, 0.02, 0.3),
		0.5,
		{ k = k }
	)
	K.wave(pos, "RingThick", SILK, 26 * k, 0.45)
	K.play({ K.embers(24, 30, 1.2, SILK_BITS), K.glow(SILK, 16) }, pos + up * 6)
	for _, also in K.each("CrimsonPirouette", data) do
		local cells = also.Cells or {}
		if also.Op == "Slash" and #cells > 0 then
			local first, last = cellAt(info, cells[1]), cellAt(info, cells[#cells])
			local way = if #cells > 1 then (last - first).Unit else Vector3.zAxis
			local RUN = 0.45
			scene(RUN + 0.2, function(s) -- the cut runs down the column
				local cut, trail = s:prop("AcrSlash"), s:orbit("AcrShard", 6)
				return function(t)
					local u = math.min(t / RUN, 1)
					local at = (first - way * 8):Lerp(last + way * 6, u) + up * 3
					local shown = math.min(t * 14, (RUN + 0.2 - t) * 7)
					cut(CFrame.lookAt(at, at + way), { s = 0.55, roll = 0.35 * math.sin(t * 16) }, shown)
					trail(CFrame.new(at - way * 2.5), 3.2, t * 8, { s = 0.9, lean = 1.2 }, shown)
				end
			end)
			for i, cell in cells do
				local target, wait = cellAt(info, cell), RUN * (i + 0.5) / (#cells + 1)
				K.hold(
					CFrame.new(target) * CFrame.Angles(0, math.pi + 0.35 * (i % 3 - 1), 0),
					"AcrBurst",
					also.Seconds or 5,
					{ k = 0.66, delay = wait, cell = cell }
				)
				after(wait / Clock.Mult(), function()
					K.feel("Shake", 0.12)
					K.wave(target, "RingThin", SILK, 13, 0.35)
					K.fling(target + up, "AcrShard", 5, 10, 14, 0.75)
					K.play({ K.embers(12, 20, 1.1, SILK_BITS) }, target + up * 2)
				end)
			end
		elseif also.Op == "Swap" then
			for i = 1, #cells - 1, 2 do -- silk carries one die to the other
				local a, b = cellAt(info, cells[i]), cellAt(info, cells[i + 1])
				scene(0.75, function(s)
					local there, home = s:stream("AcrCurl", 4), s:stream("AcrCurl", 4)
					return function(t, u)
						there(a + up * 3, b + up * 3, 5, t * 2, 0.75, (1 - u) * 4)
						home(b + up * 3, a + up * 3, 2.5, t * 2, 0.75, (1 - u) * 4)
					end
				end)
				for _, at in { a, b } do
					prop(
						CFrame.new(at),
						"AcrRibbon",
						keys({
							{ 0, { s = 0.25, sy = 0.2 } },
							{ 0.5, { s = 0.52, sy = 0.65, yaw = -4 }, "out" },
							{ 1, { s = 0.6, sy = 0.1, yaw = -8 }, "in" },
						}, 0.05, 0.75),
						0.8
					)
				end
			end
		end
	end
end

-- 2. Trapeze Vault: a bar comes down to her hands; she lets go and flies up the road through three hoops ------------------------------------------

local function vaultWindup(info, _, rig, seconds)
	return scene(seconds + 0.45, function(s)
		local k, bar = K.tall(rig), s:prop("AcrTrapeze")
		s:emit({ K.motes(GOLD_BITS, 10, 0.9) }, floor(info.Position) + up * 10)
		return function(t, u)
			local grip = (handOf(rig, "L", k) + handOf(rig, "R", k)) / 2 + up * 0.6 * k
			local came = snap(t / 0.34)
			local off = math.max(t - seconds, 0) -- empty, it swings back up
			if off > 0 then
				grip = s.bar + (up * 26 - Vector3.zAxis * 14) * off * k
			else
				grip = Vector3.new(grip.X, math.max(grip.Y, floor(info.Position).Y + 9 * k), grip.Z)
				s.bar = grip
			end
			bar(
				K.view(grip + up * 16 * (1 - came)),
				{ s = 0.95 * k, lean = 0.32 * math.sin(math.clamp((u - 0.35) * 4, -1.5, 1.6)) - off },
				math.min(t * 6, (0.4 - off) * 5)
			)
		end
	end)
end

local function vaultCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	if not (data.From and data.Distance) then
		return
	end
	local function road(u)
		return floor(Layout.PositionAt(data.From + (data.Distance - data.From) * u, info.Seat, info.Arena))
	end
	local LAND = 0.46 -- real seconds from the cast to her feet, as in the clip
	for i, u in { 0.12, 0.5, 0.88 } do
		local at, ahead = road(u), road(math.min(u + 0.08, 1))
		local way = if (ahead - at).Magnitude > 0.05 then CFrame.lookAt(at, ahead) else K.stance(rig, at)
		prop( -- each hoop stands, rings as she passes and folds away
			way,
			"AcrHoop",
			keys({
				{ 0, { s = 0.2, y = -3 } },
				{ 0.16, { s = 1, y = 0 }, "back" },
				{ 0.2 + 0.14 * i, { s = 1 } },
				{ 0.26 + 0.14 * i, { s = 1.14 }, "out" },
				{ 0.78, { s = 1 } },
				{ 1, { s = 0.2, yaw = 3 }, "in" },
			}, 0.02, 0.9),
			1.35,
			{ k = 1.12 * k, real = true }
		)
		after(LAND * u, function()
			K.play({ K.embers(12, 22, 1.1, SILK_BITS), K.embers(6, 16, 0.9, GOLD_BITS) }, at + up * 7 * k)
		end)
	end
	K.play({ K.dust(6, 5), K.glow(SILK, 13) }, road(0) + up * 2)
	after(LAND, function()
		local to = road(1)
		K.wave(to, "RingThick", SILK, 26 * k, 0.5)
		K.crater(to, 12 * k, 3, SILK, 1.2)
		applause(to + up * 2, 9, k)
		for _, also in data.Also or {} do
			if also.Op == "ShieldAura" then -- silk wraps the troupe near her
				for _, e in K.near(info.Seat, to, also.Radius or 16) do
					K.wear(e, 2.4, "AcrTie", {
						k = 0.62,
						bits = { K.motes(SILK_BITS, 7, 0.8, 1) },
						pose = function(t)
							return { yaw = math.pi + 5 * math.max(0, 0.5 - t), sy = 1.1 }
						end,
					})
				end
			end
		end
	end)
end

-- 3. Hat Trick: a top hat grows at her feet; two hats fly out of it and shut a die each -------------------------------------------------------------

local function hatSpot(info, rig)
	return (K.stance(rig, floor(info.Position)) * CFrame.new(0, 0, -5.2 * K.tall(rig))).Position
end

local function hatWindup(info, _, rig, seconds)
	return scene(seconds + 0.45, function(s)
		local k, spot = K.tall(rig), hatSpot(info, rig)
		local hat, stars = s:prop("AcrTopHat"), s:orbit("AcrStar", 5)
		s:emit({ K.motes(SILK_BITS, 20, 1.1) }, spot + up * 5)
		return function(t, u)
			local grown = back(math.clamp((t - 0.1) / 0.35, 0, 1))
			local shake = if still() then 0 else 0.05 * math.sin(t * 38) * snap((u - 0.5) * 2)
			local over = snap((t - seconds) / 0.4) -- squashed by the pull, then gone
			hat(K.view(spot), {
				s = 0.62 * k * math.max(grown, 0.01),
				sy = 1 + 0.35 * math.sin(math.pi * over),
				roll = shake,
				yaw = 2 * (1 - grown),
			}, (1 - over) * 4)
			stars(
				CFrame.new(spot + up * (4.6 + 2 * u) * k) * CFrame.Angles(0.2, 0, 0.12),
				(5 - 2.6 * u) * k,
				if still() then 0 else 3 * t + 5 * t * t,
				{ s = 0.55 * k },
				(1 - over) * t * 5
			)
		end
	end)
end

local function hatCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local from, FLIGHT = hatSpot(info, rig) + up * 4.5 * k, 0.42
	applause(from, 10, k)
	K.wave(floor(from), "RingThick", SILK, 20 * k, 0.45)
	for i, cell in data.Cells or {} do
		local target, wait = cellAt(info, cell), 0.1 * (i - 1)
		scene(wait + FLIGHT, function(s)
			local put = s:prop("AcrHat")
			return function(t)
				local u = math.clamp((t - wait) / FLIGHT, 0, 1)
				put(
					K.view(from:Lerp(target + up * K.DIE_TOP, u) + up * 38 * u * (1 - u)),
					{ yaw = t * 18, roll = 0.4 * math.sin(math.pi * u), s = 0.5 + 0.38 * u },
					if u > 0 then 1 else 0
				)
			end
		end)
		K.hold(
			K.view(target + up * (K.DIE_TOP + 0.05)) * CFrame.Angles(0, 0.3 * (if i % 2 == 0 then 1 else -1), 0),
			"AcrHat",
			data.Seconds or 9,
			{
				k = 0.88,
				delay = wait + FLIGHT - 0.04,
				cell = cell,
				id = data.ObjectId,
				every = 2.6,
				motion = function(u) -- the die under it still tries to get out
					local hop = math.max(0, math.sin(tau * u)) ^ 8
					return { y = 0.45 * hop, roll = 0.12 * hop * math.sin(u * 60) }
				end,
			}
		)
		after((wait + FLIGHT) / Clock.Mult(), function()
			K.feel("Shake", 0.16)
			K.wave(target, "RingThin", SILK, 13, 0.4)
			K.fling(target + up * K.DIE_TOP, { "AcrStar", "AcrShard" }, 6, 9, 11, 0.42)
			K.play({ K.embers(12, 18, 1, SILK_BITS), K.dust(3, 3) }, target + up * K.DIE_TOP)
		end)
	end
end

-- 4. Grand Finale: the curtain opens on her three poses under the light; with the bow the light falls on four dice and ties them up ---------------------

local function finaleWindup(info, _, rig, seconds)
	return scene(seconds + 0.75, function(s)
		local k, stage = K.tall(rig), curtain(s)
		local light, stars = s:prop("AcrSpot"), s:orbit("AcrStar", 6)
		s:emit({ K.motes(SILK_BITS, 14, 1.1), K.motes(GOLD_BITS, 8, 0.9) }, floor(info.Position) + up * 2)
		return function(t, u)
			local pos = floor(info.Position)
			local fall = snap((t - seconds - 0.2) / 0.5)
			stage(
				pos,
				k,
				snap((t - 0.45) / 0.6),
				back(math.min(t / 0.45, 1)) - 1.2 * fall,
				math.min(t * 5, (1 - fall) * 5)
			)
			local beat = if still() then 0 else math.max(0, math.sin(t * 5)) ^ 3
			light(
				K.view(pos),
				{ s = 1.35 * k, sx = 0.95 + 0.06 * beat, sz = 0.95 + 0.06 * beat },
				0.26 * snap((t - 0.5) / 0.3) * (1 - fall)
			)
			stars(
				CFrame.new(pos + up * (7 + 3 * u) * k) * CFrame.Angles(0.24, 0, 0.1),
				(9.5 - 2.5 * u) * k,
				if still() then 0 else 0.8 * t + 0.55 * t * t,
				{ s = 0.8 * k * (0.5 + 0.5 * u), y = 0.6 * math.sin(t * 3) },
				math.min((t - 0.6) * 4, (1 - fall) * 4)
			)
		end
	end)
end

local function finaleCast(info, rig)
	local data, k = info.Info or {}, K.tall(rig)
	local pos = floor(info.Position)
	K.wave(pos, "RingThick", SILK, 38 * k, 0.6)
	K.wave(pos, "RingThin", GOLD, 46 * k, 0.7, 0.1)
	applause(pos + up * 5, 18, 1.2 * k)
	for _, also in K.each("GrandFinale", data) do
		if also.Op == "Slow" then
			for i, cell in also.Cells or {} do
				local target, wait = cellAt(info, cell), 0.08 + 0.09 * i
				prop( -- the light finds it
					CFrame.new(target),
					"AcrSpot",
					keys({
						{ 0, { s = 1, sx = 0.1, sz = 0.1, a = 0 } },
						{ 0.12, { sx = 0.95, sz = 0.95, a = 0.42 }, "out" },
						{ 0.7, { a = 0.34 } },
						{ 1, { sx = 0.5, sz = 0.5, a = 0 }, "in" },
					}),
					1.6,
					{ delay = wait, k = 1.02 }
				)
				K.hold(K.view(target) * CFrame.Angles(0, 0.25 * (i % 3 - 1), 0), "AcrTie", also.Seconds or 6, {
					k = 0.92,
					delay = wait + 0.18,
					cell = cell,
					every = 1.8,
					motion = function(u)
						local pull = math.max(0, math.sin(tau * u)) ^ 4
						return { sx = 1 - 0.05 * pull, sz = 1 - 0.05 * pull, sy = 1 + 0.08 * pull }
					end,
				})
				after((wait + 0.2) / Clock.Mult(), function()
					K.feel("Shake", 0.12)
					K.wave(target, "RingThin", SILK, 13, 0.4)
					K.fling(target + up * 2, { "AcrStar", "AcrCurl" }, 5, 9, 12, 0.4)
					K.play({ K.embers(12, 18, 1, SILK_BITS) }, target + up * 2)
				end)
			end
		elseif also.Op == "Haste" then
			for i, e in K.near(info.Seat, pos, also.Radius or 60) do
				K.wear(e, also.Seconds or 5, "AcrStar", {
					k = 0.5,
					y = 5.4,
					bits = if i <= 6 then { K.motes(GOLD_BITS, 5, 0.7, 0.9) } else nil,
					pose = function(t)
						return { yaw = t * 5 + i, y = 0.3 * math.sin(t * 6) }
					end,
				})
			end
		end
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Her ribbon turns slowly round her with a few stars; hoops join it at the second phase, the great bow on her back at the third.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(SILK_BITS, 3 + 3 * phase, 0.9) }, Vector3.zero, host)
		local silk, stars = s:prop("AcrRibbon"), s:orbit("AcrStar", 2 + phase)
		local curls = if phase >= 2 then s:orbit("AcrCurl", 2 + phase) else nil
		local bow = if phase == 3 then s:prop("AcrBow") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position) -- not e.part: the vault slides the model
			host.CFrame = CFrame.new(pos + up * 2)
			silk(CFrame.new(pos + up * (0.6 + 0.3 * math.sin(time * 1.3)) * k), {
				s = (0.82 + 0.05 * phase) * k,
				sy = 0.62 + 0.05 * math.sin(time * 1.7),
				yaw = -time * (0.9 + 0.3 * phase),
			}, t * 3)
			stars(
				CFrame.new(pos + up * (8 + 0.4 * math.sin(time * 1.5)) * k) * CFrame.Angles(0.2, 0, -0.12),
				6.8 * k,
				time * 0.8,
				{ s = 0.55 * k, yaw = time * 1.5, y = 0.5 * math.sin(time * 2.1) },
				t * 3
			)
			if curls then
				curls(
					CFrame.new(pos + up * 4.5 * k) * CFrame.Angles(-0.15, 0, 0.12),
					7.6 * k,
					time * 1.1,
					{ s = 0.7 * k, roll = math.sin(time * 2) * 0.4 },
					t * 3
				)
			end
			if bow then
				local chest = RigJoint.Position(rig, "Chest") or pos + up * 7 * k
				bow(
					K.view(chest + (up * 0.8 - Vector3.zAxis * 1.9) * k),
					{ s = (0.62 + 0.015 * math.sin(time * 3)) * k * back(math.min(t / 0.6, 1)) },
					t * 3
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(2.6, function(s) -- a stage, a curtain that opens on her, a light from above
		local stage, floorboard, light = curtain(s), s:prop("AcrStage"), s:prop("AcrSpot")
		return function(t)
			local rise, fold = back(math.min(t / 0.32, 1)), snap((t - 2.05) / 0.5)
			floorboard(
				K.view(pos),
				{ s = 0.92 * k * math.max(rise, 0.01), y = -1.6 * fold * k },
				math.min(t * 8, (1 - fold) * 6)
			)
			stage(pos, k, snap((t - 0.3) / 0.5), rise - 1.2 * fold, math.min(t * 6, (1 - fold) * 5))
			light(K.view(pos), { s = 1.4 * k }, 0.28 * snap((t - 0.3) / 0.3) * (1 - fold))
		end
	end, true)
	after(0.36, function()
		K.wave(pos, "RingThick", SILK, 28 * k, 0.55)
		applause(pos + up * 2, 10, k)
	end)
	after(1.15, function() -- the curtsey
		K.fling(pos + up * 9, "AcrStar", 9, 13, 13, 0.6 * k, nil, 1.3)
		K.play({ K.embers(18, 24, 1.1, GOLD_BITS), K.glow(SILK, 18, 0.5) }, pos + up * 8)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.6, function(s) -- the great bow ties itself behind her between two hoops
		local bow, hoops, silk = s:prop("AcrBow"), { s:prop("AcrHoop"), s:prop("AcrHoop") }, s:prop("AcrRibbon")
		return function(t, u)
			local open, shown = back(math.min(t / 0.42, 1)), (1 - u) * 5
			bow(
				K.view(pos + (up * 10.5 - Vector3.zAxis * 3) * k),
				{ s = (0.95 + 0.1 * phase) * k * math.max(open, 0.01), sx = 0.4 + 0.6 * open },
				shown
			)
			for i, put in hoops do
				local side = if i == 1 then 1 else -1
				put(
					K.view(pos + Vector3.new(side * (2 + 5 * open), 0, -4.5) * k),
					{ s = 1.15 * k * math.max(open, 0.01), yaw = -side * 0.45 },
					shown
				)
			end
			silk(CFrame.new(pos), { s = (0.8 + 0.7 * snap(u)) * k, yaw = -7 * snap(u) }, shown)
		end
	end, true)
	applause(pos + up * 7, 15, k)
	K.wave(pos, "RingThick", SILK, 34 * k, 0.6)
	K.wave(pos, "RingThin", GOLD, 42 * k, 0.7, 0.08)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(SILK, 16, 0.6), K.embers(16, 22, 1.1, SILK_BITS) }, pos + up * 8)
	prop(
		CFrame.new(pos),
		"AcrRibbon",
		keys({ { 0, { s = 0.9 } }, { 1, { s = 1.7, sy = 0.25, yaw = -4 }, "out" } }, 0.02, 0.5),
		1.1,
		{ k = k, real = true }
	)
	after(1.1, function() -- she sinks into her skirt; a hat, stars and silk come down round her
		scene(2, function(s)
			local hat = s:prop("AcrHat")
			return function(t, u)
				local fall = math.min(t / 1.1, 1)
				hat(
					K.view(pos + Vector3.new(4.5 * math.sin(fall * 4), 13 * (1 - fall) + 1.1, 4 * fall) * k),
					{ s = 0.95 * k, yaw = 1.4 * t, roll = 0.35 * math.cos(fall * 8) * (1 - fall) },
					(1 - u) * 5
				)
			end
		end)
		K.fling(pos + up * 3, { "AcrCurl", "AcrStar", "AcrShard" }, 24, 16, 19, 0.85 * k, nil, 1.6)
		K.crater(pos, 15 * k, 3, SILK, 1.6)
		K.wave(pos, "RingThick", SILK, 34 * k, 0.6)
		K.play(
			{ K.embers(34, 34, 1.4, SILK_BITS), K.embers(18, 26, 1.1, GOLD_BITS), K.dust(8, 7), K.glow(SILK, 24, 0.7) },
			pos + up * 3
		)
	end)
end

return K.Module({
	Windup = {
		CrimsonPirouette = pirouetteWindup,
		TrapezeVault = vaultWindup,
		HatTrick = hatWindup,
		GrandFinale = finaleWindup,
	},
	Cast = { CrimsonPirouette = pirouetteCast, TrapezeVault = vaultCast, HatTrick = hatCast, GrandFinale = finaleCast },
	Fade = { TrapezeVault = 0.45, HatTrick = 0.42, GrandFinale = 0.7 },
	Ahead = 5, -- the server's spot is inside a boss this size
	Top = { PhantomHat = 6, HexBrooch = 4.4 },
	Looks = {
		PhantomHat = K.stand("AcrTopHat", {
			k = 0.7,
			every = 1.6,
			motion = function(u)
				local hop = math.max(0, math.sin(tau * u)) ^ 6
				return { sy = 1 + 0.12 * hop, sx = 1 - 0.05 * hop, sz = 1 - 0.05 * hop, roll = 0.05 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(SILK_BITS, 9, 1) }, foot + up * 5)
				local stars = s:orbit("AcrStar", 3)
				return function(t)
					stars(
						CFrame.new(foot + up * 7.4),
						3.6,
						if still() then 0 else t * 1.7,
						{ s = 0.5, y = 0.5 * math.sin(t * 2.4) },
						t * 3
					)
				end
			end,
		}),
		HexBrooch = K.stand(
			"AcrRosette",
			{ k = 0.95, every = 3, motion = hover({ y = 5 }, { turn = 0.35, bob = 0.3 }) }
		),
	},
	Shards = {
		PhantomHat = { "AcrStar", WHITE, 0.7 },
		HexBrooch = { "AcrStar", GOLD, 0.7 },
	},
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.5, [3] = 0.76 },
	Phase = phaseUp,
	Death = death,
})
