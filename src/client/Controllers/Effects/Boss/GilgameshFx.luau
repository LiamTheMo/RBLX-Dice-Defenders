-- King Gilga (RB10, Odyssey "Walls of Uruk", kit Gilgamesh): the golden king behind die S08. One great ripple of light stands behind him, more open with every
-- phase: chains come out of them and clamp a row down, a fan of weapons rains down a column; the door of his treasury stands on the road and cages close round
-- dice until somebody breaks it. Mockup: _overhaul_v3/uruk/RB10_Gilgamesh.png. Props: tools/dice_props/S08.py, GIL.py (the die's own).
-- His clips carry the camera feel of his own blows; only what lands later on the board shakes here.
local Effects = script.Parent.Parent
local Motion = require(Effects.Dice.PropMotion)

local hex = Color3.fromHex
local LIVING = {
	name = "GilgameshFx",
	gold = hex("FFC02E"),
	second = hex("E0303C"),
	pale = hex("FFF1CC"),
	deep = hex("8E1020"),
	rock = hex("B8842A"),
	last = hex("A01428"),
}

-- The drowned figure of "The Black Flood" (Effects/Boss/GilgameshDrownedFx) is built from the same scenes: theme = colours, names = its own ability of each
-- of these, soak(K, target, size) = what a blow leaves on the board, pour(K, scene, foot) -> step(t, pulse) = what runs out of its breakable object.
local function build(theme)
	local names = theme.names or {}
	local function id(ability)
		return names[ability] or ability
	end
	local WHITE = Color3.new(1, 1, 1)
	local GOLD, SECOND, PALE = theme.gold, theme.second, theme.pale
	local K = require(script.Parent.BossFxKit)(
		theme.name,
		{ pale = PALE, main = GOLD, deep = theme.deep, rock = theme.rock, texture = theme.texture }
	)
	local snap, floor, after, scene, still = K.snap, K.floor, K.after, K.scene, K.still
	local back = Motion.back
	local up, tau = Vector3.yAxis, math.pi * 2

	local BITS = { { 0, PALE }, { 0.4, GOLD }, { 1, theme.last } }

	local function strike(target, k)
		K.feel("Shake", 0.14)
		K.wave(target, "RingThin", GOLD, 14 * k, 0.35)
		K.fling(target + up, "GilCoin", 6, 11, 14, 0.5 * k)
		K.play({ K.embers(12, 22, 1, BITS), K.dust(7, 5) }, target + up * 2)
		if theme.soak then
			theme.soak(K, target, k)
		end
	end

	-- His seal turns under him and gold circles him while he charges: step(position, k, u, time, shown).
	local function riches(s, count)
		local seal, coins = s:prop("GilSeal"), s:orbit("GilCoin", count)
		return function(pos, k, u, time, shown)
			local seen = shown or 1
			seal(CFrame.new(pos + up * 0.2), { s = (0.7 + 0.9 * snap(u)) * k, yaw = time * 0.8 }, u * 5 * seen)
			coins(
				CFrame.new(pos + up * (1 + 8 * snap(u)) * k),
				(9.5 - 2 * u) * k,
				time * 1.7,
				{ s = 0.8 * k * math.max(snap(u * 2), 0.01), y = 0.7 * math.sin(time * 3), roll = time * 4, lean = 1 },
				u * 5 * seen
			)
		end
	end

	-- His treasury: ripples in the air behind him, a weapon or a chain in each -----------------------------------------------------------------------------

	local SPOTS = { -- a fan over him: across, up, behind him; the first ones open first
		{ -5, 13.4, -3 },
		{ 5, 13.4, -3 },
		{ -9.6, 11, -2.6 },
		{ 9.6, 11, -2.6 },
		{ 0, 14.6, -3.2 },
		{ -13, 7, -2 },
		{ 13, 7, -2 },
	}
	local ARMS =
		{ { "GilSpear", 8.2 }, { "GilSword", 6 }, { "GilAxe", 6.4 }, { "GilTrident", 8.6 }, { "GilGlaive", 8.7 } } -- prop, length
	local CHAIN = { { "GilChain", 10.1 } }
	local TIP = CFrame.Angles(-math.pi / 2, 0, 0) -- they are modelled upright: point first along the look vector

	local function spot(pos, k, n)
		local d = SPOTS[n]
		return K.view(pos + Vector3.new(d[1], d[2], d[3]) * k) * CFrame.Angles(-0.5, 0, 0)
	end

	-- How many ripples there are, and put(position, n, size 0..1, how far its weapon looks out 0..1, visibility).
	local function treasury(s, k, count, arms)
		local ripples = {}
		for n = 1, if K.low() then math.min(count, 3) else count do
			local arm = arms[(n - 1) % #arms + 1]
			ripples[n] = { s:prop("GilRipple", true), s:prop(arm[1]), arm[2] * 0.6 * k }
		end
		return #ripples,
			function(pos, n, size, out, shown, time)
				local at, r = spot(pos, k, n), ripples[n]
				local turn = (time or 0) * (if n % 2 == 0 then 0.5 else -0.5)
				r[1](at * CFrame.Angles(0, 0, turn), { s = 0.78 * k * math.max(size, 0.01) }, shown)
				r[2](
					at * CFrame.new(0, 0, r[3] * (0.5 - 0.62 * out)) * TIP,
					{ s = 0.6 * k },
					if out < 0.12 then 0 else math.min(shown, (out - 0.12) * 8)
				)
			end
	end

	-- While he calls something out of them, the ripples of his standing look step aside: [rig] = until when.
	local called = setmetatable({}, { __mode = "k" })

	-- 1. Golden Chains (id Rampart), his cut: he brings the axe down; over every die of a row a ripple opens and a chain nails it down ----------------------------

	local function chainWindup(info, _, rig, seconds)
		return scene(seconds + 0.12, function(s)
			local k, rich = K.tall(rig), riches(s, 8)
			local count, put = treasury(s, k, 5, CHAIN)
			s:emit({ K.motes(BITS, 16, 1) }, floor(info.Position) + up * 5)
			return function(t)
				local u, time = math.min(t / seconds, 1), if still() then 0 else t
				local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.12, 0, 1)
				called[rig] = os.clock() + 0.1
				rich(pos, k, u, time, 1 - gone)
				for n = 1, count do -- one more with every breath, and the chains look for something to hold
					local grown = back(math.clamp((u - 0.13 * (n - 1)) / 0.2, 0, 1))
					local out = snap(math.clamp((u - 0.2 - 0.13 * (n - 1)) / 0.3, 0, 1))
					put(
						pos,
						n,
						grown * (1 - gone),
						out * (0.8 + 0.12 * math.sin(time * 7 + n)),
						grown * 4 * (1 - gone),
						time
					)
				end
			end
		end)
	end

	local function chainCast(info, rig)
		local SHOOT, HOLD, REACH = 0.13, 0.66, 10.1
		local pos, k = floor(info.Position), K.tall(rig)
		K.crater(pos, 26 * k, 9, GOLD, 1.4)
		K.wave(pos, "RingThick", GOLD, 38 * k, 0.5)
		for i, cell in (info.Info or {}).Cells or {} do
			local foot, wait = K.cell(info, cell), 0.09 * (i - 1)
			local base = foot + up * (K.DIE_TOP - 4) -- of the die
			local mouth, target = base + Vector3.new(0, 12.5, -5), base + up * 5
			local way = CFrame.lookAt(mouth, target)
			local far = (target - mouth).Magnitude
			scene(wait + 1.35, function(s)
				local ripple, chain, clamp, seal =
					s:prop("GilRipple", true), s:prop("GilChain"), s:prop("GilClamp"), s:prop("GilSeal", true)
				return function(t)
					local w = t - wait
					local open = back(math.clamp((w + 0.1) / 0.16, 0, 1))
						* (1 - snap(math.clamp((w - 1.05) / 0.25, 0, 1)))
					-- shoots out, stands tight, is torn back in
					local out = math.clamp(w / SHOOT, 0, 1) * (1 - math.clamp((w - SHOOT - HOLD) / 0.2, 0, 1) ^ 2)
					local tremble = if still()
						then 0
						else 0.03 * math.sin(w * 70) * math.clamp(1 - (w - SHOOT) / 0.45, 0, 1)
					ripple(
						K.view(mouth) * CFrame.Angles(-0.85, 0, 0),
						{ s = 0.95 * math.max(open, 0.01), roll = 0.8 * w },
						if w < -0.1 then 0 else open * 4
					)
					chain(
						way * CFrame.Angles(tremble, tremble, 0) * CFrame.new(0, 0, -far * out / 2) * TIP,
						{ s = far / REACH, sy = math.max(out, 0.01) },
						if w < 0 or out < 0.03 then 0 else 1
					)
					local hit = w - SHOOT
					local shut, torn = back(math.clamp(hit / 0.16, 0, 1)), math.clamp((hit - HOLD) / 0.2, 0, 1)
					clamp(
						CFrame.new(base + up * 6 * torn ^ 2) * CFrame.Angles(0, 0, tremble),
						{ s = 1.02, sx = 1.5 - 0.5 * shut },
						if hit < 0 then 0 else math.min(hit * 14, 1) * (1 - torn)
					)
					seal(
						CFrame.new(foot + up * 0.12),
						{ s = 0.55 * math.max(snap(hit / 0.2), 0.01), yaw = i + 0.8 * hit },
						if hit < 0 then 0 else (0.95 - hit) * 5
					)
				end
			end)
			K.later(wait + SHOOT, function()
				strike(foot, 1.1)
			end)
		end
	end

	-- 2. Royal Armory (id CedarAxe): he does not lift a hand for it: the ripples behind him shoot their weapons onto a column -------------------------------------

	local function armoryWindup(info, _, rig, seconds)
		return scene(seconds + 0.06, function(s)
			local k, rich = K.tall(rig), riches(s, 0)
			local count, put = treasury(s, k, 7, ARMS)
			s:emit({ K.motes(BITS, 16, 1) }, floor(info.Position) + up * 10)
			return function(t)
				local u, time = math.min(t / seconds, 1), if still() then 0 else t
				local pos = floor(info.Position)
				called[rig] = os.clock() + 0.1
				rich(pos, k, u, time)
				for n = 1, count do
					local grown = back(math.clamp((u - 0.07 * (n - 1)) / 0.18, 0, 1))
					put(pos, n, grown, math.clamp((u - 0.56 - 0.03 * (n - 1)) / 0.26, 0, 1), grown * 4, time)
				end
			end
		end)
	end

	local function armoryCast(info, rig)
		local cells = (info.Info or {}).Cells or {}
		if #cells == 0 then
			return
		end
		local EVERY, FLY, STUCK, SIZE = 0.07, 0.17, 0.75, 1.05
		local pos, k = floor(info.Position), K.tall(rig)
		local shots = if K.low() then #cells else math.max(#cells * 2, #SPOTS) -- one for each die, the rest falls beside them
		local closing = EVERY * shots + 0.35
		local function aim(n)
			local foot = K.cell(info, cells[(n - 1) % #cells + 1])
			return if n <= #cells
				then foot + up * K.DIE_TOP
				else foot + Vector3.new(if n % 2 == 0 then 2.6 else -2.6, 0.2, 1.2 - 0.9 * (n % 3))
		end
		K.wave(pos, "RingThick", GOLD, 32 * k, 0.45)
		scene(closing + STUCK, function(s)
			local count, put = treasury(s, k, 7, ARMS)
			local thrown = {}
			for n = 1, shots do
				local arm, target = ARMS[(n - 1) % #ARMS + 1], aim(n)
				local from = spot(pos, k, (n - 1) % count + 1).Position
				thrown[n] = {
					put = s:prop(arm[1]),
					tail = s:ribbon("SoftGlow", GOLD),
					way = CFrame.lookAt(from, target),
					reach = (target - from).Magnitude,
					half = arm[2] * SIZE / 2 - 0.9, -- sunk into what it hits
				}
			end
			return function(t)
				if t < closing + 0.3 then
					called[rig] = os.clock() + 0.1
				end
				for n = 1, count do
					local since = (t - EVERY * (n - 1)) % (EVERY * count)
					local kick = if t > EVERY * (n - 1) and t < closing - 0.3 then math.max(1 - since / 0.12, 0) else 0
					put(
						pos,
						n,
						(1 + 0.2 * kick) * (1 - snap((t - closing - 0.15) / 0.25)),
						0,
						(closing + 0.4 - t) * 8,
						if still() then 0 else t
					)
				end
				for n, a in thrown do
					local w = t - EVERY * (n - 1)
					local gone = (FLY + STUCK - w) * 5
					local u = math.clamp(w / FLY, 0, 1)
					local shake = if still() then 0 else 0.09 * math.sin(w * 60) * math.clamp(1 - (w - FLY) / 0.3, 0, 1)
					local point = a.reach * u -- of its tip
					a.put(
						a.way * CFrame.new(0, 0, a.half - point) * CFrame.Angles(if u < 1 then 0 else shake, 0, 0) * TIP,
						{ s = SIZE },
						if w < 0 then 0 else gone
					)
					a.tail(
						(a.way * CFrame.new(0, 0, -math.max(point - 16, 0))).Position,
						(a.way * CFrame.new(0, 0, -point)).Position,
						0,
						0.3,
						2.6,
						if w < 0 then 0 else 1 - (w - FLY) / 0.12
					)
				end
			end
		end)
		for n = 1, shots do
			local target = aim(n)
			K.later(EVERY * (n - 1) + FLY, function()
				if n <= #cells then
					strike(K.cell(info, cells[n]), 0.95)
					K.play({ K.glow(GOLD, 12) }, target + up)
				else
					K.fling(target, "GilCoin", 2, 5, 9, 0.4)
					K.play({ K.embers(5, 14, 0.8, BITS), K.dust(3, 3) }, target + up * 0.5)
				end
			end)
		end
	end

	-- 3. Royal Vault (id CityGate): he raises the door of his treasury; cages of swords close round dice until somebody breaks it down ------------------------------

	local function vaultWindup(info, _, rig, seconds)
		return scene(seconds + 0.1, function(s)
			local k, rich, vault = K.tall(rig), riches(s, 9), s:prop("GilVault")
			s:emit({ K.motes(BITS, 22, 1.1) }, floor(info.Position) + up * 5)
			return function(t)
				local u, time = math.min(t / seconds, 1), if still() then 0 else t
				local pos, gone = floor(info.Position), math.clamp((t - seconds) / 0.1, 0, 1)
				called[rig] = os.clock() + 0.1
				rich(pos, k, u, time, 1 - gone)
				vault( -- it shakes itself up out of the ground behind him
					K.view(pos + (up * (-14 * (1 - snap(u)) + 3 * gone) - Vector3.zAxis * 5.5) * k)
						* CFrame.new(0.16 * math.sin(time * 40) * u, 0, 0),
					{ s = 1.35 * k },
					u * 5 * (1 - gone)
				)
			end
		end)
	end

	local function vaultCast(info, rig)
		local data = info.Info or {}
		local pos, k = floor(info.Position), K.tall(rig)
		K.wave(pos, "RingThick", GOLD, 40 * k, 0.55)
		K.wave(pos, "RingThin", SECOND, 50 * k, 0.7, 0.06)
		K.play({ K.embers(26, 32, 1.3, BITS), K.glow(GOLD, 24, 0.6), K.dust(10, 8) }, pos + up * 5)
		for i, cell in data.Cells or {} do
			local foot, wait = K.cell(info, cell), 0.08 * (i - 1)
			K.held(data.Seconds or 9, wait, cell, data.ObjectId, function(s)
				local cage, seal = s:prop("GilCell"), s:prop("GilSeal", true)
				local base = foot + up * (K.DIE_TOP - 4)
				return function(t, grown, left)
					local time = if still() then 0 else t
					local drop = 16 * (1 - grown ^ 2) - 4.4 * (1 - left)
					cage(CFrame.new(base + up * drop), { s = 1.04 }, grown * 5 * left)
					seal(
						CFrame.new(foot + up * 0.1),
						{ s = 0.6 * math.max(grown, 0.01), yaw = time * 0.7 },
						grown * 3 * left
					)
				end
			end)
			K.later(wait + 0.28, function()
				strike(foot, 0.9)
			end)
		end
	end

	-- Standing look, entrance, phases, death ----------------------------------------------------------------------------------------------------------

	-- The sun of his house turns under him, coins circle him, one great ripple stands behind him; from the second phase on his swords stand round him and
	-- ripples of his treasury stay open.
	local OPEN = { 0, 2, 4 }

	local function aura(e, phase)
		local rig = e.rig
		return scene(math.huge, function(s)
			local k, host, lamp = K.tall(rig), K.hidden(), K.hidden()
			table.insert(s.hosts, host)
			table.insert(s.hosts, lamp)
			local light = Instance.new("PointLight") -- a soft one from the front: without it his armour is brown in the evening at the temple
			light.Color, light.Brightness, light.Range = GOLD:Lerp(Color3.new(1, 1, 1), 0.6), 0.7, 40
			light.Parent = lamp
			s:emit({ K.motes(BITS, 4 + 3 * phase, 0.9) }, Vector3.zero, host)
			local seal, coins, halo = s:prop("GilSeal", true), s:orbit("GilCoin", 3 + phase), s:prop("GilRipple", true)
			local count, put = treasury(s, k, OPEN[math.clamp(phase, 1, 3)], ARMS)
			local swords = if phase >= 2 then s:prop("GilCage") else nil
			local shown = 0
			return function(t)
				local time, pos = if still() then 0 else t, floor(rig.model:GetPivot().Position)
				host.CFrame = CFrame.new(pos + up)
				lamp.CFrame = CFrame.new(pos + Vector3.new(6, 18, 16))
				local grown = math.max(back(math.min(t / 0.5, 1)), 0.01)
				seal(CFrame.new(pos + up * 0.2), { s = 1.35 * k * grown, yaw = time * 0.5 }, 1)
				coins(
					CFrame.new(pos + up * (6.4 + 0.5 * math.sin(time * 1.4)) * k),
					8.6 * k,
					time * 0.7,
					{ s = 0.6 * k * grown, y = 0.8 * math.sin(time * 2.3), roll = time * 2.4, lean = 1 },
					t * 3
				)
				shown = if (called[rig] or 0) > os.clock() then 0 else math.min(shown + 0.05, 1)
				halo(
					K.view(pos + Vector3.new(0, 8, -4.5) * k),
					{ s = 2.5 * k * grown * (1 + 0.03 * math.sin(time * 1.6)), roll = time * 0.2 },
					0.6 * shown
				)
				for n = 1, count do
					local breath = 1 + 0.05 * math.sin(time * 1.8 + n)
					put(
						pos,
						n,
						0.86 * grown * back(shown) * breath,
						0.42 + 0.08 * math.sin(time * 1.1 + 2 * n),
						shown * 3,
						time
					)
				end
				if swords then
					swords(CFrame.new(pos + up * 0.5), { s = 1.6 * k * grown, yaw = -time * 0.35 }, 1)
				end
			end
		end)
	end

	local function entrance(e)
		local pos, k = floor(e.part.Position), K.tall(e.rig)
		scene(
			1.62,
			function(s) -- he comes out of a ripple as high as a house, half sunk into the ground; the blow of the axe shuts it
				local ripple, seal = s:prop("GilRipple", true), s:prop("GilSeal", true)
				return function(t)
					local grown, gone = back(math.min(t / 0.35, 1)), math.clamp((t - 1.4) / 0.22, 0, 1)
					ripple(
						K.view(pos + Vector3.new(0, 2, -4) * k) * CFrame.Angles(0, 0, t * 0.6),
						{ s = 4 * k * math.max(grown * (1 - gone ^ 2), 0.01) },
						(1 - gone) * 4
					)
					seal(CFrame.new(pos + up * 0.2), { s = 2 * k * snap(t / 0.5), yaw = t }, (1.62 - t) * 4)
				end
			end,
			true
		)
		K.crater(pos, 26 * k, 7, GOLD, 1.6)
		K.play({ K.dust(12, 10), K.embers(20, 26, 1.2, BITS) }, pos + up * 3)
		after(1.4, function()
			K.crater(pos, 32 * k, 10, GOLD, 2)
			K.fling(pos + up, "GilCoin", 20, 19, 17, 0.9 * k)
			K.wave(pos, "RingThick", GOLD, 46 * k, 0.6)
			K.wave(pos, "RingThin", SECOND, 58 * k, 0.75, 0.08)
			K.play({ K.embers(38, 38, 1.5, BITS), K.glow(GOLD, 32, 0.7), K.dust(13, 10) }, pos + up * 4)
		end)
	end

	local function phaseUp(e, phase)
		local pos, k = floor(e.part.Position), K.tall(e.rig)
		scene(
			1.7,
			function(s) -- swords shoot up all round him and fall outwards; at the third phase the red storm stands round him
				local swords, storm = s:orbit("GilSword", 8), if phase >= 3 then s:prop("GilStorm") else nil
				local rings = s:prop("GilRipple", true)
				return function(t, u)
					local grown, fall = back(math.min(t / 0.25, 1)), math.clamp((u - 0.6) / 0.4, 0, 1)
					swords(
						CFrame.new(pos + up * (4 - 9 * (1 - grown) - 3 * fall ^ 2) * k),
						(8.5 + 4 * fall) * k,
						0.2,
						{ s = 1.3 * k, lean = -1.3 * fall ^ 2 },
						(1 - u) * 5
					)
					rings(
						CFrame.new(pos + up * 0.25),
						{ s = (1 + 3.4 * snap(u)) * k, lean = math.pi / 2, roll = 2 * t },
						(1 - u) * 3
					)
					if storm then
						storm(
							CFrame.new(pos),
							{ s = 1.9 * k * math.max(grown, 0.01) * (1 + 0.25 * fall), sy = 1.25, yaw = 7 * t },
							(1 - u) * 4
						)
					end
				end
			end,
			true
		)
		K.crater(pos, 24 * k, 7, GOLD, 1.6)
		K.fling(pos + up * 5, "GilCoin", 18, 18, 18, 0.85 * k)
		K.wave(pos, "RingThick", if phase >= 3 then SECOND else GOLD, 42 * k, 0.6)
		K.play({ K.embers(36, 38, 1.4, BITS), K.glow(GOLD, 28, 0.6) }, pos + up * 6)
	end

	local function death(e)
		local pos, k = floor(e.part.Position), K.tall(e.rig)
		K.play({ K.glow(GOLD, 18, 0.6), K.embers(16, 24, 1.1, BITS) }, pos + up * 7)
		scene(2.6, function(s) -- his swords stand round him one last time; then his gold leaves him, piece by piece
			local ring, coins = s:prop("GilCage"), { s:orbit("GilCoin", 6), s:orbit("GilCoin", 8) }
			local spiral = s:whirl("SoftGlow", GOLD, 1)
			return function(t, u)
				ring(
					CFrame.new(pos - up * (4 * (1 - snap(t / 0.4)) + 7 * snap((t - 1.6) / 0.6)) * k),
					{ s = 1.7 * k, sy = 1.4, yaw = 0.3 * t },
					(2.3 - t) * 4
				)
				spiral(pos + up * k, 7 * k, 22 * k * snap(u), 3 * t, 1.6, 0.7, math.min(t * 3, (1 - u) * 3))
				for i, put in coins do
					local rise = math.clamp(u * 1.5 - 0.2 * i, 0, 1) ^ 1.6
					put(
						CFrame.new(pos + up * (2 + 24 * rise) * k),
						(8 - 3 * rise) * k,
						t * (0.6 + 0.5 * i),
						{ s = 0.8 * k, roll = t * 4, lean = 1 },
						math.min(t * 3, (1 - rise) * 4)
					)
				end
			end
		end, true)
		after(1.62, function()
			K.crater(pos, 26 * k, 9, GOLD, 2)
			K.fling(pos + up * 3, "GilCoin", 24, 16, 17, 0.95 * k, nil, 1.6)
			K.wave(pos, "RingThick", GOLD, 44 * k, 0.6)
			K.wave(pos, "RingThin", SECOND, 54 * k, 0.75, 0.08)
			K.play({ K.embers(40, 38, 1.5, BITS), K.dust(13, 10), K.glow(GOLD, 30, 0.8) }, pos + up * 4)
		end)
	end

	return K.Module({
		Windup = { [id("Rampart")] = chainWindup, [id("CedarAxe")] = armoryWindup, [id("CityGate")] = vaultWindup },
		Cast = { [id("Rampart")] = chainCast, [id("CedarAxe")] = armoryCast, [id("CityGate")] = vaultCast },
		Fade = { [id("Rampart")] = 0.12, [id("CityGate")] = 0.1 },
		Top = { [id("CityGate")] = 8.6 },
		Looks = {
			[id("CityGate")] = K.stand("GilVault", {
				k = 0.8,
				every = 2.6,
				motion = function(u)
					return { y = 0.06 * math.sin(tau * u) }
				end,
				more = function(s, foot)
					s:emit({ K.motes(BITS, 12, 1) }, foot + up * 6)
					local seal, pour = s:prop("GilRipple", true), if theme.pour then theme.pour(K, s, foot) else nil
					return function(t, pulse)
						local time = if still() then 0 else t
						if pour then
							pour(t, pulse)
						end
						seal(
							CFrame.new(foot + up * 0.15),
							{ s = 2.1 * pulse, lean = math.pi / 2, roll = time * 0.8 },
							t * 3
						)
					end
				end,
			}),
		},
		Shards = { [id("CityGate")] = { "GilCoin", WHITE, 0.8 } },
		Aura = aura,
		Entrance = entrance,
		PhaseAt = { [2] = 0.64, [3] = 0.76 },
		Phase = phaseUp,
		Death = death,
	})
end

local module = build(LIVING)
module.Build = build
return module
