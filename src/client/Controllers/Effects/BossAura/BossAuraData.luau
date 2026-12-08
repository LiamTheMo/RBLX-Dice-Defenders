--!strict
-- Boss aura data (pure, headless-testable). PLACEHOLDER: one soft Mist layer per boss and phase; the build wave replaces
-- the layer lists. Authored for a 7-stud boss (height); sizes and speeds are multiplied by e.size / height.
-- Both phases keep the same layer count and order so the default -> special swap tweens the same emitters in place.
-- Rules: rate * lifetime.min >= 3; no white; transparency ramps end at 1 (invisible); additive over dark.
export type Layer = {
	role: string, -- "CORE" | "GLOW" | "SPARKS" | "SMOKE-DUST" (Low keeps the first two by this order)
	tex: string, -- FxCore.EMITTER_TEXTURES key
	space: string, -- "local" (LockedToPart) | "world"
	rate: number,
	lifetime: { number }, -- { min, max }
	size: number, -- studs at the authoring height
	color: Color3,
	speed: number,
	transparency: number, -- start transparency (ends at 1)
	lightEmission: number,
	-- optional, read by the runtime (absent = old behaviour):
	colors: { Color3 }?, -- 3-stop ramp over the particle life (replaces `color`)
	feet: boolean?, -- world-space ground-pool layer at the feet (same in both phases)
	shape: string?, -- Enum.ParticleEmitterShape name
	shapeStyle: string?,
	shapeInOut: string?,
	accel: Vector3?,
	drag: number?,
	rotSpeed: { number }?, -- { min, max } deg/s
	spread: number?, -- SpreadAngle degrees (default 180)
	zOffset: number?,
	squash: number?,
}
export type Phase = { layers: { Layer } }
export type Aura = {
	height: number,
	anchor: string, -- Motor6D name whose Part1 carries the emitters
	ramp: { { number } }, -- { { seconds, factor } }
	cull: { distance: number, hysteresis: number },
	phases: { default: Phase, special: Phase },
	feetDrop: number?, -- studs from the anchor down to the feet at authoring height (default height / 2)
	light: { color: Color3, range: number, brightness: number }?, -- soft PointLight, fades in with the special phase
}

local function mist(color: Color3, rate: number, size: number, speed: number): Layer
	return {
		role = "GLOW",
		tex = "FxTex_Mist",
		space = "local",
		rate = rate,
		lifetime = { 0.9, 1.3 },
		size = size,
		color = color,
		speed = speed,
		transparency = 0.55,
		lightEmission = 0.6,
	}
end

local function aura(default: Color3, special: Color3): Aura
	return {
		height = 7,
		anchor = "Torso",
		ramp = { { 0, 0 }, { 0.5, 0.4 }, { 1.5, 1 } },
		cull = { distance = 80, hysteresis = 8 },
		phases = {
			default = { layers = { mist(default, 6, 5, 0.6) } },
			special = { layers = { mist(special, 10, 6.5, 1.2) } },
		},
	}
end

-- Goblin layer: shared defaults (local space, GLOW/SPARKS roles set by the caller); `o` overrides any field.
local function goblin(o: any): Layer
	local l: any = { space = "local", transparency = 0, lightEmission = 1 }
	for k, v in o do
		l[k] = v
	end
	return l
end

local Data: { [string]: Aura } = {
	-- Goblin King: toxic green smoke streaming past the hat + feet pool + gold motes + sparks
	-- -> treasure: warm gold haze + gold dust pool + spinning coins + star glints. 4 layers, same order in both phases.
	GoblinKing = {
		height = 7,
		feetDrop = 1.65, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = { { 0, 0.45 }, { 0.5, 0.8 }, { 1.5, 1 } },
		cull = { distance = 80, hysteresis = 8 },
		light = { color = Color3.fromRGB(255, 194, 74), range = 14, brightness = 0.8 },
		phases = {
			default = {
				layers = {
					goblin({ -- BASE MIST: wispy smoke rising to above the hat, ragged
						role = "GLOW",
						tex = "FxTex_Smoke1",
						rate = 8,
						lifetime = { 2.2, 3.2 },
						size = 4.5,
						colors = {
							Color3.fromRGB(168, 212, 32),
							Color3.fromRGB(124, 162, 8),
							Color3.fromRGB(70, 86, 16),
						},
						speed = 1.6,
						transparency = 0.45,
						lightEmission = 0.3,
						shape = "Box",
						accel = Vector3.new(0, 1.2, 0),
						drag = 1.5,
						rotSpeed = { -25, 25 },
						spread = 40,
					}),
					goblin({ -- GROUND POOL at the feet
						role = "SMOKE-DUST",
						tex = "FxTex_Mist",
						space = "world",
						feet = true,
						rate = 3,
						lifetime = { 2, 3 },
						size = 5,
						colors = {
							Color3.fromRGB(124, 162, 8),
							Color3.fromRGB(90, 120, 12),
							Color3.fromRGB(70, 86, 16),
						},
						speed = 0.6,
						transparency = 0.6,
						lightEmission = 0.25,
						spread = 90,
					}),
					goblin({ -- ACCENT: gold motes
						role = "CORE",
						tex = "FxTex_SoftGlow",
						rate = 3,
						lifetime = { 3, 4 },
						size = 0.5,
						colors = {
							Color3.fromRGB(255, 254, 157),
							Color3.fromRGB(253, 225, 77),
							Color3.fromRGB(253, 225, 77),
						},
						speed = 0.9,
						accel = Vector3.new(0, 0.5, 0),
						spread = 70,
					}),
					goblin({ -- SPARKS: tiny twinkling stars
						role = "SPARKS",
						tex = "FxTex_Sparkle4",
						rate = 4,
						lifetime = { 1.2, 2.4 },
						size = 0.3,
						colors = {
							Color3.fromRGB(255, 254, 200),
							Color3.fromRGB(253, 225, 77),
							Color3.fromRGB(253, 225, 77),
						},
						speed = 0.7,
						transparency = 0.1,
					}),
				},
			},
			special = {
				layers = {
					goblin({ -- WARM GOLD HAZE
						role = "GLOW",
						tex = "FxTex_Mist",
						rate = 8,
						lifetime = { 2.2, 3.4 },
						size = 5,
						colors = {
							Color3.fromRGB(210, 144, 57),
							Color3.fromRGB(177, 117, 54),
							Color3.fromRGB(120, 76, 30),
						},
						speed = 1,
						transparency = 0.45,
						lightEmission = 0.3,
						shape = "Box",
						accel = Vector3.new(0, 0.8, 0),
						drag = 1.5,
						rotSpeed = { -30, 30 },
						spread = 60,
					}),
					goblin({ -- GROUND SWIRL of gold dust, wide and flat
						role = "SMOKE-DUST",
						tex = "FxTex_Mist",
						space = "world",
						feet = true,
						rate = 3,
						lifetime = { 2, 3.4 },
						size = 6,
						colors = {
							Color3.fromRGB(212, 154, 79),
							Color3.fromRGB(198, 127, 42),
							Color3.fromRGB(120, 76, 30),
						},
						speed = 1.2,
						transparency = 0.55,
						lightEmission = 0.35,
						spread = 90,
						rotSpeed = { -40, 40 },
					}),
					goblin({ -- ACCENT: spinning coins
						role = "CORE",
						tex = "FxTex_R07_Coin2",
						rate = 3,
						lifetime = { 3, 4 },
						size = 0.8,
						colors = {
							Color3.fromRGB(254, 227, 75),
							Color3.fromRGB(254, 227, 75),
							Color3.fromRGB(253, 196, 28),
						},
						speed = 2,
						transparency = 0.1,
						lightEmission = 0.15,
						accel = Vector3.new(0, 0.5, 0),
						rotSpeed = { -120, 120 },
						spread = 70,
					}),
					goblin({ -- SPARKS: four-point gold glints
						role = "SPARKS",
						tex = "FxTex_Sparkle4",
						rate = 5,
						lifetime = { 0.8, 1.6 },
						size = 0.6,
						colors = {
							Color3.fromRGB(253, 251, 220),
							Color3.fromRGB(242, 168, 29),
							Color3.fromRGB(242, 168, 29),
						},
						speed = 0.5,
					}),
				},
			},
		},
	},
	-- CursedKing: default = bright violet spectral mist + feet pool + shards + sparks; special = indigo void haze + pool + wisps + motes.
	-- Layer order (mist, feet pool, accent, sparks) is the same in both phases so the swap tweens in place.
	CursedKing = {
		height = 7,
		feetDrop = 2.75, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = { { 0, 0.5 }, { 0.5, 0.8 }, { 1.5, 1 } },
		cull = { distance = 80, hysteresis = 8 },
		light = { color = Color3.fromRGB(106, 47, 184), range = 10, brightness = 0.6 },
		phases = {
			default = {
				layers = {
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "local",
						rate = 10,
						lifetime = { 1.8, 2.4 },
						size = 5,
						color = Color3.fromRGB(127, 24, 171),
						colors = {
							Color3.fromRGB(60, 12, 96),
							Color3.fromRGB(127, 24, 171),
							Color3.fromRGB(176, 70, 215),
						},
						speed = 1.2,
						transparency = 0.45,
						lightEmission = 0.45,
						spread = 60,
						accel = Vector3.new(0, 1.2, 0),
					},
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "world",
						rate = 5,
						lifetime = { 2.0, 2.6 },
						size = 6,
						color = Color3.fromRGB(110, 20, 150),
						colors = {
							Color3.fromRGB(50, 8, 84),
							Color3.fromRGB(110, 20, 150),
							Color3.fromRGB(150, 50, 190),
						},
						speed = 1.5,
						transparency = 0.5,
						lightEmission = 0.4,
						feet = true,
						spread = 180,
						shape = "Disc",
					},
					{
						role = "CORE",
						tex = "FxTex_L02_Diamond2",
						space = "local",
						rate = 3.5,
						lifetime = { 1.8, 2.4 },
						size = 0.9,
						color = Color3.fromRGB(210, 110, 255),
						colors = {
							Color3.fromRGB(185, 42, 250),
							Color3.fromRGB(210, 110, 255),
							Color3.fromRGB(150, 40, 220),
						},
						speed = 2.2,
						transparency = 0.2,
						lightEmission = 0.8,
						rotSpeed = { -90, 90 },
						accel = Vector3.new(0, 1.5, 0),
					},
					{
						role = "SPARKS",
						tex = "FxTex_Sparkle4",
						space = "world",
						rate = 9,
						lifetime = { 1.0, 1.8 },
						size = 0.28,
						color = Color3.fromRGB(180, 72, 208),
						colors = {
							Color3.fromRGB(230, 150, 255),
							Color3.fromRGB(180, 72, 208),
							Color3.fromRGB(120, 40, 170),
						},
						speed = 1.7,
						transparency = 0,
						lightEmission = 1,
						spread = 180,
						accel = Vector3.new(0, 2, 0),
					},
				},
			},
			special = {
				layers = {
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "local",
						rate = 9,
						lifetime = { 1.8, 2.4 },
						size = 6,
						color = Color3.fromRGB(96, 60, 170),
						colors = {
							Color3.fromRGB(70, 40, 150),
							Color3.fromRGB(96, 60, 170),
							Color3.fromRGB(140, 90, 200),
						},
						speed = 1.3,
						transparency = 0.45,
						lightEmission = 0.35,
						spread = 180,
						accel = Vector3.new(0, 0.8, 0),
					},
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "world",
						rate = 5,
						lifetime = { 2.0, 2.6 },
						size = 7,
						color = Color3.fromRGB(80, 50, 150),
						colors = {
							Color3.fromRGB(40, 24, 100),
							Color3.fromRGB(80, 50, 150),
							Color3.fromRGB(120, 80, 185),
						},
						speed = 1.8,
						transparency = 0.5,
						lightEmission = 0.35,
						feet = true,
						spread = 180,
						shape = "Disc",
					},
					{
						role = "CORE",
						tex = "FxTex_Wisp1",
						space = "local",
						rate = 5,
						lifetime = { 1.8, 2.4 },
						size = 2.6,
						color = Color3.fromRGB(130, 90, 230),
						colors = {
							Color3.fromRGB(90, 47, 176),
							Color3.fromRGB(130, 90, 230),
							Color3.fromRGB(200, 120, 255),
						},
						speed = 2,
						transparency = 0.3,
						lightEmission = 0.6,
						rotSpeed = { -60, 60 },
						accel = Vector3.new(0, 1, 0),
					},
					{
						role = "SPARKS",
						tex = "FxTex_SoftGlow",
						space = "world",
						rate = 6,
						lifetime = { 1.5, 2.0 },
						size = 0.3,
						color = Color3.fromRGB(240, 110, 230),
						colors = {
							Color3.fromRGB(252, 155, 253),
							Color3.fromRGB(240, 110, 230),
							Color3.fromRGB(180, 70, 200),
						},
						speed = 1.1,
						transparency = 0.15,
						lightEmission = 0.9,
						spread = 180,
						accel = Vector3.new(0, 1.5, 0),
					},
				},
			},
		},
	},
	CourtJester = { -- default: teal/magenta swirl + magenta diamonds + star glints + ground pool; special: cyan/violet (swap in place)
		height = 7,
		feetDrop = 3.1, -- anchor (Torso) height above the ground at authoring scale, measured in Studio 2026-12-08
		anchor = "Torso",
		ramp = { { 0, 0.6 }, { 0.5, 0.85 }, { 1.5, 1 } },
		cull = { distance = 80, hysteresis = 8 },
		light = { color = Color3.fromRGB(150, 200, 255), range = 14, brightness = 0.5 },
		phases = {
			default = {
				layers = {
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "local",
						rate = 6,
						lifetime = { 2.8, 4.0 },
						size = 5,
						color = Color3.fromRGB(20, 184, 184),
						colors = {
							Color3.fromRGB(20, 184, 184),
							Color3.fromRGB(120, 60, 200),
							Color3.fromRGB(194, 31, 184),
						},
						speed = 1.4,
						transparency = 0.55,
						lightEmission = 0.5,
						shape = "Cylinder",
						rotSpeed = { -40, 40 },
					},
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "local",
						rate = 4,
						lifetime = { 2.4, 3.6 },
						size = 4.5,
						color = Color3.fromRGB(194, 31, 184),
						colors = {
							Color3.fromRGB(194, 31, 184),
							Color3.fromRGB(150, 40, 210),
							Color3.fromRGB(20, 184, 184),
						},
						speed = 1.6,
						transparency = 0.55,
						lightEmission = 0.5,
						shape = "Cylinder",
						rotSpeed = { -50, 50 },
					},
					{
						role = "CORE",
						tex = "FxTex_L02_Diamond2",
						space = "local",
						rate = 4,
						lifetime = { 1.6, 3.0 },
						size = 0.7,
						color = Color3.fromRGB(255, 63, 224),
						colors = {
							Color3.fromRGB(255, 63, 224),
							Color3.fromRGB(255, 140, 240),
							Color3.fromRGB(194, 31, 184),
						},
						speed = 2.1,
						transparency = 0.15,
						lightEmission = 0.8,
						shape = "Cylinder",
						rotSpeed = { -90, 90 },
					},
					{
						role = "SPARKS",
						tex = "FxTex_Star4",
						space = "local",
						rate = 6,
						lifetime = { 0.8, 1.6 },
						size = 0.7,
						color = Color3.fromRGB(200, 255, 250),
						colors = {
							Color3.fromRGB(255, 255, 255),
							Color3.fromRGB(46, 242, 232),
							Color3.fromRGB(255, 120, 230),
						},
						speed = 0.6,
						transparency = 0,
						lightEmission = 1,
						shape = "Cylinder",
					},
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "world",
						rate = 2,
						lifetime = { 2.5, 3.0 },
						size = 6,
						color = Color3.fromRGB(20, 184, 184),
						colors = {
							Color3.fromRGB(20, 184, 184),
							Color3.fromRGB(110, 60, 190),
							Color3.fromRGB(194, 31, 184),
						},
						speed = 0.3,
						transparency = 0.6,
						lightEmission = 0.4,
						feet = true,
						shape = "Disc",
						spread = 20,
					},
				},
			},
			special = {
				layers = {
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "local",
						rate = 6,
						lifetime = { 2.8, 4.0 },
						size = 5.5,
						color = Color3.fromRGB(0, 204, 255),
						colors = {
							Color3.fromRGB(0, 204, 255),
							Color3.fromRGB(153, 124, 220),
							Color3.fromRGB(136, 206, 229),
						},
						speed = 2.5,
						transparency = 0.55,
						lightEmission = 0.5,
						shape = "Cylinder",
						rotSpeed = { -70, 70 },
					},
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "local",
						rate = 4,
						lifetime = { 2.4, 3.6 },
						size = 5,
						color = Color3.fromRGB(136, 206, 229),
						colors = {
							Color3.fromRGB(136, 206, 229),
							Color3.fromRGB(140, 90, 230),
							Color3.fromRGB(0, 204, 255),
						},
						speed = 2.5,
						transparency = 0.55,
						lightEmission = 0.5,
						shape = "Cylinder",
						rotSpeed = { -80, 80 },
					},
					{
						role = "CORE",
						tex = "FxTex_L02_Diamond2",
						space = "local",
						rate = 4,
						lifetime = { 1.6, 3.0 },
						size = 0.8,
						color = Color3.fromRGB(235, 199, 253),
						colors = {
							Color3.fromRGB(235, 199, 253),
							Color3.fromRGB(150, 230, 245),
							Color3.fromRGB(153, 124, 220),
						},
						speed = 2.0,
						transparency = 0.15,
						lightEmission = 0.8,
						shape = "Cylinder",
						rotSpeed = { -90, 90 },
					},
					{
						role = "SPARKS",
						tex = "FxTex_Star4",
						space = "local",
						rate = 6,
						lifetime = { 0.8, 1.6 },
						size = 0.6,
						color = Color3.fromRGB(200, 255, 250),
						colors = {
							Color3.fromRGB(255, 255, 255),
							Color3.fromRGB(150, 230, 245),
							Color3.fromRGB(190, 150, 255),
						},
						speed = 0.8,
						transparency = 0,
						lightEmission = 1,
						shape = "Cylinder",
					},
					{
						role = "GLOW",
						tex = "FxTex_Mist",
						space = "world",
						rate = 2,
						lifetime = { 2.5, 3.0 },
						size = 6,
						color = Color3.fromRGB(0, 204, 255),
						colors = {
							Color3.fromRGB(0, 204, 255),
							Color3.fromRGB(140, 90, 230),
							Color3.fromRGB(136, 206, 229),
						},
						speed = 0.3,
						transparency = 0.6,
						lightEmission = 0.4,
						feet = true,
						shape = "Disc",
						spread = 20,
					},
				},
			},
		},
	},
}
return table.freeze(Data)
