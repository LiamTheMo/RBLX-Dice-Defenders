--!strict
-- Styles for the new Common dice C14 Anvil, C15 Wager, XC10 Shackle, XC11 Blast. Registered into NewDiceStyles by one
-- require line there (`require(script.Parent.NewDice.StylesCommons).register(NewDiceStyles)`).
--
-- Colours and timings are the brief's (new\timing-and-design-brief.txt). Sizes are authored for a 5-stud die (RarityEffects
-- multiplies by k = dieSize / 5) EXCEPT layers marked `absolute = true`, which are real studs (hit rings, the 8-stud radius).
-- Everything is built from pooled Fx_* meshes, Trails and the shared emitter pool; nothing is uploaded.
--
-- Per die: profile = RarityStyles profile (core / trails / impact, plus `emitters` played at the hit point) and
--   profile.fx, read by CommonsFx (client garnish only, never gameplay):
--     ground  = emitter layers at the enemy's ground point        heavy = { emitters, ground } extra when attack.Hv
--     roll[1..6] = emitter layers by the Wager bucket (attack.Wg)  digit / badge = billboard styles
--     root    = Shackle chain ring (attack.Rt)                     charge = at the die when the shot leaves
--     merge   = emitter layers at the die when it merges
-- Server fields consumed: Hv (C14), Wg (C15), Rt (XC10); Sp/SpIds (XC11) are not needed to draw the fixed 8-stud ring.

local FxCore = require(script.Parent.Parent.FxCore)
local Logic = require(script.Parent.CommonsLogic)

local Ease = FxCore.Easing
local TAU = math.pi * 2

local StylesCommons = {}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function curve(...: { any })
	local keys = {}
	for _, key in { ... } do
		table.insert(keys, { t = key[1], v = key[2], ease = if key[3] then Ease[key[3]] else nil })
	end
	return keys
end

local WHITE = Color3.new(1, 1, 1)
local DUST = Color3.fromRGB(150, 140, 125)
local UP = Vector3.new(0, 1, 0)

-- Palettes straight from the brief: surface / motif / effect (hex kept for RarityStyles' style() builder).
local function palette(surface: string, motif: string, effect: string)
	return { surface = hex(surface), motif = hex(motif), effect = hex(effect), hex = { surface, motif, effect } }
end
local C14 = palette("6B7380", "2B2F38", "FFB347")
local C15 = palette("7A3FB5", "F4D03F", "FF5CA8")
local XC10 = palette("3F6B4F", "B8B8B8", "9BE564")
local XC11 = palette("D9622B", "FFD166", "FF8C42")

-- Emitter layer builders -------------------------------------------------------------------------------------

local function sparks(color: Color3, burst: number, speed: { number }?)
	return {
		texture = "sparkles",
		color = { { 0, WHITE }, { 0.35, color }, { 1, color } },
		size = { { 0, 0.7 }, { 1, 0 } },
		transparency = { { 0, 0 }, { 0.7, 0.15 }, { 1, 1 } },
		lifetime = { 0.25, 0.45 },
		speed = speed or { 12, 22 },
		spread = 360,
		drag = 4,
		accel = Vector3.new(0, -30, 0),
		burst = burst,
		spark = true,
	}
end

local function dust(burst: number)
	return {
		texture = "smoke",
		color = DUST,
		size = { { 0, 1 }, { 1, 3.5 } },
		transparency = { { 0, 0.55 }, { 0.15, 0.55 }, { 1, 1 } },
		lifetime = { 0.6, 0.9 },
		speed = { 2, 4 },
		spread = 60,
		drag = 3,
		rotSpeed = { -40, 40 },
		burst = burst,
		lightEmission = 0,
		low = "skip",
	}
end

local function flash(texture: string, c0: Color3, c1: Color3, size0: number, size1: number, life: number)
	return {
		texture = texture,
		color = { { 0, c0 }, { 1, c1 } },
		size = { { 0, size0 }, { 1, size1 } },
		transparency = { { 0, 0 }, { 1, 1 } },
		lifetime = life,
		burst = 1,
		flash = true,
	}
end

-- Falling chips (confetti, debris, chain links): SquareParticle tinted, alpha-blended so they keep a silhouette.
local function chips(color: Color3, burst: number, size: number, speed: { number }, spread: number, life: { number })
	return {
		texture = "square",
		color = color,
		size = size,
		transparency = { { 0, 0 }, { 0.75, 0 }, { 1, 1 } },
		lifetime = life,
		speed = speed,
		spread = spread,
		accel = Vector3.new(0, -25, 0),
		drag = 1.5,
		rotSpeed = { -300, 300 },
		rotation = { 0, 360 },
		burst = burst,
		lightEmission = 0,
	}
end

-- Impact layer builders (RarityStyles layer shape) ----------------------------------------------------------

-- Flat Fx_Ring on the ground, real studs: diameter 2 x radius, thin band.
local function groundRing(
	role: string,
	mesh: string,
	diameter: number,
	colors: { Color3 },
	scale: any,
	opacity: any,
	dur: number,
	extra: any?
)
	local layer = {
		role = role,
		mesh = mesh,
		orient = "ground",
		absolute = true,
		full = Vector3.new(diameter, 3, diameter),
		scale = scale,
		opacity = opacity,
		colors = colors,
		dur = dur,
	}
	for k, v in extra or {} do
		layer[k] = v
	end
	return layer
end

local function star(mesh: string, size: number, colors: { Color3 }, dur: number, role: string)
	return {
		role = role,
		mesh = mesh,
		orient = "camera",
		full = size,
		scale = curve({ 0, 0.4 }, { 0.04, 1, "quadOut" }, { dur, 0 }),
		colors = colors,
		dur = dur,
	}
end

-- C14 Anvil -------------------------------------------------------------------------------------------------

local SLAB_HOT = hex("FFB347")

local function anvilPose(shot: any, t: number, _progress: number, _position: Vector3): (Vector3, CFrame?, Color3?)
	local lift, slam = Logic.anvilPhase(t, shot.flight)
	local top = shot.from + UP * Logic.ANVIL_RISE
	local pos, rot
	if slam > 0 then
		pos = top:Lerp(shot.surface, Ease.quadIn(slam))
		rot = if shot.reducedMotion then nil else CFrame.Angles(TAU * slam, 0, 0) -- one full turn on the way down
	else
		pos = shot.from:Lerp(top, Ease.quadOut(lift))
	end
	return pos, rot, C14.surface:Lerp(SLAB_HOT, 0.7 * Ease.quadOut(lift)) -- heats up as it climbs
end

local function anvilRing(diameter: number, when: string)
	return groundRing(
		"flash", -- survives the Low tier: the ring is the whole hit there
		"Fx_Ring",
		diameter,
		{ C14.effect },
		curve({ 0, 0.05 }, { 0.25, 1, "quadOut" }, { 0.4, 1 }),
		curve({ 0, 0.9 }, { 0.25, 0.8 }, { 0.4, 0, "quadOut" }),
		0.4,
		{ when = when }
	)
end

local function anvilDarken(diameter: number, when: string)
	return groundRing(
		"support",
		"Chrono_GroundGlow",
		diameter,
		{ C14.motif },
		curve({ 0, 1 }, { 0.4, 1 }),
		curve({ 0, 0.5 }, { 0.4, 0, "quadOut" }),
		0.4,
		{ when = when, lift = -0.03 }
	)
end

local profileC08 = {
	core = {
		mesh = "Forge_Anvil", -- the existing Neon anvil, scaled down to a 1.0 x 0.5 x 0.3 slab
		aim = "orb",
		size = Vector3.new(1.26, 0.74, 0.56),
		color = C14.surface,
		pose = anvilPose,
	},
	trails = {
		{ c0 = C14.effect, c1 = C14.surface, width = 0.45, length = 1.8, life = 0.2, light = 1, transparency = 0.3 },
	},
	impact = {
		anvilRing(10, "normal"), -- radius 5 studs, 0 -> 5 in 0.25 s
		anvilRing(15, "heavy"), -- Brute / Boss (Hv): x1.5
		anvilDarken(4, "normal"),
		anvilDarken(6, "heavy"),
		star("Fx_Star8", 1.6, { WHITE, C14.effect }, 0.14, "ring"),
	},
	emitters = { sparks(C14.effect, 10) },
	fx = {
		ground = { dust(5) },
		heavy = { emitters = { sparks(C14.effect, 10) }, ground = { dust(5) } }, -- 20 sparks / 10 dust in all
		badge = { text = "x1.6", plate = C14.motif, stroke = C14.effect, ink = C14.effect },
		merge = { dust(12), chips(C14.surface, 4, 0.35, { 6, 12 }, 70, { 0.5, 0.8 }) },
	},
}

-- C15 Wager -------------------------------------------------------------------------------------------------

local FACES = { C15.motif, C15.effect, WHITE } -- the coin flashes gold / pink / white (pip value flicker)

local function wagerPose(shot: any, t: number, _progress: number, position: Vector3): (Vector3, CFrame?, Color3?)
	if shot.reducedMotion then
		return position, nil, C15.motif
	end
	return position, CFrame.Angles(t * TAU * 3, 0, 0), FACES[Logic.faceIndex(t, #FACES)]
end

-- Rays scale with the bucket (6..24 particles); buckets 5-6 (>= ~187%) add gold stars.
local function wagerRoll(bucket: number)
	local layers = {
		{
			texture = "sparkles",
			color = { { 0, C15.motif }, { 1, C15.effect } },
			size = { { 0, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.1 }, { 1, 1 } },
			lifetime = { 0.3, 0.5 },
			speed = { 8, 16 },
			spread = 360,
			drag = 3,
			burst = math.floor(6 + (bucket - 1) * 3.6 + 0.5),
			spark = true,
		},
	}
	if bucket >= 5 then
		table.insert(layers, {
			texture = "sparkles",
			color = C15.motif,
			size = { { 0, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.8, 0 }, { 1, 1 } },
			lifetime = 0.6,
			speed = { 10, 18 },
			spread = 70,
			accel = Vector3.new(0, -14, 0),
			burst = (bucket - 4) * 4,
			spark = true,
			low = "skip",
		})
	end
	return layers
end

local function confetti(color: Color3)
	return chips(color, 8, 0.55, { 20, 32 }, 50, { 0.7, 1.0 })
end

local roll = {}
for bucket = 1, 6 do
	roll[bucket] = wagerRoll(bucket)
end

local profileC09 = {
	core = {
		mesh = "Fx_Ring", -- a thin disc that tumbles like a flipped coin
		aim = "camera",
		size = Vector3.new(0.9, 0.05, 0.9),
		color = C15.motif,
		pose = wagerPose,
	},
	trails = {
		{ c0 = C15.effect, c1 = C15.surface, width = 0.5, length = 2.4, life = 0.25, light = 1, transparency = 0.2 },
		{
			c0 = C15.motif,
			c1 = C15.effect,
			width = 0.2,
			length = 2.0,
			life = 0.25,
			light = 1,
			transparency = 0.2,
			offset = 0.3,
		},
	},
	impact = { star("Fx_Star8", 1.8, { C15.motif, C15.effect }, 0.12, "flash") },
	emitters = { flash("implosion", WHITE, C15.effect, 0.5, 3.5, 0.18) },
	fx = {
		roll = roll,
		digit = { fill = C15.motif, stroke = C15.surface },
		charge = { flash("implosion", WHITE, C15.effect, 0.3, 2, 0.15) },
		merge = { confetti(C15.effect), confetti(C15.motif), confetti(hex("B27CFF")) },
	},
}

-- XC10 Shackle -----------------------------------------------------------------------------------------------

local profileC10 = {
	core = {
		mesh = "Fx_Diamond", -- thin steel bolt
		aim = "y",
		size = Vector3.new(0.16, 1.5, 0.14),
		color = XC10.motif,
	},
	trails = {
		{ c0 = XC10.motif, c1 = XC10.surface, width = 0.28, length = 1.6, life = 0.2, light = 0.8, transparency = 0.3 },
	},
	followers = { mesh = "Fx_Diamond", count = 4, color = XC10.motif, scale = 0.45, cycle = 0.2 }, -- the chain tail
	impact = { star("Fx_Star4", 1.0, { WHITE, XC10.motif }, 0.1, "flash") },
	emitters = { sparks(XC10.motif, 8) }, -- grey spark
	fx = {
		root = {
			links = Logic.ROOT.links,
			linkMesh = "Fx_Diamond",
			ringMesh = "Fx_Ring",
			linkSize = Vector3.new(0.24, 0.62, 0.2), -- studs, laid tangent to the ring
			colors = { XC10.effect, XC10.motif }, -- alternating links
			ringColor = XC10.surface,
			radius = 1.3, -- studs; grows with the enemy's base
			ringTransparency = 0.45,
			wrapGlow = {
				{
					texture = "glow",
					color = { { 0, WHITE }, { 1, XC10.effect } },
					size = { { 0, 0.8 }, { 1, 2.4 } },
					transparency = { { 0, 0.1 }, { 1, 1 } },
					lifetime = 0.3,
					speed = { 2, 5 },
					spread = 360,
					burst = 10,
					flash = true,
					low = "skip",
				},
			},
			shatter = { -- the 4-link shatter at the snap
				chips(XC10.motif, 4, 0.4, { 6, 12 }, 360, { 0.4, 0.6 }),
				flash("sparkles", WHITE, XC10.effect, 0.8, 0.2, 0.2),
			},
			icon = { link = XC10.motif, crack = XC10.effect },
		},
		merge = { -- chain rattle shimmer
			{
				texture = "sparkles",
				color = { { 0, WHITE }, { 1, XC10.effect } },
				size = { { 0, 0.8 }, { 1, 0 } },
				transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
				lifetime = { 0.4, 0.7 },
				speed = { 4, 9 },
				spread = 360,
				drag = 2,
				burst = 12,
				spark = true,
			},
			chips(XC10.motif, 4, 0.35, { 5, 10 }, 80, { 0.5, 0.8 }),
		},
	},
}

-- XC11 Blast -------------------------------------------------------------------------------------------------

local RADIUS = 8 -- studs: the server's splash radius (path distance), drawn exactly
local DASHES = 8

-- Eight long dashes round the radius = the dashed marker (a real dashed ring would need 25+ parts).
local function marker(i: number, u: number, ctx: any, _n: number?): Vector3
	local a = (i / DASHES) * TAU + u * 0.1
	return ctx.ground + Vector3.new(math.cos(a) * RADIUS, 0.12, math.sin(a) * RADIUS)
end

local profileC11 = {
	core = {
		mesh = "Fx_Orb",
		aim = "orb",
		size = 1.0,
		color = XC11.effect,
		scale = curve({ 0, 0.3 }, { 0.2, 1, "quadOut" }), -- the orb forms over the 0.2 s charge
	},
	trails = {
		{ c0 = XC11.effect, c1 = XC11.surface, width = 0.5, length = 2.0, life = 0.2, light = 1, transparency = 0.2 },
	},
	impact = {
		groundRing(
			"flash", -- 0 -> 8 studs in 0.18 s ease-out, then fades 0.12 s; survives the Low tier
			"Fx_Ring",
			RADIUS * 2,
			{ XC11.motif, XC11.effect },
			curve({ 0, 0 }, { 0.18, 1, "quadOut" }, { 0.3, 1 }),
			curve({ 0, 0.95 }, { 0.18, 0.9 }, { 0.3, 0 }),
			0.3
		),
		star("Fx_Star8", 2.0, { WHITE, XC11.motif }, 0.12, "flash"),
		{
			role = "ring", -- dropped on Low: the ring alone carries the hit there
			mesh = "Fx_Diamond",
			count = DASHES,
			orient = "ground",
			absolute = true,
			full = Vector3.new(0.4, 3, 0.46),
			scale = curve({ 0, 1 }, { 0.3, 1 }),
			opacity = curve({ 0, 0 }, { 0.03, 0.85 }, { 0.2, 0.85 }, { 0.3, 0 }),
			colors = { XC11.motif },
			dur = 0.3,
			motion = marker,
			align = "y",
		},
	},
	emitters = {
		flash("core", WHITE, XC11.effect, 0.5, 3, 0.15),
		sparks(XC11.motif, 12, { 10, 18 }),
	},
	fx = {
		charge = {
			flash("implosion", XC11.effect, XC11.motif, 0.5, 3, 0.2),
			flash("shockwave", XC11.motif, XC11.effect, 3, 0.8, 0.2),
		},
		merge = { -- small ring pulse
			{
				texture = "shockwave",
				color = { { 0, XC11.motif }, { 1, XC11.effect } },
				size = { { 0, 0.5 }, { 1, 4 } },
				transparency = { { 0, 0.1 }, { 1, 1 } },
				lifetime = 0.25,
				burst = 1,
				flash = true,
			},
			sparks(XC11.motif, 6, { 5, 10 }),
		},
	},
}

-- Registration ----------------------------------------------------------------------------------------------

StylesCommons.palettes = table.freeze({ C14 = C14, C15 = C15, XC10 = XC10, XC11 = XC11 })

-- Every emitter list a profile can play (profile.emitters is validated by NewDiceStyles.merge itself).
function StylesCommons.specs(profile: any): { { any } }
	local fx = profile.fx
	local out = {}
	local function add(list: any)
		if list then
			table.insert(out, list)
		end
	end
	add(fx.ground)
	add(fx.charge)
	add(fx.merge)
	if fx.heavy then
		add(fx.heavy.emitters)
		add(fx.heavy.ground)
	end
	for _, list in fx.roll or {} do
		add(list)
	end
	if fx.root then
		add(fx.root.wrapGlow)
		add(fx.root.shatter)
	end
	return out
end

-- builder args (RarityStyles style()): profile, name, shape, main, streak, ring, accent, flash.
local function builder(id: string, name: string, shape: string, p: { hex: { string } })
	return function(style: any, _curve: any)
		local surface, motif, effect = p.hex[1], p.hex[2], p.hex[3]
		return style(id, name, shape, effect, surface, effect, motif, effect)
	end
end

function StylesCommons.register(registry: { profiles: { [string]: any }, Registry: { [string]: any } })
	local profiles = { C14 = profileC08, C15 = profileC09, XC10 = profileC10, XC11 = profileC11 }
	for id, profile in profiles do
		for i, list in StylesCommons.specs(profile) do
			local err = FxCore.validateSpec(list)
			if err then
				error(("StylesCommons %s spec %d: %s"):format(id, i, err), 2)
			end
		end
		registry.profiles[id] = profile
	end
	registry.Registry.C14 = builder("C14", "Anvil", "Slab", C14)
	registry.Registry.C15 = builder("C15", "Wager", "Coin", C15)
	registry.Registry.XC10 = builder("XC10", "Shackle", "Chain", XC10)
	registry.Registry.XC11 = builder("XC11", "Blast", "Orb", XC11)
end

return StylesCommons
