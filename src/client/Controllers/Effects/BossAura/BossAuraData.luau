--!strict
-- Boss aura data (pure, headless-testable). Only the SPECIAL boss (the one that drops the die) has an aura; normal bosses have none.
-- r17 (readable at the real game camera, shaped like the owner's sheets): a low saturated haze at the FEET (world space), accents /
-- stars / coins / motes scattered on an ellipsoid shell ALL AROUND the body (host "halo": sides, top, behind), short curved tapered
-- STREAKS sweeping up and out, plus wide additive ribbon `trail`s spiralling the body (BossAura.Step). Authored for a 7-stud boss
-- (height); sizes and speeds are multiplied by e.size / height.
-- Rules: rate * lifetime.min >= 3; no white; transparency ramps end at 1 (invisible); <= 60 live Full, <= 30 Low.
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
	host: string?, -- world-space holder: "feet" (ground pool disc) | "point" (feet centre) | "halo" (ellipsoid around the body); absent = on the torso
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
	solid: boolean?, -- transparency holds at `transparency` to 80% of life, clear at the end (coins, readable on the pale floor)
	hold: boolean?, -- transparency holds at transparency to 20% of life, ~mid at 70%, 1 at the end (reads on light floors)
	var: number?, -- per-particle size variance as a fraction of `size` (NumberSequence envelope)
	orient: string?, -- Enum.ParticleOrientation name ("VelocityParallel" for streaks, "VelocityPerpendicular" for flat ground sprites)
}
export type Aura = {
	height: number,
	anchor: string, -- Motor6D name whose Part1 carries the emitters
	ramp: { { number } }, -- { { seconds, factor } }
	cull: { distance: number, hysteresis: number },
	layers: { Layer },
	streams: { Layer }, -- r25 ribbon bodies: an orbiting invisible host carries one world-space smoke emitter each (Low uses the first 2)
	trail: { { Color3 } }, -- two 3-stop ramps; ribbon i uses [(i - 1) % 2 + 1]
	trailWidth: number?, -- ribbon width in studs at the head (authoring height), default 1.2
	trailLife: number?, -- seconds a ribbon segment lives, default 1.1
	trailGlow: number?, -- ribbon LightEmission, default 0.35 (additive vanishes on the light arena floor)
	feetDrop: number?, -- studs from the anchor down to the feet at authoring height (default height / 2)
	feetSize: number?, -- side of the ground-pool disc, default 5
	halo: Vector3?, -- size of the ellipsoid shell the "halo" layers spawn on, default 7 x 8 x 7
	haloLift: number?, -- studs the halo centre sits above the torso anchor, default 0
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

-- A body layer on the ellipsoid shell: radial outward drift, upward accel, scattered all around the boss (world space, trails the walk).
local function shell(o: any): Layer
	local l: any = {
		host = "halo",
		shape = "Sphere",
		shapeStyle = "Surface",
		spread = 25,
		zOffset = 3,
		grow = 1,
		accel = Vector3.new(0, 0.9, 0),
	}
	for k, v in o do
		l[k] = v
	end
	return L(l)
end

local function C(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function stops(a: Color3, b: Color3, c: Color3): { Color3 }
	return { a, b, c }
end

-- One smoke stream (the ribbon body): a world-space CurlSmoke emitter on an orbiting host, so the puffs it leaves form a wide soft curved band.
-- 3-stop ramp pale -> saturated -> dark, blended (low emission) so it reads on the pale floor, transparency 0.3 -> 0.5 -> 1, 0.9 -> 2.2 studs.
local function stream(colors: { Color3 }, tex: string): Layer
	return L({
		role = "STREAM",
		tex = tex,
		space = "world",
		rate = 11,
		lifetime = { 1.2, 1.6 },
		size = 2.2,
		grow = 0.4,
		speed = 0.3,
		colors = colors,
		transparency = 0.3,
		lightEmission = 0.3,
		rotSpeed = { -60, 60 },
	})
end


local RAMP = { { 0, 0.3 }, { 0.5, 0.65 }, { 1.5, 1 } }
local CULL = { distance = 80, hysteresis = 8 }

-- r25 (budget W-028: <= 150 live Full, <= 75 Low, <= 8 emitters per boss; the 3 thin core Trails are extra). Ribbon bodies are 4 smoke streams;
-- sizes at the 7-stud authoring height: motes 0.4-0.6, stars 0.4-0.9, coins 0.5 opaque, floor haze ring 8 studs across (< 1 stud tall).
local Data: { [string]: Aura } = {
	-- Goblin King (treasure): gold / amber smoke streams, opaque gold coins, small sparkles, gold dust ring + thin gold ring on the floor.
	GoblinKing = {
		height = 7,
		feetDrop = 1.65, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		feetSize = 8,
		trailWidth = 0.3,
		trailGlow = 0.5,
		trailLife = 1.2,
		trail = { -- bright thin core line over the amber smoke
			stops(C(255, 215, 90), C(255, 190, 60), C(255, 235, 160)),
			stops(C(255, 205, 80), C(250, 175, 45), C(255, 225, 140)),
		},
		streams = {
			stream(stops(C(255, 225, 130), C(235, 160, 35), C(140, 80, 15)), "FxTex_CurlSmoke1"),
			stream(stops(C(255, 215, 110), C(225, 150, 30), C(120, 70, 10)), "FxTex_CurlSmoke2"),
			stream(stops(C(255, 225, 130), C(235, 160, 35), C(140, 80, 15)), "FxTex_CurlSmoke2"),
			stream(stops(C(255, 215, 110), C(225, 150, 30), C(120, 70, 10)), "FxTex_CurlSmoke1"),
		},
		layers = {
			L({ -- 1 glowing gold dust ring on the floor (all round, flat)
				role = "GLOW",
				tex = "FxTex_CurlSmoke2",
				host = "feet",
				rate = 5,
				lifetime = { 2.4, 3 },
				size = 3.4,
				var = 0.25,
				grow = 0.6,
				speed = 0.1,
				colors = stops(C(245, 205, 100), C(232, 184, 74), C(190, 140, 40)),
				transparency = 0.25,
				lightEmission = 0.25,
				shape = "Disc",
				shapeStyle = "Surface",
				spread = 0,
				orient = "VelocityPerpendicular",
				rotSpeed = { -15, 15 },
			}),
			L({ -- 2 thin gold ring on the ground (flat)
				role = "GLOW",
				tex = "FxTex_RingThin",
				host = "point",
				rate = 1.5,
				lifetime = { 3, 3.4 },
				size = 7,
				grow = 0.6,
				speed = 0.1,
				colors = stops(C(255, 225, 120), C(250, 195, 70), C(230, 155, 40)),
				transparency = 0.3,
				lightEmission = 0.6,
				hold = false,
				spread = 0,
				orient = "VelocityPerpendicular",
			}),
			shell({ -- 3 opaque gold coins around the body, saturated gold (no pale fade)
				role = "CORE",
				tex = "FxTex_M05_Coin",
				rate = 6,
				lifetime = { 2.4, 3 },
				size = 0.5,
				var = 0.12,
				speed = 1,
				colors = stops(C(255, 205, 70), C(240, 170, 30), C(220, 140, 20)),
				transparency = 0.1,
				solid = true,
				lightEmission = 0.3,
				rotSpeed = { -70, 70 },
			}),
			shell({ -- 4 many small 4-point gold sparkles (half the old size)
				role = "SPARKS",
				tex = "FxTex_Sparkle4",
				rate = 20,
				lifetime = { 1.6, 2.2 },
				size = 0.28,
				var = 0.5,
				speed = 1.4,
				colors = stops(C(255, 225, 110), C(255, 195, 50), C(245, 160, 20)),
				transparency = 0,
				lightEmission = 0.8,
				rotSpeed = { -40, 40 },
			}),
		},
	},
	-- Cursed King (void): broad indigo smoke streams, 60 magenta motes, a black-purple haze ring at the feet.
	CursedKing = {
		height = 7,
		feetSize = 8.4, -- rim radius 4.2, clear of the body and wider
		feetDrop = 2.75, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		trailWidth = 0.3,
		trailGlow = 0.55,
		trailLife = 1.2,
		trail = {
			stops(C(150, 130, 250), C(122, 106, 240), C(90, 70, 210)),
			stops(C(170, 150, 252), C(140, 118, 245), C(100, 78, 220)),
		},
		streams = {
			stream(stops(C(150, 135, 245), C(90, 74, 208), C(42, 26, 122)), "FxTex_CurlSmoke1"),
			stream(stops(C(170, 150, 250), C(108, 84, 224), C(50, 30, 140)), "FxTex_CurlSmoke2"),
			stream(stops(C(150, 135, 245), C(90, 74, 208), C(42, 26, 122)), "FxTex_CurlSmoke2"),
			stream(stops(C(170, 150, 250), C(108, 84, 224), C(50, 30, 140)), "FxTex_CurlSmoke1"),
		},
		layers = {
			L({ -- 1 flat black-purple haze ring at the feet (all round, < 1 stud tall)
				role = "GLOW",
				tex = "FxTex_CurlSmoke2",
				host = "feet",
				rate = 5,
				lifetime = { 2.4, 3 },
				size = 3.8,
				var = 0.25,
				grow = 0.7,
				speed = 0.1,
				colors = stops(C(84, 40, 150), C(62, 26, 118), C(44, 16, 84)), -- violet-black: pure black-purple reads as a brown smear on the tan floor
				transparency = 0.3,
				lightEmission = 0,
				shape = "Disc",
				shapeStyle = "Surface",
				spread = 0,
				orient = "VelocityPerpendicular",
				rotSpeed = { -20, 20 },
			}),
			L({ -- 2 faint taller black-purple layer behind the torso (underlay for the streams)
				role = "GLOW",
				tex = "FxTex_CurlSmoke1",
				host = "feet",
				rate = 2,
				lifetime = { 2.6, 3.2 },
				size = 3.4,
				grow = 0.6,
				speed = 1.4,
				colors = stops(C(62, 28, 118), C(46, 18, 90), C(34, 12, 66)),
				transparency = 0.5,
				lightEmission = 0,
				shape = "Disc",
				accel = Vector3.new(0, 1.1, 0),
				spread = 15,
				rotSpeed = { -15, 15 },
			}),
			shell({ -- 3 magenta motes all around, saturated, held opaque
				role = "GLOW",
				tex = "FxTex_SoftGlow",
				rate = 26,
				lifetime = { 2, 2.6 },
				size = 0.5,
				var = 0.3,
				speed = 1.3,
				colors = stops(C(255, 110, 235), C(235, 50, 210), C(170, 30, 165)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.5,
			}),
			shell({ -- 4 a few small magenta 4-point glints
				role = "SPARKS",
				tex = "FxTex_Sparkle4",
				rate = 2,
				lifetime = { 2, 2.6 },
				size = 0.4,
				var = 0.4,
				speed = 1.2,
				colors = stops(C(255, 150, 245), C(225, 80, 235), C(160, 50, 200)),
				transparency = 0,
				lightEmission = 0.8,
				rotSpeed = { -40, 40 },
			}),
		},
	},
	-- Court Jester (illusion): cyan + lavender smoke streams, mist body, saturated stars / diamonds (cyan, lavender, pink, magenta), cyan + lavender haze ring.
	CourtJester = {
		height = 7,
		feetDrop = 3.1, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		feetSize = 8,
		trailWidth = 0.3,
		trailGlow = 0.5,
		trailLife = 1.2,
		trail = {
			stops(C(170, 240, 255), C(70, 205, 255), C(60, 130, 240)),
			stops(C(215, 185, 255), C(160, 120, 250), C(105, 70, 220)),
		},
		streams = {
			stream(stops(C(190, 245, 255), C(60, 200, 250), C(40, 110, 215)), "FxTex_CurlSmoke1"),
			stream(stops(C(225, 205, 255), C(150, 115, 245), C(90, 60, 200)), "FxTex_CurlSmoke2"),
			stream(stops(C(190, 245, 255), C(60, 200, 250), C(40, 110, 215)), "FxTex_CurlSmoke2"),
			stream(stops(C(225, 205, 255), C(150, 115, 245), C(90, 60, 200)), "FxTex_CurlSmoke1"),
		},
		layers = {
			L({ -- 1 cyan haze ring on the floor (all round)
				role = "GLOW",
				tex = "FxTex_CurlSmoke2",
				host = "feet",
				rate = 3,
				lifetime = { 2.4, 3 },
				size = 4,
				grow = 0.5,
				speed = 0.15,
				colors = stops(C(90, 215, 255), C(110, 170, 255), C(135, 120, 250)),
				transparency = 0.12,
				lightEmission = 0.2,
				shape = "Disc",
				shapeStyle = "Surface",
				accel = Vector3.new(0, 0.5, 0),
				spread = 20,
				rotSpeed = { -15, 15 },
			}),
			L({ -- 2 lavender mist body: softer, taller, rising around the feet
				role = "GLOW",
				tex = "FxTex_CurlSmoke1",
				host = "feet",
				rate = 3,
				lifetime = { 2.6, 3.2 },
				size = 4.5,
				grow = 0.5,
				speed = 0.4,
				colors = stops(C(200, 170, 255), C(170, 140, 250), C(140, 105, 240)),
				transparency = 0.3,
				lightEmission = 0.25,
				shape = "Disc",
				accel = Vector3.new(0, 1.2, 0),
				spread = 20,
				rotSpeed = { -15, 15 },
			}),
			shell({ -- 3 saturated 4-point stars of mixed sizes: pink -> cyan -> lavender
				role = "CORE",
				tex = "FxTex_Star4",
				rate = 16,
				lifetime = { 2.2, 3 },
				size = 0.6,
				var = 0.6,
				speed = 1,
				colors = stops(C(255, 90, 205), C(60, 205, 255), C(160, 120, 255)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.35,
				rotSpeed = { -30, 30 },
			}),
			shell({ -- 4 glowing diamonds: magenta to cyan
				role = "SPARKS",
				tex = "FxTex_Chip",
				rate = 8,
				lifetime = { 2.2, 2.8 },
				size = 0.55,
				var = 0.3,
				speed = 1.2,
				colors = stops(C(255, 60, 190), C(40, 225, 255), C(230, 70, 220)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.5,
				rotSpeed = { -120, 120 },
			}),
		},
	},
}
return table.freeze(Data)
