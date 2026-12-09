-- M03 Cursed King drop cutscene, rebuilt from the storyboard M03.png (black -> violet smoke gathers with converging arrows ->
-- the King close up among crystal shards -> he dims to a faint ghost while the die shows as a rim-lit black silhouette with
-- orbit arrows -> flash + radial rays + crystal burst -> hold with an orbit ribbon and sparse motes).
-- Same shape as the other Data.Cutscenes entries plus the per-boss director levers: camera, ghostKeys, ghostPeak, dieSil,
-- bossPose, rimLights, columnAlpha (all optional in the director). Look only: nothing here decides a drop. `at` / windows are
-- SHOW seconds (cutscene clock - 0.6). Layers are EmitterLayers specs (<= 6 per event, rate layers have rate x life >= 3 and a
-- burst at the window start, nothing alive past SHOW - END_BLACK + 0.2 = 7.8).
local Timing = require(game:GetService("ReplicatedStorage").Shared.DropCutscene)

local function showAt(id: string): number
	return (Timing.Window(id)) - Timing.SHOW_START
end

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function ramp(a: string, b: string, c: string): { { any } }
	return { { 0, hex(a) }, { 0.5, hex(b) }, { 1, hex(c) } }
end

-- Textures: the uploaded SwirlArrow (curved arrow with a head) and CrystalShard (faceted spear) carry the panels' shapes.
local TEX = {
	arrow = "FxTex_SwirlArrow", -- converging curved streak of the gather / the orbit arrows of the suspense and hold
	orbit = "FxTex_Spiral", -- soft flat swirl under the arrows
	crystal = "FxTex_CrystalShard",
}

local GLOW = ramp("#C79BFF", "#A855FF", "#6A2BD6") -- violet glow, pale -> deep
local PALE = ramp("#E3C2FF", "#C79BFF", "#8A4FE8") -- rays and crystal cores (never a white stop)
local SHARD = ramp("#EBD6FF", "#B77CFF", "#7B3FE0")
local CURL = ramp("#B58CFF", "#7F45E0", "#4A2A94") -- lit curl edges of the smoke
local MOTE = ramp("#E3A8FF", "#A855FF", "#6A2BD6")
local GOLD = ramp("#FFE08A", "#FFB547", "#B5651D") -- the crown's gold, a few confetti diamonds at the reveal
local PIP = ramp("#FF8AEA", "#E3A8FF", "#A855FF") -- magenta glints (the die's violet pips)

local FLAT = { orientation = "VelocityPerpendicular", speed = 0.01, spread = 0 } -- ground / orbit stamps (speed 0 is degenerate)

local function with(base: { [string]: any }, o: { [string]: any }): { [string]: any }
	local r = table.clone(base)
	for k, v in o do
		r[k] = v
	end
	return r
end

-- A steady layer: burst at the window start, rate x lifetime >= 3 (the spec's rule).
local function steady(base: { [string]: any }, w: number, rate: number, burst: number?): { [string]: any }
	return with(base, { burst = burst or base.burst or 2, rate = rate, window = { 0, w } })
end

-- Panel 2 / 3: the "boss" anchor is (0, 14, -12.8); the camera (r7) sits at y 13, 23.8 studs from the King, looking straight at
-- him. Offsets are capped at +-6, so the smoke / arrow cloud sits 6 studs in front of him (z -6.8, 17.8 from the camera, about
-- 11 studs of visible height), centred on the frame (y -1 = the camera's height 13).
local VIEW = { 0, -1, 6 }

-- Tiny violet diamonds: sharp rotated shards (the sheet's drifting motes); unequal sizes come from the key curve.
local function motes(o: { [string]: any }): { [string]: any }
	return with({
		texture = TEX.crystal,
		color = MOTE,
		size = { { 0, 0.5 }, { 0.5, 1.1 }, { 1, 0.4 } },
		squash = 0.2,
		rotation = { 38, 52 },
		rotSpeed = { -40, 40 },
		transparency = { { 0, 1 }, { 0.2, 0.2 }, { 0.8, 0.4 }, { 1, 1 } },
		lifetime = { 1.0, 1.3 },
		speed = { 0.3, 1.2 },
		spread = 180,
		shape = "Sphere",
		spark = true,
	}, o)
end

-- Panel 2 (0.6-2.0): the director draws the dark edge smoke; this event is the dark hollow with its vortex, lit curls, a
-- converging glow ring and diamond motes over the whole frame. The boss is not on stage yet.
-- Emission stops at show 0.6 (clock 1.2): puffs last <= 1.5 s, so it has cleared when the King enters (clock 2.0).
local gather = {
	name = "Gather",
	at = 0,
	anchor = "boss",
	layers = {
		steady({ -- lit smoke curls round the hollow: soft wisps that turn fast, bright along their edges only
			texture = "FxTex_Wisp2",
			lightEmission = 0.4, -- lit edges only: the cloud reads dark
			color = ramp("#8A48B8", "#6A2A94", "#4A1A78"), -- darker curls: the core reads deep violet, not pink
			size = { { 0, 5 }, { 0.5, 9 }, { 1, 12 } },
			transparency = { { 0, 1 }, { 0.3, 0.4 }, { 0.7, 0.55 }, { 1, 1 } },
			lifetime = { 1.0, 1.4 },
			speed = { 0.5, 1.5 },
			spread = 180,
			rotation = { 20, 330 },
			rotSpeed = { -90, 90 },
			shape = "Sphere",
			shapeRadius = 7,
			attOffset = VIEW,
		}, 0.6, 10, 5),
		steady({ -- one slow vortex behind (the dark hollow with its curl)
			texture = TEX.orbit,
			lightEmission = 0.2, -- mostly dark smoke so the swirl has contrast
			color = ramp("#5A2A94", "#42207A", "#3C1A70"),
			size = { { 0, 30 }, { 1, 44 } }, -- wide feather
			transparency = { { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.9 }, { 1, 1 } }, -- faint: dark voids show between the wisps
			lifetime = 1.4,
			speed = 0,
			rotation = { 0, 360 },
			rotSpeed = { -75, -55 },
			attOffset = { 0, -1, 5 },
		}, 0.6, 3, 1),
		steady({ -- big dark smoke bank at a different scale, off-centre (cloud depth)
			texture = "FxTex_Smoke2",
			lightEmission = 0, -- dark smoke, not additive
			color = ramp("#5A2A8E", "#4A2078", "#40186C"),
			size = { { 0, 22 }, { 1, 38 } },
			transparency = { { 0, 1 }, { 0.3, 0.7 }, { 0.7, 0.78 }, { 1, 1 } }, -- thin dark banks: voids between the lit curls
			lifetime = { 1.2, 1.4 },
			speed = { 0.3, 1 },
			spread = 180,
			rotation = { 0, 360 },
			rotSpeed = { -20, 20 },
			shape = "Sphere",
			shapeRadius = 6,
			attOffset = { -1.2, -1.5, 3 },
		}, 0.6, 6, 3),
		steady(
			{ -- violet crystals (the same shard as the fan and the floor) spiralling inward with streak trails; Low halves them
				texture = TEX.crystal,
				color = ramp("#C79BFF", "#9B5CFF", "#6A2BD6"),
				size = { { 0, 1.1 }, { 0.5, 0.8 }, { 1, 0.3 } },
				squash = -0.7, -- stretched along the flight: a trail
				lightEmission = 1,
				transparency = { { 0, 1 }, { 0.2, 0.15 }, { 0.8, 0.35 }, { 1, 1 } },
				lifetime = { 0.9, 1.1 },
				speed = { 7, 11 },
				spread = 0,
				orientation = "VelocityParallel",
				shape = "Disc", -- tilted to face the camera: the inward flight stays in the frame plane
				tilt = 90,
				shapeStyle = "Surface",
				shapeInOut = "Inward",
				shapeRadius = 12,
				accel = Vector3.new(6, -3, 0), -- a sideways pull bends the paths into a spiral
				attOffset = VIEW,
			},
			0.8,
			30,
			14
		),
	},
}

-- Panel 2's four thin lavender arrows, one from each corner, each flying to the centre of the frame (VIEW). No jitter on the
-- aim (a rolled aim off the centre made the pinwheel / X slashes): `roll` turns each emitter's Top direction exactly at the
-- centre, the speed makes it arrive as its life ends, and the length comes from the sprite size, not from the offset.
local ARROW_LIFE = 0.9

local function cornerArrow(x: number, y: number, size: number, off: number): { [string]: any }
	local dx, dy = -x, VIEW[2] - y
	local dist = math.sqrt(dx * dx + dy * dy)
	return steady({
		texture = TEX.arrow,
		color = ramp("#D9BCFF", "#B58CFF", "#8A4FE8"),
		size = { { 0, size * 0.9 }, { 0.4, size * 1.2 }, { 1, size * 0.6 } },
		squash = -0.95, -- long and thin, tapered
		transparency = { { 0, 1 }, { 0.2, 0.6 }, { 0.7, 0.75 }, { 1, 1 } },
		lifetime = ARROW_LIFE,
		speed = 0.3 * dist / ARROW_LIFE, -- each stream stops short of the centre: four curved streams, never an X through the middle
		orientation = "VelocityParallel",
		emissionDirection = "Top",
		roll = math.deg(math.atan2(x, dy)) + off * 4, -- spiral inward: each stream is turned well off the centre line -- off: each stream misses the centre by its own angle, never an X
		attOffset = { x, y, 6 },
	}, 0.6, 3.6, 1)
end

local gatherArrows = {
	name = "GatherArrows",
	at = 0,
	anchor = "boss",
	layers = {
		cornerArrow(-4.4, 1.8, 4.2, 8), -- upper left
		cornerArrow(3.6, 3.0, 4.4, -7), -- upper right
		cornerArrow(4.4, -2.5, 4.2, 9), -- lower right
		cornerArrow(-3.6, -3.0, 4.2, -8), -- lower left (panel 2 has all four corners)
	},
}

-- Crystals on one side of the King (side -1 left, 1 right): emitted outward from beside his head and oriented along their
-- flight, so they point away from him like the panel's radial pairs. A fan of +-34 degrees about the horizontal keeps them
-- level with his head and shoulders, well above the bottom edge. Pairs: a burst of 2 and a steady 3.2 a second.
local function crystalFan(side: number): { [string]: any }
	return steady({
		texture = TEX.crystal,
		color = SHARD,
		size = { { 0, 1 }, { 0.4, 1.8 }, { 1, 1.3 } }, -- small floating shards, not wings
		squash = 0.25,
		lightEmission = 1,
		transparency = { { 0, 1 }, { 0.2, 0.05 }, { 0.75, 0.15 }, { 1, 1 } },
		lifetime = { 1.2, 1.5 },
		speed = { 3.5, 6 },
		spread = 70, -- a wide radial fan round the boss
		orientation = "VelocityParallel",
		emissionDirection = "Top",
		roll = -side * 70,
		attOffset = { side * 6, 1.5, -3 },
	}, 1.4, 3, 3)
end

-- Panel 3 (2.0-3.5): the King fills the frame, a violet halo behind him, a gold glow on the crown, bright faceted crystals and
-- gold / violet twinkles all round his head. (The director draws the smoke.)
local boss = {
	name = "Boss",
	at = showAt("boss_fade_in"), -- clock 2.0
	anchor = "boss",
	layers = {
		steady({
			texture = "FxTex_SoftGlow",
			color = ramp("#B58CFF", "#8A4FE8", "#5E2BC0"),
			size = { { 0, 24 }, { 1, 32 } },
			transparency = { { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.65 }, { 1, 1 } },
			lifetime = 1.6,
			speed = 0,
			attOffset = { 0, 1.5, -2.2 },
		}, 1.4, 2, 1),
		steady({ -- the crown's gold glow, behind his head
			texture = "FxTex_SoftGlow",
			color = ramp("#FFD98A", "#FFB547", "#B5651D"),
			size = { { 0, 6 }, { 0.5, 9 }, { 1, 7 } },
			transparency = { { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.7 }, { 1, 1 } },
			lifetime = 1.4,
			speed = 0,
			attOffset = { 0, 4.2, -1.5 },
		}, 1.4, 2.4, 1),
		steady({ -- the eyes' glow (Low showed it, High did not): a soft yellow bloom over both eyes
			texture = "FxTex_SoftGlow",
			color = ramp("#FFF08A", "#FFD24A", "#E0A020"),
			size = { { 0, 5 }, { 0.5, 6.5 }, { 1, 5 } },
			transparency = { { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.6 }, { 1, 1 } },
			lifetime = 1.4,
			speed = 0,
			attOffset = { 0, 1.0, 1.6 },
		}, 1.4, 2.4, 1),
		crystalFan(-1), -- radial crystals, three or four a side, thrown out sideways from the head (none toward the bottom edge)
		crystalFan(1),
		steady({ -- small gold and violet twinkles over the whole frame
			texture = "FxTex_Sparkle4",
			color = ramp("#FFE08A", "#E3A8FF", "#A855FF"),
			size = { { 0, 0.5 }, { 0.5, 1.1 }, { 1, 0.3 } },
			rotation = { 8, 52 },
			transparency = { { 0, 1 }, { 0.3, 0.25 }, { 1, 1 } },
			lifetime = 0.6,
			speed = { 0.3, 1.0 },
			spread = 180,
			shape = "Sphere",
			shapeStyle = "Surface",
			shapeRadius = 8,
			attOffset = { 0, -1, 2.8 },
			spark = true,
		}, 1.4, 11, 6),
	},
}

-- Panels 3-4: violet motes and small rising arrows lift off the floor ring (no discs, no spikes: the director draws the smoke).
local ground = {
	name = "Ground",
	at = 1.4,
	anchor = "floor",
	layers = {
		steady(
			motes({
				lifetime = { 1.2, 1.6 },
				speed = { 3, 6 },
				spread = 10,
				shapeStyle = "Surface",
				shape = "Disc",
				shapeRadius = 11,
				attOffset = { 0, 0.2, 0 },
				size = { { 0, 0.5 }, { 0.5, 1.3 }, { 1, 0.5 } },
			}),
			3.2,
			7,
			5
		),
		steady({ -- big faceted foreground crystals rising at the bottom edge (panel 3's lower shards)
			texture = TEX.crystal,
			color = SHARD,
			size = { { 0, 1.2 }, { 0.5, 2 }, { 1, 1.4 } },
			squash = 0.25,
			lightEmission = 1,
			transparency = { { 0, 1 }, { 0.25, 0.1 }, { 0.75, 0.3 }, { 1, 1 } },
			lifetime = { 1.0, 1.2 },
			speed = { 3, 6 },
			spread = 14,
			orientation = "VelocityParallel",
			shape = "Disc",
			shapeStyle = "Surface",
			shapeRadius = 9,
			attOffset = { 0, 0.2, 0 },
		}, 3.2, 3.4, 3),
	},
}

-- Panel 4 (3.5-5.3): the black silhouette is rim lit by a growing halo, two unequal swirl arrows turn round it.
local rise = {
	name = "Rise",
	at = showAt("die_rise_turn120"),
	anchor = "apex",
	layers = {
		steady({ -- thick soft halo behind the die: the rim of the silhouette (grows with the key curve)
			texture = "FxTex_SoftGlow",
			color = ramp("#C58BFF", "#A855FF", "#6A2BD6"),
			size = { { 0, 12 }, { 0.5, 17 }, { 1, 21 } },
			transparency = { { 0, 1 }, { 0.25, 0.3 }, { 0.75, 0.45 }, { 1, 1 } },
			lifetime = 1.2,
			speed = 0,
			attOffset = { 0, 0, -3 },
		}, 1.7, 3.4, 1),
		steady({ -- irregular wisp clouds filling the upper frame (random size / roll / spot, not a mirrored shape)
			texture = "FxTex_Wisp2",
			color = CURL,
			size = { { 0, 6 }, { 0.5, 11 }, { 1, 14 } },
			transparency = { { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.65 }, { 1, 1 } },
			lifetime = { 0.9, 1.1 },
			speed = { 0.5, 2 },
			spread = 180,
			rotation = { 0, 360 },
			rotSpeed = { -50, 50 },
			shape = "Sphere",
			shapeRadius = 7,
			attOffset = { 1.5, 5, -2 },
		}, 1.7, 4, 2),
		steady(
			motes({
				lifetime = 0.9,
				speed = { 1, 3 },
				accel = Vector3.new(0, 1.5, 0),
				shapeStyle = "Surface",
				shapeRadius = 6,
			}),
			1.7,
			8,
			3
		),
	},
}

-- Panel 5 (5.3-6.4): a spiked starburst and layered rays thrown from BEHIND the die (a forward cone away from the camera, so
-- no ray crosses the die and washes it pale), gold and violet shards flying out, and a violet twinkle shower in front.
-- The director draws the white core flash and the edge smoke. Particle lifetimes end by 5.7 (the hold starts there).
local FRONT = { emissionDirection = "Front", spread = 100 } -- radiating rays seen from the camera, never toward it

local burst = {
	name = "Burst",
	at = showAt("reveal"),
	anchor = "apex",
	layers = {
		{
			texture = "FxTex_StarBurst",
			color = PALE,
			size = { { 0, 14 }, { 0.4, 26 }, { 1, 32 } },
			rotation = { 6, 24 },
			rotSpeed = { -8, 8 },
			transparency = { { 0, 0.55 }, { 0.5, 0.7 }, { 1, 1 } }, -- lower core bloom behind the head
			lifetime = 0.6,
			speed = 0,
			attOffset = { 0, 0, -2 },
			burst = 1,
			flash = true,
		},
		with(FRONT, { -- broad tapered rays
			texture = "FxTex_StreakClean", -- feathered edge: the spike sheet showed banding when stretched
			color = PALE,
			size = { { 0, 7 }, { 1, 16 } },
			squash = -0.5,
			transparency = { { 0, 0.4 }, { 0.6, 0.6 }, { 1, 1 } },
			lifetime = { 0.4, 0.65 },
			speed = { 38, 62 },
			orientation = "VelocityParallel",
			attOffset = { 0, 0, -2 },
			burst = 16,
		}),
		with(FRONT, { -- thin deep-violet rays between them (a second, longer layer)
			texture = "FxTex_Spike",
			color = ramp("#C79BFF", "#A855FF", "#6A2BD6"),
			size = { { 0, 4 }, { 1, 11 } },
			squash = -0.7,
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 0.9, 0.5 }, { 1, 1 } },
			lifetime = { 1.2, 1.4 }, -- the thin rays outlive the broad ones: still there at 6.2
			drag = 3,
			speed = { 46, 74 },
			orientation = "VelocityParallel",
			attOffset = { 0, 0, -2.5 },
			burst = 24,
		}),
		{ -- white-hot core halo behind the die: large additive soft sprite, white -> violet
			texture = "FxTex_SoftGlow",
			color = { { 0, hex("#EBD6FF") }, { 0.4, hex("#D9B0FF") }, { 1, hex("#7B3FE0") } },
			size = { { 0, 20 }, { 0.5, 34 }, { 1, 40 } }, -- the white-hot core, ~1.4x the die width and wider
			transparency = { { 0, 0.2 }, { 0.5, 0.4 }, { 1, 1 } }, -- capped: the dragon head and die top face stay readable
			lifetime = 1.1,
			speed = 0,
			attOffset = { 0, 0, -3.5 },
			burst = 1,
			flash = true,
		},
		{ -- faceted violet crystal shards flying out
			texture = TEX.crystal,
			color = SHARD,
			size = { { 0, 1.8 }, { 0.4, 3.2 }, { 1, 2 } },
			squash = 0.25,
			rotation = { 12, 68 },
			rotSpeed = { -120, 120 },
			lightEmission = 1,
			transparency = { { 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 } },
			lifetime = { 0.8, 1.0 },
			speed = { 12, 24 },
			drag = 2,
			shape = "Sphere",
			shapeRadius = 1.5,
			attOffset = { 0, 0, -0.5 },
			burst = 14,
		},
		{ -- gold diamond confetti (the crown's gold), flying out and falling away
			texture = TEX.crystal,
			color = GOLD,
			size = { { 0, 0.7 }, { 0.4, 1.4 }, { 1, 0.6 } },
			squash = 0.2,
			rotation = { 0, 360 },
			rotSpeed = { -200, 200 },
			transparency = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } },
			lifetime = { 0.8, 1.0 },
			speed = { 8, 18 },
			drag = 1.5,
			accel = Vector3.new(0, -4, 0),
			shape = "Sphere",
			shapeRadius = 2,
			attOffset = { 0, 0, -0.5 },
			burst = 10,
			spark = true,
		},
	},
}

-- In front of the die at the flash: small violet diamonds and magenta twinkles (no wash: the die stays readable).
local burstFront = {
	name = "BurstFront",
	at = showAt("reveal"),
	anchor = "apex",
	layers = {
		motes({
			size = { { 0, 0.8 }, { 0.4, 1.8 }, { 1, 0.6 } },
			lifetime = { 0.8, 1.0 },
			speed = { 8, 16 },
			drag = 1.5,
			shapeRadius = 2,
			attOffset = { 0, 0, 3 },
			burst = 14,
		}),
		{
			texture = "FxTex_Sparkle4",
			color = PIP,
			size = { { 0, 0.7 }, { 0.4, 1.5 }, { 1, 0.4 } },
			rotation = { 8, 52 },
			transparency = { { 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 } },
			lifetime = { 0.7, 1.0 },
			speed = { 6, 14 },
			drag = 1.2,
			spread = 180,
			shape = "Sphere",
			shapeRadius = 2,
			attOffset = { 0, 0, 3 },
			burst = 14,
			spark = true,
		},
	},
}

-- Panel 6 (6.4-9.0): the die turns slowly, two unequal violet swirl ribbons wrap round it (no arrowheads, as in the panel),
-- a violet backlight keeps the King's ghost readable, violet and gold diamonds and twinkles drift. Everything is gone by
-- 7.8 (the hold's stop_emitting at 8.2 is the black).
local hold = {
	name = "Hold",
	at = 5.7,
	anchor = "apex",
	layers = {
		steady({ -- violet backlight behind the die, lighting the King's ghost
			texture = "FxTex_SoftGlow",
			color = GLOW,
			size = { { 0, 16 }, { 1, 20 } },
			transparency = { { 0, 1 }, { 0.3, 0.55 }, { 0.7, 0.65 }, { 1, 1 } },
			lifetime = 1.0,
			speed = 0,
			attOffset = { 0, 2, -6 },
		}, 1.0, 3.4, 1),
		steady({ -- violet fog behind the die through the hold (panels 2-5 atmosphere, not a black void)
			texture = "FxTex_Smoke2",
			lightEmission = 0,
			color = ramp("#5A2A8E", "#4A2078", "#40186C"),
			size = { { 0, 22 }, { 1, 38 } },
			transparency = { { 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.6 }, { 1, 1 } },
			lifetime = { 1.0, 1.1 },
			speed = { 0.3, 1 },
			spread = 180,
			rotation = { 0, 360 },
			rotSpeed = { -20, 20 },
			shape = "Sphere",
			shapeRadius = 6,
			attOffset = { 0, -1, -6 },
		}, 0.7, 6, 3),
		steady(
			motes({
				size = { { 0, 0.7 }, { 0.5, 1.6 }, { 1, 0.5 } },
				lifetime = { 0.8, 0.9 },
				speed = { 0.5, 1.6 },
				accel = Vector3.new(0, 0.6, 0),
				shapeStyle = "Surface",
				shapeRadius = 6,
			}),
			1.1,
			22,
			10
		),
		{ -- a few slow violet shards drifting round the die to the end (lower intensity; gone by show 7.7)
			texture = TEX.crystal,
			color = SHARD,
			size = { { 0, 0.9 }, { 0.5, 1.6 }, { 1, 0.8 } },
			squash = 0.25,
			rotation = { 12, 68 },
			rotSpeed = { -30, 30 },
			transparency = { { 0, 1 }, { 0.2, 0.4 }, { 0.8, 0.5 }, { 1, 1 } },
			lifetime = 1.0,
			speed = { 0.5, 1.5 },
			spread = 180,
			shape = "Sphere",
			shapeStyle = "Surface",
			shapeRadius = 6,
			attOffset = { 0, 0.5, 0 },
			at = 1.0,
			burst = 6,
		},
		steady({
			texture = "FxTex_Sparkle4",
			color = PIP,
			size = { { 0, 0.5 }, { 0.5, 1.0 }, { 1, 0.3 } },
			rotation = { 8, 52 },
			transparency = { { 0, 1 }, { 0.3, 0.3 }, { 1, 1 } },
			lifetime = 0.6,
			speed = { 0.2, 0.8 },
			spread = 180,
			shape = "Sphere",
			shapeRadius = 6,
			spark = true,
		}, 1.1, 10, 3),
	},
}

-- Reduced motion: still stage (die at its hero pose, no boss): one soft glow and a couple of diamonds, no flash.
local reduced = {
	name = "Hold",
	at = 0,
	anchor = "apex",
	layers = {
		steady({
			texture = "FxTex_SoftGlow",
			color = GLOW,
			size = { { 0, 12 }, { 1, 15 } },
			transparency = { { 0, 1 }, { 0.3, 0.6 }, { 0.7, 0.7 }, { 1, 1 } },
			lifetime = 1.6,
			speed = 0,
			attOffset = { 0, 0, -3 },
			flash = true,
		}, 1.4, 2, 1),
		steady(motes({ lifetime = { 1.2, 1.5 }, shapeStyle = "Surface", shapeRadius = 6, spark = false }), 1.4, 3, 2),
	},
}

-- Camera keyframes (stage studs, cutscene clock). The King stands at z -12.8 (crown near y 19.3, eyes y 13.5, boss height 16.5
-- from bossPose), the die apex is (0, 9.6, 0). Panel 3 (r7): 23.8 studs from the King, y 13, ~15 studs of frame height: crown
-- (y 19.3) ~8% from the top, the boss ~60-65% of the height, a slow push. 3.5-4.3: a pull back and
-- down to the die (panel 4). 5.3: a push at the reveal (panel 5), a slow drift through the hold (panel 6). Estimated from the
-- panels' vertical fractions and the model's measured proportions: tune in the Studio capture.
local camera = {
	{ t = 0.6, pos = Vector3.new(0, 13, 11), target = Vector3.new(0, 13, -12.8), fov = 35, ease = "linear" },
	{ t = 2.0, pos = Vector3.new(0, 13, 10.8), target = Vector3.new(0, 13, -12.8), fov = 35, ease = "smooth" },
	{ t = 3.5, pos = Vector3.new(0, 15, 10.4), target = Vector3.new(0, 15, -12.8), fov = 35, ease = "smooth" },
	{ t = 4.3, pos = Vector3.new(0, 11.4, 25), target = Vector3.new(0, 15, 0), fov = 35, ease = "smooth" },
	{ t = 5.3, pos = Vector3.new(0, 11.6, 26.4), target = Vector3.new(0, 15, 0), fov = 35, ease = "smooth" },
	{ t = 6.4, pos = Vector3.new(0, 11.0, 26.4), target = Vector3.new(0, 14.4, 0), fov = 35, ease = "smooth" },
	{ t = 8.2, pos = Vector3.new(0, 11.0, 26.2), target = Vector3.new(0, 14.4, 0), fov = 35, ease = "smooth" },
}

return table.freeze({
	heroYaw = 145, -- hero pose: die yaw about world up (degrees), 0 = local +Z face toward the camera
	heroPitch = 40, -- and lean toward the camera (degrees) so the top and two side faces show
	boss = "CursedKing",
	ghost = { hex("#9A3CE0"), hex("#FFD060") }, -- rim / back-light colour (first -> last)
	void = hex("#0B0716"), -- near-black violet void
	column = hex("#C58BFF"),
	smoke = { hex("#8A4FE8"), hex("#8A4FE8") }, -- the director's edge smoke (left / right)
	glow = hex("#A855FF"), -- backglow behind the die (violet haze)
	haze = hex("#E040C8"), -- second, magenta haze behind it
	camera = camera,
	-- King opacity on the cutscene clock (0..1 x ghostPeak): none until 2.0, in by 2.35, held to 3.5, a dim ghost at 4.1-5.3,
	-- fainter through the hold (he stays behind the die, never dissolves)
	ghostKeys = {
		{ 0, 0 },
		{ 2.0, 0 },
		{ 2.35, 1 },
		{ 3.5, 1 },
		{ 4.1, 0.28 }, -- a fainter-than-solid ghost (spec: < 0.3), held to the end of the hold
		{ 8.2, 0.28 },
		{ 8.6, 0 },
	},
	ghostPeak = 1,
	-- the 6.87-unit King scaled to 16.5 studs, feet on the floor (y ~2.8), crown near y 19.3, 12.8 behind the die
	bossPose = { bossHeight = 19.4, bossBehind = 12.8, bossUp = -0.35, bossLean = 6 },
	reducedPoseT = 6.4, -- reduced motion: the still stage is the hold pose (lit die, hero pose)
	dieSil = { 3.5, 5.3 }, -- die hidden before 3.5, a black rim-lit silhouette until 5.3, then the real die
	rimLights = 1, -- one boss rim light (the engine's other lights: key + burst) = 3 lights in all
	columnAlpha = 0.3,
	events = { gather, gatherArrows, boss, ground, rise, burst, burstFront, hold },
	reducedEvents = { reduced },
})
