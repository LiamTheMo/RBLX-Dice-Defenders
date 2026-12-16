--!strict
-- Data for the Legendary dice effects XL07 Sunder, XL08 Overgrowth, XL09 Nexus, XL10 Prism, XL11 Vault (brief: new\timing-and-design-brief.txt,
-- studies ND\study\XL07..XL11.md, rulings XL07..XL11). Registered into NewDiceStyles by ONE line there (`register`).
-- Three parts:
--   profiles[id]  the flying projectile + hit (RarityStyles profile: core / trails / impact / emitters) -> played by RarityEffects
--   Styles[id]    the Styles builder arguments (name, shape, five hexes)
--   Cues[id]      everything LegendaryFx plays: floating accents (Accents), merge cue, trigger / status / passive cues
-- No uploads: built-in particle textures (FxCore.EMITTER_TEXTURES), existing Fx_* meshes and primitive Neon parts only.
-- Sizes are studs (accent / cue data) or authored for a 5-stud die (profile data, scaled by RarityEffects' k).
-- Budgets per effect: <= 12 parts, <= 6 emitter layers, <= 150 estimated live particles (checked by validate()).
-- Accent part spec: { kind = "Block"|"Ball"|"Wedge"|"Cyl"|"Mesh", mesh = Fx key, size = {x,y,z}, pos = {x,y,z}, rot = {rx,ry,rz}
-- in degrees, color, alpha = transparency, minor = true parts the Low tier drops }. A group = parts that share one anchor
-- point above the die centre, one bob and one spin about the vertical (or the camera axis when `face`).

local FxCore = require(script.Parent.Parent.FxCore)
local Ease = FxCore.Easing

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function curve(...)
	local keys = {}
	for _, key in { ... } do
		table.insert(keys, { t = key[1], v = key[2], ease = if key[3] then Ease[key[3]] else nil })
	end
	return keys
end

local S = {}

-- Palettes (brief colours: body / accent / glow) ------------------------------------------------------------
local P = {
	XL07 = { body = hex("8C1D18"), accent = hex("F5E6C8"), glow = hex("FF6B35") },
	XL08 = { body = hex("2D6A3E"), accent = hex("C5F0A4"), glow = hex("6EDC6A") },
	XL09 = { body = hex("1B4FA0"), accent = hex("D9E6FF"), glow = hex("5CC8FF") },
	XL10 = { body = hex("7C4DFF"), accent = hex("FFFFFF"), glow = hex("FF8AF4") },
	XL11 = { body = hex("3A4A5C"), accent = hex("FFD34D"), glow = hex("FFE9A0") },
}
S.Palette = P

-- Emitter layer builders (EmitterLayers layer specs; speeds are plain numbers: EmitterLayers scales them by k) ----------

local function ramp(colors: { Color3 }): any
	if #colors == 1 then
		return colors[1]
	end
	local out = {}
	for i, c in colors do
		out[i] = { (i - 1) / (#colors - 1), c }
	end
	return out
end

-- Fast crisp sparks thrown outward and pulled down.
local function sparks(
	colors: { Color3 },
	n: number,
	speed: number,
	life: number,
	extra: { [string]: any }?
): { [string]: any }
	local layer: { [string]: any } = {
		texture = "sparkles",
		color = ramp(colors),
		size = { { 0, 0.55 }, { 1, 0 } },
		transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
		lifetime = { life * 0.7, life },
		speed = speed,
		spread = 360,
		drag = 3,
		accel = Vector3.new(0, -28, 0),
		burst = n,
		spark = true,
	}
	for k, v in extra or {} do
		layer[k] = v
	end
	return layer
end

-- One soft additive bloom (kept under reduced motion, opacity capped by FxCore).
local function glow(color: Color3, from: number, to: number, life: number, extra: { [string]: any }?): { [string]: any }
	local layer: { [string]: any } = {
		texture = "glow",
		color = color,
		size = { { 0, from }, { 0.3, to }, { 1, to * 1.1 } },
		transparency = { { 0, 0.15 }, { 1, 1 } },
		lifetime = life,
		speed = 0,
		burst = 1,
		flash = true,
	}
	for k, v in extra or {} do
		layer[k] = v
	end
	return layer
end

-- Flat tinted chips (leaves / coins: no art, SquareParticle tinted), tumbling, alpha blended so they keep a silhouette.
local function chips(
	color: Color3,
	n: number,
	speed: number,
	life: number,
	extra: { [string]: any }?
): { [string]: any }
	local layer: { [string]: any } = {
		texture = "square",
		color = color,
		size = { { 0, 0.42 }, { 0.8, 0.34 }, { 1, 0 } },
		transparency = { { 0, 0 }, { 0.75, 0 }, { 1, 1 } },
		lifetime = { life * 0.7, life },
		speed = speed,
		spread = 360,
		drag = 2,
		accel = Vector3.new(0, -14, 0),
		rotSpeed = { -260, 260 },
		squash = 0.4,
		lightEmission = 0.25,
		burst = n,
		spark = true,
	}
	for k, v in extra or {} do
		layer[k] = v
	end
	return layer
end

-- Flat ground ring (one big shockwave particle).
local function wave(color: Color3, size: number, life: number): { [string]: any }
	return {
		texture = "shockwave",
		color = color,
		size = { { 0, size * 0.15 }, { 0.5, size * 0.85 }, { 1, size } },
		transparency = { { 0, 0.1 }, { 1, 1 } },
		lifetime = life,
		speed = 0,
		burst = 1,
		orientation = "VelocityPerpendicular", -- flat on the floor, emission along the effect's up axis
		zOffset = 0.1,
		flash = true,
	}
end

-- Projectile profiles ------------------------------------------------------------------------------------------------

local function star(mesh: string, size: number, colors: { Color3 }, popAt: number, dur: number)
	return {
		role = "flash",
		mesh = mesh,
		orient = "camera",
		full = size,
		scale = curve({ 0, 0.4 }, { popAt, 1, "quadOut" }, { dur, 0 }),
		colors = colors,
		dur = dur,
	}
end

local function trail(c0: Color3, c1: Color3, width: number, length: number, life: number, offset: number?)
	return {
		c0 = c0,
		c1 = c1,
		width = width,
		length = length,
		life = life,
		light = 0.9,
		transparency = 0.2,
		offset = offset,
	}
end

S.profiles = {} :: { [string]: { [string]: any } }

-- XL07: red-white axe-edge bolt (a long diamond edge), orange-red trail; hits 1-4 = one spark burst (0.2 s).
S.profiles.XL07 = {
	core = { mesh = "Fx_Diamond", aim = "y", size = Vector3.new(0.5, 1.4, 0.4), color = P.XL07.accent },
	trails = { trail(P.XL07.accent, P.XL07.body, 0.45, 2.2, 0.22), trail(P.XL07.glow, P.XL07.body, 0.22, 1.6, 0.18, 0.35) },
	impact = { star("Fx_Star4", 3.4, { P.XL07.accent, P.XL07.glow }, 0.05, 0.2) },
	emitters = {
		sparks({ P.XL07.accent, P.XL07.glow, P.XL07.body }, 8, 16, 0.3),
		glow(P.XL07.glow, 0.8, 2.6, 0.2),
	},
}

-- XL08: leafy bolt, leaf burst (10 chips, two greens).
S.profiles.XL08 = {
	core = { mesh = "Fx_Diamond", aim = "y", size = Vector3.new(0.55, 1.3, 0.42), color = P.XL08.glow, spin = 3 },
	trails = { trail(P.XL08.accent, P.XL08.body, 0.4, 2, 0.22) },
	impact = { star("Fx_Star4", 2.6, { P.XL08.accent, P.XL08.glow }, 0.06, 0.25) },
	emitters = {
		chips(P.XL08.glow, 5, 9, 0.7),
		chips(P.XL08.accent, 5, 7, 0.6),
		glow(P.XL08.glow, 0.6, 2, 0.25),
	},
}

-- XL09: blue beam from the die to the head of the shot, small bright orb core.
S.profiles.XL09 = {
	core = { mesh = "Fx_Orb", aim = "orb", size = Vector3.new(0.6, 0.6, 0.6), color = P.XL09.accent },
	trails = {},
	coreBeam = { width0 = 0.32, width1 = 0.12, c0 = P.XL09.glow, c1 = P.XL09.accent, tail = 0.08 },
	impact = { star("Fx_Star6", 3.0, { P.XL09.accent, P.XL09.glow }, 0.05, 0.22) },
	emitters = {
		sparks({ P.XL09.accent, P.XL09.glow }, 8, 13, 0.3),
		glow(P.XL09.glow, 0.6, 2.2, 0.22),
	},
}

-- XL10: rainbow-edged bolt kept to three hues (violet / white / pink); star burst of 12 rays in 3 colours.
S.profiles.XL10 = {
	core = { mesh = "Fx_Diamond", aim = "y", size = Vector3.new(0.55, 1.4, 0.45), color = P.XL10.accent },
	trails = {
		trail(P.XL10.accent, P.XL10.body, 0.4, 2.2, 0.22),
		trail(P.XL10.glow, P.XL10.glow, 0.2, 1.8, 0.2, 0.32),
		trail(P.XL10.body, P.XL10.body, 0.2, 1.8, 0.2, -0.32),
	},
	impact = { star("Fx_Star8", 3.4, { P.XL10.accent, P.XL10.glow, P.XL10.body }, 0.05, 0.25) },
	emitters = {
		{ -- 12 rays = 3 layers x 4 star particles, one hue each, streaks along their travel
			texture = "sparkles",
			color = P.XL10.body,
			size = { { 0, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
			lifetime = 0.28,
			speed = 14,
			spread = 360,
			drag = 3,
			burst = 4,
			spark = true,
		},
		{
			texture = "sparkles",
			color = P.XL10.accent,
			size = { { 0, 1.1 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
			lifetime = 0.26,
			speed = 11,
			spread = 360,
			drag = 3,
			burst = 4,
			spark = true,
		},
		{
			texture = "sparkles",
			color = P.XL10.glow,
			size = { { 0, 0.9 }, { 1, 0 } },
			transparency = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } },
			lifetime = 0.3,
			speed = 17,
			spread = 360,
			drag = 3,
			burst = 4,
			spark = true,
		},
		glow(P.XL10.glow, 0.6, 2.2, 0.22),
	},
}

-- XL11: gold arrow-wedge bolt, gold spark burst.
S.profiles.XL11 = {
	core = { mesh = "Fx_Diamond", aim = "y", size = Vector3.new(0.5, 1.4, 0.38), color = P.XL11.accent },
	trails = { trail(P.XL11.glow, P.XL11.accent, 0.4, 2.2, 0.22) },
	impact = { star("Fx_Star4", 3.0, { P.XL11.glow, P.XL11.accent }, 0.05, 0.22) },
	emitters = {
		sparks({ P.XL11.glow, P.XL11.accent }, 8, 14, 0.3),
		glow(P.XL11.accent, 0.6, 2.2, 0.22),
	},
}

-- Styles builder arguments: name, shape, main, streak, ring, accent, flash (RarityStyles.style).
S.Styles = {
	XL07 = { "Sunder", "Axe", "F5E6C8", "FF6B35", "FF6B35", "8C1D18", "F5E6C8" },
	XL08 = { "Overgrowth", "Leaf", "6EDC6A", "C5F0A4", "6EDC6A", "2D6A3E", "C5F0A4" },
	XL09 = { "Nexus", "Orb", "D9E6FF", "5CC8FF", "5CC8FF", "1B4FA0", "D9E6FF" },
	XL10 = { "Prism", "Diamond", "FFFFFF", "FF8AF4", "7C4DFF", "7C4DFF", "FFFFFF" },
	XL11 = { "Vault", "Diamond", "FFD34D", "FFE9A0", "FFD34D", "3A4A5C", "FFE9A0" },
}

-- Floating accents ---------------------------------------------------------------------------------------------------
-- height = studs above the die CENTRE (a 4-stud die: top face at +2). spin / bob in seconds per revolution / period.
-- low = "static": the Low tier and reduced motion hold the pose (no spin, no bob).

S.Accents = {
	XL07 = {
		groups = {
			{ -- single tilted axe (no ring, no cross): haft, one blade, glowing edge
				name = "axe",
				height = 4.6,
				bob = { 0.2, 2.4 },
				spin = 10,
				tilt = 25,
				parts = {
					{ kind = "Block", size = { 0.12, 1.25, 0.12 }, pos = { 0, 0, 0 }, color = P.XL07.body },
					{
						kind = "Wedge",
						size = { 0.12, 0.6, 0.55 },
						pos = { 0, 0.42, 0.33 },
						rot = { 0, 0, 0 },
						color = P.XL07.accent,
					},
					{ kind = "Block", size = { 0.07, 0.62, 0.07 }, pos = { 0, 0.42, 0.62 }, color = P.XL07.glow },
				},
			},
			{ -- 5-pip counter, one pip per hit since the proc, orbiting 4 s/rev at radius 1.6
				name = "counter",
				height = 4.1,
				orbit = { n = 5, radius = 1.6, period = 4 },
				parts = {
					{ kind = "Ball", size = { 0.25, 0.25, 0.25 }, color = P.XL07.glow, pip = 1 },
					{ kind = "Ball", size = { 0.25, 0.25, 0.25 }, color = P.XL07.glow, pip = 2 },
					{ kind = "Ball", size = { 0.25, 0.25, 0.25 }, color = P.XL07.glow, pip = 3 },
					{ kind = "Ball", size = { 0.25, 0.25, 0.25 }, color = P.XL07.glow, pip = 4 },
					{ kind = "Ball", size = { 0.25, 0.25, 0.25 }, color = P.XL07.accent, pip = 5 },
				},
			},
		},
	},
	XL08 = {
		groups = {
			{ -- seedling: stem + two leaves
				name = "seedling",
				height = 3.9,
				bob = { 0.2, 2.4 },
				spin = 12,
				parts = {
					{ kind = "Block", size = { 0.07, 0.55, 0.07 }, pos = { 0, -0.1, 0 }, color = P.XL08.glow },
					{
						kind = "Ball",
						size = { 0.4, 0.1, 0.22 },
						pos = { 0.2, 0.2, 0 },
						rot = { 0, 0, 25 },
						color = P.XL08.accent,
					},
					{
						kind = "Ball",
						size = { 0.34, 0.1, 0.2 },
						pos = { -0.17, 0.12, 0 },
						rot = { 0, 0, -28 },
						color = P.XL08.glow,
					},
				},
			},
		},
		-- Vine leaves climb the die as growth rises: a fixed list of anchors (die-local studs, die half size 2), NOT 4-fold
		-- symmetric. Count visible = Logic.vineLeaves(density); Low tier shows the first 6.
		vines = {
			mesh = "Fx_Diamond",
			size = 0.45,
			colors = { P.XL08.glow, P.XL08.accent },
			anchors = {
				{ -2.1, 1.2, -1.0 },
				{ -1.2, 2.1, 0.9 },
				{ 0.4, 2.1, -1.6 },
				{ 2.1, 0.8, 1.4 },
				{ 1.5, -0.2, 2.1 },
				{ -2.1, -0.9, 1.7 },
				{ -0.6, 0.3, -2.1 },
				{ 1.9, 1.7, -0.6 },
				{ 0.9, 2.1, 1.7 },
				{ -1.8, 2.1, -1.3 },
				{ 2.1, -1.1, -1.0 },
				{ -1.0, -1.6, 2.1 },
			},
			drift = {
				every = 3,
				layer = chips(
					P.XL08.glow,
					2,
					2.5,
					1.2,
					{ accel = Vector3.new(0, -2, 0), size = { { 0, 0.3 }, { 1, 0 } } }
				),
			},
		},
	},
	XL09 = {
		groups = {
			{ -- linked-nodes orb: hub + 6 nodes on the hexagon + 3 spokes through the hub (no inner chords = no hexagram)
				name = "orb",
				height = 4.2,
				bob = { 0.15, 3 },
				spin = 6,
				tilt = 20,
				parts = {
					{ kind = "Ball", size = { 0.34, 0.34, 0.34 }, pos = { 0, 0, 0 }, color = P.XL09.accent },
					{ kind = "Ball", size = { 0.2, 0.2, 0.2 }, pos = { 0.8, 0, 0 }, color = P.XL09.glow },
					{ kind = "Ball", size = { 0.2, 0.2, 0.2 }, pos = { 0.4, 0, 0.693 }, color = P.XL09.glow },
					{ kind = "Ball", size = { 0.2, 0.2, 0.2 }, pos = { -0.4, 0, 0.693 }, color = P.XL09.glow },
					{ kind = "Ball", size = { 0.2, 0.2, 0.2 }, pos = { -0.8, 0, 0 }, color = P.XL09.glow },
					{ kind = "Ball", size = { 0.2, 0.2, 0.2 }, pos = { -0.4, 0, -0.693 }, color = P.XL09.glow },
					{ kind = "Ball", size = { 0.2, 0.2, 0.2 }, pos = { 0.4, 0, -0.693 }, color = P.XL09.glow },
					{
						kind = "Block",
						size = { 1.6, 0.04, 0.04 },
						pos = { 0, 0, 0 },
						rot = { 0, 0, 0 },
						color = P.XL09.glow,
						alpha = 0.35,
					},
					{
						kind = "Block",
						size = { 1.6, 0.04, 0.04 },
						pos = { 0, 0, 0 },
						rot = { 0, 60, 0 },
						color = P.XL09.glow,
						alpha = 0.35,
					},
					{
						kind = "Block",
						size = { 1.6, 0.04, 0.04 },
						pos = { 0, 0, 0 },
						rot = { 0, 120, 0 },
						color = P.XL09.glow,
						alpha = 0.35,
					},
				},
			},
		},
	},
	XL10 = {
		groups = {
			{ -- faceted 3-colour crystal: three tall diamonds leaning around one axis (violet / white / pink)
				name = "prism",
				height = 4.4,
				bob = { 0.15, 3 },
				spin = 6,
				parts = {
					{
						kind = "Mesh",
						mesh = "Fx_Diamond",
						size = { 0.34, 1.0, 0.3 },
						pos = { 0.14, 0, 0 },
						rot = { 0, 0, -8 },
						color = P.XL10.body,
					},
					{
						kind = "Mesh",
						mesh = "Fx_Diamond",
						size = { 0.34, 1.0, 0.3 },
						pos = { -0.07, 0, 0.12 },
						rot = { 8, 120, 0 },
						color = P.XL10.accent,
					},
					{
						kind = "Mesh",
						mesh = "Fx_Diamond",
						size = { 0.34, 1.0, 0.3 },
						pos = { -0.07, 0, -0.12 },
						rot = { -8, 240, 0 },
						color = P.XL10.glow,
					},
				},
			},
		},
	},
	XL11 = {
		groups = {
			{ -- vault wheel: rim + 5 spokes + a single coin hub, faces the camera and spins in its own plane (8 s/rev)
				name = "wheel",
				height = 4.3,
				bob = { 0.12, 3 },
				spin = 8,
				face = true,
				parts = {
					{
						kind = "Mesh",
						mesh = "Fx_Ring",
						size = { 1.0, 0.07, 1.0 },
						pos = { 0, 0, 0 },
						rot = { 90, 0, 0 },
						color = P.XL11.accent,
					},
					{
						kind = "Cyl",
						size = { 0.08, 0.34, 0.34 },
						pos = { 0, 0, 0 },
						rot = { 0, 90, 0 },
						color = P.XL11.accent,
					},
					{
						kind = "Block",
						size = { 0.06, 0.42, 0.06 },
						pos = { 0, 0.26, 0 },
						rot = { 0, 0, 0 },
						color = P.XL11.glow,
					},
					{
						kind = "Block",
						size = { 0.06, 0.42, 0.06 },
						pos = { 0.247, 0.08, 0 },
						rot = { 0, 0, -72 },
						color = P.XL11.glow,
					},
					{
						kind = "Block",
						size = { 0.06, 0.42, 0.06 },
						pos = { 0.153, -0.21, 0 },
						rot = { 0, 0, -144 },
						color = P.XL11.glow,
					},
					{
						kind = "Block",
						size = { 0.06, 0.42, 0.06 },
						pos = { -0.153, -0.21, 0 },
						rot = { 0, 0, -216 },
						color = P.XL11.glow,
					},
					{
						kind = "Block",
						size = { 0.06, 0.42, 0.06 },
						pos = { -0.247, 0.08, 0 },
						rot = { 0, 0, -288 },
						color = P.XL11.glow,
					},
				},
			},
		},
	},
}

-- Cues ------------------------------------------------------------------------------------------------------------------

-- Merge cues (0.35-0.8 s, at the die's top). ring = flat expanding ring; fan = `count` Neon pieces thrown out on a ring
-- (shape mesh key or "Coin"/"Ball"); emitters = layered particles.
S.Merge = {
	XL07 = { -- crack flash: starburst ring + 6 shard sparks
		dur = 0.35,
		ring = { color = P.XL07.glow, radius = 2.8 },
		star = { mesh = "Fx_Star8", color = P.XL07.accent, size = 3.4 },
		emitters = { sparks({ P.XL07.accent, P.XL07.glow }, 6, 12, 0.35) },
	},
	XL08 = { -- bloom: 6 petals + ring + 8 sparkles
		dur = 0.8,
		ring = { color = P.XL08.glow, radius = 2.4 },
		fan = {
			mesh = "Fx_Diamond",
			count = 6,
			size = 0.7,
			from = 0.2,
			to = 1.2,
			colors = { P.XL08.accent, P.XL08.glow },
			lift = 0.4,
			spin = 0.6,
		},
		emitters = { sparks({ P.XL08.accent, P.XL08.glow }, 8, 6, 0.8, { accel = Vector3.new(0, 1.5, 0), drag = 2 }) },
	},
	XL09 = { -- web flash: ring + 6 node sparks on the hexagon
		dur = 0.35,
		ring = { color = P.XL09.glow, radius = 2.8 },
		fan = {
			mesh = "Fx_Orb",
			count = 6,
			size = 0.3,
			from = 0.4,
			to = 2.2,
			colors = { P.XL09.accent },
			lift = 0.2,
			spin = 0,
		},
		emitters = { sparks({ P.XL09.accent, P.XL09.glow }, 6, 10, 0.3) },
	},
	XL10 = { -- spectrum flash: ring + 12 sparks in 3 hues
		dur = 0.35,
		ring = { color = P.XL10.glow, radius = 3 },
		star = { mesh = "Fx_Star8", color = P.XL10.accent, size = 3.6 },
		emitters = {
			sparks({ P.XL10.body }, 4, 11, 0.35),
			sparks({ P.XL10.accent }, 4, 9, 0.35),
			sparks({ P.XL10.glow }, 4, 13, 0.35),
		},
	},
	XL11 = { -- coin ring: 8 flat coins orbiting out to 2.4 studs
		dur = 0.6,
		ring = { color = P.XL11.accent, radius = 2.4 },
		fan = {
			mesh = "Coin",
			count = 8,
			size = 0.4,
			from = 0.4,
			to = 2.4,
			colors = { P.XL11.accent, P.XL11.glow },
			lift = 0.3,
			spin = 0.5,
		},
		emitters = { sparks({ P.XL11.glow, P.XL11.accent }, 6, 6, 0.5, { accel = Vector3.new(0, -6, 0) }) },
	},
}

S.Cues = {
	XL07 = {
		windup = { glow(P.XL07.glow, 0.4, 3.2, 0.3, { transparency = { { 0, 0.6 }, { 0.8, 0.1 }, { 1, 1 } } }) },
		debris = { sparks({ P.XL07.accent, P.XL07.glow, P.XL07.body }, 6, 9, 0.5, { accel = Vector3.new(0, -34, 0) }) },
		shock = { wave(P.XL07.glow, 4, 0.3) },
		crack = { segments = 3, width = 0.15, color = P.XL07.glow, hot = P.XL07.accent, widthScale = 0.9 },
		chunkColor = P.XL07.glow,
	},
	XL08 = { pulse = { ring = P.XL08.glow, radius = 3.2, dur = 0.4 }, settle = 0.1, tag = P.XL08.accent },
	XL09 = {
		strand = { color = P.XL09.glow, pulse = P.XL09.accent, node = P.XL09.accent },
		form = { glow(P.XL09.glow, 1, 4.5, 0.3, { transparency = { { 0, 0.5 }, { 1, 1 } } }) },
		bounce = { sparks({ P.XL09.accent, P.XL09.glow }, 5, 8, 0.25) },
	},
	XL10 = {
		spectrum = { P.XL10.body, P.XL10.accent, P.XL10.glow }, -- beam gradient: violet, white, pink
		charge = { radius0 = 2.2, radius1 = 0.4, color = P.XL10.glow },
		flash = { sparks({ P.XL10.accent, P.XL10.glow }, 6, 8, 0.3), glow(P.XL10.accent, 0.8, 3, 0.3) },
		lock = { color = P.XL10.accent, bar = P.XL10.body, grey = hex("9AA0AA") },
		bounce = { sparks({ hex("9AA0AA"), P.XL10.accent }, 4, 6, 0.25) }, -- grey puff where a beam bounces off a locked die
		-- dice a Prism re-fires (server: every timer ability except Prism/Doomsday); visual guess for the fan, the flash follows Pr.cells
		refire = { E04 = true, E07 = true, L07 = true, XS01 = true, XE13 = true, XE14 = true, XM02 = true },
	},
	XL11 = {
		sparkle = { flight = 0.5, colors = { P.XL11.glow, P.XL11.accent } },
		emit = { sparks({ P.XL11.glow, P.XL11.accent }, 6, 5, 0.5, { accel = Vector3.new(0, 3, 0), drag = 2 }) },
		tag = { text = "+5%", color = P.XL11.glow },
		badge = { text = "-15%", color = P.XL11.accent },
	},
}

-- Authoring checks (run at register; also by the spec) -------------------------------------------------------------------

function S.validate(): string?
	local specs: { [string]: { { [string]: any } } } = {}
	for id, p in S.profiles do
		specs[id .. ".profile"] = p.emitters
	end
	for id, m in S.Merge do
		specs[id .. ".merge"] = m.emitters
	end
	for id, c in S.Cues do
		for name, v in c do
			if type(v) == "table" and v[1] ~= nil and type(v[1]) == "table" and v[1].texture ~= nil then
				specs[id .. "." .. name] = v
			end
		end
	end
	for name, layers in specs do
		local err = FxCore.validateSpec(layers)
		if err then
			return name .. ": " .. err
		end
	end
	for id, acc in S.Accents do
		for _, g in acc.groups do
			if #g.parts > 12 then
				return id .. " group " .. g.name .. " has more than 12 parts"
			end
		end
	end
	return nil
end

-- One call from NewDiceStyles: fills its profile / builder registry (builders run later inside RarityStyles.merge).
function S.register(registry: any)
	local err = S.validate()
	if err then
		error("StylesLegendaries: " .. err, 2)
	end
	for id, profile in S.profiles do
		registry.profiles[id] = profile
		local a = S.Styles[id]
		registry.Registry[id] = function(style: any, _curve: any)
			return style(id, a[1], a[2], a[3], a[4], a[5], a[6], a[7])
		end
	end
end

return S
