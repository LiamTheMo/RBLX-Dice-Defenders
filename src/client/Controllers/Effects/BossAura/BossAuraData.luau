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
	spread: number?, -- SpreadAngle degrees (default 1.1)
	zOffset: number?,
	squash: number?,
	grow: number?, -- start size as a fraction of `size` (default 0.75 held / 0.5)
	solid: boolean?, -- transparency holds at `transparency` to 80% of life, clear at the end (coins, readable on the pale floor)
	hold: boolean?, -- transparency holds at transparency to 20% of life, ~mid at 70%, 1 at the end (reads on light floors)
	near: number?, -- camera distance (studs) under which the particle size shrinks linearly to 50% (no head-sized sprites at close range)
	var: number?, -- per-particle size variance as a fraction of `size` (NumberSequence envelope)
	lock: boolean?, -- r37: world-holder particles move with the holder (haze stays centred on the feet while the boss walks)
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
	core: Color3, -- r31: light colour of the thin bright core Trail of every ribbon
	coreWidth: number?, -- core Trail width in studs (authoring height), default 0.3
	glowWidth: number?, -- soft glow Trail width, default 0.7
	glowLE: number?, -- glow Trail LightEmission, default 0.3 (low = deeper colour on a pale floor)
	glowT: { number }?, -- glow Trail transparency at 0 / 0.5 (ends at 1), default { 0.25, 0.55 }
	crescent: boolean?, -- r37: crescent ribbon path (per-ribbon radius / tilted plane / lifted), head wider than tail
	trailLife: number?, -- seconds a ribbon segment lives, default 1.1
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
local function stream(colors: { Color3 }, tex: string, o: any?): Layer
	local l: any = {
		role = "STREAM",
		tex = tex,
		space = "world",
		rate = 5,
		lifetime = { 1.0, 1.4 },
		size = 1.4,
		grow = 0.4,
		speed = 0.25,
		colors = colors,
		transparency = 0.35,
		lightEmission = 0.3,
		rotSpeed = { -60, 60 },
	}
	for k, v in o or {} do
		l[k] = v
	end
	return L(l)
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
		ramp = { { 0, 0.6 }, { 0.5, 0.8 }, { 1.5, 1 } }, -- r35: higher floor so the build-up coins show in the first 1.5 s
		haloLift = 1.2, -- r35: shell centred on the body (the low torso left it lopsided)
		cull = CULL,
		feetSize = 8.5,
		trailLife = 1.1,
		core = C(255, 226, 122), -- #FFE27A
		trail = { -- warm amber ribbons: bright gold head fading to deep amber, so they hold on the cream floor
			stops(C(232, 144, 12), C(208, 112, 4), C(184, 90, 0)), -- r35 deep amber #E8900C -> #B85A00 (pale yellow vanished on the cream floor)
			stops(C(236, 152, 20), C(210, 116, 6), C(184, 90, 0)),
		},
		streams = { -- r33: 2 amber floor-dust streams (the other 2 emitter slots became the base mist + glow disc)
			stream(
				stops(C(255, 215, 100), C(255, 201, 60), C(232, 160, 32)),
				"FxTex_CurlSmoke1",
				{ size = 1.3, transparency = 0.55 }
			),
			stream(
				stops(C(255, 205, 80), C(250, 190, 50), C(232, 160, 32)),
				"FxTex_CurlSmoke2",
				{ size = 1.3, transparency = 0.55 }
			),
		},
		layers = {
			L({ -- 1 thin gold ring on the ground (flat)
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
			L({ -- 2 low amber base mist on the floor, BLENDED #FFC93C -> #E8A020, transparency 0.45 -> 0.75 -> 1 (< 0.8 stud tall)
				role = "GLOW",
				tex = "FxTex_CurlSmoke2",
				host = "feet",
				rate = 6,
				lifetime = { 2.4, 3 },
				size = 3.2,
				var = 0.25,
				grow = 0.8,
				speed = 0.1,
				colors = stops(C(255, 201, 60), C(244, 180, 44), C(232, 160, 32)),
				transparency = 0.45,
				lightEmission = 0,
				shape = "Disc",
				shapeStyle = "Surface",
				spread = 0,
				orient = "VelocityPerpendicular",
				rotSpeed = { -20, 20 },
			}),
			L({ -- 3 soft amber glow disc under the boss, deeper amber edges
				role = "GLOW",
				tex = "FxTex_SoftGlow",
				host = "point",
				rate = 1.3,
				lifetime = { 3, 3.4 },
				size = 8,
				grow = 0.9,
				speed = 0,
				colors = stops(C(255, 201, 60), C(236, 160, 32), C(205, 120, 18)),
				transparency = 0.5,
				lightEmission = 0.1,
				spread = 0,
				orient = "VelocityPerpendicular",
			}),
			shell({ -- 4 small amber motes all around
				role = "GLOW",
				tex = "FxTex_SoftGlow",
				rate = 10,
				lifetime = { 1.8, 2.4 },
				size = 0.3,
				var = 0.4,
				speed = 1,
				colors = stops(C(255, 215, 90), C(255, 201, 60), C(232, 160, 32)),
				transparency = 0.1,
				solid = true,
				lightEmission = 0.5,
			}),
			shell({ -- 5 shiny gold coins (~1.5x count), #FFD24A bright rim, tumbling
				role = "CORE",
				tex = "FxTex_M05_Coin",
				rate = 11,
				lifetime = { 2.4, 3 },
				size = 0.42,
				near = 32, -- shrinks toward 50% when the camera is closer than this (head-sized coins at close range)
				var = 0.16, -- 0.35-0.49 studs
				speed = 1,
				colors = stops(C(255, 210, 74), C(255, 201, 60), C(240, 170, 36)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.45,
				rotSpeed = { -160, 160 },
			}),
			shell({ -- 6 r35: rising curved arrow streaks (velocity-aligned, the upward accel bends the path), deep amber to bright gold
				role = "SPARKS",
				tex = "FxTex_Streak",
				rate = 6,
				lifetime = { 1.4, 1.8 },
				size = 0.8,
				var = 0.25,
				speed = 1.5,
				accel = Vector3.new(0, 4, 0),
				colors = stops(C(255, 205, 70), C(232, 144, 12), C(184, 90, 0)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.4,
				orient = "VelocityParallel",
			}),
		},
	},
	-- Cursed King (void): deep indigo ribbons, 60+ magenta motes, a dark violet blended haze ring + a denser lower layer at the feet.
	CursedKing = {
		height = 7,
		feetSize = 10, -- r35: radius 5 studs
		halo = Vector3.new(3.8, 6, 3.8), -- <= 1.2x the body width
		feetDrop = 2.75, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		trailLife = 1.5, -- r33: longer sweep
		core = C(200, 184, 255), -- #C8B8FF
		crescent = true,
		coreWidth = 0.4,
		glowWidth = 1.1,
		trail = { -- r35 deep indigo glow: #4A2AC0 -> #2A1A7A
			stops(C(74, 42, 192), C(58, 34, 156), C(42, 26, 122)),
			stops(C(78, 48, 198), C(58, 34, 156), C(42, 26, 122)),
		},
		streams = { -- blue-biased violet (red <= 0.45): no maroon / brown on the tan floor
			stream(
				stops(C(96, 66, 225), C(80, 54, 205), C(64, 44, 170)),
				"FxTex_CurlSmoke1",
				{ rate = 4, transparency = 0.25, lightEmission = 0.05 }
			),
			stream(
				stops(C(100, 72, 230), C(80, 54, 205), C(64, 44, 170)),
				"FxTex_CurlSmoke2",
				{ rate = 4, transparency = 0.25, lightEmission = 0.05 }
			),
			stream(
				stops(C(96, 66, 225), C(80, 54, 205), C(64, 44, 170)),
				"FxTex_CurlSmoke2",
				{ rate = 4, transparency = 0.25, lightEmission = 0.05 }
			),
			stream(
				stops(C(100, 72, 230), C(80, 54, 205), C(64, 44, 170)),
				"FxTex_CurlSmoke1",
				{ rate = 4, transparency = 0.25, lightEmission = 0.05 }
			),
		},
		layers = {
			L({ -- 1 dark violet haze ring on the floor, BLENDED (no emission): #2A0F55 -> #4A2A8A, transparency 0.35 -> 0.7 -> 1
				role = "GLOW",
				tex = "FxTex_CurlSmoke2",
				host = "feet",
				lock = true, -- r37: LOCKED to the feet holder (no smear behind the walk), short life: ~16 live puffs, radius 5, centre #3A1A6B -> edge #1A0A40
				rate = 20,
				lifetime = { 1.1, 1.2 },
				size = 2.2, -- camera-facing puffs
				var = 0.25,
				grow = 0.8,
				speed = 0,
				colors = stops(C(58, 26, 107), C(42, 18, 86), C(26, 10, 64)),
				transparency = 0.15,
				lightEmission = 0.1,
				shape = "Disc",
				shapeStyle = "Surface",
				spread = 0,
				rotSpeed = { -20, 20 },
			}),
			L({ -- 2 second, denser and lower layer #140828 under it
				role = "GLOW",
				tex = "FxTex_CurlSmoke1",
				host = "feet",
				lock = true,
				rate = 12,
				lifetime = { 1.1, 1.2 },
				size = 2.0,
				var = 0.25,
				grow = 0.8,
				speed = 0,
				colors = stops(C(20, 8, 40), C(28, 12, 58), C(40, 20, 84)),
				transparency = 0.3,
				lightEmission = 0,
				shape = "Disc",
				shapeStyle = "Surface",
				spread = 0,
				orient = "VelocityPerpendicular",
				rotSpeed = { -20, 20 },
			}),
			shell({ -- 3 ~10 short magenta streaks (VelocityParallel, radial drift)
				role = "SPARKS",
				tex = "FxTex_Streak",
				rate = 4.5,
				lifetime = { 2, 2.6 },
				size = 0.4,
				var = 0.3,
				speed = 1.2,
				colors = stops(C(255, 110, 230), C(255, 63, 208), C(170, 30, 165)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.5,
				orient = "VelocityParallel",
			}),
			shell({ -- 4 60+ magenta #FF3FD0 motes all around, 0.3-0.45, held opaque
				role = "CORE",
				tex = "FxTex_SoftGlow",
				rate = 30,
				lifetime = { 2, 2.6 },
				size = 0.38,
				var = 0.2,
				speed = 1,
				colors = stops(C(255, 110, 230), C(255, 63, 208), C(190, 40, 170)),
				transparency = 0.2,
				solid = true,
				lightEmission = 0.5,
			}),
		},
	},
	-- Court Jester (illusion): cyan + lavender smoke streams, mist body, saturated stars / diamonds (cyan, lavender, pink, magenta), cyan + lavender haze ring.
	CourtJester = {
		height = 7,
		halo = Vector3.new(11, 7, 11), -- r31: ~1.6x wider, within one body height
		feetDrop = 3.1, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = RAMP,
		cull = CULL,
		feetSize = 12.8,
		trailLife = 1.1,
		core = C(168, 244, 255), -- #A8F4FF
		crescent = true,
		coreWidth = 0.4,
		glowWidth = 1.0,
		trail = { -- r35 deep cyan #1AA8E0 and violet #7A4AE0 ribbons
			stops(C(26, 168, 224), C(30, 140, 220), C(30, 100, 200)),
			stops(C(122, 74, 224), C(104, 62, 208), C(80, 44, 180)),
		},
		streams = {
			stream(stops(C(190, 245, 255), C(60, 200, 250), C(40, 110, 215)), "FxTex_CurlSmoke1"),
			stream(stops(C(225, 205, 255), C(150, 115, 245), C(90, 60, 200)), "FxTex_CurlSmoke2"),
			-- r35: the 4th stream slot became the lavender-cyan underlay (layer 2)
		},
		layers = {
			L({ -- 1 cyan haze ring on the floor (all round)
				role = "GLOW",
				tex = "FxTex_CurlSmoke2",
				host = "feet",
				lock = true,
				rate = 7,
				lifetime = { 1.1, 1.2 },
				size = 8,
				grow = 0.5,
				speed = 0.15,
				colors = stops(C(30, 185, 245), C(70, 140, 245), C(120, 95, 240)), -- deeper cyan -> lavender, not pale
				transparency = 0.1,
				lightEmission = 0.1,
				shape = "Disc",
				shapeStyle = "Surface",
				accel = Vector3.new(0, 0.5, 0),
				spread = 20,
				rotSpeed = { -15, 15 },
			}),
			L({ -- 2 r35 deeper lavender-cyan underlay #5AA8E8 -> #8A6AD8, blended, transparency 0.45
				role = "GLOW",
				tex = "FxTex_CurlSmoke2",
				host = "feet",
				lock = true,
				rate = 7,
				lifetime = { 1.1, 1.2 },
				size = 8,
				grow = 0.6,
				speed = 0.2,
				colors = stops(C(90, 168, 232), C(114, 136, 228), C(138, 106, 216)),
				transparency = 0.4,
				lightEmission = 0,
				shape = "Disc",
				accel = Vector3.new(0, 0.9, 0),
				spread = 20,
				rotSpeed = { -15, 15 },
			}),
			L({ -- 3 lavender mist body: softer, ~1.3x taller (wraps the legs), rising around the feet
				role = "GLOW",
				tex = "FxTex_CurlSmoke1",
				host = "feet",
				lock = true,
				rate = 6,
				lifetime = { 1.1, 1.2 },
				size = 9.4,
				grow = 0.5,
				speed = 0.5,
				colors = stops(C(175, 130, 255), C(150, 100, 250), C(120, 75, 235)), -- saturated lavender swirl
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
				rate = 21, -- r37 +30% count, 1.3x size so the layer reads at the game camera
				lifetime = { 2.2, 3 },
				size = 0.98,
				near = 18,
				var = 0.2,
				speed = 1,
				colors = stops(C(255, 70, 200), C(40, 215, 255), C(150, 100, 255)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.35,
				rotSpeed = { -30, 30 },
			}),
			shell({ -- 5 r37 lavender diamonds (0.45) so the layer reads at distance
				role = "SPARKS",
				tex = "FxTex_Chip",
				rate = 5,
				lifetime = { 1.8, 2.4 },
				size = 0.45,
				near = 14,
				var = 0.2,
				speed = 1.1,
				colors = stops(C(205, 170, 255), C(168, 128, 255), C(130, 90, 235)),
				transparency = 0.05,
				solid = true,
				lightEmission = 0.4,
				rotSpeed = { -120, 120 },
			}),
			shell({ -- 4 glowing diamonds: magenta to cyan
				role = "SPARKS",
				tex = "FxTex_Chip",
				rate = 8,
				lifetime = { 1.6, 2 },
				size = 0.38, -- r31: -35% again
				near = 14,
				var = 0.2,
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
