--!strict
-- Boss aura data (pure, headless-testable). Only the SPECIAL boss (the one that drops the die) has an aura; normal bosses have none.
-- r15 (owner: "fumes" -> dynamic lines and particles): 1 thin ragged WISPS at the silhouette,
-- 2 low FEET MIST (world space), 3 ACCENT shards / diamonds / coins scattered all around, 4 SPARKS glints, 5 STREAKS (curved
-- arrow-like sweeps up and out), 6 MOTES / embers; plus `trail` ribbons orbiting the torso (BossAura.Step). Authored for a 7-stud boss
-- (height); sizes and speeds are multiplied by e.size / height.
-- Rules: rate * lifetime.min >= 3; no white; transparency ramps end at 1 (invisible).
export type Layer = {
	role: string, -- "CORE" | "GLOW" | "SPARKS" | "SMOKE-DUST" (Low keeps the first two by this order)
	tex: string, -- FxCore.EMITTER_TEXTURES key
	space: string, -- "local" (LockedToPart) | "world"
	rate: number,
	lifetime: { number }, -- { min, max }
	size: number, -- studs at the authoring height
	speed: number,
	transparency: number, -- start transparency (ends at 1)
	lightEmission: number,
	-- optional, read by the runtime (absent = old behaviour):
	colors: { Color3 }, -- 3-stop ramp over the particle life
	feet: boolean?, -- world-space ground-pool layer at the feet
	shape: string?, -- Enum.ParticleEmitterShape name
	shapeStyle: string?,
	shapeInOut: string?,
	accel: Vector3?,
	drag: number?,
	rotSpeed: { number }?, -- { min, max } deg/s
	spread: number?, -- SpreadAngle degrees (default 180)
	zOffset: number?,
	squash: number?,
	grow: number?, -- start size as a fraction of `size` (default 0.75 held / 0.5)
	hold: boolean?, -- transparency holds at transparency to 20% of life, ~mid at 70%, 1 at the end (reads on light floors)
	var: number?, -- per-particle size variance as a fraction of `size` (NumberSequence envelope)
	orient: string?, -- Enum.ParticleOrientation name ("VelocityParallel" for streaks)
}
export type Aura = {
	height: number,
	anchor: string, -- Motor6D name whose Part1 carries the emitters
	ramp: { { number } }, -- { { seconds, factor } }
	cull: { distance: number, hysteresis: number },
	layers: { Layer },
	trail: { { Color3 } }, -- two 3-stop ramps; ribbon i uses [(i - 1) % 2 + 1]
	feetDrop: number?, -- studs from the anchor down to the feet at authoring height (default height / 2)
	light: { color: Color3, range: number, brightness: number }?, -- soft PointLight, fades in with the ramp
}

-- Layer defaults: local space, held opaque (`hold`); `o` overrides any field.
local function L(o: any): Layer
	local l: any = { space = "local", transparency = 0.25, lightEmission = 0.15, hold = true }
	for k, v in o do
		l[k] = v
	end
	return l
end

local function C(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function stops(a: Color3, b: Color3, c: Color3): { Color3 }
	return { a, b, c }
end

-- p = the boss's look. Accents/sparks/motes are saturated, spread around the whole body and above the
-- head (sphere volume + upward drift); wisps hug the silhouette edge; the feet mist is world space so it trails the walk.
local function stack(p: any): { Layer }
	return {
		L({ -- 1 WISPS: thin ragged curls at the silhouette edge
			role = "GLOW",
			tex = p.wisp,
			rate = p.wispRate or 3,
			lifetime = { 2.4, 3.2 },
			size = 5.5,
			grow = 0.5,
			speed = 1.1,
			colors = p.wispC,
			transparency = p.wispT or 0.5,
			lightEmission = 0.05,
			shape = "Cylinder",
			shapeStyle = "Surface",
			accel = Vector3.new(0, 0.8, 0),
			drag = 0.3,
			rotSpeed = { -15, 15 },
			spread = 60,
			zOffset = -2,
		}),
		L({ -- 2 FEET MIST: low, world space, rises a little
			role = "GLOW",
			tex = p.mist,
			rate = p.mistRate or 4,
			lifetime = { 2, 2.8 },
			size = p.mistSize or 6,
			grow = 0.45,
			speed = 0.7,
			colors = p.mistC,
			transparency = p.mistT or 0.45,
			lightEmission = 0.08,
			space = "world",
			feet = true,
			shape = "Disc",
			accel = Vector3.new(0, 0.7, 0),
			spread = 90,
			rotSpeed = { -15, 15 },
		}),
		L({ -- 3 ACCENT: shards / diamonds / coins, varied sizes, spinning, all around the body
			role = "CORE",
			tex = p.accent,
			rate = p.accentRate or 4,
			lifetime = { 2.2, 3 },
			size = p.accentSize or 1.1,
			var = 0.45,
			grow = 1,
			speed = 2.5,
			colors = p.accentC,
			transparency = p.accentT or 0,
			lightEmission = p.accentLE or 0.45,
			shape = "Sphere",
			shapeStyle = "Volume",
			accel = Vector3.new(0, 0.8, 0),
			rotSpeed = { -150, 150 },
			spread = 180,
			zOffset = 3,
		}),
		L({ -- 4 SPARKS: glints / stars
			role = "SPARKS",
			tex = p.spark,
			rate = p.sparkRate or 4,
			lifetime = { 1.5, 2.3 },
			size = 0.88,
			var = 0.4,
			grow = 1,
			speed = 3,
			colors = p.sparkC,
			transparency = 0,
			lightEmission = p.sparkLE or 0.5,
			shape = "Sphere",
			shapeStyle = "Volume",
			accel = Vector3.new(0, 1.2, 0),
			rotSpeed = { -180, 180 },
			spread = 180,
			zOffset = 3,
		}),
		L({ -- 5 STREAKS: thin curved arrows sweeping up and out (velocity-aligned, gravity bends them upward)
			role = "SMOKE-DUST",
			tex = p.streak or "FxTex_ThinStreak",
			rate = 8,
			lifetime = { 0.9, 1.3 },
			size = 3.2,
			var = 0.3,
			grow = 1,
			speed = 4.5,
			colors = p.streakC,
			transparency = 0,
			lightEmission = 0.7,
			hold = false,
			shape = "Cylinder",
			shapeStyle = "Surface",
			accel = Vector3.new(0, 5, 0),
			drag = 0.4,
			spread = 15,
			orient = "VelocityParallel",
			zOffset = 2,
		}),
		L({ -- 6 MOTES / embers: tiny, many, drifting up
			role = "SPARKS",
			tex = p.mote,
			rate = p.moteRate or 4,
			lifetime = { 1.6, 2.4 },
			size = p.moteSize or 0.58,
			var = 0.5,
			grow = 1,
			speed = 2,
			colors = p.moteC,
			transparency = 0.1,
			lightEmission = 0.6,
			shape = "Sphere",
			shapeStyle = "Volume",
			accel = Vector3.new(0, 1.6, 0),
			rotSpeed = { -90, 90 },
			spread = 180,
			zOffset = 2,
		}),
	}
end

local RAMP = { { 0, 0.25 }, { 0.5, 0.6 }, { 1.5, 1 } } -- clearly smaller/thinner at t1 than at 1.5 s+
local CULL = { distance = 80, hysteresis = 8 }

local Data: { [string]: Aura } = {
	-- Goblin King (treasure): golden dust wisps + small coins + thin glints + gold/pale-gold ribbons + floor swirl.
	GoblinKing = {
		height = 7,
		feetDrop = 1.65, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		light = { color = C(255, 194, 74), range = 14, brightness = 0.8 },
		trail = {
			stops(C(255, 205, 60), C(235, 140, 10), C(170, 90, 5)),
			stops(C(255, 240, 150), C(255, 185, 30), C(200, 110, 5)),
		},
		layers = stack({
			wisp = "FxTex_CurlSmoke1",
			wispC = stops(C(240, 175, 50), C(215, 135, 20), C(150, 90, 10)),
			wispT = 0.45,
			mist = "FxTex_Spiral",
			mistC = stops(C(250, 210, 110), C(225, 165, 50), C(170, 115, 30)),
			mistSize = 5.5,
			mistT = 0.5,
			accent = "FxTex_R07_Coin2",
			accentC = stops(C(255, 225, 90), C(250, 190, 30), C(210, 140, 10)),
			accentSize = 1.1,
			accentRate = 5,
			accentLE = 0.3,
			spark = "FxTex_R07_Glint2",
			sparkC = stops(C(255, 245, 190), C(255, 205, 50), C(225, 160, 20)),
			streakC = stops(C(255, 235, 140), C(250, 190, 40), C(190, 120, 15)),
			mote = "FxTex_Ember",
			moteC = stops(C(255, 235, 130), C(255, 190, 40), C(200, 120, 10)),
		}),
	},
	-- Cursed King (void): dark indigo wisps + indigo ribbons + magenta motes (no shards).
	CursedKing = {
		height = 7,
		feetDrop = 2.75, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		light = { color = C(106, 63, 181), range = 10, brightness = 0.6 },
		trail = {
			stops(C(255, 130, 235), C(150, 70, 230), C(60, 40, 160)),
			stops(C(140, 120, 255), C(75, 58, 200), C(40, 25, 120)),
		},
		layers = stack({
			wisp = "FxTex_CurlSmoke2",
			wispC = stops(C(70, 40, 125), C(26, 8, 48), C(20, 6, 40)),
			wispT = 0.45,
			mist = "FxTex_Spiral",
			mistC = stops(C(90, 60, 170), C(59, 42, 158), C(30, 15, 70)),
			mistT = 0.5,
			accent = "FxTex_Wisp1",
			accentC = stops(C(110, 90, 220), C(59, 42, 158), C(40, 25, 120)),
			accentSize = 1.7,
			accentT = 0.35,
			accentLE = 0.2,
			spark = "FxTex_SoftGlow",
			sparkC = stops(C(255, 130, 235), C(255, 61, 218), C(200, 40, 180)),
			sparkLE = 0.6,
			streakC = stops(C(130, 110, 240), C(75, 58, 200), C(40, 25, 120)),
			mote = "FxTex_Ember",
			moteC = stops(C(255, 130, 235), C(255, 61, 218), C(200, 40, 180)),
		}),
	},
	-- Court Jester (illusion): cyan + lavender ribbons and mist, soft stars only.
	CourtJester = {
		height = 7,
		feetDrop = 3.1, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		light = { color = C(150, 200, 255), range = 14, brightness = 0.5 },
		trail = {
			stops(C(190, 245, 255), C(111, 231, 255), C(80, 150, 240)),
			stops(C(215, 195, 255), C(183, 156, 255), C(110, 80, 210)),
		},
		layers = stack({
			wisp = "FxTex_CurlSmoke1",
			wispC = stops(C(111, 231, 255), C(80, 190, 250), C(150, 110, 245)),
			wispT = 0.45,
			mist = "FxTex_Spiral",
			mistC = stops(C(190, 160, 255), C(140, 110, 230), C(90, 65, 175)),
			mistSize = 5,
			mistT = 0.5,
			accent = "FxTex_SoftGlow",
			accentC = stops(C(200, 245, 255), C(111, 231, 255), C(183, 156, 255)),
			accentSize = 1.2,
			spark = "FxTex_Star4",
			sparkC = stops(C(200, 245, 255), C(111, 231, 255), C(183, 156, 255)),
			streakC = stops(C(170, 240, 255), C(111, 200, 255), C(150, 110, 245)),
			mote = "FxTex_Star4",
			moteC = stops(C(225, 215, 255), C(183, 156, 255), C(120, 100, 210)),
			moteSize = 0.65,
		}),
	},
}
return table.freeze(Data)
