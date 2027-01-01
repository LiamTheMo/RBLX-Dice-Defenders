-- Bull of Heaven (RB7, raid "Walls of Uruk", kit HeavenBull): hooves out of the night sky, falling stars, golden chains. Props: tools/dice_props/TAU.py;
-- the picture they follow: Assets/Models/Dice/_overhaul_v3/uruk/RB7_HeavenBull.png.
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local STAR, GOLD, PALE = hex("48DDF4"), hex("FFC24A"), hex("E6FCFF")
local K = require(script.Parent.BossFxKit)(
	"HeavenBullFx",
	{ pale = PALE, main = STAR, deep = hex("22418A"), rock = hex("485163") }
)
local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
local back = Motion.back
local up, tau = Vector3.yAxis, math.pi * 2

local BITS = { { 0, PALE }, { 0.4, STAR }, { 1, hex("22418A") } }
local GILT = { { 0, hex("FFF4CF") }, { 0.4, GOLD }, { 1, hex("9A5E0C") } }
local SCRAPS = { "TauShard", "TauRock", "TauGold" }

local function strike(target, k)
	K.feel("Shake", 0.14)
	K.wave(target, "RingThin", STAR, 14 * k, 0.35)
	K.fling(target + up, SCRAPS, 7, 11, 14, 0.7 * k)
	K.play({ K.embers(14, 24, 1, BITS), K.dust(5, 4) }, target + up * 2)
end

local function splash(target, k)
	K.prop(
		K.view(target),
		"TauBurst",
		Motion.keys({
			{ 0, { s = 0.3 * k } },
			{ 0.16, { s = 0.95 * k }, "back" },
			{ 0.65, { s = 0.9 * k } },
			{ 1, { s = 0.7 * k, y = -4 }, "in" },
		}, 0.02, 0.92),
		0.9
	)
end

-- His own stars turn round him while he charges: step(position, k, u, time, shown).
local function heaven(s)
	local ring, path = s:prop("TauRing"), s:prop("TauOrbit")
	return function(pos, k, u, time, shown)
		ring(CFrame.new(pos + up * 0.1), { s = (0.6 + 0.4 * snap(u)) * k, yaw = -time * 2 }, u * 5 * (shown or 1))
		path(
			CFrame.new(pos),
			{ s = 0.95 * k, sy = math.max(snap(u * 1.2), 0.01), yaw = time * 2.6 },
			(u - 0.15) * 5 * (shown or 1)
		)
	end
end

-- 1. Hoof Quake, his cut: he comes down with both front hooves, and a hoof of night stamps down a column die by die ----------------------------------------------

local function hoofWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, sky = K.tall(rig), heaven(s)
		s:emit({ K.motes(BITS, 18, 1) }, floor(info.Position) + up * 6)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			sky(pos, k, u, time)
		end
	end)
end

local function hoofCast(info, rig)
	local FALL = 0.11
	local pos, k = floor(info.Position), K.tall(rig)
	K.crater(pos, 28 * k, 9, STAR, 1.6)
	K.wave(pos, "RingThick", STAR, 40 * k, 0.5)
	local before = pos
	for i, cell in (info.Info or {}).Cells or {} do
		local at, wait = K.cell(info, cell), 0.1 * (i - 1)
		local top, from = at + up * K.DIE_TOP, before
		before = at
		scene(wait + 1.5, function(s)
			local hoof, print, line = s:prop("TauHoof"), s:prop("TauPrint"), s:ribbon("SoftGlow", STAR)
			return function(t)
				local u = t - wait
				local fall, gone = math.clamp(u / FALL, 0, 1), snap((u - 0.3) / 0.35)
				hoof(
					K.view(top + up * (28 * (1 - fall ^ 2) + 24 * gone)),
					{ s = 0.72, roll = if i % 2 == 0 then 0.06 else -0.06 },
					if u < 0 then 0 else (1 - gone) * 5
				)
				local sunk = snap((u - 1.1) / 0.4)
				print(
					CFrame.new(at + up * (0.05 - 1.2 * sunk)),
					{ s = 0.95 * math.max(back(math.clamp((u - FALL) / 0.14, 0, 1)), 0.01) },
					if u < FALL then 0 else (1.5 - u) * 6
				)
				line(from + up * 0.4, at + up * 0.4, 0, 3, 3, if u < FALL then 0 else (1.3 - u) * 1.4)
			end
		end)
		K.later(wait + FALL, function()
			strike(at, 1.2)
			splash(at, 0.95)
			K.crater(at, 14, 4, STAR, 1.2)
		end)
	end
end

-- 2. Star Fall: he throws the sky off his horns; a star comes down on each die and hangs over it --------------------------------------------------------------

local function starWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, sky, stars = K.tall(rig), heaven(s), s:orbit("TauStar", 4)
		s:emit({ K.motes(BITS, 24, 1.1) }, floor(info.Position) + up * 8)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			sky(pos, k, u, time)
			stars(
				CFrame.new(K.headOf(rig, pos) + up * 3 * k),
				(7 - 4 * snap(u)) * k,
				time * 3.2,
				{ s = 0.5 * k * math.max(snap(u * 2), 0.01), roll = time * 3 },
				u * 5
			)
		end
	end)
end

local function starCast(info, rig)
	local data = info.Info or {}
	local from = K.headOf(rig, floor(info.Position)) + up * 4
	K.wave(floor(info.Position), "RingThick", STAR, 34 * K.tall(rig), 0.5)
	K.play({ K.embers(24, 34, 1.2, BITS), K.glow(STAR, 22, 0.5) }, from)
	for i, cell in data.Cells or {} do
		local foot, RISE, wait = K.cell(info, cell), 0.2, 0.06 * (i - 1)
		local top = foot + up * (K.DIE_TOP + 1.9)
		local high = top + Vector3.new(6, 40, -14)
		scene(wait + RISE + 0.17, function(s)
			local star, tail = s:prop("TauStar"), s:ribbon("SoftGlow", STAR)
			return function(t)
				local u = t - wait
				local fall = math.clamp((u - RISE) / 0.17, 0, 1)
				local at = if u < RISE then from:Lerp(high, snap(u / RISE)) else high:Lerp(top, fall ^ 1.6)
				star(K.view(at), { s = 0.95, roll = t * 14 }, if u < 0 then 0 else 1)
				tail(at + (if u < RISE then from - high else high - top) * 0.28, at, 0, 0.2, 5, if u < 0 then 0 else 1)
			end
		end)
		K.held(data.Seconds or 5, wait + RISE + 0.17, cell, data.ObjectId, function(s)
			local star, shards = s:prop("TauStar"), s:orbit("TauShard", 4)
			return function(t, grown, left)
				local time = if still() then 0 else t
				star(
					K.view(top + up * (0.4 + 0.25 * math.sin(time * 3))),
					{ s = 0.8 * math.max(back(grown) * left, 0.01), roll = 0.35 * math.sin(time * 1.3) },
					grown * 4
				)
				shards(
					CFrame.new(foot + up * 2.4),
					3.5,
					-time * 1.6,
					{ s = 0.6 * math.max(grown * left, 0.01), yaw = time * 3 },
					grown * 4
				)
			end
		end)
		K.later(wait + RISE + 0.17, function()
			strike(foot, 0.9)
			splash(foot, 0.8)
			K.play({ K.glow(STAR, 12) }, top)
		end)
	end
end

-- 3. Heaven Chain: he cracks the chain of the sky; a golden spear holds dice on its chains until somebody breaks it ------------------------------------------------

local function chainWindup(info, _, rig, seconds)
	return scene(seconds + 0.06, function(s)
		local k, sky, loops = K.tall(rig), heaven(s), { s:prop("TauShackle"), s:prop("TauShackle") }
		s:emit({ K.motes(GILT, 22, 1.1) }, floor(info.Position) + up * 5)
		return function(t, u)
			local pos, time = floor(info.Position), if still() then 0 else t
			sky(pos, k, u, time)
			for i, put in loops do
				put(CFrame.new(pos + up * (4 + 3.6 * i) * k) * CFrame.Angles(0.24 * math.sin(time * 4 + i), 0, 0.2), {
					s = (2.5 - 0.35 * i) * k * math.max(snap(u * 1.6), 0.01),
					yaw = time * (if i == 1 then 4 else -5),
				}, u * 5)
			end
		end
	end)
end

local caught = {} -- boss -> the dice his chains hold, for the spear they run from

local function chainCast(info, rig)
	local data = info.Info or {}
	caught[info.Id] = {}
	local pos, k = floor(info.Position), K.tall(rig)
	local from = K.headOf(rig, pos)
	K.wave(pos, "RingThick", GOLD, 38 * k, 0.5)
	K.play({ K.embers(26, 32, 1.3, GILT), K.glow(GOLD, 24, 0.6) }, pos + up * 6)
	for i, cell in data.Cells or {} do
		local foot, wait = K.cell(info, cell), 0.07 * (i - 1)
		table.insert(caught[info.Id], foot)
		scene(wait + 0.4, function(s) -- the lash that reaches the die
			local lash = s:ribbon("SoftGlow", GOLD)
			return function(t)
				local u = math.clamp((t - wait) / 0.4, 0, 1)
				lash(from, foot + up * 3, 0.5, 1, 4 * (1 - u), if u > 0 then (1 - u) * 1.4 else 0)
			end
		end)
		K.held(data.Seconds or 9, wait, cell, data.ObjectId, function(s)
			local low, high = s:prop("TauShackle"), s:prop("TauShackle")
			return function(t, grown, left)
				local time = if still() then 0 else t
				local drop = 9 * (1 - grown ^ 2) + 8 * (1 - left)
				local tug = 0.05 * math.sin(time * 31) * math.max(0, 1 - time / 0.6)
				low(CFrame.new(foot + up * (0.4 + drop)), { s = 0.92, yaw = 0.3 + tug }, grown * 5 * left)
				high(
					CFrame.new(foot + up * (2.5 + drop)),
					{ s = 0.88, yaw = -0.4 - tug, roll = 0.09 },
					grown * 5 * left
				)
			end
		end)
		K.later(wait + 0.26, function()
			strike(foot, 0.85)
		end)
	end
end

-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

-- Three stars run on a line of light round him; from the second phase on light jumps from horn to horn, at the third his stars wind up round him.
local function aura(e, phase)
	local rig = e.rig
	return scene(math.huge, function(s)
		local k, host = K.tall(rig), K.hidden()
		table.insert(s.hosts, host)
		s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
		local ring = s:prop("TauRing")
		local crown = if phase >= 2 then s:prop("TauCrown") else nil
		local path = if phase >= 3 then s:prop("TauOrbit") else nil
		return function(t)
			local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
			host.CFrame = CFrame.new(pos + up)
			local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
			ring(CFrame.new(pos + up * 0.1), { s = 1.05 * k * grown, yaw = time * 0.8 }, 1)
			if crown then
				local jump = 0.12 * math.floor(3 * ((time * 7.3) % 1)) -- it flickers like a spark
				crown(
					K.view(K.headOf(rig, pos) + up * 1.6 * k),
					{ s = 0.95 * k * grown, sy = 0.9 + jump, sx = 1.04 - 0.3 * jump },
					1
				)
			end
			if path then
				path(CFrame.new(pos), { s = 1.05 * k * grown, yaw = time * 0.9, y = 0.4 * math.sin(time * 1.2) }, 1)
			end
		end
	end)
end

local function entrance(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.9, function(s) -- the door of heaven stands open behind him: a star cut into the night
		local gate = s:prop("TauGate")
		return function(t)
			local gone = snap((t - 1.35) / 0.5)
			gate(K.view(pos + (up * 0.4 - Vector3.zAxis * 5.5) * k), {
				s = 1.15 * k * math.max(back(math.min(t / 0.16, 1)) * (1 - gone), 0.01),
				roll = 0.05 * math.sin(t * 3) + 1.2 * gone,
			}, 1)
		end
	end, true)
	scene(0.3, function(s) -- he falls out of the sky with a tail of light
		local tail = s:ribbon("SoftGlow", STAR)
		return function(_, u)
			tail(pos + up * (60 - 20 * u) * k, pos + up * (5 + 26 * (1 - u) ^ 2) * k, 0, 1, 9 * k, 1)
		end
	end, true)
	after(0.26, function()
		scene(1.9, function(s) -- the floor breaks under him
			local quake = s:prop("TauQuake")
			return function(t, u)
				quake(
					CFrame.new(pos + up * (0.05 - 4 * snap((u - 0.7) / 0.3)) * k),
					{ s = (0.4 + 0.7 * back(math.min(t / 0.2, 1))) * k },
					1
				)
			end
		end, true)
		K.crater(pos, 32 * k, 10, STAR, 2)
		K.fling(pos + up, { "TauRock", "TauCrystal", "TauRock" }, 20, 19, 17, 1.1 * k)
		K.wave(pos, "RingThick", STAR, 46 * k, 0.6)
		K.wave(pos, "RingThin", GOLD, 58 * k, 0.75, 0.08)
		K.play({ K.embers(38, 38, 1.5, BITS), K.glow(STAR, 32, 0.7), K.dust(13, 10) }, pos + up * 4)
	end)
end

local function phaseUp(e, phase)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	scene(1.7, function(s) -- his stars rush out on their path; at the third the floor breaks under his hooves
		local path, stars = s:prop("TauOrbit"), s:orbit("TauStar", 3 + phase)
		local quake = if phase >= 3 then s:prop("TauQuake") else nil
		return function(t, u)
			path(CFrame.new(pos), { s = (0.7 + 0.9 * snap(u * 1.6)) * k, yaw = t * 5 }, (1 - u) * 4)
			local fall = math.clamp(t / 0.35, 0, 1) ^ 2
			stars(
				CFrame.new(pos + up * (2.8 + 22 * (1 - fall)) * k),
				(11 + 3 * u) * k,
				t * 1.2,
				{ s = 0.7 * k, roll = t * 4 },
				(1 - u) * 4
			)
			if quake then
				quake(
					CFrame.new(pos + up * (0.05 - 4 * snap((u - 0.65) / 0.35)) * k),
					{ s = (0.4 + 0.85 * back(math.min(t / 0.2, 1))) * k, yaw = 0.4 },
					1
				)
			end
		end
	end, true)
	K.crater(pos, 24 * k, 7, STAR, 1.6)
	K.fling(pos + up * 5, SCRAPS, 20, 18, 18, 1.1 * k)
	K.wave(pos, "RingThick", GOLD, 42 * k, 0.6)
	K.play({ K.embers(36, 38, 1.4, BITS), K.glow(STAR, 28, 0.6) }, pos + up * 6)
end

local function death(e)
	local pos, k = floor(e.part.Position), K.tall(e.rig)
	K.play({ K.glow(STAR, 18, 0.6), K.embers(16, 24, 1.1, BITS) }, pos + up * 7)
	scene(2.6, function(s) -- he breaks into splinters of night sky, and his stars go home
		local groups = { s:orbit("TauCrystal", 9), s:orbit("TauCrystal", 7), s:orbit("TauStar", 4) }
		return function(t)
			for i, put in groups do
				local rise = math.clamp((t - 1.3 - 0.12 * (i - 1)) / 1.15, 0, 1) ^ 1.4
				put(
					CFrame.new(pos + (up * (2.5 + 1.8 * i + 17 * rise) - Vector3.xAxis * 7 * rise) * k),
					(5 + 1.5 * i + 3 * rise) * k,
					i + t * 0.7,
					{
						s = (if i == 3 then 0.6 else 1.25 - 0.3 * i) * k,
						roll = 0.5 * i + t * (1 + i * 0.4),
						yaw = if i == 3 then 0 else t * 2,
					},
					math.min((t - 1.3) * 8, (1 - rise) * 4)
				)
			end
		end
	end, true)
	after(1.35, function()
		K.crater(pos, 26 * k, 9, STAR, 2)
		K.fling(pos + up * 3, { "TauCrystal", "TauShard", "TauCrystal" }, 26, 16, 17, 0.9 * k, nil, 1.6)
		K.wave(pos, "RingThick", STAR, 44 * k, 0.6)
		K.wave(pos, "RingThin", GOLD, 54 * k, 0.75, 0.08)
		K.play({ K.embers(40, 38, 1.5, BITS), K.dust(13, 10), K.glow(STAR, 30, 0.8) }, pos + up * 4)
	end)
end

return K.Module({
	Windup = { HoofQuake = hoofWindup, StarFall = starWindup, HeavenChain = chainWindup },
	Cast = { HoofQuake = hoofCast, StarFall = starCast, HeavenChain = chainCast },
	Top = { HeavenChain = 10 },
	Looks = {
		HeavenChain = K.stand("TauStake", {
			k = 0.84,
			every = 2.6,
			motion = function(u)
				return { roll = 0.02 * math.sin(tau * u) }
			end,
			more = function(s, foot)
				s:emit({ K.motes(GILT, 12, 1) }, foot + up * 8)
				local tip, chains = foot + up * 8.4, {}
				local ground = s:prop("TauShackle")
				return function(t, pulse)
					local time = if still() then 0 else t
					ground(CFrame.new(foot + up * 0.2), { s = 1.1 * pulse, yaw = time * 0.8 }, t * 3)
					for i, die in caught[s.boss] or {} do -- one chain to every die it holds
						local put = chains[i] or s:prop("TauChain")
						chains[i] = put
						local to = die + up * 3.4
						local far, out = (to - tip).Magnitude, snap((t - 0.05 * i) / 0.22)
						local tug = (pulse - 1) * 0.12 * math.sin(t * 60 + i) + 0.012 * math.sin(time * 5 + i)
						put(
							CFrame.lookAt(tip, to) * CFrame.Angles(tug, tug, 0) * CFrame.Angles(-math.pi / 2, 0, 0),
							{ s = 0.85, sy = math.max(out * far / 24, 0.01) / 0.85 },
							t * 6
						)
					end
				end
			end,
		}),
	},
	Shards = { HeavenChain = { { "TauGold", "TauRock", "TauShard" }, WHITE, 1.2 } },
	Aura = aura,
	Entrance = entrance,
	PhaseAt = { [2] = 0.68, [3] = 1.1 },
	Phase = phaseUp,
	Death = death,
})
