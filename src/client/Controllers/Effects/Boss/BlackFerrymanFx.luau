-- Black Ferryman (RB8, raid "The Black Flood", kit BlackFerryman): a black wave along a row, cold lights that drag dice down. Props: tools/dice_props/FER.py.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local SOUL, FOAM = hex("4FE6F6"), hex("E2FBFF")
local K = require(script.Parent.BossFxKit)(
	"BlackFerrymanFx",
	{ pale = FOAM, main = SOUL, deep = hex("0F3A4A"), rock = hex("1E212C") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, FOAM }, { 0.4, SOUL }, { 1, hex("0F3A4A") } }
local SCRAPS = "FerBit"

local function strike(target, k)
	K.feel("Shake", 0.12)
	K.wave(target, "RingThin", SOUL, 14 * k, 0.4)
	K.fling(target + up, SCRAPS, 9, 10, 15, 0.8 * k)
	K.play({ K.embers(14, 20, 1, BITS), K.dust(5, 4) }, target + up * 2)
end

local function splash(target, k)
	K.prop(
		K.view(target),
		"FerSplash",
		Motion.keys({
			{ 0, { s = 0.35 * k, sy = 0.4 } },
			{ 0.2, { s = 0.95 * k, sy = 1.2 }, "back" },
			{ 0.5, { s = 0.98 * k } },
			{ 1, { s = 1.05 * k, sy = 0.2, y = -2 }, "in" },
		}, 0.02, 0.94),
		0.9
	)
end

-- Cold lights drawn up out of the water: step(centre, k, u, time, shown).
local function souls(s, count)
	local lights = s:orbit("FerSoul", count)
	return function(at, k, u, time, shown)
		lights(
			CFrame.new(at),
			(8.4 - 3 * u) * k,
			time * 1.8,
			{ s = 0.55 * k * math.max(snap(u * 2), 0.01), y = 0.9 * math.sin(time * 3), yaw = time },
			u * 4 * (shown or 1)
		)
	end
end

-- 1. Black Wave, his cut: he shoves the whole river; it breaks over a row of dice from end to end --------------------------------------------------------------

local function waveWindup(info, _, rig, seconds)
	return scene(seconds + 0.25, function(s)
		local k, swell, ring, drops = K.tall(rig), s:prop("FerWave"), s:prop("FerWhirl"), s:orbit("FerBit", 8)
		s:emit({ K.motes(BITS, 16, 1) }, floor(info.Position) + up * 4)
		return function(t)
			local u, time = math.min(t / seconds, 1), if still() then 0 else t
			local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.25, 0, 1)
			swell( -- the river stands up behind him
				K.view(pos + (up * (-9 + 9.5 * snap(u) - 9 * gone) - Vector3.zAxis * 5) * k),
				{ s = (1 + 0.55 * snap(u)) * k, sy = 1 + 0.05 * math.sin(time * 7) },
				u * 6
			)
			ring(CFrame.new(pos + up * 0.05), { s = (0.5 + 0.5 * snap(u)) * k, yaw = -time * 3 }, u * 5 * (1 - gone))
			drops(
				CFrame.new(pos + up * (1 + 9 * u) * k),
				(9 - u) * k,
				-time * 1.6,
				{ s = 0.8 * k, y = math.sin(time * 4) },
				u * 4 * (1 - gone)
			)
		end
	end)
end

local function waveCast(info, rig)
	K.wave(floor(info.Position), "RingThick", SOUL, 34 * K.tall(rig), 0.5)
	K.sweep(info, (info.Info or {}).Cells or {}, 0.72, function(s)
		local wave, wake = s:prop("FerWave"), { s:ribbon("SoftGlow", SOUL), s:ribbon("SoftGlow", SOUL) }
		return function(frame, t, shown)
			local time = if still() then 0 else t
			wave(
				frame * CFrame.new(0, -1.6 + 0.3 * math.sin(time * 11), 0),
				{ s = 1.02, sy = 1.05 + 0.06 * math.sin(time * 14) },
				shown
			)
			for i, put in wake do
				local x = 4 * (2 * i - 3)
				put(
					(frame * CFrame.new(x, 0.6, 22)).Position,
					(frame * CFrame.new(x, 0.8, 4)).Position,
					0,
					0.4,
					3,
					shown
				)
			end
		end
	end, function(target, wait)
		K.later(wait, function()
			strike(target, 1.1)
			splash(target, 1)
		end)
	end)
end

-- 2. Drowned Lantern: lights leave his lamp and sink into dice; the black water holds them while the lamp on its post burns ----------------------------------------------

local function lampWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, lights, ring = K.tall(rig), souls(s, 6), s:prop("FerWhirl")
		s:emit({ K.motes(BITS, 22, 1.1) }, floor(info.Position) + up * 7)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			lights(pos + up * (3 + 8 * u) * k, k, u, time)
			ring(CFrame.new(pos + up * 0.05), { s = (0.5 + 0.5 * snap(u)) * k, yaw = -time * 2.4 }, u * 5)
		end
	end)
end

local function lampCast(info, rig)
	local data = info.Info or {}
	local from = K.hand(rig, "R") + up * 3
	K.wave(floor(info.Position), "RingThick", SOUL, 32 * K.tall(rig), 0.5)
	K.play({ K.embers(20, 26, 1.1, BITS), K.glow(SOUL, 20, 0.6) }, from)
	for i, cell in data.Cells or {} do
		local foot, FLIGHT = K.cell(info, cell), 0.3 + 0.06 * i
		local top = foot + up * (K.DIE_TOP + 0.6)
		scene(FLIGHT, function(s)
			local light, tail = s:prop("FerSoul"), s:ribbon("SoftGlow", SOUL)
			return function(t, u)
				local at = from:Lerp(top, u) + up * 22 * u * (1 - u)
				light(K.view(at), { s = 0.8, roll = 0.4 * math.sin(t * 14) }, 1)
				tail(from:Lerp(at, 0.6), at, 0.3, 0.3, 2.2, 0.9)
			end
		end)
		K.held(data.Seconds or 8, FLIGHT, cell, data.ObjectId, function(s)
			local pool, light, beam = s:prop("FerPool"), s:prop("FerSoul"), s:ribbon("SoftGlow", SOUL)
			return function(t, grown, left)
				local time = if still() then 0 else t
				local size = math.max(back(grown) * left, 0.01)
				pool(
					CFrame.new(foot + up * 0.05),
					{ s = 0.98 * size, sy = size * (1 + 0.1 * math.sin(time * 2.4 + i)), yaw = i + 0.3 * time },
					grown * 5
				)
				light(
					K.view(top + up * (0.4 + 0.3 * math.sin(time * 2.6 + i))),
					{ s = 0.8 * size, sy = 1 + 0.08 * math.sin(time * 9 + i), roll = 0.06 * math.sin(time * 3.4) },
					grown * 4
				)
				beam(top + up * 2, top + up * 12, 0, 4, 2.5, grown * left * (0.55 + 0.1 * math.sin(time * 3 + i)))
			end
		end)
		K.later(FLIGHT, function()
			strike(foot, 0.8)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Rings of cold light run over the water under him, two lights keep him company; a whirl from the second phase on, at the third the river winds up round him.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring, lights = s:prop(if phase >= 2 then "FerWhirl" else "FerRipple"), s:orbit("FerSoul", 1 + phase)
		local tower = if phase >= 3 then s:prop("FerTower") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(CFrame.new(pos + up * 0.05), {
				s = (0.95 + 0.04 * math.sin(time * 1.8)) * k * grown,
				yaw = if phase >= 2 then -time * 1.2 else time * 0.4,
			}, 1)
			lights(
				CFrame.new(pos + up * (4.6 + 0.6 * math.sin(time * 1.1)) * k),
				8 * k,
				time * 0.55,
				{ s = 0.5 * k * grown, y = 0.9 * math.sin(time * 1.9), roll = 0.12 * math.sin(time * 3) },
				t * 3
			)
			if tower then
				tower(
					CFrame.new(pos + up * 0.2 * math.sin(time * 1.6)),
					{ s = 0.95 * k * grown, yaw = 0.3 * math.sin(time * 0.6) },
					1
				)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(3, function(s) -- the river rises, his boat rides in on the wave under him and goes under again
		local boat, swell, whirl = s:prop("FerBoat"), s:prop("FerSwell"), s:prop("FerWhirl")
		return function(t)
			local risen, gone = snap((t - 0.15) / 0.9), snap((t - 2.3) / 0.7)
			local rock = math.sin(t * 2.6) * (1 - gone)
			boat(
				K.view(pos + up * (0.6 - 9 * (1 - risen) - 9 * gone + 0.25 * rock) * k),
				{ s = 0.95 * k, roll = 0.09 * rock, yaw = 0.16 },
				1
			)
			swell(
				K.view(pos + (up * (0.1 - 8 * (1 - risen) - 8 * gone) + Vector3.zAxis * 2.2) * k),
				{ s = 0.95 * k, sy = 1 + 0.12 * math.sin(t * 3.4), x = 0.8 * rock * k },
				1
			)
			whirl(CFrame.new(pos + up * 0.05), { s = (0.4 + 0.75 * snap(t / 1)) * k, yaw = -t * 2.4 }, (3 - t) * 2)
		end
	end, true)
	K.wave(pos, "RingThick", SOUL, 30 * k, 0.8)
	K.play({ K.embers(18, 22, 1.1, BITS), K.dust(10, 8) }, pos + up * 2)
	after(1.6, function()
		K.wave(pos, "RingThick", SOUL, 42 * k, 0.6)
		K.fling(pos + up * 2, SCRAPS, 20, 15, 18, 1.1 * k)
		K.play({ K.embers(28, 32, 1.3, BITS), K.glow(SOUL, 26, 0.7) }, pos + up * 6)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(
		1.8,
		function(s) -- his lantern draws an arc of lights over him; at the third his boat lifts him and the river stands up
			local lamps, whirl = s:prop("FerLamps"), s:prop("FerWhirl")
			local boat = if phase >= 3 then s:prop("FerBoat") else nil
			return function(t, u)
				local risen, gone = back(math.clamp(t / 0.35, 0, 1)), snap((u - 0.65) / 0.35)
				lamps(
					K.view(pos + up * 7.4 * k),
					{ s = (0.95 + 0.25 * gone) * k * math.max(risen, 0.01), roll = 2.2 * (1 - snap(t / 0.5)) - 0.2 * t },
					(1 - gone) * 4
				)
				whirl(CFrame.new(pos + up * 0.1), { s = (0.6 + 0.75 * snap(u * 1.5)) * k, yaw = -t * 6 }, (1 - u) * 4)
				if boat then
					boat(
						K.view(pos + up * (0.5 - 7 * (1 - risen) - 8 * gone) * k),
						{ s = 0.95 * k, roll = 0.1 * math.sin(t * 4), yaw = 0.16 },
						1
					)
				end
			end
		end,
		true
	)
	K.crater(pos, 20 * k, 5, SOUL, 1.5)
	K.fling(pos + up * 5, SCRAPS, 22, 16, 18, 1.1 * k)
	K.wave(pos, "RingThick", SOUL, 40 * k, 0.6)
	K.play({ K.embers(34, 34, 1.4, BITS), K.glow(SOUL, 26, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(SOUL, 16, 0.6), K.embers(16, 20, 1.1, BITS) }, pos + up * 7)
	scene(3.1, function(s) -- the water closes over him; his boat in two, his hat and his lantern float on it
		local whirl, lights, wreck = s:prop("FerWhirl"), s:orbit("FerSoul", 7), s:prop("FerWreck")
		return function(t)
			local over = back(math.clamp((t - 1.55) / 0.45, 0, 1))
			whirl(
				CFrame.new(pos + up * 0.05),
				{ s = (1.25 - 0.5 * snap((t - 0.6) / 1)) * k, yaw = -t * (2 + 3 * t) },
				math.min(t * 4, (1.8 - t) * 4)
			)
			wreck(
				K.view(pos + (up * (-6 * (1 - over) + 0.15 * math.sin(t * 2.5)) + Vector3.zAxis) * k),
				{ s = 0.95 * k, yaw = 0.05 * math.sin(t * 1.4) },
				(t - 1.52) * 8 * math.min((3.1 - t) * 4, 1)
			)
			local u = t / 3.1
			lights( -- the ones he carried go free
				CFrame.new(pos + up * (4 + 24 * u ^ 1.5) * k),
				(4 + 6 * u) * k,
				t * 1.4,
				{ s = 0.7 * k, y = math.sin(t * 3) },
				(1 - u) * 4
			)
		end
	end, true)
	after(1.6, function()
		K.prop(
			K.view(pos),
			"FerSplash",
			Motion.keys(
				{ { 0, { s = 0.6 } }, { 0.2, { s = 2 }, "back" }, { 1, { s = 2.3, sy = 0.2, y = -2 }, "in" } },
				0.02,
				0.9
			),
			1.1,
			{ k = k, real = true }
		)
		K.fling(pos + up * 2, SCRAPS, 28, 14, 21, 1.2 * k, nil, 1.6)
		K.wave(pos, "RingThick", SOUL, 40 * k, 0.6)
		K.play({ K.embers(36, 34, 1.4, BITS), K.dust(12, 9), K.glow(FOAM, 26, 0.8) }, pos + up * 3)
	end)
end

return K.Module({
	Windup = { BlackWave = waveWindup, DrownedLantern = lampWindup },
	Cast = { BlackWave = waveCast, DrownedLantern = lampCast },
	Fade = { BlackWave = 0.25 },
	Top = { DrownedLantern = 9 },
	Looks = {
		DrownedLantern = K.stand("FerPost", {
			k = 0.9,
			every = 3.2,
			motion = function(u) -- it sways with the water
				return { roll = 0.045 * math.sin(tau * u), y = 0.15 * math.sin(tau * 2 * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(BITS, 12, 1) }, foot + up * 7)
				local lights = s:orbit("FerSoul", 4)
				return function(t)
					local time = if still() then 0 else t
					lights(
						CFrame.new(foot + up * (6 + 0.4 * math.sin(time * 2))),
						4.4,
						-time * 1.2,
						{ s = 0.55, y = 0.6 * math.sin(time * 3) },
						t * 3
					)
				end
			end,
		}),
	},
	Shards = { DrownedLantern = { { "FerBit", "FerSoul" }, WHITE, 1 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.64, [3] = 0.64 },
	Phase = phaseUp,
	Death = death,
})
